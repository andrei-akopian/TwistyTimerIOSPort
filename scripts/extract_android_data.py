#!/usr/bin/env python3
"""Extract trainer scrambles, reference states, fonts, and image assets from android_reference."""

import json
import os
import re
import shutil
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ANDROID_RES = ROOT / "android_reference" / "app" / "src" / "main" / "res"
ANDROID_ASSETS = ROOT / "android_reference" / "app" / "src" / "main" / "assets"
ANDROID_MAIN = ROOT / "android_reference" / "app" / "src" / "main"

CORE_RES = ROOT / "TwistyTimerCore" / "Sources" / "TwistyTimerCore" / "Resources"
APP_RES = ROOT / "TwistyTimerApp" / "Resources"
ASSETS_DIR = APP_RES / "Assets.xcassets"

PLL_NAME_MAP = {
    "H": "H", "UA": "Ua", "UB": "Ub", "Z": "Z",
    "AA": "Aa", "AB": "Ab", "E": "E", "F": "F",
    "GA": "Ga", "GB": "Gb", "GC": "Gc", "GD": "Gd",
    "JA": "Ja", "JB": "Jb", "NA": "Na", "NB": "Nb",
    "RA": "Ra", "RB": "Rb", "T": "T", "V": "V", "Y": "Y",
}


def extract_trainer_scrambles():
    xml_path = ANDROID_RES / "values" / "trainer_scrambles.xml"
    tree = ET.parse(xml_path)
    root = tree.getroot()
    data = {}
    non_htm = set()
    valid_moves = re.compile(r"^[UDFBLR][2']?$")

    for arr in root.findall("string-array"):
        name = arr.attrib["name"]
        # Format: TRAINER_OLL_OLL_01 or TRAINER_PLL_UA
        if name.startswith("TRAINER_OLL_"):
            key = name.replace("TRAINER_OLL_", "")  # e.g. OLL_01
        elif name.startswith("TRAINER_PLL_"):
            raw = name.replace("TRAINER_PLL_", "")
            key = "PLL_" + PLL_NAME_MAP.get(raw, raw)
        else:
            continue

        items = []
        for item in arr.findall("item"):
            txt = (item.text or "").strip().strip('"').strip()
            if txt:
                for tok in txt.split():
                    if not valid_moves.match(tok):
                        non_htm.add(tok)
                items.append(txt)
        data[key] = items

    CORE_RES.mkdir(parents=True, exist_ok=True)
    out_path = CORE_RES / "trainer_scrambles.json"
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, sort_keys=True)
    print(f"Wrote {len(data)} trainer scramble sets to {out_path}")
    if non_htm:
        print(f"  Non-HTM tokens found: {sorted(non_htm)}")
    else:
        print("  All trainer setup moves are pure HTM (UDFBLR).")


def extract_reference_states():
    xml_path = ANDROID_RES / "values" / "reference_states.xml"
    tree = ET.parse(xml_path)
    root = tree.getroot()
    data = {}
    for arr in root.findall("string-array"):
        name = arr.attrib["name"]
        subset = name.replace("alg_reference_", "")
        items = [(item.text or "").strip() for item in arr.findall("item")]
        data[subset] = items
        print(f"  Reference states {subset}: {len(items)} entries")

    out_path = CORE_RES / "reference_states.json"
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)
    print(f"Wrote reference states to {out_path}")


def copy_fonts():
    fonts_dst = APP_RES / "Fonts"
    fonts_dst.mkdir(parents=True, exist_ok=True)
    for fname in ["Quicksand_Medium.ttf", "Quicksand_Bold.ttf"]:
        src = ANDROID_ASSETS / "fonts" / fname
        if src.exists():
            shutil.copy2(src, fonts_dst / fname)
            print(f"Copied font {fname}")


def create_asset_catalog():
    ASSETS_DIR.mkdir(parents=True, exist_ok=True)
    # Root Contents.json
    with open(ASSETS_DIR / "Contents.json", "w", encoding="utf-8") as f:
        json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)

    # AccentColor
    accent_dir = ASSETS_DIR / "AccentColor.colorset"
    accent_dir.mkdir(parents=True, exist_ok=True)
    with open(accent_dir / "Contents.json", "w", encoding="utf-8") as f:
        json.dump({
            "colors": [{"idiom": "universal"}],
            "info": {"author": "xcode", "version": 1}
        }, f, indent=2)

    # AppIcon
    icon_dir = ASSETS_DIR / "AppIcon.appiconset"
    icon_dir.mkdir(parents=True, exist_ok=True)
    icon_src = ANDROID_MAIN / "ic_launcher-playstore.png"
    icon_entry = {"idiom": "universal", "platform": "ios", "size": "1024x1024"}
    if icon_src.exists():
        dst_icon = icon_dir / "AppIcon.png"
        shutil.copy2(icon_src, dst_icon)
        os.system(f'sips -z 1024 1024 "{dst_icon}" >/dev/null 2>&1')
        icon_entry["filename"] = "AppIcon.png"
        print("Copied and resized AppIcon.png to 1024x1024")
    with open(icon_dir / "Contents.json", "w", encoding="utf-8") as f:
        json.dump({
            "images": [icon_entry],
            "info": {"author": "xcode", "version": 1}
        }, f, indent=2)

    # PLL arrow PNGs
    pll_src_dir = ANDROID_RES / "drawable-xxhdpi"
    count = 0
    for png in sorted(pll_src_dir.glob("pll_*_perm.png")):
        imageset = ASSETS_DIR / f"{png.stem}.imageset"
        imageset.mkdir(parents=True, exist_ok=True)
        shutil.copy2(png, imageset / png.name)
        with open(imageset / "Contents.json", "w", encoding="utf-8") as f:
            json.dump({
                "images": [
                    {"filename": png.name, "idiom": "universal", "scale": "1x"},
                    {"idiom": "universal", "scale": "2x"},
                    {"idiom": "universal", "scale": "3x"},
                ],
                "info": {"author": "xcode", "version": 1}
            }, f, indent=2)
        count += 1
    print(f"Copied {count} PLL arrow imagesets into {ASSETS_DIR}")


def main():
    extract_trainer_scrambles()
    extract_reference_states()
    copy_fonts()
    create_asset_catalog()


if __name__ == "__main__":
    main()
