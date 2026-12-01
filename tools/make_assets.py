"""يولّد كل الأيقونات وشاشات البدء من الصورة الأصلية assets-src/brand.png
التشغيل:  python3 tools/make_assets.py   (يحتاج Pillow و numpy)
"""
import os, numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'assets-src', 'brand.png')
WWW = os.path.join(ROOT, 'www')
AST = os.path.join(ROOT, 'assets')
os.makedirs(os.path.join(WWW, 'icons'), exist_ok=True)
os.makedirs(AST, exist_ok=True)

brand = Image.open(SRC).convert('RGB')

def cutout(box):
    """قص جزء من الشعار وتحويل الخلفية السوداء/الدخان الخافت إلى شفافية"""
    c = brand.crop(box)
    a = np.asarray(c).astype(float)
    mx = a.max(2)
    alpha = np.clip((mx - 75) / 85, 0, 1)
    out = np.dstack([a, alpha * 255]).astype('uint8')
    return Image.fromarray(out, 'RGBA')

O2   = cutout((100, 655, 415, 892))     # O₂ الفضي
GYM  = cutout((440, 648, 852, 892))     # الدمبل + GYM الذهبي
WORD = cutout((100, 648, 852, 892))     # الشعار الأفقي كاملاً

def scale_w(im, w):
    return im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)

def background(size, flat=False):
    if flat:
        return Image.new('RGB', (size, size), (10, 10, 10))
    y, x = np.mgrid[0:size, 0:size]
    d = np.sqrt(((x - size / 2) / size) ** 2 + ((y - size * .55) / size) ** 2)
    v = np.clip(34 - d * 60, 6, 34)
    g = np.dstack([v, v * .95, v * .85]).astype('uint8')
    return Image.fromarray(g, 'RGB')

def icon_art(size, k=1.0):
    """O₂ فوق GYM، داخل مساحة آمنة بنسبة k من الأيقونة. يعيد صورة RGBA شفافة."""
    art = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    gw = int(size * .70 * k)
    ow = int(size * .34 * k)
    g = scale_w(GYM, gw); o = scale_w(O2, ow)
    gap = int(size * .035 * k)
    total = o.height + gap + g.height
    top = (size - total) // 2
    art.alpha_composite(o, ((size - o.width) // 2, top))
    art.alpha_composite(g, ((size - g.width) // 2, top + o.height + gap))
    return art

def full_icon(size, k=1.0, flat=False):
    bg = background(size, flat).convert('RGBA')
    bg.alpha_composite(icon_art(size, k))
    return bg.convert('RGB')

def rounded(im, r=.22):
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, im.width - 1, im.height - 1), radius=int(im.width * r), fill=255)
    out = im.convert('RGBA'); out.putalpha(m); return out

# ---------- أيقونات PWA / الويب ----------
big = full_icon(1024, 1.0)
rounded(big.resize((512, 512), Image.LANCZOS)).save(os.path.join(WWW, 'icons', 'icon-512.png'))
rounded(big.resize((192, 192), Image.LANCZOS)).save(os.path.join(WWW, 'icons', 'icon-192.png'))
full_icon(1024, .80).resize((512, 512), Image.LANCZOS).save(os.path.join(WWW, 'icons', 'icon-maskable-512.png'))
big.resize((180, 180), Image.LANCZOS).save(os.path.join(WWW, 'icons', 'apple-touch-icon.png'))

# ---------- Capacitor assets (Android / iOS) ----------
big.save(os.path.join(AST, 'icon-only.png'))                                   # iOS: بدون شفافية
icon_art(1024, .78).save(os.path.join(AST, 'icon-foreground.png'))              # Android adaptive (داخل 66%)
background(1024).save(os.path.join(AST, 'icon-background.png'))

# شاشة البدء الأصلية 2732×2732: الصورة في المنتصف وحواف متلاشية نحو الأسود
def splash():
    S = 2732
    sc = 1000 / 745
    im = brand.resize((round(brand.width * sc), round(brand.height * sc)), Image.LANCZOS)
    canvas = Image.new('RGB', (S, S), (0, 0, 0))
    ox = (S - im.width) // 2
    oy = S // 2 - round(790 * sc)
    mask = Image.new('L', im.size, 0)
    f = 220
    ImageDraw.Draw(mask).rectangle((f, f, im.width - f, im.height - f), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(f / 2.2))
    canvas.paste(im, (ox, oy), mask)
    return canvas
sp = splash()
sp.save(os.path.join(AST, 'splash.png'))
sp.save(os.path.join(AST, 'splash-dark.png'))

# ---------- شاشة البدء داخل التطبيق + شعار الشريط العلوي ----------
brand.save(os.path.join(WWW, 'splash.jpg'), quality=88, optimize=True, progressive=True)
scale_w(WORD, 560).save(os.path.join(WWW, 'icons', 'logo.png'), optimize=True)
print('done')
    
