// Writes maps.js: one map cut from the exported real city. Usage: node make_maps.js <city.json> <city_A2.json>
// city.json: the generated city's streets and building footprints, in meters. city_A2.json (content/city): the city plan behind it, in half meters and y up;
// only its river and its motorways are used, because the export draws those as steps along the lots.
// Streets are thinned, never invented: a street is kept only when it closes a loop of at least LOOP meters (arterials first, then collectors, then the longest
// local streets; an alley, which is a short cut, may close one of SHORT meters; a lower LOOP keeps so many parallel streets that roadblocks buy nothing); corners with only two streets become part of one block. Positions stay true.
'use strict';
const fs = require('fs'), path = require('path');
const LOOP = 1200, SHORT = 600, STUB = 32, LONG = 150, MOST = 330, CLOSE = 80, APART = 74, MIN_AREA = 150, KINDS = ['street', 'avenue', 'alley', 'bridge', 'overpass', 'tunnel'];
const city = JSON.parse(fs.readFileSync(process.argv[2] || 'D:/rc_tmp/maps_s/city.json', 'utf8')), plan = JSON.parse(fs.readFileSync(process.argv[3] || path.join(__dirname, '../../../content/city/city_A2.json'), 'utf8'));
const P = city.street_graph.nodes_m, dist = (p, q) => Math.hypot(p[0] - q[0], p[1] - q[1]), half = l => l.map(p => [p[0] / 2, -p[1] / 2]);
const inside = (p, poly) => { let c = false; for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) { const a = poly[i], b = poly[j]; if ((a[1] > p[1]) !== (b[1] > p[1]) && p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]) c = !c; } return c; };
const cross = (a, b, c, d) => { const r = [b[0] - a[0], b[1] - a[1]], s = [d[0] - c[0], d[1] - c[1]], k = r[0] * s[1] - r[1] * s[0]; if (!k) return null; const t = ((c[0] - a[0]) * s[1] - (c[1] - a[1]) * s[0]) / k, u = ((c[0] - a[0]) * r[1] - (c[1] - a[1]) * r[0]) / k; return t >= 0 && t <= 1 && u >= 0 && u <= 1 ? [a[0] + t * r[0], a[1] + t * r[1]] : null; };

// ---- the river: traced by hand where version 2 traced it (window 1), the plan's line elsewhere ----
const W1 = p => [p[0] * 1700 / 1500 - 2600, p[1] * 1700 / 1500 - 1500], W2 = p => [p[0] / 1.5 - 1500, p[1] / 1.5 - 100];
const BANK = [[1070, 0, 1220], [1090, 95, 1202], [1070, 255, 1140], [1040, 340, 1095], [985, 390, 1040], [930, 440, 985], [875, 495, 930], [822, 548, 900], [745, 590, 880], [715, 655, 770], [650, 700, 720], [585, 780, 655], [560, 870, 598], [505, 975, 568], [470, 1060, 545]];
/** Elsewhere: the widest gap between buildings and riverside streets near the plan's line, at height y. */
const WIDE = 36, walls = []; city.buildings.forEach(b => { const f = b.footprint_m; if (!b.fields.part) f.forEach((p, i) => walls.push([p, f[(i + 1) % f.length]])); }); city.street_graph.edges.forEach(e => { const a = P[e.a], b = P[e.b]; if (!e.elevated && Math.abs(a[1] - b[1]) > 2 * Math.abs(a[0] - b[0])) walls.push([a, b]); });
function gap(x, y) { const free = []; for (let q = x - 110; q <= x + 110; q += 5) free.push([q, true]); walls.forEach(([a, b]) => { if (Math.min(a[1], b[1]) > y + 12 || Math.max(a[1], b[1]) < y - 12 || Math.min(a[0], b[0]) > x + 116 || Math.max(a[0], b[0]) < x - 116) return; const lo = Math.min(a[0], b[0]) - 5, hi = Math.max(a[0], b[0]) + 5; free.forEach(q => { if (q[0] >= lo && q[0] <= hi) q[1] = false; }); }); let best = [x - 20, x + 20], from = null; free.concat([[x + 115, false]]).forEach((q, i) => { if (q[1] && from === null) from = q[0]; if (!q[1] && from !== null) { const to = q[0] - 5; if (to - from > best[1] - best[0]) best = [from, to]; from = null; } }); const c = (best[0] + best[1]) / 2, w = Math.min(WIDE, (best[1] - best[0]) / 2); return [c, w]; }
/** Evens out a row of [middle, half width, y]. */
const even = l => l.map((q, i) => { const n = l.slice(Math.max(0, i - 2), i + 3); return [n.reduce((s, r) => s + r[0], 0) / n.length, n.reduce((s, r) => s + r[1], 0) / n.length, q[2]]; });
const line = half(plan.terrain.rivers[0].polyline), top = W1([0, 0])[1], low = W1([0, 1060])[1], left = [], right = [];
const row = l => even(l.map(p => gap(p[0], p[1]).concat(p[1]))).forEach(q => { left.push([q[0] - q[1], q[2]]); right.push([q[0] + q[1], q[2]]); }); row(line.filter(p => p[1] < top - 60)); BANK.forEach(b => { left.push(W1([b[0], b[1]])); right.push(W1([b[2], b[1]])); });
row(line.filter(p => p[1] > low + 60));
const river = left.concat(right.slice().reverse());
const decks = plan.roads.filter(r => ['ring', 'motorway'].includes(r.class)).map(r => { const l = half(r.polyline); if (r.closed) l.push(l[0]); return l; }); { const M = city.street_graph.edges.filter(e => e.elevated).map(e => [(P[e.a][0] + P[e.b][0]) / 2, (P[e.a][1] + P[e.b][1]) / 2]); let n = 0; M.forEach(p => { if (decks.some(l => l.some(q => dist(p, q) < 90))) n++; }); console.log('raised lots near a drawn motorway: ' + n + ' of ' + M.length); }

