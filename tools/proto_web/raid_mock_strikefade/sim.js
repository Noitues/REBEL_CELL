// Mock Q, Strike and Fade: the rules of a raid. Four anonymous cells hold off corp squads by hit and run while the evidence burns.
// Pure and deterministic: no DOM, no Math.random, seeded generator, ties by id. Node (require) and page (global SF) share this file.
// Every tuning number is in LEVERS.
(function (root) {
  'use strict';
  var LEVERS = {
    EVIDENCE: 100, BURN: 4,            // evidence at the start, and what burns each turn (25 turns if you leave none)
    TRICKS: { closure: 3, light: 2, address: 1 }, // quiet tricks to place before the raid
    LIGHT_STOP: 1,                     // turns a jammed light holds each squad, once for each squad
    ADDRESS_REACH: 1,                  // a squad this many streets from a false address checks it first, once
    CLOSURE_DETOUR: 3,                 // a squad goes round a false closure if that is at most this many streets longer; otherwise it drives past it
    MOVE: 2, FADE: 1,                  // streets a cell moves with MOVE, and after a strike
    HOT: { quiet: 2, loud: 3 },        // turns a cell stays hot after a strike
    SIGHT: 3, CURFEW_SIGHT: 6,         // streets a squad sees along a straight line
    DRONE_NEAR: 2,                     // a drone also sees this far round corners and into alleys
    TRACE: 3,                          // a tracer this near a strike follows that cell without seeing it
    WALK: 1, CHASE: 2,                 // streets a squad covers in a turn, walking and chasing
    PATIENCE: 4,                       // turns a squad spends chasing in a raid; then it keeps to its route (it still identifies a hot cell it walks into)
    CAUGHT: 10,                        // evidence when a cell is identified
    REACH: { GUNNER: 2, SAPPER: 2, HACKER: 2, FIXER: 3 }, // how far from the cell a strike lands, streets or alleys
    LEAVES: { quiet: 1, loud: 4 },     // evidence a strike leaves
    PIN: { quiet: 1, loud: 3 },        // GUNNER: turns pinned; quiet pins one squad, loud every squad on its junction
    FIRE: { quiet: 2, loud: 4 },       // SAPPER: turns the street is closed (one closed street at a time, and each street only once a raid)
    DARK: { quiet: 1, loud: 2 },       // HACKER: turns of blackout; quiet one junction, loud its neighbors too
    CALL: { quiet: 1, loud: 3 },       // FIXER: how many streets away a call sends; quiet one squad, loud every squad on its junction
    WARY: 0.5,                         // a squad that has seen a trick before falls for this share of it
    GROUPS: [{ at: 0, n: 2 }, { at: 5, n: 2 }, { at: 10, n: 1 }], // arrival turn and squads of each group
    EVENT_TURNS: [[4, 8], [11, 16]], WARN: 2, // each raid's two events fall in these turn windows, announced WARN turns ahead
    BRIDGE_SHUT: 5, CURFEW: 4, COLUMN: 1, // turns a bridge is shut, turns of curfew, squads in a second column
    PICKS: 3, DECOY: 2, WIPE: 6, RED: 1, RUN: 3, // plays: how many you take, decoy turns, most evidence a wipe removes, all-red turns, run streets
    TIERS: [{ at: 75, key: 'OPERATIVE', text: 'An operative is lost.' }, { at: 50, key: 'HEALTH', text: 'The next netrun starts at 75% health.' }, { at: 25, key: 'ELITES', text: 'The next netrun meets more elites.' }, { at: 0, key: 'INTEGRITY', text: 'HQ integrity is lost.' }]
  };
  var L = LEVERS;
  var CLASSES = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];
  var KINDS = {
    PATROL: 'Walks its route. Chases any hot cell it sees.',
    TRACER: 'Follows a cell that struck near it, seen or not, until the cell is cold.',
    DRONE: 'Flies into alleys, and sees round corners up to 2 streets.',
    TRUCK: 'Drives through false closures and car fires.',
    ANALYST: 'Each strike scene it passes counts again as evidence.'
  };
  var PLAYS = {
    SWAP: { name: 'Swap', text: 'Two cells trade places, and both go cold.' },
    DECOY: { name: 'Decoy', text: 'A fake hot cell stands at any junction for ' + L.DECOY + ' turns.' },
    RED: { name: 'All red', text: 'Every moving squad stops for ' + L.RED + ' turn.' },
    WIPE: { name: 'Wipe a scene', text: 'Clears one strike scene and up to ' + L.WIPE + ' of its evidence.' },
    COLD: { name: 'New coats', text: 'No cell is hot this turn, even if it strikes.' },
    CLOSE: { name: 'Spare sign', text: 'One more false closure, now.' },
    RUN: { name: 'Bikes', text: 'One cell moves up to ' + L.RUN + ' streets on top of its order.' },
    FRESH: { name: 'New playbook', text: 'Every squad on one junction forgets your tricks.' }
  };
  var PLAY_ORDER = Object.keys(PLAYS);

  // ---- maps: a 6 x 6 lattice with uneven blocks. hR_C joins (R,C)-(R,C+1), vR_C joins (R,C)-(R+1,C).
  // Rows and columns stay straight, so a line of sight is a straight line on the board. Yards are courtyards only alleys reach. ----
  var C = 6, R = 6;
  var MAPDEF = {
    CANAL: { name: 'Canal', river: 2, bridges: [1, 4], xs: [60, 170, 262, 390, 492, 610], ys: [50, 148, 240, 356, 452, 560],
      cut: 'h0_2 h1_0 h1_3 h2_2 h3_1 h4_3 v0_3 v1_5 v3_0 v4_2', entries: [[0, 4], [1, 4], [2, 5], [1, 5]], side: [6, 11], sites: [31, 33, 34],
      alleys: [[8, 15], [19, 26]], yards: [[7, 8, 14], [9, 10, 16], [20, 21, 27], [28, 29, 35], [24, 25, 31]], cells: [9, 22, 14, 27] },
    OLDTOWN: { name: 'Old Town', river: 1, bridges: [0, 3], xs: [56, 150, 272, 366, 498, 612], ys: [50, 136, 254, 346, 460, 560],
      cut: 'h0_1 h1_3 h2_0 h2_3 h3_1 h3_4 h4_2 v0_4 v2_2 v3_5 v4_1', entries: [[0, 3], [1, 4], [2, 5], [0, 4]], side: [6, 11], sites: [32, 33, 35],
      alleys: [[13, 20], [22, 29]], yards: [[1, 2, 8], [13, 14, 19], [15, 16, 22], [25, 26, 32], [26, 27, 33]], cells: [9, 18, 15, 27] },
    RAILYARD: { name: 'Rail Yard', river: 3, bridges: [2, 5], xs: [58, 176, 270, 372, 508, 612], ys: [50, 160, 250, 344, 462, 560],
      cut: 'h0_0 h1_2 h1_4 h2_1 h3_3 h4_1 v0_3 v1_0 v2_2 v2_4 v4_4', entries: [[0, 3], [2, 5], [1, 4], [0, 5]], side: [6, 11], sites: [31, 32, 34],
      alleys: [[8, 13], [21, 16]], yards: [[7, 8, 14], [9, 10, 15], [19, 20, 14], [27, 28, 33], [24, 25, 30]], cells: [14, 22, 15, 26] }
  };
  var MAP_ORDER = Object.keys(MAPDEF), MAPS = {};
  function build(key) {
    var d = MAPDEF[key], m = { key: key, name: d.name, nodes: [], edges: [], adj: [], byId: {}, entries: d.entries, side: d.side, sites: d.sites, cells: d.cells, river: d.river, bridges: [], xs: d.xs, ys: d.ys }, cut = {}, r, c, i;
    d.cut.split(' ').forEach(function (x) { cut[x] = 1; });
    for (c = 0; c < C; c++) if (d.bridges.indexOf(c) < 0) cut['v' + d.river + '_' + c] = 1;
    for (r = 0; r < R; r++) for (c = 0; c < C; c++) m.nodes.push({ id: r * C + c, x: d.xs[c], y: d.ys[r], yard: false });
    function edge(id, a, b, alley) { var e = { i: m.edges.length, id: id, a: a, b: b, alley: alley, bridge: false }; m.edges.push(e); m.byId[id] = e; return e; }
    for (r = 0; r < R; r++) for (c = 0; c < C; c++) {
      if (c < C - 1 && !cut['h' + r + '_' + c]) edge('h' + r + '_' + c, r * C + c, r * C + c + 1, false);
      if (r < R - 1 && !cut['v' + r + '_' + c]) { var e = edge('v' + r + '_' + c, r * C + c, r * C + c + C, false); if (r === d.river) { e.bridge = true; m.bridges.push(e.i); } }
    }
    d.alleys.forEach(function (p) { edge('a' + p[0] + '_' + p[1], p[0], p[1], true); });
    d.yards.forEach(function (ls, k) {
      var n = m.nodes.length, x = 0, y = 0; ls.forEach(function (q) { x += m.nodes[q].x / ls.length; y += m.nodes[q].y / ls.length; });
      m.nodes.push({ id: n, x: Math.round(x), y: Math.round(y), yard: true }); ls.forEach(function (q) { edge('y' + k + '_' + q, q, n, true); });
    });
    m.n = m.nodes.length;
    for (i = 0; i < m.n; i++) m.adj.push([]);
    m.edges.forEach(function (e) { m.adj[e.a].push({ to: e.b, e: e.i, alley: e.alley }); m.adj[e.b].push({ to: e.a, e: e.i, alley: e.alley }); });
    m.adj.forEach(function (l) { l.sort(function (p, q) { return p.to - q.to; }); });
    // how many streets or alleys apart two junctions are, for cells
    m.hop = [];
    for (i = 0; i < m.n; i++) {
      var dist = []; for (c = 0; c < m.n; c++) dist.push(99); dist[i] = 0; var qu = [i];
      while (qu.length) { var u = qu.shift(); m.adj[u].forEach(function (a) { if (dist[a.to] > dist[u] + 1) { dist[a.to] = dist[u] + 1; qu.push(a.to); } }); }
      m.hop.push(dist);
    }
    // straight lines: for each junction, up to 4 rays of {n: junction, e: street}
    m.rays = m.nodes.map(function (nd) {
      var out = []; if (nd.yard) return out;
      [[0, 1], [1, 0], [0, -1], [-1, 0]].forEach(function (dv) {
        var ray = [], rr = Math.floor(nd.id / C), cc = nd.id % C;
        for (;;) {
          var r2 = rr + dv[0], c2 = cc + dv[1]; if (r2 < 0 || c2 < 0 || r2 >= R || c2 >= C) break;
          var ed = m.byId[dv[0] ? 'v' + Math.min(rr, r2) + '_' + cc : 'h' + rr + '_' + Math.min(cc, c2)]; if (!ed) break;
          ray.push({ n: r2 * C + c2, e: ed.i }); rr = r2; cc = c2;
        }
        if (ray.length) out.push(ray);
      });
      return out;
    });
    return m;
  }
  MAP_ORDER.forEach(function (k) { MAPS[k] = build(k); });
  function mapOf(s) { return MAPS[s.map]; }
  /** A junction squads can stand on. */
  function live(m, n) { return m.adj[n].some(function (a) { return !a.alley; }); }

  // ---- seeded generator ----
  function rnd(g) { g.rng = (Math.imul(g.rng, 1664525) + 1013904223) >>> 0; return g.rng / 4294967296; }
  function ri(g, n) { return Math.floor(rnd(g) * n); }

  // ---- state ----
  /** A new raid in planning. The deal (squads, entries, kinds, events) comes from the seed and the map alone; it never reads the plan. */
  function newRaid(seed, map) {
    var key = map || MAP_ORDER[0], m = MAPS[key], g = { rng: (Math.imul(seed + 17, 2654435761) ^ (MAP_ORDER.indexOf(key) * 7919)) >>> 0 }, i, k;
    for (i = 0; i < 5; i++) rnd(g);
    var pool = ['TRACER', 'DRONE', 'TRUCK', 'ANALYST'], k1 = pool.splice(ri(g, 4), 1)[0], k2 = pool.splice(ri(g, 3), 1)[0], first = ri(g, 2), ent = m.entries[ri(g, m.entries.length)], site = m.sites[ri(g, m.sites.length)], due = [], id = 1;
    L.GROUPS.forEach(function (gr, gi) { for (k = 0; k < gr.n; k++) due.push({ id: id++, kind: gi > 0 && k === 0 ? (gi % 2 ? k1 : k2) : 'PATROL', at: gr.at, entry: ent[(first + gi + k) % 2] }); });
    if (k1 !== 'TRUCK' && ri(g, 2)) { due[1].kind = k1; due[2].kind = 'PATROL'; } // a special can come with the first pair, never the truck; one squad of each special
    var ek = ['BRIDGE', 'COLUMN', 'CURFEW'], events = [];
    L.EVENT_TURNS.forEach(function (w) { var kd = ek.splice(ri(g, ek.length), 1)[0], at = w[0] + ri(g, w[1] - w[0] + 1), x = ri(g, 2); events.push({ kind: kd, at: at, arg: kd === 'BRIDGE' ? m.bridges[x] : kd === 'COLUMN' ? m.side[x] : 0, done: false }); });
    return { seed: seed, map: key, site: site, entries: ent, phase: 'plan', turn: 0, ev: L.EVIDENCE, played: false, coats: false,
      cells: CLASSES.map(function (c, j) { return { cls: c, n: m.cells[j], hot: 0, out: false, acted: false, trail: 0, order: '' }; }),
      close: [], lights: [], addr: [], fires: [], used: [], dark: [], curfew: 0, scenes: [], decoys: [], squads: [], due: due, nextId: id, events: events, plays: [], picks: [], result: null, undo: [], log: [] };
  }
  function cp(a) { var o = {}; for (var k in a) o[k] = a[k]; return o; }
  function cpl(a) { var o = new Array(a.length); for (var i = 0; i < a.length; i++) o[i] = cp(a[i]); return o; }
  function cpSquad(q) { return { id: q.id, kind: q.kind, n: q.n, stop: q.stop, steady: q.steady, call: q.call, wary: q.wary, lit: q.lit, seenA: q.seenA, why: q.why, mode: q.mode, led: q.led }; }
  /** A copy with an empty log and no undo. */
  function clone(s) {
    var q = new Array(s.squads.length), c = new Array(s.cells.length), i; for (i = 0; i < q.length; i++) q[i] = cpSquad(s.squads[i]);
    for (i = 0; i < c.length; i++) { var x = s.cells[i]; c[i] = { cls: x.cls, n: x.n, hot: x.hot, out: x.out, acted: x.acted, trail: x.trail, order: x.order }; }
    return { seed: s.seed, map: s.map, site: s.site, entries: s.entries, phase: s.phase, turn: s.turn, ev: s.ev, played: s.played, coats: s.coats, cells: c, close: s.close.slice(), lights: s.lights.slice(), addr: s.addr.slice(), fires: cpl(s.fires), used: s.used.slice(), dark: cpl(s.dark), curfew: s.curfew, scenes: cpl(s.scenes),
      decoys: cpl(s.decoys), squads: q, due: s.due.slice(), nextId: s.nextId, events: cpl(s.events), plays: s.plays.slice(), picks: s.picks, result: s.result, undo: [], log: [] };
  }
  function say(s, text, kind) { if (s.log) s.log.push({ turn: s.turn + 1, text: text, kind: kind || '' }); }
  function cname(c) { return c.cls.charAt(0) + c.cls.slice(1).toLowerCase(); }
  var KN = { PATROL: 'Patrol', TRACER: 'Tracer', DRONE: 'Drone', TRUCK: 'Riot truck', ANALYST: 'Analyst' };
  function qname(q) { return KN[q.kind] + ' ' + q.id; }

  // ---- corp navigation ----
  var cache = new Map();
  /** Turns from every junction to a target. mode: 0 walking (believes closures), 1 truck, 2 chasing on foot (ignores closures), 3 chasing drone (alleys too). A blocked street costs its wait. */
  function field(s, target, mode) {
    var m = MAPS[s.map], key = s.map + target + '|' + mode + '|' + (mode === 0 ? s.close.join(',') : '') + '|', i, f;
    for (i = 0; i < s.fires.length; i++) { f = s.fires[i]; if (f.fire && mode === 1) continue; key += f.e + ':' + f.t + ','; }
    var hit = cache.get(key); if (hit) return hit;
    var cost = new Array(m.edges.length), dist = new Array(m.n), done = new Array(m.n), ty = m.nodes[target].yard;
    for (i = 0; i < cost.length; i++) cost[i] = 1;
    if (mode === 0) for (i = 0; i < s.close.length; i++) cost[s.close[i]] = 1 + L.CLOSURE_DETOUR;
    for (i = 0; i < s.fires.length; i++) { f = s.fires[i]; if (f.fire && mode === 1) continue; cost[f.e] += f.t; }
    for (i = 0; i < m.n; i++) { dist[i] = 999; done[i] = false; } dist[target] = 0;
    for (;;) {
      var u = -1, b = 999; for (i = 0; i < m.n; i++) if (!done[i] && dist[i] < b) { b = dist[i]; u = i; } if (u < 0) break; done[u] = true;
      var l = m.adj[u]; for (i = 0; i < l.length; i++) { var a = l[i]; if (a.alley && mode !== 3 && !m.nodes[a.to].yard && !(ty && u === target)) continue; var nd = b + cost[a.e]; if (nd < dist[a.to]) dist[a.to] = nd; }
    }
    var out = { dist: dist, cost: cost }; if (cache.size > 60000) cache.clear(); cache.set(key, out); return out;
  }
  /** The next street from a junction on a field, ties by junction id. Null when only an alley leads on and this squad cannot take it. */
  function nextStep(m, fd, n, mode) {
    var l = m.adj[n], best = null, bd = 999;
    for (var i = 0; i < l.length; i++) { var a = l[i]; if (a.alley && mode !== 3 && !m.nodes[n].yard) continue; var d = fd.dist[a.to] + fd.cost[a.e]; if (d < bd) { bd = d; best = a; } }
    return bd > fd.dist[n] ? null : best;
  }
  function blockedBy(s, e, q) { for (var i = 0; i < s.fires.length; i++) if (s.fires[i].e === e && !(s.fires[i].fire && q.kind === 'TRUCK')) return s.fires[i]; return null; }
  function walkMode(q) { return q.kind === 'TRUCK' ? 1 : 0; }
  /** Where a squad heads when it is not chasing: a fake call, then a false address near it, then the site. */
  function goalOf(s, q) {
    if (q.call >= 0) return q.call;
    for (var i = 0; i < s.addr.length; i++) if (!(q.seenA & (1 << i)) && s.addr[i] !== q.n && field(s, s.addr[i], walkMode(q)).dist[q.n] <= L.ADDRESS_REACH) return s.addr[i];
    return s.site;
  }

  // ---- sight ----
  function isDark(s, n) { for (var i = 0; i < s.dark.length; i++) if (s.dark[i].ns.indexOf(n) >= 0) return true; return false; }
  function smoke(s, e) { for (var i = 0; i < s.fires.length; i++) if (s.fires[i].e === e && s.fires[i].fire) return true; return false; }
  /** Whether a squad sees a junction: along a straight line of streets, not through smoke or the dark. */
  function sees(s, q, n) {
    var m = MAPS[s.map], i, j, rays = m.rays[q.n], far = s.curfew > 0 ? L.CURFEW_SIGHT : L.SIGHT;
    if (isDark(s, q.n) || isDark(s, n)) return false; if (q.n === n) return true;
    if (q.kind === 'DRONE' && m.hop[q.n][n] <= L.DRONE_NEAR) return true;
    for (i = 0; i < rays.length; i++) for (j = 0; j < rays[i].length && j < far; j++) { if (smoke(s, rays[i][j].e)) break; if (rays[i][j].n === n) return true; if (isDark(s, rays[i][j].n)) break; }
    return false;
  }
  /** The hot cell (or decoy) a squad goes after: the nearest one it sees (a tracer also follows one that struck near it), ties by cell order. */
  function quarry(s, q) {
    var mode = q.kind === 'DRONE' ? 3 : 2, best = null, bd = 998, i, c, d; if (q.led >= L.PATIENCE) return null;
    for (i = 0; i < s.cells.length; i++) {
      c = s.cells[i]; if (c.out || !c.hot || !((q.kind === 'TRACER' && (c.trail & (1 << q.id))) || sees(s, q, c.n))) continue;
      d = field(s, c.n, mode).dist[q.n]; if (d < bd) { bd = d; best = { cell: i, n: c.n }; }
    }
    for (i = 0; i < s.decoys.length; i++) if (s.decoys[i].n !== q.n && sees(s, q, s.decoys[i].n)) { d = field(s, s.decoys[i].n, mode).dist[q.n]; if (d < bd) { bd = d; best = { cell: -1, n: s.decoys[i].n }; } }
    return best;
  }

  // ---- the corp's turn ----
  function finish(s, kind, q) {
    var left = kind === 'clean' ? 0 : Math.max(0, s.ev), tier = 'CLEAN', text = 'No penalty.', i;
    if (kind !== 'clean') for (i = 0; i < L.TIERS.length; i++) if (left >= L.TIERS[i].at) { tier = L.TIERS[i].key; text = L.TIERS[i].text; break; }
    s.phase = 'done'; s.result = { kind: kind, left: left, burned: Math.max(0, L.EVIDENCE - left), turns: s.turn + 1, tier: tier, text: text, caught: s.cells.filter(function (c) { return c.out; }).length };
    say(s, kind === 'clean' ? 'All evidence is burned. The cells vanish.' : qname(q) + ' reaches the site with ' + left + ' evidence left.', kind === 'clean' ? 'good' : 'bad');
  }
  /** A squad arrives on a junction. ghost: a walk with no cells in it (route lengths). */
  function enter(s, q, n, rec, ghost) {
    q.n = n; q.steady = 0; var i, m = MAPS[s.map];
    if (q.kind === 'ANALYST' && s.scenes.length) {
      var v = 0; for (i = s.scenes.length - 1; i >= 0; i--) if (s.scenes[i].n === n) { v += s.scenes[i].ev; s.scenes.splice(i, 1); }
      if (v) { s.ev += v; if (rec) rec.push({ k: 'scene', id: q.id, n: n, ev: v }); if (s.log) say(s, qname(q) + ' studies what you left there: +' + v + ' evidence.', 'bad'); }
    }
    identify(s, q, rec);
    if (q.call === n) q.call = -1;
    if ((i = s.addr.indexOf(n)) >= 0) q.seenA |= 1 << i;
    if (n === s.site) { if (rec) rec.push({ k: 'arrive', id: q.id, n: n }); return true; }
    return false;
  }
  /** A moving squad identifies every hot cell on its junction, unless the junction is dark. */
  function identify(s, q, rec) {
    for (var i = 0; i < s.cells.length; i++) {
      var c = s.cells[i], n = q.n; if (c.out || !c.hot || c.n !== n || isDark(s, n)) continue;
      c.out = true; c.hot = 0; s.ev += L.CAUGHT; if (rec) rec.push({ k: 'caught', id: q.id, cell: i, n: n, ev: L.CAUGHT }); say(s, qname(q) + ' identifies the ' + cname(c) + ': +' + L.CAUGHT + ' evidence.', 'bad');
    }
  }
  function light(s, q, rec) {
    var i = s.lights.indexOf(q.n); if (i < 0 || (q.lit & (1 << i))) return;
    q.lit |= 1 << i; if (q.stop < L.LIGHT_STOP) { q.stop = L.LIGHT_STOP; q.why = 'light'; } if (rec) rec.push({ k: 'light', id: q.id, n: q.n });
  }
  /** One squad's turn. Returns true when it stands on the site. */
  function act(s, q, rec, ghost) {
    var m = MAPS[s.map], k, st, from;
    if (q.stop > 0) { q.stop--; if (!q.stop) q.steady = 1; q.mode = 'stopped'; if (rec) rec.push({ k: 'stop', id: q.id, n: q.n, why: q.why }); return false; }
    var t = ghost ? null : quarry(s, q);
    if (t) {
      var mode = q.kind === 'DRONE' ? 3 : 2, moved = false, fd = field(s, t.n, mode);
      q.mode = 'chase'; q.call = -1; q.led++; if (s.log) say(s, qname(q) + ' chases ' + (t.cell >= 0 ? 'the ' + cname(s.cells[t.cell]) : 'a decoy') + '.', 'chase');
      if (q.n === t.n) { identify(s, q, rec); return false; }
      for (k = 0; k < L.CHASE && q.n !== t.n; k++) {
        st = nextStep(m, fd, q.n, mode); if (!st || blockedBy(s, st.e, q)) break;
        from = q.n; moved = true; if (rec) rec.push({ k: 'step', id: q.id, from: from, to: st.to, chase: t.cell });
        if (enter(s, q, st.to, rec, false)) return true; if (t.cell >= 0 && s.cells[t.cell].out) break;
      }
      if (!moved && rec) rec.push({ k: 'watch', id: q.id, n: q.n, chase: t.cell });
      return false;
    }
    q.mode = 'walk'; var md = walkMode(q);
    for (k = 0; k < L.WALK; k++) {
      var goal = goalOf(s, q); st = nextStep(m, field(s, goal, md), q.n, md); if (!st) return false;
      if (blockedBy(s, st.e, q)) { q.mode = 'wait'; if (rec) rec.push({ k: 'wait', id: q.id, n: q.n, e: st.e }); return false; }
      from = q.n; if (rec) rec.push({ k: 'step', id: q.id, from: from, to: st.to, chase: -2, goal: goal === s.site ? 'site' : q.call >= 0 ? 'call' : 'address' });
      if (enter(s, q, st.to, rec, ghost)) return true; light(s, q, rec); if (q.stop) return false;
    }
    return false;
  }
  function tickTimers(s) {
    var i; for (i = s.fires.length - 1; i >= 0; i--) if (--s.fires[i].t <= 0) s.fires.splice(i, 1);
    for (i = s.dark.length - 1; i >= 0; i--) if (--s.dark[i].t <= 0) s.dark.splice(i, 1); if (s.curfew) s.curfew--;
  }
  function freshSquad(d) { return { id: d.id, kind: d.kind, n: d.entry, stop: 0, steady: 0, call: -1, wary: 0, lit: 0, seenA: 0, why: '', mode: 'walk', led: 0 }; }
  function spawn(s, d, rec) { var q = freshSquad(d); s.squads.push(q); if (rec) rec.push({ k: 'spawn', id: q.id, n: q.n }); if (s.log) say(s, qname(q) + ' arrives.', 'corp'); return q; }
  /** Starts a turn: events that fall now, then the squads due now. */
  function startTurn(s, rec) {
    var i, j, k;
    for (j = 0; j < s.events.length; j++) {
      var e = s.events[j]; if (e.done || e.at !== s.turn) continue; e.done = true; if (rec) rec.push({ k: 'event', kind: e.kind, arg: e.arg });
      if (e.kind === 'BRIDGE') { s.fires.push({ e: e.arg, t: L.BRIDGE_SHUT, fire: false }); say(s, 'A bridge is shut for ' + L.BRIDGE_SHUT + ' turns.', 'event'); }
      if (e.kind === 'CURFEW') { s.curfew = L.CURFEW; say(s, 'Curfew: squads see twice as far for ' + L.CURFEW + ' turns.', 'event'); }
      if (e.kind === 'COLUMN') { say(s, 'A second column enters from the side.', 'event'); for (k = 0; k < L.COLUMN; k++) s.due.push({ id: s.nextId++, kind: 'PATROL', at: s.turn, entry: e.arg }); }
    }
    for (i = 0; i < s.due.length; i++) if (s.due[i].at <= s.turn) { spawn(s, s.due[i], rec); s.due.splice(i--, 1); }
    for (i = 0; i < s.cells.length; i++) { s.cells[i].acted = false; s.cells[i].order = ''; } s.played = false; s.coats = false;
  }
  /** END TURN: cells without an order lie low, the evidence burns, every squad moves in order of its id, timers run, the next turn starts. Returns what happened in order, for the page to play (null when the state has no log: bots). */
  function endTurn(s) {
    if (s.phase !== 'raid') return []; var rec = s.log ? [] : null, i; s.undo = [];
    for (i = 0; i < s.cells.length; i++) if (!s.cells[i].out && !s.cells[i].acted) lieLow(s, i);
    s.ev -= L.BURN; if (rec) rec.push({ k: 'burn', ev: L.BURN }); if (s.ev <= 0) { s.ev = 0; finish(s, 'clean'); return rec; }
    for (i = 0; i < s.squads.length; i++) if (act(s, s.squads[i], rec, false)) { finish(s, 'arrive', s.squads[i]); return rec; }
    for (i = 0; i < s.cells.length; i++) if (s.cells[i].hot && !--s.cells[i].hot) s.cells[i].trail = 0;
    for (i = s.decoys.length - 1; i >= 0; i--) if (--s.decoys[i].t <= 0) s.decoys.splice(i, 1);
    tickTimers(s); s.turn++; startTurn(s, rec); return rec;
  }
  /** What every squad will do at END TURN if no more orders are given. Exact: it is the same code on a copy. */
  function intents(s) {
    if (s.phase !== 'raid') return {}; var c = clone(s), out = {}, rec = endTurn(c);
    s.squads.forEach(function (q) { out[q.id] = { id: q.id, path: [q.n], mode: 'wait', cell: -2, catches: -1, adds: 0, arrives: false, goal: 'site', why: '' }; });
    rec.forEach(function (r) {
      var o = out[r.id]; if (!o) return;
      if (r.k === 'step') { o.path.push(r.to); o.mode = r.chase === -2 ? 'walk' : 'chase'; o.cell = r.chase; if (r.goal) o.goal = r.goal; }
      else if (r.k === 'stop') { o.mode = 'stopped'; o.why = r.why; } else if (r.k === 'watch') { o.mode = 'chase'; o.cell = r.chase; } else if (r.k === 'caught') o.catches = r.cell; else if (r.k === 'scene') o.adds += r.ev; else if (r.k === 'arrive') o.arrives = true;
    });
    return out;
  }

  // ---- route lengths (facts): how long one squad needs to the site if nobody touches it ----
  function ghostState(s) { return { map: s.map, site: s.site, close: s.close, lights: s.lights, addr: s.addr, fires: cpl(s.fires), dark: [], curfew: 0, scenes: s.scenes.length ? cpl(s.scenes) : [], ev: 0, cells: [], decoys: [], log: null, turn: s.turn }; }
  /** Walks one squad alone to the site: {turns, path, ev}. wait = turns before it appears. */
  function walk(s, q0, wait) {
    var g = ghostState(s), q = cpSquad(q0), t = 0, path = [q.n], w = wait || 0; while (w-- > 0) { t++; tickTimers(g); }
    while (t < 80) { var a = q.n, at = act(g, q, null, true); t++; if (q.n !== a) path.push(q.n); if (at) return { turns: t, path: path, ev: g.ev }; tickTimers(g); }
    return { turns: 80, path: path, ev: g.ev };
  }
  /** The route a squad on the board walks from here if nobody touches it. */
  function routeOf(s, q) { return walk(s, q, 0); }
  /** The route of a squad still to come, from its entry. */
  function routeDue(s, d) { return walk(s, freshSquad(d), 0); }

  // ---- planning ----
  function listOf(s, kind) { return kind === 'closure' ? s.close : kind === 'light' ? s.lights : s.addr; }
  function whyClose(s, e) {
    var m = MAPS[s.map], ed = m.edges[e]; if (!ed || ed.alley) return 'Only streets can be closed.'; if (s.close.indexOf(e) >= 0) return 'Already closed.';
    return '';
  }
  /** Why a trick cannot go there, or ''. where = street index for a closure, junction for the others. */
  function whyTrick(s, kind, where) {
    var m = MAPS[s.map]; if (s.phase !== 'plan') return 'Tricks are placed before the raid.'; if (listOf(s, kind).length >= L.TRICKS[kind]) return 'None of that trick left.';
    if (kind === 'closure') return whyClose(s, where);
    if (!m.nodes[where] || m.nodes[where].yard || !live(m, where)) return 'Squads never pass there.'; if (where === s.site) return 'Not on the site.'; if (s.entries.indexOf(where) >= 0) return 'Not on an entry.';
    return s.lights.indexOf(where) >= 0 || s.addr.indexOf(where) >= 0 ? 'A trick is already there.' : '';
  }
  function trick(s, kind, where) { var w = whyTrick(s, kind, where); if (w) return w; listOf(s, kind).push(where); return ''; }
  function untrick(s, kind, where) { var l = listOf(s, kind), i = l.indexOf(where); if (s.phase !== 'plan' || i < 0) return 'Nothing there.'; l.splice(i, 1); return ''; }
  /** Puts a cell on its starting junction (planning). */
  function post(s, ci, n) {
    var m = MAPS[s.map]; if (s.phase !== 'plan') return 'Only before the raid.'; if (!m.nodes[n] || !m.adj[n].length || n === s.site || s.entries.indexOf(n) >= 0) return 'A cell cannot start there.';
    if (s.cells.some(function (c) { return c.n === n; })) return 'A cell is already there.'; s.cells[ci].n = n; return '';
  }
  /** Takes or drops one of the plays (planning). */
  function pick(s, p) {
    if (s.phase !== 'plan' || !PLAYS[p]) return 'Only before the raid.'; if (s.picks.indexOf(p) >= 0) { s.picks = s.picks.filter(function (x) { return x !== p; }); return ''; }
    if (s.picks.length >= L.PICKS) return 'You already have ' + L.PICKS + ' plays.'; s.picks = s.picks.concat([p]); return '';
  }
  function start(s) { if (s.phase !== 'plan') return 'Already started.'; if (s.picks.length < L.PICKS) return 'Pick ' + L.PICKS + ' plays first.'; s.phase = 'raid'; s.plays = s.picks.slice(); s.turn = 0; startTurn(s, null); return ''; }

  // ---- orders ----
  function snap(s) { if (!s.log) return; var c = clone(s); c.log = null; c.logLen = s.log.length; s.undo.push(c); }
  /** Takes back the last order or play of this turn. */
  function undo(s) { if (s.phase !== 'raid' || !s.undo.length) return false; var o = s.undo.pop(), u = s.undo, lg = s.log.slice(0, o.logLen); for (var k in o) if (k !== 'logLen') s[k] = o[k]; s.undo = u; s.log = lg; return true; }
  function freeCell(s, i) { var c = s.cells[i]; return !c ? 'No such cell.' : s.phase !== 'raid' ? 'The raid is not running.' : c.out ? 'That cell is identified and out.' : c.acted ? 'That cell has had its order this turn.' : ''; }
  function within(m, n, k) { var o = [], h = m.hop[n]; for (var i = 0; i < m.n; i++) if (h[i] <= k) o.push(i); return o; }
  function movesOf(s, i) { var n0 = s.cells[i].n; return within(MAPS[s.map], n0, L.MOVE).filter(function (n) { return n !== n0; }); }
  function fadesOf(s, i) { return within(MAPS[s.map], s.cells[i].n, L.FADE); }
  /** A junction and the junctions one street from it. */
  function zone(m, n) { var o = [n], l = m.adj[n]; for (var i = 0; i < l.length; i++) if (!l[i].alley) o.push(l[i].to); return o; }
  var BIT = { GUNNER: 1, HACKER: 2, FIXER: 4 };
  /** What a trick is worth against a squad: in full the first time, then at half. */
  function amount(q, cls, v) { return q.wary & BIT[cls] ? Math.floor(v * L.WARY) : v; }
  /** Where a fake call can send a squad. */
  function callSpots(s, q, loud) {
    var m = MAPS[s.map], k = amount(q, 'FIXER', L.CALL[loud ? 'loud' : 'quiet']), o = []; if (k < 1) return o;
    for (var n = 0; n < m.n; n++) { if (n === q.n || n === s.site || m.nodes[n].yard || m.hop[q.n][n] > k || !live(m, n)) continue; if (field(s, n, walkMode(q)).dist[q.n] <= k) o.push(n); } return o;
  }
  /** Everything a cell can strike from where it stands: squad ids (GUNNER, FIXER), junctions (HACKER) or street indexes (SAPPER). */
  function targets(s, i, loud) {
    var c = s.cells[i], m = MAPS[s.map], reach = L.REACH[c.cls], h = m.hop[c.n];
    if (c.cls === 'GUNNER') return s.squads.filter(function (q) { return h[q.n] <= reach && s.squads.some(function (x) { return (x === q || loud && x.n === q.n) && holds(x, 'GUNNER', L.PIN[loud ? 'loud' : 'quiet']) > 0; }); }).map(function (q) { return q.id; });
    if (c.cls === 'HACKER') return within(m, c.n, reach).filter(function (n) { if (m.nodes[n].yard) return false; var z = loud ? zone(m, n) : [n]; return s.squads.some(function (q) { return z.indexOf(q.n) >= 0; }) || s.cells.some(function (x) { return x.hot && !x.out && z.indexOf(x.n) >= 0; }); });
    if (c.cls === 'SAPPER') return m.edges.filter(function (e) { return !e.alley && Math.min(h[e.a], h[e.b]) <= reach - 1 && s.used.indexOf(e.i) < 0 && !s.fires.some(function (f) { return f.e === e.i; }); }).map(function (e) { return e.i; });
    return s.squads.filter(function (q) { return h[q.n] <= reach && callSpots(s, q, loud).length; }).map(function (q) { return q.id; });
  }
  function squad(s, id) { for (var i = 0; i < s.squads.length; i++) if (s.squads[i].id === id) return s.squads[i]; return null; }
  /** Turns a stop would hold a squad: none while it is stopped, or braced (just held, not yet a step further). */
  function holds(q, cls, v) { return q.stop > 0 || q.steady ? 0 : amount(q, cls, v); }
  function stopSquad(q, cls, v) { if (q.stop > 0 || q.steady) return 0; var a = holds(q, cls, v); q.wary |= BIT[cls]; if (a > 0) { q.stop = a; q.why = cls; } return a; }
  function doMove(s, i, n) { var w = freeCell(s, i); if (w) return w; if (movesOf(s, i).indexOf(n) < 0) return 'Too far.'; snap(s); s.cells[i].n = n; s.cells[i].acted = true; s.cells[i].order = 'move'; return ''; }
  /** Whether a squad that can move has a hot cell in sight (or on its trail) right now. */
  function hunted(s, i) { var c = s.cells[i]; return !!c.hot && !c.out && s.squads.some(function (q) { return !q.stop && q.led < L.PATIENCE && (sees(s, q, c.n) || (q.kind === 'TRACER' && (c.trail & (1 << q.id)))); }); }
  function lieLow(s, i) { var c = s.cells[i]; if (c.hot && !hunted(s, i)) { c.hot = 0; c.trail = 0; say(s, cname(c) + ' lies low and goes cold.', 'cell'); } c.acted = true; c.order = 'low'; }
  /** LIE LOW: stay put. A hot cell no squad is after goes cold at once. */
  function doLow(s, i) { var w = freeCell(s, i); if (w) return w; snap(s); lieLow(s, i); return ''; }
  /** STRIKE: t = target (squad id, junction or street index), fade = the junction the cell ends on, to = where a fake call sends the squad. */
  function doStrike(s, i, t, loud, fade, to) {
    var w = freeCell(s, i), c = s.cells[i], m = MAPS[s.map], v = loud ? 'loud' : 'quiet', hit = [], at, q, ns; if (w) return w;
    if (targets(s, i, loud).indexOf(t) < 0) return 'No target there.'; if (fade === undefined || fade === null) fade = c.n; if (m.hop[c.n][fade] === undefined || m.hop[c.n][fade] > L.FADE) return 'Too far to fade.';
    if (c.cls === 'FIXER' && callSpots(s, squad(s, t), loud).indexOf(to) < 0) return 'The call does not reach that far.';
    snap(s);
    if (c.cls === 'GUNNER') { q = squad(s, t); at = q.n; s.squads.forEach(function (x) { if ((x === q || loud && x.n === at) && stopSquad(x, 'GUNNER', L.PIN[v])) hit.push(x); }); }
    else if (c.cls === 'HACKER') { at = t; ns = loud ? zone(m, t) : [t]; s.dark.push({ n: t, ns: ns, t: L.DARK[v] }); s.squads.forEach(function (x) { if (ns.indexOf(x.n) >= 0 && stopSquad(x, 'HACKER', L.DARK[v])) hit.push(x); }); }
    else if (c.cls === 'SAPPER') { at = m.hop[c.n][m.edges[t].a] <= m.hop[c.n][m.edges[t].b] ? m.edges[t].a : m.edges[t].b; s.fires = s.fires.filter(function (f) { return !f.fire; }); s.fires.push({ e: t, t: L.FIRE[v], fire: true }); s.used.push(t); }
    else { q = squad(s, t); at = q.n; s.squads.forEach(function (x) { if (x === q || loud && x.n === at && callSpots(s, x, true).indexOf(to) >= 0) hit.push(x); }); hit.forEach(function (x) { x.call = to; x.wary |= BIT.FIXER; }); }
    s.ev += L.LEAVES[v]; s.scenes.push({ n: at, ev: L.LEAVES[v], loud: !!loud });
    c.n = fade; c.hot = s.coats ? 0 : L.HOT[v]; c.trail = 0; if (c.hot) s.squads.forEach(function (x) { if (x.kind === 'TRACER' && m.hop[at][x.n] <= L.TRACE) c.trail |= 1 << x.id; }); c.acted = true; c.order = v;
    if (s.log) say(s, cname(c) + ' strikes ' + v + (hit.length ? ': ' + hit.map(qname).join(', ') : '') + '. +' + L.LEAVES[v] + ' evidence.', 'cell'); return '';
  }
  /** One short sentence for a strike: what it does and the evidence it leaves. */
  function strikeText(cls, loud) {
    var v = loud ? 'loud' : 'quiet', n = function (k) { return k + (k === 1 ? ' turn' : ' turns'); };
    return (cls === 'GUNNER' ? (loud ? 'Pins every squad on one junction for ' : 'Pins one squad for ') + n(L.PIN[v]) : cls === 'SAPPER' ? (loud ? 'A car fire closes' : 'A stalled car closes') + ' one street for ' + n(L.FIRE[v]) : cls === 'HACKER' ? (loud ? 'Blacks out a junction and its neighbors for ' : 'Blacks out one junction for ') + n(L.DARK[v]) : (loud ? 'Calls every squad on one junction up to ' : 'Calls one squad up to ') + L.CALL[v] + ' streets away') + ', leaves ' + L.LEAVES[v] + ' evidence.';
  }

  // ---- plays ----
  /** Why a play cannot be used like that, or ''. a, b: SWAP two cells; DECOY, FRESH a junction; WIPE a scene index; CLOSE a street index; RUN a cell and a junction. */
  function whyPlay(s, p, a, b) {
    if (s.phase !== 'raid') return 'The raid is not running.'; var m = MAPS[s.map], cs = s.cells; if (s.plays.indexOf(p) < 0) return 'That play is gone.'; if (s.played) return 'One play a turn.';
    if (p === 'SWAP') return !cs[a] || !cs[b] || a === b || cs[a].out || cs[b].out ? 'Pick two cells.' : '';
    if (p === 'DECOY') return !m.nodes[a] || m.nodes[a].yard || !live(m, a) || a === s.site ? 'Pick a street junction.' : '';
    if (p === 'WIPE') return !s.scenes[a] ? 'Pick a strike scene.' : '';
    if (p === 'CLOSE') return whyClose(s, a);
    if (p === 'RUN') return !cs[a] || cs[a].out || !m.nodes[b] || cs[a].n === b || m.hop[cs[a].n][b] > L.RUN ? 'Pick a cell, then a junction within ' + L.RUN + ' streets.' : '';
    if (p === 'FRESH') return !s.squads.some(function (q) { return q.n === a && q.wary; }) ? 'Pick a junction with a wary squad.' : '';
    return '';
  }
  /** Uses a play: one a turn, on top of the orders. */
  function play(s, p, a, b) {
    var w = whyPlay(s, p, a, b), cs = s.cells, i, sc; if (w) return w;
    snap(s); s.plays.splice(s.plays.indexOf(p), 1); s.played = true;
    if (p === 'SWAP') { i = cs[a].n; cs[a].n = cs[b].n; cs[b].n = i; [cs[a], cs[b]].forEach(function (c) { c.hot = 0; c.trail = 0; }); }
    if (p === 'DECOY') s.decoys.push({ n: a, t: L.DECOY });
    if (p === 'RED') s.squads.forEach(function (q) { if (!q.stop) { q.stop = L.RED; q.why = 'red'; } });
    if (p === 'WIPE') { sc = s.scenes.splice(a, 1)[0]; s.ev -= Math.min(L.WIPE, sc.ev); }
    if (p === 'COLD') s.coats = true; if (p === 'COLD') cs.forEach(function (c) { c.hot = 0; c.trail = 0; });
    if (p === 'CLOSE') s.close.push(a);
    if (p === 'RUN') cs[a].n = b;
    if (p === 'FRESH') s.squads.forEach(function (q) { if (q.n === a) q.wary = 0; });
    say(s, 'Play: ' + PLAYS[p].name + '.', 'cell'); return '';
  }
  /** The events to show: announced WARN turns ahead. */
  function warned(s) { return s.events.filter(function (e) { return !e.done && e.at - s.turn <= L.WARN; }); }
  function eventText(e) { return e.kind === 'BRIDGE' ? 'A bridge shuts for ' + L.BRIDGE_SHUT + ' turns' : e.kind === 'COLUMN' ? 'A second column enters from the side' : 'Curfew: squads see twice as far for ' + L.CURFEW + ' turns'; }

  root.SF = { LEVERS: L, CLASSES: CLASSES, KINDS: KINDS, KN: KN, PLAYS: PLAYS, PLAY_ORDER: PLAY_ORDER, MAPS: MAPS, MAP_ORDER: MAP_ORDER, BIT: BIT, newRaid: newRaid, clone: clone, field: field, quarry: quarry, sees: sees, hunted: hunted, isDark: isDark, live: live, mapOf: mapOf,
    endTurn: endTurn, intents: intents, walk: walk, routeOf: routeOf, routeDue: routeDue, freshSquad: freshSquad, whyTrick: whyTrick, whyClose: whyClose, trick: trick, untrick: untrick, post: post, pick: pick, start: start, undo: undo, freeCell: freeCell, movesOf: movesOf, fadesOf: fadesOf, zone: zone, amount: amount,
    callSpots: callSpots, targets: targets, squad: squad, doMove: doMove, doLow: doLow, doStrike: doStrike, strikeText: strikeText, whyPlay: whyPlay, play: play, warned: warned, eventText: eventText, qname: qname, cname: cname, act: act, dropCache: function () { cache.clear(); } };
  if (typeof module !== 'undefined' && module.exports) module.exports = root.SF;
})(typeof window !== 'undefined' ? window : globalThis);
