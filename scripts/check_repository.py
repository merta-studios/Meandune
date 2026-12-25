#!/usr/bin/env python3
"""Prüft das Meandune-Grundgerüst ohne externe Python-Pakete."""

from pathlib import Path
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
        "Meandune/Info.plist",
        "Meandune.xcodeproj/project.pbxproj",
        "Meandune.xcodeproj/xcshareddata/xcschemes/Meandune.xcscheme",
        ".github/workflows/ci.yml",
        ".github/workflows/repository-checks.yml",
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
    for filename in ("MeanduneApp.swift", "ContentView.swift"):
        require(f"path = {filename};" in project, f"{filename} ist nicht im Xcode-Projekt referenziert.")

    scheme = (ROOT / "Meandune.xcodeproj/xcshareddata/xcschemes/Meandune.xcscheme").read_text(
        encoding="utf-8"
    )
    require('BlueprintName = "Meandune"' in scheme, "Das gemeinsame Scheme ist unvollständig.")

    print("Repository-Struktur, Info.plist und Xcode-Referenzen sind in Ordnung.")


if __name__ == "__main__":
    main()
