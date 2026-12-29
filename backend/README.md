# NatureVerse AI Backend (FastAPI + PyTorch)

This backend powers real-time AI inference for the NatureVerse Flutter application:
1. **Plant & Animal Identification** (`/api/v1/identify`, `/api/v1/identify/plant`, `/api/v1/identify/animal`)
2. **Plant Disease Detection** (`/api/v1/disease/detect`)

## Pretrained AI Models (stored in `backend/models/`)
- `openai/clip-vit-base-patch32` (`backend/models/clip-vit-base-patch32`): Visual domain gating (plant vs. animal vs. non-nature; plant leaf vs. non-leaf) and general leaf health check.
- `imageomics/bioclip` (`backend/models/bioclip`): BioCLIP ViT-B/16 foundation model trained on TreeOfLife-10M for broad plant, animal, bird, insect, reptile, amphibian, and marine species identification.
- `PlantNet/mobilenetv4-conv-s-plantclef2024` (`backend/models/plantnet-mobilenetv4`): MobileNetV4-Conv-S botanical classifier covering 7,806 plant species.
- `rodynaemad/plant-disease-dinov2-small` (`backend/models/plant-disease-dinov2`): DINOv2-small fine-tuned on 38 PlantVillage crop disease and healthy leaf classes.
- `linkanjarad/mobilenet_v2_1.0_224-plant-disease-identification` (`backend/models/plant-disease-mobilenetv2`): MobileNetV2 fine-tuned on 38 PlantVillage classes (ensembled with DINOv2).
- `wambugu71/crop_leaf_diseases_vit` (`backend/models/crop-leaf-diseases-vit`): ViT model extending coverage to Wheat (brown rust, yellow rust, healthy) and Rice (blast, brown spot, hispa, healthy).

## Installation

```powershell
cd c:\users\fizza\AndroidStudioProjects\Nature_Verse\backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

If `backend/models/` is empty (e.g., on a fresh clone), download the pretrained models:

```powershell
python scripts\download_models.py
```

## Running the Backend

```powershell
cd c:\users\fizza\AndroidStudioProjects\Nature_Verse\backend
uvicorn app:app --host 0.0.0.0 --port 8000
```

Verify the server is healthy:

```powershell
curl http://127.0.0.1:8000/health
```

## Networking for Android Emulator & Physical Devices

- **Android Emulator**: Automatically connects via `http://10.0.2.2:8000`.
- **Physical Android Device (Same Wi-Fi LAN)**: Ensure Windows Firewall allows inbound TCP port `8000`, and verify your PC's IPv4 address in `lib/services/api_config.dart` (`devLanBaseUrl`, currently `http://10.141.20.11:8000`).
- **Physical Android Device via USB**: Run `adb reverse tcp:8000 tcp:8000` so the phone can reach `http://127.0.0.1:8000`.
- **Deployed / Cloud Backend**: Pass `--dart-define=NATUREVERSE_API_URL=https://your-backend-domain.com` when building/running Flutter.
