# -*- coding: utf-8 -*-
"""Generate Steam Workshop artwork for Tag Switch Planner.

Outputs (in ../workshop/):
  thumbnail.png   600x337  cover
  preview_1.png  1280x720  three tabs overview
  preview_2.png  1280x720  route planning
  preview_3.png  1280x720  browse + hover tooltip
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


# ---------------------------------------------------------------- 2. preview 1

def preview_header(cv, w, title, en_title, sub):
    paste_icon(cv, 52, 34, 100, glow=True)
    put_text(cv, 168, 40, title, font(F_ZH, 42), GOLD_GRAD, shadow=(0, 3, 3, 160))
    put_text(cv, 170, 102, en_title, font(F_EN, 17), GOLD_L, spacing=2)
    put_text(cv, w - 56, 58, sub, font(F_ZHR, 17), MUTED, anchor="rt")


def make_preview_1():
    w, h = 1280, 720
    cv = make_bg(w, h, seed=21)
    frame(cv, w, h, inset=12, r=16)
    preview_header(cv, w, "一个窗口，规划每一次猴戏", "ONE WINDOW  ·  EVERY TAG SWITCH",
                   "EU4 1.37.5  ·  Harmony 0.4  ·  v0.1")
    cy, ch, cw = 176, 442, 371
    xs = [56, 455, 854]

    card(cv, xs[0], cy, cw, ch, "现状", "NOW")
    bullets(cv, xs[0] + 26, cy + 96, cw - 52, [
        "当前持有的永久修正与限时修正，按分类筛选查看。",
        "每条注明效果数值与来源：任务、决议或事件。",
        "悬停或点「详情」，弹出完整触发条件说明。",
        "右侧面板汇总当前核心数值。",
    ])

    card(cv, xs[1], cy, cw, ch, "路线", "ROUTE")
    bullets(cv, xs[1] + 26, cy + 96, cw - 52, [
        "社区推荐路线：7 条经 1.37.5 终局规则校验，标注当前站与下一站。",
        "自定义路线：自由添加变身与要拿的修正，可调整顺序、附注年份。",
        "旁栏实时累计已选修正总数，并提示顺序或终局错误。",
    ])

    card(cv, xs[2], cy, cw, ch, "浏览", "BROWSE")
    bullets(cv, xs[2] + 26, cy + 96, cw - 52, [
        "12 类：永久 / 限时修正、任务、决议、理念、政策、改革、时代、特权、触发修正、奇观、国家理念。",
        "按军事 / 经济 / 行政 / 外交 / 其他筛选，查看全部效果与触发条件。",
        "每页 10 条，可翻页浏览全库。",
    ])

    footer(cv, w, h, "只读辅助 · 不修改存档与游戏状态", "github.com/jadelin628-max/tag-switch-planner")
    cv.resize((w, h), Image.LANCZOS).convert("RGB").save(os.path.join(OUT, "preview_1.png"), optimize=True)


# ---------------------------------------------------------------- 3. preview 2

def make_preview_2():
    w, h = 1280, 720
    cv = make_bg(w, h, seed=33)
    frame(cv, w, h, inset=12, r=16)
    preview_header(cv, w, "路线规划：社区推荐 × 自定义", "ROUTE PLANNER  ·  COMMUNITY & CUSTOM",
                   "1.37.5 终局规则校验")
    top, ch = 172, 462
    lx, lw = 56, 566
    rx, rw = 656, 568

    card(cv, lx, top, lw, ch, "社区推荐路线", "COMMUNITY")
    y = bullets(cv, lx + 26, top + 92, lw - 52, [
        "7 条路线按 1.37.5 终局规则校验，不会锁死后续变身。",
        "标出当前所在站、下一站与原因；终局 tag 醒目标注。",
    ], size=19.5, lh=30, gap=10)
    hline(cv, lx + 26, lx + lw - 26, y + 2, (232, 184, 92, 90), 1)
    put_text(cv, lx + 26, y + 14, "收录路线", font(F_ZH, 16), GOLD_D)
    routes = [
        ("勃兰登堡", "普鲁士", "德意志", True),
        ("条顿骑士团", "普鲁士", "德意志", True),
        ("萨伏依", "撒丁-皮埃蒙特", "意大利", True),
        ("萨伏依", "撒丁-皮埃蒙特", "罗马帝国", True),
        ("佛罗伦萨", "托斯卡纳", "意大利", True),
        ("建州女真", "满洲", "清", True),
        ("卡斯蒂利亚", "西班牙", None, True),
    ]
    ry = y + 44
    fzh = font(F_ZHR, 16.5)
    d = ImageDraw.Draw(Image.new("L", (1, 1)))
    for st in routes:
        parts = [p for p in st[:3] if p]
        line = "  →  ".join(parts)
        put_text(cv, lx + 34, ry, line, fzh, CREAM)
        tw = d.textlength(line, font=fzh) / S
        wbad = chip(cv, lx + 34 + tw + 14, ry - 3, "终局", font(F_ZH, 12), padx=8, h=21,
                    fill=(70, 30, 24, 220), outline=(214, 120, 70, 255), color=(255, 200, 160, 255))
        ry += 27.5

    card(cv, rx, top, rw, ch, "自定义路线", "CUSTOM")
    bullets(cv, rx + 26, top + 92, rw - 52, [
        "添加变身：在可成立国家中挑选下一站，并显示成立条件。",
        "选择修正：右栏实时列出该站可拿的永久 / 限时修正与效果。",
        "上移 / 下移 / 删除调整顺序；年份 ± 逐站附注（1444–1821）。",
        "旁栏累计：已选修正总数与效果合计一目了然。",
        "自动警告：顺序不可直达、非末站终局 tag、缺少前置国家。",
    ], size=19.5, lh=30, gap=11)

    footer(cv, w, h, "只读辅助 · 不修改存档与游戏状态", "github.com/jadelin628-max/tag-switch-planner")
    cv.resize((w, h), Image.LANCZOS).convert("RGB").save(os.path.join(OUT, "preview_2.png"), optimize=True)


# ---------------------------------------------------------------- 4. preview 3

def make_preview_3():
    w, h = 1280, 720
    cv = make_bg(w, h, seed=45)
    frame(cv, w, h, inset=12, r=16)
    preview_header(cv, w, "浏览全库 与 悬浮窗提示", "BROWSE EVERYTHING  ·  HOVER FOR DETAILS",
                   "1117 项修正  ·  全量条件")
    top, ch = 172, 462
    lx, lw = 56, 566
    rx, rw = 656, 568

    card(cv, lx, top, lw, ch, "浏览", "BROWSE")
    y = top + 94
    put_text(cv, lx + 26, y, "分类（12 类）", font(F_ZH, 16), GOLD_D)
    cats = ["永久修正", "限时修正", "任务奖励", "决议", "理念", "政策", "政体改革",
            "时代能力", "阶层特权", "触发修正", "奇观", "国家理念"]
    cx, cy = lx + 26, y + 28
    cf = font(F_ZHR, 15)
    for c in cats:
        cw = ImageDraw.Draw(Image.new("L", (1, 1))).textlength(c, font=cf) / S + 18
        if cx + cw > lx + lw - 26:
            cx = lx + 26
            cy += 35
        chip(cv, cx, cy, c, cf, padx=9, h=28)
        cx += cw + 7
    y = cy + 46
    put_text(cv, lx + 26, y, "修正类型筛选", font(F_ZH, 16), GOLD_D)
    cx = lx + 26
    for c in ["全部", "军事", "经济", "行政", "外交", "其他"]:
        cw = chip(cv, cx, y + 26, c, cf, padx=13, h=29,
                  fill=(40, 62, 120, 235) if c == "全部" else (22, 42, 86, 230))
        cx += cw + 8
    y = bullets(cv, lx + 26, y + 70, lw - 52, [
        "展示全部修正效果与触发条件（任务 / 决议 / 事件来源）。",
        "按名称排序、每页 10 条，可翻页回绕。",
    ], size=19, lh=29, gap=10)

    card(cv, rx, top, rw, ch, "悬浮窗提示", "TOOLTIP")
    bullets(cv, rx + 26, top + 92, rw - 52, [
        "鼠标悬停任意修正：现状、路线、浏览列表均支持。",
        "弹出完整触发信息：效果数值、来源与触发条件。",
        "入口图标数字 = 当前可触发（可完成）修正数。",
    ], size=19.5, lh=30, gap=11)
    # tooltip mock
    tx, ty, tw_, th = rx + 30, top + 242, rw - 60, 190
    rrect(cv, (tx, ty, tx + tw_, ty + th), 10, fill=(8, 14, 30, 245), outline=GOLD, width=1.5)
    diamond(cv, tx + 20, ty + 24, 4.2, GOLD)
    put_text(cv, tx + 32, ty + 13, "一支拥有国家的军队  (An Army with a State)", font(F_ZH, 17), GOLD_L)
    put_text(cv, tx + 20, ty + 43, "永久  ·  普鲁士 / 勃兰登堡", font(F_ZHR, 14), MUTED)
    hline(cv, tx + 20, tx + tw_ - 112, ty + 66, (232, 184, 92, 90), 1)
    fx_lines = [
        ("效果：操练获得 +25% · 操练衰减 -25%", CREAM),
        ("　　　补员花费 -15%", CREAM),
        ("来源：任务 一支拥有国家的军队（前置 2）", CREAM),
        ("条件：行政科技 10 · 新教 · 核心持有 柏林", MUTED),
        ("注：2 处脚本效果会移除该修正。", MUTED),
    ]
    fy = ty + 76
    for ln, col in fx_lines:
        put_text(cv, tx + 20, fy, ln, font(F_ZHR, 14), col)
        fy += 21.5
    # entry icon with badge on the right side of the tooltip
    ix, iy, isz = tx + tw_ - 98, ty + (th - 84) // 2, 84
    paste_icon(cv, ix, iy, isz, glow=True)
    d = ImageDraw.Draw(cv)
    bx, by, br = px(ix + isz - 10), px(iy + 8), px(16)
    d.ellipse([bx - br, by - br, bx + br, by + br], fill=(150, 28, 28, 255), outline=GOLD, width=px(1.6))
    put_text(cv, ix + isz - 10, iy + 8, "5", font(F_ZH, 17), GOLD_L, anchor="mm")

    footer(cv, w, h, "只读辅助 · 不修改存档与游戏状态", "github.com/jadelin628-max/tag-switch-planner")
    cv.resize((w, h), Image.LANCZOS).convert("RGB").save(os.path.join(OUT, "preview_3.png"), optimize=True)


if __name__ == "__main__":
    make_thumbnail()
    make_preview_1()
    make_preview_2()
    make_preview_3()
    for f in ("thumbnail.png", "preview_1.png", "preview_2.png", "preview_3.png"):
        im = Image.open(os.path.join(OUT, f))
        print(f, im.size, os.path.getsize(os.path.join(OUT, f)) // 1024, "KB")
