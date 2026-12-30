"""Works out whose block is whose for the city view lab: districts.json and districts.png (one grey level per district).

The browser build's districts are not in city.json. Two recorded raids are of ONE campaign (HQ at 373, -296): raid_turn
(before the second run) and raid_works (its next raid). Their `blocks` say which blocks were ours each time, their `sites`
where each district's site is. A block goes to the nearest site of the group that took it then. Ground nobody took yet goes to the
nearest known site of any recorded raid: those shapes are stand-ins, the sites are real places of the city.
    python3 tools/city_view_lab/make_districts.py
"""
import glob
import json
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
FIXTURES = os.path.join(HERE, "..", "raid_board_lab", "fixtures")
SIZE, FROM, TO = 1024, -5120.0, 5120.0
APART = 700.0  # a stand-in site is at least this far (metres) from every other
FAR = 900.0  # beyond this from any block there is no city
# Read off docs/storyboards/city_directions.jpg, which was drawn from the browser build: the free harbour and their HQ.
HARBOUR, TOWER = ("HARBOR", "HERON HARBOR", -1868, -729), ("CORP", "SOLACE", -3141, -950)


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
    city, first, second = load("city.json"), load("raid_turn.json"), load("raid_works.json")
    sites = [(s["kind"], s["name"], s["x"], s["y"]) for s in second["sites"]] + [HARBOUR, TOWER]
    early = {s["name"] for s in first["sites"]}
    for path in sorted(glob.glob(os.path.join(FIXTURES, "raid_*.json"))):
        for s in load(os.path.basename(path))["sites"]:
            if s["kind"] != "HQ" and all(np.hypot(s["x"] - q[2], s["y"] - q[3]) > APART for q in sites):
                name = s["name"] if s["name"] not in {q[1] for q in sites} else "OLD " + s["name"]
                sites.append((s["kind"], name, s["x"], s["y"]))
    at = np.array([s[2:] for s in sites], float)
    known = len(second["sites"])
    group = {"early": [i for i in range(known) if sites[i][1] in early], "late": [i for i in range(known) if sites[i][1] not in early],
             "rest": list(range(known, len(sites)))}
    mids, owner = [], []
    for i, b in enumerate(city["blocks"]):
        c = np.array(b, float).reshape(-1, 2).mean(0)
        g = group["early" if first["blocks"][i] == 2 else "late" if second["blocks"][i] == 2 else "rest"]
        mids.append(c)
        owner.append(g[int(np.argmin(np.hypot(*(at[g] - c).T)))])
    # the map: each point belongs to its nearest block corner's district, so that streets are somebody's too
    corners = np.concatenate([np.concatenate([p := np.array(b, float).reshape(-1, 2), p * 0.5 + p.mean(0) * 0.5, p.mean(0)[None]]) for b in city["blocks"]])
    whose = np.concatenate([[o] * (2 * (len(b) // 2) + 1) for o, b in zip(owner, city["blocks"])])
    axis = FROM + (np.arange(SIZE) + 0.5) * (TO - FROM) / SIZE
    grid = np.stack(np.meshgrid(axis, axis), -1).reshape(-1, 2)
    far, best = nearest(corners, grid)
    out = np.where(far < FAR, whose[best] + 1, 0).astype(np.uint8).reshape(SIZE, SIZE)
    Image.fromarray(out, "L").save(os.path.join(HERE, "districts.png"))
    with open(os.path.join(HERE, "districts.json"), "w") as f:
        json.dump({"from": FROM, "to": TO, "sites": [{"id": i + 1, "kind": s[0], "name": s[1], "x": s[2], "y": s[3], "blocks": owner.count(i), "real": i < known} for i, s in enumerate(sites)]}, f, indent=1)
    for i, s in enumerate(sites):
        print(i + 1, s, owner.count(i))


main()
