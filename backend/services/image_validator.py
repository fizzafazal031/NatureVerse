"""Image upload validation and visual quality checks."""

from dataclasses import dataclass
from io import BytesIO
from pathlib import Path
from typing import Optional

import cv2
import numpy as np
from PIL import Image, ImageOps, UnidentifiedImageError

from config import (
    ALLOWED_EXTENSIONS,
    ALLOWED_MIME_TYPES,
    MAX_IMAGE_SIZE_BYTES,
    MAX_MEAN_LUMA,
    MIN_CENTER_LAPLACIAN_VAR,
    MIN_IMAGE_DIMENSION,
    MIN_MEAN_LUMA,
    MIN_STD_DEV_LUMA,
)


class ImageValidationError(Exception):
    """Raised when an uploaded image fails format, size, or decoding checks."""

    def __init__(self, message: str, status_code: int = 400, code: str = "invalid_image"):
        super().__init__(message)
        self.message = message
        self.status_code = status_code
        self.code = code


@dataclass
class ValidatedImage:
    image: Image.Image
    width: int
    height: int
    laplacian_var: float
    mean_luma: float
    std_luma: float
    quality_ok: bool
    quality_issue: Optional[str] = None


def validate_and_decode_image(
    raw_bytes: bytes,
    filename: Optional[str] = None,
    content_type: Optional[str] = None,
) -> ValidatedImage:
    """Validate uploaded bytes, normalize EXIF orientation, and assess image quality."""
    if not raw_bytes:
        raise ImageValidationError("Uploaded file is empty. Please select a valid image.")

    if len(raw_bytes) > MAX_IMAGE_SIZE_BYTES:
        raise ImageValidationError(
            "Image file is too large (max 15 MB). Please choose a smaller image.",
            status_code=413,
            code="image_too_large",
        )

    if filename:
        ext = Path(filename).suffix.lower()
        if ext and ext not in ALLOWED_EXTENSIONS:
            raise ImageValidationError(
                f"Unsupported image format '{ext}'. Please upload a JPG, PNG, WEBP, or BMP image.",
                status_code=415,
                code="unsupported_media_type",
            )

    if content_type and content_type.lower() not in ALLOWED_MIME_TYPES:
        # Allow application/octet-stream when Flutter MultipartFile doesn't infer MIME,
        # but still verify actual image bytes via PIL below.
        if content_type.lower() != "application/octet-stream":
            raise ImageValidationError(
                f"Unsupported content type '{content_type}'. Please upload a valid image.",
                status_code=415,
                code="unsupported_media_type",
            )

    try:
        img = Image.open(BytesIO(raw_bytes))
        img.verify()
        img = Image.open(BytesIO(raw_bytes))
        img = ImageOps.exif_transpose(img).convert("RGB")
    except (UnidentifiedImageError, OSError, ValueError) as exc:
        raise ImageValidationError(
            "Could not decode image file. Please ensure the file is a valid, uncorrupted photo."
        ) from exc

    width, height = img.size
    if width < MIN_IMAGE_DIMENSION or height < MIN_IMAGE_DIMENSION:
        raise ImageValidationError(
            f"Image resolution ({width}x{height}) is too low. Please upload a clearer photo (at least {MIN_IMAGE_DIMENSION}x{MIN_IMAGE_DIMENSION}).",
            status_code=422,
            code="low_resolution",
        )

    # Assess focus, contrast, and exposure on a normalized resize for consistent metrics
    np_rgb = np.array(img)
    gray = cv2.cvtColor(np_rgb, cv2.COLOR_RGB2GRAY)

    # Center 60% crop avoids rejecting sharp subjects over soft bokeh backgrounds
    ch_start, ch_end = int(height * 0.2), int(height * 0.8)
    cw_start, cw_end = int(width * 0.2), int(width * 0.8)
    center_gray = gray[ch_start:ch_end, cw_start:cw_end]
    if center_gray.size == 0:
        center_gray = gray

    center_resized = cv2.resize(center_gray, (224, 224), interpolation=cv2.INTER_AREA)
    laplacian_var = float(cv2.Laplacian(center_resized, cv2.CV_64F).var())
    mean_luma = float(np.mean(gray))
    std_luma = float(np.std(gray))

    quality_issue: Optional[str] = None
    if mean_luma < MIN_MEAN_LUMA:
        quality_issue = "The image is too dark. Please retake the photo in better lighting."
    elif mean_luma > MAX_MEAN_LUMA:
        quality_issue = "The image is overexposed or blank. Please capture a clearer photo."
    elif std_luma < MIN_STD_DEV_LUMA:
        quality_issue = "The image lacks visible detail or contrast. Please upload a clear photo of the subject."
    elif laplacian_var < MIN_CENTER_LAPLACIAN_VAR:
        quality_issue = "The image appears too blurry. Please hold the camera steady and retake the photo."

    return ValidatedImage(
        image=img,
        width=width,
        height=height,
        laplacian_var=round(laplacian_var, 2),
        mean_luma=round(mean_luma, 2),
        std_luma=round(std_luma, 2),
        quality_ok=quality_issue is None,
        quality_issue=quality_issue,
    )
