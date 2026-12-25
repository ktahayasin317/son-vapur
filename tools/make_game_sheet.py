"""Compose the Son Vapur presentation sheet from captured game screenshots."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
S = ROOT / "docs" / "screens"
W, H = 2320, 1320
BG = (7, 19, 33)
GOLD = (228, 184, 106)
CREAM = (240, 230, 210)
MUTED = (150, 170, 190)
F_DISPLAY = str(ROOT / "assets" / "fonts" / "Marcellus-Regular.ttf")
F_SEMI = str(ROOT / "assets" / "fonts" / "Barlow-SemiBold.ttf")
F_BODY = str(ROOT / "assets" / "fonts" / "Barlow-Regular.ttf")
F_SERIF_IT = str(ROOT / "assets" / "fonts" / "CrimsonText-Italic.ttf")


def font(path, size):
    return ImageFont.truetype(path, size)


im = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(im)
d.text((54, 38), "SON VAPUR", font=font(F_DISPLAY, 68), fill=GOLD)
d.text((58, 118), "Boğaz'da Bir Hatıra Yolculuğu  ·  Godot 4.7.2 ile geliştirilmiş özgün anlatı oyunu", font=font(F_BODY, 24), fill=CREAM)
d.text((W - 54, 60), "BOSPHORUS ATLAS  ·  OYUN SUNUMU", font=font(F_SEMI, 19), fill=MUTED, anchor="ra")
d.text((W - 54, 92), "1440 × 900  ·  Türkçe  ·  Tek oyunculu", font=font(F_BODY, 19), fill=MUTED, anchor="ra")
d.line((54, 158, W - 54, 158), fill=(80, 66, 44), width=2)

items = [
    ("01_title.png", "01  BAŞLIK", "Bosphorus Atlas evrenine açılan kapı"),
    ("03_game_play.png", "02  POYRAZ'IN HARİTASI", "Canlı Boğaz haritası, altın rota ve hatıra defteri"),
    ("08_after_first.png", "03  İLK FENER YANDI", "Eminönü tamamlandı; sıradaki durak Galata"),
    ("05_choice.png", "04  DEFTERİNE NOT DÜŞ", "Her bölümde iki farklı yorum, farklı bir son"),
    ("07_tune_locked.png", "05  FENER AYARI", "İbreyi altın bölgede durdur; fener berrak yansın"),
    ("13_ending_sabah.png", "06  SABAHA KARŞI", "Şiirsel notlar ve son kararla açılan final"),
]
cols, rows = 3, 2
tw, th = 720, 450
gap_x, gap_y = 26, 26
start_x, start_y = 54, 190
for i, (fn, title, sub) in enumerate(items):
    c, r = i % cols, i // cols
    x = start_x + c * (tw + gap_x)
    y = start_y + r * (th + gap_y + 48)
    tile = Image.open(S / fn).convert("RGB").resize((tw, th), Image.LANCZOS)
    # rounded mask
    mask = Image.new("L", (tw, th), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, tw - 1, th - 1), radius=14, fill=255)
    out = Image.new("RGB", (tw, th), BG)
    out.paste(tile, (0, 0), mask)
    ImageDraw.Draw(out).rounded_rectangle((0, 0, tw - 1, th - 1), radius=14, outline=(138, 106, 60), width=2)
    im.paste(out, (x, y))
    d.text((x + 4, y + th + 9), title, font=font(F_SEMI, 20), fill=GOLD)
    d.text((x + 4, y + th + 34), sub, font=font(F_BODY, 17), fill=MUTED)

d.line((54, H - 50, W - 54, H - 50), fill=(58, 54, 48), width=1)
d.text((56, H - 40), "SON VAPUR  ·  GODOT 4.7.2 / GL COMPATIBILITY  ·  ÖZGÜN MÜZİK VE SESLER", font=font(F_SEMI, 15), fill=MUTED)
d.text((W - 56, H - 40), "Harita: OpenStreetMap katkıcıları, ODbL 1.0  ·  Tasarım, hikâye, kod ve görseller: özgün çalışma", font=font(F_BODY, 15), fill=MUTED, anchor="ra")
out = S / "00_presentation.jpg"
im.save(out, quality=93, subsampling=0)
print("saved", out, im.size)
