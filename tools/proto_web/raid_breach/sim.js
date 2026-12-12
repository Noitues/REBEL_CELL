// Breach raid prototype: the rules. Pure, deterministic, no DOM. UMD: Node require() and a browser <script>.
// Every number is in LEVERS / UNITS / CLASSES / HEATS below.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory(require('./layouts.js'));
  else root.BreachSim = factory(root.BreachLayouts);
})(this, function (LAY) {
  'use strict';

  // ------------------------------------------------------------------ levers
  const LEVERS = {
    hqMax: 20, pullsToFall: 5, waves: 3,
    // Retreat clock: ticks per Heat and wave; at 0 every corp unit still on the board falls back (held off, no pull).
    retreatTicks: { 25: [28, 30, 34], 50: [28, 30, 34], 75: [28, 30, 34], 100: [28, 30, 34] },
    stackBaseHp: 6, stackHpPerPiece: 2,
    playMs: 450, playMsFast: 225,   // page playback: milliseconds per tick, default and 2x
    brokenReturnPct: 50,   // a broken stack comes back at the next wave break with this % of its max HP
    attackDmg: 3,          // damage of one ATTACK hit; a stack makes (ATTACK value) hits per tick
    sidearmDmg: 1,         // designer 2026-12-12: a stack with no ATTACK piece still fires this per tick (0 = off)
    wallPerDefend: 12, wallRegen: 1, healPerValue: 2,
    statusInterval: 3, hackerInterval: 2, statusDur: 3, jamMax: 3,
    level5Mult: 1.5, helpBonus: 1,
    perchReach: 1,
    creditsDefault: 7, botCost: 4, boostCost: 3, carCost: 3, boostAmount: 1,
    wallBreakDmg: 1,       // Medic / Jammer (no attack) chip a blocking wall for this much (prevents dead stalls)
    mark: 1, virus: 1, toxin: 1, exposed: 1, weakened: 1, thornsBase: 1, wallTalent: 3, thornsTalent: 1,
    shieldCorrodeHeat: 75,   // from this Heat the Shield also puts CORRODE on the wall it hits
    jammerHaywireHeat: 75,   // from this Heat the Jammer applies HAYWIRE instead of JAM
    multiSpotHeat: 50,     // from this Heat each wave's routes end at 2 or more different intel spots
    roadsPerWave: { 25: 1, 50: 2, 75: 2, 100: 2 },   // roads (approach lanes) each wave draws from the layout's pool
    heatMult: { 25: 1.0, 50: 0.9, 75: 2.05, 100: 3.5 },   // R5 (BR6): retuned for two-lane roads (was 1.0 / 1.2 / 1.4 / 1.6)
    waveMult: { 25: [1, 1, 1.1], 50: [1.3, 1.5, 1.4], 75: [1, 1, 1], 100: [1, 1.1, 1.3] },   // unit HP x this per wave (wave 3 is the peak)
    defenders: { 25: 1, 50: 2, 75: 3, 100: 4 },
    crewLevels: { 25: [1, 2], 50: [3, 3], 75: [2, 4], 100: [3, 5] }
  };
  const TYPES = ['ATTACK', 'DEFEND', 'HEAL', 'STATUS'];
  // Corp units. cls: 'small' may use alleys, 'big' may not, 'boss' ignores the alley rule.
  const UNITS = {
    B: { name: 'Breacher', types: ['ATTACK'], hp: 6, dmg: 2, armor: 0, moveEvery: 1, cls: 'small' },
    S: { name: 'Shield', types: ['DEFEND'], hp: 12, dmg: 1, armor: 1, moveEvery: 2, cls: 'small' },
    M: { name: 'Medic drone', types: ['HEAL'], hp: 5, dmg: 0, armor: 0, moveEvery: 1, cls: 'small', heal: 2, healEvery: 1 },
    J: { name: 'Jammer', types: ['STATUS'], hp: 5, dmg: 0, armor: 0, moveEvery: 1, cls: 'small', statusEvery: 3, status: 'JAM' },
    T: { name: 'Tank', types: ['ATTACK', 'DEFEND'], hp: 18, dmg: 3, armor: 1, moveEvery: 2, cls: 'big' },
    X: { name: 'Boss', types: ['ATTACK', 'DEFEND', 'HEAL', 'STATUS'], hp: 60, dmg: 3, armor: 1, moveEvery: 2, cls: 'boss',
         heal: 2, healEvery: 2, statusEvery: 3, status: 'CORRODE' }
  };
  // Operative classes: kit per level, buff on stacks in reach, the two talents (pick 1 of 2 at level 2 and again at 4).
  const CLASSES = {
    GUNNER: { main: 'ATTACK', kit: { ATTACK: 2 }, l3: 'ATTACK', talents: ['reach', 'mark'] },
    SAPPER: { main: 'DEFEND', kit: { DEFEND: 1, ATTACK: 1 }, l3: 'DEFEND', talents: ['wall', 'thorns'] },
    FIXER: { main: 'HEAL', kit: { HEAL: 1, DEFEND: 1 }, l3: 'ATTACK', talents: ['cure', 'heal'] },
    // HACKER talents come in tiers: the level-2 pick is VIRUS or TOXIN (replaces JAM), the level-4 pick is EXPOSED or
    // WEAKENED (applied on top). Other classes pick any of their two at either level.
    HACKER: { main: 'STATUS', kit: { STATUS: 1, ATTACK: 1 }, l3: 'STATUS', talents: ['virus', 'toxin', 'exposed', 'weakened'],
      tiers: [['virus', 'toxin'], ['exposed', 'weakened']] }
  };
  const CLASS_ORDER = ['GUNNER', 'SAPPER', 'FIXER', 'HACKER'];
  // Authored strike profile per Heat mark: roads used, and the 3 waves (unit letters, spawn order).
  const HEATS = {
    25: { waves: ['BBBB', 'BBBBB', 'BBBBBB'] },
    50: { waves: ['BBBM', 'BBBM', 'BBBBMJ'] },
    75: { waves: ['BBBBBS', 'BBBBBSMJ', 'BBBBBSMJT'] },
    100: { waves: ['BBBBBBS', 'BBBBBBSMJ', 'BBBBBTSMJX'], closeAfterWave: 1, moveIntelAfterWave: 2 }
  };
  const STATUS_TIMED = ['EXPOSED', 'WEAKENED', 'VIRUS', 'CORRODE', 'HAYWIRE'];
  const STATUSES = ['JAM', 'MARK', 'EXPOSED', 'WEAKENED', 'VIRUS', 'TOXIN', 'CORRODE', 'HAYWIRE', 'THORNS'];

  // ------------------------------------------------------------------ small helpers
  function mulberry32(a) {
    return function () {
      a |= 0; a = (a + 0x6D2B79F5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }
  function clone(o) { return JSON.parse(JSON.stringify(o)); }
  function cheb(a, b) { return Math.max(Math.abs(a[0] - b[0]), Math.abs(a[1] - b[1])); }
  function eq(a, b) { return !!a && !!b && a[0] === b[0] && a[1] === b[1]; }
  function key(c) { return c[0] + ',' + c[1]; }
  function hashLog(h, lines) {
    for (const l of lines) for (let i = 0; i < l.length; i++) { h ^= l.charCodeAt(i); h = Math.imul(h, 16777619) >>> 0; }
    return h >>> 0;
  }
  function sumPieces(p) { let n = 0; for (const t of TYPES) n += p[t] || 0; return n; }

  // ------------------------------------------------------------------ board
  const boardCache = {};
  function board(layoutId) {
    if (boardCache[layoutId]) return boardCache[layoutId];
    const L = LAY.LAYOUTS[layoutId];
    if (!L) throw new Error('unknown layout ' + layoutId);
    const h = L.rows.length, w = L.rows[0].length;
    const B = { id: layoutId, layout: L, w: w, h: h };
    B.ch = function (c) { return (c[0] < 0 || c[1] < 0 || c[0] >= w || c[1] >= h) ? '' : L.rows[c[1]][c[0]]; };
    B.isGround = function (c) { const k = B.ch(c); return k === '.' || k === 'I' || k === 'E'; };
    B.isWalk = function (c) { const k = B.ch(c); return k === '.' || k === 'I' || k === 'E' || k === ':' || k === '='; };
    B.isRoof = function (c) { const k = B.ch(c); return k === '#' || k === 'o'; };
    // overpass: the layout lists its ramps (a '=' end cell and the ground cell it steps down onto)
    B.overpassExit = function (c) {
      if (B.ch(c) !== '=') return null;
      for (const r of (L.ramps || [])) if (eq(r.from, c)) return r.to;
      return null;
    };
    B.entries = []; B.intel = []; B.perches = []; B.stackCells = [];
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const c = [x, y], k = B.ch(c);
      if (k === 'E') B.entries.push(c);
      if (k === 'I') B.intel.push(c);
      if (B.isGround(c) && k !== 'E' || k === ':') B.stackCells.push(c);
    }
    // a perch is a roof cell beside a road / alley / overpass AND with at least one legal stack cell in its (base) reach
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const c = [x, y];
      if (!B.isRoof(c)) continue;
      let adj = false;
      for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) if ((dx || dy) && B.isWalk([x + dx, y + dy])) adj = true;
      if (adj && B.stackCells.some(function (s) { return cheb(s, c) <= LEVERS.perchReach; })) B.perches.push(c);
    }
    boardCache[layoutId] = B;
    return B;
  }
  // may a unit of class cls step a -> b
  function stepOk(B, a, b, cls) {
    if (!B.isWalk(a) || !B.isWalk(b)) return false;
    const ca = B.ch(a), cb = B.ch(b);
    if ((ca === ':' || cb === ':') && cls === 'big') return false;
    const oa = ca === '=', ob = cb === '=';
    if (oa && ob) return true;
    if (!oa && !ob) return true;
    const e = oa ? a : b, g = oa ? b : a, x = B.overpassExit(e);
    return !!x && eq(x, g);
  }
  const DIRS = [[1, 0], [0, 1], [-1, 0], [0, -1]];
  function bfs(B, a, b, cls) {
    const prev = {}; prev[key(a)] = null;
    const q = [a];
    for (let qi = 0; qi < q.length; qi++) {
      const c = q[qi];
      if (eq(c, b)) break;
      for (const d of DIRS) {
        const n = [c[0] + d[0], c[1] + d[1]];
        if (key(n) in prev || !stepOk(B, c, n, cls)) continue;
        prev[key(n)] = c; q.push(n);
      }
    }
    if (!(key(b) in prev)) return null;
    const out = []; let c = b;
    while (c) { out.unshift(c); c = prev[key(c)]; }
    return out;
  }
  function buildPath(B, entry, via, intel, cls) {
    const pts = [entry].concat(via || [], [intel]);
    let path = [pts[0]];
    for (let i = 1; i < pts.length; i++) {
      const seg = bfs(B, pts[i - 1], pts[i], cls);
      if (!seg) return null;
      path = path.concat(seg.slice(1));
    }
    return path;
  }
  // ---- lane change (R5): roads are two lanes wide; the other lane of a road is the cell beside, on the same surface
  function surface(B, c) { const k = B.ch(c); return k === '=' ? '=' : (k === '.' || k === 'I' || k === 'E') ? 'g' : ''; }
  function perpsOf(a, b) {
    const dx = b[0] - a[0], dy = b[1] - a[1];
    return [[-dy, dx], [dy, -dx]];
  }
  /** The route of a unit blocked at index i, moved one lane over: step to the cell beside it, then follow the route
   *  shifted by the same offset (cells that are not road on the new lane are bridged back to the old route; the end
   *  is always the original intel cell). Null if the other lane is not open: isOpen(cell) says no live wall there.
   *  Both the cell beside the unit and the cell beside the walled one must be open, so two DEFEND stacks seal a road. */
  function laneShiftPath(B, path, i, cls, isOpen) {
    const p = path[i], nx = path[i + 1], sf = surface(B, p);
    if (!sf || surface(B, nx) !== sf) return null;
    for (const d of perpsOf(p, nx)) {
      const q = [p[0] + d[0], p[1] + d[1]], nq = [nx[0] + d[0], nx[1] + d[1]];
      if (surface(B, q) !== sf || surface(B, nq) !== sf || !isOpen(q) || !isOpen(nq)) continue;
      if (!stepOk(B, p, q, cls) || !stepOk(B, q, nq, cls)) continue;
      const out = path.slice(0, i + 1).concat([q]), end = path[path.length - 1];
      let last = q, j = i + 1;
      for (; j < path.length - 1; j++) {
        const s = [path[j][0] + d[0], path[j][1] + d[1]];
        if (surface(B, s) !== sf || !stepOk(B, last, s, cls) || Math.abs(last[0] - s[0]) + Math.abs(last[1] - s[1]) !== 1) break;
        out.push(s); last = s;
      }
      // not shifted any further: bridge to the old route cell (or to the end), then follow it
      const rest = j < path.length - 1 ? path[j] : end;
      if (!eq(last, rest)) { const br = bfs(B, last, rest, cls); if (!br) return null; for (let k = 1; k < br.length; k++) out.push(br[k]); }
      for (let k = j + 1; k < path.length; k++) out.push(path[k]);
      return out;
    }
    return null;
  }
  function shiftedIntel(L, intel) { return eq(L.intelShift.from, intel) ? L.intelShift.to : intel; }
  /** The intel spots that are live: every 'I' cell, or with the boss's move applied. */
  function spots(layoutId, shifted) {
    const B = board(layoutId), L = B.layout;
    if (!shifted) return B.intel.slice();
    return B.intel.filter(function (c) { return !eq(c, L.intelShift.from); }).concat([L.intelShift.to]);
  }
  // route of road id for a class; mode 'base' | 'detour'; shifted = boss moved the intel spot
  const pathCache = {};
  /** Memoised (routes are pure): callers must not mutate the returned cell list. */
  function routePath(layoutId, roadId, cls, mode, shifted) {
    const ck = layoutId + '|' + roadId + '|' + cls + '|' + mode + '|' + (shifted ? 1 : 0);
    if (!(ck in pathCache)) pathCache[ck] = routePathRaw(layoutId, roadId, cls, mode, shifted);
    return pathCache[ck];
  }
  function routePathRaw(layoutId, roadId, cls, mode, shifted) {
    const B = board(layoutId), L = B.layout;
    const r = L.routes.find(function (q) { return q.id === roadId; });
    if (!r) return null;
    let v = { via: r.via, intel: r.intel };
    if (mode === 'detour') {
      v = { via: r.detour.via, intel: r.detour.intel || r.intel };
      if (cls !== 'big' && r.detour.small) v = { via: r.detour.small.via, intel: r.detour.small.intel || v.intel };
    } else if (cls !== 'big' && r.small) v = { via: r.small.via, intel: r.small.intel || r.intel };
    const intel = shifted ? shiftedIntel(L, v.intel) : v.intel;
    return buildPath(B, r.entry, v.via, intel, cls);
  }
  // shape check used by checks.js: every step legal for the class, orthogonal, entry on the edge, ends on an intel cell
  function routeLegal(layoutId, path, cls) {
    const B = board(layoutId);
    if (!path || path.length < 2) return false;
    const e = path[0];
    if (!(e[0] === 0 || e[1] === 0 || e[0] === B.w - 1 || e[1] === B.h - 1)) return false;
    for (let i = 1; i < path.length; i++) {
      if (Math.abs(path[i][0] - path[i - 1][0]) + Math.abs(path[i][1] - path[i - 1][1]) !== 1) return false;
      if (!stepOk(B, path[i - 1], path[i], cls)) return false;
    }
    const last = path[path.length - 1];
    return B.ch(last) === 'I' || eq(B.layout.intelShift.to, last);
  }
  /** Rule: a unit pulls at the FIRST intel spot it reaches. True when no cell before the end of the path is a live spot. */
  function endsAtFirstSpot(layoutId, path, shifted) {
    const live = spots(layoutId, shifted);
    for (let i = 0; i < path.length - 1; i++) if (live.some(function (c) { return eq(c, path[i]); })) return false;
    return live.some(function (c) { return eq(c, path[path.length - 1]); });
  }

  // ------------------------------------------------------------------ raid state
  function kitFor(cls, lv) {
    const C = CLASSES[cls], k = {};
    for (const t of Object.keys(C.kit)) k[t] = C.kit[t];
    if (lv >= 3) k[C.l3] = (k[C.l3] || 0) + 1;
    return k;
  }
  function mkStack(opId, slot, pieces) {
    const n = sumPieces(pieces), mh = LEVERS.stackBaseHp + LEVERS.stackHpPerPiece * n;
    return { id: opId + (slot ? 'b' : 'a'), op: opId, slot: slot, pieces: pieces, cell: null, hp: mh, maxHp: mh, wall: 0, out: false, st: {}, timer: 0 };
  }
  function addOp(S, op) {
    S.crew.push(op);
    const k = op.kit;
    const sp = defaultSplit(op);
    S.stacks.push(mkStack(op.id, 0, sp[0]));
    S.stacks.push(mkStack(op.id, 1, sp[1]));
  }
  /** Level 3+ kits start SPLIT into two stacks (the player may merge back); lower levels have one stack and an empty B.
   *  The pieces are dealt in turn (main type first), so both stacks do something. */
  function defaultSplit(op) {
    const k = op.kit, a = {}, b = {};
    if (op.lv < 3 || op.cls === 'BOT') return [clone(k), {}];
    const main = CLASSES[op.cls].main, list = [];
    const order = TYPES.slice().sort(function (x, y) { return (y === main ? 1 : 0) - (x === main ? 1 : 0) || (k[y] || 0) - (k[x] || 0) || TYPES.indexOf(x) - TYPES.indexOf(y); });
    for (const t of order) for (let i = 0; i < (k[t] || 0); i++) list.push(t);
    list.forEach(function (t, i) { const d = i % 2 ? b : a; d[t] = (d[t] || 0) + 1; });
    return [a, b];
  }
  /** New raid. opts: heat, layout, seed, credits, hq. Crew rolled from the seed. */
  function newRaid(opts) {
    const heat = opts.heat, layout = opts.layout, seed = opts.seed == null ? 1 : opts.seed;
    if (!HEATS[heat]) throw new Error('heat must be 25, 50, 75 or 100');
    board(layout);
    const rng = mulberry32(seed * 7919 + heat);
    const order = CLASS_ORDER.slice();
    for (let i = order.length - 1; i > 0; i--) { const j = Math.floor(rng() * (i + 1)); const t = order[i]; order[i] = order[j]; order[j] = t; }
    const n = LEVERS.defenders[heat], lr = LEVERS.crewLevels[heat];
    const S = { v: 1, seed: seed, heat: heat, layout: layout, hq: opts.hq == null ? LEVERS.hqMax : opts.hq, pulls: 0,
      wave: 0, phase: 'plan', result: null, credits: opts.credits == null ? LEVERS.creditsDefault : opts.credits,
      bought: { bot: false, boost: null, car: false }, car: null, closed: null, shifted: false, wavePulls: [],
      crew: [], stacks: [], sit: null, hash: 2166136261, roads: waveRoads(layout, heat, seed) };
    for (let i = 0; i <= n; i++) {
      const cls = order[i % 4], lv = lr[0] + Math.floor(rng() * (lr[1] - lr[0] + 1));
      const op = { id: i < n ? 'o' + (i + 1) : 'sit', cls: cls, lv: lv, talents: [], perch: null, kit: kitFor(cls, lv) };
      if (i < n) addOp(S, op); else S.sit = { id: 'sit', cls: cls, lv: lv };
    }
    return S;
  }
  /** The roads each wave draws from the layout's pool (seeded; heat 25 one road, later heats two). Each wave differs
   *  from the previous one in at least one road; at Heat 100 the road the boss closes is used in wave 2. */
  function waveRoads(layoutId, heat, seed) {
    const L = board(layoutId).layout, ids = L.routes.map(function (r) { return r.id; });
    let h = 2166136261;
    for (const ch of layoutId) { h ^= ch.charCodeAt(0); h = Math.imul(h, 16777619) >>> 0; }
    const rng = mulberry32((seed * 15485863 + heat * 101 + h) | 0);
    const k = LEVERS.roadsPerWave[heat], sets = [];
    (function rec(start, cur) {
      if (cur.length === k) { sets.push(cur.slice()); return; }
      for (let i = start; i < ids.length; i++) { cur.push(ids[i]); rec(i + 1, cur); cur.pop(); }
    })(0, []);
    const out = [], H = HEATS[heat];
    // from LEVERS.multiSpotHeat a wave's units must end at two or more DIFFERENT intel spots, so one choke point never covers it
    function endSpots(set, w) {
      const ends = {};
      for (let i = 0; i < H.waves[w].length; i++) {
        const U = UNITS[H.waves[w][i]], road = set[i % set.length];
        const closed = H.closeAfterWave != null && w >= H.closeAfterWave && road === L.closeRoute;
        const p = routePath(layoutId, road, U.cls, closed ? 'detour' : 'base', H.moveIntelAfterWave != null && w >= H.moveIntelAfterWave);
        if (p) ends[key(p[p.length - 1])] = 1;
      }
      return Object.keys(ends).length;
    }
    for (let w = 0; w < LEVERS.waves; w++) {
      let cand = sets.filter(function (s) { return !out.length || s.join() !== out[w - 1].slice().sort().join(); });
      if (heat >= LEVERS.multiSpotHeat) {
        const two = function (s) { return endSpots(s, w) >= 2 || endSpots(s.slice().reverse(), w) >= 2; };   // the order decides which units take which road
        let c3 = cand.filter(two);
        if (!c3.length) c3 = sets.filter(two);   // repeating the previous wave's roads beats one choke point
        if (c3.length) cand = c3;
      }
      if (HEATS[heat].closeAfterWave === w) { const c2 = cand.filter(function (s) { return s.includes(L.closeRoute); }); if (c2.length) cand = c2; }
      const pickS = cand[Math.floor(rng() * cand.length)].slice();
      for (let i = pickS.length - 1; i > 0; i--) { const j = Math.floor(rng() * (i + 1)); const t = pickS[i]; pickS[i] = pickS[j]; pickS[j] = t; }
      if (heat >= LEVERS.multiSpotHeat && endSpots(pickS, w) < 2 && endSpots(pickS.slice().reverse(), w) >= 2) pickS.reverse();
      out.push(pickS);
    }
    return out;
  }
  function opById(S, id) { return S.crew.find(function (o) { return o.id === id; }); }
  function pendingTalents(op) {
    const total = op.lv >= 4 ? 2 : (op.lv >= 2 ? 1 : 0);
    return op.cls === 'BOT' ? 0 : total - op.talents.length;
  }
  /** The talents an operative may pick next (HACKER has a tier per pick; the others pick from their pair). */
  function talentOptions(op) {
    const C = CLASSES[op.cls];
    if (!C) return [];
    return C.tiers ? (C.tiers[op.talents.length] || []) : C.talents;
  }
  function talentCount(op, name) { return op.talents.filter(function (t) { return t === name; }).length; }
  function opReach(op) { return LEVERS.perchReach + (op.cls === 'GUNNER' ? talentCount(op, 'reach') : 0); }

  // ------------------------------------------------------------------ waves
  function wavePlan(S, w) {
    const H = HEATS[S.heat], str = H.waves[w], roads = S.roads[w];
    const mult = LEVERS.heatMult[S.heat] * LEVERS.waveMult[S.heat][w], units = [], perEntry = {};
    for (let i = 0; i < str.length; i++) {
      const kind = str[i], U = UNITS[kind], road = roads[i % roads.length];
      const detoured = routeDetoured(S, road, U.cls);
      const path = routePath(S.layout, road, U.cls, detoured ? 'detour' : 'base', S.shifted);
      const ek = key(path[0]); perEntry[ek] = (perEntry[ek] || 0) + 1;
      units.push({ id: 'u' + (i + 1), kind: kind, road: road, cls: U.cls, path: path, detoured: detoured,
        spawn: perEntry[ek], hp: Math.ceil(U.hp * mult) });
    }
    return units;
  }
  function waveCount(S, w) { return HEATS[S.heat].waves[w].length; }
  // does the reroute (closed road, or car) put this road on its detour for this class?
  function routeDetoured(S, road, cls) {
    if (S.closed === road) return true;
    if (!S.car) return false;
    const base = routePath(S.layout, road, cls, 'base', S.shifted);
    if (!base || !base.some(function (c) { return eq(c, S.car); })) return false;
    const det = routePath(S.layout, road, cls, 'detour', S.shifted);
    return carLegalFor(det, S.car);
  }
  function carLegalFor(det, car) { return !!det && !det.some(function (c) { return eq(c, car); }); }
  const infoCache = {};
  // base / detour cell sets of a road for a unit class, and whether the detour is a legal route (memoised, pure)
  function routeInfo(layoutId, roadId, cls, shifted) {
    const ck = layoutId + '|' + roadId + '|' + cls + '|' + (shifted ? 1 : 0);
    if (infoCache[ck]) return infoCache[ck];
    const base = routePath(layoutId, roadId, cls, 'base', shifted), det = routePath(layoutId, roadId, cls, 'detour', shifted);
    const info = { base: {}, det: {}, detLegal: !!det && routeLegal(layoutId, det, cls) };
    base.forEach(function (q) { info.base[key(q)] = 1; });
    if (det) det.forEach(function (q) { info.det[key(q)] = 1; });
    return (infoCache[ck] = info);
  }
  // a Burning Car on cell c is legal for wave w only where every unit on a road through c keeps a legal detour
  function carLegalAt(S, c, w) {
    const B = board(S.layout), k = B.ch(c);
    if (k !== '.' && k !== 'I') return false;
    const H = HEATS[S.heat], str = H.waves[w], roads = S.roads[w];
    let affected = 0;
    for (let i = 0; i < str.length; i++) {
      const U = UNITS[str[i]], road = roads[i % roads.length];
      if (S.closed === road) continue;
      const inf = routeInfo(S.layout, road, U.cls, S.shifted);
      if (!inf.base[key(c)]) continue;
      affected++;
      if (!inf.detLegal || inf.det[key(c)]) return false;
    }
    return affected > 0;
  }

  // ------------------------------------------------------------------ effective stack stats
  function computeEff(S) {
    const sitMain = S.sit ? CLASSES[S.sit.cls].main : null;
    for (const s of S.stacks) {
      const op = opById(S, s.op);
      const bonus = { ATTACK: 0, DEFEND: 0, HEAL: 0, STATUS: 0 };
      const e = { thorns: 0, wallBonus: 0, interval: LEVERS.statusInterval, mark: 0, kinds: null, targets: 1,
        healsWalls: false, cure: false };
      if (s.cell) for (const o of S.crew) {
        if (!o.perch || o.cls === 'BOT') continue;
        if (cheb(o.perch, s.cell) > opReach(o)) continue;
        if (o.cls === 'GUNNER') { if (s.pieces.ATTACK) bonus.ATTACK += 1; if (talentCount(o, 'mark') && s.pieces.ATTACK) e.mark = LEVERS.mark; }
        if (o.cls === 'SAPPER' && s.pieces.DEFEND) {
          e.thorns += LEVERS.thornsBase + LEVERS.thornsTalent * talentCount(o, 'thorns');
          e.wallBonus += LEVERS.wallTalent * talentCount(o, 'wall');
        }
        if (o.cls === 'FIXER' && s.pieces.HEAL) {
          bonus.HEAL += 1 + talentCount(o, 'heal'); e.healsWalls = true; if (talentCount(o, 'cure')) e.cure = true;
        }
        if (o.cls === 'HACKER' && s.pieces.STATUS) {
          e.interval = LEVERS.hackerInterval;
          // tier 1 replaces JAM (VIRUS / TOXIN); tier 2 (EXPOSED / WEAKENED) is applied on top of it
          if (talentCount(o, 'virus')) e.kinds = ['VIRUS'];
          else if (talentCount(o, 'toxin')) e.kinds = ['TOXIN'];
          for (const t of ['exposed', 'weakened']) if (talentCount(o, t)) e.kinds = (e.kinds || ['JAM']).concat([t.toUpperCase()]);
        }
      }
      if (sitMain) bonus[sitMain] += 1;
      if (S.bought.boost) bonus[S.bought.boost] += LEVERS.boostAmount;
      const v = {};
      for (const t of TYPES) {
        let n = s.pieces[t] || 0;
        if (n > 0) { n += bonus[t]; if (op && op.lv >= 5) n = Math.ceil(n * LEVERS.level5Mult); } else n = 0;
        v[t] = n;
      }
      e.v = v;
      e.wallMax = v.DEFEND > 0 ? LEVERS.wallPerDefend * v.DEFEND + e.wallBonus : 0;
      s.eff = e;
    }
  }

  // ------------------------------------------------------------------ the wave
  function applyStatus(ent, name, n, dur) {
    if (!STATUSES.includes(name)) throw new Error('unknown status ' + name);
    const cur = ent.st[name];
    if (name === 'JAM') ent.st.JAM = { n: Math.min(LEVERS.jamMax, (cur ? cur.n : 0) + n) };
    else if (name === 'MARK') ent.st.MARK = { n: (cur ? cur.n : 0) + n };
    else if (name === 'TOXIN' || name === 'THORNS') ent.st[name] = { n: Math.max(cur ? cur.n : 0, n) };
    else ent.st[name] = { n: Math.max(cur ? cur.n : 0, n), t: dur || LEVERS.statusDur };
  }
  function stN(ent, name) { return ent.st[name] ? ent.st[name].n : 0; }

  /** Retreat clock of a wave: ticks until every corp unit still on the board falls back. */
  function retreatTicks(heat, wave) { return LEVERS.retreatTicks[heat][wave]; }

  /** Play the wave about to be sent. Mutates S. Returns {log, frames, pulls}. */
  function playWave(S, withFrames, pre) {
    computeEff(S);
    const units = wavePlan(S, S.wave).map(function (u) {
      const U = UNITS[u.kind];
      return { id: u.id, kind: u.kind, def: U, path: u.path.map(function (c) { return c.slice(); }), lanes: 0, i: 0, hp: u.hp, maxHp: u.hp, spawn: u.spawn, in: false, dead: false,
        road: u.road, pulled: false, st: {}, mv: 0, cd: 0, skip: false };
    });
    const stacks = S.stacks.filter(function (s) { return !s.out && s.cell; });
    for (const s of stacks) { s.wall = s.eff.wallMax; s.st = {}; s.timer = 0; }
    if (pre) pre(units, stacks);
    const log = [], frames = [], dmgBy = {}, broke = [];
    let tick = 0, pullsThis = 0, evs = [];
    const clockMax = retreatTicks(S.heat, S.wave);
    // per-tick board events for the page playback (hit flashes, floating numbers, bursts); only recorded when frames are wanted
    function EV(o) { if (withFrames) evs.push(o); }
    // damage dealt to corp units, credited to the class of the stack that caused it (for the Monte Carlo tables)
    function credit(who, d) {
      const st = stacks.find(function (q) { return who.indexOf(q.id) === 0; });
      if (!st) return;
      const op = opById(S, st.op), c = op ? op.cls : '?';
      dmgBy[c] = (dmgBy[c] || 0) + d;
    }
    const E = function (t) { log.push('t' + tick + ' ' + t); };

    const Bd = board(S.layout);
    function walled(c) { return stacks.some(function (s) { return !s.out && eq(s.cell, c) && s.wall > 0; }); }
    function liveUnits() { return units.filter(function (u) { return u.in && !u.dead && !u.pulled; }); }
    function liveStacks() { return stacks.filter(function (s) { return !s.out; }); }
    function remaining(u) { return u.path.length - 1 - u.i; }
    function pos(u) { return u.path[u.i]; }
    function hitUnit(u, base, who) {
      let d = base + stN(u, 'MARK'); delete u.st.MARK;
      d += stN(u, 'EXPOSED');
      d = Math.max(1, d - u.def.armor);
      u.hp -= d; E(who + ' hits ' + u.id + ' ' + d + ' (' + Math.max(0, u.hp) + ')'); credit(who, d);
      EV({ k: 'hit', side: 'corp', tg: u.id, at: pos(u).slice(), n: d });
      if (u.hp <= 0 && !u.dead) { u.dead = true; E(u.id + ' ' + u.kind + ' destroyed'); EV({ k: 'kill', tg: u.id, at: pos(u).slice() }); }
    }
    function hitStack(s, base, src, who) {
      let d = base + stN(s, 'MARK'); delete s.st.MARK;
      d += stN(s, 'EXPOSED');
      const w = Math.min(s.wall, d), tot = d; s.wall -= w; d -= w;
      s.hp -= d;
      EV({ k: 'hit', side: 'ours', tg: s.id, at: s.cell.slice(), n: tot, wall: w });
      E(who + ' hits ' + s.id + ' ' + (base) + ' wall ' + s.wall + ' hp ' + Math.max(0, s.hp));
      if (src && s.eff.thorns > 0 && !src.dead) { src.hp -= s.eff.thorns; credit(s.id, s.eff.thorns); EV({ k: 'hit', side: 'corp', tg: src.id, at: pos(src).slice(), n: s.eff.thorns, thorns: 1 }); E(s.id + ' thorns ' + s.eff.thorns + ' on ' + src.id); if (src.hp <= 0) { src.dead = true; E(src.id + ' destroyed'); } }
      if (src && stN(s, 'THORNS') > 0 && !src.dead) { src.hp -= stN(s, 'THORNS'); credit(s.id, stN(s, 'THORNS')); if (src.hp <= 0) { src.dead = true; E(src.id + ' destroyed'); } }
      if (s.hp <= 0 && !s.out) { s.out = true; s.wall = 0; E(s.id + ' BROKEN'); broke.push({ stack: s.id, tick: tick, by: who }); EV({ k: 'broke', tg: s.id, at: s.cell.slice() }); }
    }
    function dmgOf(att, base) { return Math.max(1, base - stN(att, 'WEAKENED')); }
    function unitsNear(c, n) {
      return liveUnits().filter(function (u) { return cheb(pos(u), c) <= 1; })
        .sort(function (a, b) { return remaining(a) - remaining(b) || (a.id < b.id ? -1 : 1); }).slice(0, n);
    }
    function frame() {
      if (!withFrames) return;
      frames.push({ t: tick, units: units.filter(function (u) { return u.in && !u.dead && !u.pulled; }).map(function (u) {
        return { id: u.id, kind: u.kind, x: pos(u)[0], y: pos(u)[1], hp: u.hp, maxHp: u.maxHp, st: Object.keys(u.st).join(',') }; }),
        stacks: stacks.map(function (s) { return { id: s.id, hp: s.hp, maxHp: s.maxHp, wall: s.wall, wallMax: s.eff.wallMax, out: s.out }; }),
        pulls: S.pulls, hq: S.hq, clock: Math.max(0, clockMax - tick), clockMax: clockMax, ev: evs });
      evs = [];
    }

    while (tick < clockMax) {
      tick++;
      // 1 status ticks
      for (const ent of liveUnits().concat(liveStacks())) {
        const v = stN(ent, 'VIRUS');
        if (v > 0) {
          ent.hp -= v; E(ent.id + ' VIRUS ' + v); EV({ k: 'hit', side: ent.def ? 'corp' : 'ours', tg: ent.id, at: (ent.def ? pos(ent) : ent.cell).slice(), n: v, virus: 1 });
          if (ent.hp <= 0) { if (ent.def) { ent.dead = true; E(ent.id + ' destroyed'); } else { ent.out = true; ent.wall = 0; E(ent.id + ' BROKEN'); broke.push({ stack: ent.id, tick: tick, by: 'VIRUS' }); } }
        }
        for (const nm of STATUS_TIMED) if (ent.st[nm]) { ent.st[nm].t--; if (ent.st[nm].t <= 0) delete ent.st[nm]; }
      }
      // 2 spawns
      for (const u of units) if (!u.in && !u.dead && u.spawn === tick) { u.in = true; u.fresh = true; E(u.id + ' ' + u.kind + ' enters ' + key(pos(u))); }
      // 3 our stacks act
      for (const s of stacks) {
        if (s.out) continue;
        if (s.st.JAM && s.st.JAM.n > 0) { s.st.JAM.n--; if (s.st.JAM.n <= 0) delete s.st.JAM; E(s.id + ' jammed, skips'); continue; }
        if (s.wall < s.eff.wallMax && !s.st.CORRODE) s.wall = Math.min(s.eff.wallMax, s.wall + LEVERS.wallRegen);
        if (s.st.HAYWIRE) {
          const ents = [];
          for (const u of liveUnits()) if (cheb(pos(u), s.cell) <= 1) ents.push({ d: cheb(pos(u), s.cell), u: u, id: u.id });
          for (const o of liveStacks()) if (o !== s && cheb(o.cell, s.cell) <= 1) ents.push({ d: cheb(o.cell, s.cell), s: o, id: o.id });
          ents.sort(function (a, b) { return a.d - b.d || (a.id < b.id ? -1 : 1); });
          if (ents.length) { const t = ents[0]; if (t.u) hitUnit(t.u, dmgOf(s, LEVERS.attackDmg), s.id + '(haywire)'); else hitStack(t.s, dmgOf(s, LEVERS.attackDmg), null, s.id + '(haywire)'); }
          continue;
        }
        const v = s.eff.v;
        if (v.ATTACK > 0) {
          const t = unitsNear(s.cell, 1)[0];
          if (t) {
            for (let k = 0; k < v.ATTACK && !t.dead; k++) hitUnit(t, dmgOf(s, LEVERS.attackDmg), s.id);
            if (s.eff.mark && !t.dead) applyStatus(t, 'MARK', s.eff.mark);
          }
        } else if (LEVERS.sidearmDmg > 0) {
          const t = unitsNear(s.cell, 1)[0];
          if (t) hitUnit(t, dmgOf(s, LEVERS.sidearmDmg), s.id + '(sidearm)');
        }
        if (v.HEAL > 0) {
          const cands = liveStacks().filter(function (o) { return cheb(o.cell, s.cell) <= 1 && !stN(o, 'VIRUS'); })
            .map(function (o) { return { o: o, def: (o.maxHp - o.hp) + (s.eff.healsWalls ? (o.eff.wallMax - o.wall) : 0) }; })
            .filter(function (c) { return c.def > 0; })
            .sort(function (a, b) { return b.def - a.def || (a.o.id < b.o.id ? -1 : 1); });
          if (cands.length) {
            const o = cands[0].o, amt = LEVERS.healPerValue * v.HEAL;
            if (o.st.TOXIN) { delete o.st.TOXIN; hitStack(o, amt, null, s.id + '(toxin)'); }
            else {
              const room = o.maxHp - o.hp, a = Math.min(room, amt); o.hp += a;
              if (s.eff.healsWalls && amt - a > 0) o.wall = Math.min(o.eff.wallMax, o.wall + amt - a);
              E(s.id + ' heals ' + o.id + ' ' + amt); EV({ k: 'heal', tg: o.id, at: o.cell.slice(), n: amt });
              if (s.eff.cure && o.st.JAM) { delete o.st.JAM; E(o.id + ' unjammed'); }
            }
          }
        }
        if (v.STATUS > 0) {
          s.timer++;
          if (s.timer >= s.eff.interval) {
            s.timer = 0;
            for (const t of unitsNear(s.cell, s.eff.targets)) {
              for (const kind of (s.eff.kinds || ['JAM'])) {
                const n = kind === 'JAM' ? v.STATUS : LEVERS[kind.toLowerCase()];
                applyStatus(t, kind, n, LEVERS.statusDur);
                E(s.id + ' ' + kind + ' on ' + t.id);
              }
            }
          }
        }
      }
      // 4 corp units act
      for (const u of liveUnits()) {
        u.skip = false;
        if (u.dead || u.fresh) continue;
        if (u.st.JAM && u.st.JAM.n > 0) { u.st.JAM.n--; if (u.st.JAM.n <= 0) delete u.st.JAM; u.skip = true; E(u.id + ' jammed, skips'); continue; }
        const D = u.def, p = pos(u);
        if (u.st.HAYWIRE) {
          const ents = [];
          for (const o of liveUnits()) if (o !== u && cheb(pos(o), p) <= 1) ents.push({ d: cheb(pos(o), p), u: o, id: o.id });
          for (const o of liveStacks()) if (cheb(o.cell, p) <= 1) ents.push({ d: cheb(o.cell, p), s: o, id: o.id });
          ents.sort(function (a, b) { return a.d - b.d || (a.id < b.id ? -1 : 1); });
          if (ents.length) { const t = ents[0], dm = dmgOf(u, Math.max(1, D.dmg)); if (t.u) hitUnit(t.u, dm, u.id + '(haywire)'); else hitStack(t.s, dm, u, u.id + '(haywire)'); }
          continue;
        }
        if (D.heal && ((tick + u.cd) % D.healEvery === 0)) {
          const c = liveUnits().filter(function (o) { return cheb(pos(o), p) <= 1 && o.hp < o.maxHp && !stN(o, 'VIRUS'); })
            .sort(function (a, b) { return (b.maxHp - b.hp) - (a.maxHp - a.hp) || (a.id < b.id ? -1 : 1); })[0];
          if (c) {
            if (c.st.TOXIN) { delete c.st.TOXIN; c.hp -= D.heal; E(u.id + ' toxin heal hurts ' + c.id); if (c.hp <= 0) { c.dead = true; E(c.id + ' destroyed'); } }
            else { c.hp = Math.min(c.maxHp, c.hp + D.heal); E(u.id + ' heals ' + c.id + ' ' + D.heal); EV({ k: 'heal', tg: c.id, at: pos(c).slice(), n: D.heal }); }
          }
        }
        if (D.statusEvery) {
          u.timer = (u.timer || 0) + 1;
          if (u.timer >= D.statusEvery) {
            const near = liveStacks().filter(function (s) { return cheb(s.cell, p) <= 1; })
              .sort(function (a, b) { return (b.eff.v.ATTACK - a.eff.v.ATTACK) || (a.id < b.id ? -1 : 1); })[0];
            const kind = (u.kind === 'J' && S.heat >= LEVERS.jammerHaywireHeat) ? 'HAYWIRE' : D.status;
            if (near) { u.timer = 0; applyStatus(near, kind, 1, LEVERS.statusDur); E(u.id + ' ' + kind + ' on ' + near.id); }
          }
        }
        // attack: a blocking wall first, else the weakest stack in reach
        const next = u.path[u.i + 1];
        let blocker = null;
        if (next) blocker = liveStacks().find(function (s) { return eq(s.cell, next) && s.wall > 0; }) || null;
        const dm = D.dmg > 0 ? D.dmg : (blocker ? LEVERS.wallBreakDmg : 0);
        if (dm > 0) {
          let tgt = blocker;
          if (!tgt) tgt = liveStacks().filter(function (s) { return cheb(s.cell, p) <= 1; })
            .sort(function (a, b) { return (a.hp + a.wall) - (b.hp + b.wall) || (a.id < b.id ? -1 : 1); })[0];
          if (tgt && (D.dmg > 0 || blocker)) {
            hitStack(tgt, dmgOf(u, dm), u, u.id);
            // from the Heat lever on, the Shield corrodes the wall it hits: DEFEND cannot rebuild for a while
            if (u.kind === 'S' && S.heat >= LEVERS.shieldCorrodeHeat && tgt.eff.wallMax > 0 && !tgt.out) {
              applyStatus(tgt, 'CORRODE', 1, LEVERS.statusDur); E(u.id + ' CORRODE on ' + tgt.id);
            }
          }
        }
      }
      // 5 corp units move; arrival at the intel spot pulls
      for (const u of liveUnits()) {
        if (u.fresh) { u.fresh = false; continue; }
        if (u.skip || u.dead) continue;
        u.mv++;
        if (u.mv < u.def.moveEvery) continue;
        const nx = u.path[u.i + 1];
        if (walled(nx)) {
          // the next cell holds a live wall: step into the other lane of the same road if it is open, else wait and break the wall
          const np = laneShiftPath(Bd, u.path, u.i, u.def.cls, function (c) { return !walled(c); });
          if (!np) { u.mv = u.def.moveEvery; continue; }
          const from = pos(u).slice(); u.path = np; u.lanes++; u.mv = 0; u.i++;
          E(u.id + ' changes lane to ' + key(pos(u))); EV({ k: 'lane', tg: u.id, at: from, to: pos(u).slice() });
          continue;
        }
        u.i++; u.mv = 0;
        if (u.i === u.path.length - 1) { u.pulled = true; pullsThis++; S.pulls++; S.hq = Math.max(0, S.hq - 1); E(u.id + ' ' + u.kind + ' PULLS INTEL at ' + key(pos(u)) + ' (pulls ' + S.pulls + ')'); EV({ k: 'pull', tg: u.id, at: pos(u).slice() }); }
      }
      frame();
      const left = units.some(function (u) { return !u.dead && !u.pulled; });
      if (S.pulls >= LEVERS.pullsToFall || S.hq <= 0) break;
      if (!left) break;
    }
    if (tick >= clockMax && !(S.pulls >= LEVERS.pullsToFall) && !(S.hq <= 0)) {
      // A defense that holds until the wave's time runs out has won: the blocked units fall back (no pull).
      for (const u of units) if (!u.dead && !u.pulled) { u.retreated = true; log.push('t' + tick + ' ' + u.id + ' held off by the clock, falls back'); EV({ k: 'retreat', tg: u.id, at: pos(u).slice() }); }
      if (withFrames && frames.length) frames[frames.length - 1].ev = frames[frames.length - 1].ev.concat(evs);
    }
    for (const s of stacks) { s.st = {}; s.wall = 0; }
    S.hash = hashLog(S.hash, log);
    const recap = makeRecap(S.wave, units, broke);
    return { log: log, frames: frames, pulls: pullsThis, ticks: tick, dmg: dmgBy, recap: recap, clockMax: clockMax, heldOff: units.filter(function (u) { return u.retreated; }).length };
  }

  /** Post-wave recap data: per road in / killed / pulled / left (the raid ended first), the stacks that broke and what
   *  broke them (a unit id and kind, or VIRUS), and the units that pulled with their paths (for the board highlight). */
  function makeRecap(wave, units, broke) {
    const byId = {}, roads = [], order = [];
    for (const u of units) byId[u.id] = u;
    for (const u of units) {
      let r = roads.find(function (q) { return q.road === u.road; });
      if (!r) { r = { road: u.road, in: 0, killed: 0, pulled: 0, left: 0, heldOff: 0 }; roads.push(r); order.push(u.road); }
      r.in++;
      if (u.pulled) r.pulled++; else if (u.dead) r.killed++; else if (u.retreated) r.heldOff++; else r.left++;
    }
    return { wave: wave, roads: roads,
      broke: broke.map(function (b) {
        const m = /^(u\d+)/.exec(b.by), src = m ? byId[m[1]] : null;
        return { stack: b.stack, tick: b.tick, by: b.by, byId: src ? src.id : null, byKind: src ? src.kind : null, byName: src ? src.def.name : b.by === 'VIRUS' ? 'VIRUS' : b.by,
          road: src ? src.road : null };
      }),
      pulled: units.filter(function (u) { return u.pulled; }).map(function (u) { return { id: u.id, kind: u.kind, road: u.road, path: u.path.map(function (c) { return c.slice(); }) }; }) };
  }
  /** Per-road numbers of a wave (stats, no outcome): incoming units, total HP, damage per tick, and what the placed stacks
   *  covering the road add (a stack covers a road when it stands on or beside a cell of a route on it): damage per tick, walls. */
  function roadStats(S, w) {
    w = w == null ? S.wave : w;
    computeEff(S);
    const plan = wavePlan(S, w), out = [];
    for (const u of plan) {
      let r = out.find(function (q) { return q.road === u.road; });
      if (!r) { r = { road: u.road, units: 0, hp: 0, dmg: 0, cells: {}, ends: {}, covering: [], coverDmg: 0, coverWalls: 0 }; out.push(r); }
      r.units++; r.hp += u.hp; r.dmg += UNITS[u.kind].dmg;
      for (const c of u.path) r.cells[key(c)] = 1;
      r.ends[key(u.path[u.path.length - 1])] = 1;
    }
    for (const r of out) {
      for (const s of S.stacks) {
        if (!s.cell || s.out) continue;
        let near = false;
        for (let dy = -1; dy <= 1 && !near; dy++) for (let dx = -1; dx <= 1; dx++) if (r.cells[(s.cell[0] + dx) + ',' + (s.cell[1] + dy)]) { near = true; break; }
        if (!near) continue;
        r.covering.push(s.id); r.coverDmg += s.eff.v.ATTACK > 0 ? s.eff.v.ATTACK * LEVERS.attackDmg : LEVERS.sidearmDmg; r.coverWalls += s.eff.wallMax;
      }
      delete r.cells;
    }
    return out;
  }

  function endWave(S) {
    const H = HEATS[S.heat];
    S.wave++;
    S.returned = [];
    // a broken stack comes back at the wave break (not out for the raid): brokenReturnPct of its max HP, no statuses
    for (const s of S.stacks) if (s.out) {
      s.out = false; s.hp = Math.max(1, Math.ceil(s.maxHp * LEVERS.brokenReturnPct / 100)); s.wall = 0; s.st = {}; s.timer = 0; S.returned.push(s.id);
    }
    if (S.pulls >= LEVERS.pullsToFall) { S.phase = 'over'; S.result = { held: false, fell: true, pulls: S.pulls, hq: S.hq }; return; }
    if (S.hq <= 0) { S.phase = 'over'; S.result = { held: false, fell: true, lost: true, pulls: S.pulls, hq: S.hq }; return; }
    if (S.wave >= LEVERS.waves) { S.phase = 'over'; S.result = { held: S.pulls === 0, fell: false, pulls: S.pulls, hq: S.hq }; return; }
    if (H.closeAfterWave && S.wave === H.closeAfterWave) S.closed = board(S.layout).layout.closeRoute;
    if (H.moveIntelAfterWave && S.wave === H.moveIntelAfterWave) S.shifted = true;
  }

  // ------------------------------------------------------------------ moves
  function stackReachCells(S, op) {
    const B = board(S.layout), out = [];
    if (!op.perch) return out;
    const r = opReach(op);
    for (const c of B.stackCells) if (cheb(c, op.perch) <= r) out.push(c);
    return out;
  }
  function occupiedStack(S, c, exceptId) { return S.stacks.some(function (s) { return s.cell && eq(s.cell, c) && s.id !== exceptId; }); }
  function splitOptions(op) {
    const ts = TYPES.filter(function (t) { return op.kit[t]; });
    const res = [];
    (function rec(i, cur) {
      if (i === ts.length) { res.push(cur.slice()); return; }
      for (let n = 0; n <= op.kit[ts[i]]; n++) { cur.push(n); rec(i + 1, cur); cur.pop(); }
    })(0, []);
    const total = ts.reduce(function (a, t) { return a + op.kit[t]; }, 0);
    return res.filter(function (c) { const s = c.reduce(function (a, b) { return a + b; }, 0); return s < total; })
      .map(function (c) { const p = {}; ts.forEach(function (t, i) { p[t] = c[i]; }); return p; });
  }
  function splitText(p) { return Object.keys(p).map(function (t) { return t + '=' + p[t]; }).join(','); }

  /** Every legal move: [{text, kind, ...}] in a fixed order. only = a kind ('bonus' covers talent and split too) to build just that part. */
  function legalMoves(S, only) {
    const wantAny = function (ks) { return !only || ks.indexOf(only) >= 0; };
    const M = [];
    if (S.phase === 'over') return M;
    const B = board(S.layout);
    if (S.wave === 0 && wantAny(['bonus', 'talent', 'split'])) {
      if (!S.bought.bot && S.credits >= LEVERS.botCost) M.push({ kind: 'bonus', what: 'bot', text: 'bonus bot' });
      if (!S.bought.boost && S.credits >= LEVERS.boostCost) for (const t of TYPES) M.push({ kind: 'bonus', what: 'boost', type: t, text: 'bonus boost ' + t });
      if (!S.bought.car && S.credits >= LEVERS.carCost) M.push({ kind: 'bonus', what: 'car', text: 'bonus car' });
      for (const op of S.crew) if (pendingTalents(op) > 0) for (const t of talentOptions(op)) M.push({ kind: 'talent', op: op.id, talent: t, text: 'talent ' + op.id + ' ' + t });
      for (const op of S.crew) if (op.lv >= 3) for (const p of splitOptions(op)) M.push({ kind: 'split', op: op.id, pieces: p, text: 'split ' + op.id + ' ' + splitText(p) });
    }
    if (wantAny(['perch'])) for (const op of S.crew) for (const c of B.perches) {
      if (S.crew.some(function (o) { return o.perch && eq(o.perch, c) && o.id !== op.id; })) continue;
      if (op.perch && eq(op.perch, c)) continue;
      M.push({ kind: 'perch', op: op.id, cell: c, text: 'perch ' + op.id + ' ' + key(c) });
    }
    if (wantAny(['stack'])) for (const op of S.crew) {
      if (!op.perch) continue;
      const cells = stackReachCells(S, op);
      for (const s of S.stacks) {
        if (s.op !== op.id || s.out || !sumPieces(s.pieces)) continue;
        for (const c of cells) {
          if (occupiedStack(S, c, s.id) || (s.cell && eq(s.cell, c))) continue;
          M.push({ kind: 'stack', stack: s.id, cell: c, text: 'stack ' + s.id + ' ' + key(c) });
        }
      }
    }
    if (S.bought.car && wantAny(['car'])) {
      for (const c of B.stackCells) if (B.ch(c) !== ':' && !(S.car && eq(S.car, c)) && carLegalAt(S, c, S.wave)) M.push({ kind: 'car', cell: c, text: 'car ' + key(c) });
      if (S.car) M.push({ kind: 'car', cell: null, text: 'car off' });
    }
    if (wantAny(['send'])) M.push({ kind: 'send', text: 'send' });
    return M;
  }

  /** Apply a move given as its text or its index in legalMoves(). Returns {ok, error?, log?, frames?}. */
  function applyMove(S, move, withFrames) {
    const word = typeof move === 'string' ? move.trim().split(' ')[0] : '';
    const M = legalMoves(S, ['bonus', 'talent', 'split', 'perch', 'stack', 'car', 'send'].indexOf(word) >= 0 ? word : undefined);
    let m = null;
    if (typeof move === 'number' || /^\d+$/.test(String(move))) m = M[Number(move) - 1];
    else m = M.find(function (q) { return q.text === String(move).trim(); });
    if (!m) return { ok: false, error: 'not a legal move: ' + move };
    if (m.kind === 'bonus') {
      if (m.what === 'bot') {
        S.credits -= LEVERS.botCost; S.bought.bot = true;
        addOp(S, { id: 'bot', cls: 'BOT', lv: 1, talents: [], perch: null, kit: { ATTACK: 1, DEFEND: 1 } });
      } else if (m.what === 'boost') { S.credits -= LEVERS.boostCost; S.bought.boost = m.type; }
      else { S.credits -= LEVERS.carCost; S.bought.car = true; }
    } else if (m.kind === 'talent') {
      const op = opById(S, m.op); op.talents.push(m.talent);
      unplaceOutOfReach(S, op);
    } else if (m.kind === 'split') {
      const op = opById(S, m.op), a = S.stacks.find(function (s) { return s.id === op.id + 'a'; }), b = S.stacks.find(function (s) { return s.id === op.id + 'b'; });
      const pa = {}, pb = {};
      for (const t of TYPES) if (op.kit[t]) { pb[t] = m.pieces[t] || 0; pa[t] = op.kit[t] - pb[t]; }
      const na = mkStack(op.id, 0, pa), nb = mkStack(op.id, 1, pb);
      Object.assign(a, na); Object.assign(b, nb);
    } else if (m.kind === 'perch') {
      const op = opById(S, m.op); op.perch = m.cell; unplaceOutOfReach(S, op);
    } else if (m.kind === 'stack') {
      S.stacks.find(function (s) { return s.id === m.stack; }).cell = m.cell;
    } else if (m.kind === 'car') {
      S.car = m.cell;
    } else if (m.kind === 'send') {
      const r = playWave(S, withFrames);
      S.wavePulls.push(r.pulls); S.lastRecap = r.recap;
      endWave(S);
      return { ok: true, log: r.log, frames: r.frames, pulls: r.pulls, ticks: r.ticks, sent: true, recap: r.recap };
    }
    return { ok: true, log: [] };
  }
  function unplaceOutOfReach(S, op) {
    for (const s of S.stacks) {
      if (s.op !== op.id || !s.cell) continue;
      if (!op.perch || cheb(op.perch, s.cell) > opReach(op)) s.cell = null;
    }
  }

  // ------------------------------------------------------------------ stats shown to the player (corp included)
  /** Every stat of a corp unit kind at a Heat, as numbers plus one status line. */
  function unitStats(kind, heat, w) {
    const D = UNITS[kind], st = [];
    if (D.heal) st.push('heals ' + D.heal + ' every ' + D.healEvery + ' tick' + (D.healEvery > 1 ? 's' : ''));
    if (D.statusEvery) st.push((kind === 'J' && heat >= LEVERS.jammerHaywireHeat ? 'HAYWIRE' : D.status) + ' every ' + D.statusEvery + ' ticks');
    if (kind === 'S' && heat >= LEVERS.shieldCorrodeHeat) st.push('CORRODE on the wall it hits');
    if (D.dmg === 0) st.push('chips a blocking wall ' + LEVERS.wallBreakDmg);
    return { name: D.name, hp: Math.ceil(D.hp * LEVERS.heatMult[heat] * LEVERS.waveMult[heat][w || 0]), dmg: D.dmg, armor: D.armor, moveEvery: D.moveEvery, cls: D.cls, status: st.join('; ') || 'none' };
  }
  /** Incoming wave totals: units, total HP, damage per tick (sum of the units' damage). No outcome is predicted. */
  function waveSummary(S, w) {
    const u = wavePlan(S, w == null ? S.wave : w);
    return { n: u.length, hp: u.reduce(function (a, q) { return a + q.hp; }, 0), dmg: u.reduce(function (a, q) { return a + UNITS[q.kind].dmg; }, 0) };
  }
  /** Our placed stacks: damage per tick (ATTACK value x hit damage), total wall, total HP. */
  function stackSummary(S) {
    computeEff(S);
    const r = { dmg: 0, walls: 0, hp: 0, placed: 0 };
    for (const s of S.stacks) if (s.cell && !s.out) { r.placed++; r.dmg += s.eff.v.ATTACK > 0 ? s.eff.v.ATTACK * LEVERS.attackDmg : LEVERS.sidearmDmg; r.walls += s.eff.wallMax; r.hp += s.hp; }
    return r;
  }
  /** Threat overlay: for each cell, how many units of the next wave walk through it (a unit counts once per cell). */
  function threat(S, w) {
    const t = {};
    for (const u of wavePlan(S, w == null ? S.wave : w)) {
      const seen = {};
      for (const c of u.path) { const k = key(c); if (!seen[k]) { seen[k] = 1; t[k] = (t[k] || 0) + 1; } }
    }
    return t;
  }
  /** Bucket of a threat count for the tint: 0 none, 1 = 1-2, 2 = 3-4, 3 = 5+. */
  function threatBucket(n) { return n <= 0 ? 0 : n <= 2 ? 1 : n <= 4 ? 2 : 3; }

  // ------------------------------------------------------------------ text board (CLI)
  function renderBoard(S) {
    const B = board(S.layout), rows = [];
    const arrows = {};
    if (S.phase !== 'over') {
      for (const u of wavePlan(S, S.wave)) for (let i = 0; i + 1 < u.path.length; i++) {
        const a = u.path[i], b = u.path[i + 1], ch = b[0] > a[0] ? '>' : b[0] < a[0] ? '<' : b[1] > a[1] ? 'v' : '^';
        if (!arrows[key(a)]) arrows[key(a)] = ch;
      }
    }
    const letters = 'abcdefghij';
    let head = '    ';
    for (let x = 0; x < B.w; x++) head += (x % 10) + ' ';
    rows.push(head);
    for (let y = 0; y < B.h; y++) {
      let line = (y < 10 ? ' ' : '') + y + '  ';
      for (let x = 0; x < B.w; x++) {
        const c = [x, y], k = B.ch(c);
        let g = k;
        if (S.shifted && eq(c, B.layout.intelShift.from)) g = '.';
        if (S.shifted && eq(c, B.layout.intelShift.to)) g = 'I';
        if ((g === '.') && arrows[key(c)]) g = arrows[key(c)];
        if (k === '=' && arrows[key(c)]) g = arrows[key(c)] === 'v' ? 'V' : arrows[key(c)] === '^' ? 'Z' : arrows[key(c)];
        if (k === ':' && arrows[key(c)]) g = arrows[key(c)] === 'v' ? 'u' : arrows[key(c)] === '^' ? 'n' : ':';
        if (B.isRoof(c) && B.perches.some(function (p) { return eq(p, c); })) g = k === '#' ? '+' : '*';
        const op = S.crew.find(function (o) { return o.perch && eq(o.perch, c); });
        if (op) g = op.id === 'bot' ? 'B' : op.id[1];
        const st = S.stacks.find(function (s) { return s.cell && eq(s.cell, c); });
        if (st) { const idx = S.crew.findIndex(function (o) { return o.id === st.op; }); g = st.out ? 'x' : (st.slot ? letters[idx].toUpperCase() : letters[idx]); }
        if (S.car && eq(S.car, c)) g = '@';
        line += g + ' ';
      }
      rows.push(line);
    }
    return rows.join('\n');
  }

  function resetBoards() { for (const k of Object.keys(boardCache)) delete boardCache[k]; for (const k of Object.keys(pathCache)) delete pathCache[k]; for (const k of Object.keys(infoCache)) delete infoCache[k]; }
  return { resetBoards: resetBoards, retreatTicks: retreatTicks, kitFor: kitFor, LEVERS: LEVERS, UNITS: UNITS, CLASSES: CLASSES, HEATS: HEATS, TYPES: TYPES, STATUSES: STATUSES,
    mulberry32: mulberry32, clone: clone, cheb: cheb, key: key, board: board, routePath: routePath, routeLegal: routeLegal,
    stepOk: stepOk, laneShiftPath: laneShiftPath, newRaid: newRaid, legalMoves: legalMoves, applyMove: applyMove, wavePlan: wavePlan, waveCount: waveCount,
    carLegalAt: carLegalAt, renderBoard: renderBoard, computeEff: computeEff, playWave: playWave, endWave: endWave,
    applyStatus: applyStatus, opById: opById, pendingTalents: pendingTalents, opReach: opReach, sumPieces: sumPieces,
    splitOptions: splitOptions, hashLog: hashLog, layouts: LAY, spots: spots, endsAtFirstSpot: endsAtFirstSpot,
    waveRoads: waveRoads, talentOptions: talentOptions, unitStats: unitStats, waveSummary: waveSummary,
    stackSummary: stackSummary, roadStats: roadStats, threat: threat, threatBucket: threatBucket };
});
