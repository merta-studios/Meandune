#!/usr/bin/env python3
"""Select an available iOS simulator, or create one for the test job.

The script intentionally uses only the Xcode command-line tools and Python's
standard library. Diagnostics go to stderr; stdout contains only the UDID on
success so the calling workflow can capture it.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from typing import Any


UUID_RE = re.compile(
    r"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-"
    r"[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}"
)
RUNTIME_RE = re.compile(r"com\.apple\.CoreSimulator\.SimRuntime\.iOS-[A-Za-z0-9-]+")
DEVICE_TYPE_RE = re.compile(
    r"com\.apple\.CoreSimulator\.SimDeviceType\.[A-Za-z0-9-]+"
)


def run(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(args, text=True, capture_output=True, check=False)


def collect_json_devices(value: Any, candidates: list[tuple[str, str]]) -> None:
    """Handle both the old runtimes wrapper and the current devices map."""
    if isinstance(value, dict):
        if "udid" in value and "name" in value and "deviceTypeIdentifier" in value:
            name = str(value["name"])
            device_type = str(value["deviceTypeIdentifier"])
            is_ios_device = (
                name.startswith(("iPad", "iPhone"))
                or "SimDeviceType.iPad" in device_type
                or "SimDeviceType.iPhone" in device_type
            )
            if is_ios_device and value.get("isAvailable", True):
                candidates.append((name, str(value["udid"])))
        for child in value.values():
            collect_json_devices(child, candidates)
    elif isinstance(value, list):
        for child in value:
            collect_json_devices(child, candidates)


def json_candidates() -> list[tuple[str, str]]:
    result = run("xcrun", "simctl", "list", "devices", "available", "--json")
    if result.returncode != 0:
        print(result.stderr, file=sys.stderr)
        return []
    try:
        data = json.loads(result.stdout)
    except json.JSONDecodeError as error:
        print(f"simctl JSON konnte nicht gelesen werden: {error}", file=sys.stderr)
        print(result.stdout, file=sys.stderr)
        return []
    candidates: list[tuple[str, str]] = []
    # Only inspect device collections. Other top-level collections can contain
    # device-pair UDIDs, which are not bootable simulator device identifiers.
    device_data = data.get("devices")
    if device_data is None:
        device_data = [
            runtime.get("devices", {})
            for runtime in data.get("runtimes", [])
            if isinstance(runtime, dict)
        ]
    collect_json_devices(device_data, candidates)
    return candidates


def text_candidates() -> list[tuple[str, str]]:
    result = run("xcrun", "simctl", "list", "devices", "available")
    if result.returncode != 0:
        print(result.stderr, file=sys.stderr)
        return []
    candidates: list[tuple[str, str]] = []
    for line in result.stdout.splitlines():
        if "iPad" not in line and "iPhone" not in line:
            continue
        if "unavailable" in line.lower():
            continue
        match = UUID_RE.search(line)
        if match:
            candidates.append((line.strip(), match.group(0)))
    return candidates


def preferred(candidates: list[tuple[str, str]]) -> tuple[str, str] | None:
    unique = list(dict.fromkeys(candidates))
    if not unique:
        return None
    unique.sort(key=lambda item: (not item[0].startswith("iPad"), item[0]))
    return unique[0]


def identifiers(output: str, pattern: re.Pattern[str]) -> list[str]:
    result: list[str] = []
    for line in output.splitlines():
        if "unavailable" in line.lower():
            continue
        result.extend(match.group(0) for match in pattern.finditer(line))
    return result


def create_simulator() -> str | None:
    runtimes = run("xcrun", "simctl", "list", "runtimes")
    runtime_ids = identifiers(runtimes.stdout, RUNTIME_RE)
    if not runtime_ids:
        print("Keine iOS-Runtime gefunden; Xcode-Plattform wird geladen.", file=sys.stderr)
        download = run("xcodebuild", "-downloadPlatform", "iOS")
        print(download.stdout, file=sys.stderr)
        print(download.stderr, file=sys.stderr)
        if download.returncode != 0:
            return None
        runtimes = run("xcrun", "simctl", "list", "runtimes")
        runtime_ids = identifiers(runtimes.stdout, RUNTIME_RE)
    if not runtime_ids:
        print("Nach dem Laden bleibt keine iOS-Runtime verfügbar.", file=sys.stderr)
        return None

    device_types = run("xcrun", "simctl", "list", "devicetypes")
    type_lines = [
        line for line in device_types.stdout.splitlines()
        if "iPad" in line and DEVICE_TYPE_RE.search(line)
    ]
    if not type_lines:
        type_lines = [
            line for line in device_types.stdout.splitlines()
            if "iPhone" in line and DEVICE_TYPE_RE.search(line)
        ]
    if not type_lines:
        print("Kein iPad-/iPhone-Gerätetyp gefunden.", file=sys.stderr)
        return None
    device_type = DEVICE_TYPE_RE.search(type_lines[0])
    if device_type is None:
        return None

    name = "Meandune CI Tests"
    created = run("xcrun", "simctl", "create", name, device_type.group(0), runtime_ids[0])
    if created.returncode != 0:
        print(created.stdout, file=sys.stderr)
        print(created.stderr, file=sys.stderr)
        return None
    match = UUID_RE.search(created.stdout)
    if match:
        return match.group(0)

    # Some simctl versions print the new UDID only in the device listing.
    listed = run("xcrun", "simctl", "list", "devices")
    for line in listed.stdout.splitlines():
        if name in line:
            match = UUID_RE.search(line)
            if match:
                return match.group(0)
    print(created.stdout, file=sys.stderr)
    return None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--create",
        action="store_true",
        help="Immer einen frischen Simulator erstellen statt einen vorhandenen zu verwenden.",
    )
    args = parser.parse_args()

    if not args.create:
        candidates = json_candidates()
        if not candidates:
            candidates = text_candidates()
        selected = preferred(candidates)
        if selected is not None:
            print(f"Ausgewählt: {selected[0]}", file=sys.stderr)
            print(selected[1])
            return 0
        print("Kein verfügbarer Simulator; versuche, einen iPad-Simulator zu erstellen.", file=sys.stderr)
    else:
        print("Erstelle einen frischen iPad-Simulator für den CI-Lauf.", file=sys.stderr)

    udid = create_simulator()
    if udid is None:
        print("::error::Kein iOS-Simulator konnte bereitgestellt werden.", file=sys.stderr)
        return 1
    print(f"Erstellt: {udid}", file=sys.stderr)
    print(udid)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
