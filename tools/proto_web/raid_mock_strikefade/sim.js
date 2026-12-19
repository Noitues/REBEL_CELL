// Mock Q, Strike and Fade, round 2: the rules of a raid. Four anonymous cells hit corp squads and slip away while five files burn.
// Pure and deterministic: no DOM, no Math.random, seeded generator, ties by id. Node (require) and page (global SF) share this file.
// Every tuning number is in LEVERS.
(function (root) {
  'use strict';
  var LEVERS = {
    BURN: 5,                           // evidence that burns each turn, from the file you chose
    SIZES: [5, 8, 11, 15, 18],        // evidence in the five files, dealt out at random
    TRICKS: { closure: 3, light: 2, address: 1 }, // quiet tricks for the whole raid
    HELD: 2,                           // how many of them you keep back and place during the raid, one a turn
    FOOLS: 2,                          // squads a trick fools before it is used up
    LIGHT_STOP: 1,                     // turns a jammed light holds a squad; a squad falls for each kind of trick once a raid
    ADDRESS_REACH: 1,                  // a squad this many streets from a false address checks it first
    CLOSURE_DETOUR: 2,                 // a squad goes round the first false closure it meets if that is at most this many streets longer; it drives through any other
    MOVE: 2, FADE: 1,                  // streets a cell moves with MOVE, and after a strike
    HOT: { quiet: 3, loud: 4 },        // turns out of every squad's sight a cell needs to cool after a strike
    SIGHT: 3, CURFEW_SIGHT: 6,         // streets a squad sees along a straight line
    DRONE_NEAR: 2,                     // a drone also sees this far round corners and into alleys
    TRACE: 3,                          // a tracer this near a strike follows that cell without seeing it
    WALK: 1, CHASE: 2, RUN: 3,         // streets a squad covers in a turn: walking; chasing; running to a search or back to its route
    HUNT: true, SEARCH: true,          // off switches for the bench: squads chase hot cells, squads search burned places
    SEARCH_REACH: 1,                   // the nearest free squad comes to search a burned place from up to this many streets away
    SEARCH_FIND: 2,                    // a search finds every hot cell up to this many streets from the burned place
    PATIENCE: 4,                       // turns a squad spends chasing in a raid; then it keeps to its route (it still identifies a hot cell it walks into)
    BUNCH: 3,                          // this many squads on one junction send only half after a cell
    CAUGHT: 10,                        // evidence added to the Roster when a cell is identified
    REACH: { GUNNER: 3, SAPPER: 2, HACKER: 2, FIXER: 2 }, // how far from the cell a strike lands, streets or alleys
    LEAVES: { quiet: 1, loud: 2 },     // evidence a strike leaves
    PIN: { quiet: 1, loud: 2 }, PIN_HUNTER: 1, // GUNNER: turns pinned, and how many more for a squad on the hunt; quiet pins one squad, loud every squad on its junction
    FIRE: { quiet: 3, loud: 5 },       // SAPPER: turns the street is closed (one closed street at a time, and each street only once a raid)
    DARK: { quiet: 2, loud: 3 },       // HACKER: turns of blackout; quiet one junction, loud its neighbors too
    CALL: { quiet: 2, loud: 2 }, CALL_MAX: 2, // FIXER: how many streets away a call sends; quiet one squad, loud up to CALL_MAX squads on its junction
    GROUPS: [{ at: 0, n: 2, near: 3 }, { at: 2, n: 1, near: 5 }, { at: 4, n: 2, near: 5 }], // arrival turn and squads of each group, and how many streets from the site it appears at most
    EVENT_TURNS: [[3, 5], [6, 9]], WANT_TURNS: [5, 8], WARN: 2, // the raid's two city events and the change of the wanted file fall in these turns, announced WARN turns ahead
    BRIDGE_SHUT: 4, CURFEW: 3, COLUMN: 1, COLUMN_NEAR: 4, // turns a bridge is shut, turns of curfew, squads in a second column and how many streets from the site it appears at most
    PICKS: 3, DECOY: 2, WIPE: 4, RED: 1, BIKES: 3 // plays: how many you take, decoy turns, most evidence a clean-up removes, all-red turns, run streets
  };
  var L = LEVERS;
  var CLASSES = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];
  // The five files. cost is only for the bots; the page shows the text. A wanted file that is left costs double.
  var FILES = [
    { key: 'ROSTER', name: 'Roster', cost: 5, text: 'An operative is lost.', more: 'Two operatives are lost.' },
    { key: 'SAFEHOUSES', name: 'Safehouses', cost: 3, text: 'The next netrun starts at 75% health.', more: 'The next netrun starts at 50% health.' },
    { key: 'SUPPLIERS', name: 'Suppliers', cost: 3, text: 'The next netrun has 1 more elite.', more: 'The next netrun has 2 more elites.' },
    { key: 'KEYS', name: 'Access keys', cost: 4, text: 'HQ loses 1 integrity.', more: 'HQ loses 2 integrity.' },
    { key: 'PLANS', name: 'Plans', cost: 1, text: 'The next site has 1 more guard.', more: 'The next site has 2 more guards.' }
  ];
  var KINDS = {
    PATROL: 'Walks its route. Chases any hot cell it sees.',
    TRACER: 'Follows a cell that struck near it, seen or not, until the cell is cold.',
    DRONE: 'Flies into alleys, and sees round corners up to 2 streets.',
    TRUCK: 'Drives through false closures and car fires.',
    ANALYST: 'Finds the evidence of every burned place it enters a second time.'
  };
  var PLAYS = {
    SWAP: { name: 'Swap', text: 'Two cells trade places, and both go cold.' },
    DECOY: { name: 'Decoy', text: 'A fake hot cell stands at any junction for ' + L.DECOY + ' turns.' },
    RED: { name: 'All red', text: 'Every moving squad stops for ' + L.RED + ' turn.' },
    WIPE: { name: 'Clean up', text: 'One burned place can be used again, and up to ' + L.WIPE + ' of its evidence is gone.' },
    COLD: { name: 'New coats', text: 'No cell is hot this turn, even if it strikes.' },
    CLOSE: { name: 'Spare sign', text: 'One more false closure, now.' },
    RUN: { name: 'Bikes', text: 'One cell moves up to ' + L.BIKES + ' streets on top of its order.' },
    FRESH: { name: 'New playbook', text: 'Every squad on one junction forgets your tricks.' }
  };
  var PLAY_ORDER = Object.keys(PLAYS);

  // ---- maps: a 6 x 6 lattice with uneven blocks. hR_C joins (R,C)-(R,C+1), vR_C joins (R,C)-(R+1,C).
  // Rows and columns stay straight, so a line of sight is a straight line on the board. Yards are courtyards only alleys reach. ----
  var C = 6, R = 6;
  var MAPDEF = {
    CANAL: { name: 'Canal', river: 2, bridges: [1, 4], xs: [60, 170, 262, 390, 492, 610], ys: [50, 148, 240, 356, 452, 560],
      cut: 'h0_2 h1_0 h1_3 h2_2 h3_1 h4_3 v0_3 v1_5 v3_0 v4_2', entries: [[0, 4], [1, 4], [2, 5], [1, 5]], side: [6, 11], sites: [25, 26, 28],
      alleys: [[8, 15], [19, 26]], yards: [[7, 8, 14], [9, 10, 16], [20, 21, 27], [28, 29, 35], [24, 25, 31]], cells: [9, 22, 14, 20] },
    OLDTOWN: { name: 'Old Town', river: 1, bridges: [0, 3], xs: [56, 150, 272, 366, 498, 612], ys: [50, 136, 254, 346, 460, 560],
      cut: 'h0_1 h1_3 h2_0 h2_3 h3_1 h3_4 h4_2 v0_4 v2_2 v3_5 v4_1', entries: [[0, 3], [1, 4], [2, 5], [0, 4]], side: [6, 11], sites: [26, 27, 29],
      alleys: [[13, 20], [22, 29]], yards: [[1, 2, 8], [13, 14, 19], [15, 16, 22], [25, 26, 32], [26, 27, 33]], cells: [9, 18, 15, 20] },
    RAILYARD: { name: 'Rail Yard', river: 3, bridges: [2, 5], xs: [58, 176, 270, 372, 508, 612], ys: [50, 160, 250, 344, 462, 560],
      cut: 'h0_0 h1_2 h1_4 h2_1 h3_3 h4_1 v0_3 v1_0 v2_2 v2_4 v4_4', entries: [[0, 3], [2, 5], [1, 4], [0, 5]], side: [6, 11], sites: [25, 27, 28],
      alleys: [[8, 13], [21, 16]], yards: [[7, 8, 14], [9, 10, 15], [19, 20, 14], [27, 28, 33], [24, 25, 30]], cells: [14, 22, 15, 20] }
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
  /** A new raid in planning. The deal (squads, entries, kinds, events, files) comes from the seed and the map alone; it never reads the plan. */
  function newRaid(seed, map) {
    var key = map || MAP_ORDER[0], m = MAPS[key], g = { rng: (Math.imul(seed + 17, 2654435761) ^ (MAP_ORDER.indexOf(key) * 7919)) >>> 0 }, i, k;
    for (i = 0; i < 5; i++) rnd(g);
    var pool = ['TRACER', 'DRONE', 'TRUCK', 'ANALYST'], k1 = pool.splice(ri(g, 4), 1)[0], k2 = pool.splice(ri(g, 3), 1)[0], first = ri(g, 2), ent = m.entries[ri(g, m.entries.length)], site = m.sites[ri(g, m.sites.length)], due = [], id = 1;
    // a squad appears `near` streets from the site on the plain route from its edge of the map
    function along(n, near) { var f = field({ map: key, fires: [] }, site, 0, -1); while (f.dist[n] > near) n = nextStep(m, f, n, 0).to; return n; }
    L.GROUPS.forEach(function (gr, gi) { for (k = 0; k < gr.n; k++) { var e = ent[(first + gi + k) % 2]; due.push({ id: id++, kind: gi > 0 && k === 0 ? (gi % 2 ? k1 : k2) : 'PATROL', at: gr.at, entry: along(e, gr.near) }); } });
    if (k1 !== 'TRUCK' && ri(g, 2)) { due[1].kind = k1; due[2].kind = 'PATROL'; } // a special can come with the first pair, never the truck; one squad of each special
    var ek = ['BRIDGE', 'CURFEW'], events = [], sz = L.SIZES.slice(), size = FILES.map(function () { return sz.splice(ri(g, sz.length), 1)[0]; }), want = ri(g, FILES.length);
    L.EVENT_TURNS.forEach(function (w, j) { var kd = j ? 'COLUMN' : ek[ri(g, 2)], at = w[0] + ri(g, w[1] - w[0] + 1), x = ri(g, 2); events.push({ kind: kd, at: at, arg: kd === 'BRIDGE' ? m.bridges[x] : kd === 'COLUMN' ? along(m.side[x], L.COLUMN_NEAR) : 0, done: false }); });
    events.push({ kind: 'WANT', at: L.WANT_TURNS[0] + ri(g, L.WANT_TURNS[1] - L.WANT_TURNS[0] + 1), arg: (want + 1 + ri(g, FILES.length - 1)) % FILES.length, done: false });
    return { seed: seed, map: key, site: site, entries: due.map(function (d) { return d.entry; }).filter(function (n, j, a) { return a.indexOf(n) === j; }), phase: 'plan', turn: 0, left: size.slice(), size: size, order: FILES.map(function (f, j) { return j; }), want: want, played: false, tricked: false, coats: false,
      cells: CLASSES.map(function (c, j) { return { cls: c, n: m.cells[j], hot: 0, out: false, acted: false, trail: 0, known: 0, order: '' }; }),
      hand: cp(L.TRICKS), uses: {}, close: [], lights: [], addr: [], fires: [], used: [], dark: [], curfew: 0, burnt: [], struck: [], decoys: [], squads: [], due: due, nextId: id, events: events, plays: [], picks: [], result: null, undo: [], log: [] };
  }
  function cp(a) { var o = {}; for (var k in a) o[k] = a[k]; return o; }
  function cpl(a) { var o = new Array(a.length); for (var i = 0; i < a.length; i++) o[i] = cp(a[i]); return o; }
  function cpSquad(q) { return { id: q.id, kind: q.kind, n: q.n, stop: q.stop, call: q.call, wary: q.wary, lit: q.lit, seenA: q.seenA, why: q.why, mode: q.mode, led: q.led, search: q.search, back: q.back, sign: q.sign }; }
  /** A copy with an empty log and no undo. */
  function clone(s) {
    var q = new Array(s.squads.length), c = new Array(s.cells.length), i; for (i = 0; i < q.length; i++) q[i] = cpSquad(s.squads[i]);
    for (i = 0; i < c.length; i++) { var x = s.cells[i]; c[i] = { cls: x.cls, n: x.n, hot: x.hot, out: x.out, acted: x.acted, trail: x.trail, known: x.known, order: x.order }; }
    return { seed: s.seed, map: s.map, site: s.site, entries: s.entries, phase: s.phase, turn: s.turn, left: s.left.slice(), size: s.size, order: s.order, want: s.want, played: s.played, tricked: s.tricked, coats: s.coats, cells: c, hand: { closure: s.hand.closure, light: s.hand.light, address: s.hand.address }, uses: cp(s.uses), close: s.close.slice(), lights: s.lights.slice(), addr: s.addr.slice(), fires: cpl(s.fires), used: s.used.slice(), dark: cpl(s.dark), curfew: s.curfew, burnt: cpl(s.burnt), struck: s.struck.slice(),
      decoys: cpl(s.decoys), squads: q, due: s.due.slice(), nextId: s.nextId, events: cpl(s.events), plays: s.plays.slice(), picks: s.picks, result: s.result, undo: [], log: [] };
  }
  function say(s, text, kind) { if (s.log) s.log.push({ turn: s.turn + 1, text: text, kind: kind || '' }); }
  function cname(c) { return c.cls.charAt(0) + c.cls.slice(1).toLowerCase(); }
  var KN = { PATROL: 'Patrol', TRACER: 'Tracer', DRONE: 'Drone', TRUCK: 'Riot truck', ANALYST: 'Analyst' };
  function qname(q) { return KN[q.kind] + ' ' + q.id; }
  function plural(n, w) { return n + ' ' + w + (n === 1 ? '' : 's'); }

  // ---- files ----
  /** All evidence not burned yet. */
  function total(s) { var l = s.left; return l[0] + l[1] + l[2] + l[3] + l[4]; }
  /** The file that burns now: the first in your order with anything left. */
  function burning(s) { for (var i = 0; i < s.order.length; i++) if (s.left[s.order[i]] > 0) return s.order[i]; return s.order[0]; }
  /** Burns `n` evidence: the chosen file first; what is over goes on to the next in your order. */
  function burn(s, n) { for (var i = 0; i < s.order.length && n > 0; i++) { var f = s.order[i], k = Math.min(n, s.left[f]); s.left[f] -= k; n -= k; } }
  /** Chooses the file that burns now. */
  function choose(s, f) { if (s.phase === 'done') return 'The raid is over.'; if (!FILES[f]) return 'No such file.'; if (!s.left[f]) return 'That file is already burned.'; if (s.phase === 'raid') snap(s); s.order = [f].concat(s.order.filter(function (x) { return x !== f; })); return ''; }
  /** What the files that are left cost: [{file, left, wanted, text}]. */
  function penalties(s) { var o = []; s.left.forEach(function (v, f) { if (v > 0) o.push({ file: f, left: v, wanted: s.want === f, text: s.want === f ? FILES[f].more : FILES[f].text }); }); return o; }

  // ---- corp navigation ----
  var cache = new Map();
  /** Turns from every junction to a target. mode: 0 walking, 1 truck, 2 running on foot (ignores closures), 3 running drone (alleys too). A blocked street costs its wait. sign: the false closure this squad goes round, or -1. */
  function field(s, target, mode, sign) {
    var m = MAPS[s.map], key = s.map + target + '|' + mode + '|' + (mode === 0 && sign >= 0 ? sign : '') + '|', i, f;
    for (i = 0; i < s.fires.length; i++) { f = s.fires[i]; if (f.fire && mode === 1) continue; key += f.e + ':' + f.t + ','; }
    var hit = cache.get(key); if (hit) return hit;
    var cost = new Array(m.edges.length), dist = new Array(m.n), done = new Array(m.n), ty = m.nodes[target].yard;
    for (i = 0; i < cost.length; i++) cost[i] = 1;
    if (mode === 0 && sign >= 0) cost[sign] = 1.5 + L.CLOSURE_DETOUR;
    for (i = 0; i < s.fires.length; i++) { f = s.fires[i]; if (f.fire && mode === 1) continue; cost[f.e] += f.t; }
    for (i = 0; i < m.n; i++) { dist[i] = 999; done[i] = false; } dist[target] = 0;
    for (;;) {
      var u = -1, b = 999; for (i = 0; i < m.n; i++) if (!done[i] && dist[i] < b) { b = dist[i]; u = i; } if (u < 0) break; done[u] = true;
      var l = m.adj[u]; for (i = 0; i < l.length; i++) { var a = l[i]; if (a.alley && mode !== 3 && !m.nodes[a.to].yard && !(ty && u === target)) continue; var nd = b + cost[a.e]; if (nd < dist[a.to]) dist[a.to] = nd; }
    }
    var out = { dist: dist, cost: cost, yard: ty ? target : -1 }; if (cache.size > 60000) cache.clear(); cache.set(key, out); return out;
  }
  /** The next street from a junction on a field, ties by junction id. On foot an alley is only a way out of a courtyard, or into the one the squad is after. */
  function nextStep(m, fd, n, mode) {
    var l = m.adj[n], best = null, bd = 999;
    for (var i = 0; i < l.length; i++) { var a = l[i]; if (a.alley && mode !== 3 && !m.nodes[n].yard && a.to !== fd.yard) continue; var d = fd.dist[a.to] + fd.cost[a.e]; if (d < bd) { bd = d; best = a; } }
    return bd > fd.dist[n] ? null : best;
  }
  function blockedBy(s, e, q) { for (var i = 0; i < s.fires.length; i++) if (s.fires[i].e === e && !(s.fires[i].fire && q.kind === 'TRUCK')) return s.fires[i]; return null; }
  function walkMode(q) { return q.kind === 'TRUCK' ? 1 : 0; }
  /** The field a squad walks by to a target. */
  function walkField(s, q, target) { return field(s, target, walkMode(q), q.sign); }
  function runMode(q) { return q.kind === 'DRONE' ? 3 : 2; }
  /** Where a squad heads when it is not on the hunt: a fake call, then a false address near it, then the site. */
  function goalOf(s, q) {
    if (q.call >= 0) return q.call;
    if (!q.seenA) for (var i = 0; i < s.addr.length; i++) if (s.addr[i] !== q.n && walkField(s, q, s.addr[i]).dist[q.n] <= L.ADDRESS_REACH) return s.addr[i];
    return s.site;
  }

  // ---- sight ----
  function isDark(s, n) { for (var i = 0; i < s.dark.length; i++) if (s.dark[i].ns.indexOf(n) >= 0) return true; return false; }
  /** Whether a junction is dark for a squad: one that knew the trick when the lights went out brought lamps. */
  function darkFor(s, q, n) { for (var i = 0; i < s.dark.length; i++) if (!(s.dark[i].lamps & (1 << q.id)) && s.dark[i].ns.indexOf(n) >= 0) return true; return false; }
  function smoke(s, e) { for (var i = 0; i < s.fires.length; i++) if (s.fires[i].e === e && s.fires[i].fire) return true; return false; }
  /** Whether a squad sees a junction: along a straight line of streets, not through smoke or the dark. */
  function sees(s, q, n) {
    var m = MAPS[s.map], i, j, rays = m.rays[q.n], far = s.curfew > 0 ? L.CURFEW_SIGHT : L.SIGHT;
    if (darkFor(s, q, q.n) || darkFor(s, q, n)) return false; if (q.n === n) return true;
    if (q.kind === 'DRONE' && m.hop[q.n][n] <= L.DRONE_NEAR) return true;
    for (i = 0; i < rays.length; i++) for (j = 0; j < rays[i].length && j < far; j++) { if (smoke(s, rays[i][j].e)) break; if (rays[i][j].n === n) return true; if (darkFor(s, q, rays[i][j].n)) break; }
    return false;
  }
  /** Whether a squad knows where a cell is: it sees it, it saw it go into its courtyard, or it is a tracer on its trail. */
  function knows(s, q, c) { return !!((c.known | c.trail) & (1 << q.id)) || sees(s, q, c.n); }
  /** The hot cell (or decoy) a squad goes after: the nearest one it knows of, ties by cell order. */
  function quarry(s, q) {
    if (!L.HUNT || q.stop > 0 || q.led >= L.PATIENCE) return null;
    var mode = runMode(q), best = null, bd = 998, i, c, d;
    for (i = 0; i < s.cells.length; i++) {
      c = s.cells[i]; if (c.out || !c.hot || !knows(s, q, c)) continue;
      d = field(s, c.n, mode).dist[q.n]; if (d < bd) { bd = d; best = { cell: i, n: c.n }; }
    }
    for (i = 0; i < s.decoys.length; i++) if (s.decoys[i].n !== q.n && sees(s, q, s.decoys[i].n)) { d = field(s, s.decoys[i].n, mode).dist[q.n]; if (d < bd) { bd = d; best = { cell: -1, n: s.decoys[i].n }; } }
    return best;
  }
  /** The squads of a big bunch that stay on their route: BUNCH or more on one junction send only half, lowest numbers first. Returns their ids. */
  function keepers(s) {
    var o = [], i, j, seen = {};
    for (i = 0; i < s.squads.length; i++) {
      var n = s.squads[i].n, l = []; if (seen[n]) continue; seen[n] = 1; for (j = i; j < s.squads.length; j++) if (s.squads[j].n === n && !s.squads[j].stop) l.push(s.squads[j]);
      if (l.length < L.BUNCH) continue; var go = Math.floor(l.length / 2); for (j = 0; j < l.length; j++) if (quarry(s, l[j]) && --go < 0) o.push(l[j].id);
    } return o;
  }
  /** A hot cell that cannot cool is hunted: it cannot strike, it has to run or hide. */
  function hunted(s, i) { var c = s.cells[i]; return !!c.hot && !c.out && exposed(s, c); }
  function isBurnt(s, n) { for (var i = 0; i < s.burnt.length; i++) if (s.burnt[i].n === n) return true; return false; }
  /** Whether a hot cell cannot cool where it is: a squad that can still hunt knows where it is or stands beside it (the dark covers it), or the place is burned. */
  function exposed(s, c) {
    var m = MAPS[s.map], i, q; if (isBurnt(s, c.n)) return true; if (!L.HUNT) return false;
    for (i = 0; i < s.squads.length; i++) { q = s.squads[i]; if (q.stop || q.led >= L.PATIENCE) continue; if (knows(s, q, c) || m.hop[q.n][c.n] <= 1 && !darkFor(s, q, c.n)) return true; }
    return false;
  }

  // ---- the corp's turn ----
  function finish(s, kind, q) {
    var pen = penalties(s); s.phase = 'done';
    s.result = { kind: kind, left: total(s), turns: s.turn + 1, penalties: pen, caught: s.cells.filter(function (c) { return c.out; }).length };
    say(s, kind === 'clean' ? 'All five files are burned. The cells vanish.' : qname(q) + ' reaches the site. It finds: ' + pen.map(function (p) { return FILES[p.file].name; }).join(', ') + '.', kind === 'clean' ? 'good' : 'bad');
  }
  /** A squad arrives on a junction. */
  function enter(s, q, n, rec) {
    q.n = n; var i, v = 0;
    if (q.kind === 'ANALYST') {
      for (i = 0; i < s.burnt.length; i++) if (s.burnt[i].n === n && s.burnt[i].ev) { v += s.burnt[i].ev; s.burnt[i].ev = 0; }
      if (v) { s.left[burning(s)] += v; if (rec) rec.push({ k: 'scene', id: q.id, n: n, ev: v, left: s.left.slice() }); say(s, qname(q) + ' studies what you left there: +' + v + ' evidence.', 'bad'); }
    }
    identify(s, q, rec);
    if (q.call === n) q.call = -1;
    if (!q.seenA && s.addr.indexOf(n) >= 0) { q.seenA = 1; wear(s, 'address', n, rec); }
    if (n === s.site) { if (rec) rec.push({ k: 'arrive', id: q.id, n: n }); return true; }
    return false;
  }
  /** A moving squad identifies every hot cell on its junction, unless the junction is dark. */
  function identify(s, q, rec) {
    for (var i = 0; i < s.cells.length; i++) {
      var c = s.cells[i], n = q.n; if (c.out || !c.hot || c.n !== n || darkFor(s, q, n)) continue;
      c.out = true; c.hot = 0; s.left[0] += L.CAUGHT; if (rec) rec.push({ k: 'caught', id: q.id, cell: i, n: n, ev: L.CAUGHT, left: s.left.slice() }); say(s, qname(q) + ' identifies the ' + cname(c) + ': +' + L.CAUGHT + ' evidence in the Roster.', 'bad');
    }
  }
  /** A trick has fooled one more squad; after FOOLS squads it is used up. */
  function wear(s, kind, at, rec) { if (--s.uses[kind + at] > 0) return; var l = listOf(s, kind); l.splice(l.indexOf(at), 1); if (rec) rec.push({ k: 'worn', kind: kind, at: at }); if (s.log) say(s, TN[kind] + ' is used up.', 'event'); }
  function light(s, q, rec) {
    if (q.lit || s.lights.indexOf(q.n) < 0) return;
    q.lit = 1; wear(s, 'light', q.n, rec); if (q.stop < L.LIGHT_STOP) { q.stop = L.LIGHT_STOP; q.why = 'light'; } if (rec) rec.push({ k: 'light', id: q.id, n: q.n });
  }
  /** Remembers how far from the site a squad was when it left its route: afterwards it runs until it is that near again. */
  function leaves(s, q) { if (q.back < 0) q.back = walkField(s, q, s.site).dist[q.n]; }
  /** One squad's turn. Returns true when it stands on the site. ghost: a walk with no cells in it (route lengths). keep: it stays on its route while others of its bunch chase. */
  function act(s, q, rec, ghost, keep) {
    var m = MAPS[s.map], mode = runMode(q), k, st, from, fd;
    if (q.stop > 0) { q.stop--; q.mode = 'stopped'; if (rec) rec.push({ k: 'stop', id: q.id, n: q.n, why: q.why }); return false; }
    var t = ghost || keep ? null : quarry(s, q);
    if (t) {
      var moved = false; fd = field(s, t.n, mode); leaves(s, q);
      q.mode = 'chase'; q.call = -1; q.search = -1; q.led++; if (s.log) say(s, qname(q) + ' chases ' + (t.cell >= 0 ? 'the ' + cname(s.cells[t.cell]) : 'a decoy') + '.', 'chase');
      if (q.n === t.n) { identify(s, q, rec); return false; }
      for (k = 0; k < L.CHASE && q.n !== t.n; k++) {
        st = nextStep(m, fd, q.n, mode); if (!st || blockedBy(s, st.e, q)) break;
        from = q.n; moved = true; if (rec) rec.push({ k: 'step', id: q.id, from: from, to: st.to, chase: t.cell });
        if (enter(s, q, st.to, rec)) return true; if (t.cell >= 0 && s.cells[t.cell].out) break;
      }
      if (!moved && rec) rec.push({ k: 'watch', id: q.id, n: q.n, chase: t.cell });
      return false;
    }
    if (q.search >= 0) {
      q.mode = 'search'; leaves(s, q); fd = field(s, q.search, mode);
      for (k = 0; k < L.RUN && q.n !== q.search; k++) {
        st = nextStep(m, fd, q.n, mode); if (!st || blockedBy(s, st.e, q)) break;
        from = q.n; if (rec) rec.push({ k: 'step', id: q.id, from: from, to: st.to, chase: -2, goal: 'search' }); if (enter(s, q, st.to, rec)) return true;
      }
      if (q.n === q.search) { q.search = -1; if (!ghost) for (k = 0; k < s.cells.length; k++) if (s.cells[k].hot && m.hop[q.n][s.cells[k].n] <= L.SEARCH_FIND && !darkFor(s, q, s.cells[k].n)) s.cells[k].known |= 1 << q.id; if (rec) rec.push({ k: 'search', id: q.id, n: q.n }); if (s.log) say(s, qname(q) + ' searches a burned place.', 'chase'); }
      return false;
    }
    var md = walkMode(q), site = walkField(s, q, s.site); q.mode = 'walk'; if (q.call < 0 && site.dist[q.n] <= q.back) q.back = -1; var run = q.back >= 0 && q.call < 0 ? L.RUN : L.WALK;
    for (k = 0; k < run; k++) {
      var goal = goalOf(s, q); st = nextStep(m, walkField(s, q, goal), q.n, md); if (!st) return false;
      if (!md && q.sign < 0 && s.close.indexOf(st.e) >= 0) { var e0 = st.e; q.sign = e0; st = nextStep(m, walkField(s, q, goal), q.n, md); if (st.e === e0) q.sign = -1; else { wear(s, 'closure', e0, rec); site = walkField(s, q, s.site); } }
      if (blockedBy(s, st.e, q)) { q.mode = 'wait'; if (rec) rec.push({ k: 'wait', id: q.id, n: q.n, e: st.e }); return false; }
      from = q.n; if (rec) rec.push({ k: 'step', id: q.id, from: from, to: st.to, chase: -2, goal: goal === s.site ? 'site' : q.call >= 0 ? 'call' : 'address' });
      if (enter(s, q, st.to, rec)) return true; light(s, q, rec); if (q.stop) return false; if (q.call < 0 && site.dist[q.n] <= q.back) q.back = -1;
    }
    return false;
  }
  function tickTimers(s) {
    var i; for (i = s.fires.length - 1; i >= 0; i--) if (--s.fires[i].t <= 0) s.fires.splice(i, 1);
    for (i = s.dark.length - 1; i >= 0; i--) if (--s.dark[i].t <= 0) s.dark.splice(i, 1); if (s.curfew) s.curfew--;
  }
  function freshSquad(d) { return { id: d.id, kind: d.kind, n: d.entry, stop: 0, call: -1, wary: 0, lit: 0, seenA: 0, why: '', mode: 'walk', led: 0, search: -1, back: -1, sign: -1 }; }
  function spawn(s, d, rec) { var q = freshSquad(d); s.squads.push(q); if (rec) rec.push({ k: 'spawn', id: q.id, n: q.n }); if (s.log) say(s, qname(q) + ' arrives.', 'corp'); return q; }
  /** Starts a turn: events that fall now, then the squads due now. */
  function startTurn(s, rec) {
    var i, j, k;
    for (j = 0; j < s.events.length; j++) {
      var e = s.events[j]; if (e.done || e.at !== s.turn) continue; e.done = true; if (rec) rec.push({ k: 'event', kind: e.kind, arg: e.arg });
      if (e.kind === 'BRIDGE') { s.fires.push({ e: e.arg, t: L.BRIDGE_SHUT, fire: false }); say(s, 'A bridge is shut for ' + L.BRIDGE_SHUT + ' turns.', 'event'); }
      if (e.kind === 'CURFEW') { s.curfew = L.CURFEW; say(s, 'Curfew: squads see twice as far for ' + L.CURFEW + ' turns.', 'event'); }
      if (e.kind === 'WANT') { s.want = e.arg; say(s, 'The corp now wants your ' + FILES[e.arg].name + '.', 'event'); }
      if (e.kind === 'COLUMN') { say(s, 'A second column enters from the side.', 'event'); for (k = 0; k < L.COLUMN; k++) s.due.push({ id: s.nextId++, kind: 'PATROL', at: s.turn, entry: e.arg }); }
    }
    for (i = 0; i < s.due.length; i++) if (s.due[i].at <= s.turn) { spawn(s, s.due[i], rec); s.due.splice(i--, 1); }
    for (i = 0; i < s.cells.length; i++) { s.cells[i].acted = false; s.cells[i].order = ''; } s.played = s.tricked = s.coats = false;
  }
  /** Every place struck from this turn is searched by the nearest squad that is free: not held, not called, not after a cell, not searching already. */
  function sendSearches(s, stay) {
    for (var j = 0; j < s.struck.length && L.SEARCH; j++) {
      var best = null, bd = L.SEARCH_REACH + 1;
      for (var i = 0; i < s.squads.length; i++) { var q = s.squads[i]; if (q.stop || q.call >= 0 || q.search >= 0 || stay.indexOf(q.id) < 0 && quarry(s, q)) continue; var d = field(s, s.struck[j], runMode(q)).dist[q.n]; if (d < bd) { bd = d; best = q; } }
      if (best) best.search = s.struck[j];
    } s.struck = [];
  }
  /** END TURN: cells without an order lie low, the file burns, every squad moves in order of its id, cells out of sight cool, timers run, the next turn starts. Returns what happened in order, for the page to play (null when the state has no log: bots). show = only to show the next moves: the squads after the first to arrive move too. */
  function endTurn(s, show) {
    if (s.phase !== 'raid') return []; var rec = s.log || show ? [] : null, i, c; s.undo = [];
    for (i = 0; i < s.cells.length; i++) if (!s.cells[i].out && !s.cells[i].acted) lieLow(s, i);
    burn(s, L.BURN); if (rec) rec.push({ k: 'burn', ev: L.BURN, left: s.left.slice() }); if (total(s) <= 0) { finish(s, 'clean'); return rec; }
    var stay = keepers(s); sendSearches(s, stay);
    for (i = 0; i < s.squads.length; i++) if (act(s, s.squads[i], rec, false, stay.indexOf(s.squads[i].id) >= 0)) { if (!show) { finish(s, 'arrive', s.squads[i]); return rec; } }
    for (i = 0; i < s.cells.length; i++) { c = s.cells[i]; if (c.hot && !c.out && !exposed(s, c) && !--c.hot) c.trail = 0; }
    for (i = s.decoys.length - 1; i >= 0; i--) if (--s.decoys[i].t <= 0) s.decoys.splice(i, 1);
    tickTimers(s); s.turn++; startTurn(s, rec); return rec;
  }
  /** What every squad will do at END TURN if no more orders are given, and turns: how many it needs to the site, with this turn's chase, search or call counted. Exact: it is the same code on a copy. */
  function intents(s) {
    if (s.phase !== 'raid') return {}; var c = clone(s), out = {}, rec = endTurn(c, true), pr = project(c);
    s.squads.forEach(function (q) { var w = pr[q.id]; out[q.id] = { id: q.id, path: [q.n], mode: 'wait', cell: -2, catches: -1, adds: 0, arrives: false, goal: 'site', why: '', turns: 1 + w.turns, route: w.path, finds: q.kind === 'ANALYST' ? w.ev : 0 }; });
    rec.forEach(function (r) {
      var o = out[r.id]; if (!o) return;
      if (r.k === 'step') { o.path.push(r.to); o.mode = r.goal === 'search' ? 'search' : r.chase === -2 ? 'walk' : 'chase'; o.cell = r.chase; if (r.goal) o.goal = r.goal; } else if (r.k === 'search') o.mode = o.goal = 'search';
      else if (r.k === 'stop') { o.mode = 'stopped'; o.why = r.why; } else if (r.k === 'watch') { o.mode = 'chase'; o.cell = r.chase; } else if (r.k === 'caught') o.catches = r.cell; else if (r.k === 'scene') { o.adds += r.ev; o.finds += r.ev; } else if (r.k === 'arrive') o.arrives = true;
    });
    return out;
  }

  // ---- route lengths (facts): how long one squad needs to the site if nobody touches it ----
  function ghostState(s) { return { map: s.map, site: s.site, close: s.close.slice(), lights: s.lights.slice(), addr: s.addr.slice(), uses: cp(s.uses), fires: cpl(s.fires), dark: [], curfew: 0, burnt: s.burnt.length ? cpl(s.burnt) : [], left: [1, 0, 0, 0, 0], order: [0], cells: [], decoys: [], log: null, turn: s.turn }; }
  /** Walks squads to the site together, through the call or search each is on, wearing the tricks down as they go; wait(q) = turns before it appears. {id: {turns, path, ev}}, ev = evidence an analyst has added by then. */
  function walks(s, list, wait) {
    var g = ghostState(s), o = {}, l = list.map(function (q) { var w = wait ? wait(q) : 0; o[q.id] = { turns: q.n === s.site ? 0 : 80, path: [q.n], ev: 0 }; return { q: cpSquad(q), w: w }; }).filter(function (x) { return x.q.n !== s.site; });
    for (var t = 1; l.length && t < 80; t++) {
      for (var i = 0; i < l.length; i++) { var x = l[i], p = o[x.q.id].path; if (x.w-- > 0) continue; var at = act(g, x.q, null, true, false); if (x.q.n !== p[p.length - 1]) p.push(x.q.n); if (at) { o[x.q.id].turns = t; o[x.q.id].ev = g.left[0] - 1; l.splice(i--, 1); } }
      tickTimers(g);
    } return o;
  }
  /** One squad alone. */
  function walk(s, q) { return walks(s, [q])[q.id]; }
  /** Every squad on the board and to come (extra = more of them), if nobody touches them again. */
  function project(s, extra) { var due = extra ? s.due.concat(extra) : s.due; return walks(s, s.squads.concat(due.map(freshSquad)), function (q) { for (var i = 0; i < due.length; i++) if (due[i].id === q.id) return due[i].at - s.turn; return 0; }); }

  // ---- tricks: most of them before the raid, the rest one a turn during it ----
  var TN = { closure: 'A false closure', light: 'A jammed light', address: 'A false address' };
  function listOf(s, kind) { return kind === 'closure' ? s.close : kind === 'light' ? s.lights : s.addr; }
  function handLeft(s) { return s.hand.closure + s.hand.light + s.hand.address; }
  function whyClose(s, e) {
    var m = MAPS[s.map], ed = m.edges[e]; if (!ed || ed.alley) return 'Only streets can be closed.'; if (s.close.indexOf(e) >= 0) return 'Already closed.';
    return '';
  }
  /** Why a trick cannot go there, or ''. where = street index for a closure, junction for the others. */
  function whyTrick(s, kind, where) {
    var m = MAPS[s.map]; if (s.phase === 'done') return 'The raid is over.'; if (!s.hand[kind]) return 'None of that trick left.';
    if (s.phase === 'plan' && handLeft(s) <= L.HELD) return 'Keep ' + L.HELD + ' tricks for the raid.'; if (s.tricked) return 'One trick a turn.';
    if (kind === 'closure') return whyClose(s, where);
    if (!m.nodes[where] || m.nodes[where].yard || !live(m, where)) return 'Squads never pass there.'; if (where === s.site) return 'Not on the site.'; if (s.phase === 'plan' && s.entries.indexOf(where) >= 0) return 'Not on an entry.';
    return s.lights.indexOf(where) >= 0 || s.addr.indexOf(where) >= 0 ? 'A trick is already there.' : '';
  }
  function trick(s, kind, where) { var w = whyTrick(s, kind, where); if (w) return w; if (s.phase === 'raid') { snap(s); s.tricked = true; say(s, TN[kind] + ' is set.', 'cell'); } s.hand[kind]--; s.uses[kind + where] = L.FOOLS; listOf(s, kind).push(where); return ''; }
  function untrick(s, kind, where) { var l = listOf(s, kind), i = l.indexOf(where); if (s.phase !== 'plan' || i < 0) return 'Nothing there.'; l.splice(i, 1); s.hand[kind]++; return ''; }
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
  /** Why the raid cannot start yet, or ''. */
  function whyStart(s) { return s.phase !== 'plan' ? 'Already started.' : handLeft(s) > L.HELD ? 'Place ' + plural(handLeft(s) - L.HELD, 'more trick') + ' first.' : s.picks.length < L.PICKS ? 'Pick ' + L.PICKS + ' plays first.' : ''; }
  function start(s) { var w = whyStart(s); if (w) return w; s.phase = 'raid'; s.plays = s.picks.slice(); s.turn = 0; startTurn(s, null); return ''; }

  // ---- orders ----
  function snap(s) { if (!s.log) return; var c = clone(s); c.log = null; c.logLen = s.log.length; s.undo.push(c); }
  /** Takes back the last order, trick, play or choice of file of this turn. */
  function undo(s) { if (s.phase !== 'raid' || !s.undo.length) return false; var o = s.undo.pop(), u = s.undo, lg = s.log.slice(0, o.logLen); for (var k in o) if (k !== 'logLen') s[k] = o[k]; s.undo = u; s.log = lg; return true; }
  function freeCell(s, i) { var c = s.cells[i]; return !c ? 'No such cell.' : s.phase !== 'raid' ? 'The raid is not running.' : c.out ? 'That cell is identified and out.' : c.acted ? 'That cell has had its order this turn.' : ''; }
  function within(m, n, k) { var o = [], h = m.hop[n]; for (var i = 0; i < m.n; i++) if (h[i] <= k) o.push(i); return o; }
  var legs = new Map();
  /** Streets and alleys from a junction to every other, on foot: a closed street is closed to your cells too. */
  function footDist(s, n0) {
    var m = MAPS[s.map], shut = s.close.slice(), i; for (i = 0; i < s.fires.length; i++) shut.push(s.fires[i].e); if (!shut.length) return m.hop[n0];
    var key = s.map + n0 + '|' + shut.join(','), hit = legs.get(key); if (hit) return hit;
    var dist = [], qu = [n0]; for (i = 0; i < m.n; i++) dist.push(99); dist[n0] = 0;
    while (qu.length) { var u = qu.shift(), l = m.adj[u]; for (i = 0; i < l.length; i++) if (dist[l[i].to] > dist[u] + 1 && shut.indexOf(l[i].e) < 0) { dist[l[i].to] = dist[u] + 1; qu.push(l[i].to); } }
    if (legs.size > 60000) legs.clear(); legs.set(key, dist); return dist;
  }
  /** Where a cell can go in k streets: not where it is, and never to a burned place. */
  function goesTo(s, i, k) { var n0 = s.cells[i].n, h = footDist(s, n0), o = []; for (var n = 0; n < h.length; n++) if (n !== n0 && h[n] <= k && !isBurnt(s, n)) o.push(n); return o; }
  function movesOf(s, i) { return goesTo(s, i, L.MOVE); }
  function fadesOf(s, i) { return goesTo(s, i, L.FADE); }
  /** Moves a cell up to k streets. Into a courtyard it takes the way in that the fewest squads see; those squads know it is there. */
  function place(s, c, to, k) {
    var m = MAPS[s.map], h = footDist(s, c.n), best = 0, bn = 99, i, j, a, b, n; c.known = 0;
    if (m.nodes[to].yard) {
      for (i = 0; i < m.adj[to].length; i++) { a = m.adj[to][i].to; b = n = 0; if (h[a] > k - 1) continue; for (j = 0; j < s.squads.length; j++) if (!s.squads[j].stop && sees(s, s.squads[j], a)) { b |= 1 << s.squads[j].id; n++; } if (n < bn) { bn = n; best = b; } }
      c.known = best;
    }
    c.n = to;
  }
  /** A junction and the junctions one street from it. */
  function zone(m, n) { var o = [n], l = m.adj[n]; for (var i = 0; i < l.length; i++) if (!l[i].alley) o.push(l[i].to); return o; }
  var BIT = { GUNNER: 1, HACKER: 2, FIXER: 4 };
  /** Whether a squad is on the hunt right now: after a cell it knows of, or on its way to search. */
  function hunting(s, q) { return q.search >= 0 || !!quarry(s, q); }
  /** A squad that is pinned or left in the dark loses every cell it was after. */
  function forget(s, q) { for (var i = 0; i < s.cells.length; i++) { s.cells[i].known &= ~(1 << q.id); s.cells[i].trail &= ~(1 << q.id); } q.search = -1; }
  /** Turns a GUNNER would pin a squad: none if it is held already or knows the trick. */
  function pinFor(s, q, loud) { return q.stop > 0 || q.wary & BIT.GUNNER ? 0 : L.PIN[loud ? 'loud' : 'quiet'] + (hunting(s, q) ? L.PIN_HUNTER : 0); }
  /** Where a fake call can send a squad; nowhere if it knows the trick. */
  function callSpots(s, q, loud) {
    var m = MAPS[s.map], k = L.CALL[loud ? 'loud' : 'quiet'], o = []; if (q.wary & BIT.FIXER) return o;
    for (var n = 0; n < m.n; n++) { if (n === q.n || n === s.site || m.nodes[n].yard || m.hop[q.n][n] > k || !live(m, n)) continue; if (walkField(s, q, n).dist[q.n] <= k) o.push(n); } return o;
  }
  /** The squads a call reaches: the target, and for a loud one the others on its junction that fall for it, up to CALL_MAX. */
  function callHits(s, q, loud, to) { return !loud ? [q] : [q].concat(s.squads.filter(function (x) { return x !== q && x.n === q.n && callSpots(s, x, true).indexOf(to) >= 0; })).slice(0, L.CALL_MAX); }
  /** Everything a cell can strike from where it stands: squad ids (GUNNER, FIXER), junctions (HACKER) or street indexes (SAPPER). Nothing from a burned place, or with nowhere to fade to. */
  function targets(s, i, loud) {
    var c = s.cells[i], m = MAPS[s.map], reach = L.REACH[c.cls], h = m.hop[c.n]; if (isBurnt(s, c.n) || !fadesOf(s, i).length || hunted(s, i)) return [];
    if (c.cls === 'GUNNER') return s.squads.filter(function (q) { return h[q.n] <= reach && s.squads.some(function (x) { return (x === q || loud && x.n === q.n) && pinFor(s, x, loud) > 0; }); }).map(function (q) { return q.id; });
    if (c.cls === 'HACKER') return within(m, c.n, reach).filter(function (n) { return !m.nodes[n].yard && live(m, n); });
    if (c.cls === 'SAPPER') return m.edges.filter(function (e) { return !e.alley && Math.min(h[e.a], h[e.b]) <= reach - 1 && s.used.indexOf(e.i) < 0 && !s.fires.some(function (f) { return f.e === e.i; }); }).map(function (e) { return e.i; });
    return s.squads.filter(function (q) { return h[q.n] <= reach && callSpots(s, q, loud).length; }).map(function (q) { return q.id; });
  }
  function squad(s, id) { for (var i = 0; i < s.squads.length; i++) if (s.squads[i].id === id) return s.squads[i]; return null; }
  function doMove(s, i, n) { var w = freeCell(s, i); if (w) return w; if (movesOf(s, i).indexOf(n) < 0) return isBurnt(s, n) ? 'That place is burned.' : 'Too far.'; snap(s); place(s, s.cells[i], n, L.MOVE); s.cells[i].acted = true; s.cells[i].order = 'move'; return ''; }
  function lieLow(s, i) { var c = s.cells[i]; if (c.hot && !exposed(s, c)) { c.hot = 0; c.trail = 0; say(s, cname(c) + ' lies low and goes cold.', 'cell'); } c.acted = true; c.order = 'low'; }
  /** LIE LOW: stay put. A hot cell that no squad knows of or stands beside goes cold at once. */
  function doLow(s, i) { var w = freeCell(s, i); if (w) return w; snap(s); lieLow(s, i); return ''; }
  /** STRIKE: t = target (squad id, junction or street index), fade = the junction the cell ends on, to = where a fake call sends the squad. The place it struck from is burned. */
  function doStrike(s, i, t, loud, fade, to) {
    var w = freeCell(s, i), c = s.cells[i], m = MAPS[s.map], v = loud ? 'loud' : 'quiet', hit = [], at, q, ns; if (w) return w; at = c.n;
    if (targets(s, i, loud).indexOf(t) < 0) return 'No target there.'; if (fadesOf(s, i).indexOf(fade) < 0) return 'It cannot fade there.';
    if (c.cls === 'FIXER' && callSpots(s, squad(s, t), loud).indexOf(to) < 0) return 'The call does not reach that far.';
    snap(s);
    if (c.cls === 'GUNNER') { q = squad(s, t); s.squads.forEach(function (x) { var k = x === q || loud && x.n === q.n ? pinFor(s, x, loud) : 0; if (k) { x.stop = k; x.why = 'GUNNER'; hit.push(x); } }); hit.forEach(function (x) { forget(s, x); if (loud) x.wary |= BIT.GUNNER; }); }
    else if (c.cls === 'HACKER') { ns = loud ? zone(m, t) : [t]; q = { n: t, ns: ns, t: L.DARK[v], lamps: 0 }; s.squads.forEach(function (x) { if (x.wary & BIT.HACKER) q.lamps |= 1 << x.id; else if (ns.indexOf(x.n) >= 0) { hit.push(x); forget(s, x); if (loud) x.wary |= BIT.HACKER; } }); s.dark.push(q); }
    else if (c.cls === 'SAPPER') { s.fires = s.fires.filter(function (f) { return !f.fire; }); s.fires.push({ e: t, t: L.FIRE[v], fire: true }); s.used.push(t); }
    else { hit = callHits(s, squad(s, t), loud, to); hit.forEach(function (x) { leaves(s, x); x.call = to; x.search = -1; if (loud) x.wary |= BIT.FIXER; }); }
    s.left[burning(s)] += L.LEAVES[v]; s.burnt.push({ n: at, ev: L.LEAVES[v] }); s.struck.push(at);
    place(s, c, fade, L.FADE); c.hot = s.coats ? 0 : L.HOT[v]; c.trail = 0; if (c.hot) s.squads.forEach(function (x) { if (x.kind === 'TRACER' && !x.stop && m.hop[at][x.n] <= L.TRACE) c.trail |= 1 << x.id; }); c.acted = true; c.order = v;
    if (s.log) say(s, cname(c) + ' strikes ' + v + (hit.length ? ': ' + hit.map(qname).join(', ') : '') + '. +' + L.LEAVES[v] + ' evidence.', 'cell'); return '';
  }
  /** What the corp's next move does to a cell once it has an order (fn gives it, on a copy): 'caught', 'N chases', 'seen going in', 'found' or 'unseen'; '' for a cold cell. */
  function after(s, id, fn) {
    var c = clone(s); if (fn(c)) return ''; var x = c.cells[id], saw = MAPS[s.map].nodes[x.n].yard && x.known, it = intents(c), n = 0, got = false; Object.keys(it).forEach(function (k) { if (it[k].catches === id) got = true; if (it[k].mode === 'chase' && it[k].cell === id) n++; });
    if (got) return 'caught'; if (n) return plural(n, 'chase'); if (!x.hot) return ''; endTurn(c); return hunted(c, id) ? (saw ? 'seen going in' : 'found') : 'unseen';
  }
  /** What a strike would do to this target, for its label: facts, with every squad left alone afterwards. */
  function effect(s, i, t, loud, to) {
    var c = s.cells[i], v = loud ? 'loud' : 'quiet', q, l, g, a, b, best = 0, k;
    if (c.cls === 'GUNNER') { q = squad(s, t); l = loud ? s.squads.filter(function (x) { return x.n === q.n; }) : [q]; k = l.map(function (x) { return pinFor(s, x, loud); }); return (loud ? k.filter(Boolean).length + ' of ' + l.length + ' ' : '') + 'pinned ' + Math.max.apply(null, k); }
    if (c.cls === 'HACKER') { l = loud ? zone(MAPS[s.map], t) : [t]; a = s.cells.filter(function (x) { return !x.out && x.hot && l.indexOf(x.n) >= 0; }).map(cname); b = s.squads.filter(function (x) { return l.indexOf(x.n) >= 0 && !(x.wary & BIT.HACKER); }).length; return (a.length ? 'hides ' + a.join(', ') : '') + (a.length && b ? ', ' : '') + (b ? 'blinds ' + b : ''); }
    if (c.cls === 'FIXER' && to === undefined) { l = loud ? Math.min(L.CALL_MAX, s.squads.filter(function (x) { return x.n === squad(s, t).n && !(x.wary & BIT.FIXER); }).length) : 1; return (loud ? 'calls ' + l : 'call') + (quarry(s, squad(s, t)) ? ', but it chases' : ''); }
    g = clone(s); if (c.cls === 'SAPPER') g.fires = g.fires.filter(function (f) { return !f.fire; }).concat([{ e: t, t: L.FIRE[v], fire: true }]); else callHits(g, squad(g, t), loud, to).forEach(function (x) { leaves(g, x); x.call = to; x.search = -1; });
    if (c.cls === 'FIXER' && quarry(s, squad(s, t))) return 'it chases instead'; var worst = 0;
    a = project(s); b = project(g); for (k in a) { best = Math.max(best, b[k].turns - a[k].turns); worst = Math.min(worst, b[k].turns - a[k].turns); } return (best ? '+' + plural(best, 'turn') : '') + (worst ? (best ? ', ' : '') + 'lets others in ' + plural(-worst, 'turn') + ' sooner' : '');
  }
  /** One short sentence for a strike: what it does. */
  function strikeText(cls, loud) {
    var v = loud ? 'loud' : 'quiet';
    return cls === 'GUNNER' ? (loud ? 'Pins every squad on one junction for ' : 'Pins one squad for ') + plural(L.PIN[v], 'turn') + ', a hunter for ' + (L.PIN[v] + L.PIN_HUNTER) + '.' : cls === 'SAPPER' ? (loud ? 'A car fire' : 'A stalled car') + ' closes one street for ' + plural(L.FIRE[v], 'turn') + '.' : cls === 'HACKER' ? (loud ? 'Blacks out a junction and its neighbors for ' : 'Blacks out one junction for ') + plural(L.DARK[v], 'turn') + '. Nobody sees in or out.' : (loud ? 'Calls up to ' + L.CALL_MAX + ' squads on one junction ' : 'Calls one squad ') + plural(L.CALL[v], 'street') + ' away.';
  }

  // ---- plays ----
  /** Why a play cannot be used like that, or ''. a, b: SWAP two cells; DECOY, FRESH a junction; WIPE a burned place's number; CLOSE a street index; RUN a cell and a junction. */
  function whyPlay(s, p, a, b) {
    if (s.phase !== 'raid') return 'The raid is not running.'; var m = MAPS[s.map], cs = s.cells; if (s.plays.indexOf(p) < 0) return 'That play is gone.'; if (s.played) return 'One play a turn.';
    if (p === 'SWAP') return !cs[a] || !cs[b] || a === b || cs[a].out || cs[b].out ? 'Pick two cells.' : '';
    if (p === 'DECOY') return !m.nodes[a] || m.nodes[a].yard || !live(m, a) || a === s.site ? 'Pick a street junction.' : '';
    if (p === 'WIPE') return !s.burnt[a] ? 'Pick a burned place.' : '';
    if (p === 'CLOSE') return whyClose(s, a);
    if (p === 'RUN') return !cs[a] || cs[a].out || goesTo(s, a, L.BIKES).indexOf(b) < 0 ? 'Pick a cell, then a junction within ' + L.BIKES + ' streets.' : '';
    if (p === 'FRESH') return !s.squads.some(function (q) { return q.n === a && q.wary; }) ? 'Pick a junction with a squad that knows a trick.' : '';
    return '';
  }
  /** Uses a play: one a turn, on top of the orders. */
  function play(s, p, a, b) {
    var w = whyPlay(s, p, a, b), cs = s.cells, i, x; if (w) return w;
    snap(s); s.plays.splice(s.plays.indexOf(p), 1); s.played = true;
    if (p === 'SWAP') { i = cs[a].n; cs[a].n = cs[b].n; cs[b].n = i; [cs[a], cs[b]].forEach(function (c) { c.hot = c.trail = c.known = 0; }); }
    if (p === 'DECOY') s.decoys.push({ n: a, t: L.DECOY });
    if (p === 'RED') s.squads.forEach(function (q) { if (!q.stop) { q.stop = L.RED; q.why = 'red'; } });
    if (p === 'WIPE') { x = s.burnt.splice(a, 1)[0]; s.struck = s.struck.filter(function (n) { return n !== x.n; }); burn(s, Math.min(L.WIPE, x.ev)); }
    if (p === 'COLD') { s.coats = true; cs.forEach(function (c) { c.hot = c.trail = 0; }); }
    if (p === 'CLOSE') { s.close.push(a); s.uses['closure' + a] = L.FOOLS; }
    if (p === 'RUN') place(s, cs[a], b, L.BIKES);
    if (p === 'FRESH') s.squads.forEach(function (q) { if (q.n === a) q.wary = 0; });
    say(s, 'Play: ' + PLAYS[p].name + '.', 'cell'); return '';
  }
  /** The events to show: announced WARN turns ahead. */
  function warned(s) { return s.events.filter(function (e) { return !e.done && e.at - s.turn <= L.WARN; }); }
  function eventText(e) { return e.kind === 'BRIDGE' ? 'A bridge shuts for ' + L.BRIDGE_SHUT + ' turns' : e.kind === 'COLUMN' ? 'A second column enters from the side' : e.kind === 'WANT' ? 'The corp will want your ' + FILES[e.arg].name + ' instead' : 'Curfew: squads see twice as far for ' + L.CURFEW + ' turns'; }

  root.SF = { LEVERS: L, CLASSES: CLASSES, FILES: FILES, KINDS: KINDS, KN: KN, PLAYS: PLAYS, PLAY_ORDER: PLAY_ORDER, MAPS: MAPS, MAP_ORDER: MAP_ORDER, BIT: BIT, newRaid: newRaid, clone: clone, field: field, quarry: quarry, sees: sees, exposed: exposed, hunted: hunted, isDark: isDark, isBurnt: isBurnt, live: live, mapOf: mapOf, plural: plural,
    total: total, burning: burning, choose: choose, endTurn: endTurn, intents: intents, walk: walk, project: project, freshSquad: freshSquad, whyTrick: whyTrick, trick: trick, untrick: untrick, handLeft: handLeft, post: post, pick: pick, whyStart: whyStart, start: start, undo: undo, freeCell: freeCell, movesOf: movesOf, fadesOf: fadesOf, zone: zone, pinFor: pinFor,
    callSpots: callSpots, targets: targets, squad: squad, doMove: doMove, doLow: doLow, doStrike: doStrike, strikeText: strikeText, effect: effect, after: after, whyPlay: whyPlay, play: play, warned: warned, eventText: eventText, qname: qname, cname: cname };
  if (typeof module !== 'undefined' && module.exports) module.exports = root.SF;
})(typeof window !== 'undefined' ? window : globalThis);
