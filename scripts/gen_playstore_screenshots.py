"""Buat screenshot pemasaran Google Play (bingkai perangkat + judul + keterangan).
Sumber : playstore/graphics/{phone,tablet-10}/*.png (screenshot mentah dari emulator)
Hasil  : playstore/graphics/store/{phone,tablet-7,tablet-10}/*.png
Jalankan dari root proyek: python scripts/gen_playstore_screenshots.py
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

SRC = "playstore/graphics"
OUT = "playstore/graphics/store"
BOLD = r"C:\Windows\Fonts\segoeuib.ttf"
REG = r"C:\Windows\Fonts\segoeui.ttf"

# gradien sama dengan feature graphic
WARNA_A, WARNA_B = (13, 38, 58), (24, 86, 128)
WARNA_JUDUL, WARNA_KET = (255, 255, 255), (190, 225, 250)
BEZEL = (17, 21, 27)

# (berkas sumber, judul, keterangan) menurut urutan tampil di Play
PONSEL = [
    ("03-kasir", "Kasir cepat, produk lengkap", "Cari nama atau kode, saring per kategori, stok terlihat langsung"),
    ("04-pilih-produk", "Satu ketukan, masuk keranjang", "Jumlah per produk tampil di kartu, total selalu terlihat"),
    ("05-keranjang", "Pajak dan service otomatis", "Atur meja, pelanggan, dan diskon, lalu simpan atau bayar"),
    ("06-transaksi", "Tagihan terbuka tidak terlewat", "Lanjutkan tagihan dan DP, lihat riwayat transaksi lunas"),
    ("02-buka-sesi", "Buka sesi tiap shift", "Pilih shift, mulai bertugas dalam hitungan detik"),
    ("07-akun", "Sesi dan akun terkendali", "Batas durasi sesi, printer struk Bluetooth, ganti password"),
    ("01-login", "Masuk dengan akun kasir", "Setiap kasir punya akun sendiri, data tetap aman"),
]
TABLET = [
    ("04-kasir-keranjang", "Kasir dua panel untuk tablet", "Produk dan keranjang berdampingan, pesanan makin cepat"),
    ("05-pembayaran", "Pembayaran tunai atau transfer", "Uang pas, pecahan cepat, dan kembalian dihitung otomatis"),
    ("06-transaksi", "Kelola semua transaksi", "Tagihan terbuka, DP, dan riwayat lunas dalam satu layar"),
    ("02-buka-sesi", "Buka sesi tiap shift", "Pilih shift lalu mulai bertugas"),
    ("07-akun", "Sesi dan akun terkendali", "Batas durasi sesi, printer struk Bluetooth, ganti password"),
    ("01-login", "Masuk dengan akun kasir", "Setiap kasir punya akun sendiri, data tetap aman"),
]


def latar(w, h):
    vert = Image.linear_gradient("L").resize((w, h))
    horiz = Image.linear_gradient("L").rotate(90, expand=True).transpose(Image.FLIP_LEFT_RIGHT).resize((w, h))
    t = Image.blend(horiz, vert, 0.65)
    img = Image.composite(Image.new("RGB", (w, h), WARNA_B), Image.new("RGB", (w, h), WARNA_A), t).convert("RGBA")
    # lingkaran dekoratif transparan
    hias = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(hias)
    d.ellipse((w * 0.55, -h * 0.12, w * 1.25, h * 0.38), fill=(255, 255, 255, 14))
    d.ellipse((-w * 0.25, h * 0.62, w * 0.35, h * 1.12), fill=(20, 207, 255, 22))
    return Image.alpha_composite(img, hias.filter(ImageFilter.GaussianBlur(2)))


def topeng(w, h, r):
    s = 4
    m = Image.new("L", (w * s, h * s), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w * s - 1, h * s - 1), r * s, fill=255)
    return m.resize((w, h), Image.LANCZOS)


def _pecah(draw, teks, font, lebar_maks):
    baris, kini = [], ""
    for kata in teks.split():
        uji = f"{kini} {kata}".strip()
        if draw.textlength(uji, font=font) <= lebar_maks:
            kini = uji
        else:
            baris.append(kini)
            kini = kata
    baris.append(kini)
    return baris


def bungkus(draw, teks, font, lebar_maks):
    """Pecah teks ke baris; bila lebih dari satu baris, seimbangkan panjangnya."""
    baris = _pecah(draw, teks, font, lebar_maks)
    if len(baris) == 1:
        return baris
    lo, hi = 1, int(lebar_maks)
    while lo < hi:  # lebar terkecil yang masih menghasilkan jumlah baris yang sama
        mid = (lo + hi) // 2
        if len(_pecah(draw, teks, font, mid)) <= len(baris):
            hi = mid
        else:
            lo = mid + 1
    return _pecah(draw, teks, font, lo)


def perangkat(layar, lebar, bezel, radius, kamera):
    """Bungkus screenshot dengan bingkai berbayang; kembalikan gambar RGBA."""
    tinggi = round(layar.height * lebar / layar.width)
    layar = layar.convert("RGB").resize((lebar, tinggi), Image.LANCZOS)
    W, H = lebar + 2 * bezel, tinggi + 2 * bezel
    pad = 80
    kanvas = Image.new("RGBA", (W + 2 * pad, H + 2 * pad), (0, 0, 0, 0))
    # bayangan
    bay = Image.new("RGBA", kanvas.size, (0, 0, 0, 0))
    bay.paste((0, 0, 0, 120), (pad, pad + 24), topeng(W, H, radius + bezel))
    kanvas.alpha_composite(bay.filter(ImageFilter.GaussianBlur(34)))
    # bingkai + layar
    kanvas.paste(BEZEL + (255,), (pad, pad), topeng(W, H, radius + bezel))
    kanvas.paste(layar, (pad + bezel, pad + bezel), topeng(lebar, tinggi, radius))
    if kamera:
        d = ImageDraw.Draw(kanvas)
        cx, cy, rr = pad + W // 2, pad + bezel + kamera * 2, kamera
        d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=BEZEL)
    return kanvas, pad


def buat(sumber, judul, ket, kanvas_wh, lebar_layar, bezel, radius, kamera, font_judul, font_ket, y_judul, y_perangkat, bersih_bawah=None):
    W, H = kanvas_wh
    img = latar(W, H)
    d = ImageDraw.Draw(img)
    fj, fk = ImageFont.truetype(BOLD, font_judul), ImageFont.truetype(REG, font_ket)
    margin = int(W * 0.07)
    y = y_judul
    for b in bungkus(d, judul, fj, W - 2 * margin):
        d.text((W / 2, y), b, font=fj, fill=WARNA_JUDUL, anchor="ma")
        y += int(font_judul * 1.18)
    y += int(font_ket * 0.35)
    for b in bungkus(d, ket, fk, W - 2 * margin):
        d.text((W / 2, y), b, font=fk, fill=WARNA_KET, anchor="ma")
        y += int(font_ket * 1.3)
    layar = Image.open(sumber).convert("RGB")
    r, g, b = layar.getpixel((540, bersih_bawah[0] + 3)) if bersih_bawah else (0, 0, 0)
    if bersih_bawah and g > b + 40:  # hanya bila garis hijau memang ada
        # buang garis fokus emulator (sisa bingkai hijau) tepat di atas bilah navigasi
        for yy in range(*bersih_bawah):
            layar.paste(layar.crop((0, bersih_bawah[0] - 1, layar.width, bersih_bawah[0])), (0, yy))
    dev, pad = perangkat(layar, lebar_layar, bezel, radius, kamera)
    img.alpha_composite(dev, ((W - dev.width) // 2, y_perangkat - pad))
    return img.convert("RGB")


def jalankan():
    for sub in ("phone", "tablet-7", "tablet-10"):
        os.makedirs(f"{OUT}/{sub}", exist_ok=True)

    # ponsel 1080x1920 (9:16): perangkat menjorok keluar di tepi bawah
    for i, (nama, judul, ket) in enumerate(PONSEL, 1):
        img = buat(f"{SRC}/phone/{nama}.png", judul, ket, (1080, 1920), lebar_layar=800, bezel=20, radius=70,
                   kamera=13, font_judul=76, font_ket=40, y_judul=96, y_perangkat=460, bersih_bawah=(1857, 1863))
        img.save(f"{OUT}/phone/{i:02d}-{nama[3:]}.png", optimize=True)

    # tablet landscape 2560x1440 (16:9); versi 7 inci = turunan 1920x1080
    for i, (nama, judul, ket) in enumerate(TABLET, 1):
        img = buat(f"{SRC}/tablet-10/{nama}.png", judul, ket, (2560, 1440), lebar_layar=1800, bezel=26, radius=34,
                   kamera=0, font_judul=92, font_ket=46, y_judul=60, y_perangkat=330)
        n = f"{i:02d}-{nama[3:]}.png"
        img.save(f"{OUT}/tablet-10/{n}", optimize=True)
        img.resize((1920, 1080), Image.LANCZOS).save(f"{OUT}/tablet-7/{n}", optimize=True)

    for sub in ("phone", "tablet-7", "tablet-10"):
        for f in sorted(os.listdir(f"{OUT}/{sub}")):
            print(sub, f, Image.open(f"{OUT}/{sub}/{f}").size)


if __name__ == "__main__":
    jalankan()