// ---- thinning ----
const adj = P.map(() => []), all = []; { const seen = new Set(); city.street_graph.edges.forEach(e => { if (e.elevated || e.class === 'motorway' || e.class === 'stair') return; const k = Math.min(e.a, e.b) + '-' + Math.max(e.a, e.b); if (seen.has(k) || e.a === e.b || inside(P[e.a], river) || inside(P[e.b], river)) return; seen.add(k); const q = { a: e.a, b: e.b, c: e.class, len: dist(P[e.a], P[e.b]), run: 0 }; all.push(q); adj[e.a].push(q); adj[e.b].push(q); }); }
/**
 * Lanes and service roads end at the building line, some meters short of the street: those that meet a street within STUB meters at both ends are joined to it
 * with a corner of their own. The others are yards and dead ends, and are left out.
 */
{
  const cells = new Map(), key = (x, y) => x + ',' + y, cellOf = v => Math.floor(v / 100), streets = all.filter(e => e.c !== 'lane' && e.c !== 'service'), index = e => { const a = P[e.a], b = P[e.b]; for (let x = cellOf(Math.min(a[0], b[0])); x <= cellOf(Math.max(a[0], b[0])); x++) for (let y = cellOf(Math.min(a[1], b[1])); y <= cellOf(Math.max(a[1], b[1])); y++) { const k = key(x, y); if (!cells.has(k)) cells.set(k, []); cells.get(k).push(e); } }; streets.forEach(index);
  const unlink = e => { e.off = true; [e.a, e.b].forEach(n => adj[n].splice(adj[n].indexOf(e), 1)); }, link = e => { all.push(e); adj[e.a].push(e); adj[e.b].push(e); };
  /** The street a lane from a to b meets beyond b: {e, at}. */
  const beyond = (a, b) => { const d = dist(a, b) || 1, q = [b[0] + (b[0] - a[0]) * STUB / d, b[1] + (b[1] - a[1]) * STUB / d]; let best = null; for (let x = cellOf(b[0]) - 1; x <= cellOf(b[0]) + 1; x++) for (let y = cellOf(b[1]) - 1; y <= cellOf(b[1]) + 1; y++) (cells.get(key(x, y)) || []).forEach(e => { if (e.off) return; const z = cross(b, q, P[e.a], P[e.b]); if (z && (!best || dist(b, z) < dist(b, best.at))) best = { e, at: z }; }); return best; };
  const corner = h => { for (const n of [h.e.a, h.e.b]) if (dist(P[n], h.at) < 14) return n; const n = P.push(h.at) - 1; adj.push([]); unlink(h.e); [h.e.a, h.e.b].forEach(o => { const q = { a: o, b: n, c: h.e.c, len: dist(P[o], h.at), run: 0 }; link(q); index(q); }); return n; };
  let n = 0; const done = []; all.filter(e => e.c === 'lane' || e.c === 'service').forEach(e => { const a = P[e.a], b = P[e.b]; unlink(e); if (e.len < 40 || !beyond(a, b) || !beyond(b, a)) return; const x = corner(beyond(b, a)), y = corner(beyond(a, b)); if (x === y || adj[x].some(q => q.a === y || q.b === y) || done.some(q => ![q[0], q[1]].includes(x) && ![q[0], q[1]].includes(y) && cross(P[x], P[y], P[q[0]], P[q[1]]))) return; done.push([x, y]); n++; link({ a: x, b: y, c: 'lane', len: dist(P[x], P[y]), run: 0 }); }); console.log('alleys that join two streets: ' + n);
  for (let i = all.length - 1; i >= 0; i--) if (all[i].off) all.splice(i, 1);
}
/**
 * The export stops a street at the river and at the motorway's lots and starts it again in line on the far side. Such a street runs on here: over the water it is a
 * bridge (arterials and collectors only), under the deck an overpass.
 */
{
  const grid = new Map(), cell = p => Math.round(p[0] / 100) + ',' + Math.round(p[1] / 100), inGrid = (g, p, f) => { const c = [Math.round(p[0] / 100), Math.round(p[1] / 100)]; for (let x = -3; x <= 3; x++) for (let y = -3; y <= 3; y++) (g.get((c[0] + x) + ',' + (c[1] + y)) || []).forEach(f); }, put = (g, p, v) => { const k = cell(p); if (!g.has(k)) g.set(k, []); g.get(k).push(v); };
  const deck = new Map(); P.forEach((p, n) => { if (adj[n].length) put(grid, p, n); }); city.street_graph.edges.forEach(e => { if (e.elevated) [0, 0.5, 1].forEach(t => put(deck, [0, 1].map(i => P[e.a][i] + t * (P[e.b][i] - P[e.a][i])), [0, 1].map(i => P[e.a][i] + t * (P[e.b][i] - P[e.a][i])))); });
  const unit = (a, b) => { const d = dist(a, b) || 1; return [(b[0] - a[0]) / d, (b[1] - a[1]) / d]; }, dot = (u, v) => u[0] * v[0] + u[1] * v[1], fresh = [];
  P.forEach((p, n) => adj[n].forEach(e => {
    if (e.c === 'lane' || e.c === 'service') return; const v = unit(P[e.a === n ? e.b : e.a], p); if (adj[n].some(q => q !== e && dot(v, unit(p, P[q.a === n ? q.b : q.a])) > 0.8)) return;
    let best = null; inGrid(grid, p, m => { const u = unit(p, P[m]), d = dist(p, P[m]); if (m === n || d > 270 || dot(u, v) < 0.985 || best && best.d <= d) return; if (adj[m].some(q => q.c !== 'lane' && q.c !== 'service' && dot(u, unit(P[m], P[q.a === m ? q.b : q.a])) > 0.9)) best = { m, d }; }); if (!best) return;
    const a = p, b = P[best.m], pts = Array.from({ length: 13 }, (_, i) => [a[0] + (b[0] - a[0]) * i / 12, a[1] + (b[1] - a[1]) * i / 12]), wet = pts.filter(x => inside(x, river)).length, under = pts.filter(x => { let hit = false; inGrid(deck, x, y => { if (dist(x, y) < 32) hit = true; }); return hit; }).length;
    let over = false; inGrid(grid, pts[6], m => adj[m].forEach(q => { if (![q.a, q.b].includes(n) && ![q.a, q.b].includes(best.m) && cross(a, b, P[q.a], P[q.b])) over = true; })); // would pass through another street
    if (over || (wet ? e.c === 'local' : under < 2)) return; fresh.push({ a: Math.min(n, best.m), b: Math.max(n, best.m), c: e.c, len: best.d, run: 0, kind: wet ? 'bridge' : 'overpass' });
  }));
  const seen = new Set(), done = []; fresh.sort((x, y) => x.len - y.len).forEach(e => { if (done.some(q => q.a !== e.a && q.a !== e.b && q.b !== e.a && q.b !== e.b && cross(P[e.a], P[e.b], P[q.a], P[q.b]))) return; done.push(e); const k = e.a + '-' + e.b; if (seen.has(k)) return; seen.add(k); all.push(e); adj[e.a].push(e); adj[e.b].push(e); }); console.log('streets that run on over the river or under the deck: ' + seen.size);
}
const other = (e, n) => e.a === n ? e.b : e.a, RANK = { arterial: 0, collector: 1, local: 2, service: 3, lane: 3 };
/** Whole streets: a street runs on at a corner into the straightest one of its class. */
const runs = []; all.forEach(e => {
  if (e.run) return; const r = { es: [e], len: e.len, c: e.c, id: runs.length + 1 }; e.run = r.id;
  [[e.a, e.b], [e.b, e.a]].forEach(([from, to]) => { for (;;) { const v = [P[to][0] - P[from][0], P[to][1] - P[from][1]], lv = Math.hypot(...v); let best = null, c = 0.87; adj[to].forEach(q => { if (q.run || q.c !== e.c) return; const o = P[other(q, to)], w = [o[0] - P[to][0], o[1] - P[to][1]], k = (v[0] * w[0] + v[1] * w[1]) / lv / Math.hypot(...w); if (k > c) { c = k; best = q; } }); if (!best) return; best.run = r.id; r.es.push(best); r.len += best.len; from = to; to = other(best, to); } }); runs.push(r);
});
runs.sort((a, b) => RANK[a.c] - RANK[b.c] || b.len - a.len || a.id - b.id);
const kept = P.map(() => []);
/** Is there a way of at most max meters from a to b over the streets kept so far? */
function near(a, b, max) { const d = new Map([[a, 0]]), todo = [a]; while (todo.length) { let i = 0; for (let k = 1; k < todo.length; k++) if (d.get(todo[k]) < d.get(todo[i])) i = k; const n = todo.splice(i, 1)[0]; if (n === b) return true; for (const e of kept[n]) { const o = other(e, n), v = d.get(n) + e.len; if (v <= max && !(d.get(o) <= v)) { if (!d.has(o)) todo.push(o); else if (!todo.includes(o)) todo.push(o); d.set(o, v); } } } return false; }
runs.forEach(r => r.es.forEach(e => { if (near(e.a, e.b, (RANK[e.c] === 3 ? SHORT : LOOP) - e.len)) return; kept[e.a].push(e); kept[e.b].push(e); }));
/** Blocks: {a, b, pts, alley: meters of alley, avenue: meters of arterial, len}. */
let blocks = []; const at = P.map(() => new Set()), add = b => { blocks.push(b); at[b.a].add(b); at[b.b].add(b); }, drop = b => { b.gone = true; at[b.a].delete(b); at[b.b].delete(b); };
P.forEach((_, n) => kept[n].forEach(e => { if (e.a === n) add({ a: e.a, b: e.b, pts: [P[e.a], P[e.b]], len: e.len, alley: RANK[e.c] === 3 ? e.len : 0, avenue: e.c === 'arterial' ? e.len : 0, over: e.kind === 'overpass' ? [(P[e.a][0] + P[e.b][0]) / 2, (P[e.a][1] + P[e.b][1]) / 2] : null }); }));
const prune = () => { const q = P.map((_, n) => n); while (q.length) { const n = q.pop(); if (at[n].size !== 1) continue; const b = [...at[n]][0], o = b.a === n ? b.b : b.a; drop(b); q.push(o); } }; prune();
const way = (b, from) => b.a === from ? b.pts : b.pts.slice().reverse();
/** Two blocks that meet at corner n become one; n stays drawn as a bend. */
function join(n) { const [x, y] = [...at[n]], a = x.a === n ? x.b : x.a, b = y.a === n ? y.b : y.a; if (a === b) return; drop(x); drop(y); add({ a, b, pts: way(x, a).concat(way(y, n).slice(1)), len: x.len + y.len, alley: x.alley + y.alley, avenue: x.avenue + y.avenue, over: x.over || y.over }); }
const simple = () => P.forEach((_, n) => { if (at[n].size === 2) { const [x, y] = [...at[n]]; if (x !== y && (x.len + y.len <= LONG || Math.min(x.len, y.len) < CLOSE && x.len + y.len <= MOST)) join(n); } });
/** Two real corners a few steps apart count as one: the streets of the lesser run on to the other. */
function merge() { let did = false; blocks.filter(b => !b.gone && b.len < CLOSE && at[b.a].size > 2 && at[b.b].size > 2).sort((x, y) => x.len - y.len).forEach(b => { if (b.gone || at[b.a].size < 3 || at[b.b].size < 3) return; const keep = at[b.a].size > at[b.b].size || at[b.a].size === at[b.b].size && b.a < b.b ? b.a : b.b, go = keep === b.a ? b.b : b.a, link = way(b, go); drop(b); [...at[go]].forEach(q => { const o = q.a === go ? q.b : q.a; drop(q); if (o === keep) return; add({ a: o, b: keep, pts: way(q, o).concat(link.slice(1)), len: q.len + b.len, alley: q.alley, avenue: q.avenue, over: q.over }); }); did = true; }); return did; }
/** Of two blocks between the same corners only the shorter stays. */
const twins = () => { const by = new Map(); blocks.filter(b => !b.gone).sort((x, y) => x.len - y.len).forEach(b => { const k = Math.min(b.a, b.b) + '-' + Math.max(b.a, b.b); if (by.has(k) || b.a === b.b) drop(b); else by.set(k, b); }); };
for (let i = 0; i < 6; i++) { merge(); twins(); prune(); simple(); blocks = blocks.filter(b => !b.gone); }
/**
 * Version 4 shows a whole raid on one screen, so no two corners may stand closer than APART meters: of two that do, a bend goes first (its two blocks become one),
 * then the least street at one of them. Streets are only left out, never moved.
 */
{
  const weight = b => (b.alley > b.len / 2 ? 0 : b.avenue > b.len / 2 ? 2000 : 1000) - b.len / 10;
  for (let pass = 0; pass < 40; pass++) {
    const used = P.map((_, n) => n).filter(n => at[n].size), cells = new Map(), pairs = []; used.forEach(n => { const k = Math.floor(P[n][0] / 100) + ',' + Math.floor(P[n][1] / 100); if (!cells.has(k)) cells.set(k, []); cells.get(k).push(n); });
    used.forEach(n => { for (let x = -1; x <= 1; x++) for (let y = -1; y <= 1; y++) (cells.get((Math.floor(P[n][0] / 100) + x) + ',' + (Math.floor(P[n][1] / 100) + y)) || []).forEach(o => { if (o > n && dist(P[n], P[o]) < APART) pairs.push([n, o]); }); }); if (!pairs.length) break;
    pairs.forEach(([n, o]) => { if (!at[n].size || !at[o].size) return; const bend = [n, o].find(q => at[q].size === 2); if (bend !== undefined) { const [x, y] = [...at[bend]]; if (x !== y && (x.a === bend ? x.b : x.a) !== (y.a === bend ? y.b : y.a)) { join(bend); return; } } const l = [...at[n], ...at[o]].filter(b => !b.over || pass > 4).sort((x, y) => weight(x) - weight(y))[0]; if (l) drop(l); });
    prune(); twins(); blocks = blocks.filter(b => !b.gone); if (pass === 39) console.log('corners still close together: ' + pairs.length);
  }
}
// the biggest connected piece only
{ const seen = new Set(); let best = []; P.forEach((_, n) => { if (seen.has(n) || !at[n].size) return; const l = [n]; seen.add(n); for (let k = 0; k < l.length; k++) at[l[k]].forEach(b => [b.a, b.b].forEach(o => { if (!seen.has(o)) { seen.add(o); l.push(o); } })); if (l.length > best.length) best = l; }); const ok = new Set(best); blocks = blocks.filter(b => ok.has(b.a)); }

