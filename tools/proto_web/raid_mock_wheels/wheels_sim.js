// Mock K: Operative Wheels (round 4). Pure deterministic sim (no DOM, no Math.random; seeded hash for spins, hacks and districts).
// Works in node (require) and in the page (global WH). Every tuning number is in LEVERS.
// The district, routes, unit types come from mock J (raid_mock_program) / mock I; no program table, no street cards, no wipe, no floor.
// Each operative's raid wheel IS its netrun deck: one wedge per card. At each pause all four wheels spin (seeded, shown before you act); the landed wedge's
// FAMILY sets the effect, its RARITY the strength (common 1, uncommon 2, rare 3), its CLASS the wedge type. Everything is a stall; only a rare HAYWIRE removes a unit.
// Round 2: SAPPER raises the barricades (every other effect acts on units, SAPPER barricades or allies); an operative acts on its ZONE (the streets around its rooftop);
// one combo per class pair on streets shared by two zones; the corp hacks our wheels (CORRUPT, INJECT, FORCE, LOCK, SCRAMBLE, FREEZE; FIREWALL blocks them).
(function (root) {
  'use strict';
  var LEVERS = {
    EVIDENCE: 10,        // evidence to scrub; unscrubbed evidence comes off integrity when the first corp unit reaches the site (no floor)
    SCRUB_N: 8,          // one evidence is scrubbed every N ticks, automatically
    RATE: 2,             // progress per tick for a unit
    BREAK_K: 10,         // base block size: ticks one normal unit needs to break it
    BREACH_MULT: 3,      // BREACHER breaks barricades this many times faster
    SQUAD_AT: [0, 10, 20], // tick at which each squad appears; the raid pauses then, the wheels spin (3 pauses)
    SQUAD_SIZE: 3,       // units per squad
    STR: { C: 1, U: 2, R: 3 }, // rarity -> strength
    SLOW: [1, 0.4, 0.4, 0.3], // speed multiplier by strength (index = strength): AIM and VIRUS
    PIN: [0, 6, 8, 10], PIN_CD: 2, PIN_CHAIN: 2, // FOLLOW-UP: ticks by strength, cooldown, units pinned in a chain
    HOT_STEP: 0.16, HOT_MIN: 0.15, // HOT: speed = 1 - HOT_STEP * strength * ticks on the same street (never under HOT_MIN)
    VIRUS_WALL: [0, 8, 11, 14], VIRUS_TICKS: 9, // VIRUS barricade size by strength; units that break it leave infected (slowed) this long
    DELAY_WALL: [0, 10, 14, 18], // DELAY barricade size by strength (the corp nav cannot see it; scouts can)
    BLAST_TICKS: [0, 12, 16, 20], // BLAST: two adjacent barricades, size by strength (loud)
    MARK_TICKS: 6,       // MARK stays on a unit this long (refreshed while it is in its zone); marked units take double from allies
    JAM: [0, 6, 8, 10], JAM_CD: 3, // JAM: stop by strength, cooldown
    HAY_STOP: [0, 3, 4, 5], HAY_CD: 4, HAY_KILLS: 1, // HAYWIRE: pair fights, both stop; the rare one removes a unit (max per spin)
    REFLECT_REC: [0, 0.3, 0.5, 0.65], // REFLECT: share of the hit a barricade takes that it repairs
    DRAIN_EV: 0.02,      // DRAIN: evidence scrubbed per strength point per unit-tick of stall dealt in its zone (the scrub runs faster)
    COVER_MULT: 1.5,     // COVER FIRE (GUNNER+FIXER): gunfire on a shared street (pins and slows) is this much stronger
    CHAIN_PIN: 5, REGROW: 0.6, // combos: a unit released from a jam is pinned this long (GUNNER+HACKER); a REGROW barricade is rebuilt at this share of its size (SAPPER+FIXER)
    HACKS: [1, 2, 3],    // corp hacks on our wheels at pause 1, 2, 3 (telegraphed one pause ahead)
    DECK_MIN: 3, DRAFT_ACTIONS: 2, DRAFT_W: { C: 6, U: 3, R: 1.5 }, // draft: cards in a deck at least, actions per draft (take 1 of 3 or remove 1), offer weights by rarity
    COUNTER_X: 2, COUNTER_HALF: 0.5, DOM_SHARE: 0.9, // unit types: a wedge of the type that beats a unit works x2 on it, of the type it beats x0.5; this share of each deal's units is one dominant type
    FORCE_HALF: 0.5,     // a FORCEd wedge also fires at this share of its strength
    MAX_T: 400
  };
  var L = LEVERS;
  var R = 5, SITE = 22, ENTRIES = [0, 2, 4], FRONTS = [[0, 2, 4]], CACHES = [22], NB = 16, NBC = 4, RIVER_ROW = 1, BRIDGES = [], VARIANT = 'V1';
  var UT = { PATROL: { rate: 'RATE', breach: 1, scout: false, blurb: 'plain walker' }, SCOUT: { rate: 'RATE', breach: 1, scout: true, blurb: 'sees hidden barricades' },
    BREACHER: { rate: 'RATE', breach: 'BREACH_MULT', scout: false, blurb: 'breaks barricades 3x faster' } };
  var SQUAD_TYPES = ['PATROL', 'SCOUT', 'BREACHER'];
  var OPS = {
    GUNNER: { type: 'A', cls: 'GUNNER', blurb: 'ATTACK wheel. Never kills: pins and slows units in its zone.' },
    SAPPER: { type: 'D', cls: 'SAPPER', blurb: 'DEFEND wheel. The barricade maker: every wedge raises a barricade in its zone.' },
    HACKER: { type: 'S', cls: 'HACKER', blurb: 'STATUS wheel. Marks, jams and turns units on each other.' },
    FIXER: { type: 'H', cls: 'FIXER', blurb: 'HEAL wheel. Repairs barricades as they are hit, speeds the scrub, respins an ally.' }
  };
  OPS.GUNNER2 = { type: 'A', cls: 'GUNNER', tag: 'G2', blurb: 'ATTACK wheel, the second gunner with its own deck: pins and slows units in its zone.' };
  OPS.SAPPER2 = { type: 'D', cls: 'SAPPER', tag: 'S2', blurb: 'DEFEND wheel, the second barricade maker with its own deck.' };
  OPS.GUNNER.tag = 'G'; OPS.SAPPER.tag = 'S'; OPS.HACKER.tag = 'H'; OPS.FIXER.tag = 'F';
  var OP_ORDER = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'], ALL_OPS = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER', 'GUNNER2', 'SAPPER2'];
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' }, TYPE_LETTERS = ['A', 'D', 'H', 'S'];
  var BEATS = { D: 'A', A: 'H', H: 'S', S: 'D' }; // the counter cycle DEFEND > ATTACK > HEAL > STATUS > DEFEND: the key's wedges beat the value's units
  /** Multiplier of a wedge of type wt on a unit of corp type ut: x2 if wt beats ut, x0.5 if ut beats wt, else 1 (units without a type: 1). */
  function counter(wt, ut) { if (!ut || !wt) return 1; return BEATS[wt] === ut ? L.COUNTER_X : BEATS[ut] === wt ? L.COUNTER_HALF : 1; }
  function tk(x) { return Math.max(1, Math.round(x)); }
  function scaleSlow(m, f) { return Math.min(1, Math.max(0.05, 1 - (1 - m) * f)); }
  /** The corp type of squad i's k-th unit (seeded by deal only: the briefing and the raid agree). One dominant type per deal fills DOM_SHARE of the units. */
  function dominant(seed) { return TYPE_LETTERS[Math.floor(hrand(seed, 900, 0, 0) * 4)]; }
  function unitCt(seed, i, k) { var d = dominant(seed); if (hrand(seed, 910 + i, k, 1) < L.DOM_SHARE) return d; var o = TYPE_LETTERS.filter(function (x) { return x !== d; }); return o[Math.floor(hrand(seed, 910 + i, k, 2) * 3)]; }
  /** The unit type of squad i's k-th unit: a steady cycle over PATROL, SCOUT, BREACHER. */
  function squadType(i, k) { return SQUAD_TYPES[(i * L.SQUAD_SIZE + k) % SQUAD_TYPES.length]; }
  function squadTypes(i) { var o = []; for (var k = 0; k < L.SQUAD_SIZE; k++) o.push(squadType(i, k)); return o; }
  /** The corp briefing (known before the raid): per squad the corp types coming. No routes, no entries. */
  function briefing(seed) {
    var out = { squads: [] }, i, k; for (i = 0; i < L.SQUAD_AT.length; i++) { var ts = []; for (k = 0; k < L.SQUAD_SIZE; k++) ts.push(unitCt(seed, i, k)); var cn = {}; TYPE_LETTERS.forEach(function (x) { cn[x] = ts.filter(function (y) { return y === x; }).length; }); out.squads.push({ squad: i + 1, types: ts, counts: cn }); }
    return out;
  }
  /** Mean counter weight of an operative against the units of a briefing (what a drafting player reads off the card). */
  function briefWeight(seed, op) { var b = briefing(seed), n = 0, sum = 0; b.squads.forEach(function (q) { q.types.forEach(function (x) { n++; sum += counter(OPS[op].type, x); }); }); return n ? sum / n : 1; }
  // ---- families (tools/proto_web/export_fourwedge/data/families.json): name -> class, with the raid effect in one line ----
  var FAMILIES = {
    'FOLLOW-UP': { cls: 'GUNNER', blurb: 'pin a unit, then the next one too' },
    HOT: { cls: 'GUNNER', blurb: 'suppress that grows each tick a unit stays on the same street' },
    AIM: { cls: 'GUNNER', blurb: 'suppress the chosen unit type (the closest one) within 2 streets of the zone' },
    VIRUS: { cls: 'SAPPER', blurb: 'raise a barricade; units that break it leave slowed' },
    DELAY: { cls: 'SAPPER', blurb: 'raise a barricade the corp nav cannot see' },
    BLAST: { cls: 'SAPPER', blurb: 'rubble barricades 2 adjacent streets' },
    MARK: { cls: 'HACKER', blurb: 'allies\' effects on the marked unit are doubled' },
    JAM: { cls: 'HACKER', blurb: 'stop a unit for N ticks' },
    HAYWIRE: { cls: 'HACKER', blurb: 'units sharing a street turn on each other (the rare one can take a unit out)' },
    REFLECT: { cls: 'FIXER', blurb: 'SAPPER barricades in its zone repair as they are hit' },
    DRAIN: { cls: 'FIXER', blurb: 'every tick of stall dealt in its zone scrubs evidence faster' },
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
    FIXER: ['REFLECT', 'THORNS', 'DRAIN', 'TOXIN', 'TURRET', 'MEDIC'],
    GUNNER2: ['SALVO', 'LOCKON', 'RAMPAGE', 'HOT', 'AIM', 'FOLLOWUP'],
    SAPPER2: ['ALL', 'DETONATE', 'FIRESTORM', 'VIRUS', 'DELAY', 'BLAST']
  };
  function starterDecks() { var o = {}; OP_ORDER.forEach(function (k) { o[k] = STARTER[k].slice(); }); return o; }
  // one combo per class pair (key = the two classes in OP_ORDER order)
  var COMBOS = { KILLBOX: 'KILL BOX', CHAINPIN: 'CHAIN PIN', GHOST: 'GHOST WALL', REGROW: 'REGROW', COVER: 'COVER FIRE', FIREWALL: 'FIREWALL' };
  var COMBO_PAIRS = { KILLBOX: ['GUNNER', 'SAPPER'], CHAINPIN: ['GUNNER', 'HACKER'], GHOST: ['SAPPER', 'HACKER'], REGROW: ['SAPPER', 'FIXER'], COVER: ['GUNNER', 'FIXER'], FIREWALL: ['HACKER', 'FIXER'] };
  var COMBO_BLURB = { KILLBOX: 'units held at a barricade take double suppression', CHAINPIN: 'a jammed unit is pinned the moment it is released', GHOST: 'a spoofed barricade: the corp nav walks into it',
    REGROW: 'the barricade rebuilds once when broken', COVER: 'gunfire on a shared street is 50% stronger (pins last longer, slows bite harder)', FIREWALL: 'corp hacks on either wheel are blocked' };
  // ---- the corp hacks on our wheels ----
  var HACK_KINDS = { CORRUPT: 'one wedge becomes GLITCH, a dead wedge, for this raid', INJECT: 'adds a GLITCH wedge to the wheel', FORCE: 'the wheel lands on its weakest wedge AND it fires at half strength', LOCK: 'that operative cannot move this pause',
    SCRAMBLE: 'that wheel respins when you press Run, so you place blind', FREEZE: 'the wheel does not spin: it keeps last pause\'s wedge AND that operative cannot move' };
  var HACK_ALL = ['CORRUPT', 'INJECT', 'FORCE', 'LOCK', 'SCRAMBLE', 'FREEZE'], HACK_FIRST = ['CORRUPT', 'INJECT', 'FORCE', 'SCRAMBLE']; // pause 1 has nothing placed and no earlier wedge: no LOCK, no FREEZE

  // ---- the street graph: an intersection lattice (nodes 0..R*R-1, id = r*R+c), (R-1)^2 blocks; V1 is mock I's irregular 4x4-block district, the others are generated and seeded ----
  var V1_DISTRICT = 'h0_1:8 h0_2:12 h1_0:8 h1_3:12 h2_0:10 h2_1:6 h2_2:10 h2_3:10 h3_3:6 h4_0:12 h4_1:10 h4_2:8 v0_0:12 v0_1:8 v0_2:12 v0_3:6 v1_2:8 v1_4:6 v2_1:10 v2_2:12 v2_3:12 v3_0:12 v3_2:10 v3_3:8 x4_8:6 x15_21:12';
  var SEGS = [], SEGBY = {}, ADJ = [], ALLEYS = [], BLOCKSEGS = [], SEGBLOCKS = {};
  function nid(r, c) { return r * R + c; }
  function addSeg(id, a, b, len) { var o = { id: id, a: a, b: b, len: len, alley: id.charAt(0) === 'x' }; SEGS.push(o); SEGBY[id] = o; ADJ[a].push({ to: b, seg: id }); ADJ[b].push({ to: a, seg: id }); if (o.alley) ALLEYS.push(id); }
  function hashId(id) { var h = 7; for (var i = 0; i < id.length; i++) h = (Math.imul(h, 31) + id.charCodeAt(i)) | 0; return Math.abs(h); }
  /** A seeded irregular district for the bigger maps: the full lattice, a river row crossed only at the bridge columns, a few streets dropped (never disconnecting), a few alleys. Returns the token string. */
  function genDistrict(g) {
    var Rn = g.R, edges = [], present = {}, r, c, i;
    function addE(id) { edges.push(id); present[id] = 1; }
    for (r = 0; r < Rn; r++) for (c = 0; c < Rn - 1; c++) addE('h' + r + '_' + c);
    for (r = 0; r < Rn - 1; r++) for (c = 0; c < Rn; c++) { if (r === g.riverRow && g.bridgeCols.indexOf(c) < 0) continue; addE('v' + r + '_' + c); }
    function ends(id) { var m = /^([hv])(\d+)_(\d+)$/.exec(id), p1 = +m[2], p2 = +m[3]; return m[1] === 'h' ? [p1 * Rn + p2, p1 * Rn + p2 + 1] : [p1 * Rn + p2, (p1 + 1) * Rn + p2]; }
    function deg(n) { var d = 0; Object.keys(present).forEach(function (id) { if (present[id]) { var e = ends(id); if (e[0] === n || e[1] === n) d++; } }); return d; }
    function connected() { var seen = {}, st = [0], n = 0, adj = {}; Object.keys(present).forEach(function (id) { if (!present[id]) return; var e = ends(id); (adj[e[0]] = adj[e[0]] || []).push(e[1]); (adj[e[1]] = adj[e[1]] || []).push(e[0]); });
      seen[0] = 1; while (st.length) { var u = st.pop(); n++; (adj[u] || []).forEach(function (v) { if (!seen[v]) { seen[v] = 1; st.push(v); } }); } return n === Rn * Rn; }
    var order = edges.slice().sort(function (x, y) { return hrand(g.seed, 31, hashId(x), 0) - hrand(g.seed, 31, hashId(y), 0); }), dropped = 0;
    for (i = 0; i < order.length && dropped < g.drops; i++) { var id = order[i], e = ends(id); present[id] = 0; if (!connected() || deg(e[0]) < 2 || deg(e[1]) < 2) present[id] = 1; else dropped++; }
    var toks = [], al = 0, k;
    edges.forEach(function (id) { if (present[id]) toks.push(id + ':' + ((g.lenBase || 6) + 2 * Math.floor(hrand(g.seed, 41, hashId(id), 0) * 4))); });
    for (k = 0; k < 40 && al < g.alleys; k++) { var br = Math.floor(hrand(g.seed, 51, k, 0) * (Rn - 1)), bc = Math.floor(hrand(g.seed, 51, k, 1) * (Rn - 1)); if (br === g.riverRow) continue;
      var anti = hrand(g.seed, 51, k, 2) < 0.5, na = anti ? br * Rn + bc + 1 : br * Rn + bc, nb = anti ? (br + 1) * Rn + bc : (br + 1) * Rn + bc + 1, aid = 'x' + na + '_' + nb; if (toks.some(function (x) { return x.split(':')[0] === aid; })) continue; toks.push(aid + ':' + ((g.lenBase || 6) + 2 * Math.floor(hrand(g.seed, 41, hashId(aid), 0) * 4))); al++; }
    return toks.join(' ');
  }
  function buildGraph(def) {
    var r, c, k;
    R = def.R; NBC = R - 1; NB = NBC * NBC; RIVER_ROW = def.gen ? def.gen.riverRow : def.riverRow;
    SEGS.length = 0; ALLEYS.length = 0; ADJ.length = 0; BLOCKSEGS.length = 0; for (k in SEGBY) delete SEGBY[k]; for (k in SEGBLOCKS) delete SEGBLOCKS[k];
    for (r = 0; r < R; r++) for (c = 0; c < R; c++) ADJ[nid(r, c)] = [];
    (def.gen ? genDistrict(def.gen) : V1_DISTRICT).split(' ').forEach(function (tok) {
      var id = tok.split(':')[0], len = +tok.split(':')[1], m = /^([hvx])(\d+)_(\d+)$/.exec(id), p1 = +m[2], p2 = +m[3];
      if (m[1] === 'h') addSeg(id, nid(p1, p2), nid(p1, p2 + 1), len); else if (m[1] === 'v') addSeg(id, nid(p1, p2), nid(p1 + 1, p2), len); else addSeg(id, p1, p2, len);
    });
    BRIDGES.length = 0; if (def.gen) def.gen.bridgeCols.forEach(function (bc) { BRIDGES.push('v' + def.gen.riverRow + '_' + bc); }); else def.bridges.forEach(function (x) { BRIDGES.push(x); });
    SEGS.forEach(function (sg) { SEGBLOCKS[sg.id] = []; });
    for (r = 0; r < R - 1; r++) for (c = 0; c < R - 1; c++) { var bi = r * NBC + c, ss = ['h' + r + '_' + c, 'h' + (r + 1) + '_' + c, 'v' + r + '_' + c, 'v' + r + '_' + (c + 1)].filter(function (x) { return !!SEGBY[x]; }); BLOCKSEGS[bi] = ss; ss.forEach(function (x) { SEGBLOCKS[x].push(bi); }); }
    ALLEYS.forEach(function (id) { var al = SEGBY[id], ra = Math.floor(al.a / R), ca = al.a % R, rb = Math.floor(al.b / R), cb = al.b % R, bi = Math.min(ra, rb) * NBC + Math.min(ca, cb); BLOCKSEGS[bi].push(id); SEGBLOCKS[id].push(bi); });
    FRONTS.length = 0; ENTRIES.length = 0; def.fronts.forEach(function (f) { FRONTS.push(f.slice()); f.forEach(function (e) { ENTRIES.push(e); }); });
    CACHES.length = 0; def.caches.forEach(function (x) { CACHES.push(x); }); SITE = CACHES[0];
    OP_ORDER.length = 0; def.ops.forEach(function (o) { OP_ORDER.push(o); });
  }
  var BASE_L = JSON.parse(JSON.stringify(L));
  var G4 = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'], G6 = ALL_OPS.slice();
  // V1 base | V2 big district (6x6 blocks, river, 2 bridges) | V3 two fronts | V4 two caches | V5 long raid. Every number a variant changes is in its lev.
  var VARIANTS = {
    V1: { name: 'Base', blurb: '4x4 blocks, 3 entries, 3 pauses, 4 operatives', R: 5, riverRow: 1, bridges: ['v1_2', 'v1_4'], fronts: [[0, 2, 4]], caches: [22], ops: G4, lev: {} },
    V2: { name: 'Big district', blurb: '6x6 blocks with a river and 2 bridges, 4 entries, 4 pauses, 6 operatives', R: 7, gen: { R: 7, seed: 2, riverRow: 2, bridgeCols: [2, 5], alleys: 3, drops: 6 }, fronts: [[0, 2, 4, 6]], caches: [45], ops: G6, lev: { SCRUB_N: 10, SQUAD_AT: [0, 10, 20, 30], HACKS: [1, 2, 3, 3] } },
    V3: { name: 'Two fronts', blurb: 'two corp entry sides (north and east) at once, squads arrive on both, 6 operatives', R: 6, gen: { R: 6, seed: 3, riverRow: -1, bridgeCols: [], alleys: 3, drops: 4 }, fronts: [[1, 4], [11, 23]], caches: [32], ops: G6, lev: { SCRUB_N: 9, SQUAD_SIZE: 4 } },
    V4: { name: 'Two caches', blurb: 'the evidence is split between the site and a safehouse, each with its own scrub; the corp splits its squads', R: 5, gen: { R: 5, seed: 4, riverRow: -1, bridgeCols: [], alleys: 2, drops: 3 }, fronts: [[0, 2, 4]], caches: [20, 24], ops: G4, lev: { SCRUB_N: 16, PIN: [0, 8, 10, 13], JAM: [0, 8, 10, 13], VIRUS_WALL: [0, 10, 14, 18], DELAY_WALL: [0, 13, 18, 23], BLAST_TICKS: [0, 15, 20, 26] } },
    V5: { name: 'Long raid', blurb: 'the big district with 6 pauses and small squads (a steady stream)', R: 7, gen: { R: 7, seed: 2, riverRow: 2, bridgeCols: [2, 5], alleys: 3, drops: 6 }, fronts: [[0, 2, 4, 6]], caches: [45], ops: G6, lev: { SCRUB_N: 12, SQUAD_SIZE: 2, SQUAD_AT: [0, 8, 16, 24, 32, 40], HACKS: [1, 1, 2, 2, 3, 3] } }
  };
  var VARIANT_ORDER = ['V1', 'V2', 'V3', 'V4', 'V5'];
  /** Switch the district, crew and levers to a variant (call before newRaid; the arrays the API exports are changed in place). */
  function setVariant(name) {
    var def = VARIANTS[name]; if (!def) throw new Error('unknown variant ' + name); VARIANT = name;
    var k; for (k in BASE_L) L[k] = JSON.parse(JSON.stringify(BASE_L[k])); for (k in (def.lev || {})) L[k] = JSON.parse(JSON.stringify(def.lev[k]));
    buildGraph(def);
    if (typeof API !== 'undefined') { API.R = R; API.SITE = SITE; API.NB = NB; API.NBC = NBC; API.RIVER_ROW = RIVER_ROW; API.VARIANT = VARIANT; }
  }
  setVariant('V1');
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

  // ---- zones and combos ----
  /** An operative's zone: the streets around its rooftop (empty while it is not placed). */
  function mine(s, op) { var b = s.ops[op]; return b === null || b === undefined ? [] : BLOCKSEGS[b]; }
  /** The zone of a rooftop that nobody stands on yet (for the hover outline). */
  function zoneOf(b) { return BLOCKSEGS[b] || []; }
  /** Streets in both zones (empty unless both are placed). */
  function shared(s, a, b) { var za = mine(s, a), zb = mine(s, b); return za.filter(function (x) { return zb.indexOf(x) >= 0; }); }
  /** An operative acts when it stands somewhere and its landed wedge is not a GLITCH. */
  function acts(s, op) { var w = s.landed[op]; return s.ops[op] !== null && s.ops[op] !== undefined && !!w && !w.glitch; }
  /** Is the combo live on this street: both operatives act there (the street is in both zones)? */
  function comboOn(s, kind, seg) { var p = COMBO_PAIRS[kind], A = opsOfCls(p[0]), B = opsOfCls(p[1]), i, j; for (i = 0; i < A.length; i++) for (j = 0; j < B.length; j++) if (A[i] !== B[j] && acts(s, A[i]) && acts(s, B[j]) && shared(s, A[i], B[j]).indexOf(seg) >= 0) return true; return false; }
  /** The operatives of a class on this raid (the second GUNNER and SAPPER join in the big variants). */
  function opsOfCls(cls) { return OP_ORDER.filter(function (o) { return OPS[o].cls === cls; }); }
  /** The combos two zones overlap on right now, per street, for the planning badges: [{seg, kind}]. Names only, no numbers. */
  function overlaps(s) { var out = [], seen = {}; Object.keys(COMBO_PAIRS).forEach(function (k) { var p = COMBO_PAIRS[k]; opsOfCls(p[0]).forEach(function (a) { opsOfCls(p[1]).forEach(function (b) { if (a === b || s.ops[a] === null || s.ops[b] === null) return; shared(s, a, b).forEach(function (sg) { if (seen[k + sg]) return; seen[k + sg] = 1; out.push({ seg: sg, kind: k, name: COMBOS[k] }); }); }); }); }); return out; }
  function credit(s, op, n) { if (n > 0) s.segRec[op].stall += n; }
  function comboFire(s, kind, seg, key, text) {
    s.comboAt[seg] = { name: COMBOS[kind], tick: s.tick };
    if (!s.comboSeen[key]) { s.comboSeen[key] = 1; log(s, 'combo', 'COMBO ' + COMBOS[kind] + ': ' + text); s.comboFired[kind] = (s.comboFired[kind] || 0) + 1; COMBO_PAIRS[kind].forEach(function (o) { s.segRec[o].combos.push(COMBOS[kind]); }); }
  }
  /** The FIREWALL stands where the HACKER and FIXER zones overlap; it blocks corp hacks on either of those wheels. */
  function firewall(s, op) { return (op === 'HACKER' || op === 'FIXER') && s.ops.HACKER !== null && s.ops.FIXER !== null && shared(s, 'HACKER', 'FIXER').length > 0; }

  // ---- barricades and routes (the corp nav sees barricades, except hidden ones and spoofed ones) ----
  function blockMax(s, seg) { var b = s.blocks[seg]; return b ? b.max : 0; }
  function blockRem(s, seg) { var b = s.blocks[seg]; return b ? Math.max(0, Math.ceil(b.max - b.dmg)) : 0; }
  function ghosted(s, seg) { return !!s.blocks[seg] && comboOn(s, 'GHOST', seg); }
  /** What the corp nav believes is left to break on a street (hidden barricades only show to scouts; a GHOST WALL street shows nothing). */
  function navRem(s, seg, type) { var b = s.blocks[seg]; if (!b || ghosted(s, seg) || (b.hidden && !UT[type].scout)) return 0; return blockRem(s, seg); }
  function segLen(s, seg) { return SEGBY[seg].len; }
  function edgeCost(s, seg, type) { return segLen(s, seg) + Math.ceil(navRem(s, seg, type) / utBreach(type)) * L.RATE; }
  /** The corp's shortest route (array of nodes) from a node to the site, or null. */
  function route(s, from, type, tg) {
    var goal = tg === undefined || tg === null ? CACHES[0] : tg;
    var dist = [], prev = [], done = [], i;
    for (i = 0; i < R * R; i++) { dist[i] = Infinity; prev[i] = -1; done[i] = false; }
    dist[from] = 0;
    for (;;) {
      var u = -1, best = Infinity;
      for (i = 0; i < R * R; i++) if (!done[i] && dist[i] < best) { best = dist[i]; u = i; }
      if (u < 0) break; done[u] = true; if (u === goal) break;
      ADJ[u].forEach(function (e) { var nd = dist[u] + edgeCost(s, e.seg, type); if (nd < dist[e.to]) { dist[e.to] = nd; prev[e.to] = u; } });
    }
    if (dist[goal] === Infinity) return null;
    var p = [goal], x = goal; while (x !== from) { x = prev[x]; p.unshift(x); } return p;
  }
  function routeOf(s, from, type, tg) { return route(s, from, type, tg); }
  function routeTicks(s, p, type) { var t = 0; for (var i = 0; i + 1 < p.length; i++) { var sg = segBetween(p[i], p[i + 1]); t += Math.ceil(segLen(s, sg) / utRate(type)) + Math.ceil(blockRem(s, sg) / utBreach(type)); } return t; }

  // ---- state ----
  /** opts (tests and tuning only): {noHacks: true} or {hacks: [[{kind, op}], ...]} one list per pause. */
  function newRaid(seed, decks, opts) {
    opts = opts || {};
    var s = { seed: seed, rng: (seed * 2654435761) >>> 0, tick: 0, phase: 'plan', squadNext: 0, units: [], nextUid: 1, blocks: {}, broken: {},
      ops: mapOps(null), variant: VARIANT, decks: decks ? JSON.parse(JSON.stringify(decks)) : starterDecks(), landed: {}, spins: [], cd: {}, once: {},
      snaps: [], arrival: null, arriver: null, scrubBonus: 0, cacheArr: {}, slow: {}, fired: [], firedLog: [], acts: [], comboAt: {}, comboSeen: {}, comboFired: {}, drainAcc: 0, removed: [], result: null, log: [],
      token: mapOps(1), frozen: {}, glitch: mapOps(function () { return []; }), inject: mapOps(0), lock: {}, scramble: {}, hackLog: [], hackPlan: opts.hacks || null, noHacks: !!opts.noHacks,
      segRec: null, recaps: [] };
    s.segRec = freshRec();
    OP_ORDER.forEach(function (k) { s.cd[k] = {}; });
    spawnSquad(s); return s;
  }
  function mapOps(v) { var o = {}; OP_ORDER.forEach(function (k) { o[k] = typeof v === 'function' ? v() : v; }); return o; }
  function freshRec() { var o = {}; OP_ORDER.forEach(function (k) { o[k] = { stall: 0, combos: [], dbl: {}, half: {} }; }); return o; }
  /** Close the recap of the run segment that just ended (information after, not before). */
  function closeSegment(s) { var rec = {}; OP_ORDER.forEach(function (k) { rec[k] = { stall: Math.round(s.segRec[k].stall), combos: s.segRec[k].combos.slice(), dbl: Object.keys(s.segRec[k].dbl).length, half: Object.keys(s.segRec[k].half).length }; }); s.recaps.push({ tick: s.tick, rec: rec }); s.segRec = freshRec(); }
  function spawnUnit(s, type, node, squad, ct, tg, front) { var u = { id: s.nextUid++, type: type, ct: ct || null, squad: squad, tg: tg === undefined ? CACHES[0] : tg, front: front || 0, entry: node, node: node, seg: null, to: null, prog: 0, stall: 0, stop: 0, jamStop: 0, pinned: false, atSite: false, out: 0, mark: 0, virus: null, hot: 0, hotSeg: null, hotTick: -1 }; s.units.push(u); return u; }
  function spawnSquad(s) {
    if (s.squadNext > 0) closeSegment(s);
    var i = s.squadNext++;
    squadTypes(i).forEach(function (t, k) { var f = k % FRONTS.length, fl = FRONTS[f]; spawnUnit(s, t, fl[(i + k + s.seed) % fl.length], i + 1, unitCt(s.seed, i, k), CACHES[(i + k) % CACHES.length], f); });
    s.snaps = []; s.phase = 'plan';
    log(s, 'squad', 'PAUSE ' + (i + 1) + ': squad ' + (i + 1) + ' appears at the corp entries (' + squadTypes(i).map(function (t, k) { return t + '/' + TYPE_NAME[unitCt(s.seed, i, k)]; }).join(', ') + '). The wheels spin; place your operatives, then Run.');
    spin(s, i);
  }
  function clone(s) { var c = JSON.parse(JSON.stringify(s, function (k, v) { return (k === 'snaps' || k === 'firedLog') ? undefined : v; })); c.snaps = []; c.log = []; c.firedLog = []; return c; }
  function snap(s) { s.snaps.push(JSON.stringify(s, function (k, v) { return k === 'snaps' ? undefined : v; })); }
  /** Take back the last placement of this pause. */
  function undo(s) { if (s.phase !== 'plan' || !s.snaps.length) return false; var keep = { landed: s.landed, token: s.token, log: s.log, spins: s.spins, hackLog: s.hackLog }, o = JSON.parse(s.snaps.pop()); for (var k in o) s[k] = o[k]; for (k in keep) s[k] = keep[k]; return true; }
  function liveUnits(s) { return s.units.filter(function (u) { return !u.atSite && !u.out; }); }
  function onMine(s, op) { var m = mine(s, op); return liveUnits(s).filter(function (u) { return u.seg !== null && m.indexOf(u.seg) >= 0; }); }

  // ---- the wheels ----
  /** The wedges of an operative's wheel as drawn: its cards, then the GLITCH wedges the corp injected; corrupted cards show as GLITCH. */
  function wheelOf(s, op) {
    var deck = s.decks[op], out = deck.map(function (id, i) { return s.glitch[op].indexOf(i) >= 0 ? { glitch: true, card: 'GLITCH', fam: 'GLITCH', rar: '-', str: 0, was: id } : { glitch: false, card: id, fam: CARDS[id].fam, rar: CARDS[id].rar, str: CARDS[id].str }; });
    for (var k = 0; k < (s.inject[op] || 0); k++) out.push({ glitch: true, card: 'GLITCH', fam: 'GLITCH', rar: '-', str: 0, injected: true });
    return out;
  }
  function wedgeFrom(s, op, idx) { var wl = wheelOf(s, op), x = wl[idx], c = x.glitch ? null : CARDS[x.card]; return { idx: idx, n: wl.length, card: x.card, fam: x.fam, cls: c ? c.cls : OPS[op].cls, rar: x.rar, str: x.str, glitch: x.glitch }; }
  function wedgeAt(deck, idx) { var c = CARDS[deck[idx]]; return { idx: idx, n: deck.length, card: c.id, fam: c.fam, cls: c.cls, rar: c.rar, str: c.str, glitch: false }; }
  function spinOne(s, pause, op, k) { var n = s.decks[op].length + (s.inject[op] || 0); if (!n) return null; return wedgeFrom(s, op, Math.floor(hrand(s.seed, pause, OP_ORDER.indexOf(op), k) * n)); }
  /** The corp hacks of a pause (seeded by deal and pause, never by what the player did): one per operative at most. pause is 0, 1, 2. */
  function hacksFor(seed, pause) {
    var n = L.HACKS[pause] || 0, pool = pause === 0 ? HACK_FIRST : HACK_ALL, order = OP_ORDER.slice().sort(function (a, b) { return hrand(seed, pause, 50, OP_ORDER.indexOf(a)) - hrand(seed, pause, 50, OP_ORDER.indexOf(b)); }), out = [];
    for (var i = 0; i < n; i++) out.push({ kind: pool[Math.floor(hrand(seed, pause, 20 + i, 3) * pool.length)], op: order[i] });
    return out;
  }
  function hacksOf(s, pause) { if (s.noHacks) return []; if (s.hackPlan) return s.hackPlan[pause] || []; return hacksFor(s.seed, pause); }
  /** The hacks the corp telegraphs for the NEXT pause (shown during this one). */
  function incoming(s) { return s.phase === 'done' ? [] : hacksOf(s, s.squadNext); }
  function hackText(h) { return h.kind + ' on the ' + h.op + ' wheel (' + HACK_KINDS[h.kind] + ')'; }
  /** All four wheels spin (seeded by deal, pause and operative, so a changed deck changes the landing but nothing the player did does). The corp's hacks hit first (CORRUPT, INJECT) or after (FREEZE, FORCE).
   *  A landed REWIRE respins the weakest ally. FIREWALL (HACKER and FIXER zones overlapping from the last pause) blocks hacks on those two wheels. */
  function spin(s, pause) {
    var rec = { pause: pause, landed: {}, rewire: null, hacks: [] }, prev = {}, hl = hacksOf(s, pause), after = [];
    OP_ORDER.forEach(function (op) { prev[op] = s.landed[op] || null; });
    hl.forEach(function (h) {
      var h2 = { pause: pause, kind: h.kind, op: h.op, blocked: false, note: '' };
      if (firewall(s, h.op)) { h2.blocked = true; log(s, 'hack', 'FIREWALL blocks ' + hackText(h) + '.'); comboFire(s, 'FIREWALL', shared(s, 'HACKER', 'FIXER')[0], 'FW' + pause + h.op + h.kind, 'the HACKER and FIXER zones overlap and the hack ' + h.kind + ' on the ' + h.op + ' wheel is blocked.'); }
      else if (h.kind === 'CORRUPT') { var deck = s.decks[h.op], free = []; deck.forEach(function (id, i) { if (s.glitch[h.op].indexOf(i) < 0) free.push(i); });
        if (free.length) { var ix = free[Math.floor(hrand(s.seed, pause, OP_ORDER.indexOf(h.op), 40) * free.length)]; s.glitch[h.op].push(ix); h2.note = deck[ix] + ' becomes GLITCH'; log(s, 'hack', 'CORP HACK ' + hackText(h) + ': ' + deck[ix] + ' is now a dead wedge for this raid.'); } }
      else if (h.kind === 'INJECT') { s.inject[h.op]++; log(s, 'hack', 'CORP HACK ' + hackText(h) + ': the wheel now has ' + (s.decks[h.op].length + s.inject[h.op]) + ' wedges.'); }
      else if (h.kind === 'LOCK') { s.lock[h.op] = pause + 1; log(s, 'hack', 'CORP HACK ' + hackText(h) + ': it stays where it is until the next pause.'); }
      else if (h.kind === 'SCRAMBLE') { s.scramble[h.op] = pause + 1; log(s, 'hack', 'CORP HACK ' + hackText(h) + ': the wheel will respin when you press Run.'); }
      else after.push(h2);
      rec.hacks.push(h2); s.hackLog.push(h2);
    });
    OP_ORDER.forEach(function (op) { s.landed[op] = spinOne(s, pause, op, 0); rec.landed[op] = s.landed[op]; });
    after.forEach(function (h2) {
      if (h2.kind === 'FREEZE') { if (prev[h2.op]) { s.landed[h2.op] = prev[h2.op]; s.lock[h2.op] = pause + 1; s.frozen[h2.op] = pause + 1; h2.note = 'keeps ' + prev[h2.op].card + ', cannot move'; log(s, 'hack', 'CORP HACK ' + hackText(h2) + ': it keeps ' + prev[h2.op].card + ' and the operative stays where it is.'); } }
      else if (h2.kind === 'FORCE') { var wl = wheelOf(s, h2.op), bi = 0; wl.forEach(function (x, i) { if (x.str < wl[bi].str) bi = i; }); s.landed[h2.op] = wedgeFrom(s, h2.op, bi); s.landed[h2.op].half = true; h2.note = 'lands ' + wl[bi].card + ' at half'; log(s, 'hack', 'CORP HACK ' + hackText(h2) + ': it lands ' + wl[bi].card + ' and fires at half strength.'); }
    });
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
    OP_ORDER.forEach(function (op) { var w = s.landed[op]; log(s, 'spin', op + ' wheel lands ' + (w ? w.card + (w.glitch ? ' (a dead wedge)' : ' (' + w.fam + ', ' + w.rar + ', strength ' + w.str + ')') : 'nothing (empty deck)') + '.'); });
    s.spins.push(rec);
  }
  /** Test and tuning hook: force the landed wedge of an operative to a card. */
  function force(s, op, cardId) { var c = CARDS[cardId]; s.landed[op] = { idx: -1, n: s.decks[op].length, card: c.id, fam: c.fam, cls: c.cls, rar: c.rar, str: c.str, glitch: false }; }
  /** Place an operative on a block rooftop (0..15) or take it off (null). One per block. A LOCKed operative stays put. */
  function assign(s, op, b) {
    if (s.phase !== 'plan') return 'Operatives only move at a pause.';
    if (b !== null) { if (!(b >= 0 && b < NB)) return 'Pick a block rooftop.'; for (var k in s.ops) if (k !== op && s.ops[k] === b) return k + ' is already on that rooftop.'; }
    if (s.ops[op] === b) return '';
    if (s.lock[op] === s.squadNext) return op + ' is locked by a corp LOCK hack: it cannot move this pause.';
    snap(s); s.ops[op] = b; return '';
  }
  /** Why this wheel cannot respin right now ('' when it can): one token per operative per raid, spent at a pause; not on a LOCKed or FROZEN wheel. */
  function canRespin(s, op) {
    if (s.phase !== 'plan') return 'Wheels only respin at a pause.';
    if (!s.token[op]) return 'The ' + op + ' respin token is spent (one per operative per raid).';
    if (s.frozen[op] === s.squadNext) return 'The ' + op + ' wheel is FROZEN by a corp hack: it cannot respin this pause.';
    if (s.lock[op] === s.squadNext) return 'The ' + op + ' wheel is LOCKED by a corp hack: it cannot respin this pause.';
    return '';
  }
  /** Spend the respin token: the wheel spins again now (a FORCEd or CORRUPTed result is replaced by a fresh spin). Returns '' or the refusal. */
  function respin(s, op) {
    var why = canRespin(s, op); if (why) return why;
    var old = s.landed[op], nw = spinOne(s, s.squadNext - 1, op, 500); s.token[op] = 0; if (!nw) return '';
    s.landed[op] = nw; log(s, 'respin', op + ' spends its respin token: ' + (old ? old.card : '-') + ' -> ' + nw.card + (s.scramble[op] === s.squadNext ? ' (a SCRAMBLE will still respin it at Run)' : '') + '.'); return '';
  }
  /** Leave the pause: SCRAMBLE hacks respin their wheel now (the placements standing now can raise a FIREWALL). */
  function begin(s) {
    if (s.phase !== 'plan') return;
    OP_ORDER.forEach(function (op) {
      if (s.scramble[op] !== s.squadNext) return; delete s.scramble[op];
      var h2 = s.hackLog.filter(function (h) { return h.kind === 'SCRAMBLE' && h.op === op && h.pause === s.squadNext - 1; })[0];
      if (firewall(s, op)) { if (h2) h2.blocked = true; log(s, 'hack', 'FIREWALL blocks SCRAMBLE on the ' + op + ' wheel.'); comboFire(s, 'FIREWALL', shared(s, 'HACKER', 'FIXER')[0], 'FWS' + s.squadNext + op, 'the HACKER and FIXER zones overlap and the hack SCRAMBLE on the ' + op + ' wheel is blocked.'); return; }
      var old = s.landed[op], nw = spinOne(s, s.squadNext - 1, op, 300); if (nw) { s.landed[op] = nw; if (h2) h2.note = (old ? old.card : '-') + ' -> ' + nw.card; log(s, 'hack', 'CORP HACK SCRAMBLE: the ' + op + ' wheel respins: ' + (old ? old.card : '-') + ' -> ' + nw.card + '.'); }
    });
    s.phase = 'run'; s.snaps = [];
  }

  // ---- helpers for the effects ----
  function minEta(s) { var best = null; liveUnits(s).forEach(function (u) { var t = unitEta(s, u); if (t !== null && (best === null || t < best)) best = t; }); return best; }
  function unitEta(s, u) { var from = u.seg !== null ? u.to : u.node, p = routeOf(s, from, u.type, u.tg); if (!p) return null; return routeTicks(s, p, u.type) + (u.seg !== null ? Math.ceil((segLen(s, u.seg) - u.prog) / utRate(u.type)) : 0); }
  function threat(s, u, ctx) { if (ctx.thr[u.id] === undefined) { var t = unitEta(s, u); ctx.thr[u.id] = t === null ? 9999 : t; } return ctx.thr[u.id]; }
  function byThreat(s, ctx, list) { return list.slice().sort(function (a, b) { return threat(s, a, ctx) - threat(s, b, ctx) || a.id - b.id; }); }
  function hw(w) { return w && w.half ? L.FORCE_HALF : 1; }
  /** The multiplier of this operative's wedge on a unit: the type counter times a FORCEd wedge's half. Counted for the recap (units hit x2 / x0.5). */
  function tm(s, op, u, w) { var c = counter(OPS[op].type, u.ct); if (c > 1) s.segRec[op].dbl[u.id] = 1; else if (c < 1) s.segRec[op].half[u.id] = 1; return c * hw(w); }
  /** What a barricade's operative does to a unit that breaks it: x2 holds it twice as long (damage divided by the counter). */
  function bf(s, u) { var b = s.blocks[u.seg]; if (!b || !b.op || !OPS[b.op]) return 1; var c = counter(OPS[b.op].type, u.ct); if (c > 1) s.segRec[b.op].dbl[u.id] = 1; else if (c < 1) s.segRec[b.op].half[u.id] = 1; return c; }
  function cdOf(s, op, a) { return s.cd[op][a] || 0; }
  function addSlow(s, u, m) { (s.slow[u.id] = s.slow[u.id] || []).push(m); }
  function slowOf(u, m) { return u.mark > 0 ? Math.max(0.05, 1 - (1 - m) * 2) : m; }
  function pauseKey(s) { return s.squadNext; }
  /** The marked unit takes double from an ally: say so once per unit and family. */
  function markNote(s, u, fam) { var k = 'M' + u.id + fam; if (!s.comboSeen[k]) { s.comboSeen[k] = 1; log(s, 'mark', 'MARK doubles ' + fam + ' on ' + u.type + ' #' + u.id + '.'); } }
  /** KILL BOX: a unit held at a barricade (it has reached it and is breaking it) on a street both GUNNER and SAPPER act on. */
  function boxed(s, u) { return u.seg !== null && !!s.blocks[u.seg] && u.prog >= segLen(s, u.seg) && comboOn(s, 'KILLBOX', u.seg); }
  /** A GUNNER slow on a unit: doubled in a KILL BOX; it slows the unit's walk and its breaking. */
  function gunSlow(s, u, m) {
    if (boxed(s, u)) { m = Math.max(0.05, 1 - (1 - m) * 2); comboFire(s, 'KILLBOX', u.seg, 'K' + pauseKey(s) + u.seg, 'units held at the barricade on ' + u.seg + ' take double suppression.'); }
    if (comboOn(s, 'COVER', u.seg)) { m = Math.max(0.05, 1 - (1 - m) * L.COVER_MULT); comboFire(s, 'COVER', u.seg, 'Q' + pauseKey(s) + u.seg, 'gunfire on ' + u.seg + ' is stronger (the FIXER keeps the guns running).'); }
    addSlow(s, u, m);
  }
  /** How many live units' forward routes use this street. */
  function usedBy(s, seg, includeNow) {
    var n = 0; liveUnits(s).forEach(function (u) { if (u.seg === null) return; if (includeNow && u.seg === seg) { n++; return; } var p = routeOf(s, u.to, u.type, u.tg), hit = false; for (var i = 0; p && i + 1 < p.length; i++) if (segBetween(p[i], p[i + 1]) === seg) hit = true; if (hit) n++; });
    return n;
  }
  function bestStreet(s, list, ok, includeNow) { var best = null, bs = 0; list.slice().sort().forEach(function (sg) { if (!ok(sg)) return; var n = usedBy(s, sg, includeNow); if (n > bs) { bs = n; best = sg; } }); return best; }
  function reach2(s, op) { var m = mine(s, op), out = m.slice(); m.forEach(function (sg) { adjacentSegs(sg).forEach(function (x) { if (out.indexOf(x) < 0) out.push(x); }); }); return out; }
  /** SAPPER: the busiest street of its zone that has no barricade yet (a street used by nobody falls back to the first one). */
  function wallStreet(s, op) { var m = mine(s, op); return bestStreet(s, m, function (x) { return !s.blocks[x]; }, true) || m.slice().sort().filter(function (x) { return !s.blocks[x]; })[0] || null; }
  function raise(s, op, sg, max, src, extra) { var b = { dmg: 0, max: max, src: src, op: op }; for (var k in (extra || {})) b[k] = extra[k]; s.blocks[sg] = b; delete s.broken[sg]; credit(s, op, max); }

  // ---- the twelve family effects: each returns {segs, text} when it did something this tick, else null. text may be null for continuous effects (logged by the caller once) ----
  var EFF = {};
  EFF['FOLLOW-UP'] = function (s, op, w, ctx) {
    if (cdOf(s, op, 'FU') > 0) return null;
    var cand = byThreat(s, ctx, onMine(s, op).filter(function (u) { return !u.pinned; })); if (!cand.length) return null;
    var segs = [], names = [];
    cand.slice(0, L.PIN_CHAIN).forEach(function (u) {
      var t = L.PIN[w.str] * tm(s, op, u, w); if (u.mark > 0) { t *= 2; markNote(s, u, 'FOLLOW-UP'); }
      if (boxed(s, u)) { t *= 2; comboFire(s, 'KILLBOX', u.seg, 'K' + pauseKey(s) + u.seg, 'units held at the barricade on ' + u.seg + ' take double suppression.'); }
      if (comboOn(s, 'COVER', u.seg)) { t *= L.COVER_MULT; comboFire(s, 'COVER', u.seg, 'Q' + pauseKey(s) + u.seg, 'the pin on ' + u.seg + ' is stronger (the FIXER keeps the guns running).'); }
      t = tk(t); u.stop = u.stop > 0 ? u.stop + t : t; u.pinned = true; segs.push(u.seg); names.push(u.type + ' #' + u.id); credit(s, op, t);
    });
    s.cd[op].FU = L.PIN_CD; return { segs: segs, text: 'FOLLOW-UP pins ' + names.join(' then ') + ' (' + L.PIN[w.str] + ' ticks each)' };
  };
  EFF.HOT = function (s, op, w, ctx) {
    var us = onMine(s, op); if (!us.length) return null;
    us.forEach(function (u) {
      if (u.hotSeg !== u.seg) { u.hot = 0; u.hotSeg = u.seg; }
      u.hot += 1; u.hotTick = s.tick;
      var m = scaleSlow(Math.max(L.HOT_MIN, 1 - L.HOT_STEP * w.str * u.hot), tm(s, op, u, w)); gunSlow(s, u, m); credit(s, op, (1 - m) * (u.mark > 0 ? 2 : 1)); if (u.mark > 0) markNote(s, u, 'HOT');
    });
    return { segs: mine(s, op).slice(), text: null, note: 'HOT: units that stay on one street get slower every tick' };
  };
  EFF.AIM = function (s, op, w, ctx) {
    var rc = reach2(s, op), us = liveUnits(s).filter(function (u) { return u.seg !== null && rc.indexOf(u.seg) >= 0; }); if (!us.length) return null;
    var type = byThreat(s, ctx, us)[0].type, segs = [];
    us.forEach(function (u) { if (u.type === type) { var am = scaleSlow(L.SLOW[w.str], tm(s, op, u, w)); gunSlow(s, u, am); segs.push(u.seg); credit(s, op, 1 - am); if (u.mark > 0) markNote(s, u, 'AIM'); } });
    return { segs: segs, text: null, note: 'AIM: every ' + type + ' within 2 streets of the zone at x' + L.SLOW[w.str] + ' speed' };
  };
  EFF.VIRUS = function (s, op, w, ctx) {
    var k = 'V' + op + pauseKey(s); if (s.once[k]) return null; var sg = wallStreet(s, op); if (!sg) return null; s.once[k] = 1;
    raise(s, op, sg, tk(L.VIRUS_WALL[w.str] * hw(w)), 'VIRUS', { virus: w.str });
    return { segs: [sg], text: 'VIRUS raises a barricade on ' + sg + ' (' + L.VIRUS_WALL[w.str] + ' ticks): units that break it leave infected, x' + L.SLOW[w.str] + ' speed for ' + L.VIRUS_TICKS + ' ticks' };
  };
  EFF.DELAY = function (s, op, w, ctx) {
    var k = 'D' + op + pauseKey(s); if (s.once[k]) return null; var sg = wallStreet(s, op); if (!sg) return null; s.once[k] = 1;
    raise(s, op, sg, tk(L.DELAY_WALL[w.str] * hw(w)), 'DELAY', { hidden: true });
    return { segs: [sg], text: 'DELAY raises a hidden barricade on ' + sg + ' (' + L.DELAY_WALL[w.str] + ' ticks): the corp nav cannot see it, scouts can' };
  };
  EFF.BLAST = function (s, op, w, ctx) {
    var k = 'B' + op + pauseKey(s); if (s.once[k]) return null; var a = wallStreet(s, op); if (!a) return null;
    var adj = adjacentSegs(a).filter(function (x) { return !s.blocks[x] && x !== a; }), b = bestStreet(s, adj, function () { return true; }, true) || adj.sort()[0];
    s.once[k] = 1; var segs = [a]; raise(s, op, a, tk(L.BLAST_TICKS[w.str] * hw(w)), 'BLAST');
    if (b) { raise(s, op, b, tk(L.BLAST_TICKS[w.str] * hw(w)), 'BLAST'); segs.push(b); }
    return { segs: segs, text: 'BLAST: rubble barricades ' + segs.join(' and ') + ' (' + L.BLAST_TICKS[w.str] + ' ticks each)' };
  };
  EFF.MARK = function (s, op, w, ctx) {
    var us = byThreat(s, ctx, onMine(s, op)).slice(0, tk(w.str * hw(w))); if (!us.length) return null; var fresh = [];
    us.forEach(function (u) { if (!(u.mark > 0)) fresh.push(u.type + ' #' + u.id); u.mark = L.MARK_TICKS + 1; });
    return { segs: us.map(function (u) { return u.seg; }), text: fresh.length ? 'MARK on ' + fresh.join(', ') + ': allies\' effects on it are doubled' : null, note: 'MARK: allies\' effects on the marked unit are doubled' };
  };
  EFF.JAM = function (s, op, w, ctx) {
    if (cdOf(s, op, 'JM') > 0) return null;
    var us = onMine(s, op).filter(function (u) { return u.stop <= 0; }); if (!us.length) return null;
    var u = byThreat(s, ctx, us)[0], t = L.JAM[w.str] * tm(s, op, u, w);
    if (u.mark > 0) { t *= 2; markNote(s, u, 'JAM'); }
    t = tk(t); u.stop = t; u.jamStop = 1; u.pinned = false; s.cd[op].JM = L.JAM_CD; credit(s, op, t);
    return { segs: [u.seg], text: 'JAM stops ' + u.type + ' #' + u.id + ' for ' + t + ' ticks' };
  };
  function toughness(u) { return { PATROL: 1, SCOUT: 2, BREACHER: 4 }[u.type]; }
  EFF.HAYWIRE = function (s, op, w, ctx) {
    if (cdOf(s, op, 'HW') > 0) return null;
    var segs = mine(s, op).slice().sort(), us = onMine(s, op), done = [], text = [];
    segs.forEach(function (sg) {
      var pair = byThreat(s, ctx, us.filter(function (u) { return u.seg === sg && !u.fight; })).slice(0, 2); if (pair.length < 2) return;
      pair.forEach(function (u) { var t = L.HAY_STOP[w.str] * tm(s, op, u, w); if (u.mark > 0) { t *= 2; markNote(s, u, 'HAYWIRE'); } t = tk(t); u.stop = Math.max(u.stop, t); u.fight = 1; credit(s, op, t); });
      done.push(sg); text.push(pair[0].type + ' #' + pair[0].id + ' and ' + pair[1].type + ' #' + pair[1].id + ' turn on each other on ' + sg);
      if (w.rar === 'R' && (s.once['K' + op + pauseKey(s)] || 0) < L.HAY_KILLS) { // only the rare HAYWIRE removes a unit
        var loser = pair.slice().sort(function (a, b) { return toughness(a) - toughness(b) || b.id - a.id; })[0];
        loser.out = s.tick; s.removed.push({ id: loser.id, tick: s.tick, by: w.card }); s.once['K' + op + pauseKey(s)] = (s.once['K' + op + pauseKey(s)] || 0) + 1;
        log(s, 'out', 'FRIENDLY FIRE (' + w.card + '): ' + loser.type + ' #' + loser.id + ' is taken out by its own side.');
      }
    });
    us.forEach(function (u) { u.fight = 0; });
    if (!done.length) return null; s.cd[op].HW = L.HAY_CD; return { segs: done, text: 'HAYWIRE: ' + text.join('; ') + ' (stopped ' + L.HAY_STOP[w.str] + ' ticks)' };
  };
  EFF.REFLECT = function () { return null; };  // passive, applied where barricades take their hits
  EFF.DRAIN = function () { return null; };    // passive, applied where stall is dealt
  EFF.REWIRE = function () { return null; };   // acts when the wheels spin
  EFF.GLITCH = function () { return null; };   // a dead wedge: the corp's hack left nothing here

  // ---- one tick ----
  function replan(s, u) { var p = routeOf(s, u.to, u.type, u.tg); if (p && p.length > 1 && p[1] === u.node) { var t = u.node; u.node = u.to; u.to = t; u.prog = Math.max(0, segLen(s, u.seg) - u.prog); log(s, 'reroute', u.type + ' #' + u.id + ' comes out of its stop, sees a closed street ahead and takes the long way.'); } }
  /** CHAIN PIN: a unit released from a JAM on a street GUNNER and HACKER both act on is pinned at once. */
  function chainPin(s, u) {
    if (!comboOn(s, 'CHAINPIN', u.seg)) return false;
    var t = L.CHAIN_PIN * (u.mark > 0 ? 2 : 1); u.stop = t; u.pinned = true; credit(s, 'GUNNER', t);
    comboFire(s, 'CHAINPIN', u.seg, 'C' + u.id + s.tick, 'the jammed ' + u.type + ' #' + u.id + ' is pinned the moment the jam ends (' + t + ' ticks).'); return true;
  }
  /** Evidence per cache (the total is split between the caches). */
  function evPer() { return L.EVIDENCE / CACHES.length; }
  /** Evidence scrubbed so far in each cache (every cache scrubs by itself; DRAIN adds to it). */
  function scrubbedAt(s, tick) { return Math.min(evPer(), Math.floor(tick / L.SCRUB_N + s.scrubBonus + 1e-9)); }
  function scrubbed(s) { return scrubbedAt(s, s.tick); }
  function finish(s, kind) {
    var arr = Object.keys(s.cacheArr).map(function (k) { return s.cacheArr[k]; }), lost = arr.reduce(function (a, x) { return a + x.lost; }, 0), last = arr.reduce(function (a, x) { return Math.max(a, x.tick); }, 0), any = arr.length > 0;
    var res = { kind: any ? 'arrive' : 'none', tick: any ? last : s.tick, lost: lost, caches: arr.length };
    s.result = res; s.phase = 'done'; closeSegment(s);
    log(s, 'end', any ? (arr.length > 1 || CACHES.length > 1 ? arr.length + ' of ' + CACHES.length + ' caches reached; ' : 'The ' + s.arriver + ' reaches the site at tick ' + res.tick + '. ') + res.lost + ' evidence unscrubbed comes off integrity.' : 'No corp unit is left: the scrub finishes, no evidence lost.');
  }
  function step(s) {
    if (s.phase !== 'run') return;
    s.tick++; s.fired = []; s.acts = []; s.slow = {};
    var stalledNow = {}, ctx = { thr: {} }, drainUnits = {}, noted = s.noted = s.noted || {};
    var plan = function (u) { if (!u.atSite && !u.out && u.seg === null) { var p = routeOf(s, u.node, u.type, u.tg); u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.prog = 0; u.stall = 0; } };
    s.units.forEach(plan);
    OP_ORDER.forEach(function (op) {
      Object.keys(s.cd[op]).forEach(function (k) { if (s.cd[op][k] > 0) s.cd[op][k]--; });
      var w = s.landed[op]; if (s.ops[op] === null || !w) return;
      var res = EFF[w.fam](s, op, w, ctx); if (!res) return;
      s.fired.push({ op: op, fam: w.fam, card: w.card, str: w.str }); s.firedLog.push({ tick: s.tick, op: op, fam: w.fam, card: w.card }); s.acts.push({ op: op, fam: w.fam, segs: res.segs });
      var nk = op + w.fam + pauseKey(s);
      if (res.text) log(s, 'fire', op + ' [' + w.card + ', ' + w.fam + ' ' + w.str + '] ' + res.text + '.'); else if (res.note && !noted[nk]) { noted[nk] = 1; log(s, 'fire', op + ' [' + w.card + ', ' + w.fam + ' ' + w.str + '] ' + res.note + '.'); }
    });
    var fx = s.landed.FIXER, fixerOn = s.ops.FIXER !== null && fx && !fx.glitch, reflectSegs = fixerOn && fx.fam === 'REFLECT' ? mine(s, 'FIXER') : [];
    s.units.forEach(function (u) {
      plan(u); if (u.atSite || u.out) return;
      if (u.mark > 0) u.mark--; if (u.virus && u.virus.t > 0) u.virus.t--; if (u.hotTick !== s.tick) { u.hot = 0; u.hotSeg = null; }
      var len = segLen(s, u.seg);
      if (u.stop > 0) { if (fixerOn && fx.fam === 'DRAIN' && mine(s, 'FIXER').indexOf(u.seg) >= 0) drainUnits[u.id] = 1; u.stop--; if (u.stop === 0) { u.pinned = false; var jm = u.jamStop; u.jamStop = 0; if (jm && chainPin(s, u)) return; replan(s, u); } return; }
      if (u.prog < len) {
        var m = 1; (s.slow[u.id] || []).forEach(function (x) { m *= slowOf(u, x); });
        if (u.virus && u.virus.t > 0) { var vm = slowOf(u, scaleSlow(L.SLOW[u.virus.n], counter('D', u.ct))); m *= vm; credit(s, 'SAPPER', 1 - vm); }
        u.prog = Math.min(len, u.prog + utRate(u.type) * m);
      }
      if (u.prog >= len) {
        if (s.blocks[u.seg]) {
          var hm = 1; (s.slow[u.id] || []).forEach(function (x) { hm *= slowOf(u, x); }); // suppression slows the breaking too
          stalledNow[u.seg] = (stalledNow[u.seg] || 0) + utBreach(u.type) * hm / bf(s, u); u.stall++; if (fixerOn && fx.fam === 'DRAIN' && mine(s, 'FIXER').indexOf(u.seg) >= 0) drainUnits[u.id] = 1;
          if (u.stall === 1) { log(s, 'stall', u.type + ' #' + u.id + ' stops at the barricade on ' + u.seg + ' (' + blockRem(s, u.seg) + ' ticks to break).'); if (ghosted(s, u.seg)) comboFire(s, 'GHOST', u.seg, 'G' + u.seg + pauseKey(s), 'the barricade on ' + u.seg + ' is spoofed: the corp nav walked into it.'); }
        } else { u.node = u.to; u.seg = null; u.to = null; if (u.node === (u.tg === undefined ? CACHES[0] : u.tg)) { u.tg = u.node; u.atSite = true; if (s.arrival === undefined || s.arrival === null) { s.arrival = s.tick; s.arriver = u.type + ' #' + u.id; }
          if (!s.cacheArr[u.tg]) { s.cacheArr[u.tg] = { tick: s.tick, lost: evPer() - scrubbedAt(s, s.tick), by: u.type + ' #' + u.id }; if (CACHES.length > 1) log(s, 'arrive', u.type + ' #' + u.id + ' reaches the cache at node ' + u.tg + ': ' + s.cacheArr[u.tg].lost + ' evidence of that cache is lost.'); } } }
      }
    });
    Object.keys(stalledNow).sort().forEach(function (sg) {
      var b = s.blocks[sg], hit = stalledNow[sg], fac = 1;
      if (reflectSegs.indexOf(sg) >= 0) { fac = 1 - L.REFLECT_REC[fx.str] * hw(fx); credit(s, 'FIXER', hit * (1 - fac)); s.fired.push({ op: 'FIXER', fam: 'REFLECT', card: fx.card, str: fx.str }); s.firedLog.push({ tick: s.tick, op: 'FIXER', fam: 'REFLECT', card: fx.card }); s.acts.push({ op: 'FIXER', fam: 'REFLECT', segs: [sg] });
        var nk = 'FIXERREFLECT' + pauseKey(s) + sg; if (!noted[nk]) { noted[nk] = 1; log(s, 'fire', 'FIXER [' + fx.card + ', REFLECT ' + fx.str + '] the barricade on ' + sg + ' repairs ' + Math.round(L.REFLECT_REC[fx.str] * 100) + '% of every hit it takes.'); } }
      b.dmg += hit * fac;
      if (blockRem(s, sg) <= 0) {
        if (!b.regrown && comboOn(s, 'REGROW', sg)) { var nm = Math.max(1, Math.ceil(b.max * L.REGROW)); s.blocks[sg] = { dmg: 0, max: nm, src: b.src, op: b.op, hidden: b.hidden, virus: b.virus, regrown: 1 }; credit(s, 'SAPPER', nm);
          comboFire(s, 'REGROW', sg, 'R' + sg + s.tick, 'the barricade on ' + sg + ' rebuilds once (' + nm + ' ticks).'); }
        else { delete s.blocks[sg]; s.broken[sg] = s.tick; log(s, 'break', 'The barricade on ' + sg + ' is broken.');
          if (b.virus) liveUnits(s).forEach(function (u) { if (u.seg === sg && u.prog >= segLen(s, sg)) { u.virus = { t: L.VIRUS_TICKS, n: b.virus }; log(s, 'virus', u.type + ' #' + u.id + ' leaves the VIRUS barricade infected.'); } }); }
      }
    });
    var dn = Object.keys(drainUnits).length;
    if (dn > 0 && fixerOn && fx.fam === 'DRAIN') { s.scrubBonus += dn * fx.str * hw(fx) * L.DRAIN_EV; s.fired.push({ op: 'FIXER', fam: 'DRAIN', card: fx.card, str: fx.str }); s.firedLog.push({ tick: s.tick, op: 'FIXER', fam: 'DRAIN', card: fx.card }); s.acts.push({ op: 'FIXER', fam: 'DRAIN', segs: [] });
      var nk2 = 'FIXERDRAIN' + pauseKey(s); if (!noted[nk2]) { noted[nk2] = 1; log(s, 'fire', 'FIXER [' + fx.card + ', DRAIN ' + fx.str + '] every tick of stall dealt in its zone scrubs evidence faster.'); } }
    if (Object.keys(s.cacheArr).length >= CACHES.length) return finish(s, 'arrive');
    if (s.tick >= L.MAX_T) return finish(s, 'none');
    if (s.squadNext < L.SQUAD_AT.length && s.tick >= L.SQUAD_AT[s.squadNext]) return spawnSquad(s);
    if (!liveUnits(s).length && s.squadNext >= L.SQUAD_AT.length) return finish(s, 'none');
  }
  /** Leave the pause and run until the next squad appears or the raid ends. */
  function resume(s) { if (s.phase === 'plan') begin(s); var g = 0; while (s.phase === 'run' && g++ < 2000) step(s); }
  /** Predicted first-arrival tick if you place nothing more (bots and tests only: the page never shows it). */
  function eta(s) { var c = clone(s); resume(c); while (c.phase === 'plan') resume(c); return c.arrival === undefined ? null : c.arrival; }
  /** The result if you place nothing more (bots and tests only). */
  function outcome(s) { var c = clone(s); while (c.phase !== 'done') resume(c); return c.result; }
  /** The raid played from a script: one entry per pause {ops:{OP:block}}. decks optional (drafted), opts optional (hacks). */
  function playScript(seed, script, decks, opts) {
    var s = newRaid(seed, decks, opts), i = 0;
    while (s.phase !== 'done') { var st = script[i++] || {}; Object.keys(st.ops || {}).forEach(function (k) { assign(s, k, st.ops[k]); }); resume(s); }
    return s;
  }
  function unitTicks(s) { var out = []; liveUnits(s).forEach(function (u) { var t = unitEta(s, u); out.push({ key: u.type + '#' + u.id, type: u.type, ticks: t }); }); return out; }
  function segInfo(s, sg) { var b = s.blocks[sg]; return { block: blockRem(s, sg), hidden: !!(b && b.hidden), src: b ? b.src : '', broken: !!s.broken[sg], alley: SEGBY[sg].alley, combo: s.comboAt[sg] && s.tick - s.comboAt[sg].tick <= 2 ? s.comboAt[sg].name : '' }; }

  // ---- the deckbuilding layer: after a raid, take 1 of 3 cards into an operative's deck or remove one card ----
  /** Three offers per operative (cards of its class, never twice in one offer), seeded by deal and round. */
  function newDraft(seed, round) {
    var d = { seed: seed, round: round, actions: L.DRAFT_ACTIONS, offers: {}, log: [] };
    OP_ORDER.forEach(function (op, oi) {
      var pool = CARD_LIST.filter(function (c) { return c.cls === OPS[op].cls; }).sort(function (a, b) { return a.id < b.id ? -1 : 1; }), out = [];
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

  var API = { setVariant: setVariant, VARIANTS: VARIANTS, VARIANT_ORDER: VARIANT_ORDER, VARIANT: VARIANT, NB: NB, NBC: NBC, CACHES: CACHES, FRONTS: FRONTS, ALL_OPS: ALL_OPS, scrubbedAt: scrubbedAt, evPer: evPer, squadType: squadType, squadTypes: squadTypes, opsOfCls: opsOfCls, BASE_L: BASE_L, respin: respin, canRespin: canRespin, briefing: briefing, briefWeight: briefWeight, counter: counter, TYPE_LETTERS: TYPE_LETTERS, BEATS: BEATS, dominant: dominant, unitCt: unitCt, LEVERS: LEVERS, R: R, SITE: SITE, ENTRIES: ENTRIES, TYPE_NAME: TYPE_NAME, UT: UT, SQUAD_TYPES: SQUAD_TYPES, OPS: OPS, OP_ORDER: OP_ORDER, FAMILIES: FAMILIES, FAMILY_ORDER: FAMILY_ORDER, CARDS: CARDS, CARD_LIST: CARD_LIST, STARTER: STARTER, COMBOS: COMBOS, COMBO_PAIRS: COMBO_PAIRS, COMBO_BLURB: COMBO_BLURB, EFF: EFF,
    HACK_KINDS: HACK_KINDS, HACK_ALL: HACK_ALL, HACK_FIRST: HACK_FIRST,
    SEGS: SEGS, SEGBY: SEGBY, ADJ: ADJ, BLOCKSEGS: BLOCKSEGS, SEGBLOCKS: SEGBLOCKS, ALLEYS: ALLEYS, RIVER_ROW: RIVER_ROW, BRIDGES: BRIDGES, genDistrict: genDistrict,
    nid: nid, nrc: nrc, segBetween: segBetween, adjacentSegs: adjacentSegs, starterDecks: starterDecks, newRaid: newRaid, clone: clone, undo: undo, assign: assign, spin: spin, spinOne: spinOne, force: force, step: step, begin: begin, resume: resume, eta: eta, outcome: outcome,
    route: route, routeOf: routeOf, routeTicks: routeTicks, liveUnits: liveUnits, playScript: playScript, segInfo: segInfo, unitTicks: unitTicks, mine: mine, zoneOf: zoneOf, shared: shared, acts: acts, comboOn: comboOn, overlaps: overlaps, firewall: firewall, ghosted: ghosted, onMine: onMine, blockRem: blockRem,
    hacksFor: hacksFor, incoming: incoming, wheelOf: wheelOf, closeSegment: closeSegment,
    scrubbed: scrubbed, utRate: utRate, utBreach: utBreach, segLen: segLen, minEta: minEta, unitEta: unitEta, newDraft: newDraft, draftTake: draftTake, draftRemove: draftRemove, odds: odds, hrand: hrand, ri: ri, rnd: rnd, usedBy: usedBy, bestStreet: bestStreet, wedgeAt: wedgeAt };
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.WH = API;
})(typeof window !== 'undefined' ? window : this);
