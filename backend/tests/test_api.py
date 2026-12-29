"""Automated backend tests covering validation, gating, and real AI model inference."""

from io import BytesIO
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from fastapi.testclient import TestClient
from PIL import Image

from app import app

FIXTURES_DIR = Path(__file__).resolve().parent / "fixtures"


def _pil_to_bytes(img: Image.Image, fmt: str = "JPEG") -> bytes:
    buf = BytesIO()
    img.save(buf, format=fmt)
    return buf.getvalue()


class NatureVerseApiTests(unittest.TestCase):
    client: TestClient

    @classmethod
    def setUpClass(cls) -> None:
        cls._ctx = TestClient(app)
        cls.client = cls._ctx.__enter__()

    @classmethod
    def tearDownClass(cls) -> None:
        cls._ctx.__exit__(None, None, None)

    def test_01_health_ready(self) -> None:
        resp = self.client.get("/health")
        self.assertEqual(resp.status_code, 200)
        data = resp.json()
        print("\n[HEALTH]", data)
        self.assertTrue(data["ready"])
        self.assertEqual(data["status"], "ok")
        self.assertEqual(data["models"]["domain_gate"], "openai/clip-vit-base-patch32")
        self.assertEqual(data["models"]["species_identifier"], "imageomics/bioclip")
        self.assertIsNotNone(data["models"]["disease_mobilenetv2"])

    def test_02_rejects_corrupted_image(self) -> None:
        resp = self.client.post(
            "/api/v1/identify",
            files={"file": ("broken.jpg", b"not-an-image", "image/jpeg")},
        )
        self.assertEqual(resp.status_code, 400)
        self.assertEqual(resp.json()["status"], "error")

    def test_03_rejects_unsupported_extension(self) -> None:
        resp = self.client.post(
            "/api/v1/disease/detect",
            files={"file": ("document.pdf", b"%PDF-1.4", "application/pdf")},
        )
        self.assertEqual(resp.status_code, 415)
        self.assertEqual(resp.json()["code"], "unsupported_media_type")

    def test_04_rejects_tiny_low_resolution_image(self) -> None:
        tiny = Image.new("RGB", (32, 32), color=(50, 120, 50))
        resp = self.client.post(
            "/api/v1/identify",
            files={"file": ("tiny.jpg", _pil_to_bytes(tiny), "image/jpeg")},
        )
        self.assertEqual(resp.status_code, 422)
        self.assertEqual(resp.json()["code"], "low_resolution")

    def test_05_handles_pitch_black_low_quality_image(self) -> None:
        dark = Image.new("RGB", (256, 256), color=(0, 0, 0))
        resp = self.client.post(
            "/api/v1/disease/detect",
            files={"file": ("dark.jpg", _pil_to_bytes(dark), "image/jpeg")},
        )
        self.assertEqual(resp.status_code, 200)
        self.assertEqual(resp.json()["status"], "low_quality")

    def test_06_identify_real_plant_and_animal_images(self) -> None:
        for name, expected_domain, endpoint in [
            ("plant_rose.jpg", "plant", "/api/v1/identify"),
            ("plant_rose.jpg", "plant", "/api/v1/identify/plant"),
            ("animal_lion.jpg", "animal", "/api/v1/identify"),
            ("animal_lion.jpg", "animal", "/api/v1/identify/animal"),
        ]:
            img_path = FIXTURES_DIR / name
            self.assertTrue(img_path.exists(), f"Missing fixture {img_path}")
            with open(img_path, "rb") as f:
                resp = self.client.post(endpoint, files={"file": (name, f.read(), "image/jpeg")})
            self.assertEqual(resp.status_code, 200)
            data = resp.json()
            print(f"[IDENTIFY {endpoint} {name}] ->", data["status"], data["common_name"], data["scientific_name"], f"{data['confidence']}%")
            self.assertEqual(data["status"], "identified")
            self.assertEqual(data["domain"], expected_domain)
            self.assertGreater(data["confidence"], 0)
            self.assertTrue(bool(data["scientific_name"]))

    def test_07_disease_detection_real_images(self) -> None:
        for name, expect_healthy in [("leaf_healthy.jpg", True), ("leaf_diseased.jpg", False)]:
            img_path = FIXTURES_DIR / name
            self.assertTrue(img_path.exists(), f"Missing fixture {img_path}")
            with open(img_path, "rb") as f:
                resp = self.client.post("/api/v1/disease/detect", files={"file": (name, f.read(), "image/jpeg")})
            self.assertEqual(resp.status_code, 200)
            data = resp.json()
            print(f"[DISEASE {name}] ->", data["status"], data["disease_name"], data["plant_name"], f"{data['confidence']}%")
            self.assertEqual(data["status"], "detected")
            self.assertIs(data["is_healthy"], expect_healthy)
            self.assertGreater(data["confidence"], 0)
            self.assertTrue(bool(data["symptoms"]))
            self.assertTrue(bool(data["treatment"]))

    def test_08_rejects_non_nature_object_gracefully(self) -> None:
        img_path = FIXTURES_DIR / "non_nature_car.jpg"
        self.assertTrue(img_path.exists(), f"Missing fixture {img_path}")
        raw = img_path.read_bytes()

        r1 = self.client.post("/api/v1/identify", files={"file": ("car.jpg", raw, "image/jpeg")})
        print("[NON-NATURE IDENTIFY] ->", r1.json()["status"], r1.json()["message"])
        self.assertEqual(r1.status_code, 200)
        self.assertEqual(r1.json()["status"], "unsupported")

        r2 = self.client.post("/api/v1/disease/detect", files={"file": ("car.jpg", raw, "image/jpeg")})
        print("[NON-NATURE DISEASE] ->", r2.json()["status"], r2.json()["message"])
        self.assertEqual(r2.status_code, 200)
        self.assertEqual(r2.json()["status"], "unsupported")


if __name__ == "__main__":
    unittest.main(verbosity=2)
