"""Configuration settings for the NatureVerse AI backend."""

from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
MODELS_DIR = BASE_DIR / "models"
CACHE_DIR = BASE_DIR / "cache"
CACHE_DIR.mkdir(parents=True, exist_ok=True)

ALLOWED_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}
ALLOWED_MIME_TYPES = {
    "image/jpeg",
    "image/jpg",
    "image/png",
    "image/webp",
    "image/bmp",
}

MAX_IMAGE_SIZE_BYTES = 15 * 1024 * 1024  # 15 MB
MIN_IMAGE_DIMENSION = 64

# Quality thresholds (tuned so shallow depth-of-field nature photos are not falsely rejected)
MIN_CENTER_LAPLACIAN_VAR = 12.0
MIN_STD_DEV_LUMA = 8.0
MIN_MEAN_LUMA = 10.0
MAX_MEAN_LUMA = 250.0

# Model decision thresholds
MIN_NATURE_PROB = 0.40
MIN_IDENTIFICATION_CONFIDENCE = 0.22
MIN_LEAF_PROB = 0.40
MIN_DISEASE_CONFIDENCE = 0.35

DEFAULT_HOST = "0.0.0.0"
DEFAULT_PORT = 8000
