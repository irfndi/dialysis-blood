#!/usr/bin/env python3
"""Regenerate the bundled MIT reference app/package lists and embedded data.

Sources (pinned commits):
  - Raphire/Win11Debloat: Config/Apps.json (MIT)
  - ChrisTitusTech/winutil: config/applications.json, config/appx.json (MIT)

Writes:
  corpora/win11debloat/{LICENSE,apps.tsv}
  corpora/winutil/{LICENSE,apps.tsv,appx.tsv}
  src/reference_data.blood

Usage: python3 scripts/sync-reference-lists.py [--offline DIR]
"""

from __future__ import annotations

import argparse
import json
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

WIN11DEBLOAT_COMMIT = "44f1731cbd5b5b45cd572c4faf2543194e4807c4"
WINUTIL_COMMIT = "aae45786e58737aa1eb8d6694d20100178a07895"

WIN11_BASE = f"https://raw.githubusercontent.com/Raphire/Win11Debloat/{WIN11DEBLOAT_COMMIT}"
WINUTIL_BASE = f"https://raw.githubusercontent.com/ChrisTitusTech/winutil/{WINUTIL_COMMIT}"


def fetch(url: str) -> bytes:
    with urllib.request.urlopen(url, timeout=30) as resp:
        return resp.read()


def clean(value) -> str:
    if isinstance(value, list):
        value = ",".join(str(v) for v in value)
    text = "" if value is None else str(value)
    return text.replace("\t", " ").replace("\r", " ").replace("\n", " ").replace('"""', "'''").strip()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--offline", help="directory with already-downloaded upstream files")
    args = ap.parse_args()
    cache = Path(args.offline) if args.offline else None

    def source(name: str, url: str) -> bytes:
        if cache is not None:
            return (cache / name).read_bytes()
        return fetch(url)

    win11_license = source("win11debloat-LICENSE", f"{WIN11_BASE}/LICENSE")
    win11_apps_raw = source("win11debloat-Apps.json", f"{WIN11_BASE}/Config/Apps.json")
    winutil_license = source("winutil-LICENSE", f"{WINUTIL_BASE}/LICENSE")
    winutil_apps_raw = source("winutil-applications.json", f"{WINUTIL_BASE}/config/applications.json")
    winutil_appx_raw = source("winutil-appx.json", f"{WINUTIL_BASE}/config/appx.json")

    win11_apps = json.loads(win11_apps_raw.decode("utf-8-sig"))
    winutil_apps = json.loads(winutil_apps_raw.decode("utf-8-sig"))
    winutil_appx = json.loads(winutil_appx_raw.decode("utf-8-sig"))

    win11_dir = ROOT / "corpora" / "win11debloat"
    winutil_dir = ROOT / "corpora" / "winutil"
    win11_dir.mkdir(parents=True, exist_ok=True)
    winutil_dir.mkdir(parents=True, exist_ok=True)
    (win11_dir / "LICENSE").write_bytes(win11_license)
    (winutil_dir / "LICENSE").write_bytes(winutil_license)

    win11_header = [
        "# Win11Debloat reference app list (read-only debloat reference)",
        "# Copyright (c) 2020 Raphire (https://github.com/Raphire)",
        "# License: MIT — see corpora/win11debloat/LICENSE",
        f"# Source: https://github.com/Raphire/Win11Debloat/blob/{WIN11DEBLOAT_COMMIT}/Config/Apps.json",
        f"# Upstream version: {win11_apps.get('Version', '')}; {len(win11_apps['Apps'])} App entries (Presets are not bundled)",
        "# Format: AppId<TAB>RemovalFunction<TAB>Recommendation<TAB>SelectedByDefault",
        "# Multiple AppIds (Remove-Edge) are comma-separated.",
    ]
    win11_rows = []
    for app in win11_apps["Apps"]:
        app_id = clean(app.get("AppId"))
        if not app_id:
            continue
        row = "\t".join([
            app_id,
            clean(app.get("RemovalFunction")),
            clean(app.get("Recommendation")),
            "true" if app.get("SelectedByDefault") else "false",
        ])
        win11_rows.append(row)
    (win11_dir / "apps.tsv").write_text("\n".join(win11_header + win11_rows) + "\n", encoding="utf-8")

    winutil_header = [
        "# WinUtil reference application list (read-only debloat reference)",
        "# Copyright (c) 2022 CT Tech Group LLC (https://github.com/ChrisTitusTech/winutil)",
        "# License: MIT — see corpora/winutil/LICENSE",
        f"# Source: https://github.com/ChrisTitusTech/winutil/blob/{WINUTIL_COMMIT}/config/applications.json",
        f"# {len(winutil_apps)} application entries",
        "# Format: key<TAB>name<TAB>winget<TAB>choco<TAB>category",
    ]
    app_rows = []
    for key, app in winutil_apps.items():
        if not isinstance(app, dict):
            continue
        row = "\t".join([
            clean(key),
            clean(app.get("content")),
            clean(app.get("winget")),
            clean(app.get("choco")),
            clean(app.get("category")),
        ])
        app_rows.append(row)
    (winutil_dir / "apps.tsv").write_text("\n".join(winutil_header + app_rows) + "\n", encoding="utf-8")

    appx_header = [
        "# WinUtil reference Microsoft Store app list (read-only debloat reference)",
        "# Copyright (c) 2022 CT Tech Group LLC (https://github.com/ChrisTitusTech/winutil)",
        "# License: MIT — see corpora/winutil/LICENSE",
        f"# Source: https://github.com/ChrisTitusTech/winutil/blob/{WINUTIL_COMMIT}/config/appx.json",
        f"# {len(winutil_appx)} Store package entries",
        "# Format: key<TAB>package_id<TAB>name<TAB>store_id<TAB>category",
    ]
    appx_rows = []
    for key, app in winutil_appx.items():
        if not isinstance(app, dict):
            continue
        row = "\t".join([
            clean(key),
            clean(app.get("PackageId")),
            clean(app.get("Content")),
            clean(app.get("StoreId")),
            clean(app.get("Category")),
        ])
        appx_rows.append(row)
    (winutil_dir / "appx.tsv").write_text("\n".join(appx_header + appx_rows) + "\n", encoding="utf-8")

    embedded = "\n".join([
        "namespace app.reference_data",
        "",
        "// GENERATED by scripts/sync-reference-lists.py from corpora/ — do not edit.",
        "// Win11Debloat (c) 2020 Raphire, MIT; WinUtil (c) 2022 CT Tech Group LLC, MIT.",
        "// Lists are read-only reference data for `uninstall --references`; nothing",
        "// from these lists is ever removed automatically.",
        f'pub const WIN11DEBLOAT_TSV: str = """',
        "\n".join(win11_rows),
        '"""',
        "",
        f'pub const WINUTIL_APPS_TSV: str = """',
        "\n".join(app_rows),
        '"""',
        "",
        f'pub const WINUTIL_APPX_TSV: str = """',
        "\n".join(appx_rows),
        '"""',
        "",
    ])
    (ROOT / "src" / "reference_data.blood").write_text(embedded, encoding="utf-8")
    print(f"win11debloat apps: {len(win11_rows)}")
    print(f"winutil apps: {len(app_rows)}")
    print(f"winutil appx: {len(appx_rows)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
