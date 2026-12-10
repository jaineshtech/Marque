#!/usr/bin/env python3
"""Convert Hugging Face zededa/resnet50-cars ONNX to a Core ML package.

coremltools 8+ no longer converts ONNX directly, so we go ONNX → Torch → Core ML.
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

HF_REPO = "zededa/resnet50-cars"
ONNX_CANDIDATES = [
    "resnet50_cars_enhanced.onnx",
    "resnet50_cars.onnx",
    "model.onnx",
    "resnet50.onnx",
]


def ensure_deps() -> None:
    missing = []
    for mod, pip_name in [
        ("coremltools", "coremltools"),
        ("onnx", "onnx"),
        ("torch", "torch"),
        ("onnx2torch", "onnx2torch"),
        ("PIL", "Pillow"),
        ("huggingface_hub", "huggingface_hub"),
    ]:
        try:
            __import__(mod)
        except ImportError:
            missing.append(pip_name)
    if missing:
        print(f"Installing: {', '.join(missing)}")
        subprocess.check_call(
            [sys.executable, "-m", "pip", "install", "--quiet", *missing]
        )


def stanford_cars_labels() -> list[str]:
    """196 Stanford Cars class names sorted in ASCII order to match zededa/stanford-cars (imagefolder)."""
    return sorted([
        "AM General Hummer SUV 2000",
        "Acura RL Sedan 2012",
        "Acura TL Sedan 2012",
        "Acura TL Type-S 2008",
        "Acura TSX Sedan 2012",
        "Acura Integra Type R 2001",
        "Acura ZDX Hatchback 2012",
        "Aston Martin V8 Vantage Convertible 2012",
        "Aston Martin V8 Vantage Coupe 2012",
        "Aston Martin Virage Convertible 2012",
        "Aston Martin Virage Coupe 2012",
        "Audi RS 4 Convertible 2008",
        "Audi A5 Coupe 2012",
        "Audi TTS Coupe 2012",
        "Audi R8 Coupe 2012",
        "Audi V8 Sedan 1994",
        "Audi 100 Sedan 1994",
        "Audi 100 Wagon 1994",
        "Audi TT Hatchback 2011",
        "Audi S6 Sedan 2011",
        "Audi S5 Convertible 2012",
        "Audi S5 Coupe 2012",
        "Audi S4 Sedan 2012",
        "Audi S4 Sedan 2007",
        "Audi TT RS Coupe 2012",
        "BMW ActiveHybrid 5 Sedan 2012",
        "BMW 1 Series Convertible 2012",
        "BMW 1 Series Coupe 2012",
        "BMW 3 Series Sedan 2012",
        "BMW 3 Series Wagon 2012",
        "BMW 6 Series Convertible 2007",
        "BMW X5 SUV 2007",
        "BMW X6 SUV 2012",
        "BMW M3 Coupe 2012",
        "BMW M5 Sedan 2010",
        "BMW M6 Convertible 2010",
        "BMW X3 SUV 2012",
        "BMW Z4 Convertible 2012",
        "Bentley Continental Supersports Conv. Convertible 2012",
        "Bentley Arnage Sedan 2009",
        "Bentley Mulsanne Sedan 2011",
        "Bentley Continental GT Coupe 2012",
        "Bentley Continental GT Coupe 2007",
        "Bentley Continental Flying Spur Sedan 2007",
        "Bugatti Veyron 16.4 Convertible 2009",
        "Bugatti Veyron 16.4 Coupe 2009",
        "Buick Regal GS 2012",
        "Buick Rainier SUV 2007",
        "Buick Verano Sedan 2012",
        "Buick Enclave SUV 2012",
        "Cadillac CTS-V Sedan 2012",
        "Cadillac SRX SUV 2012",
        "Cadillac Escalade EXT Crew Cab 2007",
        "Chevrolet Silverado 1500 Hybrid Crew Cab 2012",
        "Chevrolet Corvette Convertible 2012",
        "Chevrolet Corvette ZR1 2012",
        "Chevrolet Corvette Ron Fellows Edition Z06 2007",
        "Chevrolet Traverse SUV 2012",
        "Chevrolet Camaro Convertible 2012",
        "Chevrolet HHR SS 2010",
        "Chevrolet Impala Sedan 2007",
        "Chevrolet Tahoe Hybrid SUV 2012",
        "Chevrolet Sonic Sedan 2012",
        "Chevrolet Express Cargo Van 2007",
        "Chevrolet Avalanche Crew Cab 2012",
        "Chevrolet Cobalt SS 2010",
        "Chevrolet Malibu Hybrid Sedan 2010",
        "Chevrolet TrailBlazer SS 2009",
        "Chevrolet Silverado 2500HD Regular Cab 2012",
        "Chevrolet Silverado 1500 Classic Extended Cab 2007",
        "Chevrolet Express Van 2007",
        "Chevrolet Monte Carlo Coupe 2007",
        "Chevrolet Malibu Sedan 2007",
        "Chevrolet Silverado 1500 Extended Cab 2012",
        "Chevrolet Silverado 1500 Regular Cab 2012",
        "Chrysler Aspen SUV 2009",
        "Chrysler Sebring Convertible 2010",
        "Chrysler Town and Country Minivan 2012",
        "Chrysler 300 SRT-8 2010",
        "Chrysler Crossfire Convertible 2008",
        "Chrysler PT Cruiser Convertible 2008",
        "Daewoo Nubira Wagon 2002",
        "Dodge Caliber Wagon 2012",
        "Dodge Caliber Wagon 2007",
        "Dodge Caravan Minivan 1997",
        "Dodge Ram Pickup 3500 Crew Cab 2010",
        "Dodge Ram Pickup 3500 Quad Cab 2009",
        "Dodge Sprinter Cargo Van 2009",
        "Dodge Journey SUV 2012",
        "Dodge Dakota Crew Cab 2010",
        "Dodge Dakota Club Cab 2007",
        "Dodge Magnum Wagon 2008",
        "Dodge Challenger SRT8 2011",
        "Dodge Durango SUV 2012",
        "Dodge Durango SUV 2007",
        "Dodge Charger Sedan 2012",
        "Dodge Charger SRT-8 2009",
        "Eagle Talon Hatchback 1998",
        "FIAT 500 Abarth 2012",
        "FIAT 500 Convertible 2012",
        "Ferrari FF Coupe 2012",
        "Ferrari California Convertible 2012",
        "Ferrari 458 Italia Convertible 2012",
        "Ferrari 458 Italia Coupe 2012",
        "Fisker Karma Sedan 2012",
        "Ford F-450 Super Duty Crew Cab 2012",
        "Ford Mustang Convertible 2007",
        "Ford Freestar Minivan 2007",
        "Ford Expedition EL SUV 2009",
        "Ford Edge SUV 2012",
        "Ford Ranger SuperCab 2011",
        "Ford GT Coupe 2006",
        "Ford F-150 Regular Cab 2012",
        "Ford F-150 Regular Cab 2007",
        "Ford Focus Sedan 2007",
        "Ford E-Series Wagon Van 2012",
        "Ford Fiesta Sedan 2012",
        "GMC Terrain SUV 2012",
        "GMC Savana Van 2012",
        "GMC Yukon Hybrid SUV 2012",
        "GMC Acadia SUV 2012",
        "GMC Canyon Extended Cab 2012",
        "Geo Metro Convertible 1993",
        "HUMMER H3T Crew Cab 2010",
        "HUMMER H2 SUT Crew Cab 2009",
        "Honda Odyssey Minivan 2012",
        "Honda Odyssey Minivan 2007",
        "Honda Accord Coupe 2012",
        "Honda Accord Sedan 2012",
        "Hyundai Veloster Hatchback 2012",
        "Hyundai Santa Fe SUV 2012",
        "Hyundai Tucson SUV 2012",
        "Hyundai Veracruz SUV 2012",
        "Hyundai Sonata Hybrid Sedan 2012",
        "Hyundai Elantra Sedan 2007",
        "Hyundai Accent Sedan 2012",
        "Hyundai Genesis Sedan 2012",
        "Hyundai Sonata Sedan 2012",
        "Hyundai Elantra Touring Hatchback 2012",
        "Hyundai Azera Sedan 2012",
        "Infiniti G Coupe IPL 2012",
        "Infiniti QX56 SUV 2011",
        "Isuzu Ascender SUV 2008",
        "Jaguar XK XKR 2012",
        "Jeep Patriot SUV 2012",
        "Jeep Wrangler SUV 2012",
        "Jeep Liberty SUV 2012",
        "Jeep Grand Cherokee SUV 2012",
        "Jeep Compass SUV 2012",
        "Lamborghini Reventon Coupe 2008",
        "Lamborghini Aventador Coupe 2012",
        "Lamborghini Gallardo LP 570-4 Superleggera 2012",
        "Lamborghini Diablo Coupe 2001",
        "Land Rover Range Rover SUV 2012",
        "Land Rover LR2 SUV 2012",
        "Lincoln Town Car Sedan 2011",
        "MINI Cooper Roadster Convertible 2012",
        "Maybach Landaulet Convertible 2012",
        "Mazda Tribute SUV 2011",
        "McLaren MP4-12C Coupe 2012",
        "Mercedes-Benz 300-Class Convertible 1993",
        "Mercedes-Benz C-Class Sedan 2012",
        "Mercedes-Benz SL-Class Coupe 2009",
        "Mercedes-Benz E-Class Sedan 2012",
        "Mercedes-Benz S-Class Sedan 2012",
        "Mercedes-Benz Sprinter Van 2012",
        "Mitsubishi Lancer Sedan 2012",
        "Nissan Leaf Hatchback 2012",
        "Nissan NV Passenger Van 2012",
        "Nissan Juke Hatchback 2012",
        "Nissan 240SX Coupe 1998",
        "Plymouth Neon Coupe 1999",
        "Porsche Panamera Sedan 2012",
        "Ram C/V Cargo Van Minivan 2012",
        "Rolls-Royce Phantom Drophead Coupe Convertible 2012",
        "Rolls-Royce Ghost Sedan 2012",
        "Rolls-Royce Phantom Sedan 2012",
        "Scion xD Hatchback 2012",
        "Spyker C8 Convertible 2009",
        "Spyker C8 Coupe 2009",
        "Suzuki Aerio Sedan 2007",
        "Suzuki Kizashi Sedan 2012",
        "Suzuki SX4 Hatchback 2012",
        "Suzuki SX4 Sedan 2012",
        "Tesla Model S Sedan 2012",
        "Toyota Sequoia SUV 2012",
        "Toyota Camry Sedan 2012",
        "Toyota Corolla Sedan 2012",
        "Toyota 4Runner SUV 2012",
        "Volkswagen Golf Hatchback 2012",
        "Volkswagen Golf Hatchback 1991",
        "Volkswagen Beetle Hatchback 2012",
        "Volvo C30 Hatchback 2012",
        "Volvo 240 Sedan 1993",
        "Volvo XC90 SUV 2007",
        "smart fortwo Convertible 2012",
    ])


def download_onnx(cache_dir: Path) -> Path:
    cache_dir.mkdir(parents=True, exist_ok=True)
    for name in ONNX_CANDIDATES:
        local = cache_dir / name
        if local.exists():
            return local

    from huggingface_hub import hf_hub_download, list_repo_files
    files = list_repo_files(HF_REPO)
    onnx_files = [f for f in files if f.endswith(".onnx")]
    print(f"    HF files with .onnx: {onnx_files or '(none)'}")

    chosen = None
    for name in ONNX_CANDIDATES:
        if name in files:
            chosen = name
            break
    if chosen is None and onnx_files:
        chosen = onnx_files[0]
    if chosen is None:
        raise SystemExit(f"No ONNX file found in {HF_REPO}. Available: {files[:40]}")

    path = hf_hub_download(repo_id=HF_REPO, filename=chosen, local_dir=str(cache_dir))
    return Path(path)


def convert(onnx_path: Path, output_dir: Path) -> Path:
    import coremltools as ct
    import torch
    import torch.nn as nn
    from onnx2torch import convert as onnx_to_torch

    labels = stanford_cars_labels()
    assert len(labels) == 196, len(labels)

    class PreprocessResNet(nn.Module):
        def __init__(self, backbone: nn.Module) -> None:
            super().__init__()
            self.backbone = backbone
            self.register_buffer(
                "mean", torch.tensor([0.485, 0.456, 0.406]).view(1, 3, 1, 1)
            )
            self.register_buffer(
                "std", torch.tensor([0.229, 0.224, 0.225]).view(1, 3, 1, 1)
            )

        def forward(self, x: torch.Tensor) -> torch.Tensor:
            x = (x - self.mean) / self.std
            logits = self.backbone(x)
            return torch.softmax(logits, dim=1)

    print(f"    Converting {onnx_path} → Torch → Core ML…")
    backbone = onnx_to_torch(str(onnx_path))
    backbone.eval()
    model = PreprocessResNet(backbone)
    model.eval()

    example = torch.rand(1, 3, 224, 224)
    traced = torch.jit.trace(model, example)

    image_input = ct.ImageType(
        name="input",
        shape=(1, 3, 224, 224),
        scale=1.0 / 255.0,
        bias=[0, 0, 0],
        color_layout=ct.colorlayout.RGB,
        channel_first=True,
    )

    mlmodel = ct.convert(
        traced,
        inputs=[image_input],
        outputs=[ct.TensorType(name="output")],
        classifier_config=ct.ClassifierConfig(class_labels=labels),
        minimum_deployment_target=ct.target.iOS16,
        convert_to="mlprogram",
    )

    output_dir.mkdir(parents=True, exist_ok=True)
    out_package = output_dir / "Cars196.mlpackage"
    if out_package.exists():
        shutil.rmtree(out_package)
    mlmodel.save(str(out_package))
    print(f"    saved {out_package}")
    return out_package


def write_labels_json(output_dir: Path) -> None:
    path = output_dir / "cars196_labels.json"
    path.write_text(json.dumps(stanford_cars_labels(), indent=2), encoding="utf-8")
    print(f"    wrote {path}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--cache-dir", type=Path, required=True)
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()

    package = args.output_dir / "Cars196.mlpackage"
    model = args.output_dir / "Cars196.mlmodel"
    if not args.force and (package.exists() or model.exists()):
        print("    Cars196 already present — skipping convert")
        write_labels_json(args.output_dir)
        return

    ensure_deps()
    onnx_path = download_onnx(args.cache_dir)
    convert(onnx_path, args.output_dir)
    write_labels_json(args.output_dir)


if __name__ == "__main__":
    main()
