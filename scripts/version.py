#!/usr/bin/env python3
"""Verwaltet Meandunes Beta-Version 0.0.0.N und synchronisiert Xcode."""

from __future__ import annotations

import argparse
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]
VERSION_FILE = ROOT / "VERSION"
PROJECT_FILE = ROOT / "Meandune.xcodeproj/project.pbxproj"
BETA_PATTERN = re.compile(r"^0\.0\.0\.([1-9][0-9]*)$")
MARKETING_PATTERN = re.compile(r"(MARKETING_VERSION = )[^;]+(;)")
BUILD_PATTERN = re.compile(r"(CURRENT_PROJECT_VERSION = )[^;]+(;)")


def parse_beta_version(value: str) -> int:
    """Gibt die letzte Zahl zurück und lehnt andere Versionsschemata ab."""
    match = BETA_PATTERN.fullmatch(value.strip())
    if not match:
        raise ValueError(
            "Bitte eine Beta-Version im Format 0.0.0.N verwenden; "
            "N muss eine positive Ganzzahl ohne führende Nullen sein."
        )
    return int(match.group(1))


def next_beta_version(value: str) -> str:
    """Erhöht ausschließlich die letzte Zahl, ohne künstliche Obergrenze."""
    return f"0.0.0.{parse_beta_version(value) + 1}"


def replace_xcode_versions(project: str, version: str) -> str:
    """Setzt MARKETING_VERSION und den zugehörigen Build in Debug und Release."""
    number = parse_beta_version(version)
    project, marketing_count = MARKETING_PATTERN.subn(
        lambda match: f"{match.group(1)}{version}{match.group(2)}", project
    )
    project, build_count = BUILD_PATTERN.subn(
        lambda match: f"{match.group(1)}{number}{match.group(2)}", project
    )
    if marketing_count != 2 or build_count != 2:
        raise ValueError(
            "Erwarte genau zwei Debug-/Release-Einträge für MARKETING_VERSION "
            "und CURRENT_PROJECT_VERSION."
        )
    return project


def read_version() -> str:
    value = VERSION_FILE.read_text(encoding="utf-8").strip()
    parse_beta_version(value)
    return value


def write_version(version: str) -> None:
    parse_beta_version(version)
    project = PROJECT_FILE.read_text(encoding="utf-8")
    updated_project = replace_xcode_versions(project, version)
    VERSION_FILE.write_text(f"{version}\n", encoding="utf-8")
    PROJECT_FILE.write_text(updated_project, encoding="utf-8")


def check() -> str:
    version = read_version()
    number = parse_beta_version(version)
    project = PROJECT_FILE.read_text(encoding="utf-8")
    if replace_xcode_versions(project, version) != project:
        raise ValueError("VERSION und die Xcode-Versionen sind nicht synchron.")
    return f"Beta-Version {version} und Xcode-Build {number} sind synchron."


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)
    subparsers.add_parser("show", help="Aktuelle Beta-Version ausgeben")
    subparsers.add_parser("bump", help="Nur die letzte Versionszahl um eins erhöhen")
    subparsers.add_parser("check", help="VERSION und Xcode-Werte prüfen")
    restore_parser = subparsers.add_parser(
        "restore", help="Eine ausdrücklich genannte Beta-Version exakt wiederherstellen"
    )
    restore_parser.add_argument("version", help="Vollständige Version, beispielsweise 0.0.0.1")
    args = parser.parse_args()

    try:
        if args.command == "show":
            print(read_version())
        elif args.command == "bump":
            old_version = read_version()
            new_version = next_beta_version(old_version)
            write_version(new_version)
            print(f"Beta-Version: {old_version} -> {new_version}")
        elif args.command == "check":
            print(check())
        elif args.command == "restore":
            version = args.version.strip()
            parse_beta_version(version)
            write_version(version)
            print(f"Exakt wiederhergestellt: {version}")
    except (OSError, ValueError) as error:
        parser.exit(1, f"FEHLER: {error}\n")


if __name__ == "__main__":
    main()