// ---- the tunnel of version 2's window 2: traced by hand, its ends are the real corners nearest to the traced ones ----
const used = new Set(); blocks.forEach(b => { used.add(b.a); used.add(b.b); }); const close = p => [...used].sort((x, y) => dist(P[x], p) - dist(P[y], p))[0], ends = [close(W2([432, 695])), close(W2([1250, 736]))], mids = [W2([600, 705]), W2([770, 715])].map(p => P.push(p) - 1);
[[ends[0], mids[0]], [mids[0], mids[1]], [mids[1], ends[1]]].forEach(([a, b]) => blocks.push({ a, b, pts: [P[a], P[b]], len: dist(P[a], P[b]), alley: 0, avenue: 0, kind: 'tunnel' }));

// ---- kinds, and where a bridge or motorway stands on its block ----
const slim = (l, t) => { if (l.length < 3) return l; let far = 0, at = 0; const a = l[0], b = l[l.length - 1], d = dist(a, b) || 1; l.forEach((p, i) => { const h = Math.abs((b[0] - a[0]) * (a[1] - p[1]) - (a[0] - p[0]) * (b[1] - a[1])) / d; if (i && i < l.length - 1 && h > far) { far = h; at = i; } }); return far < t ? [a, b] : slim(l.slice(0, at + 1), t).concat(slim(l.slice(at), t).slice(1)); };
blocks.forEach(b => {
  const steps = b.pts.slice(1).map((q, i) => [b.pts[i], q]), mid = []; if (b.kind) return; b.kind = b.alley > b.len / 2 ? 'alley' : b.avenue > b.len / 2 ? 'avenue' : 'street';
  steps.forEach(([p, q]) => { for (let i = 0; i <= 8; i++) { const x = [p[0] + (q[0] - p[0]) * i / 8, p[1] + (q[1] - p[1]) * i / 8]; if (inside(x, river)) mid.push(x); } }); if (mid.length) { b.kind = 'bridge'; b.mark = mid[Math.floor(mid.length / 2)]; return; }
  if (b.kind !== 'alley') for (const l of decks) for (let i = 1; i < l.length; i++) for (const [p, q] of steps) { const x = cross(p, q, l[i - 1], l[i]); if (x && !b.mark) { b.kind = 'overpass'; b.mark = x; } }
});

