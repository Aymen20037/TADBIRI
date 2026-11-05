#!/usr/bin/env python
"""Genere les assets de marque TADBIRI depuis assets/images/logo_source.png.

Sorties :
  - assets/images/logo.png                     (logo in-app, coins transparents)
  - android mipmap-*/ic_launcher.png           (icone legacy, plein cadre)
  - android mipmap-*/ic_launcher_foreground.png (icone adaptative, zone sure)
  - android mipmap-anydpi-v26/ic_launcher.xml  + values/colors.xml
  - android drawable-*/launch_logo.png         (logo du splash natif)
  - ios AppIcon.appiconset/*.png               (toutes les tailles, opaque)

Usage :
  python tools/generate_brand_assets.py
"""
from __future__ import annotations

import json
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "tools", "brand", "logo_source.png")
BASE = os.path.join(ROOT, "assets", "images", "logo.png")

ANDROID_RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
IOS_ICONS = os.path.join(
    ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset"
)

# Densites Android : facteur par rapport a mdpi (1x)
DENSITIES = {
    "mdpi": 1.0,
    "hdpi": 1.5,
    "xhdpi": 2.0,
    "xxhdpi": 3.0,
    "xxxhdpi": 4.0,
}

SPLASH_DP = 96  # taille du logo sur le splash natif


def log(msg: str) -> None:
    print(f"  {msg}", flush=True)


def is_near_white(pixel: tuple[int, int, int], tolerance: int = 12) -> bool:
    return all(abs(channel - 255) <= tolerance for channel in pixel)


def is_brand_blue(pixel: tuple[int, int, int]) -> bool:
    """Bleu sature du logo : composante bleue nettement dominante."""
    r, g, b = pixel
    return b > 120 and b - r > 40 and b - g > 20


def flatten_on_white(image: Image.Image) -> Image.Image:
    """Compose l'image sur du blanc.

    Le logo fourni possede un fond transparent : `convert("RGB")` le rendrait
    **noir** (la transparence devient 0,0,0). Il faut donc composer explicitement
    sur blanc avant tout traitement.
    """
    if image.mode in ("RGBA", "LA") or (
        image.mode == "P" and "transparency" in image.info
    ):
        rgba = image.convert("RGBA")
        background = Image.new("RGBA", rgba.size, (255, 255, 255, 255))
        return Image.alpha_composite(background, rgba).convert("RGB")
    return image.convert("RGB")


def content_bbox(image: Image.Image) -> tuple[int, int, int, int]:
    """Boite englobante du dessin colore (ignore marge blanche et ombre grise)."""
    rgb = image.convert("RGB")
    width, height = rgb.size
    pixels = rgb.load()

    min_x, min_y, max_x, max_y = width, height, -1, -1
    step = max(1, min(width, height) // 600)
    for y in range(0, height, step):
        for x in range(0, width, step):
            r, g, b = pixels[x, y]
            # "colore" = saturation suffisante (le bleu et l'orange), ignore blanc/gris
            if max(r, g, b) - min(r, g, b) > 40:
                if x < min_x:
                    min_x = x
                if y < min_y:
                    min_y = y
                if x > max_x:
                    max_x = x
                if y > max_y:
                    max_y = y

    if max_x < 0:
        raise SystemExit("Aucun contenu colore detecte dans le logo source")

    # Aucune marge : une marge de 1 % ramenait le fond blanc (ou noir si la
    # source etait transparente) dans le cadrage final.
    return min_x, min_y, max_x + 1, max_y + 1


def squared(image: Image.Image) -> Image.Image:
    """Recadre au carre en centrant (le logo fourni est deja carre)."""
    size = min(image.size)
    left = (image.width - size) // 2
    top = (image.height - size) // 2
    return image.crop((left, top, left + size, top + size))


def with_rounded_alpha(image: Image.Image, radius_ratio: float = 0.19) -> Image.Image:
    """Rend transparents les coins de l'icone (fond clair autour du carre arrondi)."""
    size = image.width
    mask = Image.new("L", (size, size), 0)
    radius = int(size * radius_ratio)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size - 1, size - 1), radius=radius, fill=255
    )
    result = image.convert("RGBA")
    result.putalpha(mask)
    return result


def corner_is_clean(image: Image.Image, probe: int = 40) -> bool:
    """Verifie que les coins ne contiennent que du bleu de marque (ni blanc, ni noir)."""
    rgba = image.convert("RGBA")
    size = rgba.width
    for x in range(0, probe):
        for y in range(0, probe):
            for px, py in ((x, y), (size - 1 - x, size - 1 - y)):
                r, g, b, a = rgba.getpixel((px, py))
                if a > 10 and not is_brand_blue((r, g, b)):
                    return False
    return True


