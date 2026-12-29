"""Real pretrained AI inference engine for NatureVerse."""

from __future__ import annotations

import hashlib
import json
import logging
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

import open_clip
from PIL import Image
from safetensors.torch import load_file as load_safetensors
import timm
import torch
import torch.nn.functional as F
from torchvision import transforms
from transformers import (
    AutoImageProcessor,
    AutoModelForImageClassification,
    CLIPModel,
    CLIPProcessor,
)

from config import (
    CACHE_DIR,
    MIN_DISEASE_CONFIDENCE,
    MIN_IDENTIFICATION_CONFIDENCE,
    MIN_LEAF_PROB,
    MIN_NATURE_PROB,
    MODELS_DIR,
)
from data.disease_catalog import LABEL_ALIASES, resolve_disease_info
from data.species_catalog import SPECIES_CATALOG, find_by_scientific_name
from services.image_validator import ValidatedImage

logger = logging.getLogger("natureverse.ai")


class NatureAiEngine:
    """Singleton AI inference engine managing all pretrained vision models."""

    def __init__(self) -> None:
        self.device = torch.device("cpu")
        self.ready = False

        # Domain gating (CLIP)
        self.clip_processor: Optional[CLIPProcessor] = None
        self.clip_model: Optional[CLIPModel] = None
        self._nature_gate_embeds: Optional[torch.Tensor] = None
        self._nature_gate_groups: List[str] = []
        self._leaf_gate_embeds: Optional[torch.Tensor] = None
        self._leaf_gate_groups: List[str] = []
        self._health_gate_embeds: Optional[torch.Tensor] = None

        # Species identification (BioCLIP + PlantNet MobileNetV4)
        self.bioclip_model = None
        self.bioclip_preprocess = None
        self.bioclip_species_embeds: Optional[torch.Tensor] = None

        self.plantnet_model = None
        self.plantnet_transform = None
        self.plantnet_labels: List[Dict[str, Any]] = []

        # Plant disease detection (DINOv2 + MobileNetV2 + Crop ViT)
        self.dinov2_processor = None
        self.dinov2_model = None
        self.mobilenet_processor = None
        self.mobilenet_model = None
        self.crop_vit_processor = None
        self.crop_vit_model = None

    def load_all(self) -> None:
        torch.set_num_threads(max(1, min(4, torch.get_num_threads())))

        self._load_clip_gate()
        self._load_bioclip()
        self._load_plantnet()
        self._load_disease_models()
        self.ready = True

    def loaded_models_info(self) -> Dict[str, Any]:
        return {
            "domain_gate": "openai/clip-vit-base-patch32" if self.clip_model is not None else None,
            "species_identifier": "imageomics/bioclip" if self.bioclip_model is not None else None,
            "botanical_specialist": (
                "PlantNet/mobilenetv4-conv-s-plantclef2024" if self.plantnet_model is not None else None
            ),
            "disease_dinov2": (
                "rodynaemad/plant-disease-dinov2-small" if self.dinov2_model is not None else None
            ),
            "disease_mobilenetv2": (
                "linkanjarad/mobilenet_v2_1.0_224-plant-disease-identification"
                if self.mobilenet_model is not None
                else None
            ),
            "disease_crop_vit": (
                "wambugu71/crop_leaf_diseases_vit" if self.crop_vit_model is not None else None
            ),
        }

    # ------------------------------------------------------------------
    # Model Loaders
    # ------------------------------------------------------------------
    def _load_clip_gate(self) -> None:
        clip_dir = MODELS_DIR / "clip-vit-base-patch32"
        logger.info("Loading CLIP domain gate from %s", clip_dir)
        self.clip_processor = CLIPProcessor.from_pretrained(str(clip_dir), local_files_only=True)
        self.clip_model = CLIPModel.from_pretrained(str(clip_dir), local_files_only=True)
        self.clip_model.eval()

        nature_prompts = [
            ("plant", "a clear photograph of a plant, tree, flower, leaf, cactus, or herb"),
            ("plant", "a close-up botanical photo of green foliage, leaves, or blossoms"),
            ("animal", "a clear photograph of an animal, mammal, bird, reptile, amphibian, fish, insect, or spider"),
            ("animal", "a wildlife or pet photo of a living creature in nature"),
            ("non_nature", "a photo of a car, vehicle, building, road, furniture, or household appliance"),
            ("non_nature", "a photo of a laptop, smartphone, computer screen, or electronic gadget"),
            ("non_nature", "a screenshot, text document, chart, logo, or abstract digital graphic"),
            ("non_nature", "a portrait or selfie of a human person"),
        ]
        self._nature_gate_groups = [g for g, _ in nature_prompts]
        self._nature_gate_embeds = self._encode_clip_texts([t for _, t in nature_prompts])

        leaf_prompts = [
            ("leaf", "a close-up photograph of a plant leaf, crop foliage, or diseased leaf"),
            ("leaf", "a photo of green or spotted leaves on a plant or tree"),
            ("non_leaf", "a photo of an animal, dog, cat, bird, insect, or fish"),
            ("non_leaf", "a photo of a car, building, furniture, laptop, phone, or household object"),
            ("non_leaf", "a photo of a human face, text document, screenshot, or blank wall"),
        ]
        self._leaf_gate_groups = [g for g, _ in leaf_prompts]
        self._leaf_gate_embeds = self._encode_clip_texts([t for _, t in leaf_prompts])

        health_prompts = [
            "a vibrant healthy green plant leaf with no spots, blight, mold, or discoloration",
            "a diseased or damaged plant leaf with brown spots, yellow blotches, mold, rust, or curling",
        ]
        self._health_gate_embeds = self._encode_clip_texts(health_prompts)

    def _encode_clip_texts(self, texts: List[str]) -> torch.Tensor:
        assert self.clip_processor is not None and self.clip_model is not None
        inputs = self.clip_processor(text=texts, return_tensors="pt", padding=True, truncation=True)
        with torch.no_grad():
            embeds = self.clip_model.get_text_features(**inputs)
            embeds = F.normalize(embeds, dim=-1)
        return embeds

    def _load_bioclip(self) -> None:
        bioclip_dir = MODELS_DIR / "bioclip"
        weights_path = bioclip_dir / "open_clip_pytorch_model.bin"
        logger.info("Loading BioCLIP from %s", weights_path)
        model, _, preprocess = open_clip.create_model_and_transforms(
            "ViT-B-16",
            pretrained=str(weights_path),
        )
        model.eval()
        self.bioclip_model = model
        self.bioclip_preprocess = preprocess

        # Cache species embeddings keyed by catalog digest for instant restarts
        catalog_sig = hashlib.sha256(
            json.dumps(
                [(s["key"], s["common_name"], s["scientific_name"], s["category"]) for s in SPECIES_CATALOG],
                sort_keys=True,
            ).encode("utf-8")
        ).hexdigest()[:16]
        cache_path = CACHE_DIR / f"bioclip_embeds_{catalog_sig}.pt"

        if cache_path.exists():
            logger.info("Loading cached BioCLIP species text embeddings from %s", cache_path)
            self.bioclip_species_embeds = torch.load(cache_path, map_location="cpu")
            return

        logger.info("Building BioCLIP text embeddings for %d species...", len(SPECIES_CATALOG))
        tokenizer = open_clip.get_tokenizer("ViT-B-16")
        per_species_embeds: List[torch.Tensor] = []

        batch_prompts: List[str] = []
        species_slices: List[Tuple[int, int]] = []
        for sp in SPECIES_CATALOG:
            start = len(batch_prompts)
            common = sp["common_name"]
            sci = sp["scientific_name"]
            cat = sp["category"]
            prompts = [
                f"a photo of {common}, {sci}",
                f"a biological photograph of {sci}",
                f"a photo of a {common} ({cat})",
            ]
            for alias in sp.get("aliases", [])[:2]:
                prompts.append(f"a photo of a {alias}, {sci}")
            batch_prompts.extend(prompts)
            species_slices.append((start, len(batch_prompts)))

        all_text_feats: List[torch.Tensor] = []
        chunk_size = 128
        with torch.no_grad():
            for i in range(0, len(batch_prompts), chunk_size):
                tokens = tokenizer(batch_prompts[i : i + chunk_size])
                feats = model.encode_text(tokens)
                feats = F.normalize(feats, dim=-1)
                all_text_feats.append(feats)

        joined = torch.cat(all_text_feats, dim=0)
        for start, end in species_slices:
            mean_feat = F.normalize(joined[start:end].mean(dim=0), dim=-1)
            per_species_embeds.append(mean_feat)

        embeds_tensor = torch.stack(per_species_embeds, dim=0)  # [N_species, 512]
        torch.save(embeds_tensor, cache_path)
        self.bioclip_species_embeds = embeds_tensor
        logger.info("Saved BioCLIP species embeddings cache to %s", cache_path)

    def _load_plantnet(self) -> None:
        pn_dir = MODELS_DIR / "plantnet-mobilenetv4"
        logger.info("Loading PlantNet MobileNetV4 from %s", pn_dir)
        with open(pn_dir / "labels.json", "r", encoding="utf-8") as f:
            self.plantnet_labels = json.load(f)

        model = timm.create_model(
            "mobilenetv4_conv_small",
            pretrained=False,
            num_classes=len(self.plantnet_labels),
        )
        state_dict = load_safetensors(str(pn_dir / "model.safetensors"))
        model.load_state_dict(state_dict, strict=True)
        model.eval()
        self.plantnet_model = model
        self.plantnet_transform = transforms.Compose(
            [
                transforms.Resize(
                    384,
                    interpolation=transforms.InterpolationMode.BICUBIC,
                ),
                transforms.CenterCrop(384),
                transforms.ToTensor(),
                transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225]),
            ]
        )

    def _load_disease_models(self) -> None:
        mobilenet_dir = MODELS_DIR / "plant-disease-mobilenetv2"
        logger.info("Loading PlantDisease MobileNetV2 from %s", mobilenet_dir)
        self.mobilenet_processor = AutoImageProcessor.from_pretrained(
            str(mobilenet_dir), local_files_only=True
        )
        self.mobilenet_model = AutoModelForImageClassification.from_pretrained(
            str(mobilenet_dir), local_files_only=True
        )
        self.mobilenet_model.eval()

        dinov2_dir = MODELS_DIR / "plant-disease-dinov2"
        try:
            logger.info("Loading PlantDisease DINOv2-small from %s", dinov2_dir)
            self.dinov2_processor = AutoImageProcessor.from_pretrained(
                str(dinov2_dir), local_files_only=True
            )
            self.dinov2_model = AutoModelForImageClassification.from_pretrained(
                str(dinov2_dir), local_files_only=True
            )
            self.dinov2_model.eval()
        except Exception as exc:
            logger.warning("Could not load DINOv2 disease model (%s); continuing with MobileNetV2 + Crop ViT.", exc)
            self.dinov2_processor = None
            self.dinov2_model = None

        crop_vit_dir = MODELS_DIR / "crop-leaf-diseases-vit"
        try:
            logger.info("Loading Crop Leaf Diseases ViT from %s", crop_vit_dir)
            self.crop_vit_processor = AutoImageProcessor.from_pretrained(
                str(crop_vit_dir), local_files_only=True
            )
            self.crop_vit_model = AutoModelForImageClassification.from_pretrained(
                str(crop_vit_dir), local_files_only=True
            )
            self.crop_vit_model.eval()
        except Exception as exc:
            logger.warning("Could not load Crop Leaf Diseases ViT (%s).", exc)
            self.crop_vit_processor = None
            self.crop_vit_model = None

    # ------------------------------------------------------------------
    # Inference Helpers
    # ------------------------------------------------------------------
    def _clip_group_probs(
        self,
        image: Image.Image,
        text_embeds: torch.Tensor,
        groups: List[str],
    ) -> Dict[str, float]:
        assert self.clip_processor is not None and self.clip_model is not None
        inputs = self.clip_processor(images=image, return_tensors="pt")
        with torch.no_grad():
            img_feat = self.clip_model.get_image_features(**inputs)
            img_feat = F.normalize(img_feat, dim=-1)
            scale = self.clip_model.logit_scale.exp().clamp(max=100.0)
            logits = (scale * (img_feat @ text_embeds.T))[0]
            probs = torch.softmax(logits, dim=-1)

        grouped: Dict[str, float] = {}
        for idx, grp in enumerate(groups):
            grouped[grp] = grouped.get(grp, 0.0) + float(probs[idx].item())
        return grouped

    def _clip_leaf_health_prob(self, image: Image.Image) -> float:
        assert self.clip_processor is not None and self.clip_model is not None and self._health_gate_embeds is not None
        inputs = self.clip_processor(images=image, return_tensors="pt")
        with torch.no_grad():
            img_feat = self.clip_model.get_image_features(**inputs)
            img_feat = F.normalize(img_feat, dim=-1)
            scale = self.clip_model.logit_scale.exp().clamp(max=100.0)
            logits = (scale * (img_feat @ self._health_gate_embeds.T))[0]
            probs = torch.softmax(logits, dim=-1)
        return float(probs[0].item())

    def identify_nature(
        self,
        validated: ValidatedImage,
        domain_hint: Optional[str] = None,
    ) -> Dict[str, Any]:
        if not validated.quality_ok:
            return {
                "status": "low_quality",
                "message": validated.quality_issue,
                "domain": "",
                "common_name": "",
                "scientific_name": "",
                "category": "",
                "confidence": 0.0,
                "characteristics": "",
                "habitat": "",
                "details": {},
                "top_predictions": [],
                "model_used": "image-quality-validator",
            }

        assert self._nature_gate_embeds is not None
        gate_probs = self._clip_group_probs(
            validated.image,
            self._nature_gate_embeds,
            self._nature_gate_groups,
        )
        plant_prob = gate_probs.get("plant", 0.0)
        animal_prob = gate_probs.get("animal", 0.0)
        non_nature_prob = gate_probs.get("non_nature", 0.0)
        nature_prob = plant_prob + animal_prob

        if non_nature_prob > max(plant_prob, animal_prob) and nature_prob < MIN_NATURE_PROB:
            return {
                "status": "unsupported",
                "message": (
                    "This image does not appear to show a plant or animal. "
                    "Please capture or select a clear photo of a plant, flower, tree, animal, bird, insect, reptile, or amphibian."
                ),
                "domain": "",
                "common_name": "",
                "scientific_name": "",
                "category": "",
                "confidence": round(non_nature_prob * 100.0, 1),
                "characteristics": "",
                "habitat": "",
                "details": {},
                "top_predictions": [],
                "model_used": "openai/clip-vit-base-patch32",
            }

        inferred_domain = domain_hint or ("plant" if plant_prob >= animal_prob else "animal")

        # If caller gave a domain hint (e.g. /identify/plant) and image is clearly opposite
        if domain_hint == "plant" and animal_prob > 0.72 and plant_prob < 0.20:
            return {
                "status": "unsupported",
                "message": "This looks like an animal rather than a plant. Try the general identifier or animal endpoint.",
                "domain": "animal",
                "common_name": "",
                "scientific_name": "",
                "category": "",
                "confidence": round(animal_prob * 100.0, 1),
                "characteristics": "",
                "habitat": "",
                "details": {},
                "top_predictions": [],
                "model_used": "openai/clip-vit-base-patch32",
            }
        if domain_hint == "animal" and plant_prob > 0.72 and animal_prob < 0.20:
            return {
                "status": "unsupported",
                "message": "This looks like a plant rather than an animal. Try the general identifier or plant endpoint.",
                "domain": "plant",
                "common_name": "",
                "scientific_name": "",
                "category": "",
                "confidence": round(plant_prob * 100.0, 1),
                "characteristics": "",
                "habitat": "",
                "details": {},
                "top_predictions": [],
                "model_used": "openai/clip-vit-base-patch32",
            }

        # Run BioCLIP against catalog
        assert self.bioclip_model is not None and self.bioclip_preprocess is not None and self.bioclip_species_embeds is not None
        img_tensor = self.bioclip_preprocess(validated.image).unsqueeze(0)
        with torch.no_grad():
            img_feat = self.bioclip_model.encode_image(img_tensor)
            img_feat = F.normalize(img_feat, dim=-1)
            logit_scale = self.bioclip_model.logit_scale.exp().clamp(max=100.0)
            all_logits = (logit_scale * (img_feat @ self.bioclip_species_embeds.T))[0]

        # Restrict candidates to the detected/requested domain (if CLIP gate is confident) or evaluate full bank
        if domain_hint is not None or abs(plant_prob - animal_prob) >= 0.15:
            candidate_indices = [
                i for i, sp in enumerate(SPECIES_CATALOG) if sp["domain"] == inferred_domain
            ]
        else:
            candidate_indices = list(range(len(SPECIES_CATALOG)))

        candidate_logits = all_logits[candidate_indices]
        candidate_probs = torch.softmax(candidate_logits, dim=-1)
        topk_vals, topk_pos = torch.topk(candidate_probs, k=min(5, len(candidate_indices)))

        top_candidates: List[Tuple[Dict[str, Any], float]] = [
            (SPECIES_CATALOG[candidate_indices[int(pos)]], float(val))
            for val, pos in zip(topk_vals, topk_pos)
        ]

        best_species, best_prob = top_candidates[0]
        model_used = "imageomics/bioclip"

        # Cross-check with PlantNet MobileNetV4 when identifying a plant
        if best_species["domain"] == "plant" and self.plantnet_model is not None and self.plantnet_transform is not None:
            pn_result = self._run_plantnet(validated.image)
            if pn_result is not None:
                pn_entry, pn_prob = pn_result
                pn_sci = pn_entry.get("species", "")
                matched = find_by_scientific_name(pn_sci)
                if matched is not None and matched["key"] == best_species["key"]:
                    # Both BioCLIP and PlantNet agree! Boost confidence cleanly via geometric/max fusion
                    best_prob = max(best_prob, min(0.99, (best_prob + pn_prob) / 1.4))
                    model_used = "imageomics/bioclip + PlantNet/mobilenetv4-conv-s-plantclef2024"
                elif pn_prob >= 0.55 and best_prob < 0.35:
                    if matched is not None:
                        best_species = matched
                        best_prob = pn_prob
                    else:
                        # Rich botanical fallback from PlantNet's 7,806-species taxonomy
                        clean_sci = " ".join(pn_sci.split()[:2])
                        family = pn_entry.get("family", "Plantae")
                        genus = pn_entry.get("genus", "")
                        return {
                            "status": "identified",
                            "message": "Plant species identified using PlantNet botanical classifier.",
                            "domain": "plant",
                            "common_name": clean_sci,
                            "scientific_name": pn_sci,
                            "category": f"Plant ({family})",
                            "confidence": round(pn_prob * 100.0, 1),
                            "characteristics": f"Member of genus {genus} in the {family} family.",
                            "habitat": "Temperate and Mediterranean botanical regions (PlantCLEF taxonomy).",
                            "details": {
                                "Kingdom": "Plantae",
                                "Family": family,
                                "Genus": genus,
                                "Scientific Name": pn_sci,
                            },
                            "top_predictions": [
                                {
                                    "label": clean_sci,
                                    "scientific_name": pn_sci,
                                    "confidence": round(pn_prob * 100.0, 1),
                                }
                            ]
                            + [
                                {
                                    "label": sp["common_name"],
                                    "scientific_name": sp["scientific_name"],
                                    "confidence": round(p * 100.0, 1),
                                }
                                for sp, p in top_candidates[:2]
                            ],
                            "model_used": "PlantNet/mobilenetv4-conv-s-plantclef2024",
                        }

        if best_prob < MIN_IDENTIFICATION_CONFIDENCE:
            return {
                "status": "unclear",
                "message": (
                    "The subject could not be identified with sufficient confidence. "
                    "Try moving closer, focusing clearly on the plant or animal, and using bright natural lighting."
                ),
                "domain": best_species["domain"],
                "common_name": "",
                "scientific_name": "",
                "category": "",
                "confidence": round(best_prob * 100.0, 1),
                "characteristics": "",
                "habitat": "",
                "details": {},
                "top_predictions": [
                    {
                        "label": sp["common_name"],
                        "scientific_name": sp["scientific_name"],
                        "confidence": round(p * 100.0, 1),
                    }
                    for sp, p in top_candidates[:3]
                ],
                "model_used": model_used,
            }

        return {
            "status": "identified",
            "message": "Species identified successfully.",
            "domain": best_species["domain"],
            "common_name": best_species["common_name"],
            "scientific_name": best_species["scientific_name"],
            "category": best_species["category"],
            "confidence": round(best_prob * 100.0, 1),
            "characteristics": best_species["characteristics"],
            "habitat": best_species["habitat"],
            "details": best_species["details"],
            "top_predictions": [
                {
                    "label": sp["common_name"],
                    "scientific_name": sp["scientific_name"],
                    "confidence": round(p * 100.0, 1),
                }
                for sp, p in top_candidates[:3]
            ],
            "model_used": model_used,
        }

    def _run_plantnet(self, image: Image.Image) -> Optional[Tuple[Dict[str, Any], float]]:
        if self.plantnet_model is None or self.plantnet_transform is None:
            return None
        tensor = self.plantnet_transform(image).unsqueeze(0)
        with torch.no_grad():
            logits = self.plantnet_model(tensor)[0]
            probs = torch.softmax(logits, dim=-1)
            conf, idx = torch.max(probs, dim=-1)
        idx_int = int(idx.item())
        if 0 <= idx_int < len(self.plantnet_labels):
            return self.plantnet_labels[idx_int], float(conf.item())
        return None

    # ------------------------------------------------------------------
    # Plant Disease Detection
    # ------------------------------------------------------------------
    def _classify_hf_model(
        self,
        image: Image.Image,
        processor,
        model,
    ) -> Dict[str, float]:
        inputs = processor(images=image, return_tensors="pt")
        with torch.no_grad():
            logits = model(**inputs).logits[0]
            probs = torch.softmax(logits, dim=-1)

        canonical_probs: Dict[str, float] = {}
        id2label = model.config.id2label
        for idx, prob in enumerate(probs):
            raw_label = id2label.get(idx) or id2label.get(str(idx)) or str(idx)
            norm = str(raw_label).strip().lower()
            if norm == "invalid":
                canonical_probs["__invalid__"] = canonical_probs.get("__invalid__", 0.0) + float(prob.item())
                continue
            canonical = LABEL_ALIASES.get(norm, norm)
            canonical_probs[canonical] = canonical_probs.get(canonical, 0.0) + float(prob.item())
        return canonical_probs

    def detect_disease(self, validated: ValidatedImage) -> Dict[str, Any]:
        if not validated.quality_ok:
            return {
                "status": "low_quality",
                "message": validated.quality_issue,
                "is_healthy": False,
                "disease_name": "",
                "plant_name": "",
                "scientific_name": "",
                "confidence": 0.0,
                "symptoms": "",
                "causes": "",
                "treatment": "",
                "prevention": "",
                "top_predictions": [],
                "model_used": "image-quality-validator",
            }

        # Step 1: Verify the image actually shows a plant/leaf
        assert self._leaf_gate_embeds is not None
        leaf_probs = self._clip_group_probs(
            validated.image,
            self._leaf_gate_embeds,
            self._leaf_gate_groups,
        )
        leaf_prob = leaf_probs.get("leaf", 0.0)
        non_leaf_prob = leaf_probs.get("non_leaf", 0.0)

        if non_leaf_prob > leaf_prob and leaf_prob < MIN_LEAF_PROB:
            return {
                "status": "unsupported",
                "message": (
                    "This image does not appear to be a plant leaf. "
                    "Please capture or upload a clear, close-up photo of a plant leaf for disease detection."
                ),
                "is_healthy": False,
                "disease_name": "",
                "plant_name": "",
                "scientific_name": "",
                "confidence": round(non_leaf_prob * 100.0, 1),
                "symptoms": "",
                "causes": "",
                "treatment": "",
                "prevention": "",
                "top_predictions": [],
                "model_used": "openai/clip-vit-base-patch32",
            }

        # Step 2: Run MobileNetV2 + DINOv2 PlantVillage ensemble
        assert self.mobilenet_processor is not None and self.mobilenet_model is not None
        mob_probs = self._classify_hf_model(
            validated.image, self.mobilenet_processor, self.mobilenet_model
        )

        combined_pv: Dict[str, float] = {}
        models_used: List[str] = ["linkanjarad/mobilenet_v2_1.0_224-plant-disease-identification"]

        if self.dinov2_model is not None and self.dinov2_processor is not None:
            dino_probs = self._classify_hf_model(
                validated.image, self.dinov2_processor, self.dinov2_model
            )
            models_used.insert(0, "rodynaemad/plant-disease-dinov2-small")
            all_keys = set(mob_probs.keys()) | set(dino_probs.keys())
            for k in all_keys:
                combined_pv[k] = 0.65 * dino_probs.get(k, 0.0) + 0.35 * mob_probs.get(k, 0.0)
        else:
            combined_pv = mob_probs

        pv_sorted = sorted(combined_pv.items(), key=lambda x: x[1], reverse=True)
        best_key, best_prob = pv_sorted[0]

        # Step 3: Check Crop Leaf Diseases ViT for Wheat/Rice (crops outside PlantVillage-38)
        if self.crop_vit_model is not None and self.crop_vit_processor is not None:
            crop_probs = self._classify_hf_model(
                validated.image, self.crop_vit_processor, self.crop_vit_model
            )
            invalid_prob = crop_probs.pop("__invalid__", 0.0)
            if crop_probs:
                crop_sorted = sorted(crop_probs.items(), key=lambda x: x[1], reverse=True)
                crop_key, crop_prob = crop_sorted[0]
                is_wheat_or_rice = crop_key.startswith("wheat___") or crop_key.startswith("rice___")
                if is_wheat_or_rice and crop_prob >= 0.72 and crop_prob > best_prob:
                    best_key = crop_key
                    best_prob = crop_prob
                    pv_sorted = crop_sorted
                    models_used = ["wambugu71/crop_leaf_diseases_vit"]
                elif invalid_prob > 0.80 and best_prob < 0.35:
                    return {
                        "status": "unclear",
                        "message": (
                            "The uploaded leaf could not be clearly recognized. "
                            "Please take a closer photo of a single leaf against a simple background."
                        ),
                        "is_healthy": False,
                        "disease_name": "",
                        "plant_name": "",
                        "scientific_name": "",
                        "confidence": round(best_prob * 100.0, 1),
                        "symptoms": "",
                        "causes": "",
                        "treatment": "",
                        "prevention": "",
                        "top_predictions": [],
                        "model_used": " + ".join(models_used),
                    }

        # Step 4: Handle low-confidence / unrecognized plant species leaves gracefully
        if best_prob < MIN_DISEASE_CONFIDENCE:
            healthy_clip_prob = self._clip_leaf_health_prob(validated.image)
            # If CLIP strongly sees a healthy plant leaf (e.g. an ornamental plant outside PlantVillage),
            # avoid reporting a fabricated disease and clearly report low-confidence / general leaf check.
            if healthy_clip_prob >= 0.78 and leaf_prob >= 0.55:
                return {
                    "status": "unclear",
                    "message": (
                        "This looks like a healthy green leaf, though the exact plant species is outside "
                        "the supported crop disease classes (apple, corn, grape, tomato, potato, pepper, peach, cherry, squash, strawberry, wheat, rice). "
                        "Try a closer photo of a supported crop leaf for specific diagnosis."
                    ),
                    "is_healthy": True,
                    "disease_name": "",
                    "plant_name": "",
                    "scientific_name": "",
                    "confidence": round(healthy_clip_prob * 100.0, 1),
                    "symptoms": "",
                    "causes": "",
                    "treatment": "",
                    "prevention": "",
                    "top_predictions": [
                        {
                            "label": resolve_disease_info(k)["disease_name"],
                            "scientific_name": resolve_disease_info(k)["plant_name"],
                            "confidence": round(p * 100.0, 1),
                        }
                        for k, p in pv_sorted[:3]
                    ],
                    "model_used": " + ".join(models_used),
                }

            return {
                "status": "unclear",
                "message": (
                    "The leaf condition could not be confidently classified. "
                    "Please capture a sharper, well-lit close-up of a single affected or healthy leaf."
                ),
                "is_healthy": False,
                "disease_name": "",
                "plant_name": "",
                "scientific_name": "",
                "confidence": round(best_prob * 100.0, 1),
                "symptoms": "",
                "causes": "",
                "treatment": "",
                "prevention": "",
                "top_predictions": [
                    {
                        "label": resolve_disease_info(k)["disease_name"],
                        "scientific_name": resolve_disease_info(k)["plant_name"],
                        "confidence": round(p * 100.0, 1),
                    }
                    for k, p in pv_sorted[:3]
                ],
                "model_used": " + ".join(models_used),
            }

        info = resolve_disease_info(best_key)
        return {
            "status": "detected",
            "message": (
                "Leaf appears healthy."
                if info["is_healthy"]
                else f"Detected {info['disease_name']} on {info['plant_name']}."
            ),
            "is_healthy": info["is_healthy"],
            "disease_name": info["disease_name"],
            "plant_name": info["plant_name"],
            "scientific_name": info["scientific_name"],
            "confidence": round(best_prob * 100.0, 1),
            "symptoms": info["symptoms"],
            "causes": info["causes"],
            "treatment": info["treatment"],
            "prevention": info["prevention"],
            "top_predictions": [
                {
                    "label": resolve_disease_info(k)["disease_name"],
                    "scientific_name": resolve_disease_info(k)["plant_name"],
                    "confidence": round(p * 100.0, 1),
                }
                for k, p in pv_sorted[:3]
            ],
            "model_used": " + ".join(models_used),
        }


engine = NatureAiEngine()
