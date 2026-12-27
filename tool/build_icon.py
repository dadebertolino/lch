#!/usr/bin/env python3
"""Disegna l'icona di LCH e ne esporta i PNG in assets/branding.

Uso: python3 tool/build_icon.py && dart run flutter_launcher_icons
Serve Google Chrome, usato solo per trasformare l'SVG in PNG.
"""
import pathlib
import subprocess
import tempfile

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "branding"
BLUE = "#1565C0"
AMBER = "#FFB300"

# Larghezze alternate barra/spazio: decorative, non sono un codice reale.
BARS = [34, 28, 68, 28, 34, 40, 34, 28, 88, 40, 34, 28, 34]


def bars(color: str) -> str:
    x = (1024 - sum(BARS)) / 2
    out = []
    for i, w in enumerate(BARS):
        if i % 2 == 0:
            out.append(f'<rect x="{x}" y="452" width="{w}" height="230" fill="{color}"/>')
        x += w
    return "".join(out)


def cards(back: str, front: str, code: str) -> str:
    """Le due tessere, centrate in 1024x1024."""
    return (
        f'<g transform="rotate(-14 512 512)">'
        f'<rect x="192" y="262" width="640" height="420" rx="56" fill="{back}"/></g>'
        f'<rect x="172" y="352" width="680" height="430" rx="56" fill="{front}"/>'
        f"{code}"
    )


def svg(body: str, scale: float = 1, background: str = "none", defs: str = "") -> str:
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" '
        f'viewBox="0 0 1024 1024">{defs}'
        f'<rect width="1024" height="1024" fill="{background}"/>'
        f'<g transform="translate(512 512) scale({scale}) translate(-512 -505)">'
        f"{body}</g></svg>"
    )


def render(name: str, content: str) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        page = pathlib.Path(tmp) / "icon.html"
        page.write_text(f"<!DOCTYPE html><style>body{{margin:0}}svg{{display:block}}</style>{content}")
        subprocess.run(
            [CHROME, "--headless", "--disable-gpu", "--hide-scrollbars",
             "--force-device-scale-factor=1", "--window-size=1024,1024",
             "--default-background-color=00000000", f"--user-data-dir={tmp}/profile",
             f"--screenshot={OUT / name}", page.as_uri()],
            check=True, capture_output=True, timeout=60,
        )


OUT.mkdir(parents=True, exist_ok=True)
colored = cards(AMBER, "#FFFFFF", bars(BLUE))
render("icon.png", svg(colored, 1, BLUE))
# Android ritaglia l'icona adattiva: il disegno resta nel cerchio centrale.
render("icon_adaptive_fg.png", svg(colored, 0.68))
# Icona a tema di Android 13: conta solo la trasparenza, quindi le barre e
# il bordo della tessera davanti sono ritagliati.
mask = (
    '<defs><mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="1024" height="1024">'
    '<g transform="rotate(-14 512 512)"><rect x="192" y="262" width="640" height="420" rx="56" fill="#fff"/></g>'
    '<rect x="144" y="324" width="736" height="486" rx="80" fill="#000"/>'
    '<rect x="172" y="352" width="680" height="430" rx="56" fill="#fff"/>'
    f'{bars("#000")}</mask></defs>'
)
render("icon_monochrome.png",
       svg('<rect width="1024" height="1024" fill="#fff" mask="url(#m)"/>', 0.68, defs=mask))
