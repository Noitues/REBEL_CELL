"""PZ1 item 3: frame-continuity check over a captured jack-in / jack-out (pcn1_capture.gd --step=1 frames + frames.csv).

usage: python tools/b_capture/frame_continuity.py <frames_dir> [--csv <frames.csv>] [--step in|out] [--max 45]
           [--spike 3.0] [--floor 12] [--exempt <regex>] [--out <prefix>]

Per saved frame the mean |frame - previous| (0..255, on a 160x90 gray). A frame FAILS when its change is above `--max`
(a cut, whatever the neighbours), or above `--floor` and `--spike` times the median change of the 3 frames on each side
(an isolated jump: a fast camera push changes every frame alike, a cut or a pop changes one). Frames whose frames.csv
motion column matches `--exempt` (the planned dissolve beats) are reported but never fail.
Writes <out>_curve.csv (frame, mean, p95, spike ratio, verdict) and <out>_curve.png (failing frames red, exempt grey).
Exit 0: no failing frame; 1: some frame failed; 2: bad input. One plain command; never python from stdin.
"""
import argparse
import csv
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw


def load_labels(path, step):
    labels = {}
    if not path or not os.path.exists(path):
        return labels
    with open(path, newline='') as fh:
        for row in csv.DictReader(fh):
            if step and row.get('step') != step:
                continue
            try:
                labels[int(row['i'])] = row.get('motion', '')
            except (KeyError, ValueError):
                pass
    return labels


def curve(frames_dir):
    files = sorted(f for f in os.listdir(frames_dir) if f.startswith('f_') and f.endswith('.jpg'))
    idx = [int(f[2:6]) for f in files]
    rows = []
    prev = None
    for i, f in zip(idx, files):
        g = np.asarray(Image.open(os.path.join(frames_dir, f)).convert('L').resize((160, 90)), dtype=np.float32)
        if prev is not None:
            d = np.abs(g - prev)
            rows.append([i, float(d.mean()), float(np.percentile(d, 95))])
        prev = g
    return rows


def judge(rows, labels, a):
    ex = re.compile(a.exempt) if a.exempt else None
    means = [r[1] for r in rows]
    out = []
    for k, (i, m, p95) in enumerate(rows):
        near = means[max(0, k - 3):k] + means[k + 1:k + 4]
        med = float(np.median(near)) if near else 0.0
        ratio = m / max(med, 0.5)
        bad = m > a.max or (m > a.floor and ratio > a.spike)
        exempt = bool(ex and ex.search(labels.get(i, '')))
        out.append((i, m, p95, ratio, 'exempt' if (bad and exempt) else ('FAIL' if bad else 'ok')))
    return out


def draw(res, path, title, a):
    cw, ch = 1200, 360
    cv = Image.new('RGB', (cw, ch), (16, 16, 20))
    dr = ImageDraw.Draw(cv)
    top = max([r[1] for r in res] + [a.max * 1.1])
    n = max(len(res), 1)
    for k, (i, m, p95, ratio, v) in enumerate(res):
        x = 40 + int(k * (cw - 60) / n)
        y = ch - 30 - int(m / top * (ch - 60))
        col = (255, 70, 70) if v == 'FAIL' else ((140, 140, 140) if v == 'exempt' else (80, 220, 255))
        dr.line([(x, ch - 30), (x, y)], fill=col, width=max(1, (cw - 60) // n - 1))
    for t, c in ((a.floor, (90, 90, 60)), (a.max, (200, 80, 80))):
        y = ch - 30 - int(t / top * (ch - 60))
        dr.line([(40, y), (cw - 20, y)], fill=c)
        dr.text((4, y - 6), '%.0f' % t, fill=(220, 220, 120))
    worst = max(res, key=lambda r: r[1]) if res else (-1, 0.0)
    fails = [r[0] for r in res if r[4] == 'FAIL']
    dr.text((44, 6), '%s: mean |frame - previous| (0..255); max %.1f at f%d; fails %s' % (title, worst[1], worst[0],
            ','.join('f%d' % f for f in fails[:12]) or 'none'), fill=(255, 255, 255))
    cv.save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('frames_dir')
    ap.add_argument('--csv', default='')
    ap.add_argument('--step', default='')
    ap.add_argument('--max', type=float, default=45.0)
    ap.add_argument('--spike', type=float, default=3.0)
    ap.add_argument('--floor', type=float, default=12.0)
    ap.add_argument('--exempt', default='')
    ap.add_argument('--out', default='')
    a = ap.parse_args()
    if not os.path.isdir(a.frames_dir):
        print('frame_continuity: no folder', a.frames_dir)
        return 2
    step = a.step or os.path.basename(os.path.normpath(a.frames_dir))
    csv_path = a.csv or os.path.join(os.path.dirname(os.path.normpath(a.frames_dir)), 'frames.csv')
    rows = curve(a.frames_dir)
    if not rows:
        print('frame_continuity: no frames in', a.frames_dir)
        return 2
    res = judge(rows, load_labels(csv_path, step), a)
    outp = a.out or os.path.normpath(a.frames_dir) + '_continuity'
    with open(outp + '_curve.csv', 'w', newline='') as fh:
        w = csv.writer(fh)
        w.writerow(['frame', 'mean_abs', 'p95_abs', 'spike_ratio', 'verdict'])
        for r in res:
            w.writerow([r[0], '%.2f' % r[1], '%.0f' % r[2], '%.2f' % r[3], r[4]])
    draw(res, outp + '_curve.png', os.path.basename(outp), a)
    fails = [r for r in res if r[4] == 'FAIL']
    worst = max(res, key=lambda r: r[1])
    print('frame_continuity: %d frames, max change %.1f at f%d, %d exempt over the limit, %d FAIL%s' % (
        len(res), worst[1], worst[0], sum(1 for r in res if r[4] == 'exempt'), len(fails),
        (': ' + ', '.join('f%d (%.1f, x%.1f)' % (r[0], r[1], r[3]) for r in fails[:10])) if fails else ''))
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
