"""Download and verify all pretrained AI models for NatureVerse into backend/models/."""

from pathlib import Path
from huggingface_hub import snapshot_download

BASE_DIR = Path(__file__).resolve().parent.parent
MODELS_DIR = BASE_DIR / "models"
MODELS_DIR.mkdir(parents=True, exist_ok=True)

MODELS = {
    "clip-vit-base-patch32": {
        "repo_id": "openai/clip-vit-base-patch32",
        "allow_patterns": [
            "config.json",
            "preprocessor_config.json",
            "tokenizer.json",
            "tokenizer_config.json",
            "vocab.json",
            "merges.txt",
            "special_tokens_map.json",
            "model.safetensors",
            "pytorch_model.bin",
        ],
    },
    "bioclip": {
        "repo_id": "imageomics/bioclip",
        "allow_patterns": [
            "open_clip_config.json",
            "open_clip_pytorch_model.bin",
            "tokenizer.json",
            "tokenizer_config.json",
            "vocab.json",
            "merges.txt",
            "special_tokens_map.json",
        ],
    },
    "plantnet-mobilenetv4": {
        "repo_id": "PlantNet/mobilenetv4-conv-s-plantclef2024",
        "allow_patterns": [
            "config.json",
            "labels.json",
            "model.safetensors",
        ],
    },
    "plant-disease-mobilenetv2": {
        "repo_id": "linkanjarad/mobilenet_v2_1.0_224-plant-disease-identification",
        "allow_patterns": [
            "config.json",
            "preprocessor_config.json",
            "pytorch_model.bin",
            "model.safetensors",
        ],
    },
    "plant-disease-dinov2": {
        "repo_id": "rodynaemad/plant-disease-dinov2-small",
        "allow_patterns": [
            "config.json",
            "preprocessor_config.json",
            "model.safetensors",
            "pytorch_model.bin",
        ],
    },
    "crop-leaf-diseases-vit": {
        "repo_id": "wambugu71/crop_leaf_diseases_vit",
        "allow_patterns": [
            "config.json",
            "preprocessor_config.json",
            "model.safetensors",
            "pytorch_model.bin",
        ],
    },
}


def download_all() -> None:
    for folder_name, spec in MODELS.items():
        target = MODELS_DIR / folder_name
        target.mkdir(parents=True, exist_ok=True)
        print(f"Downloading {spec['repo_id']} -> {target} ...", flush=True)
        snapshot_download(
            repo_id=spec["repo_id"],
            local_dir=str(target),
            allow_patterns=spec["allow_patterns"],
            local_dir_use_symlinks=False,
        )
        print(f"  Completed {folder_name}", flush=True)


if __name__ == "__main__":
    download_all()
