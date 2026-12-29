#!/usr/bin/env python3
"""Prüft das Meandune-Grundgerüst ohne externe Python-Pakete."""

from pathlib import Path
import json
import plistlib


ROOT = Path(__file__).resolve().parents[1]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(f"FEHLER: {message}")


def main() -> None:
    required_files = (
        "AGENTS.md",
        "VERSION",
        "scripts/version.py",
        "scripts/test_version.py",
        "Meandune/MeanduneApp.swift",
        "Meandune/ContentView.swift",
        "Meandune/ToolbarView.swift",
        "Meandune/ToolbarDockGeometry.swift",
        "Meandune/PencilReflectionGeometry.swift",
        "Meandune/PencilReflectionRasterizer.swift",
        "Meandune/Assets.xcassets/Contents.json",
        "Meandune/Icons/Source/PlatzhalterIcon.PNG",
        "Meandune/Info.plist",
        "Meandune/PencilPro/PencilReflectionTip.bin",
        "Meandune/PencilPro/PencilReflectionShaft.bin",
        "Meandune/PencilPro/apple_pencil_pro_albedo.png",
        "Meandune.xcodeproj/project.pbxproj",
        "Meandune.xcodeproj/xcshareddata/xcschemes/Meandune.xcscheme",
        ".github/workflows/00-ipa.yml",
    )
    for relative_path in required_files:
        require((ROOT / relative_path).is_file(), f"Datei fehlt: {relative_path}")

    with (ROOT / "Meandune/Info.plist").open("rb") as plist_file:
        info = plistlib.load(plist_file)
    require(info.get("CFBundlePackageType") == "APPL", "Info.plist ist kein App-Paket.")
    require("UILaunchScreen" in info, "UILaunchScreen fehlt in Info.plist.")

    project = (ROOT / "Meandune.xcodeproj/project.pbxproj").read_text(encoding="utf-8")
    require(
        'productType = "com.apple.product-type.application";' in project,
        "Das Xcode-Projekt enthält kein App-Target.",
    )
    require(
        'TARGETED_DEVICE_FAMILY = "2";' in project,
        "Das App-Target ist nicht auf iPad ausgerichtet.",
    )
    for filename in ("MeanduneApp.swift", "ContentView.swift", "ToolbarView.swift"):
        require(f"path = {filename};" in project, f"{filename} ist nicht im Xcode-Projekt referenziert.")
    require("path = Assets.xcassets;" in project, "Der Asset-Katalog ist nicht im Xcode-Projekt referenziert.")
    for filename in (
        "PencilReflectionTip.bin",
        "PencilReflectionShaft.bin",
        "apple_pencil_pro_albedo.png",
    ):
        require(f"path = {filename};" in project, f"{filename} ist nicht im Xcode-Projekt referenziert.")
        require(f"{filename} in Resources" in project, f"{filename} fehlt in den App-Ressourcen.")

    for filename in ("PencilReflectionTip.bin", "PencilReflectionShaft.bin"):
        geometry = (ROOT / "Meandune/PencilPro" / filename).read_bytes()
        require(geometry.startswith(b"PNC3"), f"{filename} hat einen ungültigen PNC3-Header.")
    texture = (ROOT / "Meandune/PencilPro/apple_pencil_pro_albedo.png").read_bytes()
    require(texture.startswith(b"\x89PNG\r\n\x1a\n"), "Die Pencil-Albedo-Textur ist kein PNG.")

    for swift_file in (ROOT / "Meandune").glob("*.swift"):
        require(
            "Image(systemName:" not in swift_file.read_text(encoding="utf-8"),
            f"Apple-SF-Symbol verwendet: {swift_file.relative_to(ROOT)}.",
        )

    asset_catalog = ROOT / "Meandune/Assets.xcassets"
    for contents_file in asset_catalog.glob("*.imageset/Contents.json"):
        contents = json.loads(contents_file.read_text(encoding="utf-8"))
        for image in contents.get("images", []):
            asset_file = contents_file.parent / image["filename"]
            require(asset_file.is_file(), f"Asset-datei fehlt: {asset_file.relative_to(ROOT)}.")

    scheme = (ROOT / "Meandune.xcodeproj/xcshareddata/xcschemes/Meandune.xcscheme").read_text(
        encoding="utf-8"
    )
    require('BlueprintName = "Meandune"' in scheme, "Das gemeinsame Scheme ist unvollständig.")

    for filename in (
        "ToolbarDockGeometry.swift",
        "PencilReflectionGeometry.swift",
        "PencilReflectionRasterizer.swift",
    ):
        require(
            f"path = {filename};" in project
            and f"{filename} in Sources" in project,
            f"{filename} fehlt im Xcode-App-Target.",
        )
    rasterizer = (ROOT / "Meandune/PencilReflectionRasterizer.swift").read_text(encoding="utf-8")
    require(
        "import CoreGraphics" in rasterizer or "import UIKit" in rasterizer,
        "Der PNC3-Rasterizer benötigt Core Graphics.",
    )

    print("Repository-Struktur, Info.plist und Xcode-Referenzen sind in Ordnung.")


if __name__ == "__main__":
    main()
