"""Works out whose block is whose for the city view lab: districts.json and districts.png (grey level = the district's id + 1, 0 is nobody's).

The browser build's districts are not in city.json. Two recorded raids are of ONE campaign (HQ at 373, -296): raid_turn
(before the second run) and raid_works (its next raid). Their `blocks` say which blocks were ours each time, their `sites`
where each district's site is. A block goes to the nearest site of the group that took it then. Ground nobody took yet goes to the
nearest known site of any recorded raid: those shapes are stand-ins, the sites are real places of the city.
A stand-in site that would lie on ground of a real one is moved to free ground near our border. Every district is made one piece: a bit that
hangs loose goes to the neighbour it touches most. The picture's second channel says where houses are near: only there a street has light.
    python3 tools/city_view_lab/make_districts.py
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
FIXTURES = os.path.join(HERE, "..", "raid_board_lab", "fixtures")
SIZE, FROM, TO = 1024, -5120.0, 5120.0
BESIDE = 45.0  # a street this close (metres) to a house has light
ROOM = 1000.0  # a moved stand-in site is at least this far from every other
FAR = 900.0  # beyond this from any block there is no city
# Sites that are not of that campaign, fixed so that ids never change: the free harbour and their HQ read off docs/storyboards/city_directions.jpg,
# which was drawn from the browser build, the rest from other recorded raids.
STAND_INS = [
    ("HARBOR", "HERON HARBOR", -1868, -729),
    ("CORP", "SOLACE", -3141, -950),
    ("HARBOR", "TAR HARBOR", -1692, 241),
    ("GARAGE", "MAPLE GARAGE", 788, 727),
    ("RADIO", "MOON MAST", 1576, -727),
    ("FREIGHT", "SMOKE YARD", -1394, -1879),
    ("FREIGHT", "COPPER YARD", -2492, 1322),
    ("MARKET", "PLUM MARKET", 2909, 2121),
    ("GARAGE", "OLD CHROME GARAGE", 1818, 2121),
    ("RADIO", "OLD NORTH MAST", 4051, 2271),
    ("MARKET", "OLD PEPPER MARKET", 2639, 3532),
    ("FREIGHT", "OLD CRANE YARD", 3515, -606),
    ("GARAGE", "RUBBER GARAGE", -2602, 2970),
    ("GARAGE", "CLUTCH GARAGE", -3479, -1935)]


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


def footprints(city):
    return [q for q in (np.array(b[1:], float).reshape(-1, 2) for b in city["buildings"]) if len(q) > 2]


def one_piece(out, at):
    """Gives every bit of a district that does not hang together with the part nearest its site to the neighbour it touches most."""
    for _ in range(3):
        label, parts = np.zeros(out.shape, int), []
        for y0, x0 in zip(*np.nonzero(out)):
            if label[y0, x0]:
                continue
            n, me, todo, spots, touch = len(parts) + 1, out[y0, x0], [(y0, x0)], [], {}
            label[y0, x0] = n
            while todo:
                y, x = todo.pop()
                spots.append((y, x))
                for a, b in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                    if 0 <= a < SIZE and 0 <= b < SIZE:
                        if out[a, b] == me:
                            if not label[a, b]:
                                label[a, b] = n
                                todo.append((a, b))
                        elif out[a, b]:
                            touch[out[a, b]] = touch.get(out[a, b], 0) + 1
            spots = np.array(spots)
            site = (at[me - 1] - FROM) * SIZE / (TO - FROM)
            parts.append((me, spots, touch, np.hypot(spots[:, 1] - site[0], spots[:, 0] - site[1]).min(), len(spots)))
        moved = 0
        for me in {p[0] for p in parts}:
            mine = sorted((p for p in parts if p[0] == me), key=lambda p: (p[3] > 3.0, -p[4]))
            for p in mine[1:]:
                if p[2]:
                    out[p[1][:, 0], p[1][:, 1]] = max(p[2], key=p[2].get)
                    moved += 1
        if not moved:
            return


def main():
    city, first, second = load("city.json"), load("raid_turn.json"), load("raid_works.json")
    sites = [(s["kind"], s["name"], s["x"], s["y"]) for s in second["sites"]] + STAND_INS
    early = {s["name"] for s in first["sites"]}
    at = np.array([s[2:] for s in sites], float)
    known = len(second["sites"])
    group = {"early": [i for i in range(known) if sites[i][1] in early], "late": [i for i in range(known) if sites[i][1] not in early],
             "rest": list(range(known, len(sites)))}
    mids = np.array([np.array(b, float).reshape(-1, 2).mean(0) for b in city["blocks"]])
    taken = np.array([first["blocks"][i] == 2 or second["blocks"][i] == 2 for i in range(len(mids))])
    middle = at[0]
    for i in group["rest"]:  # stand-ins that lie on ground of others
        if taken[np.argmin(np.hypot(*(mids - at[i]).T))] and sites[i][0] != "CORP":
            others = np.delete(at, i, 0)
            free = [m for m, t in zip(mids, taken) if not t and np.hypot(*(others - m).T).min() > ROOM]
            at[i] = np.round(min(free, key=lambda m: np.hypot(*(m - middle))))
            sites[i] = (*sites[i][:2], int(at[i][0]), int(at[i][1]))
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
    one_piece(out, at)
    near = Image.new("L", (SIZE, SIZE))
    draw = ImageDraw.Draw(near)
    for foot in footprints(city):
        draw.polygon([tuple((p - FROM) * SIZE / (TO - FROM)) for p in foot], fill=255)
    near = np.asarray(near.filter(ImageFilter.MaxFilter(2 * round(BESIDE * SIZE / (TO - FROM)) + 1)))
    out = np.where(out > 0, out + 1, 0).astype(np.uint8)  # one more than the id: 0 is nobody's
    Image.fromarray(np.dstack([out, near, np.zeros_like(out)]), "RGB").save(os.path.join(HERE, "districts.png"))
    with open(os.path.join(HERE, "districts.json"), "w") as f:
        json.dump({"from": FROM, "to": TO, "sites": [{"id": i + 1, "kind": s[0], "name": s[1], "x": s[2], "y": s[3], "blocks": owner.count(i), "real": i < known} for i, s in enumerate(sites)]}, f, indent=1)
    for i, s in enumerate(sites):
        print(i + 1, s, owner.count(i))


main()
