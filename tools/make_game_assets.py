"""Generate image assets for Son Vapur from the Bosphorus Atlas deliverables.

Outputs (relative to the Godot project root):
  assets/images/title_bg.jpg, map_plan.png, historic.jpg, strait.jpg, night.jpg
  assets/images/water_mask.png, icon.png
"""
from __future__ import annotations

import gzip
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter
from shapely.geometry import Polygon
from shapely.ops import unary_union

ROOT = Path(__file__).resolve().parents[1]
ATLAS = ROOT.parent / "bosphorus_atlas"
OUT = ROOT / "assets" / "images"
OUT.mkdir(parents=True, exist_ok=True)

# Mapping from the Blender orthographic plan camera to the 1800 px render.
ORTHO = 15.05
CENTER_Y = -0.30
RES = 1800
PLAN = 1024
SCALE = 840.0 / RES


def km_to_plan(x_km: float, y_km: float) -> tuple[float, float]:
    px = (x_km + ORTHO * 0.5) / ORTHO * RES
    py = (1.0 - (y_km - CENTER_Y + ORTHO * 0.5) / ORTHO) * RES
    return px, py


def make_backgrounds():
    sources = {
        "title_bg.jpg": "01_bosphorus_atlas_hero.png",
        "historic.jpg": "03_bosphorus_atlas_historic.png",
        "strait.jpg": "04_bosphorus_atlas_strait.png",
        "night.jpg": "05_bosphorus_atlas_night.png",
    }
    for out_name, src_name in sources.items():
        img = Image.open(ATLAS / "renders" / src_name).convert("RGB")
        if out_name == "title_bg.jpg":
            img = img.resize((1920, 1280), Image.LANCZOS)
        img.save(OUT / out_name, quality=94, subsampling=0)
    Image.open(ATLAS / "renders" / "02_bosphorus_atlas_plan.png").convert("RGB").save(OUT / "map_plan.png", optimize=True)
    print("backgrounds and map copied")


def make_water_mask():
    data = json.load(gzip.open(ATLAS / "data" / "city_data.json.gz", "rt", encoding="utf-8"))
    water = unary_union([Polygon(r["outer"], r.get("holes", [])).buffer(0) for r in data["water"]])
    img = Image.new("L", (PLAN, PLAN), 0)
    d = ImageDraw.Draw(img)

    def ring_to_mask(ring):
        pts = []
        for xm, ym in ring:
            px, py = km_to_plan(xm / 1000.0, ym / 1000.0)
            pts.append((px / RES * PLAN, py / RES * PLAN))
        return pts

    polys = list(water.geoms) if hasattr(water, "geoms") else [water]
    for poly in polys:
        d.polygon(ring_to_mask(poly.exterior.coords), fill=255)
        for interior in poly.interiors:
            d.polygon(ring_to_mask(interior.coords), fill=0)
    # A gentle blur avoids hard 1-pixel aliasing on collision checks.
    soft = img.filter(ImageFilter.GaussianBlur(0.7))
    soft.save(OUT / "water_mask.png", optimize=True)
    print("water mask saved", img.size)
    return data, water


def make_icon():
    S = 1024
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # navy medallion
    d.ellipse((28, 28, S - 28, S - 28), fill=(7, 20, 37, 255), outline=(213, 169, 94, 255), width=22)
    d.ellipse((70, 70, S - 70, S - 70), outline=(122, 91, 49, 255), width=6)
    # crescent
    d.ellipse((230, 190, 690, 650), fill=(228, 184, 106, 255))
    d.ellipse((340, 130, 800, 590), fill=(7, 20, 37, 255))
    # star
    cx, cy, r1, r2 = 710, 290, 64, 26
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = r1 if i % 2 == 0 else r2
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    d.polygon(pts, fill=(255, 226, 165, 255))
    # ferry silhouette
    gy = 700
    d.polygon([(250, gy), (760, gy), (680, gy + 110), (330, gy + 110)], fill=(240, 232, 214, 255))
    d.rectangle((380, gy - 90, 650, gy), fill=(240, 232, 214, 255))
    d.rectangle((430, gy - 160, 590, gy - 90), fill=(240, 232, 214, 255))
    d.rectangle((470, gy - 250, 510, gy - 160), fill=(213, 169, 94, 255))
    d.rectangle((300, gy + 24, 700, gy + 47), fill=(24, 73, 99, 255))
    # lantern on ferry bow
    d.ellipse((596, gy - 62, 644, gy - 14), fill=(255, 210, 128, 255))
    # waves
    for k, yy in enumerate((gy + 188, gy + 245)):
        pts = []
        for i in range(65):
            xx = 150 + i * (S - 300) / 64
            pts.append((xx, yy + math.sin(i * 0.55 + k) * 18))
        d.line(pts, fill=(196, 153, 88, 255), width=14 if k == 0 else 8)
    # downscale for crisp antialiasing
    im = im.resize((256, 256), Image.LANCZOS)
    im.save(OUT / "icon.png")
    print("icon saved")


def make_proof(data, water):
    # Print verified dock/beacon pixel positions for story_data.gd.
    stops = {
        "start": (-1340, -1600),
        "dock_0": (-1475, -1760), "beacon_0": (-1500, -1860),
        "dock_1": (-950, -1425), "beacon_1": (-1253, -1000),
        "dock_2": (3200, 1335), "beacon_2": (3200, 1410),
        "dock_3": (1880, -880), "beacon_3": (1880, -1030),
        "dock_4": (1220, -1549), "beacon_4": (1270, -1499),
    }
    safe = water.buffer(-25)
    from shapely.geometry import Point
    for name, (xm, ym) in stops.items():
        px, py = km_to_plan(xm / 1000.0, ym / 1000.0)
        print(f"{name:9s} km=({xm/1000:.3f},{ym/1000:.3f}) plan_px=({px:.1f},{py:.1f}) board_px=({px*SCALE:.1f},{py*SCALE:.1f}) water={water.contains(Point(xm, ym))} safe={safe.contains(Point(xm, ym))}")


if __name__ == "__main__":
    make_backgrounds()
    data, water = make_water_mask()
    make_icon()
    make_proof(data, water)
