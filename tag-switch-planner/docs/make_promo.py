# -*- coding: utf-8 -*-
"""Generate Steam Workshop artwork for Tag Switch Planner.

Outputs (in ../workshop/):
  thumbnail.png   600x337  Workshop cover
No preview/slide images are generated before the first public release.
Run:  python docs/make_promo.py
"""
import math
import os
import random
import re

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ICON = os.path.join(HERE, "icon.png")
OUT = os.path.join(ROOT, "workshop")

S = 2  # supersample factor
FONT_DIR = "C:/Windows/Fonts"
F_ZH = os.path.join(FONT_DIR, "msyhbd.ttc")
F_ZHR = os.path.join(FONT_DIR, "msyh.ttc")
F_EN = os.path.join(FONT_DIR, "georgiab.ttf")
F_ENG = os.path.join(FONT_DIR, "georgia.ttf")

NAVY = (13, 26, 58)
NAVY_D = (5, 10, 26)
CARD = (17, 33, 70, 205)
GOLD = (232, 184, 92, 255)
GOLD_D = (196, 144, 58, 255)
GOLD_L = (255, 238, 186, 255)
CREAM = (243, 232, 207, 255)
MUTED = (190, 172, 134, 255)
GOLD_GRAD = ((255, 246, 205), (206, 148, 52))

_cache = {}


def px(v):
    return int(round(v * S))


def font(path, size):
    key = (path, size)
    if key not in _cache:
        _cache[key] = ImageFont.truetype(path, px(size))
    return _cache[key]


def rrect(cv, box, r, fill=None, outline=None, width=1):
    d = ImageDraw.Draw(cv)
    d.rounded_rectangle([px(box[0]), px(box[1]), px(box[2]), px(box[3])],
                        radius=px(r), fill=fill, outline=outline, width=max(1, px(width)))


def diamond(cv, cx, cy, r, fill, outline=None):
    d = ImageDraw.Draw(cv)
    pts = [(px(cx - r), px(cy)), (px(cx), px(cy - r)), (px(cx + r), px(cy)), (px(cx), px(cy + r))]
    d.polygon(pts, fill=fill, outline=outline)


def hline(cv, x1, x2, y, color, width=1):
    ImageDraw.Draw(cv).line([px(x1), px(y), px(x2), px(y)], fill=color, width=max(1, px(width)))


# ---------------------------------------------------------------- text engine

def _text_layer(txt, fnt, fill, spacing=0, pad=None):
    d = ImageDraw.Draw(Image.new("L", (1, 1)))
    pad = px(14) if pad is None else pad
    asc, desc = fnt.getmetrics()
    if spacing:
        ws = [d.textlength(ch, font=fnt) for ch in txt]
        tw = int(math.ceil(sum(ws) + px(spacing) * (len(txt) - 1)))
    else:
        ws = None
        tw = int(math.ceil(d.textlength(txt, font=fnt)))
    w, h = max(1, tw + pad * 2), asc + desc + pad * 2
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    if spacing:
        x = pad
        for ch, wd in zip(txt, ws):
            md.text((x, pad), ch, font=fnt, fill=255)
            x += wd + px(spacing)
    else:
        md.text((pad, pad), txt, font=fnt, fill=255)
    if isinstance(fill, tuple) and len(fill) == 2 and isinstance(fill[0], tuple):
        top, bot = fill
        grad = Image.new("RGB", (1, h))
        for yy in range(h):
            t = (yy - pad) / max(1.0, asc + desc - 1)
            t = min(1.0, max(0.0, t))
            grad.putpixel((0, yy), tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)))
        layer = grad.resize((w, h)).convert("RGBA")
    else:
        layer = Image.new("RGBA", (w, h), tuple(fill[:3]) + (255,))
    layer.putalpha(mask)
    return layer, pad, mask, tw, asc, desc


