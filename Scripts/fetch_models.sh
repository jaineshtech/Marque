#!/usr/bin/env bash
# Download Apple YOLOv3TinyInt8LUT and prepare Cars196 classifier.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ML_DIR="$ROOT/Marque/ML"
TMP_DIR="$ROOT/Scripts/.model_cache"
mkdir -p "$ML_DIR" "$TMP_DIR"

YOLO_URL="https://ml-assets.apple.com/coreml/models/Image/ObjectDetection/YOLOv3Tiny/YOLOv3TinyInt8LUT.mlmodel"
YOLO_OUT="$ML_DIR/YOLOv3TinyInt8LUT.mlmodel"

echo "==> Fetching YOLOv3TinyInt8LUT…"
if [[ -f "$YOLO_OUT" ]]; then
  echo "    already present: $YOLO_OUT"
else
  curl -L --fail --progress-bar -o "$YOLO_OUT" "$YOLO_URL"
  echo "    saved $YOLO_OUT"
fi

echo "==> Fetching / converting Cars196 classifier…"
python3 "$ROOT/Scripts/convert_cars196.py" \
  --cache-dir "$TMP_DIR" \
  --output-dir "$ML_DIR"

echo "==> Done. Models in $ML_DIR"
ls -lh "$ML_DIR"
