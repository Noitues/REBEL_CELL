// Mock S, Slow Burn (version 6): the city, who holds which blocks, and the streets of one raid. Pure and seeded.
// A block is what real streets enclose. Every block belongs to one district, the ground round one site. You hold districts; the blocks next to yours are the DMZ, and so is a site you left with nothing in it; the rest is the corp's.
(function (root, make) { if (typeof module === 'object' && module.exports) module.exports = make(require('./maps.js')); else root.SlowGround = make(root.SLOW_MAPS); })(typeof self !== 'undefined' ? self : this, function (RAW) {
  'use strict';
  const LEVERS = {
    SPACE: [1050, 1250], EDGE: 1500, REACH: 3200, HOME: 3, DMZ: 0, SITE_NEAR: 120, SITE_SIZE: [350, 4000], BIG: 300000,
    WAY: [16, 24], OUT: [3, 12], LEAD: [1, 2], DEPTH: [1, 0.17], INSIDE: [6, 17], SLACK: 6, WORKS: [2, 5], OTHER_WAY: 4, SHARED: 0.5, ROUNDS: 3, GATES: [3, 5], WATER: 150, MARKET_NEAR: 3, GATE_FAR: 4, JOIN_BACK: 6, INTO: 1, ON_WAY: [3, 6], LOTS: [8, 28], OFFERS: 3, VIEW: [2750, 2600], MARGIN: 110, APART: 74
  };
  const FAR = 999, YOURS = 2, DMZ = 1, CORP = 0;
  const CITY = { nodes: [], edges: RAW.edges.map((e, i) => ({ i, a: e[0], b: e[1], kind: RAW.kinds[e[2]], mark: e[3] || null, via: e.slice(4) })), buildings: RAW.buildings, river: RAW.river, decks: RAW.decks };
  for (let i = 0; i < RAW.nodes.length; i += 2) CITY.nodes.push([RAW.nodes[i], RAW.nodes[i + 1]]);
  const links = (count, edges) => { const adj = Array.from({ length: count }, () => []); edges.forEach(e => { if (e.kind === 'works') return; adj[e.a].push({ e: e.i, to: e.b }); adj[e.b].push({ e: e.i, to: e.a }); }); adj.forEach(l => l.sort((x, y) => x.to - y.to || x.e - y.e)); return adj; };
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
  function drawSite(world, held, seed) { const g = groundOf(world, held), r = rng(seed * 101 + 19), w = held.map(d => 1 + world.districts[d].lots.filter(k => LOTS[k].next.some(o => g.lots[o] !== YOURS)).length); let v = r() * w.reduce((a, b) => a + b, 0); return held[Math.max(0, w.findIndex(x => (v -= x) < 0))]; }
  /** The districts a netrun into district d wins: d, and the ground you left clean that touches it or what you hold. */
  const wins = (world, held, open, d) => { const mine = [world.home, d].concat(held); return [d].concat((open || []).filter(o => world.districts[o].next.some(i => mine.includes(i)))); };
  /** Your ground after that netrun: {held, open}. */
  const after = (world, held, open, d) => { const w = wins(world, held, open, d); return { held: held.concat(w), open: open.filter(o => !w.includes(o)) }; };
  /**
   * Where they start and which streets are closed, before anybody knows what ground the netrun adds: {target, house, site, from, lead: corners already walked, way: blocks to walk, works, box, loose}.
   * With offer, also the three netruns to choose from (runs: districts), at least one of them on their way. Every choice has to give a raid that fits; the base is drawn again until all do.
   * The way through your ground grows with the ground: about DEPTH[0] + DEPTH[1] times your blocks before the netrun.
   */
  function drawBase(world, held, open, seed, aim, offer) {
    const L = LEVERS, A = CITY.adj, target = aim === undefined ? drawSite(world, held, seed) : aim, at = world.districts[target], ground = groundOf(world, held, open), r = rng(seed * 97 + 13), site = at.site, d0 = far(A, site, null, L.WAY[1] + 1), deep = Math.max(L.INSIDE[0], Math.min(L.INSIDE[1], Math.round(L.DEPTH[0] + L.DEPTH[1] * ground.count))), why = {}, no = k => { why[k] = (why[k] || 0) + 1; };
    const mine = [world.home].concat(held), near = offer ? world.districts.filter(d => !mine.includes(d.i) && !open.includes(d.i) && d.size >= 4 && d.next.some(i => mine.includes(i))) : [], odd = q => { const n = world.districts[q.d].size; return n < L.LOTS[0] || n > L.LOTS[1] ? 1 : 0; };
    const then = near.map(d => { const g = after(world, held, open, d.i); return { d: d.i, g, ground: groundOf(world, g.held, g.open) }; });
    for (let loose = 0; ; loose++) {
      // every corner of the corp's far enough away, those first whose quickest way goes about as deep through your ground as it should and fits the screen
      const own = (ns, g) => ns.filter(n => g.corners[n] === YOURS).length - 1, slack = 1 + Math.floor(loose / 4), least = L.INSIDE[0] - 1 - Math.max(0, Math.floor((loose - 12) / 4)), starts = []; d0.forEach((v, n) => { if (ground.corners[n] !== CORP || v < L.WAY[0] - Math.max(0, loose - 13) || v > L.WAY[1]) return; const ns = down(A, d0, n, site).ns, inside = own(ns, ground); if (inside < least || v - inside < L.OUT[0] || Math.abs(inside - deep) > slack || [0, 1].some(k => { const l = ns.map(q => CITY.nodes[q][k]); return Math.max(...l) - Math.min(...l) > L.VIEW[k] - 2 * L.MARGIN; })) { no('start'); return; } starts.push(n); });
      for (const from of deal(starts, starts.length, r)) {
        const near0 = d0[from], b0 = far(A, from, null, near0 + L.SLACK + 1), plain = CITY.edges.filter(e => ['street', 'avenue', 'alley'].includes(e.kind) && Math.min(b0[e.a] + d0[e.b], b0[e.b] + d0[e.a]) + 1 <= near0 + 5).map(e => e.i), works = deal(plain, between(L.WORKS, r), r).sort((x, y) => x - y), shut = new Set(works);
        const adj = A.map(l => l.filter(q => !shut.has(q.e))), d = far(adj, site, null, near0 + 2 * L.SLACK), way = d[from]; if (way > L.WAY[1]) { no('works'); continue; } const main = down(adj, d, from, site); if (Math.abs(own(main.ns, ground) - deep) > slack || own(main.ns, ground) < least) { no('inside'); continue; }
        if (far(adj, site, e => CITY.edges[e].kind === 'alley')[from] > way + L.OTHER_WAY + loose) { no('truck'); continue; } const back = far(adj, from, null, way + L.SLACK + 1);
        // the raid plays on one screen: the way in the middle, and every street round it that fits; corners have to be far enough apart to be told from one another
        const box = [0, 1].map(k => { const l = main.ns.map(n => CITY.nodes[n][k]), a = Math.min(...l), b = Math.max(...l), c = (a + b) / 2; return b - a > L.VIEW[k] - 2 * L.MARGIN ? null : [c - L.VIEW[k] / 2, c + L.VIEW[k] / 2]; }); if (box.includes(null)) { no('view'); continue; } const reach = reachOf(box, d, back, way); if (!loose && reach.some((n, i) => reach.slice(0, i).some(o => Math.hypot(CITY.nodes[n][0] - CITY.nodes[o][0], CITY.nodes[n][1] - CITY.nodes[o][1]) < L.APART))) { no('apart'); continue; }
        // the first ones are already on their way: a few blocks of the street that leads to the start
        const lead = [from]; for (let k = between(L.LEAD, r); k > 0; k--) { const n = lead[0], l = adj[n].filter(q => !main.ns.includes(q.to) && !lead.includes(q.to) && reach.includes(q.to) && ground.corners[q.to] === CORP && CITY.edges[q.e].kind !== 'alley').sort((x, y) => d[y.to] - d[x.to] || x.to - y.to)[0]; if (!l) break; lead.unshift(l.to); }
        const base = { seed, target, house: at.house, site, from, lead, way, works, box, loose }, fits = g => { const w = layOut(base, g, { adj, d, back, main, reach }); if (typeof w === 'string') no(w); return typeof w !== 'string'; };
        if (!offer) { if (!fits(ground)) continue; return Object.assign(base, { runs: [], tries: why }); }
        // three netruns: one whose ground lies on their way, the rest from the seed
        const ok = then.filter(q => q.ground.corners[from] === CORP && lead.every(n => q.ground.corners[n] === CORP)), plus = Math.min(...ok.map(q => own(main.ns, q.ground))), gain = q => own(main.ns, q.ground) - plus, pool = deal(ok, ok.length, r).sort((x, y) => odd(x) - odd(y)), runs = [], add = q => { if (q && !runs.includes(q) && runs.length < L.OFFERS && fits(q.ground)) runs.push(q); };
        const on = pool.filter(q => gain(q) >= L.ON_WAY[0] - Math.max(0, loose - 9) && gain(q) <= L.ON_WAY[1] + loose); if (!on.length && loose < 9) { no('none on the way'); continue; } on.some(q => { add(q); return runs.length; }); if (!runs.length && loose < 9) { no('that one'); continue; }
        pool.filter(q => gain(q) <= 1).some(q => { const n = runs.length; add(q); return runs.length > n; }); pool.forEach(add); if (runs.length < Math.min(L.OFFERS, near.length) && loose < (runs.length ? 30 : 44)) { no('offers'); continue; }
        return Object.assign(base, { runs: runs.map(q => q.d).sort((a, b) => a - b), tries: why });
      }
      if (loose > 45) throw new Error('no streets: seed ' + seed + ', held ' + held.join() + ', target ' + target + ', ' + JSON.stringify(why));
    }
  }
  /** The corners of a raid: on a way at most SLACK longer than the quickest, inside the box. */
  function reachOf(box, d, back, way) { const o = []; d.forEach((v, n) => { const p = CITY.nodes[n]; if (v + back[n] <= way + LEVERS.SLACK && p[0] >= box[0][0] && p[0] <= box[0][1] && p[1] >= box[1][0] && p[1] <= box[1][1]) o.push(n); }); return o; }
  /** What depends on whose ground it is: how many blocks lie before your border, the gates, the round lines, where later units come in. A word that says what does not fit, when something does not. */
  function layOut(b, ground, given) {
    const L = LEVERS, loose = b.loose, shut = new Set(b.works), adj = given ? given.adj : CITY.adj.map(l => l.filter(q => !shut.has(q.e))), d = given ? given.d : far(adj, b.site, null, b.way + 2 * L.SLACK), back = given ? given.back : far(adj, b.from, null, b.way + L.SLACK + 1), main = given ? given.main : down(adj, d, b.from, b.site), reach = given ? given.reach : reachOf(b.box, d, back, b.way), r = rng(b.seed * 83 + 7), inside = main.ns.filter(n => ground.corners[n] === YOURS).length - 1, way = b.way; if (way - inside < L.OUT[0] - (loose > 5 ? 1 : 0)) return 'too near';
    const gates = CITY.edges.filter(e => !shut.has(e.i) && (ground.corners[e.a] === YOURS) !== (ground.corners[e.b] === YOURS)).map(e => { const o = ground.corners[e.a] === YOURS ? e.b : e.a; return { e: e.i, out: o, in: o === e.a ? e.b : e.a }; }).filter(q => reach.includes(q.out) && reach.includes(q.in) && back[q.out] + 1 + d[q.in] <= way + Math.min(L.SLACK, L.GATE_FAR + Math.floor(loose / 4))).sort((x, y) => back[x.out] + d[x.in] - back[y.out] - d[y.in] || x.e - y.e); if (gates.length < L.GATES[0]) return 'few gates';
    // more gates than anybody can watch: the ones furthest off their way are closed for works
    const extra = gates.splice(L.GATES[1]).map(q => q.e); if (extra.length) { const no = new Set(extra), rest = far(adj, b.site, e => no.has(e)), start = far(adj, b.from, e => no.has(e)), kept = n => rest[n] + start[n] <= way + L.SLACK; if (rest[b.from] !== way || !gates.every(q => kept(q.out) && kept(q.in)) || b.lead.some(n => rest[n] === FAR) || down(adj.map(l => l.filter(q => !no.has(q.e))), rest, b.from, b.site).es.join() !== main.es.join() || far(adj, b.site, e => no.has(e) || CITY.edges[e].kind === 'alley')[b.from] > way + L.OTHER_WAY + loose) return 'closed gates'; }
    // the first round ends one block inside your ground, so that the DMZ and the border belong to it; the rest is halved
    const lines = [Math.max(4, Math.min(Math.round(way * 2 / 3), inside - L.INTO))]; lines.push(Math.round(lines[0] / 2)); const cuts = [way].concat(lines, 0);
    if (!cuts.slice(1).every((c, k) => { const a = main.ns[way - cuts[k]], e = main.ns[way - c], len = cuts[k] - c, q = second(adj, main.es.slice(way - cuts[k], way - c), a, e); return q.len <= len + L.OTHER_WAY + loose && q.same <= (L.SHARED + 0.1 * loose) * len; })) return 'second';
    // later units come through a gate the first ones do not use, never the same one twice; the last ones through the one nearest to the site
    const free = gates.filter(q => !main.es.includes(q.e) && !main.ns.includes(q.out) && !b.lead.includes(q.out) && CITY.edges[q.e].kind !== 'alley'), last = free.slice().sort((x, y) => d[x.out] - d[y.out] || x.e - y.e)[0]; if (!last || d[last.out] > lines[1] + L.JOIN_BACK + 2 + loose) return 'joins'; const l = free.filter(q => q.out !== last.out && d[q.out] <= lines[0] + L.JOIN_BACK + loose); if (!l.length) return 'joins';
    return { works: b.works.concat(extra).sort((x, y) => x - y), out: way - inside, lines, gates: gates.map(q => q.e).sort((x, y) => x - y), joins: [l[Math.floor(r() * l.length)].out, last.out] };
  }
  /**
   * The streets of one raid, all numbers in the whole city: the base, and on the ground you hold when it begins: out: blocks before your border, lines: how far from the site the rounds end,
   * gates: streets that cross your border in reach, joins: corners outside two other gates.
   */
  function drawStreets(world, held, open, seed, aim, base) { const b = base || drawBase(world, held, open, seed, aim), w = layOut(b, groundOf(world, held, open)); if (typeof w === 'string') throw new Error('the base does not fit: ' + w); const { runs, tries, from, ...rest } = b; return Object.assign({ entry: b.lead[0], held: held.slice(), open: open.slice() }, rest, w); }
  return { KINDS, LEVERS, FAR, YOURS, DMZ, CORP, CITY, LOTS, HOUSES, PLACES, BOX, links, far, course, rng, deal, between, drawWorld, worldOf, groundOf, down, second, drawSite, wins, after, drawBase, layOut, drawStreets };
});
