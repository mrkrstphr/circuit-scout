"""Rebuild our original CC0, rectangle-only 16px pixel-art atlas. Python 3, no dependencies."""
from pathlib import Path

NAMES = ["floor", "wall", "circuit", "exit", "crate", "water", "ice", "fire",
         "right", "left", "up", "down", "red_key", "blue_key", "green_key",
         "red_door", "blue_door", "green_door", "water_boots", "fire_boots",
         "player", "sentry", "switch_a_off", "switch_a_on", "switch_b_off", "switch_b_on",
         "gate_a_closed", "gate_a_open", "gate_b_closed", "gate_b_open"]
parts = []
index = 0


def rect(x, y, w, h, color):
    parts.append(f'<rect x="{index * 16 + x}" y="{y}" width="{w}" height="{h}" fill="{color}"/>')


def floor():
    rect(0, 0, 16, 16, "#26384a")
    rect(1, 1, 14, 14, "#2c4052")
    rect(1, 1, 14, 1, "#344b5c")
    rect(2, 13, 2, 1, "#354c5c")
    rect(12, 3, 1, 1, "#3b5261")


for index, name in enumerate(NAMES):
    if name not in ("player", "sentry", "crate"):
        floor()
    if name.startswith("switch_"):
        color = "#c1a0ff" if "_a_" in name else "#6edbe6"
        rect(1, 1, 14, 14, "#182937")
        rect(2, 2, 12, 12, color)
        rect(3, 3, 10, 10, "#39485c")
        rect(3, 12 if name.endswith("_off") else 2, 10, 2, color)
    elif name.startswith("gate_"):
        color = "#c1a0ff" if "_a_" in name else "#6edbe6"
        rect(0, 0, 2, 16, color)
        rect(14, 0, 2, 16, color)
        if name.endswith("_closed"):
            rect(2, 2, 12, 12, "#182937")
            for x in [3, 7, 11]:
                rect(x, 2, 2, 12, color)
        else:
            rect(2, 0, 12, 2, color)
            rect(2, 14, 12, 2, color)
    elif name == "wall":
        rect(0, 0, 16, 16, "#142333")
        for x, y, w in [(0, 0, 10), (11, 0, 5), (0, 8, 4), (5, 8, 11)]:
            rect(x, y, w, 7, "#506375")
            rect(x, y, w, 1, "#718294")
            rect(x, y + 6, w, 1, "#344758")
        rect(2, 2, 2, 1, "#81909b")
        rect(11, 11, 3, 2, "#5a7970")
    elif name == "circuit":
        rect(4, 3, 8, 10, "#8c5a35")
        rect(5, 2, 6, 11, "#ffcb70")
        rect(3, 5, 10, 6, "#ffcb70")
        rect(5, 4, 6, 6, "#ffe9a5")
        rect(7, 5, 2, 4, "#ce8950")
        for x in [2, 12]:
            for y in [4, 8, 11]:
                rect(x, y, 2, 1, "#d99550")
    elif name == "exit":
        rect(2, 1, 12, 14, "#102e32")
        rect(3, 1, 10, 2, "#9af5d1")
        rect(2, 3, 2, 12, "#56cda5")
        rect(12, 3, 2, 12, "#56cda5")
        rect(4, 13, 8, 2, "#56cda5")
        rect(6, 5, 4, 6, "#367a72")
        rect(7, 4, 2, 8, "#84edc5")
        rect(5, 7, 6, 2, "#84edc5")
    elif name == "crate":
        rect(1, 2, 14, 13, "#3f2925")
        rect(2, 1, 12, 13, "#b98252")
        rect(3, 2, 10, 10, "#725238")
        for x in [3, 7, 11]:
            rect(x, 3, 2, 9, "#a77148")
        rect(2, 2, 12, 2, "#e0ab72")
        rect(2, 11, 12, 2, "#c9955e")
        for x in [3, 11]:
            for y in [2, 11]:
                rect(x, y, 1, 1, "#46362f")
    elif name == "water":
        rect(0, 0, 16, 16, "#20587b")
        for x, y in [(1, 3), (9, 2), (5, 8), (0, 13), (11, 12)]:
            rect(x, y, 4, 1, "#59a7bc")
            rect(x + 1, y + 1, 3, 1, "#377b9e")
    elif name == "ice":
        rect(0, 0, 16, 16, "#78b7ca")
        rect(1, 1, 14, 14, "#a3d8df")
        for x, y in [(2, 10), (4, 8), (6, 6), (8, 4), (10, 2), (10, 11), (12, 9)]:
            rect(x, y, 2, 2, "#d6f1e9")
        rect(1, 14, 14, 1, "#5292ad")
    elif name == "fire":
        rect(0, 0, 16, 16, "#5c3533")
        for x, y in [(2, 7), (6, 4), (11, 6)]:
            rect(x, y, 3, 7, "#e17848")
            rect(x + 1, y - 3, 1, 7, "#ffae64")
            rect(x + 1, y + 3, 1, 3, "#ffe0a0")
    elif name in ["right", "left", "up", "down"]:
        rect(1, 1, 14, 14, "#36555d")
        for x in range(3, 13):
            rect(x, 1, 1, 1, "#728a86")
            rect(x, 14, 1, 1, "#1c303c")
        # Build a right-pointing arrow, rotating its pixels for other directions.
        for y in range(4, 12):
            for x in range(4, 12):
                if (4 <= x <= 8 and 7 <= y <= 8) or (8 <= x <= 11 and abs(y - 7.5) <= 11 - x):
                    px, py = x, y
                    if name == "left":
                        px = 15 - x
                    elif name == "up":
                        px, py = y, 15 - x
                    elif name == "down":
                        px, py = y, x
                    rect(px, py, 1, 1, "#c9e6c6")
    elif name.endswith("_key"):
        color = {"red_key": "#ff8c83", "blue_key": "#7fc8ff", "green_key": "#9be09a"}[name]
        rect(3, 4, 6, 6, color)
        rect(5, 6, 2, 2, "#2c4052")
        rect(8, 8, 5, 2, color)
        rect(10, 9, 1, 3, color)
        rect(12, 9, 1, 3, color)
    elif name.endswith("_door"):
        color = {"red_door": "#ff8c83", "blue_door": "#7fc8ff", "green_door": "#9be09a"}[name]
        rect(2, 1, 12, 14, "#182937")
        rect(3, 2, 10, 12, color)
        rect(4, 3, 8, 10, "#425362")
        rect(7, 5, 3, 3, color)
        rect(8, 8, 1, 3, color)
        # Distinct stripe count as an additional color-independent cue.
        for x in range({"red_door": 1, "blue_door": 2, "green_door": 3}[name]):
            rect(4 + x * 3, 12, 2, 1, color)
    elif name.endswith("_boots"):
        color = "#7fc8ff" if name == "water_boots" else "#ffb376"
        for x in [2, 9]:
            rect(x, 4, 4, 7, color)
            rect(x, 10, 6, 3, color)
            rect(x, 12, 6, 1, "#172c3c")
            rect(x + 1, 5, 2, 1, "#eff0cf")
    elif name == "player":
        rect(3, 14, 11, 2, "#162a37")
        rect(4, 5, 9, 8, "#51bca6")
        rect(5, 1, 7, 3, "#a0efc9")
        rect(3, 3, 11, 6, "#6bdfbb")
        rect(4, 4, 9, 4, "#17354a")
        rect(5, 5, 2, 2, "#e1f3cf")
        rect(10, 5, 2, 2, "#e1f3cf")
        rect(7, 9, 3, 2, "#ffcb70")
        rect(2, 9, 2, 4, "#a0efc9")
        rect(13, 9, 2, 4, "#a0efc9")
        rect(4, 12, 3, 3, "#b6c8c0")
        rect(10, 12, 3, 3, "#b6c8c0")
    elif name == "sentry":
        rect(3, 4, 10, 9, "#a75662")
        rect(4, 3, 8, 2, "#ef8a8b")
        rect(2, 7, 12, 4, "#f08c83")
        rect(4, 7, 8, 3, "#482e43")
        rect(6, 7, 4, 2, "#ffe0a0")
        rect(4, 13, 2, 2, "#c0a3ab")
        rect(10, 13, 2, 2, "#c0a3ab")

svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{len(NAMES)*16}" height="16" viewBox="0 0 {len(NAMES)*16} 16" shape-rendering="crispEdges">' + "".join(parts) + "</svg>\n"
(Path(__file__).resolve().parents[1] / "assets" / "tiles.svg").write_text(svg)
print(f"Generated {len(NAMES)} original CC0 tiles.")

# White D-pad arrows; buttons tint them per state. Fonts on some platforms lack arrow glyphs.
ARROW = [(5, 2, 2), (4, 3, 4), (3, 4, 6), (2, 5, 8), (4, 6, 4), (4, 7, 4), (4, 8, 4), (4, 9, 4)]
for name in ["up", "down", "left", "right"]:
    cells = []
    for x, y, w in ARROW:
        for px in range(x, x + w):
            qx, qy = {"up": (px, y), "down": (px, 11 - y), "left": (y, px), "right": (11 - y, px)}[name]
            cells.append(f'<rect x="{qx}" y="{qy}" width="1" height="1" fill="#ffffff"/>')
    (Path(__file__).resolve().parents[1] / "assets" / f"pad_{name}.svg").write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 12 12" shape-rendering="crispEdges">'
        + "".join(cells) + "</svg>\n")
print("Generated 4 D-pad arrow icons.")