// ---- writing ----
const ids = [...new Set([].concat(...blocks.map(b => [b.a, b.b])))].sort((a, b) => P[a][1] - P[b][1] || P[a][0] - P[b][0]), ix = new Map(ids.map((n, i) => [n, i])), R = p => p.map(Math.round), flat = l => [].concat(...l.map(R));
const size = poly => Math.abs(poly.reduce((s, p, i) => { const q = poly[(i + 1) % poly.length]; return s + p[0] * q[1] - q[0] * p[1]; }, 0) / 2);
const buildings = city.buildings.filter(b => !b.fields.part && size(b.footprint_m) >= MIN_AREA).map(b => [b.height_m, b.footprint_m]).filter(b => !b[1].some(p => inside(p, river)) && !inside(b[1][0].map((v, i) => b[1].reduce((s, p) => s + p[i], 0) / b[1].length), river)).map(b => [Math.round(b[0])].concat(flat(b[1]))).filter(b => b.length >= 7);
const edges = blocks.map(b => { const turned = ix.get(b.a) > ix.get(b.b), l = slim(turned ? b.pts.slice().reverse() : b.pts, 4), a = Math.min(ix.get(b.a), ix.get(b.b)), z = Math.max(ix.get(b.a), ix.get(b.b)); return [a, z, KINDS.indexOf(b.kind), b.mark ? R(b.mark) : 0].concat(flat(l.slice(1, -1))); }).sort((a, b) => a[0] - b[0] || a[1] - b[1]);
const out = { kinds: KINDS, nodes: flat(ids.map(n => P[n])), edges, river: flat(slim(left, 3).concat(slim(right, 3).reverse())), decks: decks.map(l => flat(slim(l.slice(0, l.length >> 1), 2).concat(slim(l.slice(l.length >> 1), 2)))), buildings };
fs.writeFileSync(path.join(__dirname, 'maps.js'), '// Written by make_maps.js from the generated city: do not edit by hand.\n(function (r, f) { if (typeof module === \'object\' && module.exports) module.exports = f(); else r.SLOW_MAPS = f(); })(typeof self !== \'undefined\' ? self : this, function () {\n  return JSON.parse(\'' + JSON.stringify(out) + '\');\n});\n');
const deg = {}, lens = blocks.map(b => b.len).sort((a, b) => a - b), kinds = {}; ids.forEach(n => { const k = blocks.filter(b => b.a === n || b.b === n).length; deg[k] = (deg[k] || 0) + 1; }); blocks.forEach(b => { kinds[b.kind] = (kinds[b.kind] || 0) + 1; });
console.log(ids.length + ' corners, ' + blocks.length + ' blocks, ' + buildings.length + ' buildings; streets a corner ' + JSON.stringify(deg) + ' (mean ' + (2 * blocks.length / ids.length).toFixed(2) + '); block meters ' + [0.05, 0.25, 0.5, 0.75, 0.95].map(q => Math.round(lens[Math.floor(q * lens.length)])).join(' ') + '; ' + JSON.stringify(kinds));
