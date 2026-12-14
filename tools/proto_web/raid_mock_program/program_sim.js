// Mock J: Program Table. Pure deterministic sim (no DOM, no Math.random; seeded LCG for hacks and noise units).
// Works in node (require) and in the page (global PG). Every tuning number is in LEVERS.
// The district, routes, unit types and noise meter come from mock I (raid_mock_scrub); the wipe, stash, loss floor and street cards are gone.
// Operatives are the whole toolkit: each has a program (IF / THEN / ELSE plus a priority IF / THEN line) it runs by itself every tick.
(function (root) {
  'use strict';
  var LEVERS = {
    EVIDENCE: 10,        // evidence to scrub; unscrubbed evidence comes off integrity when the first corp unit reaches the site (no floor)
    SCRUB_N: 8,          // one evidence is scrubbed every N ticks, automatically
    SEG_LEN: 8, RATE: 2, RATE_FAST: 3, // progress per tick for a normal unit / the extra fast units noise sends
    BREAK_K: 10,         // a roadblock: ticks one normal unit needs to break it
    BREACH_MULT: 3,      // BREACHER breaks blocks this many times faster
    SQUAD_AT: [0, 10, 20], // tick at which each squad appears (the raid pauses for you then: 3 pauses)
    NOISE_GUN: 1, NOISE_PIN: 2, NOISE_BLOCK: 3, NOISE_WASTE: 2, // loud actions add noise
    NOISE_AT: [10, 22],   // at each threshold the corp sends one extra fast RUNNER
    NOISE_HIGH: 5,       // the NOISE HIGH condition
    ETA_UNDER: 10,       // the ETA<10 condition: the nearest corp unit is under this many ticks from the site
    PIN_TICKS: 5, PIN_COMBO: 2, PIN_CD: 3, // PIN stops a unit this long (+PIN_COMBO if it was just jammed)
    JAM_TICKS: 5, JAM_MARK: 6, JAM_CD: 3,  // JAM stops a unit; it stays "jammed" for JAM_MARK ticks (the synergy window)
    ROADBLOCK_CHARGES: 6, ROADBLOCK_CD: 2,
    REINFORCE_ADD: 8, REINFORCE_CD: 3, REINFORCE_CHARGES: 6,
    SPOOF_TTL: 24, SPOOF_CD: 2, // a spoofed street stays closed in the corp nav this long
    REBUILD_CHARGES: 2, REBUILD_CD: 3,
    COOL_AMT: 3, COOL_CD: 4,
    HACKS: [1, 2, 2],    // corp counter-hacks active at pause 1 / 2 / 3
    PATCH_CHARGES: 1, PATCH_LOCK: { HACKER: 3, FIXER: 5 }, // a patch costs the patcher this many idle ticks at the start of the run
    MAX_T: 400
  };
  var L = LEVERS;
  var R = 5, SITE = 22, ENTRIES = [0, 2, 4];
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' };
  var UT = { PATROL: { rate: 'RATE', breach: 1, scout: false, blurb: 'plain walker' }, SCOUT: { rate: 'RATE', breach: 1, scout: true, blurb: 'ignores spoofs (jam it instead)' },
    BREACHER: { rate: 'RATE', breach: 'BREACH_MULT', scout: false, blurb: 'breaks blocks 3x faster' }, RUNNER: { rate: 'RATE_FAST', breach: 1, scout: false, blurb: 'extra fast unit sent by noise' } };
  var SQUAD_TYPES = ['PATROL', 'SCOUT', 'BREACHER'];
  var OPS = {
    GUNNER: { type: 'A', blurb: 'Fire from its rooftop: SUPPRESS slows, PIN stops. Loud, never kills.' },
    SAPPER: { type: 'D', blurb: 'Blocks: ROADBLOCK drops a barrier, REINFORCE makes barriers last longer.' },
    HACKER: { type: 'S', blurb: 'Nav and units: SPOOF closes a street in the corp nav, JAM stops a unit. Quiet.' },
    FIXER: { type: 'H', blurb: 'REBUILD a broken block, COOL the noise. Patches corp hacks.' }
  };
  var OP_ORDER = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];
  var CELLS = ['P.if', 'P.then', 'M.if', 'M.then', 'M.else'];
  // ---- chips: icon glyph + a short word, never a sentence (the blurb is the hover tip) ----
  var CHIPS = {
    ALWAYS: { kind: 'if', glyph: '*', word: 'ALWAYS', blurb: 'always true' },
    SCOUT: { kind: 'if', glyph: 'S', word: 'SCOUT', blurb: 'a SCOUT is on my streets' },
    BREACHER: { kind: 'if', glyph: 'B', word: 'BREACHER', blurb: 'a BREACHER is on my streets' },
    PATROL: { kind: 'if', glyph: 'P', word: 'PATROL', blurb: 'a PATROL is on my streets' },
    TWO: { kind: 'if', glyph: '2+', word: '2+ UNITS', blurb: 'two or more corp units on my streets' },
    BROKEN: { kind: 'if', glyph: 'X', word: 'BROKEN', blurb: 'a block is broken on my streets' },
    NOISY: { kind: 'if', glyph: '!', word: 'NOISE HIGH', blurb: 'the noise meter is at ' + L.NOISE_HIGH + ' or more' },
    ETA: { kind: 'if', glyph: 'T', word: 'ETA<' + L.ETA_UNDER, blurb: 'the nearest corp unit is under ' + L.ETA_UNDER + ' ticks from the site' },
    ALLY: { kind: 'if', glyph: '>', word: 'ALLY ACTED', blurb: 'an ally acted on my streets last tick (the synergy hook)' },
    SUPPRESS: { kind: 'act', glyph: '~', word: 'SUPPRESS', loud: true, blurb: 'units on my streets move at half speed this tick. Loud.' },
    PIN: { kind: 'act', glyph: '#', word: 'PIN', loud: true, blurb: 'stop one unit on my streets ' + L.PIN_TICKS + ' ticks (+' + L.PIN_COMBO + ' if jammed). Louder. Cooldown ' + L.PIN_CD + '.' },
    ROADBLOCK: { kind: 'act', glyph: '=', word: 'ROADBLOCK', loud: true, blurb: 'drop a barrier on my street the corp uses most (' + L.ROADBLOCK_CHARGES + ' charges). Loud.' },
    REINFORCE: { kind: 'act', glyph: '+', word: 'REINFORCE', loud: false, blurb: 'a barrier on my streets takes +' + L.REINFORCE_ADD + ' ticks more to break (' + L.REINFORCE_CHARGES + ' charges).' },
    SPOOF: { kind: 'act', glyph: '?', word: 'SPOOF', loud: false, blurb: 'close a street of mine in the corp nav for ' + L.SPOOF_TTL + ' ticks. SCOUTs ignore it. Quiet.' },
    JAM: { kind: 'act', glyph: 'J', word: 'JAM', loud: false, blurb: 'stop one unit on my streets ' + L.JAM_TICKS + ' ticks (SCOUTs first). Quiet.' },
    REBUILD: { kind: 'act', glyph: 'R', word: 'REBUILD', loud: false, blurb: 'put a broken block back on my streets (' + L.REBUILD_CHARGES + ' charges).' },
    COOL: { kind: 'act', glyph: 'C', word: 'COOL', loud: false, blurb: 'noise down by ' + L.COOL_AMT + '. Quiet.' },
    WASTE: { kind: 'act', glyph: 'G', word: 'GLITCH', loud: true, blurb: 'a hacked cell: loud, does nothing', hidden: true }
  };
  var OPSET = {
    GUNNER: { 'if': ['PATROL', 'BREACHER', 'TWO', 'ALLY', 'ETA', 'ALWAYS'], act: ['SUPPRESS', 'PIN'] },
    SAPPER: { 'if': ['BREACHER', 'SCOUT', 'PATROL', 'TWO', 'ETA', 'BROKEN'], act: ['ROADBLOCK', 'REINFORCE'] },
    HACKER: { 'if': ['SCOUT', 'TWO', 'ALLY', 'NOISY', 'ETA', 'ALWAYS'], act: ['SPOOF', 'JAM'] },
    FIXER: { 'if': ['BROKEN', 'NOISY', 'ALLY', 'ETA', 'TWO', 'ALWAYS'], act: ['REBUILD', 'COOL'] }
  };
  var HACK_KINDS = ['FREEZE', 'SWAP', 'INVERT'];
  var HACK_BLURB = { FREEZE: 'FREEZE: that cell cannot be edited this pause', SWAP: 'SWAP: that cell runs GLITCH (loud, does nothing) this run', INVERT: 'INVERT: that condition reads the opposite this run' };

  // ---- the street graph: mock I's irregular district on a 5x5 intersection lattice (nodes 0..24, id = r*5+c), 16 blocks ----
  var DISTRICT = 'h0_1:8 h0_2:12 h1_0:8 h1_3:12 h2_0:10 h2_1:6 h2_2:10 h2_3:10 h3_3:6 h4_0:12 h4_1:10 h4_2:8 v0_0:12 v0_1:8 v0_2:12 v0_3:6 v1_2:8 v1_4:6 v2_1:10 v2_2:12 v2_3:12 v3_0:12 v3_2:10 v3_3:8 x4_8:6 x15_21:12';
  var RIVER_ROW = 1, BRIDGES = ['v1_2', 'v1_4'];
  var SEGS = [], SEGBY = {}, ADJ = [], ALLEYS = [];
  function nid(r, c) { return r * R + c; }
  function addSeg(id, a, b, len) { var o = { id: id, a: a, b: b, len: len, alley: id.charAt(0) === 'x' }; SEGS.push(o); SEGBY[id] = o; ADJ[a].push({ to: b, seg: id }); ADJ[b].push({ to: a, seg: id }); if (o.alley) ALLEYS.push(id); }
  var r, c;
  for (r = 0; r < R; r++) for (c = 0; c < R; c++) ADJ[nid(r, c)] = [];
  DISTRICT.split(' ').forEach(function (tok) {
    var id = tok.split(':')[0], len = +tok.split(':')[1], m = /^([hvx])(\d+)_(\d+)$/.exec(id), p1 = +m[2], p2 = +m[3];
    if (m[1] === 'h') addSeg(id, nid(p1, p2), nid(p1, p2 + 1), len); else if (m[1] === 'v') addSeg(id, nid(p1, p2), nid(p1 + 1, p2), len); else addSeg(id, p1, p2, len);
  });
  var BLOCKSEGS = [], SEGBLOCKS = {};
  SEGS.forEach(function (sg) { SEGBLOCKS[sg.id] = []; });
  for (r = 0; r < R - 1; r++) for (c = 0; c < R - 1; c++) { var bi = r * 4 + c, ss = ['h' + r + '_' + c, 'h' + (r + 1) + '_' + c, 'v' + r + '_' + c, 'v' + r + '_' + (c + 1)].filter(function (x) { return !!SEGBY[x]; }); BLOCKSEGS[bi] = ss; ss.forEach(function (x) { SEGBLOCKS[x].push(bi); }); }
  ALLEYS.forEach(function (id) { var al = SEGBY[id], ra = Math.floor(al.a / R), ca = al.a % R, rb = Math.floor(al.b / R), cb = al.b % R, bi = Math.min(ra, rb) * 4 + Math.min(ca, cb); BLOCKSEGS[bi].push(id); SEGBLOCKS[id].push(bi); });
  function segBetween(a, b) { var l = ADJ[a], best = null; for (var i = 0; i < l.length; i++) if (l[i].to === b && (best === null || SEGBY[l[i].seg].len < SEGBY[best].len)) best = l[i].seg; return best; }
  function nrc(n) { return { r: Math.floor(n / R), c: n % R }; }

  // ---- rng (LCG) ----
  function rnd(s) { s.rng = (Math.imul(s.rng, 1664525) + 1013904223) >>> 0; return s.rng / 4294967296; }
  function ri(s, n) { return Math.floor(rnd(s) * n); }
  function log(s, kind, text) { s.log.push({ tick: s.tick, kind: kind, text: text }); }
  function utRate(t) { return L[UT[t].rate]; }
  function utBreach(t) { var b = UT[t].breach; return typeof b === 'string' ? L[b] : b; }
  function cellName(op, cell) { var p = cell.split('.'); return op + ' ' + (p[0] === 'P' ? 'priority' : 'main') + ' ' + p[1].toUpperCase(); }

  // ---- blocks, spoofs, routes ----
  function blockMax(s, seg) { var b = s.blocks[seg]; return L.BREAK_K + (b ? b.extra : 0); }
  function blockRem(s, seg) { var b = s.blocks[seg]; return b ? Math.max(0, blockMax(s, seg) - b.dmg) : 0; }
  function fooled(s, seg, type) { return !!s.spoofs[seg] && !UT[type].scout; }
  function segLen(s, seg) { return SEGBY[seg].len; }
  function edgeCost(s, seg, type, honor) {
    if (honor && fooled(s, seg, type)) return Infinity;
    return segLen(s, seg) + Math.ceil(blockRem(s, seg) / utBreach(type)) * L.RATE;
  }
  /** The corp's belief-based shortest route (array of nodes) from a node to the site, or null. honor=false ignores spoofs. */
  function route(s, from, type, honor) {
    var dist = [], prev = [], done = [], i;
    for (i = 0; i < R * R; i++) { dist[i] = Infinity; prev[i] = -1; done[i] = false; }
    dist[from] = 0;
    for (;;) {
      var u = -1, best = Infinity;
      for (i = 0; i < R * R; i++) if (!done[i] && dist[i] < best) { best = dist[i]; u = i; }
      if (u < 0) break; done[u] = true; if (u === SITE) break;
      ADJ[u].forEach(function (e) { var nd = dist[u] + edgeCost(s, e.seg, type, honor); if (nd < dist[e.to]) { dist[e.to] = nd; prev[e.to] = u; } });
    }
    if (dist[SITE] === Infinity) return null;
    var p = [SITE], x = SITE; while (x !== from) { x = prev[x]; p.unshift(x); } return p;
  }
  function routeOf(s, from, type) { return route(s, from, type, true) || route(s, from, type, false); }
  function routeTicks(s, p, type) { var t = 0; for (var i = 0; i + 1 < p.length; i++) { var sg = segBetween(p[i], p[i + 1]); t += Math.ceil(segLen(s, sg) / utRate(type)) + Math.ceil(blockRem(s, sg) / utBreach(type)); } return t; }

  // ---- state ----
  function emptyProg() { var o = {}; OP_ORDER.forEach(function (k) { o[k] = { 'P.if': null, 'P.then': null, 'M.if': null, 'M.then': null, 'M.else': null }; }); return o; }
  function newRaid(seed) {
    var s = { seed: seed, rng: (seed * 2654435761) >>> 0, tick: 0, phase: 'plan', squadNext: 0, units: [], nextUid: 1, blocks: {}, spoofs: {}, broken: {},
      ops: { GUNNER: null, SAPPER: null, HACKER: null, FIXER: null }, prog: emptyProg(), cd: {}, charges: { ROADBLOCK: L.ROADBLOCK_CHARGES, REINFORCE: L.REINFORCE_CHARGES, REBUILD: L.REBUILD_CHARGES },
      patches: { HACKER: L.PATCH_CHARGES, FIXER: L.PATCH_CHARGES }, busy: { GUNNER: 0, SAPPER: 0, HACKER: 0, FIXER: 0 }, hacks: [], nextHacks: [], hackSeq: 0,
      edits: 0, snaps: [], noise: 0, noiseLvl: 0, supp: {}, fired: [], firedLog: [], acts: [], lastActs: [], arrival: null, arriver: null, result: null, log: [] };
    OP_ORDER.forEach(function (k) { s.cd[k] = {}; });
    s.nextHacks = genHacks(s, 0); spawnSquad(s); return s;
  }
  function genHacks(s, pause) {
    var out = [], n = pause < L.HACKS.length ? L.HACKS[pause] : 0;
    for (var i = 0; i < n; i++) {
      var kind = HACK_KINDS[ri(s, 3)], op = OP_ORDER[ri(s, 4)], pool = kind === 'FREEZE' ? CELLS : kind === 'SWAP' ? ['P.then', 'M.then', 'M.else'] : ['P.if', 'M.if'];
      out.push({ id: ++s.hackSeq, kind: kind, op: op, cell: pool[ri(s, pool.length)] });
    }
    return out;
  }
  function spawnUnit(s, type, node, squad) { var u = { id: s.nextUid++, type: type, squad: squad, node: node, seg: null, to: null, prog: 0, stall: 0, stop: 0, jam: 0, pinned: false, atSite: false }; s.units.push(u); return u; }
  function spawnSquad(s) {
    var i = s.squadNext++;
    SQUAD_TYPES.forEach(function (t, k) { spawnUnit(s, t, ENTRIES[(i + k + s.seed) % 3], i + 1); });
    s.hacks = s.nextHacks; s.nextHacks = genHacks(s, i + 1); s.snaps = []; s.phase = 'plan';
    log(s, 'squad', 'PAUSE ' + (i + 1) + ': squad ' + (i + 1) + ' appears at the corp entries (' + SQUAD_TYPES.join(', ') + '). Reprogram freely, then Run.');
    s.hacks.forEach(function (h) { log(s, 'hack', 'CORP HACK ' + HACK_BLURB[h.kind] + ' -> ' + cellName(h.op, h.cell) + '.'); });
  }
  function clone(s) { var c = JSON.parse(JSON.stringify(s, function (k, v) { return (k === 'snaps' || k === 'firedLog') ? undefined : v; })); c.snaps = []; c.log = []; c.firedLog = []; return c; }
  function snap(s) { s.snaps.push(JSON.stringify(s, function (k, v) { return k === 'snaps' ? undefined : v; })); }
  /** Take back the last edit (placement, chip or patch) of this pause. */
  function undo(s) { if (s.phase !== 'plan' || !s.snaps.length) return false; var o = JSON.parse(s.snaps.pop()); for (var k in o) s[k] = o[k]; return true; }
  function liveUnits(s) { return s.units.filter(function (u) { return !u.atSite; }); }
  function mine(s, op) { var b = s.ops[op]; return b === null || b === undefined ? [] : BLOCKSEGS[b]; }
  function onMine(s, op) { var m = mine(s, op); return liveUnits(s).filter(function (u) { return u.seg !== null && m.indexOf(u.seg) >= 0; }); }

  // ---- programming (free at every pause) ----
  function hackOf(s, op, cell, kind) { for (var i = 0; i < s.hacks.length; i++) { var h = s.hacks[i]; if (h.op === op && h.cell === cell && (!kind || h.kind === kind)) return h; } return null; }
  /** '' if the chip may go in the cell, else the reason. chip null clears the cell. */
  function whyCell(s, op, cell, chip) {
    if (s.phase !== 'plan') return 'Programs can only be edited at a pause.';
    if (!OPSET[op] || CELLS.indexOf(cell) < 0) return 'No such cell.';
    if (hackOf(s, op, cell, 'FREEZE')) return 'Refused: the corp decker FROZE this cell this pause. Patch it (HACKER or FIXER) to edit it.';
    if (chip === null) return '';
    var kind = cell.split('.')[1] === 'if' ? 'if' : 'act';
    if (OPSET[op][kind].indexOf(chip) < 0) return 'Refused: ' + chip + ' is not in the ' + op + ' set for ' + (kind === 'if' ? 'IF' : 'THEN / ELSE') + ' cells.';
    return '';
  }
  /** Put a chip in a cell (null clears it). Returns '' or the refusal. */
  function setCell(s, op, cell, chip) {
    var m = whyCell(s, op, cell, chip); if (m) return m;
    if (s.prog[op][cell] === chip) return ''; snap(s); s.prog[op][cell] = chip; s.edits++; return '';
  }
  /** Place an operative on a block rooftop (0..15) or take it off (null). One per block. */
  function assign(s, op, b) {
    if (s.phase !== 'plan') return 'Operatives only move at a pause.';
    if (b !== null) { if (!(b >= 0 && b < 16)) return 'Pick a block rooftop.'; for (var k in s.ops) if (k !== op && s.ops[k] === b) return k + ' is already on that rooftop.'; }
    if (s.ops[op] === b) return ''; snap(s); s.ops[op] = b; return '';
  }
  /** HACKER or FIXER patches one active corp hack away (it then idles PATCH_LOCK ticks at the start of the run). */
  function patch(s, op, hackId) {
    if (s.phase !== 'plan') return 'Patches can only be applied at a pause.';
    if (op !== 'HACKER' && op !== 'FIXER') return 'Only the HACKER or the FIXER can patch.';
    if (s.patches[op] <= 0) return op + ' has no patch left.';
    var idx = -1; s.hacks.forEach(function (h, i) { if (h.id === hackId) idx = i; }); if (idx < 0) return 'No such hack.';
    snap(s); var h = s.hacks.splice(idx, 1)[0]; s.patches[op]--; s.busy[op] += L.PATCH_LOCK[op];
    log(s, 'patch', op + ' patches the ' + h.kind + ' on ' + cellName(h.op, h.cell) + ' (' + op + ' is busy for ' + L.PATCH_LOCK[op] + ' ticks of the run).'); return '';
  }

  // ---- conditions and actions ----
  function minEta(s) { var best = null; liveUnits(s).forEach(function (u) { var from = u.seg !== null ? u.to : u.node, p = routeOf(s, from, u.type); if (!p) return; var t = routeTicks(s, p, u.type) + (u.seg !== null ? Math.ceil((segLen(s, u.seg) - u.prog) / utRate(u.type)) : 0); if (best === null || t < best) best = t; }); return best; }
  function condTrue(s, op, key, ctx) {
    var us = onMine(s, op), m = mine(s, op), i;
    switch (key) {
      case 'ALWAYS': return true;
      case 'SCOUT': case 'BREACHER': case 'PATROL': return us.some(function (u) { return u.type === key; });
      case 'TWO': return us.length >= 2;
      case 'BROKEN': return m.some(function (sg) { return !!s.broken[sg]; });
      case 'NOISY': return s.noise >= L.NOISE_HIGH;
      case 'ETA': if (ctx.eta === undefined) ctx.eta = minEta(s); return ctx.eta !== null && ctx.eta < L.ETA_UNDER;
      case 'ALLY': for (i = 0; i < s.lastActs.length; i++) { var a = s.lastActs[i]; if (a.op !== op && a.segs.some(function (sg) { return m.indexOf(sg) >= 0; })) return true; } return false;
    }
    return false;
  }
  /** What op's program does this tick: {cell, act} or null. Line P (priority) first; then line M: THEN if its IF holds, else ELSE. Hacks apply here. */
  function evalProgram(s, op, ctx) {
    var p = s.prog[op];
    function test(cell) { var k = p[cell]; if (k === null) return null; var v = condTrue(s, op, k, ctx); return hackOf(s, op, cell, 'INVERT') ? !v : v; }
    function act(cell) { var k = p[cell]; if (k === null) return null; return hackOf(s, op, cell, 'SWAP') ? { cell: cell, act: 'WASTE', real: k } : { cell: cell, act: k }; }
    var t = test('P.if'); if (t === true && p['P.then'] !== null) return act('P.then');
    t = test('M.if'); if (t === true) return act('M.then'); if (t === false) return act('M.else');
    return null;
  }
  function cdOf(s, op, a) { return s.cd[op][a] || 0; }
  /** How many live units' forward routes use this street (the current street of a unit counts only when includeNow). */
  function usedBy(s, seg, includeNow) {
    var n = 0; liveUnits(s).forEach(function (u) { if (u.seg === null) return; if (includeNow && u.seg === seg) { n++; return; } var p = routeOf(s, u.to, u.type), hit = false; for (var i = 0; p && i + 1 < p.length; i++) if (segBetween(p[i], p[i + 1]) === seg) hit = true; if (hit) n++; });
    return n;
  }
  function bestStreet(s, op, ok, includeNow) { var best = null, bs = 0; mine(s, op).slice().sort().forEach(function (sg) { if (!ok(sg)) return; var n = usedBy(s, sg, includeNow); if (n > bs) { bs = n; best = sg; } }); return best; }
  function stranded(s) {
    var bad = null;
    liveUnits(s).forEach(function (u) { if (!bad && u.seg !== null && route(s, u.to, u.type, true) === null) bad = u.type + ' on its way'; });
    for (var j = s.squadNext; !bad && j < L.SQUAD_AT.length; j++) SQUAD_TYPES.forEach(function (t, k) { var e = ENTRIES[(j + k + s.seed) % 3]; if (!bad && route(s, e, t, true) === null) bad = t + ' from an entry'; });
    ['PATROL', 'RUNNER'].forEach(function (t) { ENTRIES.forEach(function (e) { if (!bad && route(s, e, t, true) === null) bad = t + ' from an entry'; }); });
    return bad;
  }
  function checkNoise(s) { while (s.noiseLvl < L.NOISE_AT.length && s.noise >= L.NOISE_AT[s.noiseLvl]) { var e = ENTRIES[ri(s, 3)]; spawnUnit(s, 'RUNNER', e, 0); s.noiseLvl++; log(s, 'noise', 'NOISE ' + s.noise + ' reaches ' + L.NOISE_AT[s.noiseLvl - 1] + ': the corp sends an extra fast RUNNER at entry ' + (ENTRIES.indexOf(e) + 1) + '.'); } }
  /** Try an action for op. Returns {segs, text} when it did something, or null (cooldown, no charge, no target). */
  function doAction(s, op, a) {
    if (cdOf(s, op, a) > 0) return null;
    var m = mine(s, op), us = onMine(s, op), sg, u;
    if (a === 'WASTE') { s.noise += L.NOISE_WASTE; checkNoise(s); return { segs: [], text: 'GLITCH (hacked): loud, nothing happens (noise +' + L.NOISE_WASTE + ')' }; }
    if (a === 'SUPPRESS') { if (!us.length) return null; m.forEach(function (x) { s.supp[x] = 1; }); s.noise += L.NOISE_GUN; checkNoise(s); return { segs: m.slice(), text: 'SUPPRESS: ' + us.length + ' unit(s) on its streets at half speed (loud)' }; }
    if (a === 'PIN') {
      var cand = us.filter(function (x) { return !x.pinned; }).sort(function (x, y) { return (y.jam > 0 ? 1 : 0) - (x.jam > 0 ? 1 : 0) || x.id - y.id; }); if (!cand.length) return null;
      u = cand[0]; var combo = u.jam > 0; u.stop = (combo ? Math.max(u.stop, L.PIN_TICKS) + L.PIN_COMBO : L.PIN_TICKS); u.pinned = true; s.cd[op].PIN = L.PIN_CD; s.noise += L.NOISE_PIN; checkNoise(s);
      return { segs: [u.seg], text: 'PIN ' + u.type + ' #' + u.id + ' for ' + u.stop + ' ticks' + (combo ? ' (COMBO jammed + pinned: +' + L.PIN_COMBO + ')' : '') + ' (louder)' };
    }
    if (a === 'ROADBLOCK') {
      if (s.charges.ROADBLOCK <= 0) return null; sg = bestStreet(s, op, function (x) { return !s.blocks[x]; }, true); if (!sg) return null;
      s.blocks[sg] = { dmg: 0, extra: 0 }; delete s.broken[sg]; s.charges.ROADBLOCK--; s.cd[op].ROADBLOCK = L.ROADBLOCK_CD; s.noise += L.NOISE_BLOCK; checkNoise(s);
      return { segs: [sg], text: 'ROADBLOCK on ' + sg + ': ' + blockMax(s, sg) + ' ticks to break (' + s.charges.ROADBLOCK + ' charges left, loud)' };
    }
    if (a === 'REINFORCE') {
      if (s.charges.REINFORCE <= 0) return null; var bl = m.filter(function (x) { return !!s.blocks[x]; }).sort(function (x, y) { return blockRem(s, x) - blockRem(s, y) || (x < y ? -1 : 1); }); if (!bl.length) return null;
      sg = bl[0]; s.blocks[sg].extra += L.REINFORCE_ADD; s.charges.REINFORCE--; s.cd[op].REINFORCE = L.REINFORCE_CD; return { segs: [sg], text: 'REINFORCE the block on ' + sg + ': ' + blockRem(s, sg) + ' ticks to break' };
    }
    if (a === 'SPOOF') {
      sg = bestStreet(s, op, function (x) { return !s.spoofs[x]; }, false); if (!sg) return null;
      s.spoofs[sg] = L.SPOOF_TTL; if (stranded(s)) { delete s.spoofs[sg]; return null; } s.cd[op].SPOOF = L.SPOOF_CD;
      return { segs: [sg], text: 'SPOOF ' + sg + ': the corp nav closes it for ' + L.SPOOF_TTL + ' ticks (scouts ignore it)' };
    }
    if (a === 'JAM') {
      var jc = us.filter(function (x) { return x.stop <= 0; }).sort(function (x, y) { return (y.type === 'SCOUT' ? 1 : 0) - (x.type === 'SCOUT' ? 1 : 0) || x.id - y.id; }); if (!jc.length) return null;
      u = jc[0]; u.stop = L.JAM_TICKS; u.jam = L.JAM_MARK; u.pinned = false; s.cd[op].JAM = L.JAM_CD; return { segs: [u.seg], text: 'JAM ' + u.type + ' #' + u.id + ' for ' + L.JAM_TICKS + ' ticks (quiet)' };
    }
    if (a === 'REBUILD') {
      if (s.charges.REBUILD <= 0) return null; var br = m.filter(function (x) { return !!s.broken[x]; }).sort(); if (!br.length) return null;
      sg = br[0]; delete s.broken[sg]; s.blocks[sg] = { dmg: 0, extra: 0 }; s.charges.REBUILD--; s.cd[op].REBUILD = L.REBUILD_CD; return { segs: [sg], text: 'REBUILD the block on ' + sg + ' (' + s.charges.REBUILD + ' left)' };
    }
    if (a === 'COOL') { if (s.noise <= 0) return null; s.noise = Math.max(0, s.noise - L.COOL_AMT); s.cd[op].COOL = L.COOL_CD; return { segs: [], text: 'COOL: noise down to ' + s.noise }; }
    return null;
  }
  function replan(s, u) { // a unit coming out of a jam / pin looks at the nav again: with the street ahead closed it turns back the long way
    var p = routeOf(s, u.to, u.type);
    if (p && p.length > 1 && p[1] === u.node) { var t = u.node; u.node = u.to; u.to = t; u.prog = Math.max(0, segLen(s, u.seg) - u.prog); log(s, 'combo', 'COMBO held + closed street: ' + u.type + ' #' + u.id + ' turns back and takes the long way.'); }
  }

  // ---- result ----
  function scrubbed(s) { return Math.min(L.EVIDENCE, Math.floor(s.tick / L.SCRUB_N)); }
  function finish(s, kind) {
    var res = { kind: kind, tick: s.tick, lost: kind === 'arrive' ? L.EVIDENCE - scrubbed(s) : 0 };
    s.result = res; s.phase = 'done';
    log(s, 'end', kind === 'arrive' ? 'The ' + s.arriver + ' reaches the site at tick ' + s.tick + '. ' + res.lost + ' evidence unscrubbed comes off integrity.' : 'No corp unit is left: the scrub finishes, no evidence lost.');
  }

  // ---- one tick ----
  function step(s) {
    if (s.phase !== 'run') return;
    s.tick++; s.fired = []; s.acts = []; s.supp = {};
    var stalledNow = {}, ctx = {};
    var plan = function (u) { if (!u.atSite && u.seg === null) { var p = routeOf(s, u.node, u.type); u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.prog = 0; u.stall = 0; } };
    s.units.forEach(plan);
    // programs, in operative order, each reading the state as the tick began plus the previous tick's acts (so order never decides)
    OP_ORDER.forEach(function (op) {
      Object.keys(s.cd[op]).forEach(function (k) { if (s.cd[op][k] > 0) s.cd[op][k]--; });
      if (s.busy[op] > 0) { s.busy[op]--; return; }
      if (s.ops[op] === null) return;
      var d = evalProgram(s, op, ctx); if (!d) return;
      var res = doAction(s, op, d.act); if (!res) return;
      s.fired.push({ op: op, cell: d.cell, act: d.act, line: d.cell.charAt(0) }); s.firedLog.push({ tick: s.tick, op: op, cell: d.cell, act: d.act });
      s.acts.push({ op: op, act: d.act, segs: res.segs });
      if (!(d.act === 'SUPPRESS' && s.lastActs.some(function (a) { return a.op === op && a.act === 'SUPPRESS'; }))) log(s, d.act === 'WASTE' ? 'glitch' : 'fire', cellName(op, d.cell) + ' fired: ' + res.text + '.');
    });
    s.units.forEach(function (u) {
      plan(u); if (u.atSite) return; if (u.jam > 0) u.jam--;
      var len = segLen(s, u.seg);
      if (u.stop > 0) { u.stop--; if (u.stop === 0) { u.pinned = false; replan(s, u); } return; }
      if (u.prog < len) { var rate = utRate(u.type); if (s.supp[u.seg]) rate = Math.max(1, Math.floor(rate / 2)); u.prog = Math.min(len, u.prog + rate); }
      if (u.prog >= len) {
        if (s.blocks[u.seg]) { stalledNow[u.seg] = (stalledNow[u.seg] || 0) + utBreach(u.type); u.stall++; if (u.stall === 1) log(s, 'stall', u.type + ' #' + u.id + ' stops at the block on ' + u.seg + ' (' + blockRem(s, u.seg) + ' ticks to break).'); }
        else { u.node = u.to; u.seg = null; u.to = null; if (u.node === SITE) { u.atSite = true; if (s.arrival === null) { s.arrival = s.tick; s.arriver = u.type + ' #' + u.id; } } }
      }
    });
    Object.keys(stalledNow).sort().forEach(function (sg) { var b = s.blocks[sg]; b.dmg += stalledNow[sg]; if (blockRem(s, sg) <= 0) { delete s.blocks[sg]; s.broken[sg] = s.tick; log(s, 'break', 'The block on ' + sg + ' is broken.'); } });
    Object.keys(s.spoofs).sort().forEach(function (sg) { s.spoofs[sg]--; if (s.spoofs[sg] <= 0) { delete s.spoofs[sg]; log(s, 'spoof', 'The spoof on ' + sg + ' expires: the corp nav sees the street again.'); } });
    s.lastActs = s.acts;
    if (s.arrival !== null) return finish(s, 'arrive');
    if (s.tick >= L.MAX_T) return finish(s, 'none');
    if (s.squadNext < L.SQUAD_AT.length && s.tick >= L.SQUAD_AT[s.squadNext]) return spawnSquad(s);
    if (!liveUnits(s).length && s.squadNext >= L.SQUAD_AT.length) return finish(s, 'none');
  }
  /** Leave the pause and run until the next squad appears or the raid ends. */
  function resume(s) { if (s.phase === 'plan') { s.phase = 'run'; s.snaps = []; } var g = 0; while (s.phase === 'run' && g++ < 2000) step(s); }
  /** Predicted first-arrival tick if you edit nothing more (null if none arrives). */
  function eta(s) { var c = clone(s); resume(c); while (c.phase === 'plan') resume(c); return c.arrival; }
  /** The result if you edit nothing more (the future hacks are already decided, so this is exact). */
  function outcome(s) { var c = clone(s); while (c.phase !== 'done') resume(c); return c.result; }
  /** The raid played from a script: one entry per pause {ops:{OP:block}, cells:{OP:{cell:chip}}, patch:[[op,hackId]]}. */
  function playScript(seed, script) {
    var s = newRaid(seed), i = 0;
    while (s.phase !== 'done') {
      var st = script[i++] || {};
      Object.keys(st.ops || {}).forEach(function (k) { assign(s, k, st.ops[k]); });
      (st.patch || []).forEach(function (p) { patch(s, p[0], p[1]); });
      Object.keys(st.cells || {}).forEach(function (k) { Object.keys(st.cells[k]).forEach(function (cell) { setCell(s, k, cell, st.cells[k][cell]); }); });
      resume(s);
    }
    return s;
  }
  /** Ticks each live corp unit needs on its current belief-route (for the readout). */
  function unitTicks(s) {
    var out = [];
    liveUnits(s).forEach(function (u) { var from = u.seg !== null ? u.to : u.node, p = routeOf(s, from, u.type); out.push({ key: u.type + '#' + u.id, type: u.type, ticks: p ? routeTicks(s, p, u.type) + (u.seg !== null ? Math.ceil((segLen(s, u.seg) - u.prog) / utRate(u.type)) : 0) : null }); });
    return out;
  }
  function segInfo(s, sg) { return { block: blockRem(s, sg), spoof: s.spoofs[sg] || 0, sup: !!s.supp[sg], broken: !!s.broken[sg], alley: SEGBY[sg].alley }; }

  var API = { LEVERS: LEVERS, R: R, SITE: SITE, ENTRIES: ENTRIES, TYPE_NAME: TYPE_NAME, UT: UT, SQUAD_TYPES: SQUAD_TYPES, OPS: OPS, OP_ORDER: OP_ORDER, CELLS: CELLS, CHIPS: CHIPS, OPSET: OPSET, HACK_BLURB: HACK_BLURB,
    SEGS: SEGS, SEGBY: SEGBY, ADJ: ADJ, BLOCKSEGS: BLOCKSEGS, SEGBLOCKS: SEGBLOCKS, ALLEYS: ALLEYS, RIVER_ROW: RIVER_ROW, BRIDGES: BRIDGES,
    nid: nid, nrc: nrc, segBetween: segBetween, newRaid: newRaid, clone: clone, undo: undo, whyCell: whyCell, setCell: setCell, assign: assign, patch: patch, step: step, resume: resume, eta: eta, outcome: outcome,
    route: route, routeOf: routeOf, routeTicks: routeTicks, liveUnits: liveUnits, stranded: stranded, playScript: playScript, segInfo: segInfo, unitTicks: unitTicks, mine: mine, onMine: onMine, blockRem: blockRem,
    scrubbed: scrubbed, utRate: utRate, utBreach: utBreach, segLen: segLen, minEta: minEta, cellName: cellName, condTrue: condTrue, evalProgram: evalProgram, doAction: doAction, genHacks: genHacks, ri: ri, rnd: rnd };
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.PG = API;
})(typeof window !== 'undefined' ? window : this);
