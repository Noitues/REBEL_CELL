// Mock K: Operative Wheels. Pure deterministic sim (no DOM, no Math.random; seeded hash for spins, seeded LCG for noise units).
// Works in node (require) and in the page (global WH). Every tuning number is in LEVERS.
// The district, routes, unit types and noise meter come from mock J (raid_mock_program) / mock I; no program table, no street cards, no wipe, no floor.
// Each operative's raid wheel IS its netrun deck: one wedge per card. At each pause all four wheels spin (seeded, shown before you act); the landed wedge's
// FAMILY sets the effect, its RARITY the strength (common 1, uncommon 2, rare 3), its CLASS the wedge type. Everything is a stall; only a rare HAYWIRE removes a unit.
(function (root) {
  'use strict';
  var LEVERS = {
    EVIDENCE: 10,        // evidence to scrub; unscrubbed evidence comes off integrity when the first corp unit reaches the site (no floor)
    SCRUB_N: 8,          // one evidence is scrubbed every N ticks, automatically
    RATE: 2, RATE_FAST: 3, // progress per tick for a normal unit / the extra fast units noise sends
    BREAK_K: 10,         // base block size: ticks one normal unit needs to break it
    BREACH_MULT: 3,      // BREACHER breaks blocks this many times faster
    SQUAD_AT: [0, 10, 20], // tick at which each squad appears; the raid pauses then, the wheels spin (3 pauses)
    NOISE_GUN: 1, NOISE_PIN: 1, NOISE_BLOCK: 3, // loud actions add noise (GUNNER fire, pins, BLAST rubble)
    NOISE_AT: [10, 22],  // at each threshold the corp sends one extra fast RUNNER
    STR: { C: 1, U: 2, R: 3 }, // rarity -> strength
    SLOW: [1, 0.4, 0.4, 0.3], // speed multiplier by strength (index = strength): AIM and VIRUS
    PIN: [0, 6, 8, 10], PIN_CD: 2, PIN_CHAIN: 2, PIN_COMBO_CHAIN: 3, // FOLLOW-UP: ticks by strength, cooldown, units pinned in a chain (3 when the first is jammed)
    HOT_STEP: 0.16, HOT_MIN: 0.15, // HOT: speed = 1 - HOT_STEP * strength * ticks on the same street (never under HOT_MIN)
    VIRUS_TICKS: 9, VIRUS_SPREAD: 7, // VIRUS: infection lasts this long (refreshed on my streets); spread to a unit behind lasts this long
    TRAP_TICKS: [0, 10, 14, 18], TRAP_MAX: 5, DELAY_CD: 3, TRAP_COMBO: 5, // DELAY trap: block size by strength, traps alive at once, cooldown, bonus next to BLAST rubble
    BLAST_TICKS: [0, 12, 16, 20], // BLAST rubble: block size by strength (two adjacent streets)
    MARK_TICKS: 6,       // MARK stays on a unit this long (refreshed while it is on my streets); marked units take double from allies
    JAM: [0, 6, 8, 10], JAM_CD: 3, JAM_MARK: 6, JAM_AIM: 2, // JAM: stop by strength, cooldown, the "jammed" window (FOLLOW-UP combo), bonus on the type AIM chose
    HAY_STOP: [0, 3, 4, 5], HAY_CD: 4, HAY_KILLS: 1, // HAYWIRE: pair fights, both stop; the rare one removes a unit (max per spin)
    REFLECT_REC: [0, 0.3, 0.5, 0.65], // REFLECT: share of the hit a block takes that it repairs
    DRAIN_DIV: 2,        // DRAIN: strength points per 1 noise cooled, counted per unit-tick of stall on my streets
    DECK_MIN: 3, DRAFT_ACTIONS: 2, DRAFT_W: { C: 6, U: 3, R: 1.5 }, // draft: cards in a deck at least, actions per draft (take 1 of 3 or remove 1), offer weights by rarity
    MAX_T: 400
  };
  var L = LEVERS;
  var R = 5, SITE = 22, ENTRIES = [0, 2, 4];
  var UT = { PATROL: { rate: 'RATE', breach: 1, scout: false, blurb: 'plain walker' }, SCOUT: { rate: 'RATE', breach: 1, scout: true, blurb: 'does not trip hidden DELAY traps' },
    BREACHER: { rate: 'RATE', breach: 'BREACH_MULT', scout: false, blurb: 'breaks blocks 3x faster' }, RUNNER: { rate: 'RATE_FAST', breach: 1, scout: false, blurb: 'extra fast unit sent by noise' } };
  var SQUAD_TYPES = ['PATROL', 'SCOUT', 'BREACHER'];
  var OPS = {
    GUNNER: { type: 'A', cls: 'GUNNER', blurb: 'ATTACK wheel. Loud, never kills: pins and slows units on the 4 streets around its rooftop.' },
    SAPPER: { type: 'D', cls: 'SAPPER', blurb: 'DEFEND wheel. Blocks, traps and a slow that spreads.' },
    HACKER: { type: 'S', cls: 'HACKER', blurb: 'STATUS wheel. Marks, jams and turns units on each other. Quiet.' },
    FIXER: { type: 'H', cls: 'FIXER', blurb: 'HEAL wheel. Repairs blocks as they are hit, cools the noise, respins an ally.' }
  };
  var OP_ORDER = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' };
  // ---- families (tools/proto_web/export_fourwedge/data/families.json): name -> class, with the raid effect in one line ----
  var FAMILIES = {
    'FOLLOW-UP': { cls: 'GUNNER', blurb: 'pin a unit, then the next one too (a jammed first unit chains 3)' },
    HOT: { cls: 'GUNNER', blurb: 'suppress that grows each tick a unit stays on the same street' },
    AIM: { cls: 'GUNNER', blurb: 'suppress the chosen unit type (the closest one) within 2 streets' },
    VIRUS: { cls: 'SAPPER', blurb: 'slow that spreads to the units behind' },
    DELAY: { cls: 'SAPPER', blurb: 'hidden trap: a roadblock drops when a unit arrives' },
    BLAST: { cls: 'SAPPER', blurb: 'rubble closes 2 adjacent streets for a while (loud)' },
    MARK: { cls: 'HACKER', blurb: 'allies\' effects on the marked unit are doubled' },
    JAM: { cls: 'HACKER', blurb: 'stop a unit for N ticks' },
    HAYWIRE: { cls: 'HACKER', blurb: 'units sharing a street turn on each other (the rare one can take a unit out)' },
    REFLECT: { cls: 'FIXER', blurb: 'roadblocks on my streets repair as they are hit' },
    DRAIN: { cls: 'FIXER', blurb: 'cool the noise for every tick of stall dealt on my streets' },
    REWIRE: { cls: 'FIXER', blurb: 'respin the weakest ally wheel (when the wheels spin)' }
  };
  var FAMILY_ORDER = ['FOLLOW-UP', 'HOT', 'AIM', 'VIRUS', 'DELAY', 'BLAST', 'MARK', 'JAM', 'HAYWIRE', 'REFLECT', 'DRAIN', 'REWIRE'];
  // ---- cards (cards.json, plays_as any, common / uncommon / rare of the 12 raid families): id:FAMILY:RARITY ----
  var CARD_SRC = 'ALL:BLAST:U VIRUS:VIRUS:C JAM:JAM:C MARK:MARK:C WEAKENED:JAM:C TOXIN:DRAIN:C EXPOSED:MARK:C EXPLOIT:MARK:C SIDEEFFECT:MARK:R CORRODE:VIRUS:C THORNS:REFLECT:C DELAY:DELAY:C REFLECT:REFLECT:C CASCADE:FOLLOW-UP:C BOMB:DELAY:C FOLLOWUP:FOLLOW-UP:C COUNTER:REFLECT:C PAYLOAD:VIRUS:U DETONATE:DELAY:U FORTIFY:REFLECT:C INCUBATE:VIRUS:R CARRIER:VIRUS:R DEADLINE:DELAY:R BULWARK:REFLECT:R BREACH:FOLLOW-UP:R SPOILS:FOLLOW-UP:R HOT:HOT:C SALVO:HOT:U FIRENOW:HOT:C BELT:HOT:R MOMENTUM:FOLLOW-UP:R BLAST:BLAST:C FIRESTORM:BLAST:U WIDEBAND:BLAST:R KILLLIST:MARK:R PAINT:MARK:C EXECUTE:MARK:U BLACKOUT:JAM:C SCRAMBLE:JAM:C SHORTCIRCUIT:JAM:R AIM:AIM:C NUDGE:AIM:C LOCKON:AIM:C FOCUS:AIM:R ANCHOR:AIM:U HAYWIRE:HAYWIRE:C PUPPET:HAYWIRE:U FEEDBACK:HAYWIRE:R DRAIN:DRAIN:C TRIAGE:DRAIN:C LIFELINE:DRAIN:R TURRET:REWIRE:C MEDIC:REWIRE:C WALLMODE:REWIRE:C SIGMODE:REWIRE:C SOLDER:REWIRE:R OVERDRAW:DRAIN:C RAMPAGE:FOLLOW-UP:U';
  var CARDS = {}, CARD_LIST = [];
  CARD_SRC.split(' ').forEach(function (t) { var p = t.split(':'), c = { id: p[0], fam: p[1], cls: FAMILIES[p[1]].cls, rar: p[2], str: L.STR[p[2]] }; CARDS[c.id] = c; CARD_LIST.push(c); });
  var STARTER = {
    GUNNER: ['FOLLOWUP', 'CASCADE', 'HOT', 'FIRENOW', 'AIM', 'NUDGE'],
    SAPPER: ['VIRUS', 'CORRODE', 'DELAY', 'BOMB', 'BLAST', 'PAYLOAD'],
    HACKER: ['MARK', 'EXPOSED', 'JAM', 'WEAKENED', 'HAYWIRE', 'PAINT'],
    FIXER: ['REFLECT', 'THORNS', 'DRAIN', 'TOXIN', 'TURRET', 'MEDIC']
  };
  function starterDecks() { var o = {}; OP_ORDER.forEach(function (k) { o[k] = STARTER[k].slice(); }); return o; }
  var COMBOS = { MARK: 'MARK x2', FOLLOW: 'JAM + FOLLOW-UP chain pin', VIRHOT: 'VIRUS + HOT', DELBLAST: 'DELAY + BLAST', AIMJAM: 'AIM + JAM' };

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
  function adjacentSegs(sg) { var o = SEGBY[sg], out = []; SEGS.forEach(function (x) { if (x.id !== sg && (x.a === o.a || x.a === o.b || x.b === o.a || x.b === o.b)) out.push(x.id); }); return out; }

  // ---- rng ----
  function rnd(s) { s.rng = (Math.imul(s.rng, 1664525) + 1013904223) >>> 0; return s.rng / 4294967296; }
  function ri(s, n) { return Math.floor(rnd(s) * n); }
  /** A stateless seeded float in [0,1) from four integers: the spins never depend on what the player did. */
  function hrand(a, b, c, d) {
    var x = (Math.imul(a + 1, 2654435761) ^ Math.imul(b + 1, 40503) ^ Math.imul(c + 7, 2246822519) ^ Math.imul(d + 13, 3266489917)) >>> 0;
    x ^= x >>> 15; x = Math.imul(x, 2246822507) >>> 0; x ^= x >>> 13; x = Math.imul(x, 3266489909) >>> 0; x ^= x >>> 16; return (x >>> 0) / 4294967296;
  }
  function log(s, kind, text) { s.log.push({ tick: s.tick, kind: kind, text: text }); }
  function utRate(t) { return L[UT[t].rate]; }
  function utBreach(t) { var b = UT[t].breach; return typeof b === 'string' ? L[b] : b; }

  // ---- blocks and routes (the corp nav sees blocks, never traps) ----
  function blockMax(s, seg) { var b = s.blocks[seg]; return b ? b.max : 0; }
  function blockRem(s, seg) { var b = s.blocks[seg]; return b ? Math.max(0, Math.ceil(b.max - b.dmg)) : 0; }
  function segLen(s, seg) { return SEGBY[seg].len; }
  function edgeCost(s, seg, type) { return segLen(s, seg) + Math.ceil(blockRem(s, seg) / utBreach(type)) * L.RATE; }
  /** The corp's shortest route (array of nodes) from a node to the site, or null. */
  function route(s, from, type) {
    var dist = [], prev = [], done = [], i;
    for (i = 0; i < R * R; i++) { dist[i] = Infinity; prev[i] = -1; done[i] = false; }
    dist[from] = 0;
    for (;;) {
      var u = -1, best = Infinity;
      for (i = 0; i < R * R; i++) if (!done[i] && dist[i] < best) { best = dist[i]; u = i; }
      if (u < 0) break; done[u] = true; if (u === SITE) break;
      ADJ[u].forEach(function (e) { var nd = dist[u] + edgeCost(s, e.seg, type); if (nd < dist[e.to]) { dist[e.to] = nd; prev[e.to] = u; } });
    }
    if (dist[SITE] === Infinity) return null;
    var p = [SITE], x = SITE; while (x !== from) { x = prev[x]; p.unshift(x); } return p;
  }
  function routeOf(s, from, type) { return route(s, from, type); }
  function routeTicks(s, p, type) { var t = 0; for (var i = 0; i + 1 < p.length; i++) { var sg = segBetween(p[i], p[i + 1]); t += Math.ceil(segLen(s, sg) / utRate(type)) + Math.ceil(blockRem(s, sg) / utBreach(type)); } return t; }

  // ---- state ----
  function newRaid(seed, decks) {
    var s = { seed: seed, rng: (seed * 2654435761) >>> 0, tick: 0, phase: 'plan', squadNext: 0, units: [], nextUid: 1, blocks: {}, traps: {}, broken: {},
      ops: { GUNNER: null, SAPPER: null, HACKER: null, FIXER: null }, decks: decks ? JSON.parse(JSON.stringify(decks)) : starterDecks(), landed: {}, spins: [], cd: {}, once: {},
      snaps: [], arrival: null, arriver: null, noise: 0, noiseLvl: 0, slow: {}, fired: [], firedLog: [], acts: [], comboAt: {}, comboSeen: {}, aimed: null, drainAcc: 0, removed: [], result: null, log: [] };
    OP_ORDER.forEach(function (k) { s.cd[k] = {}; });
    spawnSquad(s); return s;
  }
  function spawnUnit(s, type, node, squad) { var u = { id: s.nextUid++, type: type, squad: squad, node: node, seg: null, to: null, prog: 0, stall: 0, stop: 0, jam: 0, pinned: false, atSite: false, out: 0, mark: 0, virus: null, hot: 0, hotSeg: null, hotTick: -1 }; s.units.push(u); return u; }
  function spawnSquad(s) {
    var i = s.squadNext++;
    SQUAD_TYPES.forEach(function (t, k) { spawnUnit(s, t, ENTRIES[(i + k + s.seed) % 3], i + 1); });
    s.snaps = []; s.phase = 'plan';
    log(s, 'squad', 'PAUSE ' + (i + 1) + ': squad ' + (i + 1) + ' appears at the corp entries (' + SQUAD_TYPES.join(', ') + '). The wheels spin; place your operatives, then Run.');
    spin(s, i);
  }
  function clone(s) { var c = JSON.parse(JSON.stringify(s, function (k, v) { return (k === 'snaps' || k === 'firedLog') ? undefined : v; })); c.snaps = []; c.log = []; c.firedLog = []; return c; }
  function snap(s) { s.snaps.push(JSON.stringify(s, function (k, v) { return k === 'snaps' ? undefined : v; })); }
  /** Take back the last placement of this pause. */
  function undo(s) { if (s.phase !== 'plan' || !s.snaps.length) return false; var o = JSON.parse(s.snaps.pop()); for (var k in o) s[k] = o[k]; return true; }
  function liveUnits(s) { return s.units.filter(function (u) { return !u.atSite && !u.out; }); }
  function mine(s, op) { var b = s.ops[op]; return b === null || b === undefined ? [] : BLOCKSEGS[b]; }
  function onMine(s, op) { var m = mine(s, op); return liveUnits(s).filter(function (u) { return u.seg !== null && m.indexOf(u.seg) >= 0; }); }

  // ---- the wheels ----
  function wedgeAt(deck, idx) { var c = CARDS[deck[idx]]; return { idx: idx, n: deck.length, card: c.id, fam: c.fam, cls: c.cls, rar: c.rar, str: c.str }; }
  function spinOne(s, pause, op, k) { var deck = s.decks[op]; if (!deck.length) return null; return wedgeAt(deck, Math.floor(hrand(s.seed, pause, OP_ORDER.indexOf(op), k) * deck.length)); }
  /** All four wheels spin (seeded by deal, pause and operative, so a changed deck changes the landing but nothing the player did does). A landed REWIRE respins the weakest ally. */
  function spin(s, pause) {
    var rec = { pause: pause, landed: {}, rewire: null };
    OP_ORDER.forEach(function (op) { s.landed[op] = spinOne(s, pause, op, 0); rec.landed[op] = s.landed[op]; });
    OP_ORDER.forEach(function (op) {
      var w = s.landed[op]; if (!w || w.fam !== 'REWIRE') return;
      var tgt = null; OP_ORDER.forEach(function (o) { var x = s.landed[o]; if (o !== op && x && (tgt === null || x.str < s.landed[tgt].str)) tgt = o; });
      if (tgt === null) return;
      var old = s.landed[tgt], best = null;
      for (var k = 1; k <= w.str; k++) { var nw = spinOne(s, pause, tgt, 100 + k); if (nw && (best === null || nw.str > best.str)) best = nw; }
      if (best) { best.rewired = { from: old.card, by: w.card }; s.landed[tgt] = best; rec.rewire = { op: op, target: tgt, from: old.card, to: best.card, tries: w.str }; s.firedLog.push({ tick: s.tick, op: op, fam: 'REWIRE', card: w.card });
        log(s, 'rewire', op + ' lands ' + w.card + ' (REWIRE ' + w.str + '): it respins the ' + tgt + ' wheel ' + w.str + ' time(s) and keeps the best: ' + old.card + ' -> ' + best.card + '.'); }
    });
    OP_ORDER.forEach(function (op) { rec.landed[op] = s.landed[op]; });
    OP_ORDER.forEach(function (op) { var w = s.landed[op]; log(s, 'spin', op + ' wheel lands ' + (w ? w.card + ' (' + w.fam + ', ' + w.rar + ', strength ' + w.str + ')' : 'nothing (empty deck)') + '.'); });
    s.spins.push(rec);
  }
  /** Test and tuning hook: force the landed wedge of an operative to a card. */
  function force(s, op, cardId) { var c = CARDS[cardId]; s.landed[op] = { idx: -1, n: s.decks[op].length, card: c.id, fam: c.fam, cls: c.cls, rar: c.rar, str: c.str }; }
  /** Place an operative on a block rooftop (0..15) or take it off (null). One per block. */
  function assign(s, op, b) {
    if (s.phase !== 'plan') return 'Operatives only move at a pause.';
    if (b !== null) { if (!(b >= 0 && b < 16)) return 'Pick a block rooftop.'; for (var k in s.ops) if (k !== op && s.ops[k] === b) return k + ' is already on that rooftop.'; }
    if (s.ops[op] === b) return ''; snap(s); s.ops[op] = b; return '';
  }

  // ---- helpers for the effects ----
  function minEta(s) { var best = null; liveUnits(s).forEach(function (u) { var t = unitEta(s, u); if (t !== null && (best === null || t < best)) best = t; }); return best; }
  function unitEta(s, u) { var from = u.seg !== null ? u.to : u.node, p = routeOf(s, from, u.type); if (!p) return null; return routeTicks(s, p, u.type) + (u.seg !== null ? Math.ceil((segLen(s, u.seg) - u.prog) / utRate(u.type)) : 0); }
  function threat(s, u, ctx) { if (ctx.thr[u.id] === undefined) { var t = unitEta(s, u); ctx.thr[u.id] = t === null ? 9999 : t; } return ctx.thr[u.id]; }
  function byThreat(s, ctx, list) { return list.slice().sort(function (a, b) { return threat(s, a, ctx) - threat(s, b, ctx) || a.id - b.id; }); }
  function cdOf(s, op, a) { return s.cd[op][a] || 0; }
  function addSlow(s, u, m) { (s.slow[u.id] = s.slow[u.id] || []).push(m); }
  function slowOf(u, m) { return u.mark > 0 ? Math.max(0.05, 1 - (1 - m) * 2) : m; }
  function comboLog(s, kind, seg, key, text) { s.comboAt[seg] = { name: COMBOS[kind], tick: s.tick }; if (!s.comboSeen[key]) { s.comboSeen[key] = 1; log(s, 'combo', 'COMBO ' + COMBOS[kind] + ': ' + text); } }
  /** The marked unit takes double from an ally: name the combo once per unit and family. */
  function markNote(s, u, fam) { if (u.mark > 0) comboLog(s, 'MARK', u.seg, 'M' + u.id + fam, fam + ' on marked ' + u.type + ' #' + u.id + ' is doubled.'); }
  /** How many live units' forward routes use this street. */
  function usedBy(s, seg, includeNow) {
    var n = 0; liveUnits(s).forEach(function (u) { if (u.seg === null) return; if (includeNow && u.seg === seg) { n++; return; } var p = routeOf(s, u.to, u.type), hit = false; for (var i = 0; p && i + 1 < p.length; i++) if (segBetween(p[i], p[i + 1]) === seg) hit = true; if (hit) n++; });
    return n;
  }
  function bestStreet(s, list, ok, includeNow) { var best = null, bs = 0; list.slice().sort().forEach(function (sg) { if (!ok(sg)) return; var n = usedBy(s, sg, includeNow); if (n > bs) { bs = n; best = sg; } }); return best; }
  function checkNoise(s) { while (s.noiseLvl < L.NOISE_AT.length && s.noise >= L.NOISE_AT[s.noiseLvl]) { var e = ENTRIES[ri(s, 3)]; spawnUnit(s, 'RUNNER', e, 0); s.noiseLvl++; log(s, 'noise', 'NOISE ' + s.noise + ' reaches ' + L.NOISE_AT[s.noiseLvl - 1] + ': the corp sends an extra fast RUNNER at entry ' + (ENTRIES.indexOf(e) + 1) + '.'); } }
  function pauseKey(s) { return s.squadNext; }
  function reach2(s, op) { var m = mine(s, op), out = m.slice(); m.forEach(function (sg) { adjacentSegs(sg).forEach(function (x) { if (out.indexOf(x) < 0) out.push(x); }); }); return out; }

  // ---- the twelve family effects: each returns {segs, text} when it did something this tick, else null. text may be null for continuous effects (logged by the caller once) ----
  var EFF = {};
  EFF['FOLLOW-UP'] = function (s, op, w, ctx) {
    if (cdOf(s, op, 'FU') > 0) return null;
    var cand = byThreat(s, ctx, onMine(s, op).filter(function (u) { return !u.pinned; })); if (!cand.length) return null;
    var combo = cand[0].jam > 0, chain = combo ? L.PIN_COMBO_CHAIN : L.PIN_CHAIN, segs = [], names = [];
    cand.slice(0, chain).forEach(function (u) {
      var t = L.PIN[w.str]; if (u.mark > 0) { t *= 2; markNote(s, u, 'FOLLOW-UP'); }
      u.stop = u.stop > 0 ? u.stop + t : t; u.pinned = true; segs.push(u.seg); names.push(u.type + ' #' + u.id); s.noise += L.NOISE_PIN;
      if (u.jam > 0) comboLog(s, 'FOLLOW', u.seg, 'F' + u.id, 'the jammed ' + u.type + ' #' + u.id + ' is pinned on top of the jam and the pin chains on (' + chain + ' units).');
    });
    s.cd[op].FU = L.PIN_CD; checkNoise(s); return { segs: segs, text: 'FOLLOW-UP pins ' + names.join(' then ') + ' (' + L.PIN[w.str] + ' ticks each, loud)' };
  };
  EFF.HOT = function (s, op, w, ctx) {
    var us = onMine(s, op); if (!us.length) return null;
    us.forEach(function (u) {
      if (u.hotSeg !== u.seg) { u.hot = 0; u.hotSeg = u.seg; }
      var virus = u.virus && u.virus.t > 0; u.hot += virus ? 2 : 1; u.hotTick = s.tick; if (virus) comboLog(s, 'VIRHOT', u.seg, 'H' + u.id, 'the infected ' + u.type + ' #' + u.id + ' heats up twice as fast.');
      var m = Math.max(L.HOT_MIN, 1 - L.HOT_STEP * w.str * u.hot); addSlow(s, u, m); if (u.mark > 0) markNote(s, u, 'HOT');
    });
    s.noise += L.NOISE_GUN; checkNoise(s); return { segs: mine(s, op).slice(), text: null, note: 'HOT: units that stay on one street get slower every tick (loud)' };
  };
  EFF.AIM = function (s, op, w, ctx) {
    var rc = reach2(s, op), us = liveUnits(s).filter(function (u) { return u.seg !== null && rc.indexOf(u.seg) >= 0; }); if (!us.length) return null;
    var type = byThreat(s, ctx, us)[0].type; s.aimed = type; var segs = [];
    us.forEach(function (u) { if (u.type === type) { addSlow(s, u, L.SLOW[w.str]); segs.push(u.seg); if (u.mark > 0) markNote(s, u, 'AIM'); } });
    s.noise += L.NOISE_GUN; checkNoise(s); return { segs: segs, text: null, note: 'AIM: every ' + type + ' within 2 streets at x' + L.SLOW[w.str] + ' speed (loud)' };
  };
  EFF.VIRUS = function (s, op, w, ctx) {
    var us = onMine(s, op); if (!us.length) return null;
    var inf = us.filter(function (u) { return u.virus && u.virus.t > 0; }), res = null;
    if (!inf.length) { var u = byThreat(s, ctx, us)[0]; u.virus = { t: L.VIRUS_TICKS, n: w.str }; res = { segs: [u.seg], text: 'VIRUS infects ' + u.type + ' #' + u.id + ' (x' + L.SLOW[w.str] + ' speed, spreads to the units behind)' }; }
    else { inf.forEach(function (u) { u.virus.t = L.VIRUS_TICKS; u.virus.n = Math.max(u.virus.n, w.str); }); res = { segs: inf.map(function (u) { return u.seg; }), text: null, note: 'VIRUS: the infection spreads to the units behind' }; }
    us.forEach(function (u) { if (u.mark > 0 && u.virus && u.virus.t > 0) markNote(s, u, 'VIRUS'); });
    return res;
  };
  EFF.DELAY = function (s, op, w, ctx) {
    if (cdOf(s, op, 'DL') > 0) return null;
    var k = 'D' + op + pauseKey(s); if ((s.once[k] || 0) >= w.str || Object.keys(s.traps).length >= L.TRAP_MAX) return null;
    var sg = bestStreet(s, mine(s, op), function (x) { return !s.blocks[x] && !s.traps[x]; }, false); if (!sg) return null;
    s.traps[sg] = { n: w.str, op: op }; s.once[k] = (s.once[k] || 0) + 1; s.cd[op].DL = L.DELAY_CD;
    return { segs: [sg], text: 'DELAY arms a hidden trap on ' + sg + ': a ' + L.TRAP_TICKS[w.str] + '-tick roadblock drops when a unit arrives (the corp nav cannot see it, scouts do not trip it)' };
  };
  EFF.BLAST = function (s, op, w, ctx) {
    var k = 'B' + op + pauseKey(s); if (s.once[k]) return null;
    var m = mine(s, op), a = bestStreet(s, m, function (x) { return !s.blocks[x]; }, true) || m.slice().sort().filter(function (x) { return !s.blocks[x]; })[0]; if (!a) return null;
    var adj = adjacentSegs(a).filter(function (x) { return !s.blocks[x]; }), b = bestStreet(s, adj, function () { return true; }, true) || adj.sort()[0];
    s.once[k] = 1; var segs = [a]; s.blocks[a] = { dmg: 0, max: L.BLAST_TICKS[w.str], src: 'BLAST' }; delete s.broken[a];
    if (b) { s.blocks[b] = { dmg: 0, max: L.BLAST_TICKS[w.str], src: 'BLAST' }; delete s.broken[b]; segs.push(b); }
    s.noise += L.NOISE_BLOCK; checkNoise(s);
    return { segs: segs, text: 'BLAST: rubble closes ' + segs.join(' and ') + ' (' + L.BLAST_TICKS[w.str] + ' ticks each, loud)' };
  };
  EFF.MARK = function (s, op, w, ctx) {
    var us = byThreat(s, ctx, onMine(s, op)).slice(0, w.str); if (!us.length) return null; var fresh = [];
    us.forEach(function (u) { if (!(u.mark > 0)) fresh.push(u.type + ' #' + u.id); u.mark = L.MARK_TICKS + 1; });
    return { segs: us.map(function (u) { return u.seg; }), text: fresh.length ? 'MARK on ' + fresh.join(', ') + ': allies\' effects on it are doubled' : null, note: 'MARK: allies\' effects on the marked unit are doubled' };
  };
  EFF.JAM = function (s, op, w, ctx) {
    if (cdOf(s, op, 'JM') > 0) return null;
    var us = onMine(s, op).filter(function (u) { return u.stop <= 0; }); if (!us.length) return null;
    us = byThreat(s, ctx, us).sort(function (a, b) { return (b.type === s.aimed ? 1 : 0) - (a.type === s.aimed ? 1 : 0); }); // AIM's type first, stable by threat
    var u = us[0], t = L.JAM[w.str]; if (s.aimed && u.type === s.aimed) { t += L.JAM_AIM; comboLog(s, 'AIMJAM', u.seg, 'A' + u.id, 'JAM goes for the ' + u.type + ' that AIM chose (+' + L.JAM_AIM + ' ticks).'); }
    if (u.mark > 0) { t *= 2; markNote(s, u, 'JAM'); }
    u.stop = t; u.jam = L.JAM_MARK; u.pinned = false; s.cd[op].JM = L.JAM_CD;
    return { segs: [u.seg], text: 'JAM stops ' + u.type + ' #' + u.id + ' for ' + t + ' ticks (quiet)' };
  };
  function toughness(u) { return { PATROL: 1, SCOUT: 2, RUNNER: 3, BREACHER: 4 }[u.type]; }
  EFF.HAYWIRE = function (s, op, w, ctx) {
    if (cdOf(s, op, 'HW') > 0) return null;
    var segs = mine(s, op).slice().sort(), us = onMine(s, op), done = [], text = [];
    segs.forEach(function (sg) {
      var pair = byThreat(s, ctx, us.filter(function (u) { return u.seg === sg && !u.fight; })).slice(0, 2); if (pair.length < 2) return;
      pair.forEach(function (u) { var t = L.HAY_STOP[w.str]; if (u.mark > 0) { t *= 2; markNote(s, u, 'HAYWIRE'); } u.stop = Math.max(u.stop, t); u.fight = 1; });
      done.push(sg); text.push(pair[0].type + ' #' + pair[0].id + ' and ' + pair[1].type + ' #' + pair[1].id + ' turn on each other on ' + sg);
      if (w.rar === 'R' && (s.once['K' + op + pauseKey(s)] || 0) < L.HAY_KILLS) { // only the rare HAYWIRE removes a unit
        var loser = pair.slice().sort(function (a, b) { return toughness(a) - toughness(b) || b.id - a.id; })[0];
        loser.out = s.tick; s.removed.push({ id: loser.id, tick: s.tick, by: w.card }); s.once['K' + op + pauseKey(s)] = (s.once['K' + op + pauseKey(s)] || 0) + 1;
        log(s, 'out', 'FRIENDLY FIRE (' + w.card + '): ' + loser.type + ' #' + loser.id + ' is taken out by its own side.');
      }
    });
    us.forEach(function (u) { u.fight = 0; });
    if (!done.length) return null; s.cd[op].HW = L.HAY_CD; return { segs: done, text: 'HAYWIRE: ' + text.join('; ') + ' (stopped ' + L.HAY_STOP[w.str] + ' ticks, quiet)' };
  };
  EFF.REFLECT = function () { return null; };  // passive, applied where blocks take their hits
  EFF.DRAIN = function () { return null; };    // passive, applied where stall is dealt
  EFF.REWIRE = function () { return null; };   // acts when the wheels spin

  // ---- one tick ----
  function replan(s, u) { var p = routeOf(s, u.to, u.type); if (p && p.length > 1 && p[1] === u.node) { var t = u.node; u.node = u.to; u.to = t; u.prog = Math.max(0, segLen(s, u.seg) - u.prog); log(s, 'reroute', u.type + ' #' + u.id + ' comes out of its stop, sees a closed street ahead and takes the long way.'); } }
  function trip(s, u) { // a hidden trap drops a block the moment a unit enters its street
    var tr = s.traps[u.seg]; if (!tr || UT[u.type].scout || s.blocks[u.seg]) return;
    var ticks = L.TRAP_TICKS[tr.n], rub = adjacentSegs(u.seg).some(function (x) { return s.blocks[x] && s.blocks[x].src === 'BLAST'; });
    if (rub) { ticks += L.TRAP_COMBO; comboLog(s, 'DELBLAST', u.seg, 'T' + u.seg, 'the trap on ' + u.seg + ' drops beside BLAST rubble: +' + L.TRAP_COMBO + ' ticks.'); }
    s.blocks[u.seg] = { dmg: 0, max: ticks, src: 'TRAP' }; delete s.traps[u.seg]; delete s.broken[u.seg];
    s.firedLog.push({ tick: s.tick, op: tr.op, fam: 'DELAY', card: 'trap' });
    log(s, 'trap', 'TRAP on ' + u.seg + ' springs as ' + u.type + ' #' + u.id + ' arrives: a ' + ticks + '-tick roadblock drops.');
  }
  function scrubbed(s) { return Math.min(L.EVIDENCE, Math.floor(s.tick / L.SCRUB_N)); }
  function finish(s, kind) {
    var res = { kind: kind, tick: s.tick, lost: kind === 'arrive' ? L.EVIDENCE - scrubbed(s) : 0 };
    s.result = res; s.phase = 'done';
    log(s, 'end', kind === 'arrive' ? 'The ' + s.arriver + ' reaches the site at tick ' + s.tick + '. ' + res.lost + ' evidence unscrubbed comes off integrity.' : 'No corp unit is left: the scrub finishes, no evidence lost.');
  }
  function step(s) {
    if (s.phase !== 'run') return;
    s.tick++; s.fired = []; s.acts = []; s.slow = {}; s.aimed = null;
    var stalledNow = {}, ctx = { thr: {} }, drainUnits = {}, noted = s.noted = s.noted || {};
    var plan = function (u) { if (!u.atSite && !u.out && u.seg === null) { var p = routeOf(s, u.node, u.type); u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.prog = 0; u.stall = 0; trip(s, u); } };
    s.units.forEach(plan);
    // virus spreads to the units behind an infected unit (same street, same direction, less far along)
    liveUnits(s).forEach(function (u) { if (!(u.virus && u.virus.t > 0) || u.seg === null) return;
      liveUnits(s).forEach(function (v) { if (v !== u && v.seg === u.seg && v.node === u.node && v.prog <= u.prog && !(v.virus && v.virus.t > 0)) { v.virus = { t: L.VIRUS_SPREAD, n: u.virus.n }; log(s, 'virus', 'The virus spreads from ' + u.type + ' #' + u.id + ' to ' + v.type + ' #' + v.id + ' behind it.'); } }); });
    OP_ORDER.forEach(function (op) {
      Object.keys(s.cd[op]).forEach(function (k) { if (s.cd[op][k] > 0) s.cd[op][k]--; });
      var w = s.landed[op]; if (s.ops[op] === null || !w) return;
      var res = EFF[w.fam](s, op, w, ctx); if (!res) return;
      s.fired.push({ op: op, fam: w.fam, card: w.card, str: w.str }); s.firedLog.push({ tick: s.tick, op: op, fam: w.fam, card: w.card }); s.acts.push({ op: op, fam: w.fam, segs: res.segs });
      var nk = op + w.fam + pauseKey(s);
      if (res.text) log(s, 'fire', op + ' [' + w.card + ', ' + w.fam + ' ' + w.str + '] ' + res.text + '.'); else if (res.note && !noted[nk]) { noted[nk] = 1; log(s, 'fire', op + ' [' + w.card + ', ' + w.fam + ' ' + w.str + '] ' + res.note + '.'); }
    });
    var fx = s.landed.FIXER, fixerOn = s.ops.FIXER !== null && fx, reflectSegs = fixerOn && fx.fam === 'REFLECT' ? mine(s, 'FIXER') : [];
    s.units.forEach(function (u) {
      plan(u); if (u.atSite || u.out) return;
      if (u.jam > 0) u.jam--; if (u.mark > 0) u.mark--; if (u.virus && u.virus.t > 0) u.virus.t--; if (u.hotTick !== s.tick) { u.hot = 0; u.hotSeg = null; }
      var len = segLen(s, u.seg);
      if (u.stop > 0) { if (fixerOn && fx.fam === 'DRAIN' && mine(s, 'FIXER').indexOf(u.seg) >= 0) drainUnits[u.id] = 1; u.stop--; if (u.stop === 0) { u.pinned = false; replan(s, u); } return; }
      if (u.prog < len) {
        var m = 1; (s.slow[u.id] || []).forEach(function (x) { m *= slowOf(u, x); });
        if (u.virus && u.virus.t > 0) m *= slowOf(u, L.SLOW[u.virus.n]);
        u.prog = Math.min(len, u.prog + utRate(u.type) * m);
      }
      if (u.prog >= len) {
        if (s.blocks[u.seg]) { stalledNow[u.seg] = (stalledNow[u.seg] || 0) + utBreach(u.type); u.stall++; if (fixerOn && fx.fam === 'DRAIN' && mine(s, 'FIXER').indexOf(u.seg) >= 0) drainUnits[u.id] = 1; if (u.stall === 1) log(s, 'stall', u.type + ' #' + u.id + ' stops at the block on ' + u.seg + ' (' + blockRem(s, u.seg) + ' ticks to break).'); }
        else { u.node = u.to; u.seg = null; u.to = null; if (u.node === SITE) { u.atSite = true; if (s.arrival === undefined || s.arrival === null) { s.arrival = s.tick; s.arriver = u.type + ' #' + u.id; } } }
      }
    });
    Object.keys(stalledNow).sort().forEach(function (sg) {
      var b = s.blocks[sg], hit = stalledNow[sg], fac = 1;
      if (reflectSegs.indexOf(sg) >= 0) { fac = 1 - L.REFLECT_REC[fx.str]; s.fired.push({ op: 'FIXER', fam: 'REFLECT', card: fx.card, str: fx.str }); s.firedLog.push({ tick: s.tick, op: 'FIXER', fam: 'REFLECT', card: fx.card }); s.acts.push({ op: 'FIXER', fam: 'REFLECT', segs: [sg] });
        var nk = 'FIXERREFLECT' + pauseKey(s) + sg; if (!noted[nk]) { noted[nk] = 1; log(s, 'fire', 'FIXER [' + fx.card + ', REFLECT ' + fx.str + '] the block on ' + sg + ' repairs ' + Math.round(L.REFLECT_REC[fx.str] * 100) + '% of every hit it takes.'); } }
      b.dmg += hit * fac;
      if (blockRem(s, sg) <= 0) { delete s.blocks[sg]; s.broken[sg] = s.tick; log(s, 'break', 'The block on ' + sg + ' is broken.'); }
    });
    var dn = Object.keys(drainUnits).length;
    if (dn > 0 && fixerOn && fx.fam === 'DRAIN') { s.drainAcc += dn * fx.str; var cool = Math.floor(s.drainAcc / L.DRAIN_DIV); s.drainAcc -= cool * L.DRAIN_DIV;
      if (cool > 0 && s.noise > 0) { var c0 = Math.min(cool, s.noise); s.noise -= c0; s.fired.push({ op: 'FIXER', fam: 'DRAIN', card: fx.card, str: fx.str }); s.firedLog.push({ tick: s.tick, op: 'FIXER', fam: 'DRAIN', card: fx.card }); s.acts.push({ op: 'FIXER', fam: 'DRAIN', segs: [] });
        var nk2 = 'FIXERDRAIN' + pauseKey(s); if (!noted[nk2]) { noted[nk2] = 1; log(s, 'fire', 'FIXER [' + fx.card + ', DRAIN ' + fx.str + '] cools the noise for every tick of stall dealt on its streets (noise ' + s.noise + ').'); } } }
    if (s.arrival !== undefined && s.arrival !== null) return finish(s, 'arrive');
    if (s.tick >= L.MAX_T) return finish(s, 'none');
    if (s.squadNext < L.SQUAD_AT.length && s.tick >= L.SQUAD_AT[s.squadNext]) return spawnSquad(s);
    if (!liveUnits(s).length && s.squadNext >= L.SQUAD_AT.length) return finish(s, 'none');
  }
  /** Leave the pause and run until the next squad appears or the raid ends. */
  function resume(s) { if (s.phase === 'plan') { s.phase = 'run'; s.snaps = []; } var g = 0; while (s.phase === 'run' && g++ < 2000) step(s); }
  /** Predicted first-arrival tick if you place nothing more (null if none arrives). The later spins are seeded, so this is exact. */
  function eta(s) { var c = clone(s); resume(c); while (c.phase === 'plan') resume(c); return c.arrival === undefined ? null : c.arrival; }
  /** The result if you place nothing more. */
  function outcome(s) { var c = clone(s); while (c.phase !== 'done') resume(c); return c.result; }
  /** The raid played from a script: one entry per pause {ops:{OP:block}}. decks optional (drafted). */
  function playScript(seed, script, decks) {
    var s = newRaid(seed, decks), i = 0;
    while (s.phase !== 'done') { var st = script[i++] || {}; Object.keys(st.ops || {}).forEach(function (k) { assign(s, k, st.ops[k]); }); resume(s); }
    return s;
  }
  function unitTicks(s) { var out = []; liveUnits(s).forEach(function (u) { var t = unitEta(s, u); out.push({ key: u.type + '#' + u.id, type: u.type, ticks: t }); }); return out; }
  function segInfo(s, sg) { var tr = s.traps[sg]; return { block: blockRem(s, sg), trap: tr ? tr.n : 0, broken: !!s.broken[sg], alley: SEGBY[sg].alley, combo: s.comboAt[sg] && s.tick - s.comboAt[sg].tick <= 2 ? s.comboAt[sg].name : '' }; }

  // ---- the deckbuilding layer: after a raid, take 1 of 3 cards into an operative's deck or remove one card ----
  /** Three offers per operative (cards of its class, never twice in one offer), seeded by deal and round. */
  function newDraft(seed, round) {
    var d = { seed: seed, round: round, actions: L.DRAFT_ACTIONS, offers: {}, log: [] };
    OP_ORDER.forEach(function (op, oi) {
      var pool = CARD_LIST.filter(function (c) { return c.cls === op; }).sort(function (a, b) { return a.id < b.id ? -1 : 1; }), out = [];
      for (var j = 0; j < 3; j++) { var tot = 0; pool.forEach(function (c) { tot += L.DRAFT_W[c.rar]; }); var x = hrand(seed, 500 + round, oi, j) * tot, k = 0; while (k < pool.length - 1 && x >= L.DRAFT_W[pool[k].rar]) { x -= L.DRAFT_W[pool[k].rar]; k++; } out.push(pool[k].id); pool.splice(k, 1); }
      d.offers[op] = out;
    });
    return d;
  }
  /** Take an offered card into its operative's deck. Returns '' or the refusal. */
  function draftTake(d, decks, op, id) {
    if (d.actions <= 0) return 'No draft action left this round.'; if (d.offers[op].indexOf(id) < 0) return 'That card is not on offer.';
    decks[op].push(id); d.actions--; d.log.push(op + ' takes ' + id + ' (' + CARDS[id].fam + ', ' + CARDS[id].rar + ').'); return '';
  }
  /** Remove one card of an operative's deck by index (thinning). Returns '' or the refusal. */
  function draftRemove(d, decks, op, idx) {
    if (d.actions <= 0) return 'No draft action left this round.'; if (decks[op].length <= L.DECK_MIN) return op + '\'s deck cannot go under ' + L.DECK_MIN + ' cards.';
    if (!(idx >= 0 && idx < decks[op].length)) return 'No such card.'; var id = decks[op].splice(idx, 1)[0]; d.actions--; d.log.push(op + ' removes ' + id + ' (wheel now ' + decks[op].length + ' wedges).'); return '';
  }
  /** Chance that a spin of this deck lands a family (what thinning changes). */
  function odds(deck, fam) { var n = 0; deck.forEach(function (id) { if (CARDS[id].fam === fam) n++; }); return deck.length ? n / deck.length : 0; }

  var API = { LEVERS: LEVERS, R: R, SITE: SITE, ENTRIES: ENTRIES, TYPE_NAME: TYPE_NAME, UT: UT, SQUAD_TYPES: SQUAD_TYPES, OPS: OPS, OP_ORDER: OP_ORDER, FAMILIES: FAMILIES, FAMILY_ORDER: FAMILY_ORDER, CARDS: CARDS, CARD_LIST: CARD_LIST, STARTER: STARTER, COMBOS: COMBOS, EFF: EFF,
    SEGS: SEGS, SEGBY: SEGBY, ADJ: ADJ, BLOCKSEGS: BLOCKSEGS, SEGBLOCKS: SEGBLOCKS, ALLEYS: ALLEYS, RIVER_ROW: RIVER_ROW, BRIDGES: BRIDGES,
    nid: nid, nrc: nrc, segBetween: segBetween, adjacentSegs: adjacentSegs, starterDecks: starterDecks, newRaid: newRaid, clone: clone, undo: undo, assign: assign, spin: spin, spinOne: spinOne, force: force, step: step, resume: resume, eta: eta, outcome: outcome,
    route: route, routeOf: routeOf, routeTicks: routeTicks, liveUnits: liveUnits, playScript: playScript, segInfo: segInfo, unitTicks: unitTicks, mine: mine, onMine: onMine, blockRem: blockRem,
    scrubbed: scrubbed, utRate: utRate, utBreach: utBreach, segLen: segLen, minEta: minEta, unitEta: unitEta, newDraft: newDraft, draftTake: draftTake, draftRemove: draftRemove, odds: odds, hrand: hrand, ri: ri, rnd: rnd, usedBy: usedBy, bestStreet: bestStreet, wedgeAt: wedgeAt };
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.WH = API;
})(typeof window !== 'undefined' ? window : this);