def full_bleed(image: Image.Image) -> Image.Image:
    """Version plein cadre : agrandit puis recadre pour eliminer les coins clairs."""
    for scale in (1.10, 1.14, 1.18, 1.22, 1.26):
        size = image.width
        scaled = image.resize((int(size * scale), int(size * scale)), Image.LANCZOS)
        offset = (scaled.width - size) // 2
        candidate = scaled.crop((offset, offset, offset + size, offset + size))
        if corner_is_clean(candidate):
            return candidate.convert("RGB")
    raise SystemExit("Impossible de produire une icone plein cadre propre")


def save_resized(image: Image.Image, path: str, size: int) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    image.resize((size, size), Image.LANCZOS).save(path, optimize=True)


def android_icons(app_icon: Image.Image) -> None:
    for density, factor in DENSITIES.items():
        size = int(48 * factor)
        save_resized(
            app_icon,
            os.path.join(ANDROID_RES, f"mipmap-{density}", "ic_launcher.png"),
            size,
        )
        log(f"mipmap-{density}/ic_launcher.png ({size}px)")

    # Icone adaptative (Android 8+) : fond couleur de marque + logo dans la
    # zone sure (66dp sur un canvas de 108dp).
    canvas = 108
    logo_ratio = 0.62
    for density, factor in DENSITIES.items():
        size = int(canvas * factor)
        inner = int(size * logo_ratio)
        layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        logo = app_icon.resize((inner, inner), Image.LANCZOS)
        offset = (size - inner) // 2
        layer.paste(logo, (offset, offset), logo if logo.mode == "RGBA" else None)
        path = os.path.join(
            ANDROID_RES, f"mipmap-{density}", "ic_launcher_foreground.png"
        )
        os.makedirs(os.path.dirname(path), exist_ok=True)
        layer.save(path, optimize=True)
        log(f"mipmap-{density}/ic_launcher_foreground.png ({size}px)")

    anydpi = os.path.join(ANDROID_RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    with open(os.path.join(anydpi, "ic_launcher.xml"), "w", encoding="utf-8") as handle:
        handle.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@color/ic_launcher_background" />\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
            "</adaptive-icon>\n"
        )
    log("mipmap-anydpi-v26/ic_launcher.xml")


def splash_assets(logo: Image.Image) -> None:
    for density, factor in DENSITIES.items():
        size = int(SPLASH_DP * factor)
        path = os.path.join(ANDROID_RES, f"drawable-{density}", "launch_logo.png")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        logo.resize((size, size), Image.LANCZOS).save(path, optimize=True)
        log(f"drawable-{density}/launch_logo.png ({size}px)")


def ios_icons(app_icon: Image.Image) -> None:
    contents_path = os.path.join(IOS_ICONS, "Contents.json")
    with open(contents_path, encoding="utf-8") as handle:
        contents = json.load(handle)

    for entry in contents.get("images", []):
        filename = entry.get("filename")
        size_text = entry.get("size", "1024x1024")
        scale_text = entry.get("scale", "1x").replace("x", "")
        if not filename:
            continue
        points = float(size_text.split("x")[0])
        pixels = int(round(points * float(scale_text)))
        # Les icones iOS doivent etre opaques (pas de transparence).
        app_icon.convert("RGB").resize((pixels, pixels), Image.LANCZOS).save(
            os.path.join(IOS_ICONS, filename), optimize=True
        )
        log(f"iOS {filename} ({pixels}px)")


def main() -> int:
    source_path = SOURCE if os.path.exists(SOURCE) else BASE
    if not os.path.exists(source_path):
        raise SystemExit(f"Logo source introuvable : {source_path}")

    source = flatten_on_white(Image.open(source_path))
    log(f"source {source.width}x{source.height}")

    box = content_bbox(source)
    cropped = squared(source.crop(box))
    log(f"contenu recadre : {cropped.width}x{cropped.height}")

    logo = with_rounded_alpha(cropped)
    logo.resize((512, 512), Image.LANCZOS).save(BASE, optimize=True)
    log("assets/images/logo.png (512px)")

    app_icon = full_bleed(cropped)
    android_icons(app_icon)
    splash_assets(logo)
    ios_icons(app_icon)

    log("termine")
    return 0


if __name__ == "__main__":
    sys.exit(main())
