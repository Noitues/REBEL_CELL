"""Flat low-fi drawing helpers. Ctx.text is a no-op when words=False (f2_nowords)."""
from PIL import Image, ImageDraw, ImageFont
import math

BG = (24, 26, 34); PANEL = (36, 40, 52); GREY = (110, 116, 130); LIGHT = (205, 210, 220)
CY = (40, 205, 225); CYD = (22, 110, 125); RED = (232, 70, 70); REDD = (120, 38, 44)
YEL = (245, 205, 50); WHITE = (240, 240, 245); GRN = (90, 200, 120)

class Ctx:
    def __init__(self, words=True, w=1280, h=720):
        self.words = words
        self.im = Image.new('RGB', (w, h), BG)
        self.d = ImageDraw.Draw(self.im)
        self.fonts = {}
    def font(self, s, bold=False):
        k = (s, bold)
        if k not in self.fonts:
            self.fonts[k] = ImageFont.truetype('C:/Windows/Fonts/' + ('arialbd.ttf' if bold else 'arial.ttf'), s)
        return self.fonts[k]
    def text(self, xy, s, size=16, fill=WHITE, bold=False, anchor='la'):
        if not self.words: return
        self.d.text(xy, str(s), font=self.font(size, bold), fill=fill, anchor=anchor)
    def rect(self, b, fill=None, outline=None, width=2, r=0):
        if r: self.d.rounded_rectangle(b, radius=r, fill=fill, outline=outline, width=width)
        else: self.d.rectangle(b, fill=fill, outline=outline, width=width)
    def bar(self, b, frac, fill, back=PANEL, outline=GREY):
        x0, y0, x1, y1 = b
        self.rect(b, fill=back, outline=outline, width=1)
        frac = max(0.0, min(1.0, frac))
        if frac > 0: self.rect((x0 + 1, y0 + 1, x0 + 1 + (x1 - x0 - 2) * frac, y1 - 1), fill=fill, width=0)
    def pips(self, x, y, n, total, fill, gap=18, r=6, off=GREY):
        for i in range(total):
            c = fill if i < n else None
            self.d.ellipse((x + i * gap - r, y - r, x + i * gap + r, y + r), fill=c, outline=fill if c else off, width=2)
    def arrow(self, a, b, col, w=5, head=14):
        self.d.line([a, b], fill=col, width=w)
        ang = math.atan2(b[1] - a[1], b[0] - a[0])
        p = [b, (b[0] - head * math.cos(ang - 0.45), b[1] - head * math.sin(ang - 0.45)),
             (b[0] - head * math.cos(ang + 0.45), b[1] - head * math.sin(ang + 0.45))]
        self.d.polygon(p, fill=col)
    def dashed(self, a, b, col, w=3, seg=10):
        L = math.hypot(b[0] - a[0], b[1] - a[1]); n = int(L // seg)
        for i in range(0, n, 2):
            t0 = i / n; t1 = min(1, (i + 1) / n)
            self.d.line([(a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0), (a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)], fill=col, width=w)
    def save(self, path):
        self.im.save(path)

def icon(ctx, kind, cx, cy, s=14, col=WHITE):
    d = ctx.d
    if kind == 'probe':      # triangle pointing right
        d.polygon([(cx - s, cy - s), (cx + s, cy), (cx - s, cy + s)], fill=col)
    elif kind == 'spike':    # 4-point star
        d.polygon([(cx, cy - s), (cx + s * .3, cy - s * .3), (cx + s, cy), (cx + s * .3, cy + s * .3), (cx, cy + s), (cx - s * .3, cy + s * .3), (cx - s, cy), (cx - s * .3, cy - s * .3)], fill=col)
    elif kind == 'hop':      # chevrons
        for dx in (-s * .5, s * .3):
            d.line([(cx + dx - s * .4, cy - s * .7), (cx + dx + s * .4, cy), (cx + dx - s * .4, cy + s * .7)], fill=col, width=4)
    elif kind == 'shove':    # arrow with bar
        d.line([(cx - s, cy), (cx + s * .5, cy)], fill=col, width=5); d.polygon([(cx + s * .4, cy - s * .6), (cx + s, cy), (cx + s * .4, cy + s * .6)], fill=col)
        d.line([(cx + s, cy - s), (cx + s, cy + s)], fill=col, width=4)
    elif kind == 'wall':     # brick wall
        d.rectangle((cx - s, cy - s * .7, cx + s, cy + s * .7), outline=col, width=3)
        d.line([(cx - s, cy), (cx + s, cy)], fill=col, width=3); d.line([(cx, cy - s * .7), (cx, cy)], fill=col, width=3); d.line([(cx - s * .5, cy), (cx - s * .5, cy + s * .7)], fill=col, width=3); d.line([(cx + s * .5, cy), (cx + s * .5, cy + s * .7)], fill=col, width=3)
    elif kind == 'bolt':     # lightning
        d.polygon([(cx + 2, cy - s), (cx - s * .6, cy + 2), (cx, cy + 2), (cx - 3, cy + s), (cx + s * .6, cy - 3), (cx, cy - 3)], fill=col)
    elif kind == 'gun':      # daemon: circle with barrel
        d.ellipse((cx - s * .7, cy - s * .7, cx + s * .7, cy + s * .7), fill=col); d.rectangle((cx, cy - 3, cx + s, cy + 3), fill=col)
    elif kind == 'clock':
        d.ellipse((cx - s, cy - s, cx + s, cy + s), outline=col, width=3); d.line([(cx, cy), (cx, cy - s * .7)], fill=col, width=3); d.line([(cx, cy), (cx + s * .5, cy)], fill=col, width=3)
    elif kind == 'swap':     # reroute: two arrows
        d.line([(cx - s, cy - s * .4), (cx + s, cy - s * .4)], fill=col, width=4); d.polygon([(cx + s, cy - s * .8), (cx + s * 1.4, cy - s * .4), (cx + s, cy)], fill=col)
        d.line([(cx + s, cy + s * .4), (cx - s, cy + s * .4)], fill=col, width=4); d.polygon([(cx - s, cy + s * .8), (cx - s * 1.4, cy + s * .4), (cx - s, cy)], fill=col)
    elif kind == 'plus':     # packet bits
        d.rectangle((cx - s * .2, cy - s, cx + s * .2, cy + s), fill=col); d.rectangle((cx - s, cy - s * .2, cx + s, cy + s * .2), fill=col)
    elif kind == 'times':
        d.line([(cx - s * .8, cy - s * .8), (cx + s * .8, cy + s * .8)], fill=col, width=6); d.line([(cx - s * .8, cy + s * .8), (cx + s * .8, cy - s * .8)], fill=col, width=6)
    elif kind == 'fork':
        d.line([(cx, cy + s), (cx, cy)], fill=col, width=5); d.line([(cx, cy), (cx - s * .8, cy - s)], fill=col, width=5); d.line([(cx, cy), (cx + s * .8, cy - s)], fill=col, width=5)
    elif kind == 'lock':
        d.rectangle((cx - s * .8, cy - s * .1, cx + s * .8, cy + s * .9), fill=col); d.arc((cx - s * .5, cy - s, cx + s * .5, cy + s * .2), 180, 360, fill=col, width=4)
    elif kind == 'skull':
        d.ellipse((cx - s, cy - s, cx + s, cy + s * .5), fill=col); d.rectangle((cx - s * .5, cy, cx + s * .5, cy + s), fill=col)
        d.ellipse((cx - s * .6, cy - s * .4, cx - s * .1, cy + s * .1), fill=BG); d.ellipse((cx + s * .1, cy - s * .4, cx + s * .6, cy + s * .1), fill=BG)
    elif kind == 'shield':
        d.polygon([(cx - s, cy - s), (cx + s, cy - s), (cx + s, cy), (cx, cy + s), (cx - s, cy)], fill=col)
    elif kind == 'eye':      # trace
        d.ellipse((cx - s, cy - s * .6, cx + s, cy + s * .6), outline=col, width=3); d.ellipse((cx - s * .35, cy - s * .35, cx + s * .35, cy + s * .35), fill=col)
    elif kind == 'core':
        d.polygon([(cx, cy - s), (cx + s, cy), (cx, cy + s), (cx - s, cy)], fill=col)
    elif kind == 'hold':
        d.rectangle((cx - s * .8, cy - s * .8, cx + s * .8, cy + s * .8), outline=col, width=3); d.rectangle((cx - s * .3, cy - s * .3, cx + s * .3, cy + s * .3), fill=col)
    else:
        d.ellipse((cx - s, cy - s, cx + s, cy + s), fill=col)

def card(ctx, x, y, w, h, kind, cost, label, sub='', border=CY, fill=PANEL, dim=False):
    ctx.rect((x, y, x + w, y + h), fill=fill, outline=GREY if dim else border, width=3, r=8)
    icon(ctx, kind, x + w / 2, y + h * 0.40, s=min(w, h) * 0.20, col=GREY if dim else border)
    ctx.pips(x + 14, y + 14, cost, cost, YEL if not dim else GREY, gap=16, r=5) if cost else None
    ctx.text((x + w / 2, y + h * 0.70), label, 15, WHITE, True, 'mm')
    if sub: ctx.text((x + w / 2, y + h * 0.86), sub, 12, LIGHT, False, 'mm')
