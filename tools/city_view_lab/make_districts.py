"""Whose block is whose in one campaign of the browser build, as the city view wants it: districts.json (the places, by the rules' own
number, our HQ = 0) and districts.png (red: the district's number + 1, 0 = nobody's; green: houses are near, only there a street has light).

All of it is read from tools/raid_board_lab/fixtures/world_1.json, which the browser build's rules wrote. Only their HQ is no district
there: it stands where docs/storyboards/city_directions.jpg has it, on nobody's blocks, as number 30. (`drawn_up.*` beside this is the
map of before, with drawn-up districts and other numbers: only the first lab of stage 1 still reads it.)
    python3 tools/city_view_lab/make_districts.py
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "content", "city")
FIXTURES = os.path.join(HERE, "..", "raid_board_lab", "fixtures")
SIZE, FROM, TO = 1024, -5120.0, 5120.0
BESIDE = 45.0  # a street this close (metres) to a house has light
FAR = 900.0  # beyond this from any block there is no city
THEIRS = {"id": 30, "kind": "CORP", "name": "SOLACE", "x": -3141, "y": -950, "tier": 3, "takes": ""}
YARD = 800.0  # nobody's blocks this close to their HQ are its ground


def load(name):
    with open(os.path.join(FIXTURES, name)) as f:
        return json.load(f)


def nearest(points, grid):
    """Distance to and index of the nearest of `points` for every point of `grid`: by cells, without scipy."""
    cell = 160.0
    keys = {}
    for i, c in enumerate(np.floor(points / cell).astype(int)):
        keys.setdefault(tuple(c), []).append(i)
    far, best = np.full(len(grid), np.inf), np.zeros(len(grid), int)
    where = np.floor(grid / cell).astype(int)
    order = np.lexsort(where.T)
    split = np.flatnonzero(np.any(np.diff(where[order], axis=0), axis=1)) + 1
    reach = int(np.ceil(FAR / cell))
    for part in np.split(order, split):
        x, y = where[part[0]]
        for ring in range(reach + 1):  # look further out until nothing nearer can be left
            near = [i for a in range(x - ring, x + ring + 1) for b in range(y - ring, y + ring + 1) if max(abs(a - x), abs(b - y)) == ring for i in keys.get((a, b), ())]
            if near:
                d = np.hypot(*(points[near][None] - grid[part][:, None]).transpose(2, 0, 1))
                k = d.argmin(1)
                better = d[np.arange(len(part)), k] < far[part]
                far[part[better]], best[part[better]] = d[np.arange(len(part)), k][better], np.array(near)[k][better]
            if far[part].max() <= ring * cell:
                break
    return far, best


def main():
    city, world = load("city.json"), load("world_1.json")
    blocks = [np.array(b, float).reshape(-1, 2) for b in city["blocks"]]
    sites = world["districts"] + [THEIRS]
    whose = np.zeros(len(blocks), int)  # number + 1
    for s in world["districts"]:
        whose[s["blocks"]] = s["id"] + 1
    for i, b in enumerate(blocks):
        if not whose[i] and np.hypot(*(b.mean(0) - (THEIRS["x"], THEIRS["y"]))) < YARD:
            whose[i] = THEIRS["id"] + 1
    # each point belongs to its nearest block, so that streets are somebody's too
    corners = np.concatenate([np.concatenate([b, b * 0.5 + b.mean(0) * 0.5, b.mean(0)[None]]) for b in blocks])
    owner = np.repeat(whose, [2 * len(b) + 1 for b in blocks])
    axis = FROM + (np.arange(SIZE) + 0.5) * (TO - FROM) / SIZE
    grid = np.stack(np.meshgrid(axis, axis), -1).reshape(-1, 2)
    far, best = nearest(corners, grid)
    out = np.where(far < FAR, owner[best], 0).reshape(SIZE, SIZE)
    paper = Image.new("L", (SIZE, SIZE))  # the blocks themselves are exactly the rules'
    paper.putdata(out.astype(np.uint8).ravel().tolist())
    draw = ImageDraw.Draw(paper)
    for b, o in zip(blocks, whose):
        draw.polygon([tuple((p - FROM) * SIZE / (TO - FROM)) for p in b], fill=int(o))
    near = Image.new("L", (SIZE, SIZE))
    draw = ImageDraw.Draw(near)
    for b in city["buildings"]:
        foot = np.array(b[1:], float).reshape(-1, 2)
        if len(foot) > 2:
            draw.polygon([tuple((p - FROM) * SIZE / (TO - FROM)) for p in foot], fill=255)
    near = near.filter(ImageFilter.MaxFilter(2 * round(BESIDE * SIZE / (TO - FROM)) + 1))
    Image.merge("RGB", (paper, near, Image.new("L", (SIZE, SIZE)))).save(os.path.join(OUT, "districts.png"))
    keep = ("id", "kind", "name", "x", "y", "tier", "takes", "next")
    with open(os.path.join(OUT, "districts.json"), "w") as f:
        json.dump({"from": FROM, "to": TO, "start": world["start"], "boss": world["boss"], "sites": [{k: s[k] for k in keep if k in s} for s in sites]}, f, indent=1)
    for s in sites:
        print(s["id"], s["kind"], s["name"], int((whose == s["id"] + 1).sum()), "blocks")


main()
