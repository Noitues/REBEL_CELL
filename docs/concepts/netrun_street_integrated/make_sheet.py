"""The integrated netrun street (B-106 / B-107), review sheet: the game captures of art/netrun-street-integrated (the
rooms are the city's own buildings cut away from the street camera with our 3D room kit inside, the links lines on the
road along the real street, underground rooms below grade with the foreground cut, the MAINFRAME sign only inside Rebel
Cell territory) beside the golden plates they target (street_r2 walls open: rooms as lit openings in the real frontage;
v5 T2 K6: the cutaway room as seen in the city).

Captures come from tools/b_capture/street_integrated_capture.tscn (art clone, branch art/netrun-street-integrated):
land.png, hover.png, visited.png, ug.png, mf.png (or mf_out.png) and its log (STREETINT lines).

Run: python make_sheet.py <capture dir> <capture log>   (from docs/concepts/netrun_street_integrated)
Writes sheet.jpg here.
"""
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
CONCEPTS = os.path.dirname(HERE)
FONTS = 'D:/rc_art/street_integrated/assets/fonts/'
BG = (16, 16, 22)
HI = (238, 240, 246)
MID = (160, 166, 182)
PINK = (255, 92, 178)
ACID = (190, 255, 60)
PLATES = [
    ('route_map_graph/street_r2/plates/03_OVERVIEW_route_overlay_s1_plate.png',
     'TARGET  golden plate: street, walls open (rooms = lit openings in the real frontage)'),
    ('transitions/v5/t02_street_to_room.jpg',
     'TARGET  v5 T2: K6 cutaway room in its building (crop)'),
]
SHOTS = [
    ('land.png', 'landing: options open in their own buildings, amber rings, links on the road'),
    ('hover.png', 'next step hovered (pick B): pink ring, brighter room, pink link'),
    ('visited.png', 'visited: walked rooms dim, turned toward our colour, lime path on the road'),
    ('ug.png', 'underground room: foreground cut over it only, the rest solid'),
    ('mf.png', 'MAINFRAME in Rebel Cell territory: the shop room with its sign'),
    ('mf_out.png', 'MAINFRAME outside Rebel Cell territory: the 3D room, no sign'),
]


def font(name, size):
    p = FONTS + name
    return ImageFont.truetype(p, size) if os.path.exists(p) else ImageFont.load_default()


def fit(im, w, h):
    return im.convert('RGB').resize((w, h), Image.LANCZOS)


def main():
    src = sys.argv[1]
    log = open(sys.argv[2], encoding='utf-8', errors='replace').read() if len(sys.argv) > 2 else ''
    tw, th, pad, cap = 760, 428, 16, 34
    cols = 2
    shots = [(f, t) for f, t in SHOTS if os.path.exists(os.path.join(src, f))]
    tiles = len(PLATES) + len(shots)
    rows = (tiles + cols - 1) // cols
    W = cols * (tw + pad) + pad
    H = 110 + rows * (th + cap + pad) + 120
    sh = Image.new('RGB', (W, H), BG)
    d = ImageDraw.Draw(sh)
    fa, fs = font('Anton-Regular.ttf', 32), font('IBMPlexSansCondensed-Medium.ttf', 18)
    d.text((pad, 10), 'Integrated netrun street: cutaway rooms in the real city, links on the road (B-106 / B-107)', font=fa, fill=HI)
    seed = re.search(r'STREETINT seed=(\d+) city_seed=(-?\d+)', log)
    d.text((pad, 58), 'campaign seed %s, its own city (Solace only); in-street pose; game captures, art/netrun-street-integrated'
           % (seed.group(1) if seed else '?'), font=fs, fill=MID)
    y0 = 100
    k = 0
    for path, title in PLATES:
        im = Image.open(os.path.join(CONCEPTS, path))
        if path.endswith('t02_street_to_room.jpg'):
            # K6 (row 2, right): the cutaway room in its building
            W0, H0 = im.size
            im = im.crop((int(W0 * 0.668), int(H0 * 0.193), int(W0 * 0.982), int(H0 * 0.333)))
        x = pad + (k % cols) * (tw + pad)
        y = y0 + (k // cols) * (th + cap + pad)
        sh.paste(fit(im, tw, th), (x, y))
        d.rectangle((x, y, x + tw - 1, y + th - 1), outline=PINK, width=3)
        d.text((x, y + th + 6), title, font=fs, fill=PINK)
        k += 1
    for f, title in shots:
        im = Image.open(os.path.join(src, f))
        x = pad + (k % cols) * (tw + pad)
        y = y0 + (k // cols) * (th + cap + pad)
        sh.paste(fit(im, tw, th), (x, y))
        d.rectangle((x, y, x + tw - 1, y + th - 1), outline=ACID, width=2)
        d.text((x, y + th + 6), 'GAME  ' + title, font=fs, fill=HI)
        k += 1
    y = y0 + rows * (th + cap + pad)
    if not os.path.exists(os.path.join(src, 'mf.png')):
        d.text((pad, y), 'No MAINFRAME room in Rebel Cell territory came into frame on the streets walked (see the log census).',
               font=fs, fill=MID)
        y += 26
    done = re.search(r'STREETINT done streets=(\d+)', log)
    d.text((pad, y), 'streets walked: %s; STREETINT lines in the capture log list every shown room (type, underground, territory, sign).'
           % (done.group(1) if done else '?'), font=fs, fill=MID)
    out = os.path.join(HERE, 'sheet.jpg')
    sh.save(out, quality=88)
    print('ok', out)


if __name__ == '__main__':
    main()