def put_text(cv, x, y, txt, fnt, fill, anchor="lt", spacing=0, shadow=None, opacity=255):
    """anchor: horizontal l/m/r + vertical t/m (top or middle of glyph box)."""
    layer, pad, mask, tw, asc, desc = _text_layer(txt, fnt, fill, spacing)
    w, h = layer.size
    gx = px(x)
    if anchor[0] == "m":
        gx -= tw // 2
    elif anchor[0] == "r":
        gx -= tw
    gy = px(y)
    if anchor[1] == "m":
        gy -= (asc + desc) // 2
    if shadow:
        dx, dy, blur, salpha = shadow
        sh = Image.new("RGBA", (w + px(blur * 3), h + px(blur * 3)), (0, 0, 0, 0))
        sm = Image.new("L", sh.size, 0)
        sm.paste(mask, (pad + px(blur * 1.5), pad + px(blur * 1.5)))
        sh.putalpha(sm.point(lambda v: int(v * salpha / 255)))
        sh = sh.filter(ImageFilter.GaussianBlur(px(blur)))
        cv.alpha_composite(sh, (gx - pad - px(blur * 1.5) + px(dx), gy - pad - px(blur * 1.5) + px(dy)))
    if opacity < 255:
        a = layer.getchannel("A").point(lambda v: v * opacity // 255)
        layer.putalpha(a)
    cv.alpha_composite(layer, (gx - pad, gy - pad))
    return tw / S


def wrap(txt, fnt, maxw):
    d = ImageDraw.Draw(Image.new("L", (1, 1)))
    lim = px(maxw)
    tokens = re.findall(r"[A-Za-z0-9./_+%#—-]+|\s+|.", txt)
    rows, cur = [], []
    closing = "，。、；：！？）》」”’%,.;:!?)"
    opening = "（《「“‘("
    for tk in tokens:
        if tk in closing and cur:
            cur.append(tk)
            continue
        if cur and cur[-1][-1] in opening:
            cur.append(tk)
            continue
        trial = "".join(cur) + tk
        if d.textlength(trial, font=fnt) <= lim or not "".join(cur).strip():
            cur.append(tk)
        else:
            rows.append(cur)
            cur = [tk.lstrip()] if tk.strip() else []
    if "".join(cur).strip():
        rows.append(cur)
    # avoid a very short orphan last line: pull tokens back from the previous line
    size_final = max(1, fnt.size // S)
    while len(rows) >= 2:
        last_w = d.textlength("".join(rows[-1]).strip(), font=fnt) / S
        if last_w >= 4.2 * size_final or len(rows[-2]) <= 4:
            break
        moved = rows[-2].pop()
        rows[-1].insert(0, moved)
    return ["".join(r).strip() for r in rows if "".join(r).strip()]


# ---------------------------------------------------------------- backdrop

def make_bg(w, h, seed=7, sparks=True):
    W, H = px(w), px(h)
    mask = Image.radial_gradient("L").resize((W, H), Image.BILINEAR)
    center = Image.new("RGB", (W, H), (24, 45, 94))
    edge = Image.new("RGB", (W, H), (5, 9, 24))
    bg = Image.composite(center, edge, mask).convert("RGBA")
    # soft diagonal sheen
    sheen = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sheen)
    sd.polygon([(0, px(h * 0.62)), (px(w * 0.55), 0), (px(w * 0.72), 0), (0, px(h * 0.86))],
               fill=(90, 130, 220, 18))
    sheen = sheen.filter(ImageFilter.GaussianBlur(px(18)))
    bg.alpha_composite(sheen)
    if sparks:
        rnd = random.Random(seed)
        sp = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        sd = ImageDraw.Draw(sp)
        for _ in range(int(w * h / 5200)):
            x = rnd.uniform(0, W)
            y = rnd.uniform(0, H)
            r = px(rnd.uniform(0.7, 1.9))
            a = rnd.randint(28, 95)
            sd.ellipse([x - r, y - r, x + r, y + r], fill=(255, 224, 160, a))
        bg.alpha_composite(sp)
    return bg


def frame(cv, w, h, inset=10, r=14):
    rrect(cv, (inset, inset, w - inset, h - inset), r, outline=GOLD, width=2.4)
    rrect(cv, (inset + 6, inset + 6, w - inset - 6, h - inset - 6), r - 4,
          outline=(212, 162, 74, 130), width=0.8)
    for cx, cy in [(inset, inset), (w - inset, inset), (inset, h - inset), (w - inset, h - inset)]:
        diamond(cv, cx, cy, 6.5, GOLD, outline=(60, 40, 10, 255))


def paste_icon(cv, x, y, size, glow=True):
    ic = Image.open(ICON).convert("RGBA")
    if glow:
        gl = Image.new("RGBA", (px(size * 1.5), px(size * 1.5)), (0, 0, 0, 0))
        gd = ImageDraw.Draw(gl)
        r = px(size * 0.66)
        gd.ellipse([px(size * 0.75) - r, px(size * 0.75) - r, px(size * 0.75) + r, px(size * 0.75) + r],
                   fill=(255, 196, 90, 70))
        gl = gl.filter(ImageFilter.GaussianBlur(px(size * 0.10)))
        cv.alpha_composite(gl, (px(x) - px(size * 0.25), px(y) - px(size * 0.25)))
    ic = ic.resize((px(size), px(size)), Image.LANCZOS)
    sh = Image.new("RGBA", ic.size, (0, 0, 0, 0))
    sh.putalpha(ic.getchannel("A").point(lambda v: v * 150 // 255))
    sh = sh.filter(ImageFilter.GaussianBlur(px(size * 0.025)))
    cv.alpha_composite(sh, (px(x), px(y) + px(size * 0.025)))
    cv.alpha_composite(ic, (px(x), px(y)))


def card(cv, x, y, w, h, title, sub):
    rrect(cv, (x, y, x + w, y + h), 16, fill=CARD, outline=GOLD_D, width=1.4)
    rrect(cv, (x + 1, y + 1, x + w - 1, y + 26), 15, fill=None, outline=None)
    # heading
    put_text(cv, x + 26, y + 22, title, font(F_ZH, 30), GOLD_GRAD, shadow=(0, 2, 2, 140))
    put_text(cv, x + w - 26, y + 36, sub, font(F_EN, 14), GOLD_D, anchor="rt", spacing=2.5)
    hline(cv, x + 26, x + w - 26, y + 76, (232, 184, 92, 110), 1.2)
    diamond(cv, x + 26, y + 76, 4.5, GOLD)


def bullets(cv, x, y, w, items, size=21, lh=33, gap=15, fill=CREAM, marker=GOLD):
    lines_all = []
    for it in items:
        ls = wrap(it, font(F_ZHR, size), w - 24)
        for i, ln in enumerate(ls):
            y0 = y
            if i == 0:
                diamond(cv, x + 8, y + size * 0.62, 4.2, marker)
            put_text(cv, x + 24, y0, ln, font(F_ZHR, size), fill)
            y += lh
        y += gap
    return y


def chip(cv, x, y, txt, fnt, padx=14, h=30, fill=(22, 42, 86, 230), outline=GOLD_D, color=CREAM):
    d = ImageDraw.Draw(Image.new("L", (1, 1)))
    tw = d.textlength(txt, font=fnt) / S
    w = tw + padx * 2
    rrect(cv, (x, y, x + w, y + h), h / 2, fill=fill, outline=outline, width=1.1)
    put_text(cv, x + padx, y + h / 2, txt, fnt, color, anchor="lm")
    return w


def footer(cv, w, h, left, right):
    put_text(cv, 58, h - 42, left, font(F_ZHR, 15), MUTED)
    put_text(cv, w - 58, h - 42, right, font(F_ZHR, 15), MUTED, anchor="rt")


# ---------------------------------------------------------------- 1. thumbnail

def make_thumbnail():
    w, h = 600, 337
    cv = make_bg(w, h, seed=11)
    frame(cv, w, h, inset=8, r=12)
    paste_icon(cv, 24, 58, 222)

    x0 = 262
    put_text(cv, x0, 46, "猴戏规划器", font(F_ZH, 56), GOLD_GRAD, shadow=(0, 4, 4, 170))
    put_text(cv, x0 + 2, 132, "TAG SWITCH PLANNER", font(F_EN, 20), CREAM, spacing=3)
    hline(cv, x0, 572, 172, (232, 184, 92, 170), 1.2)
    diamond(cv, x0, 172, 4.5, GOLD)
    put_text(cv, x0, 188, "EU4 1.37.5  ·  Harmony 辅助 Mod", font(F_ZHR, 17), MUTED)

    cx = x0
    for label in ["现状", "路线", "浏览"]:
        cw = chip(cv, cx, 240, label, font(F_ZH, 18), padx=20, h=34, fill=(24, 46, 96, 235), color=GOLD_L)
        cx += cw + 10
    put_text(cv, x0, 290, "只读规划  ·  中英双语  ·  悬浮窗提示", font(F_ZHR, 15), (205, 190, 155, 255))

    os.makedirs(OUT, exist_ok=True)
    out = cv.resize((w, h), Image.LANCZOS).convert("RGB")
    out.save(os.path.join(OUT, "thumbnail.png"), optimize=True)


if __name__ == "__main__":
    make_thumbnail()
    for f in ("thumbnail.png",):
        im = Image.open(os.path.join(OUT, f))
        print(f, im.size, os.path.getsize(os.path.join(OUT, f)) // 1024, "KB")
