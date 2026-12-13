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
    // R6: the board is 28 x 28 (routes of 20 to 30 cells), so the clock is about twice as long as on the old 14 x 14 board.
    retreatTicks: { 25: [56, 60, 64], 50: [56, 60, 64], 75: [56, 60, 64], 100: [56, 60, 64] },
    stackBaseHp: 6, stackHpPerPiece: 2,
    playMs: 450, playMsFast: 225,   // page playback: milliseconds per tick, default and 2x
    brokenReturnPct: 50,   // a broken stack comes back at the next wave break with this % of its max HP
    attackDmg: 3,          // damage of one ATTACK hit; a stack makes (ATTACK value) hits per tick
    sidearmDmg: 1,         // designer 2026-12-12: a stack with no ATTACK piece still fires this per tick (0 = off)
    wallPerDefend: 12, wallRegen: 1, healPerValue: 2,
    statusInterval: 3, hackerInterval: 2, statusDur: 3, jamMax: 3,
    level5Mult: 1.5, helpBonus: 1,
    buffRange: 2,          // R6: an operative's buff reaches stacks within this many cells (Chebyshev) of its roof
    stackRange: 2,         // R6: a stack attacks / heals / applies status within this many cells
    rangeTalent: { wide: { range: 1, power: -1 }, tight: { range: -1, power: 2 } },   // R6 talents: +1 range -1 power / -1 range +2 power
    wallPerPower: 3,       // one point of range-talent power = this much wall HP (DEFEND), 1 heal (HEAL), -1 tick of the status interval (STATUS), 1 damage per hit (ATTACK)
    toolCosts: { roadblock: 2, car: 3, slow: 2 },   // one-raid bonus prices of the funnel tools
    carDmg: 2, slowFactor: 2, slowRadius: 1,        // Burning Car damage per tick to adjacent units; slow zone: units move every slowFactor-th tick, radius in cells
    signatureTool: { SAPPER: 'roadblock', GUNNER: 'car', HACKER: 'slow' },   // R6: a class in the crew brings one of this funnel tool for free
    // R7 (BR8): counter cycle DEFEND > ATTACK > HEAL > STATUS > DEFEND. A hit of the type that beats the target's type deals x counterWin, of the type
    // that is beaten x counterLose; a blended target takes the best multiplier for the attacker among its types; bosses are neutral both ways.
    counterWin: 2, counterLose: 0.5,
    // R7 cross-operative synergies (stacks within synRange of one another, any operatives of the class named; a pair may be two stacks of one operative)
    synRange: 2, synWallPct: 50,    // SAPPER walls: each wall max grows by this % of the partner's wall max
    synMark: 2,                     // HACKER STATUS + GUNNER ATTACK: the status also applies MARK of this size, the ATTACK consumes it
    synFixRegen: 2,                 // FIXER HEAL beside any stack: that stack's wall regrows this much more per tick (and the heal refills walls)
    synDurBonus: 1,                 // HACKER STATUS beside another HACKER STATUS: timed statuses last this many ticks longer
    synCover: 1,                    // GUNNER ATTACK within range of a live SAPPER wall: +this per hit
    creditsDefault: 7, botCost: 4, boostCost: 3, boostAmount: 1,
    wallBreakDmg: 1,       // Medic / Jammer (no attack) chip a blocking wall for this much (prevents dead stalls)
    mark: 1, virus: 1, toxin: 1, exposed: 1, weakened: 1, thornsBase: 1, wallTalent: 3, thornsTalent: 1,
    shieldCorrodeHeat: 75,   // from this Heat the Shield also puts CORRODE on the wall it hits
    jammerHaywireHeat: 75,   // from this Heat the Jammer applies HAYWIRE instead of JAM
    multiSpotHeat: 50,     // from this Heat each wave's routes end at 2 or more different intel spots
    roadsPerWave: { 25: 1, 50: 2, 75: 2, 100: 3 },   // R6: entries (approach roads) each wave uses, 1 to 3, drawn from the layout's entries
    heatMult: { 25: 3.5, 50: 2.8, 75: 5.8, 100: 5.6 },   // R7 (BR8): retuned for counters + synergies + the bigger waves, to the designer targets (smart bot, own bonuses: ~75 % held at Heat 25 / 50, ~60 % at 75 / 100). Was 1.0 / 0.9 / 2.05 / 3.5 (R5)
    waveMult: { 25: [1, 1, 1.1], 50: [1.3, 1.5, 1.4], 75: [1, 1, 1], 100: [1, 1.1, 1.3] },   // unit HP x this per wave (wave 3 is the peak)
    defenders: { 25: 1, 50: 2, 75: 3, 100: 4 },
    soloNeedsAttack: true,   // R7: with one defender the FIXER (no ATTACK piece below level 3) sits out and the next class defends
    crewLevels: { 25: [1, 2], 50: [3, 3], 75: [2, 4], 100: [3, 5] }
  };
  const TYPES = ['ATTACK', 'DEFEND', 'HEAL', 'STATUS'];
  // Corp units. cls: 'small' may use alleys, 'big' may not, 'boss' ignores the alley rule.
  const UNITS = {
    B: { name: 'Breacher', types: ['ATTACK'], hp: 6, dmg: 2, armor: 0, moveEvery: 1, range: 1, cls: 'small', hit: 'ATTACK' },
    S: { name: 'Shield', types: ['DEFEND'], hp: 12, dmg: 1, armor: 1, moveEvery: 2, range: 1, cls: 'small', hit: 'DEFEND' },
    M: { name: 'Medic drone', types: ['HEAL'], hp: 5, dmg: 0, armor: 0, moveEvery: 1, range: 1, cls: 'small', hit: 'HEAL', heal: 2, healEvery: 1 },
    J: { name: 'Jammer', types: ['STATUS'], hp: 5, dmg: 0, armor: 0, moveEvery: 1, range: 1, cls: 'small', hit: 'STATUS', statusEvery: 3, status: 'JAM' },
    T: { name: 'Tank', types: ['ATTACK', 'DEFEND'], hp: 18, dmg: 3, armor: 1, moveEvery: 2, range: 1, cls: 'big', hit: 'ATTACK' },
    X: { name: 'Boss', types: ['ATTACK', 'DEFEND', 'HEAL', 'STATUS'], hp: 60, dmg: 3, armor: 1, moveEvery: 2, range: 1, cls: 'boss', hit: null,
         heal: 2, healEvery: 2, statusEvery: 3, status: 'CORRODE' }
  };
  // Operative classes: kit per level, buff on stacks in reach, the two talents (pick 1 of 2 at level 2 and again at 4).
  const CLASSES = {
    GUNNER: { main: 'ATTACK', kit: { ATTACK: 2 }, l3: 'ATTACK', talents: ['reach', 'mark', 'wide', 'tight'] },
    SAPPER: { main: 'DEFEND', kit: { DEFEND: 1, ATTACK: 1 }, l3: 'DEFEND', talents: ['wall', 'thorns', 'wide', 'tight'] },
    FIXER: { main: 'HEAL', kit: { HEAL: 1, DEFEND: 1 }, l3: 'ATTACK', talents: ['cure', 'heal', 'wide', 'tight'] },
    // HACKER talents come in tiers: the level-2 pick is VIRUS or TOXIN (replaces JAM), the level-4 pick is EXPOSED or
    // WEAKENED (applied on top). Other classes pick any of their two at either level.
    HACKER: { main: 'STATUS', kit: { STATUS: 1, ATTACK: 1 }, l3: 'STATUS', talents: ['virus', 'toxin', 'exposed', 'weakened', 'wide', 'tight'],
      tiers: [['virus', 'toxin', 'wide', 'tight'], ['exposed', 'weakened', 'wide', 'tight']] }
  };
  const CLASS_ORDER = ['GUNNER', 'SAPPER', 'FIXER', 'HACKER'];
  // Authored strike profile per Heat mark: roads used, and the 3 waves (unit letters, spawn order).
  const HEATS = {
    // R7: authored mixes that reward a counter. M (HEAL) units burn under ATTACK, S (DEFEND) units under STATUS (virus) and HEAL sidearms are
    // worthless against them while ATTACK stacks hit them at half, J (STATUS) units crack walls and lose to HEAL, B (ATTACK) bounce off DEFEND walls.
    25: { waves: ['BBBBB', 'BBBMMB', 'BBBBBBB'] },
    50: { waves: ['BBBBMM', 'BBBSSM', 'BBBBBMJ'] },
    75: { waves: ['BBBSSMM', 'BBSSSMJJ', 'BBBSSSMJT'] },
    100: { waves: ['BBBBSSSMM', 'BBBSSSMMJJ', 'BBBTTSSSMJX'], closeAfterWave: 1, moveIntelAfterWave: 2 }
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

  // ---- counter cycle (R7): BEATS[a] = the type a beats; DEFEND > ATTACK > HEAL > STATUS > DEFEND
  const BEATS = { DEFEND: 'ATTACK', ATTACK: 'HEAL', HEAL: 'STATUS', STATUS: 'DEFEND' };
  /** The type that beats t (the counter to t). */
  function counterOf(t) { return TYPES.find(function (a) { return BEATS[a] === t; }); }
  /** Multiplier of one hit of type src on a target made of the types tgt (a blended target takes the best for the attacker).
   *  src null (a boss's hit) or tgt null (the boss as a target) = neutral, 1. */
  function counterMult(src, tgt) {
    if (!src || !tgt || !tgt.length) return 1;
    let best = 0;
    for (const t of tgt) { const m = BEATS[src] === t ? LEVERS.counterWin : BEATS[t] === src ? LEVERS.counterLose : 1; if (m > best) best = m; }
    return best;
  }
  /** Damage n of type src scaled by the counter multiplier (rounded, at least 1). */
  function scaleHit(n, src, tgt) { const m = counterMult(src, tgt); return m === 1 ? n : Math.max(1, Math.round(n * m)); }
  /** The types a stack is made of (pieces > 0). */
  function stackTypes(s) { return TYPES.filter(function (t) { return (s.pieces[t] || 0) > 0; }); }
  /** Type of the sidearm shot of a stack without ATTACK: its main piece type (DEFEND, HEAL, STATUS in that order). */
  function sidearmType(s) { return ['DEFEND', 'HEAL', 'STATUS'].find(function (t) { return (s.pieces[t] || 0) > 0; }) || 'ATTACK'; }
  /** The types of a corp unit as a target (a boss has none: neutral). */
  function unitTypes(u) { return u.kind === 'X' ? null : u.def.types; }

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
    B.entries = L.entries ? L.entries.map(function (c) { return c.slice(); }) : []; B.intel = []; B.perches = []; B.stackCells = [];
    B.stackSet = {}; B.perchSet = {};
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const c = [x, y], k = B.ch(c);
      if (k === 'E' && !L.entries) B.entries.push(c);
      if (k === 'I') B.intel.push(c);
      if (B.isGround(c) && k !== 'E' || k === ':') { B.stackCells.push(c); B.stackSet[key(c)] = 1; }
    }
    // R6: a perch is any roof cell that touches a road, alley or overpass (8 neighbours); stacks no longer need to be near it
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const c = [x, y];
      if (!B.isRoof(c)) continue;
      let adj = false;
      for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) if ((dx || dy) && B.isWalk([x + dx, y + dy])) adj = true;
      if (adj) { B.perches.push(c); B.perchSet[key(c)] = 1; }
    }
    /** The other lane of a two-lane road cell (the roadblock closes both lanes of a cross-section); an alley cell is its own pair;
     *  null in an intersection, beside an entry / intel spot or on the overpass (a roadblock cannot stand there). */
    B.pair = function (c) {
      const k = B.ch(c);
      if (k === ':') return c.slice();
      if (k !== '.') return null;
      const g = function (x, y) { const q = B.ch([x, y]); return q === '.' || q === 'I' || q === 'E'; };
      const x = c[0], y = c[1], hz = g(x - 1, y) && g(x + 1, y), vt = g(x, y - 1) && g(x, y + 1);
      if (hz === vt) return null;
      const cand = hz ? [[x, y - 1], [x, y + 1]] : [[x - 1, y], [x + 1, y]];
      for (const q of cand) if (B.ch(q) === '.') return q;
      return null;
    };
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
  function bfs(B, a, b, cls, ok) {
    const prev = {}; prev[key(a)] = null;
    const q = [a];
    for (let qi = 0; qi < q.length; qi++) {
      const c = q[qi];
      if (eq(c, b)) break;
      for (const d of DIRS) {
        const n = [c[0] + d[0], c[1] + d[1]];
        if (key(n) in prev || !stepOk(B, c, n, cls) || (ok && !ok(n))) continue;
        prev[key(n)] = c; q.push(n);
      }
    }
    if (!(key(b) in prev)) return null;
    const out = []; let c = b;
    while (c) { out.unshift(c); c = prev[key(c)]; }
    return out;
  }
  /** Shortest legal path a -> goal for a unit class, never through a blocked cell ({key: 1}). Cost: 100 per step, 1 per turn, so the
   *  shortest route wins and, among those, the one with the fewest turns; remaining ties go to the first state found (heap order
   *  by cost, then insertion order), so the result is deterministic. Null when the goal cannot be reached. */
  function findPath(B, a, goal, cls, blocked) {
    const W = B.w, dist = {}, prev = {}, heap = [];
    let seq = 0;
    function less(p, q) { return p[0] < q[0] || (p[0] === q[0] && p[1] < q[1]); }
    function push(it) {
      heap.push(it); let i = heap.length - 1;
      while (i > 0) { const p = (i - 1) >> 1; if (less(heap[i], heap[p])) { const t = heap[i]; heap[i] = heap[p]; heap[p] = t; i = p; } else break; }
    }
    function pop() {
      const top = heap[0], last = heap.pop();
      if (heap.length) {
        heap[0] = last; let i = 0;
        for (;;) {
          const l = 2 * i + 1, r = l + 1; let m = i;
          if (l < heap.length && less(heap[l], heap[m])) m = l;
          if (r < heap.length && less(heap[r], heap[m])) m = r;
          if (m === i) break;
          const t = heap[i]; heap[i] = heap[m]; heap[m] = t; i = m;
        }
      }
      return top;
    }
    for (let d = 0; d < 4; d++) { const id = (a[1] * W + a[0]) * 4 + d; dist[id] = 0; push([0, seq++, id]); }
    while (heap.length) {
      const it = pop(), cost = it[0], id = it[2];
      if (cost > dist[id]) continue;
      const d = id % 4, cell = id >> 2, c = [cell % W, Math.floor(cell / W)];
      if (eq(c, goal)) {
        const out = [c]; let p = id;
        while (p in prev) { p = prev[p]; const q = p >> 2; out.unshift([q % W, Math.floor(q / W)]); }
        return out;
      }
      for (let nd = 0; nd < 4; nd++) {
        const n = [c[0] + DIRS[nd][0], c[1] + DIRS[nd][1]];
        if (n[0] < 0 || n[1] < 0 || n[0] >= W || n[1] >= B.h || blocked[key(n)] || !stepOk(B, c, n, cls)) continue;
        const nc = cost + 100 + (nd !== d ? 1 : 0), nid = (n[1] * W + n[0]) * 4 + nd;
        if (!(nid in dist) || nc < dist[nid]) { dist[nid] = nc; prev[nid] = id; push([nc, seq++, nid]); }
      }
    }
    return null;
  }
  // ---- lane change (R5): roads are two lanes wide; the other lane of a road is the cell beside, on the same surface
  function surface(B, c) { const k = B.ch(c); return k === '=' ? '=' : (k === '.' || k === 'I' || k === 'E') ? 'g' : ''; }
  function perpsOf(a, b) {
    const dx = b[0] - a[0], dy = b[1] - a[1];
    return [[-dy, dx], [dy, -dx]];
  }
  /** The route of a unit blocked at index i, moved one lane over: step to the cell beside it, then follow the route
   *  shifted by the same offset (cells that are not road on the new lane are bridged back to the old route; the end
   *  is always the original intel cell). Null if the other lane is not open: isOpen(cell) says no live wall / closed tool there.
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
        if (surface(B, s) !== sf || !isOpen(s) || !stepOk(B, last, s, cls) || Math.abs(last[0] - s[0]) + Math.abs(last[1] - s[1]) !== 1) break;
        out.push(s); last = s;
      }
      // not shifted any further: bridge to the old route cell (or to the end), then follow it
      const rest = j < path.length - 1 ? path[j] : end;
      if (!eq(last, rest)) { const br = bfs(B, last, rest, cls, isOpen); if (!br) return null; for (let k = 1; k < br.length; k++) out.push(br[k]); }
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
  const pathCache = {};
  let pathCacheN = 0;
  /** The route of a unit of class cls from entry to its intel spot (R6: computed, not authored): the shortest legal path that
   *  avoids the blocked cells ({key: 1}: roadblocks, Burning Cars, the boss's closed road), cut at the FIRST live intel spot it reaches
   *  (a unit pulls at the first spot it reaches). Memoised; callers must not mutate the returned list. Null if the spot is unreachable. */
  function routeFor(layoutId, entry, spot, cls, blocked, shifted) {
    const bk = Object.keys(blocked).sort().join(';');
    const ck = layoutId + '|' + key(entry) + '|' + key(spot) + '|' + cls + '|' + bk + '|' + (shifted ? 1 : 0);
    if (ck in pathCache) return pathCache[ck];
    if (pathCacheN > 30000) { for (const k of Object.keys(pathCache)) delete pathCache[k]; pathCacheN = 0; }
    const B = board(layoutId), goal = shifted ? shiftedIntel(B.layout, spot) : spot;
    let p = findPath(B, entry, goal, cls, blocked);
    if (p) {
      const live = spots(layoutId, shifted);
      for (let i = 0; i < p.length - 1; i++) if (live.some(function (c) { return eq(c, p[i]); })) { p = p.slice(0, i + 1); break; }
    }
    pathCacheN++;
    return (pathCache[ck] = p);
  }
  // shape check used by checks.js: every step legal for the class, orthogonal, entry on the board edge or a layout entry, ends on an intel cell
  function routeLegal(layoutId, path, cls) {
    const B = board(layoutId);
    if (!path || path.length < 2) return false;
    const e = path[0];
    if (!B.entries.some(function (q) { return eq(q, e); }) && !(e[0] === 0 || e[1] === 0 || e[0] === B.w - 1 || e[1] === B.h - 1)) return false;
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
    // R7 (BR8): a LONE defender must be able to hurt something. A level 1-2 FIXER (HEAL 1 + DEFEND 1, no ATTACK) alone could not kill a Breacher
    // and fell in about 1 raid in 4 at Heat 25 whatever the player did (the bots' "falls" at Heat 25 were this, not placement): it sits out instead.
    if (n === 1 && LEVERS.soloNeedsAttack && order[0] === 'FIXER') { order[0] = order[1]; order[1] = 'FIXER'; }
    const S = { v: 1, seed: seed, heat: heat, layout: layout, hq: opts.hq == null ? LEVERS.hqMax : opts.hq, pulls: 0,
      wave: 0, phase: 'plan', result: null, credits: opts.credits == null ? LEVERS.creditsDefault : opts.credits,
      bought: { bot: false, boost: null, car: false, roadblock: false, slow: false }, tools: [], closed: null, shifted: false, wavePulls: [],
      crew: [], stacks: [], sit: null, hash: 2166136261, roads: waveRoads(layout, heat, seed) };
    for (let i = 0; i <= n; i++) {
      const cls = order[i % 4], lv = lr[0] + Math.floor(rng() * (lr[1] - lr[0] + 1));
      const op = { id: i < n ? 'o' + (i + 1) : 'sit', cls: cls, lv: lv, talents: [], perch: null, kit: kitFor(cls, lv) };
      if (i < n) addOp(S, op); else S.sit = { id: 'sit', cls: cls, lv: lv };
    }
    return S;
  }
  const distCache = {};
  /** Unblocked shortest-path length from an entry to a spot for a small unit (cached; used to pick each road's intel spot). */
  function distTo(layoutId, entry, spot) {
    const ck = layoutId + '|' + key(entry) + '|' + key(spot);
    if (!(ck in distCache)) { const p = findPath(board(layoutId), entry, spot, 'small', {}); distCache[ck] = p ? p.length : 1e9; }
    return distCache[ck];
  }
  function letterId(i) { return String.fromCharCode(65 + i); }
  /** The roads (approach roads) of a layout: an entry and, on the lab fixtures, an authored intel spot. */
  function roadPool(L) {
    if (L.routes) return L.routes.map(function (r) { return { id: r.id, entry: r.entry, spot: r.intel }; });
    return L.entries.map(function (e, i) { return { id: letterId(i), entry: e, spot: null }; });
  }
  /** R6: the roads each wave uses: 1 to 3 entries (LEVERS.roadsPerWave) drawn from the layout's entries, each with the intel spot its
   *  units walk to (the nearest live spot by path, sometimes the second nearest; from Heat LEVERS.multiSpotHeat the roads end at
   *  two or more DIFFERENT spots). Seeded; a wave never repeats the previous wave's entry set. Returns, per wave, [{id, entry, spot}]. */
  function waveRoads(layoutId, heat, seed) {
    const B = board(layoutId), L = B.layout, pool = roadPool(L);
    let h = 2166136261;
    for (const ch of layoutId) { h ^= ch.charCodeAt(0); h = Math.imul(h, 16777619) >>> 0; }
    const rng = mulberry32((seed * 15485863 + heat * 101 + h) | 0);
    const k = Math.min(LEVERS.roadsPerWave[heat], pool.length), out = [], H = HEATS[heat];
    for (let w = 0; w < LEVERS.waves; w++) {
      let pick = null;
      for (let tries = 0; tries < 8; tries++) {
        const idx = pool.map(function (_, i) { return i; });
        for (let i = idx.length - 1; i > 0; i--) { const j = Math.floor(rng() * (i + 1)); const t = idx[i]; idx[i] = idx[j]; idx[j] = t; }
        pick = idx.slice(0, k).sort(function (a, b) { return a - b; });
        if (!w || pick.map(function (i) { return pool[i].id; }).join() !== out[w - 1].map(function (r) { return r.id; }).join()) break;
      }
      const roads = pick.map(function (i) { return { id: pool[i].id, entry: pool[i].entry.slice(), spot: pool[i].spot ? pool[i].spot.slice() : null }; });
      if (!L.routes) {
        const live = spots(layoutId, H.moveIntelAfterWave != null && w >= H.moveIntelAfterWave);
        const none = {};
        for (const r of roads) {
          const ds = live.map(function (c, i) { return { c: c, i: i, d: distTo(layoutId, r.entry, c) }; })
            .sort(function (a, b) { return a.d - b.d || a.i - b.i; });
          r.spot = ds[(ds.length > 1 && rng() < 0.3) ? 1 : 0].c.slice();
          r.ds = ds;
        }
        if (heat >= LEVERS.multiSpotHeat && roads.length > 1) {
          // the units must END (at the first live spot their shortest path reaches) at 2 or more different cells, for every unit class in the wave
          const shw = H.moveIntelAfterWave != null && w >= H.moveIntelAfterWave, blk = {};
          if (H.closeAfterWave != null && w >= H.closeAfterWave) for (const c of (L.closeCells || [])) blk[key(c)] = 1;
          const nEnds = function () {
            const e = {};
            for (let i = 0; i < H.waves[w].length; i++) {
              const p = routeFor(layoutId, roads[i % roads.length].entry, roads[i % roads.length].spot, UNITS[H.waves[w][i]].cls, blk, shw);
              if (p) e[key(p[p.length - 1])] = 1;
            }
            return Object.keys(e).length;
          };
          for (let ri = roads.length - 1; ri >= 0 && nEnds() < 2; ri--) for (const alt of roads[ri].ds) {
            const keep = roads[ri].spot; roads[ri].spot = alt.c.slice();
            if (nEnds() >= 2) break;
            roads[ri].spot = keep;
          }
        }
        for (const r of roads) delete r.ds;
      }
      out.push(roads);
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
  function opReach(op) { return LEVERS.buffRange + (op.cls === 'GUNNER' ? talentCount(op, 'reach') : 0); }

  // ------------------------------------------------------------------ waves and funnel tools
  /** Cells no unit may enter in wave w: roadblock and Burning Car cells, plus the road the Heat 100 boss closes (from its wave on). */
  function blockedCells(S, w, extra) {
    const m = {}, B = board(S.layout), H = HEATS[S.heat];
    for (const t of S.tools) if (t.kind !== 'slow') for (const c of t.cells) m[key(c)] = 1;
    if (H.closeAfterWave != null && w >= H.closeAfterWave) for (const c of (B.layout.closeCells || [])) m[key(c)] = 1;
    for (const c of extra || []) m[key(c)] = 1;
    return m;
  }
  function shiftedAt(S, w) { const H = HEATS[S.heat]; return H.moveIntelAfterWave != null && w >= H.moveIntelAfterWave; }
  /** The units of wave w with their exact routes (shortest legal path from the road's entry to its intel spot, tools applied). */
  function wavePlan(S, w) {
    const H = HEATS[S.heat], str = H.waves[w], roads = S.roads[w];
    const mult = LEVERS.heatMult[S.heat] * LEVERS.waveMult[S.heat][w], units = [], perEntry = {};
    const blocked = blockedCells(S, w), sh = shiftedAt(S, w);
    for (let i = 0; i < str.length; i++) {
      const kind = str[i], U = UNITS[kind], road = roads[i % roads.length];
      const path = routeFor(S.layout, road.entry, road.spot, U.cls, blocked, sh);
      if (!path) throw new Error('no path for unit ' + (i + 1) + ' of wave ' + (w + 1));
      const ek = key(path[0]); perEntry[ek] = (perEntry[ek] || 0) + 1;
      units.push({ id: 'u' + (i + 1), kind: kind, road: road.id, cls: U.cls, path: path, detoured: false,
        spawn: perEntry[ek], hp: Math.ceil(U.hp * mult) });
    }
    return units;
  }
  function waveCount(S, w) { return HEATS[S.heat].waves[w].length; }

  /** Funnel tools in stock: one per signature class in the crew (LEVERS.signatureTool) plus the one-raid bonus purchases. */
  function toolStock(S) {
    const st = { roadblock: 0, car: 0, slow: 0 }, seen = {};
    for (const o of S.crew) { const t = LEVERS.signatureTool[o.cls]; if (t && !seen[o.cls]) { seen[o.cls] = 1; st[t]++; } }
    for (const k of ['roadblock', 'car', 'slow']) if (S.bought[k]) st[k]++;
    return st;
  }
  function toolsLeft(S, kind) { return toolStock(S)[kind] - S.tools.filter(function (t) { return t.kind === kind; }).length; }
  /** The cells a tool of this kind placed at c would cover (null = cannot stand there). A roadblock closes the cell and its other lane
   *  (the cross-section of a two-lane road; an alley cell alone; not in an intersection). A Burning Car closes one cell. A slow zone
   *  covers the road / alley cells within LEVERS.slowRadius and closes nothing. */
  function toolCells(B, kind, c) {
    if (!B.stackSet[key(c)]) return null;
    if (kind === 'roadblock') { const p = B.pair(c); return p ? (eq(p, c) ? [c.slice()] : [c.slice(), p.slice()]) : null; }
    if (kind === 'car') return B.ch(c) === ':' ? null : [c.slice()];
    if (kind === 'slow') return B.stackCells.filter(function (q) { return cheb(q, c) <= LEVERS.slowRadius; }).map(function (q) { return q.slice(); });
    return null;
  }
  /** Every unit of every wave still to play keeps a path with `extra` cells also closed? (only units whose route crosses them are re-routed) */
  function pathsOk(S, extra) {
    const ex = {}; for (const c of extra) ex[key(c)] = 1;
    for (let w = S.wave; w < LEVERS.waves; w++) {
      const cur = blockedCells(S, w), nxt = blockedCells(S, w, extra), sh = shiftedAt(S, w), roads = S.roads[w], str = HEATS[S.heat].waves[w];
      for (let i = 0; i < str.length; i++) {
        const U = UNITS[str[i]], r = roads[i % roads.length], p = routeFor(S.layout, r.entry, r.spot, U.cls, cur, sh);
        if (!p) return false;
        if (p.some(function (c) { return ex[key(c)]; }) && !routeFor(S.layout, r.entry, r.spot, U.cls, nxt, sh)) return false;
      }
    }
    return true;
  }
  /** May a funnel tool of this kind be placed at c now (planning)? In stock, on a free road / alley cell, not an entry or intel spot,
   *  not under a stack, and every unit still keeps a path. */
  function toolLegalAt(S, kind, c) {
    if (S.phase === 'over' || S.wave >= LEVERS.waves || !(kind in LEVERS.toolCosts) || toolsLeft(S, kind) <= 0) return false;
    const B = board(S.layout), cells = toolCells(B, kind, c);
    if (!cells) return false;
    for (const q of cells) {
      if (B.ch(q) === 'I' || B.ch(q) === 'E') return false;
      if (S.stacks.some(function (s) { return s.cell && eq(s.cell, q); })) return false;
      if (kind !== 'slow' && S.tools.some(function (t) { return t.kind !== 'slow' && t.cells.some(function (z) { return eq(z, q); }); })) return false;
      if (kind !== 'slow' && (B.layout.closeCells || []).some(function (z) { return eq(z, q); })) return false;
    }
    if (kind === 'slow') return !S.tools.some(function (t) { return t.kind === 'slow' && eq(t.cell, c); });
    return pathsOk(S, cells);
  }
  /** Is cell c inside a slow zone? */
  function inSlow(S, c) { return S.tools.some(function (t) { return t.kind === 'slow' && t.cells.some(function (q) { return eq(q, c); }); }); }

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
      // R6 range talents (the operative's own stacks, wherever they stand): +1 range -1 power / -1 range +2 power, per pick
      let rng = LEVERS.stackRange, pd = 0;
      if (op) for (const t of ['wide', 'tight']) { const n = talentCount(op, t); rng += n * LEVERS.rangeTalent[t].range; pd += n * LEVERS.rangeTalent[t].power; }
      e.range = Math.max(1, rng); e.pd = pd;
      e.wallMax = v.DEFEND > 0 ? Math.max(1, LEVERS.wallPerDefend * v.DEFEND + e.wallBonus + LEVERS.wallPerPower * pd) : 0;
      if (v.STATUS > 0) e.interval = Math.max(1, e.interval - pd);
      e.regenBonus = 0; e.synMark = 0; e.durBonus = 0; e.cover = false; e.links = [];
      s.eff = e;
    }
    // R7 synergies: second pass, once every stack has its base stats
    S.links = synLinks(S);
    for (const L of S.links) {
      const a = S.stacks.find(function (q) { return q.id === L.a; }), b = S.stacks.find(function (q) { return q.id === L.b; });
      a.eff.links.push(L.id); b.eff.links.push(L.id);
      if (L.id === 'WALLS') {
        const wa = a.eff.wallMax, wb = b.eff.wallMax;
        a.eff.wallMax += Math.round(wb * LEVERS.synWallPct / 100); b.eff.wallMax += Math.round(wa * LEVERS.synWallPct / 100);
      } else if (L.id === 'MARKSHOT') a.eff.synMark = LEVERS.synMark;
      else if (L.id === 'MEND') { a.eff.healsWalls = true; b.eff.regenBonus = LEVERS.synFixRegen; }
      else if (L.id === 'LONGSTATUS') { a.eff.durBonus = LEVERS.synDurBonus; b.eff.durBonus = LEVERS.synDurBonus; }
      else if (L.id === 'COVER') a.eff.cover = true;
    }
  }
  /** The five cross-operative synergies (R7). Two stacks within LEVERS.synRange of each other (Chebyshev, placed, not broken):
   *  WALLS      two DEFEND stacks of SAPPERs: each wall max grows by synWallPct % of the partner's.
   *  MARKSHOT   a HACKER STATUS stack beside a GUNNER ATTACK stack: the status also applies MARK (synMark), the ATTACK consumes it.
   *  MEND       a FIXER HEAL stack beside any other stack: its heals refill walls; that stack's wall regrows synFixRegen more per tick.
   *  LONGSTATUS two HACKER STATUS stacks: timed statuses last synDurBonus ticks longer.
   *  COVER      a GUNNER ATTACK stack beside a SAPPER DEFEND stack with a live wall: +synCover damage per hit.
   *  Returns [{id, a, b, from: [x,y], to: [x,y]}] in a fixed order (the page draws them as link lines). */
  function synLinks(S) {
    const out = [], P = S.stacks.filter(function (q) { return q.cell && !q.out && sumPieces(q.pieces) > 0; });
    const cls = function (q) { const o = opById(S, q.op); return o ? o.cls : ''; };
    const near = function (p, q) { return p !== q && cheb(p.cell, q.cell) <= LEVERS.synRange; };
    const add = function (id, p, q) { out.push({ id: id, a: p.id, b: q.id, from: p.cell.slice(), to: q.cell.slice() }); };
    for (let i = 0; i < P.length; i++) for (let j = i + 1; j < P.length; j++) {
      const p = P[i], q = P[j];
      if (!near(p, q)) continue;
      if (p.pieces.DEFEND && q.pieces.DEFEND && cls(p) === 'SAPPER' && cls(q) === 'SAPPER') add('WALLS', p, q);
      if (p.pieces.STATUS && q.pieces.STATUS && cls(p) === 'HACKER' && cls(q) === 'HACKER') add('LONGSTATUS', p, q);
    }
    for (const p of P) for (const q of P) {
      if (!near(p, q)) continue;
      if (p.pieces.STATUS && cls(p) === 'HACKER' && q.pieces.ATTACK && cls(q) === 'GUNNER') add('MARKSHOT', p, q);   // a = the STATUS stack
      if (p.pieces.HEAL && cls(p) === 'FIXER') add('MEND', p, q);                                                   // a = the HEAL stack
      if (p.pieces.ATTACK && cls(p) === 'GUNNER' && q.pieces.DEFEND && cls(q) === 'SAPPER') add('COVER', p, q);      // a = the ATTACK stack
    }
    return out;
  }
  const SYN_IDS = ['WALLS', 'MARKSHOT', 'MEND', 'LONGSTATUS', 'COVER'];
  const SYN_INFO = {
    WALLS: 'two SAPPER walls: each wall max +50% of the partner\'s', MARKSHOT: 'HACKER status also MARKs; the GUNNER hit consumes it for +2',
    MEND: 'FIXER heals refill walls, beside it a wall regrows +2 per tick', LONGSTATUS: 'two HACKER status stacks: statuses last +1 tick',
    COVER: 'GUNNER beside a SAPPER wall: +1 damage per hit while the wall holds' };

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
    const log = [], frames = [], dmgBy = {}, broke = [], synUsed = {};
    S.synSeen = S.synSeen || {};
    for (const L of S.links) S.synSeen[L.id] = (S.synSeen[L.id] || 0) + 1;   // links that were active when this wave started (counted per link)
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

    const Bd = board(S.layout), closedSet = blockedCells(S, S.wave);
    function walled(c) { return stacks.some(function (s) { return !s.out && eq(s.cell, c) && s.wall > 0; }); }
    function liveUnits() { return units.filter(function (u) { return u.in && !u.dead && !u.pulled; }); }
    function liveStacks() { return stacks.filter(function (s) { return !s.out; }); }
    function remaining(u) { return u.path.length - 1 - u.i; }
    function pos(u) { return u.path[u.i]; }
    // type = the type the hit carries (default ATTACK; null = neutral, a boss's hit); the counter multiplier applies before armor
    function hitUnit(u, base, who, type) {
      let d = base + stN(u, 'MARK'); delete u.st.MARK;
      d += stN(u, 'EXPOSED');
      d = Math.max(1, scaleHit(d, type === undefined ? 'ATTACK' : type, unitTypes(u)) - u.def.armor);
      u.hp -= d; E(who + ' hits ' + u.id + ' ' + d + ' (' + Math.max(0, u.hp) + ')'); credit(who, d);
      EV({ k: 'hit', side: 'corp', tg: u.id, at: pos(u).slice(), n: d });
      if (u.hp <= 0 && !u.dead) { u.dead = true; E(u.id + ' ' + u.kind + ' destroyed'); EV({ k: 'kill', tg: u.id, at: pos(u).slice() }); }
    }
    function hitStack(s, base, src, who, type) {
      let d = base + stN(s, 'MARK'); delete s.st.MARK;
      d += stN(s, 'EXPOSED');
      d = scaleHit(d, type === undefined ? 'ATTACK' : type, stackTypes(s));
      const w = Math.min(s.wall, d), tot = d; s.wall -= w; d -= w;
      s.hp -= d;
      EV({ k: 'hit', side: 'ours', tg: s.id, at: s.cell.slice(), n: tot, wall: w });
      E(who + ' hits ' + s.id + ' ' + (base) + ' wall ' + s.wall + ' hp ' + Math.max(0, s.hp));
      if (src && s.eff.thorns > 0 && !src.dead) { const th = scaleHit(s.eff.thorns, 'DEFEND', unitTypes(src)); src.hp -= th; credit(s.id, th); EV({ k: 'hit', side: 'corp', tg: src.id, at: pos(src).slice(), n: th, thorns: 1 }); E(s.id + ' thorns ' + th + ' on ' + src.id); if (src.hp <= 0) { src.dead = true; E(src.id + ' destroyed'); } }
      if (src && stN(s, 'THORNS') > 0 && !src.dead) { const th2 = scaleHit(stN(s, 'THORNS'), 'DEFEND', unitTypes(src)); src.hp -= th2; credit(s.id, th2); if (src.hp <= 0) { src.dead = true; E(src.id + ' destroyed'); } }
      if (s.hp <= 0 && !s.out) { s.out = true; s.wall = 0; E(s.id + ' BROKEN'); broke.push({ stack: s.id, tick: tick, by: who }); EV({ k: 'broke', tg: s.id, at: s.cell.slice() }); }
    }
    function dmgOf(att, base) { return Math.max(1, base - stN(att, 'WEAKENED')); }
    function unitsNear(c, n, r) {
      return liveUnits().filter(function (u) { return cheb(pos(u), c) <= (r || 1); })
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
        const v = scaleHit(stN(ent, 'VIRUS'), 'STATUS', ent.def ? unitTypes(ent) : stackTypes(ent));
        if (stN(ent, 'VIRUS') > 0) {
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
        if (s.wall < s.eff.wallMax && !s.st.CORRODE) s.wall = Math.min(s.eff.wallMax, s.wall + LEVERS.wallRegen + s.eff.regenBonus);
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
          const t = unitsNear(s.cell, 1, s.eff.range)[0];
          if (t) {
            // COVER synergy: a SAPPER wall with a live wall linked to this stack adds synCover per hit
            const cov = s.eff.cover && S.links.some(function (L) { return L.id === 'COVER' && L.a === s.id && stacks.some(function (q) { return q.id === L.b && !q.out && q.wall > 0; }); }) ? LEVERS.synCover : 0;
            if (cov) synUsed.COVER = (synUsed.COVER || 0) + 1;
            for (let k = 0; k < v.ATTACK && !t.dead; k++) hitUnit(t, dmgOf(s, LEVERS.attackDmg + s.eff.pd + cov), s.id);
            if (s.eff.mark && !t.dead) applyStatus(t, 'MARK', s.eff.mark);
          }
        } else if (LEVERS.sidearmDmg > 0) {
          const t = unitsNear(s.cell, 1, s.eff.range)[0];
          if (t) hitUnit(t, dmgOf(s, LEVERS.sidearmDmg), s.id + '(sidearm)', sidearmType(s));
        }
        if (v.HEAL > 0) {
          const cands = liveStacks().filter(function (o) { return cheb(o.cell, s.cell) <= s.eff.range && !stN(o, 'VIRUS'); })
            .map(function (o) { return { o: o, def: (o.maxHp - o.hp) + (s.eff.healsWalls ? (o.eff.wallMax - o.wall) : 0) }; })
            .filter(function (c) { return c.def > 0; })
            .sort(function (a, b) { return b.def - a.def || (a.o.id < b.o.id ? -1 : 1); });
          if (cands.length) {
            const o = cands[0].o, amt = Math.max(1, LEVERS.healPerValue * v.HEAL + s.eff.pd);
            if (o.st.TOXIN) { delete o.st.TOXIN; hitStack(o, amt, null, s.id + '(toxin)', 'HEAL'); }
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
            for (const t of unitsNear(s.cell, s.eff.targets, s.eff.range)) {
              for (const kind of (s.eff.kinds || ['JAM'])) {
                const n = kind === 'JAM' ? v.STATUS : LEVERS[kind.toLowerCase()];
                applyStatus(t, kind, n, LEVERS.statusDur + s.eff.durBonus);
                E(s.id + ' ' + kind + ' on ' + t.id);
              }
              if (s.eff.synMark) { applyStatus(t, 'MARK', s.eff.synMark); E(s.id + ' MARK ' + s.eff.synMark + ' on ' + t.id); synUsed.MARKSHOT = (synUsed.MARKSHOT || 0) + 1; }
              if (s.eff.durBonus) synUsed.LONGSTATUS = (synUsed.LONGSTATUS || 0) + 1;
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
          if (ents.length) { const t = ents[0], dm = dmgOf(u, Math.max(1, D.dmg)); if (t.u) hitUnit(t.u, dm, u.id + '(haywire)', D.hit); else hitStack(t.s, dm, u, u.id + '(haywire)', D.hit); }
          continue;
        }
        if (D.heal && ((tick + u.cd) % D.healEvery === 0)) {
          const c = liveUnits().filter(function (o) { return cheb(pos(o), p) <= D.range && o.hp < o.maxHp && !stN(o, 'VIRUS'); })
            .sort(function (a, b) { return (b.maxHp - b.hp) - (a.maxHp - a.hp) || (a.id < b.id ? -1 : 1); })[0];
          if (c) {
            if (c.st.TOXIN) { delete c.st.TOXIN; c.hp -= D.heal; E(u.id + ' toxin heal hurts ' + c.id); if (c.hp <= 0) { c.dead = true; E(c.id + ' destroyed'); } }
            else { c.hp = Math.min(c.maxHp, c.hp + D.heal); E(u.id + ' heals ' + c.id + ' ' + D.heal); EV({ k: 'heal', tg: c.id, at: pos(c).slice(), n: D.heal }); }
          }
        }
        if (D.statusEvery) {
          u.timer = (u.timer || 0) + 1;
          if (u.timer >= D.statusEvery) {
            const near = liveStacks().filter(function (s) { return cheb(s.cell, p) <= D.range; })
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
          if (!tgt) tgt = liveStacks().filter(function (s) { return cheb(s.cell, p) <= D.range; })
            .sort(function (a, b) { return (a.hp + a.wall) - (b.hp + b.wall) || (a.id < b.id ? -1 : 1); })[0];
          if (tgt && (D.dmg > 0 || blocker)) {
            hitStack(tgt, dmgOf(u, dm), u, u.id, D.hit);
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
        // a unit inside a slow zone moves only every LEVERS.slowFactor-th of its normal steps
        const need = u.def.moveEvery * (inSlow(S, pos(u)) ? LEVERS.slowFactor : 1);
        if (u.mv < need) continue;
        const nx = u.path[u.i + 1];
        if (walled(nx)) {
          // the next cell holds a live wall: step into the other lane of the same road if it is open, else wait and break the wall
          const np = laneShiftPath(Bd, u.path, u.i, u.def.cls, function (c) { return !walled(c) && !closedSet[key(c)]; });
          if (!np) { u.mv = need; continue; }
          const from = pos(u).slice(); u.path = np; u.lanes++; u.mv = 0; u.i++;
          E(u.id + ' changes lane to ' + key(pos(u))); EV({ k: 'lane', tg: u.id, at: from, to: pos(u).slice() });
          continue;
        }
        u.i++; u.mv = 0;
        if (u.i === u.path.length - 1) { u.pulled = true; pullsThis++; S.pulls++; S.hq = Math.max(0, S.hq - 1); E(u.id + ' ' + u.kind + ' PULLS INTEL at ' + key(pos(u)) + ' (pulls ' + S.pulls + ')'); EV({ k: 'pull', tg: u.id, at: pos(u).slice() }); }
      }
      // 6 Burning Cars burn the corp units beside them (a unit that just pulled is gone)
      for (const t of S.tools) if (t.kind === 'car') for (const u of liveUnits()) if (!u.dead && cheb(pos(u), t.cell) <= 1) hitUnit(u, LEVERS.carDmg, 'car');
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
    return { log: log, frames: frames, pulls: pullsThis, ticks: tick, dmg: dmgBy, synUsed: synUsed, links: S.links.map(function (L) { return { id: L.id, a: L.a, b: L.b, from: L.from, to: L.to }; }), recap: recap, clockMax: clockMax, heldOff: units.filter(function (u) { return u.retreated; }).length };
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
      if (!r.mix) r.mix = { ATTACK: 0, DEFEND: 0, HEAL: 0, STATUS: 0 };
      if (u.kind !== 'X') for (const t of UNITS[u.kind].types) r.mix[t]++;
      for (const c of u.path) r.cells[key(c)] = 1;
      r.ends[key(u.path[u.path.length - 1])] = 1;
    }
    for (const r of out) {
      // counters: for each of our types, the incoming type-slots it beats (x2 damage) and the ones that beat it (x0.5), and whether a placed stack covering the road has it
      r.counters = {};
      for (const t of TYPES) r.counters[t] = { beats: r.mix[BEATS[t]], beaten: r.mix[counterOf(t)], have: false };
      for (const s of S.stacks) {
        if (!s.cell || s.out) continue;
        let near = false; const rr = s.eff.range;
        for (let dy = -rr; dy <= rr && !near; dy++) for (let dx = -rr; dx <= rr; dx++) if (r.cells[(s.cell[0] + dx) + ',' + (s.cell[1] + dy)]) { near = true; break; }
        if (!near) continue;
        for (const t of stackTypes(s)) r.counters[t].have = true;
        r.covering.push(s.id); r.coverDmg += s.eff.v.ATTACK > 0 ? s.eff.v.ATTACK * (LEVERS.attackDmg + s.eff.pd) : LEVERS.sidearmDmg; r.coverWalls += s.eff.wallMax;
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
    if (H.closeAfterWave && S.wave === H.closeAfterWave) S.closed = (board(S.layout).layout.closeCells || []).map(function (c) { return c.slice(); });
    if (H.moveIntelAfterWave && S.wave === H.moveIntelAfterWave) S.shifted = true;
  }

  // ------------------------------------------------------------------ moves
  function occupiedStack(S, c, exceptId) { return S.stacks.some(function (s) { return s.cell && eq(s.cell, c) && s.id !== exceptId; }); }
  function parseCell(t) { const m = /^(\d+),(\d+)$/.exec(String(t)); return m ? [Number(m[1]), Number(m[2])] : null; }
  /** R6: a stack may stand on ANY free road or alley cell (not an entry, not the overpass, not a closed tool cell). */
  function stackLegalAt(S, stackId, c) {
    const s = S.stacks.find(function (q) { return q.id === stackId; });
    if (!s || s.out || !sumPieces(s.pieces) || S.phase === 'over' || !c) return false;
    if (!board(S.layout).stackSet[key(c)] || (s.cell && eq(s.cell, c)) || occupiedStack(S, c, s.id)) return false;
    return !S.tools.some(function (t) { return t.kind !== 'slow' && t.cells.some(function (q) { return eq(q, c); }); });
  }
  /** A perch is a roof cell touching a road / alley / overpass, one defender per cell. */
  function perchLegalAt(S, opId, c) {
    const op = opById(S, opId);
    if (!op || S.phase === 'over' || !c || !board(S.layout).perchSet[key(c)] || (op.perch && eq(op.perch, c))) return false;
    return !S.crew.some(function (o) { return o.perch && eq(o.perch, c) && o.id !== op.id; });
  }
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
      for (const k of ['car', 'roadblock', 'slow']) if (!S.bought[k] && S.credits >= LEVERS.toolCosts[k]) M.push({ kind: 'bonus', what: k, text: 'bonus ' + k });
      for (const op of S.crew) if (pendingTalents(op) > 0) for (const t of talentOptions(op)) M.push({ kind: 'talent', op: op.id, talent: t, text: 'talent ' + op.id + ' ' + t });
      for (const op of S.crew) if (op.lv >= 3) for (const p of splitOptions(op)) M.push({ kind: 'split', op: op.id, pieces: p, text: 'split ' + op.id + ' ' + splitText(p) });
    }
    if (wantAny(['perch'])) for (const op of S.crew) for (const c of B.perches) if (perchLegalAt(S, op.id, c)) M.push({ kind: 'perch', op: op.id, cell: c, text: 'perch ' + op.id + ' ' + key(c) });
    if (wantAny(['stack'])) for (const s of S.stacks) for (const c of B.stackCells) if (stackLegalAt(S, s.id, c)) M.push({ kind: 'stack', stack: s.id, cell: c, text: 'stack ' + s.id + ' ' + key(c) });
    if (wantAny(['tool'])) {
      for (const k of ['roadblock', 'car', 'slow']) if (toolsLeft(S, k) > 0) for (const c of B.stackCells) if (toolLegalAt(S, k, c)) M.push({ kind: 'tool', tool: k, cell: c, text: 'tool ' + k + ' ' + key(c) });
      for (const t of S.tools) M.push({ kind: 'tool', tool: null, cell: t.cell, text: 'tool off ' + key(t.cell) });
    }
    if (wantAny(['send'])) M.push({ kind: 'send', text: 'send' });
    return M;
  }

  /** Apply a move given as its text or its index in legalMoves(). Returns {ok, error?, log?, frames?}.
   *  perch / stack / tool moves are validated directly (the full list is large on a 28 x 28 board). */
  function applyMove(S, move, withFrames) {
    const parts = typeof move === 'string' ? move.trim().split(' ') : [];
    const word = parts[0];
    let m = null;
    if (word === 'perch' && parts.length === 3) { const c = parseCell(parts[2]); if (perchLegalAt(S, parts[1], c)) m = { kind: 'perch', op: parts[1], cell: c }; }
    else if (word === 'stack' && parts.length === 3) { const c = parseCell(parts[2]); if (stackLegalAt(S, parts[1], c)) m = { kind: 'stack', stack: parts[1], cell: c }; }
    else if (word === 'tool' && parts.length === 3) {
      const c = parseCell(parts[2]);
      if (parts[1] === 'off') { const t = c && S.tools.find(function (q) { return eq(q.cell, c) || q.cells.some(function (z) { return eq(z, c); }); }); if (t && S.phase !== 'over') m = { kind: 'tool', tool: null, cell: t.cell }; }
      else if (c && toolLegalAt(S, parts[1], c)) m = { kind: 'tool', tool: parts[1], cell: c };
    } else {
      const M = legalMoves(S, ['bonus', 'talent', 'split', 'send'].indexOf(word) >= 0 ? word : undefined);
      if (typeof move === 'number' || /^\d+$/.test(String(move))) m = M[Number(move) - 1];
      else m = M.find(function (q) { return q.text === String(move).trim(); });
    }
    if (!m) return { ok: false, error: 'not a legal move: ' + move };
    if (m.kind === 'bonus') {
      if (m.what === 'bot') {
        S.credits -= LEVERS.botCost; S.bought.bot = true;
        addOp(S, { id: 'bot', cls: 'BOT', lv: 1, talents: [], perch: null, kit: { ATTACK: 1, DEFEND: 1 } });
      } else if (m.what === 'boost') { S.credits -= LEVERS.boostCost; S.bought.boost = m.type; }
      else { S.credits -= LEVERS.toolCosts[m.what]; S.bought[m.what] = true; }
    } else if (m.kind === 'talent') {
      opById(S, m.op).talents.push(m.talent);
    } else if (m.kind === 'split') {
      const op = opById(S, m.op), a = S.stacks.find(function (s) { return s.id === op.id + 'a'; }), b = S.stacks.find(function (s) { return s.id === op.id + 'b'; });
      const pa = {}, pb = {};
      for (const t of TYPES) if (op.kit[t]) { pb[t] = m.pieces[t] || 0; pa[t] = op.kit[t] - pb[t]; }
      const na = mkStack(op.id, 0, pa), nb = mkStack(op.id, 1, pb);
      Object.assign(a, na); Object.assign(b, nb);
    } else if (m.kind === 'perch') {
      opById(S, m.op).perch = m.cell;
    } else if (m.kind === 'stack') {
      S.stacks.find(function (s) { return s.id === m.stack; }).cell = m.cell;
    } else if (m.kind === 'tool') {
      if (m.tool) S.tools.push({ kind: m.tool, cell: m.cell.slice(), cells: toolCells(board(S.layout), m.tool, m.cell) });
      else S.tools = S.tools.filter(function (t) { return !eq(t.cell, m.cell); });
    } else if (m.kind === 'send') {
      const r = playWave(S, withFrames);
      S.wavePulls.push(r.pulls); S.lastRecap = r.recap;
      endWave(S);
      return { ok: true, log: r.log, frames: r.frames, pulls: r.pulls, ticks: r.ticks, sent: true, recap: r.recap };
    }
    return { ok: true, log: [] };
  }

  // ------------------------------------------------------------------ stats shown to the player (corp included)
  /** Every stat of a corp unit kind at a Heat, as numbers plus one status line. */
  function unitStats(kind, heat, w) {
    const D = UNITS[kind], st = [];
    if (D.heal) st.push('heals ' + D.heal + ' every ' + D.healEvery + ' tick' + (D.healEvery > 1 ? 's' : ''));
    if (D.statusEvery) st.push((kind === 'J' && heat >= LEVERS.jammerHaywireHeat ? 'HAYWIRE' : D.status) + ' every ' + D.statusEvery + ' ticks');
    if (kind === 'S' && heat >= LEVERS.shieldCorrodeHeat) st.push('CORRODE on the wall it hits');
    if (D.dmg === 0) st.push('chips a blocking wall ' + LEVERS.wallBreakDmg);
    return { range: D.range, name: D.name, hp: Math.ceil(D.hp * LEVERS.heatMult[heat] * LEVERS.waveMult[heat][w || 0]), dmg: D.dmg, armor: D.armor, moveEvery: D.moveEvery, cls: D.cls, status: st.join('; ') || 'none' };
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
    for (const s of S.stacks) if (s.cell && !s.out) { r.placed++; r.dmg += s.eff.v.ATTACK > 0 ? s.eff.v.ATTACK * (LEVERS.attackDmg + s.eff.pd) : LEVERS.sidearmDmg; r.walls += s.eff.wallMax; r.hp += s.hp; }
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
        for (const t of S.tools) if (t.cells.some(function (q) { return eq(q, c); })) g = t.kind === 'car' ? '@' : t.kind === 'roadblock' ? '%' : (g === '.' ? '~' : g);
        line += g + ' ';
      }
      rows.push(line);
    }
    return rows.join('\n');
  }

  function resetBoards() { for (const k of Object.keys(boardCache)) delete boardCache[k]; for (const k of Object.keys(pathCache)) delete pathCache[k]; pathCacheN = 0; for (const k of Object.keys(distCache)) delete distCache[k]; }
  return { resetBoards: resetBoards, retreatTicks: retreatTicks, kitFor: kitFor, LEVERS: LEVERS, UNITS: UNITS, CLASSES: CLASSES, HEATS: HEATS, TYPES: TYPES, STATUSES: STATUSES,
    mulberry32: mulberry32, clone: clone, cheb: cheb, key: key, board: board, routeFor: routeFor, findPath: findPath, blockedCells: blockedCells, routeLegal: routeLegal,
    stepOk: stepOk, laneShiftPath: laneShiftPath, newRaid: newRaid, legalMoves: legalMoves, applyMove: applyMove, wavePlan: wavePlan, waveCount: waveCount,
    toolLegalAt: toolLegalAt, toolStock: toolStock, toolsLeft: toolsLeft, toolCells: toolCells, inSlow: inSlow, stackLegalAt: stackLegalAt, perchLegalAt: perchLegalAt, renderBoard: renderBoard, computeEff: computeEff, playWave: playWave, endWave: endWave,
    applyStatus: applyStatus, opById: opById, pendingTalents: pendingTalents, opReach: opReach, sumPieces: sumPieces,
    splitOptions: splitOptions, hashLog: hashLog, layouts: LAY, spots: spots, endsAtFirstSpot: endsAtFirstSpot,
    waveRoads: waveRoads, talentOptions: talentOptions, unitStats: unitStats, waveSummary: waveSummary,
    BEATS: BEATS, counterOf: counterOf, counterMult: counterMult, scaleHit: scaleHit, stackTypes: stackTypes, unitTypes: unitTypes, sidearmType: sidearmType,
    synLinks: synLinks, SYN_IDS: SYN_IDS, SYN_INFO: SYN_INFO,
    stackSummary: stackSummary, roadStats: roadStats, threat: threat, threatBucket: threatBucket };
});
