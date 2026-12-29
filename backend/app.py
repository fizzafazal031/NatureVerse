"""FastAPI AI inference backend for NatureVerse."""

from contextlib import asynccontextmanager
import logging
import time
from typing import Any, Dict

from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from config import DEFAULT_HOST, DEFAULT_PORT
from services.ai_models import engine
from services.image_validator import ImageValidationError, validate_and_decode_image

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger("natureverse.api")

START_TIME = time.time()


@asynccontextmanager
async def lifespan(_app: FastAPI):
    logger.info("Starting NatureVerse AI backend and loading pretrained models...")
    engine.load_all()
    logger.info("NatureVerse AI backend ready.")
    yield


app = FastAPI(
    title="NatureVerse AI Backend",
    description="Real-time Plant & Animal Identification and Plant Disease Detection API",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.exception_handler(ImageValidationError)
async def image_validation_exception_handler(_request, exc: ImageValidationError):
    return JSONResponse(
        status_code=exc.status_code,
        content={
            "status": "error",
            "code": exc.code,
            "message": exc.message,
        },
    )


async def _read_and_validate(file: UploadFile):
    raw_bytes = await file.read()
    return validate_and_decode_image(
        raw_bytes=raw_bytes,
        filename=file.filename,
        content_type=file.content_type,
    )


@app.get("/health")
def health_check() -> Dict[str, Any]:
    return {
        "status": "ok" if engine.ready else "loading",
        "ready": engine.ready,
        "uptime_seconds": round(time.time() - START_TIME, 1),
        "models": engine.loaded_models_info(),
    }


@app.post("/api/v1/identify")
async def identify_nature(file: UploadFile = File(...)) -> Dict[str, Any]:
    """Identify a plant or animal species from an uploaded image."""
    if not engine.ready:
        raise HTTPException(status_code=503, detail="AI models are still loading. Please retry shortly.")
    validated = await _read_and_validate(file)
    return engine.identify_nature(validated, domain_hint=None)


@app.post("/api/v1/identify/plant")
async def identify_plant(file: UploadFile = File(...)) -> Dict[str, Any]:
    """Identify a plant species from an uploaded image."""
    if not engine.ready:
        raise HTTPException(status_code=503, detail="AI models are still loading. Please retry shortly.")
    validated = await _read_and_validate(file)
    return engine.identify_nature(validated, domain_hint="plant")


@app.post("/api/v1/identify/animal")
async def identify_animal(file: UploadFile = File(...)) -> Dict[str, Any]:
    """Identify an animal species from an uploaded image."""
    if not engine.ready:
        raise HTTPException(status_code=503, detail="AI models are still loading. Please retry shortly.")
    validated = await _read_and_validate(file)
    return engine.identify_nature(validated, domain_hint="animal")


@app.post("/api/v1/disease/detect")
async def detect_plant_disease(file: UploadFile = File(...)) -> Dict[str, Any]:
    """Detect plant leaf diseases (or healthy leaf status) from an uploaded image."""
    if not engine.ready:
        raise HTTPException(status_code=503, detail="AI models are still loading. Please retry shortly.")
    validated = await _read_and_validate(file)
    return engine.detect_disease(validated)


if __name__ == "__main__":
    import uvicorn

    uvicorn.run("app:app", host=DEFAULT_HOST, port=DEFAULT_PORT, reload=False)
