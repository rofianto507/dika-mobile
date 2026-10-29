"""Buat grafis Google Play: ikon 512x512 dan feature graphic 1024x500.
Jalankan dari root proyek: python scripts/gen_playstore_graphics.py
Hasil: playstore/graphics/
"""
import os

from PIL import Image, ImageDraw, ImageFont

OUT = "playstore/graphics"
os.makedirs(OUT, exist_ok=True)
BOLD = r"C:\Windows\Fonts\segoeuib.ttf"
REG = r"C:\Windows\Fonts\segoeui.ttf"

# ikon aplikasi: PNG 512x512, latar putih penuh (Play membulatkan sudutnya sendiri)
ikon = Image.open("assets/icon/icon.png").convert("RGBA")
dasar = Image.new("RGBA", ikon.size, (255, 255, 255, 255))
dasar.alpha_composite(ikon)
dasar.convert("RGB").resize((512, 512), Image.LANCZOS).save(f"{OUT}/ikon-512.png", optimize=True)

# feature graphic 1024x500 tanpa alpha: gradien biru tua, logo di kiri, teks di kanan
W, H = 1024, 500
fg = Image.new("RGB", (W, H))
px = fg.load()
a, b = (13, 38, 58), (24, 86, 128)
for y in range(H):
    for x in range(W):
        t = (x / W * 0.6 + y / H * 0.4)
        px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
d = ImageDraw.Draw(fg)
logo = Image.open("assets/images/logo_dika.png").convert("RGBA")
tinggi = 250
logo = logo.resize((int(logo.width * tinggi / logo.height), tinggi), Image.LANCZOS)
fg.paste(logo, (90, (H - tinggi) // 2), logo)
x0 = 90 + logo.width + 60
d.text((x0, 150), "DIKA Kasir", font=ImageFont.truetype(BOLD, 84), fill=(255, 255, 255))
d.text((x0, 255), "Kasir dan pembukuan usaha", font=ImageFont.truetype(REG, 34), fill=(190, 225, 250))
d.text((x0, 303), "Sesi, penjualan, dan struk Bluetooth", font=ImageFont.truetype(REG, 30), fill=(150, 200, 235))
fg.save(f"{OUT}/feature-graphic-1024x500.png", optimize=True)
print("ok")
