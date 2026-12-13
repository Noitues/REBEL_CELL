// Mock I: Scrub (mazing tower defense). Pure deterministic sim (no DOM, no Math.random; seeded LCG for the deck and noise units).
// Works in node (require) and in the page (global SC). Every tuning number is in LEVERS.
(function (root) {
  'use strict';
  var LEVERS = {
    LOSS_FLOOR: 1,       // the site always falls: when a corp unit arrives at least this much evidence is lost, however much is scrubbed
    EVIDENCE: 10,        // evidence to scrub; unscrubbed evidence comes off integrity when the first corp unit reaches the site
    SCRUB_N: 10,         // one evidence is scrubbed every N ticks while the corp walks
    SEG_LEN: 8,          // progress needed to walk one street segment
    RATE: 2,             // progress per tick for a normal unit (so 4 ticks per segment)
    RATE_FAST: 3,        // extra fast units sent by noise
    SLOW_MULT: 2,        // SLOW (traffic lights): the segment takes this many times longer
    BREAK_K: 6,          // BLOCK: ticks one normal unit needs to break it
    BREACH_MULT: 3,      // BREACHER breaks blocks this many times faster
    SAPPER_MULT: 1.5,    // blocks on a SAPPER's segments take this many times longer to break
    WIPE_MULT: 3,        // from the press, the scrub runs this many times faster; the stash is burned (0 credits)
    STASH_LO: 3, STASH_HI: 10, // the site's stash (credits), dealt per raid between these; kept unless you wipe. NOT part of the score
    SQUAD_AT: [0, 10, 20], // tick at which each squad appears (the raid pauses for you then)
    DRAW: 6, PLAYS: 4,
    NOISE_BLOCK: 3, NOISE_BOMB: 5, NOISE_GUN: 1, // loud tools add noise
    NOISE_AT: [7, 15],   // at each threshold the corp sends one extra fast unit
    MAX_T: 400
  };
  var L = LEVERS;
  var R = 5, SITE = 22, ENTRIES = [0, 2, 4];
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' };
  var UT = { PATROL: { rate: 'RATE', breach: 1, scout: false, blurb: 'plain walker' }, SCOUT: { rate: 'RATE', breach: 1, scout: true, blurb: 'sees through spoofs (unless a HACKER covers the street)' },
    BREACHER: { rate: 'RATE', breach: 'BREACH_MULT', scout: false, blurb: 'breaks blocks 3x faster' }, RUNNER: { rate: 'RATE_FAST', breach: 1, scout: false, blurb: 'extra fast unit sent by noise' } };
  var SQUAD_TYPES = ['PATROL', 'SCOUT', 'BREACHER'];
  var CARDS = {
    SPOOF: { name: 'SPOOF', loud: false, target: 'seg', rule: 'False intel: the corp nav treats a street segment as closed. SCOUTs ignore it. Quiet.' },
    BLOCK: { name: 'BLOCK', loud: true, target: 'seg', rule: 'Roadblock or burning car: units stop and break it (' + L.BREAK_K + ' ticks for one unit). Loud.' },
    SLOW: { name: 'SLOW', loud: false, target: 'seg', rule: 'Traffic lights: the segment takes double time. Quiet.' },
    BOMB: { name: 'CAR BOMB', loud: true, target: 'unit', rule: 'Rare, one use: removes the unit you click. The only way a unit is ever removed. Loud.' }
  };
  var OPS = {
    GUNNER: { type: 'A', blurb: 'Suppressing fire: units on the 4 streets around its block move at half speed. Loud, never kills.' },
    SAPPER: { type: 'D', blurb: 'Blocks on the 4 streets around its block take +50% to break.' },
    HACKER: { type: 'S', blurb: 'Spoofs on the 4 streets around its block fool SCOUTs too.' },
    FIXER: { type: 'H', blurb: 'Rebuilds one broken block on the 4 streets around its block, once.' }
  };
  var OP_ORDER = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];
  var DECK = ['SPOOF', 'SPOOF', 'SPOOF', 'SPOOF', 'SPOOF', 'SPOOF', 'BLOCK', 'BLOCK', 'BLOCK', 'BLOCK', 'BLOCK', 'SLOW', 'SLOW', 'SLOW', 'SLOW', 'SLOW', 'BOMB', 'BOMB'];

  // ---- the street graph: an irregular district on a 5x5 intersection lattice (nodes 0..24, id = r*5+c), 16 blocks ----
  // Only these streets exist (id:length; hN_M / vN_M are lattice streets, xA_B is an alley joining intersections A and B). Streets have
  // uneven lengths, the river between block rows 1 and 2 leaves two bridges (v1_2, v1_4), blocks with no street between them are one big lot,
  // and some intersections are dead ends. Streets never change; you change what is on them.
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
  // alleys count as streets around the block their corners touch (so an operative can cover them)
  ALLEYS.forEach(function (id) { var al = SEGBY[id], ra = Math.floor(al.a / R), ca = al.a % R, rb = Math.floor(al.b / R), cb = al.b % R, bi = Math.min(ra, rb) * 4 + Math.min(ca, cb); BLOCKSEGS[bi].push(id); SEGBLOCKS[id].push(bi); });
  function segBetween(a, b) { var l = ADJ[a], best = null; for (var i = 0; i < l.length; i++) if (l[i].to === b && (best === null || SEGBY[l[i].seg].len < SEGBY[best].len)) best = l[i].seg; return best; }
  function nrc(n) { return { r: Math.floor(n / R), c: n % R }; }

  // ---- rng (LCG) ----
  function rnd(s) { s.rng = (Math.imul(s.rng, 1664525) + 1013904223) >>> 0; return s.rng / 4294967296; }
  function ri(s, n) { return Math.floor(rnd(s) * n); }

  function log(s, kind, text) { s.log.push({ tick: s.tick, kind: kind, text: text }); }
  function utRate(t) { return L[UT[t].rate]; }
  function utBreach(t) { var b = UT[t].breach; return typeof b === 'string' ? L[b] : b; }

  // ---- effects of operatives, blocks, spoofs ----
  function covers(s, op, seg) { var b = s.ops[op]; return b !== null && b !== undefined && BLOCKSEGS[b].indexOf(seg) >= 0; }
  function blockMax(s, seg) { return Math.ceil(L.BREAK_K * (covers(s, 'SAPPER', seg) ? L.SAPPER_MULT : 1)); }
  function blockRem(s, seg) { var b = s.blocks[seg]; return b ? Math.max(0, blockMax(s, seg) - b.dmg) : 0; }
  function fooled(s, seg, type) { return !!s.spoofs[seg] && (!UT[type].scout || covers(s, 'HACKER', seg)); }
  function segLen(s, seg) { return SEGBY[seg].len * (s.slows[seg] ? L.SLOW_MULT : 1); }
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
  /** Cost in ticks of a route for one unit type (walk + stalls), for the readout. */
  function routeTicks(s, p, type) { var t = 0; for (var i = 0; i + 1 < p.length; i++) { var sg = segBetween(p[i], p[i + 1]); t += Math.ceil(segLen(s, sg) / utRate(type)) + Math.ceil(blockRem(s, sg) / utBreach(type)); } return t; }

  // ---- state ----
  function newRaid(seed) {
    var s = { seed: seed, rng: (seed * 2654435761) >>> 0, tick: 0, phase: 'plan', squadNext: 0, units: [], nextUid: 1, blocks: {}, spoofs: {}, slows: {}, ops: { GUNNER: null, SAPPER: null, HACKER: null, FIXER: null },
      fixerUsed: false, rebuild: {}, deck: DECK.slice(), deckPos: 0, hand: [], plays: 0, snaps: [], noise: 0, noiseLvl: 0, pts: 0, wipeAt: null, stash: 0, arrival: null, arriver: null, result: null, log: [], bombs: 0 };
    for (var i = s.deck.length - 1; i > 0; i--) { var j = ri(s, i + 1), t = s.deck[i]; s.deck[i] = s.deck[j]; s.deck[j] = t; }
    s.stash = L.STASH_LO + ri(s, L.STASH_HI - L.STASH_LO + 1);
    spawnSquad(s); return s;
  }
  function spawnUnit(s, type, node, squad) { var u = { id: s.nextUid++, type: type, squad: squad, node: node, seg: null, to: null, prog: 0, stall: 0, alive: true, atSite: false }; s.units.push(u); return u; }
  function spawnSquad(s) {
    var i = s.squadNext++;
    SQUAD_TYPES.forEach(function (t, k) { spawnUnit(s, t, ENTRIES[(i + k) % 3], i + 1); });
    s.hand = []; for (var k = 0; k < L.DRAW && s.deckPos < s.deck.length; k++) s.hand.push({ kind: s.deck[s.deckPos++], used: false });
    s.plays = 0; s.snaps = []; s.phase = 'plan';
    log(s, 'squad', 'SQUAD ' + (i + 1) + ' appears at the corp entries (' + SQUAD_TYPES.join(', ') + '). Pause: draw ' + s.hand.length + ', play up to ' + L.PLAYS + '.');
  }
  function clone(s) { var c = JSON.parse(JSON.stringify(s, function (k, v) { return k === 'snaps' ? undefined : v; })); c.snaps = []; c.log = []; return c; }
  function snap(s) { s.snaps.push(JSON.stringify(s, function (k, v) { return k === 'snaps' ? undefined : v; })); }
  function undo(s) { if (s.phase !== 'plan' || !s.snaps.length) return false; var o = JSON.parse(s.snaps.pop()); for (var k in o) s[k] = o[k]; return true; }

  // ---- placement ----
  function liveUnits(s) { return s.units.filter(function (u) { return u.alive && !u.atSite; }); }
  /** Describes a unit with no route left (or null): the placement that caused it is refused. */
  function stranded(s) {
    var bad = null;
    liveUnits(s).forEach(function (u) { if (!bad && route(s, u.seg !== null ? u.to : u.node, u.type, true) === null) bad = u.type + ' on its way'; });
    for (var j = s.squadNext; !bad && j < L.SQUAD_AT.length; j++) SQUAD_TYPES.forEach(function (t, k) { var e = ENTRIES[(j + k) % 3]; if (!bad && route(s, e, t, true) === null) bad = t + ' from entry ' + (((j + k) % 3) + 1); });
    ['PATROL', 'RUNNER'].forEach(function (t) { ENTRIES.forEach(function (e, k) { if (!bad && route(s, e, t, true) === null) bad = t + ' from entry ' + (k + 1); }); });
    return bad;
  }
  /** '' if card i may target t, else the reason. t is a segment id (SPOOF/BLOCK/SLOW) or a unit id (BOMB). */
  function why(s, i, t) {
    if (s.phase !== 'plan') return 'Cards can only be played at a pause.';
    var h = s.hand[i]; if (!h || h.used) return 'That card is already played.';
    if (s.plays >= L.PLAYS) return 'Already played ' + L.PLAYS + ' cards at this pause.';
    var k = h.kind;
    if (k === 'BOMB') { var u = s.units.filter(function (x) { return x.id === t; })[0]; return u && u.alive && !u.atSite ? '' : 'CAR BOMB needs a corp unit on the board.'; }
    if (!SEGBY[t]) return 'Pick a street segment.';
    if (k === 'BLOCK') return s.blocks[t] ? 'A block is already there.' : '';
    if (k === 'SLOW') return s.slows[t] ? 'Traffic lights are already there.' : '';
    if (s.spoofs[t]) return 'Already spoofed.';
    s.spoofs[t] = 1; var bad = stranded(s); delete s.spoofs[t];
    return bad ? 'Refused: no route would remain for ' + bad + '.' : '';
  }
  function targets(s, i) {
    var h = s.hand[i]; if (!h || h.used || s.phase !== 'plan' || s.plays >= L.PLAYS) return [];
    var pool = h.kind === 'BOMB' ? liveUnits(s).map(function (u) { return u.id; }) : SEGS.map(function (x) { return x.id; });
    return pool.filter(function (t) { return why(s, i, t) === ''; });
  }
  function play(s, i, t) {
    var m = why(s, i, t); if (m) return m; snap(s); var h = s.hand[i], k = h.kind; h.used = true; s.plays++;
    if (k === 'SPOOF') { s.spoofs[t] = 1; log(s, 'play', 'SPOOF on ' + t + ': the corp believes it is closed (scouts ' + (covers(s, 'HACKER', t) ? 'are fooled too (HACKER)' : 'ignore it') + ').'); }
    else if (k === 'SLOW') { s.slows[t] = 1; log(s, 'play', 'SLOW on ' + t + ': the segment takes ' + L.SLOW_MULT + 'x as long.'); }
    else if (k === 'BLOCK') { s.blocks[t] = { dmg: 0 }; s.noise += L.NOISE_BLOCK; log(s, 'play', 'BLOCK on ' + t + ': ' + blockMax(s, t) + ' ticks to break (loud, noise +' + L.NOISE_BLOCK + ').'); checkNoise(s); }
    else { var u = s.units.filter(function (x) { return x.id === t; })[0]; u.alive = false; s.bombs++; s.noise += L.NOISE_BOMB; log(s, 'play', 'CAR BOMB removes ' + u.type + ' #' + u.id + ' (loud, noise +' + L.NOISE_BOMB + ').'); checkNoise(s); }
    return '';
  }
  /** Place an operative on a block (0..15) or take it off (null). One per block. */
  function assign(s, op, b) {
    if (s.phase !== 'plan') return 'Operatives only move at a pause.';
    if (b !== null) { if (!(b >= 0 && b < 16)) return 'Pick a block rooftop.'; for (var k in s.ops) if (k !== op && s.ops[k] === b) return k + ' is already on that rooftop.'; }
    if (s.ops[op] === b) return ''; snap(s); s.ops[op] = b; return '';
  }
  function wipe(s) {
    if (s.phase === 'done') return 'The raid is over.'; if (s.wipeAt !== null) return 'The wipe is already running.';
    s.wipeAt = s.tick; log(s, 'wipe', 'CASCADE WIPE started: the scrub runs ' + L.WIPE_MULT + 'x faster from now, and the stash (' + s.stash + ' credits) is burned.'); return '';
  }
  function checkNoise(s) { while (s.noiseLvl < L.NOISE_AT.length && s.noise >= L.NOISE_AT[s.noiseLvl]) { var e = ENTRIES[ri(s, 3)]; spawnUnit(s, 'RUNNER', e, 0); s.noiseLvl++; log(s, 'noise', 'NOISE ' + s.noise + ' reaches ' + L.NOISE_AT[s.noiseLvl - 1] + ': the corp sends an extra fast RUNNER at entry ' + (ENTRIES.indexOf(e) + 1) + '.'); } }

  // ---- result ----
  /** Evidence scrubbed so far: scrub points accrue 1 per tick (WIPE_MULT per tick after a wipe), one evidence per SCRUB_N points. */
  function scrubbed(s) { return Math.min(L.EVIDENCE, Math.floor(s.pts / L.SCRUB_N)); }
  /** Score = evidence still unscrubbed when the first corp unit arrives. The stash is a separate number (0 if wiped). */
  function finish(s, kind) {
    var res = { kind: kind, tick: s.tick, wiped: s.wipeAt !== null, stash: s.wipeAt !== null ? 0 : s.stash, lost: kind === 'arrive' ? Math.max(L.LOSS_FLOOR, L.EVIDENCE - scrubbed(s)) : 0 };
    s.result = res; s.phase = 'done';
    log(s, 'end', kind === 'arrive' ? 'The ' + s.arriver + ' reaches the site at tick ' + s.tick + '. ' + res.lost + ' evidence unscrubbed comes off integrity. Stash kept: ' + res.stash + (res.wiped ? ' (burned by the wipe)' : '') + '.' : 'No corp unit is left: the scrub finishes, no evidence lost. Stash kept: ' + res.stash + '.');
  }

  // ---- one tick ----
  function step(s) {
    if (s.phase !== 'run') return;
    s.tick++; s.pts += s.wipeAt !== null ? L.WIPE_MULT : 1; var fire = false, stalledNow = {};
    s.units.forEach(function (u) {
      if (!u.alive || u.atSite) return;
      if (u.seg === null) { var p = routeOf(s, u.node, u.type); u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.prog = 0; u.stall = 0; }
      var len = segLen(s, u.seg);
      if (u.prog < len) { var rate = utRate(u.type); if (covers(s, 'GUNNER', u.seg)) { rate = Math.max(1, Math.floor(rate / 2)); fire = true; } u.prog = Math.min(len, u.prog + rate); }
      if (u.prog >= len) {
        if (s.blocks[u.seg]) { stalledNow[u.seg] = (stalledNow[u.seg] || 0) + utBreach(u.type); u.stall++; if (u.stall === 1) log(s, 'stall', u.type + ' #' + u.id + ' stops at the block on ' + u.seg + ' (' + blockRem(s, u.seg) + ' ticks to break).'); }
        else { u.node = u.to; u.seg = null; u.to = null; if (u.node === SITE) { u.atSite = true; if (s.arrival === null) { s.arrival = s.tick; s.arriver = u.type + ' #' + u.id; } } }
      }
    });
    Object.keys(stalledNow).sort().forEach(function (sg) { var b = s.blocks[sg]; b.dmg += stalledNow[sg]; if (blockRem(s, sg) <= 0) { delete s.blocks[sg]; s.rebuild[sg] = s.tick; log(s, 'break', 'The block on ' + sg + ' is broken.'); } });
    Object.keys(s.rebuild).sort().forEach(function (sg) {
      if (s.rebuild[sg] >= s.tick) return; var f = s.ops.FIXER; delete s.rebuild[sg];
      if (f !== null && !s.fixerUsed && BLOCKSEGS[f].indexOf(sg) >= 0) { s.fixerUsed = true; s.blocks[sg] = { dmg: 0 }; log(s, 'fix', 'FIXER rebuilds the block on ' + sg + ' (once).'); } });
    if (fire) { s.noise += L.NOISE_GUN; checkNoise(s); }
    if (s.arrival !== null) return finish(s, 'arrive');
    if (s.tick >= L.MAX_T) return finish(s, 'none');
    if (s.squadNext < L.SQUAD_AT.length && s.tick >= L.SQUAD_AT[s.squadNext]) return spawnSquad(s);
    if (!liveUnits(s).length && s.squadNext >= L.SQUAD_AT.length) return finish(s, 'none');
  }
  /** Leave the pause and run until the next squad appears or the raid ends. */
  function resume(s) { if (s.phase === 'plan') { s.phase = 'run'; s.snaps = []; } var g = 0; while (s.phase === 'run' && g++ < 2000) step(s); }
  /** Predicted tick the first corp unit reaches the site if you play nothing more (null if none will). */
  function eta(s) { var c = clone(s); resume(c); while (c.phase === 'plan') resume(c); return c.arrival; }
  /** The result if nothing more is played (wipe included). */
  function outcome(s) { var c = clone(s); while (c.phase !== 'done') resume(c); return c.result; }
  /** The raid played from a script: one entry per pause {ops:{OP:block}, plays:[[card,target]], wipe:bool}. */
  function playScript(seed, script) {
    var s = newRaid(seed), i = 0;
    while (s.phase !== 'done') {
      var st = script[i++] || {};
      Object.keys(st.ops || {}).forEach(function (k) { assign(s, k, st.ops[k]); });
      (st.plays || []).forEach(function (p) { var idx = -1; s.hand.forEach(function (h, k) { if (idx < 0 && !h.used && h.kind === p[0]) idx = k; }); if (idx >= 0) play(s, idx, p[1]); });
      if (st.wipe) wipe(s);
      resume(s);
    }
    return s;
  }
  /** Ticks each corp unit needs to reach the site on its current belief-route (live units, plus the units of squads still to come). */
  function unitTicks(s) {
    var out = [];
    liveUnits(s).forEach(function (u) { var from = u.seg !== null ? u.to : u.node, p = routeOf(s, from, u.type); out.push({ key: u.type + '#' + u.id, type: u.type, ticks: p ? routeTicks(s, p, u.type) + (u.seg !== null ? Math.ceil((segLen(s, u.seg) - u.prog) / utRate(u.type)) : 0) : null }); });
    for (var j = s.squadNext; j < L.SQUAD_AT.length; j++) SQUAD_TYPES.forEach(function (t, k) { var e = ENTRIES[(j + k) % 3], p = routeOf(s, e, t); out.push({ key: t + '@' + (((j + k) % 3) + 1) + 's' + (j + 1), type: t, ticks: p ? routeTicks(s, p, t) : null }); });
    return out;
  }
  /** What playing card i on target t would do: per-unit tick changes, the new first-arrival ETA and the evidence it would cost (null if refused). */
  function preview(s, i, t) {
    var c = clone(s); if (play(c, i, t) !== '') return null; var a = unitTicks(s), b = unitTicks(c), d = [];
    a.forEach(function (x, k) { if (x.ticks !== b[k].ticks) d.push({ key: x.key, type: x.type, from: x.ticks, to: b[k].ticks }); });
    var e0 = eta(s), e1 = eta(c); return { deltas: d, changed: d.length > 0 || e0 !== e1, eta0: e0, eta1: e1, lost0: outcome(s).lost, lost1: outcome(c).lost };
  }
  function segInfo(s, sg) {
    var base = Math.ceil(SEGBY[sg].len / L.RATE), len = Math.ceil(segLen(s, sg) / L.RATE), extra = len - base + Math.ceil(blockRem(s, sg)), sup = covers(s, 'GUNNER', sg);
    if (sup) extra += Math.ceil(segLen(s, sg) / Math.max(1, Math.floor(L.RATE / 2))) - len;
    return { extra: extra, alley: SEGBY[sg].alley, block: blockRem(s, sg), slow: !!s.slows[sg], spoof: !!s.spoofs[sg], sup: sup };
  }

  var API = { LEVERS: LEVERS, R: R, SITE: SITE, ENTRIES: ENTRIES, TYPE_NAME: TYPE_NAME, UT: UT, SQUAD_TYPES: SQUAD_TYPES, CARDS: CARDS, OPS: OPS, OP_ORDER: OP_ORDER, SEGS: SEGS, SEGBY: SEGBY, ADJ: ADJ, BLOCKSEGS: BLOCKSEGS, SEGBLOCKS: SEGBLOCKS,
    nid: nid, nrc: nrc, segBetween: segBetween, newRaid: newRaid, clone: clone, undo: undo, why: why, targets: targets, play: play, assign: assign, wipe: wipe, step: step, resume: resume, eta: eta, outcome: outcome, route: route, routeOf: routeOf, routeTicks: routeTicks,
    liveUnits: liveUnits, stranded: stranded, playScript: playScript, segInfo: segInfo, unitTicks: unitTicks, preview: preview, ALLEYS: ALLEYS, RIVER_ROW: RIVER_ROW, BRIDGES: BRIDGES, covers: covers, blockRem: blockRem, scrubbed: scrubbed, utRate: utRate, utBreach: utBreach, segLen: segLen, ri: ri, rnd: rnd };
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.SC = API;
})(typeof window !== 'undefined' ? window : this);
