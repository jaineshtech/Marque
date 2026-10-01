# Marque on-device models

Place compiled Core ML models here (auto-included by the Xcode synchronized `Marque/` group).

## Required files

| File | Role |
|------|------|
| `YOLOv3TinyInt8LUT.mlmodel` | Live car / truck / bus detection (Apple COCO YOLO) |
| `Cars196.mlpackage` | Make / model / year classifier (Stanford Cars 196) |
| `cars196_labels.json` | Label list sidecar |

## Fetch

From the repo root:

```bash
chmod +x Scripts/fetch_models.sh
./Scripts/fetch_models.sh
```

Requires network, `curl`, and Python 3. The convert script installs `coremltools`, `torch`, `onnx`, `onnx2torch`, and `huggingface_hub` as needed, then converts Hugging Face `zededa/resnet50-cars` via **ONNX → Torch → Core ML** (coremltools 8+ no longer converts ONNX directly).

## Runtime

- Device: `VisionCarIdentifier` (detect → stabilize → classify)
- Simulator / missing models: `MockCarIdentifier`
