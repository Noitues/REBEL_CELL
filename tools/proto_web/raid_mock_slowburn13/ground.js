// Mock S, Slow Burn (version 13): the city, who holds which blocks, and the streets of one raid. Pure and seeded.
// A block is what real streets enclose. Every block belongs to one district, the ground round one site. You hold districts; the blocks next to yours are the DMZ, and so is a site you left with nothing in it; the rest is the corp's.
(function (root, make) { if (typeof module === 'object' && module.exports) module.exports = make(require('./maps.js')); else root.SlowGround = make(root.SLOW_MAPS); })(typeof self !== 'undefined' ? self : this, function (RAW) {
  'use strict';
  const LEVERS = {
    SPACE: [1050, 1250], EDGE: 1500, REACH: 3200, HOME: 3, DMZ: 0, SITE_NEAR: 120, SITE_SIZE: [350, 4000], BIG: 300000,
    // the way of the first group: from a corp site to yours, in blocks; NEAREST: one of so many corp sites nearest to the site they attack; OUT, INSIDE: blocks before and behind your border at least
    WAY: [12, 18], NEAREST: 3, OUT: 2, INSIDE: 5, SLACK: 6, WORKS: [2, 4], OTHER_WAY: 4, SHARED: 0.5, GATES: [3, 5], GATE_FAR: 5, WATER: 150, JOIN_BACK: 6, INTO: 1, ON_WAY: 2, LOTS: [8, 28], OFFERS: 3, VIEW: [2750, 2600], MARGIN: 110, APART: 74,
    // the last raid, on two sites and the HQ: the view, and the larger one when nothing else fits; blocks from their gate to the site (second group) and to the HQ (third); so many blocks a gate lies from another at least; closed streets; SLACK there
    VIEW_LAST: [[3400, 3200], [4300, 4000]], LAST_IN: [[8, 12], [9, 14]], GATE_APART: 3, WORKS_LAST: [3, 5], SLACK_LAST: 5,
    // lasting works: extra steps in RUBBLE, steps a truck spends on a STEEL GATE; GRIDLOCK: so many corners, extra steps on each, and so many blocks off their way at most
    RUBBLE: 3, STEEL: 6, GRID: 4, GRID_SLOW: 2, GRID_OFF: 4
  };
  const FAR = 999, YOURS = 2, DMZ = 1, CORP = 0;
  const CITY = { nodes: [], edges: RAW.edges.map((e, i) => ({ i, a: e[0], b: e[1], kind: RAW.kinds[e[2]], mark: e[3] || null, via: e.slice(4) })), buildings: RAW.buildings, river: RAW.river, decks: RAW.decks };
  for (let i = 0; i < RAW.nodes.length; i += 2) CITY.nodes.push([RAW.nodes[i], RAW.nodes[i + 1]]);
  const links = (count, edges) => { const adj = Array.from({ length: count }, () => []); edges.forEach(e => { if (e.kind === 'works' || e.kind === 'dead') return; adj[e.a].push({ e: e.i, to: e.b }); adj[e.b].push({ e: e.i, to: e.a }); }); adj.forEach(l => l.sort((x, y) => x.to - y.to || x.e - y.e)); return adj; };
  /** Blocks on foot from a corner to every other. */
  const far = (adj, from, no, max) => { const d = new Int16Array(adj.length).fill(FAR), q = [].concat(from); q.forEach(n => { d[n] = 0; }); for (let k = 0; k < q.length; k++) { const n = q[k]; if (max && d[n] >= max) break; for (const l of adj[n]) if (d[l.to] === FAR && !(no && no(l.e))) { d[l.to] = d[n] + 1; q.push(l.to); } } return d; };
  CITY.adj = links(CITY.nodes.length, CITY.edges);
  /** A street as points, from corner a on. */
  function course(e, a) { const l = [CITY.nodes[e.a]]; for (let i = 0; i < e.via.length; i += 2) l.push([e.via[i], e.via[i + 1]]); l.push(CITY.nodes[e.b]); return a === e.b ? l.reverse() : l; }
  const sizeOf = pts => pts.reduce((s, p, i) => { const q = pts[(i + 1) % pts.length]; return s + p[0] * q[1] - q[0] * p[1]; }, 0) / 2;
  /** The city blocks: what the streets enclose (the tunnel runs below and encloses nothing). {i, pts, x, y, size, corners, streets, next: blocks across a street}. */
  const LOTS = (() => {
    const out = CITY.nodes.map(() => []), lots = [], seen = new Set(), of = new Map(); CITY.edges.forEach(e => { if (e.kind !== 'tunnel') [e.a, e.b].forEach(n => { const l = course(e, n); out[n].push({ e, from: n, to: n === e.a ? e.b : e.a, turn: Math.atan2(l[1][1] - l[0][1], l[1][0] - l[0][0]) }); }); }); out.forEach(l => l.sort((x, y) => x.turn - y.turn || x.e.i - y.e.i));
    out.forEach(l => l.forEach(first => {
      let h = first, k = h.e.i + '/' + h.from; if (seen.has(k)) return; const run = []; while (!seen.has(k)) { seen.add(k); run.push(h); const o = out[h.to], j = o.findIndex(q => q.e === h.e); h = o[(j + o.length - 1) % o.length]; k = h.e.i + '/' + h.from; }
      const pts = [].concat(...run.map(q => course(q.e, q.from).slice(1))), size = sizeOf(pts); if (size <= 0) return; const i = lots.length; run.forEach(q => { if (!of.has(q.e.i)) of.set(q.e.i, []); of.get(q.e.i).push(i); });
      let x = 0, y = 0; pts.forEach((p, j) => { const q = pts[(j + 1) % pts.length], c = p[0] * q[1] - q[0] * p[1]; x += (p[0] + q[0]) * c; y += (p[1] + q[1]) * c; }); lots.push({ i, pts, x: x / 6 / size, y: y / 6 / size, size, corners: [...new Set(run.map(q => q.from))], streets: [...new Set(run.map(q => q.e.i))], next: [] });
    }));
    of.forEach(l => { if (l.length === 2 && l[0] !== l[1]) { if (!lots[l[0]].next.includes(l[1])) lots[l[0]].next.push(l[1]); if (!lots[l[1]].next.includes(l[0])) lots[l[1]].next.push(l[0]); } }); lots.forEach(l => l.next.sort((a, b) => a - b)); return lots;
  })();
  const lotsAt = CITY.nodes.map(() => []); LOTS.forEach(l => l.corners.forEach(n => lotsAt[n].push(l.i)));
  /** Where the middle of a building is; found once. */
  const HOUSES = (() => {
    const mid = CITY.buildings.map(b => { let x = 0, y = 0, a = 0; const n = (b.length - 1) / 2; for (let i = 0; i < n; i++) { const p = 1 + 2 * i, q = 1 + 2 * ((i + 1) % n); x += b[p]; y += b[p + 1]; a += b[p] * b[q + 1] - b[q] * b[p + 1]; } return { x: x / n, y: y / n, size: Math.abs(a / 2) }; }), grid = new Map(); mid.forEach((m, i) => { const k = Math.floor(m.x / 100) * 1000 + Math.floor(m.y / 100); if (!grid.has(k)) grid.set(k, []); grid.get(k).push(i); });
    const around = (x, y, r) => { const o = []; for (let gx = Math.floor((x - r) / 100); gx <= Math.floor((x + r) / 100); gx++) for (let gy = Math.floor((y - r) / 100); gy <= Math.floor((y + r) / 100); gy++) (grid.get(gx * 1000 + gy) || []).forEach(i => { if (Math.hypot(mid[i].x - x, mid[i].y - y) <= r) o.push(i); }); return o; }; return { mid, around };
  })();
  // the corners where a site can stand: three streets or more, and a building beside it
  const PLACES = CITY.nodes.map((p, n) => { if (CITY.adj[n].length < 3 || CITY.adj[n].some(l => CITY.edges[l.e].kind === 'tunnel')) return null; const l = HOUSES.around(p[0], p[1], LEVERS.SITE_NEAR).filter(i => HOUSES.mid[i].size >= LEVERS.SITE_SIZE[0] && HOUSES.mid[i].size <= LEVERS.SITE_SIZE[1]).sort((a, b) => Math.hypot(HOUSES.mid[a].x - p[0], HOUSES.mid[a].y - p[1]) - Math.hypot(HOUSES.mid[b].x - p[0], HOUSES.mid[b].y - p[1])); return l.length ? { n, house: l[0], x: p[0], y: p[1] } : null; }).filter(q => q);

  // ---- seeds ----
  function rng(seed) { let a = (seed * 2654435761) >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
  function deal(list, n, r) { const l = list.slice(), o = []; while (o.length < n && l.length) o.push(l.splice(Math.floor(r() * l.length), 1)[0]); return o; }
  const between = (q, r) => q[0] + Math.floor(r() * (q[1] - q[0] + 1));

  // ---- districts ----
  /** The six kinds of site. Each brings its own thing to every raid while you hold it. */
  const KINDS = ['FREIGHT', 'HARBOR', 'MARKET', 'POWER', 'GARAGE', 'RADIO'];
  const BOX = [0, 1].map(k => [Math.min(...CITY.nodes.map(p => p[k])), Math.max(...CITY.nodes.map(p => p[k]))]);
  /**
   * The ground of one campaign: {home: district of your HQ, start: the districts you begin with, districts: [{i, site, house, x, y, lots, next, size}]}.
   * Sites stand SPACE meters apart; every block belongs to the site it can be reached from soonest, so a district is one piece.
   */
  function drawWorld(seed) {
    const r = rng(seed * 89 + 41), L = LEVERS;
    for (;;) {
      const hq = PLACES[Math.floor(r() * PLACES.length)]; if (hq.x < BOX[0][0] + L.EDGE + 600 || hq.x > BOX[0][1] - L.EDGE - 600 || hq.y < BOX[1][0] + L.EDGE + 600 || hq.y > BOX[1][1] - L.EDGE - 600) continue;
      const near = deal(PLACES.filter(p => Math.hypot(p.x - hq.x, p.y - hq.y) < L.REACH), PLACES.length, r), sites = [hq]; near.forEach(p => { const gap = Math.hypot(p.x - hq.x, p.y - hq.y) < 1700 ? L.SPACE[0] : L.SPACE[1]; if (sites.every(q => Math.hypot(p.x - q.x, p.y - q.y) >= gap)) sites.push(p); });
      const of = new Int16Array(LOTS.length).fill(-1), cost = new Float64Array(LOTS.length).fill(1e9), todo = []; sites.forEach((p, i) => lotsAt[p.n].forEach(k => { const v = Math.hypot(LOTS[k].x - p.x, LOTS[k].y - p.y); if (v < cost[k]) { cost[k] = v; of[k] = i; todo.push(k); } }));
      while (todo.length) { let b = 0; for (let i = 1; i < todo.length; i++) if (cost[todo[i]] < cost[todo[b]]) b = i; const k = todo.splice(b, 1)[0]; LOTS[k].next.forEach(o => { const v = cost[k] + Math.hypot(LOTS[k].x - LOTS[o].x, LOTS[k].y - LOTS[o].y); if (v < cost[o] - 1e-6 && v < 1300) { cost[o] = v; of[o] = of[k]; if (!todo.includes(o)) todo.push(o); } }); }
      const districts = sites.map((p, i) => ({ i, site: p.n, house: p.house, x: p.x, y: p.y, lots: [], next: [] })); of.forEach((d, k) => { if (d >= 0) districts[d].lots.push(k); }); districts.forEach(d => { const s = new Set(); d.lots.forEach(k => LOTS[k].next.forEach(o => { if (of[o] >= 0 && of[o] !== d.i) s.add(of[o]); })); d.next = [...s].sort((a, b) => a - b); d.size = d.lots.length; });
      const ring = districts[0].next.filter(i => districts[i].size >= 4).sort((a, b) => Math.atan2(districts[a].y - hq.y, districts[a].x - hq.x) - Math.atan2(districts[b].y - hq.y, districts[b].x - hq.x)); if (ring.length < 4 || districts[0].size < 5 || districts[0].size > 16) continue;
      const at = Math.floor(r() * ring.length), start = [0, 1, 2].map(k => ring[(at + k) % ring.length]); if (start.some(i => districts[i].size > 16)) continue; kindsOf(districts, start, rng(seed * 103 + 17)); return { seed, home: 0, start, districts };
    }
  }
  const riverDots = (() => { const o = []; for (let i = 0; i < CITY.river.length; i += 2) { const a = [CITY.river[i], CITY.river[i + 1]], j = (i + 2) % CITY.river.length, b = [CITY.river[j], CITY.river[j + 1]], n = Math.max(1, Math.ceil(Math.hypot(b[0] - a[0], b[1] - a[1]) / 60)); for (let k = 0; k < n; k++) o.push([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n]); } return o; })();
  const onWater = LOTS.map(l => riverDots.some(q => l.pts.some(p => Math.hypot(p[0] - q[0], p[1] - q[1]) < LEVERS.WATER)));
  /**
   * What each site is, your HQ apart: true to the map where the map can say it (a harbor lies on the river, a freight yard has a street under an overpass, a market has alleys when any of its neighbors has), the rest by the seed.
   * The kinds are spread evenly, and the three you start with differ.
   */
  function kindsOf(districts, start, r) {
    const count = {}, has = (d, kind) => d.lots.some(k => LOTS[k].streets.some(e => CITY.edges[e].kind === kind)); KINDS.forEach(k => { count[k] = 0; });
    start.concat(deal(districts.map(d => d.i).filter(i => i && !start.includes(i)), districts.length, r)).forEach(i => {
      const d = districts[i], can = KINDS.filter(k => k === 'HARBOR' ? d.lots.some(l => onWater[l]) : k === 'FREIGHT' ? has(d, 'overpass') : true), low = Math.min(...can.map(k => count[k])), few = can.filter(k => count[k] === low);
      // a place that can be a harbor or has alleys is rarer than the rest: it is that when its turn allows
      const best = few.includes('HARBOR') ? ['HARBOR'] : few.includes('MARKET') && has(d, 'alley') && r() < 0.4 ? ['MARKET'] : few; d.kind = deal(best, 1, r)[0]; count[d.kind]++;
    });
  }
  const worlds = new Map(), worldOf = seed => { let w = worlds.get(seed); if (!w) { if (worlds.size > 30) worlds.clear(); w = drawWorld(seed); worlds.set(seed, w); } return w; };
  /** Whose each block is: YOURS, DMZ or CORP, for the districts held (your HQ's is always yours). open: sites lost with nothing in them, contested ground now. Also for corners and streets: a street with one end on your ground is yours, and so is its gate. */
  function groundOf(world, held, open) {
    const lots = new Uint8Array(LOTS.length), mine = [world.home].concat(held); const edge = new Set(); let count = 0; mine.forEach(d => world.districts[d].lots.forEach(k => { lots[k] = YOURS; count++; LOTS[k].corners.forEach(n => edge.add(n)); }));
    // the DMZ: every block with a corner at most DMZ streets from your ground
    far(CITY.adj, [...edge], null, LEVERS.DMZ + 1).forEach((v, n) => { if (v <= LEVERS.DMZ) lotsAt[n].forEach(k => { if (!lots[k]) lots[k] = DMZ; }); });
    (open || []).forEach(d => world.districts[d].lots.forEach(k => { if (!lots[k]) lots[k] = DMZ; }));
    const corners = CITY.nodes.map((_, n) => lotsAt[n].reduce((v, k) => Math.max(v, lots[k]), 0)), streets = CITY.edges.map(e => e.kind === 'tunnel' ? Math.min(corners[e.a], corners[e.b]) : Math.max(corners[e.a] === YOURS || corners[e.b] === YOURS ? YOURS : 0, corners[e.a] && corners[e.b] ? DMZ : 0)); return { lots, corners, streets, count, held: held.slice() };
  }

  // ---- the streets of one raid ----
  /** The quickest way from a to b over adj (d: blocks to b): corners and streets. */
  function down(adj, d, a, b) { const ns = [a], es = []; while (ns[ns.length - 1] !== b) { const n = ns[ns.length - 1], l = adj[n].find(q => d[q.to] === d[n] - 1); ns.push(l.to); es.push(l.e); } return { ns, es }; }
  /** A second way from a to b: the cheapest when the streets of the first cost three times as much. Returns {len, same: streets shared}. */
  function second(adj, first, a, b) {
    const c = new Map([[a, 0]]), via = new Map(), done = new Set(), todo = [[a]], used = new Set(first);
    for (let v = 0; v < todo.length; v++) for (const n of todo[v] || []) {
      if (done.has(n) || c.get(n) !== v) continue; done.add(n);
      if (n === b) { let len = 0, same = 0; for (let x = b; x !== a; x = via.get(x).n) { len++; if (used.has(via.get(x).e)) same++; } return { len, same }; }
      if (v < 60) for (const l of adj[n]) { const w = v + (used.has(l.e) ? 3 : 1); if (!(c.get(l.to) <= w)) { c.set(l.to, w); via.set(l.to, { e: l.e, n }); (todo[w] = todo[w] || []).push(l.to); } }
    }
    return { len: FAR, same: FAR };
  }
  /** Which held site they raid: any but your HQ, more often one with a long border. */
  /** The site they come for. among: only one of these, when there are any (sites not raided before). */
  function drawSite(world, all, seed, among) { const g = groundOf(world, all), held = among && among.length ? among : all, r = rng(seed * 101 + 19), w = held.map(d => 1 + world.districts[d].lots.filter(k => LOTS[k].next.some(o => g.lots[o] !== YOURS)).length); let v = r() * w.reduce((a, b) => a + b, 0); return held[Math.max(0, w.findIndex(x => (v -= x) < 0))]; }
  /** The districts a netrun into district d wins: d, and the ground you left clean that touches it or what you hold. */
  const wins = (world, held, open, d) => { const mine = [world.home, d].concat(held); return [d].concat((open || []).filter(o => world.districts[o].next.some(i => mine.includes(i)))); };
  /** Your ground after that netrun: {held, open}. */
  const after = (world, held, open, d) => { const w = wins(world, held, open, d); return { held: held.concat(w), open: open.filter(o => !w.includes(o)) }; };
  // ---- lasting works: what you leave in the streets between raids ----
  /** The works in a form the streets can use: dead: closed for good; steel: shut to all but a truck; slow: RUBBLE steps longer; one: {street: the corner it cannot be walked from}; jam: corners of a GRIDLOCK, which no way takes into account. */
  function worksOf(lasting) { const w = { dead: new Set(), steel: new Set(), slow: new Set(), one: new Map(), jam: new Set() }; (lasting || []).forEach(q => { const all = q.all || (q.kind === 'ONEWAY' ? [[q.e, q.from]] : q.e === undefined ? [] : [q.e]); if (q.kind === 'GRID') all.forEach(n => w.jam.add(n)); if (q.kind === 'DEAD' || q.kind === 'WRECK') all.forEach(e => w.dead.add(e)); if (q.kind === 'STEEL') all.forEach(e => w.steel.add(e)); if (q.kind === 'RUBBLE') all.forEach(e => w.slow.add(e)); if (q.kind === 'ONEWAY') all.forEach(x => w.one.set(x[0], x[1])); }); return w; }
  const without = shut => CITY.adj.map(l => l.some(q => shut.has(q.e)) ? l.filter(q => !shut.has(q.e)) : l);
  /** Steps to corner to from every corner inside (null: the whole city) for a unit on foot or a truck, the works counted. */
  function stepsTo(adj, W, to, truck, inside) {
    const d = new Int16Array(adj.length).fill(FAR), todo = [[to]]; d[to] = 0;
    for (let v = 0; v < todo.length; v++) for (const a of todo[v] || []) if (d[a] === v) for (const l of adj[a]) { if (inside && !inside.has(l.to)) continue; const k = CITY.edges[l.e].kind; if (truck ? k === 'alley' : W.steel.has(l.e)) continue; if (W.one.get(l.e) === l.to) continue; const q = v + 1 + (W.slow.has(l.e) ? LEVERS.RUBBLE : 0) + (truck && W.steel.has(l.e) ? LEVERS.STEEL : 0); if (q < d[l.to]) { d[l.to] = q; (todo[q] = todo[q] || []).push(l.to); } } return d;
  }
  /** The corners from a to b along d. */
  function wayTo(adj, W, d, a, b) { const ns = [a], es = []; while (ns[ns.length - 1] !== b) { const n = ns[ns.length - 1], l = adj[n].find(q => !W.steel.has(q.e) && W.one.get(q.e) !== n && d[q.to] < FAR && d[q.to] + 1 + (W.slow.has(q.e) ? LEVERS.RUBBLE : 0) === d[n]); if (!l) return null; ns.push(l.to); es.push(l.e); } return { ns, es }; }
  /**
   * The corners a raid is played on with these works: on a way at most SLACK longer than the quickest on foot, inside the box. null when somebody could not get through: then the work cannot be built.
   */
  function cornersOf(b, lasting) {
    if (b.legs) return cornersOfLast(b, lasting);
    const W = worksOf(lasting), adj = without(new Set(b.works.concat([...W.dead]))), d = far(adj, b.site), back = far(adj, b.from), free = stepsTo(adj, W, b.site, false), ns = free[b.from] < FAR && wayTo(adj, W, free, b.from, b.site); if (!ns) return null;
    const keep = reachOf(b.box, d, back, Math.max(b.way, ns.es.length)), set = new Set(keep); if (![b.from].concat(b.joins || []).every(n => set.has(n))) return null; if (ns.ns.some(n => !set.has(n))) { const again = stepsTo(adj, W, b.site, false, set); if (again[b.from] === FAR) return null; }
    return [false, true].every(truck => { const v = stepsTo(adj, W, b.site, truck, set); return [b.from].concat(b.joins || []).every(n => v[n] < FAR); }) ? keep : null;
  }

  /** The same for the last raid: every way anybody may have to take, from each gate to its place and from each site to the HQ. */
  function cornersOfLast(b, lasting) {
    const W = worksOf(lasting), adj = without(new Set(b.works.concat([...W.dead]))), set = new Set(), to = new Map(), L = LEVERS, inBox = n => { const p = CITY.nodes[n]; return p[0] >= b.box[0][0] && p[0] <= b.box[0][1] && p[1] >= b.box[1][0] && p[1] <= b.box[1][1]; };
    for (const [from, goal] of b.legs) { if (!to.has(goal)) to.set(goal, { d: far(adj, goal), free: stepsTo(adj, W, goal, false) }); const { d, free } = to.get(goal); if (free[from] >= FAR) return null; const w = wayTo(adj, W, free, from, goal); if (!w) return null; const back = far(adj, from), most = Math.max(d[from], w.es.length) + L.SLACK_LAST; d.forEach((v, n) => { if (v + back[n] <= most && inBox(n)) set.add(n); }); }
    for (const goal of to.keys()) for (const truck of [false, true]) { const v = stepsTo(adj, W, goal, truck, set); if (b.legs.some(l => l[1] === goal && !(v[l[0]] < FAR))) return null; } return [...set].sort((x, y) => x - y);
  }
  /**
   * The streets of the last raid: the first group comes from a corp site for pair[0], the second through a gate for pair[1], the third through another straight for the HQ. pair of one: the two later groups both come for the HQ.
   * Like a base of drawBase, with goals: [the sites, the HQ], pair, legs: [[from, to]]. null when nothing fits. o: view: which of VIEW_LAST; from: the corp district they should start from, if it can be; tries.
   */
  function drawLast(world, held, open, seed, pair, o) {
    const L = LEVERS, W = worksOf(o.lasting), home = world.districts[world.home], goals = pair.map(d => world.districts[d].site).concat(home.site), hq = home.site, ground = groundOf(world, held, open), mine = n => ground.corners[n] === YOURS, r = rng(seed * 97 + 29), view = L.VIEW_LAST[o.view || 0], starts = startsOf(world, held, open, pair[0], o.lasting).filter(q => !mine(q.n));
    const spread = l => [0, 1].map(k => { const v = l.map(n => CITY.nodes[n][k]); return [Math.min(...v), Math.max(...v)]; }), fits = l => spread(l).every(([a, b], k) => b - a <= view[k] - 2 * L.MARGIN);
    for (let loose = 0; loose < (o.tries || 10); loose++) {
      const wide = Math.floor(loose / 3), near = starts.filter(q => q.d >= L.WAY[0] - wide && q.d <= L.WAY[1] + wide).slice(0, L.NEAREST + wide), list = deal(near, near.length, r).sort((x, y) => (y.i === o.from) - (x.i === o.from));
      for (const s of list) {
        const A = without(W.dead), a0 = far(A, s.n), dA = far(A, goals[0]), plain = CITY.edges.filter(e => ['street', 'avenue'].includes(e.kind) && !W.dead.has(e.i) && !W.steel.has(e.i) && !W.one.has(e.i) && !W.slow.has(e.i) && Math.min(a0[e.a] + dA[e.b], a0[e.b] + dA[e.a]) + 1 <= s.d + 4).map(e => e.i), works = loose > 6 ? [] : deal(plain, between(L.WORKS_LAST, r), r).sort((x, y) => x - y), adj = without(new Set(works.concat([...W.dead]))), to = goals.map(g => stepsTo(adj, W, g, false));
        const go = (i, from) => { const w = to[i][from] < FAR && wayTo(adj, W, to[i], from, goals[i]); return w && !w.ns.slice(1, -1).some(n => goals.includes(n)) ? w : null; }, main = go(0, s.n); if (!main || !fits(main.ns.concat(goals)) || main.es.length > L.WAY[1] + wide) continue; const legs = goals.slice(0, -1).map((g, i) => go(goals.length - 1, g)); if (legs.some(w => !w)) continue;
        const inside = main.ns.filter(mine).length - 1; if (inside < 4 || main.es.length - inside < 1) continue; let all = main.ns.concat(goals, ...legs.map(w => w.ns)); if (!fits(all)) continue;
        const gates = CITY.edges.filter(e => e.kind !== 'alley' && !W.steel.has(e.i) && !W.one.has(e.i) && mine(e.a) !== mine(e.b) && adj[e.a].some(l => l.e === e.i)).map(e => ({ e: e.i, out: mine(e.a) ? e.b : e.a })), joins = [], plan = pair.length > 1 ? [1, 2] : [1, 1]; let good = true;
        plan.forEach((gi, j) => { if (!good) return; const c = gates.map(q => ({ out: q.out, d: to[gi][q.out], w: null })).filter(q => q.d >= L.LAST_IN[j][0] - wide && q.d <= L.LAST_IN[j][1] + wide && !main.ns.includes(q.out) && [s.n].concat(joins).every(n => { const p = CITY.nodes[n], z = CITY.nodes[q.out]; return Math.hypot(p[0] - z[0], p[1] - z[1]) > (L.GATE_APART - Math.min(2, wide)) * 110; })).filter(q => (q.w = go(gi, q.out)) && fits(all.concat(q.w.ns))); if (!c.length) { good = false; return; } const q = c[Math.floor(r() * c.length)]; joins.push(q.out); all = all.concat(q.w.ns); }); if (!good) continue;
        const box = spread(all).map(([a, b], k) => [(a + b) / 2 - view[k] / 2, (a + b) / 2 + view[k] / 2]), way = main.es.length, rest = to[0], first = main.ns.findIndex(mine), lines = [Math.max(4, Math.min(Math.round(way * 2 / 3), rest[main.ns[first]] - L.INTO, inside)), Math.max(3, Math.round(to[plan[0]][joins[0]] / 2))], ends = pair.length > 1 ? [goals[0], goals[1], hq] : [goals[0], hq, hq];
        const b = { seed, start: s.i, target: world.home, house: home.house, site: hq, last: true, goals, pair: pair.slice(), aims: ends, legs: [[s.n, goals[0]], [joins[0], ends[1]], [joins[1], hq]].concat(goals.slice(0, -1).map(g => [g, hq])), from: s.n, way, works, box, loose, out: way - inside, lines, joins, view: o.view || 0 };
        const corners = cornersOfLast(b, o.lasting); if (!corners) continue; const set = new Set(corners); b.gates = CITY.edges.filter(e => set.has(e.a) && set.has(e.b) && mine(e.a) !== mine(e.b) && adj[e.a].some(l => l.e === e.i)).map(e => e.i);
        b.comes = joins.map(n => { const v = far(CITY.adj, n), c = startsOf(world, held, open, pair[0], o.lasting).filter(x => !mine(x.n)).sort((x, y) => v[x.n] - v[y.n] || x.i - y.i)[0]; return c ? c.i : s.i; }); return b;
      }
    } return null;
  }
  /** What the last raid could come for, the first that fits first: [{pair, view}]. Pairs beside your HQ before others, drawn by the seed; then a larger view; then one site; then the HQ alone. */
  function lastPairs(world, held, seed) {
    const r = rng(seed * 109 + 31), D = world.districts, home = D[world.home], two = []; held.forEach(a => held.forEach(b => { if (a !== b) two.push([a, b]); })); const l = deal(two, two.length, r), near = q => q.every(d => home.next.includes(d)), list = l.filter(near).concat(l.filter(q => !near(q))), one = deal(held, held.length, r).map(d => [d]);
    return [].concat(...[0, 1].map(view => list.map(pair => ({ pair, view }))), ...[0, 1].map(view => one.map(pair => ({ pair, view }))));
  }
  /**
   * The last raid as it is settled when the third is over: {pair, view, start, runs: [{d, base}], base: the streets if there is no netrun left}. The pair is the first for which the most netruns (OFFERS) have streets.
   */
  function offerLast(world, held, open, seed, lasting) {
    const L = LEVERS, mine = [world.home].concat(held), r = rng(seed * 97 + 13), near = deal(world.districts.filter(d => !mine.includes(d.i) && !open.includes(d.i) && d.size >= 4 && d.next.some(i => mine.includes(i))), 99, r).sort((x, y) => (x.size < L.LOTS[0] || x.size > L.LOTS[1] ? 1 : 0) - (y.size < L.LOTS[0] || y.size > L.LOTS[1] ? 1 : 0)), most = Math.min(L.OFFERS, near.length); let best = null;
    for (const q of lastPairs(world, held, seed)) {
      const base = drawLast(world, held, open, seed, q.pair, { lasting, view: q.view }); if (!base) continue; if (best && best.pair.length > q.pair.length && best.runs.length) break; const runs = [], order = near.filter(d => d.i === base.start).concat(near.filter(d => d.i !== base.start));
      for (const d of order) { if (runs.length >= most) break; const g = after(world, held, open, d.i), b = drawLast(world, g.held, g.open, seed, q.pair, { lasting, view: q.view, from: base.start, tries: 6 }); if (b) runs.push({ d: d.i, base: b }); }
      if (!best || runs.length > best.runs.length) best = { pair: q.pair, view: q.view, start: base.start, base, runs: runs.sort((a, b) => a.d - b.d) }; if (runs.length >= most) break;
    } return best;
  }

  /** The corp sites they could come from, nearest to the site they attack first: [{i: district, n: corner, d: blocks}]. not: a site you are about to take. */
  function startsOf(world, held, open, target, lasting, not) { const mine = [world.home].concat(held, open, not === undefined ? [] : not), d = far(without(worksOf(lasting).dead), world.districts[target].site); return world.districts.filter(q => !mine.includes(q.i) && d[q.site] < FAR).map(q => ({ i: q.i, n: q.site, d: d[q.site] })).sort((a, b) => a.d - b.d || a.i - b.i); }
  /**
   * Where a raid starts and what its streets are like: {start: the corp district they come from, from: its corner, target, house, site, way: blocks to walk, works: closed streets, box, out: blocks before your border, lines: how far from the site the rounds end,
   * gates: streets that cross your border in reach, joins: where the later groups come in, comes: the corp districts those come from, loose}. opts: lasting: your works; not: a district you are about to take; offer: also the three netruns to choose from, [{d, base: the raid that would follow}].
   * They come from one of the NEAREST corp sites between WAY[0] and WAY[1] blocks away. One of the netruns takes that site when it can be reached: then they have to start from another one.
   */
  function drawBase(world, held, open, seed, aim, opts) {
    const L = LEVERS, o = opts || {}, W = worksOf(o.lasting), target = aim === undefined ? drawSite(world, held, seed) : aim, at = world.districts[target], ground = groundOf(world, held, open), r = rng(seed * 97 + 13), site = at.site, why = {}, no = k => { why[k] = (why[k] || 0) + 1; }, A = without(W.dead), d0 = far(A, site), all = startsOf(world, held, open, target, o.lasting, o.not);
    const mine = [world.home].concat(held), near = o.offer ? world.districts.filter(d => !mine.includes(d.i) && !open.includes(d.i) && d.size >= 4 && d.next.some(i => mine.includes(i))).map(d => { const g = after(world, held, open, d.i); return { d: d.i, g, ground: groundOf(world, g.held, g.open) }; }) : [], odd = q => { const n = world.districts[q.d].size; return n < L.LOTS[0] || n > L.LOTS[1] ? 1 : 0; };
    for (let loose = 0; ; loose++) {
      const wide = Math.max(0, Math.floor((loose - 6) / 3)), list = all.filter(q => q.d >= L.WAY[0] - wide && q.d <= L.WAY[1] + wide).slice(0, L.NEAREST + wide);
      for (const s of deal(list, list.length, r)) {
        const from = s.n, b0 = far(A, from), plain = CITY.edges.filter(e => ['street', 'avenue', 'alley'].includes(e.kind) && !W.dead.has(e.i) && !W.steel.has(e.i) && !W.one.has(e.i) && !W.slow.has(e.i) && Math.min(b0[e.a] + d0[e.b], b0[e.b] + d0[e.a]) + 1 <= s.d + 5).map(e => e.i), works = loose > 24 ? [] : deal(plain, between(L.WORKS, r), r).sort((x, y) => x - y), adj = without(new Set(works.concat([...W.dead]))), d = stepsTo(adj, W, site, false), main = d[from] < FAR && wayTo(adj, W, d, from, site); if (!main) { no('no way'); continue; }
        const way = main.es.length; if (way > L.WAY[1] + wide) { no('long'); continue; } const box = [0, 1].map(k => { const l = main.ns.map(n => CITY.nodes[n][k]), a = Math.min(...l), b = Math.max(...l), c = (a + b) / 2, half = Math.max(L.VIEW[k], loose > 14 ? b - a + 2 * L.MARGIN : 0) / 2; return b - a > 2 * half - 2 * L.MARGIN ? null : [c - half, c + half]; }); if (box.includes(null)) { no('view'); continue; }
        const base = { seed, start: s.i, target, house: at.house, site, from, way, works, box, loose }, fit = g => { const w = layOut(world, base, g, o.lasting, main, adj, all); if (typeof w === 'string') { no(w); return null; } return w; };
        if (!o.offer) { const b = fit(ground); if (b) return Object.assign(b, { tries: why }); continue; }
        // three netruns: the site they start from, if it touches your ground; one whose ground lies on their way; the rest from the seed
        const own = q => main.ns.filter(n => q.ground.corners[n] === YOURS).length, least = Math.min(...near.map(own)), runs = [], add = q => { if (!q || runs.some(x => x.d === q.d) || runs.length >= L.OFFERS) return; let b = null; if (q.d === s.i || q.ground.corners[from] === YOURS) { try { b = drawBase(world, q.g.held, q.g.open, seed, target, { lasting: o.lasting, not: s.i }); } catch (e) { no('no other start'); } } else b = fit(q.ground); if (b) runs.push({ d: q.d, base: b }); };
        const pool = deal(near, near.length, r).sort((x, y) => odd(x) - odd(y)); add(pool.find(q => q.d === s.i)); pool.filter(q => q.d !== s.i && own(q) - least >= L.ON_WAY).some(q => { const n = runs.length; add(q); return runs.length > n; }); pool.filter(q => own(q) - least < L.ON_WAY).some(q => { const n = runs.length; add(q); return runs.length > n; }); pool.forEach(add);
        if (runs.length < Math.min(L.OFFERS, near.length) && loose < (runs.length ? 20 : 40)) { no('offers'); continue; } return { start: s.i, target, from, site, runs: runs.sort((a, b) => a.d - b.d), tries: why, loose };
      }
      if (loose > 40) throw new Error('no streets: seed ' + seed + ', held ' + held.join() + ', target ' + target + ', ' + JSON.stringify(why));
    }
  }
  /** The corners of a raid: on a way at most SLACK longer than way, inside the box. */
  function reachOf(box, d, back, way) { const o = []; d.forEach((v, n) => { const p = CITY.nodes[n]; if (v + back[n] <= way + LEVERS.SLACK && p[0] >= box[0][0] && p[0] <= box[0][1] && p[1] >= box[1][0] && p[1] <= box[1][1]) o.push(n); }); return o; }
  /** What depends on whose ground it is: how many blocks lie before your border, the gates, the round lines, where later groups come in and from which corp site. A word that says what does not fit, when something does not. */
  function layOut(world, b, ground, lasting, main, adj, starts) {
    const L = LEVERS, loose = b.loose, W = worksOf(lasting), d = far(adj, b.site), back = far(adj, b.from), reach = new Set(reachOf(b.box, d, back, b.way)), r = rng(b.seed * 83 + 7), mine = n => ground.corners[n] === YOURS, inside = main.ns.filter(mine).length - 1, way = b.way; if (main.ns.some(n => !reach.has(n))) return 'view';
    if (mine(b.from)) return 'start'; if (way - inside < L.OUT - (loose > 12 ? 1 : 0)) return 'too near'; if (inside < Math.max(4, L.INSIDE - Math.floor(loose / 6))) return 'inside';
    if (!loose) { const l = [...reach]; if (l.some((n, i) => l.slice(0, i).some(o => Math.hypot(CITY.nodes[n][0] - CITY.nodes[o][0], CITY.nodes[n][1] - CITY.nodes[o][1]) < L.APART))) return 'apart'; }
    const gates = CITY.edges.filter(e => adj[e.a].some(l => l.e === e.i) && mine(e.a) !== mine(e.b)).map(e => { const o = mine(e.a) ? e.b : e.a; return { e: e.i, out: o, in: o === e.a ? e.b : e.a }; }).filter(q => reach.has(q.out) && reach.has(q.in) && back[q.out] + 1 + d[q.in] <= way + Math.min(L.SLACK, L.GATE_FAR + Math.floor(loose / 4))).sort((x, y) => back[x.out] + d[x.in] - back[y.out] - d[y.in] || x.e - y.e); if (gates.length < L.GATES[0] - (loose > 24 ? 1 : 0)) return 'few gates';
    // more gates than anybody can watch: the ones furthest off their way are closed; never one of yours
    const extra = gates.filter(q => !W.steel.has(q.e) && !W.one.has(q.e) && !W.slow.has(q.e) && !main.es.includes(q.e)).slice(L.GATES[1] - gates.length).map(q => q.e).slice(0, Math.max(0, gates.length - L.GATES[1])), left = gates.filter(q => !extra.includes(q.e)), works = b.works.concat(extra).sort((x, y) => x - y), open = extra.length ? without(new Set(works.concat([...W.dead]))) : adj, rest = extra.length ? far(open, b.site) : d, start = extra.length ? far(open, b.from) : back;
    if (left.some(q => rest[q.out] + start[q.out] > way + L.SLACK + 2)) return 'closed gates';
    // the first round ends INTO blocks inside your ground, so that the DMZ and the border belong to it; the rest is halved
    const first = main.ns.findIndex(mine), lines = [Math.max(4, Math.min(Math.round(way * 2 / 3), rest[main.ns[first]] - L.INTO, inside))]; lines.push(Math.max(2, Math.round(lines[0] / 2)));
    if (loose < 30) { const cuts = [0].concat(lines.map(q => { const i = main.ns.findIndex(n => rest[n] <= q); return i < 0 ? main.ns.length - 1 : i; }), main.ns.length - 1); if (!cuts.slice(1).every((c, k) => { const a = cuts[k], len = c - a; if (len < 1) return true; const q = second(open, main.es.slice(a, c), main.ns[a], main.ns[c]); return q.len <= len + L.OTHER_WAY + loose && q.same <= (L.SHARED + 0.1 * loose) * len; })) return 'second'; }
    // later groups come through a gate the first ones do not use, never the same one twice, and never closer to the site than the line their round begins at
    const free = left.filter(q => (loose > 24 || !main.es.includes(q.e) && !main.ns.includes(q.out)) && !W.steel.has(q.e) && !W.one.has(q.e) && CITY.edges[q.e].kind !== 'alley'), last = free.filter(q => rest[q.out] >= lines[1] + 2).sort((x, y) => rest[x.out] - rest[y.out] || x.e - y.e)[0]; if (!last || rest[last.out] > lines[1] + L.JOIN_BACK + 2 + loose) return 'joins';
    const l = free.filter(q => (q.out !== last.out || loose > 24) && rest[q.out] >= lines[0] && rest[q.out] <= lines[0] + L.JOIN_BACK + loose); if (!l.length) return 'joins'; const joins = [l[Math.floor(r() * l.length)].out, last.out];
    const comes = joins.map(n => { const v = far(CITY.adj, n), c = starts.filter(x => !mine(x.n)).sort((x, y) => v[x.n] - v[y.n] || x.i - y.i)[0]; return c ? c.i : b.start; });
    const o = Object.assign({}, b, { works, out: way - inside, lines, gates: left.map(q => q.e).sort((x, y) => x - y), joins, comes }); return cornersOf(o, lasting) ? o : 'sealed';
  }
  /** The streets of one raid, all numbers in the whole city: the base, your works as they stand, whose ground it is, and corners: where it is played. null when a unit could not get through. */
  function drawStreets(world, held, open, base, lasting) { const corners = cornersOf(base, lasting); if (!corners) return null; const { tries, ...rest } = base; return Object.assign(rest, { world: world.seed, corners, lasting: (lasting || []).slice(), held: held.slice(), open: open.slice() }); }
  return { KINDS, LEVERS, FAR, YOURS, DMZ, CORP, CITY, LOTS, lotsAt, HOUSES, PLACES, BOX, links, far, course, rng, deal, between, drawWorld, worldOf, groundOf, down, second, drawSite, wins, after, worksOf, stepsTo, cornersOf, drawLast, lastPairs, offerLast, startsOf, drawBase, drawStreets };
});
