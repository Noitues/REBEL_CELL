// Mock P round 5 (no predictions of our side, four offers, steeper stacks, a faster corp curve, a final push, an aimed spoof). Built on round 4: Class Installations. Built from Mock O (raid roguelike): the installations are the four operative CLASSES (GUNNER, SAPPER, HACKER, FIXER), each with a fixed job that always works before any upgrade (pin, wall, jam or spoof, scrub and mend); the corp squads' routes are drawn from setup on (no ETA, no outcome); installations move FREELY at setup and at every pause; one corp COMMANDER per raid (LOCKDOWN, DECOY, OVERWATCH, SIEGE); three map LAYOUTS (RIVER 5 waves, GRID 4, PLAZA 3); bonus rooftops (AMP, OVERCLOCK). ONE win: the BURN of all the evidence finishes before any corp unit reaches the site (a broken unit walks out and never arrives: that is delay). With no upgrades the burn lands in the last wave (SCRUB_LAND, derived per layout); every class has a burn upgrade family that pulls it earlier. Pure deterministic sim (no DOM, no Math.random; seeded hash for every draw).
// UMD: node (require) and the page (global RG). Every tuning number is in LEVERS.
// Each operative sits on an installation type for the pause (the seeded permutation of mock N); an offer from that operative goes to that type. Picks of one family on one type stack (cap FAM_CAP picks; the effect's strength is the sum of their strengths up to STR_MAX).
// A combo is live on the streets where an installation of a type owning one signature family and an installation of a type owning the other both act. Win one way: BURN (the burn finishes before the first arrival). Otherwise the first arrival costs the unburned evidence.
(function (root) {
  'use strict';
  var LEVERS = {
    EVIDENCE: 10,        // evidence to scrub; unscrubbed evidence comes off integrity when the first corp unit reaches the site
    SCRUB_N: 0,          // tests only: > 0 forces the burn clock (ticks per evidence). 0 = derive it per layout from SCRUB_LAND
    SCRUB_LAND: 0.5,     // with no upgrades, no FIXER bonus and no bonus rooftops the burn finishes at the last wave's tick + SCRUB_LAND x the average gap between waves; every layout's burn rate is derived from this
    BURN_PIN: [0, 0.0175, 0.035, 0.0525, 0.07, 0.0875, 0.105],    // SMOKE (GUNNER): evidence burned per tick per unit it holds pinned on its streets, by strength (the stat tables are proportional to strength, so a stack's x1 / x2.5 / x4.5 is the stat's too)
    BURN_WALL: [0, 0.01, 0.02, 0.03, 0.04, 0.05, 0.06],   // THERMITE (SAPPER): evidence burned per tick per barricade of its own that stands, by strength
    BURN_JAM: [0, 0.0175, 0.035, 0.0525, 0.07, 0.0875, 0.105],    // WIPE (HACKER): evidence burned per tick per unit it holds jammed on its streets, by strength
    SCORCH_X: 0.8,       // SCORCH (FIXER): its quiet-street scrub (FIX_SCRUB) is multiplied by 1 + SCORCH_X x strength
    RATE: 5.5,           // progress per tick for a unit
    BREAK_K: 10,         // base block size
    BREACH_MULT: 3,      // BREACHER breaks barricades this many times faster
    LAYOUTS: { // per map layout: the number of waves = its pauses; tick at which each squad appears (the raid pauses then and four upgrade offers appear); the corp power curve per wave: units per squad (n), unit will multiplier (will), unit speed multiplier (speed). Fixed per layout, never reads the build.
      RIVER: { slack: -2.75, at: [0, 10, 20, 30, 40], n: [2, 3, 4, 6, 8], will: [0.4, 0.5, 0.7, 1.3, 2.4], speed: [1, 1, 1.05, 1.1, 1.15] },
      GRID: { slack: -3.5, at: [0, 11, 22, 33], n: [2, 3, 6, 8], will: [0.4, 0.6, 1.5, 3.0], speed: [1, 1, 1.08, 1.15] },
      PLAZA: { slack: -1.5, at: [0, 12, 24], n: [3, 4, 7], will: [0.4, 0.8, 1.9], speed: [1, 1.05, 1.15] }
    },
    FIRST_ARRIVAL_MIN: 2, // no unit can reach the site before this pause (1-based): entries that are too near are not used and a unit that gets there early waits one street short of the site
    FINAL_SLACK: 0,       // (a global add-on to every layout's own slack, 0 by default)
    //  the last squad (FINAL PUSH) enters at the near nodes whose unhindered arrival is the no-upgrade burn finish + this many ticks (negative: it arrives just before the no-upgrade burn ends, so the burn needs a little help or a held street)
    NEAR_POOL: 4,         // how many near nodes the final push draws its entries from
    STACK_CURVE: [1, 2.5, 4.5], // same-family stack on one class: the effective strength is the picks' average strength times this multiplier for 1 / 2 / 3 picks (a stack of three is x4.5)
    COMBO_X: 2,           // combos are this many times stronger than round 4 (KILL_X, COVER_MULT, CHAIN_PIN, REGROW and ghost walls)
    FIX_SLOW: 0.8,        // FIXER base slow: units on its streets walk at this share of their speed
    CMD_WILL: { LOCKDOWN: 0.8, DECOY: 1, OVERWATCH: 1, SIEGE: 1 }, // corp unit will multiplier per commander (a tuning lever: a commander that is harder by its rule gets softer units)
    BONUS_AMP: 0.2, BONUS_SPEED: 0.2, BONUS_N: [2, 3], // bonus rooftops: AMP = the installation's will drain x(1 + BONUS_AMP); OVERCLOCK = its cooldowns recover BONUS_SPEED faster; 2 to 3 seeded per layout
    LOCK_FIRST: 1,       // LOCKDOWN: the first pause (0-based) at which a class is switched off (1 = the first wave is never locked; 0 = locked from the very first wave)
    SIEGE_X: 2, OW_HALF: 0.5, OW_SIZE: 2, // commanders: SIEGE units break barricades x SIEGE_X faster; OVERWATCH units inside its OW_SIZE x OW_SIZE block square take OW_HALF of the will drain
    STR: { C: 1, U: 2, R: 3 }, // rarity -> strength
    SLOW: [1, 0.56, 0.38, 0.29, 0.24, 0.2, 0.17], // speed multiplier by strength (about 1 / (1 + 0.8 x strength)): AIM and VIRUS; it stays at its last value past strength 6
    PIN: [0, 4, 8, 12, 16, 20, 24], PIN_CD: 2, PIN_CHAIN: 2,
    HOT_STEP: 0.16, HOT_MIN: 0.15,
    VIRUS_WALL: [0, 6, 12, 18, 24, 30, 36], VIRUS_TICKS: 9,
    DELAY_WALL: [0, 7, 14, 21, 28, 35, 42],
    BLAST_TICKS: [0, 9, 18, 27, 36, 45, 54],
    MARK_TICKS: 6,
    JAM: [0, 8, 16, 24, 32, 40, 48], JAM_CD: 3,
    HAY_STOP: [0, 3, 6, 9, 12, 15, 18], HAY_CD: 4, HAY_KILLS: 1,
    REFLECT_REC: [0, 0.3, 0.5, 0.65, 0.75, 0.82, 0.88],
    DRAIN_EV: 0.01,      // DRAIN: evidence scrubbed per strength point per unit-tick of stall dealt in its zone
    COVER_MULT: 2, CHAIN_PIN: 8, REGROW: 1, KILL_X: 3, // combo strengths (mock K combos, bigger)
    DECK_MIN: 3, DECK_MAX: 12, DRAFT_ACTIONS: 2, DRAFT_W: { C: 6, U: 3, R: 1.5 },
    COUNTER_X: 2, COUNTER_HALF: 0.5, DOM_SHARE: 0.9,
    LEVEL0: 2,           // each operative starts at this level; installations = sum of levels (8)
    OFFERS: 4,           // upgrade offers per pause: one per class (GUNNER, SAPPER, HACKER, FIXER), each a random family of that operative's deck at a random rarity
    OFFER_W: { C: 6, U: 3, R: 1.5 }, // rarity roll of an offer (never below the drawn deck card's own rarity)
    REROLLS: 1,          // rerolls of the four offers per raid (all four are redrawn)
    NAV_WALL: 0.1,       // the corp nav counts a barricade at this share of the ticks it takes to break (it walks into walls instead of always detouring: a wall is a hard stop)
    WALL_HP: 7,          // SAPPER base barricade (ticks to break); VIRUS / DELAY / BLAST upgrades change it
    GUN_PIN: 2, GUN_CD: 3, // GUNNER base pin (ticks per hit) and cooldown
    HACK_JAM: 6, HACK_CD: 4, SPOOF_CD: 0, SPOOF_MAX: 24, // HACKER base jam (ticks) and cooldown; the AIMED spoof sends every unit that reaches the junction of its aimed branch down that branch (once per unit and junction) when the detour costs at most SPOOF_MAX ticks more (SPOOF_CD > 0 adds a cooldown per HACKER, the drawn routes then ignore it)
    FIX_SCRUB: 0.004, FIX_REPAIR: 0.5, // FIXER: evidence scrubbed per tick while no unit stands in its zone; barricade damage repaired per tick on adjacent barricades nobody is breaking
    STR_MAX: 14,         // an effect's strength (the picks' average strength times STACK_CURVE for the number of picks) is capped here; the stat tables continue linearly past index 6 (the slow and repair tables stay at their last value)
    WILL_UNIT: { PATROL: 11, SCOUT: 12, BREACHER: 17 }, WILL_TICK: 1, // every corp unit has its own will; each stall tick (stopped, held at a barricade, slowed by x) drains WILL_TICK * x of it, x2 from a counter, x0.5 when resisted; at 0 the unit BREAKS and walks back out. The corp will meter is the sum of all unit will, squads still to come included
    FAM_CAP: 3, ENTRIES_PER: 2, // picks of one family on one type (stack cap), corp entries per pause
    FORCE_HALF: 0.5,
    MAX_T: 400
  };
  var L = LEVERS;
  var R = 7, SITE = 45, ENTRIES = [], FRONTS = [], CACHES = [45], NB = 36, NBC = 6, RIVER_ROW = 2, BRIDGES = [], CURNAME = '';
  var LAYOUT_NAMES = ['RIVER', 'GRID', 'PLAZA'];
  /** Wave count, tick of wave i and its unit count in the current layout (the layout is the one of the raid being played). */
  function nWaves() { return L.LAYOUTS[CURNAME].at.length; }
  function waveAt(i) { return L.LAYOUTS[CURNAME].at[i]; }
  /** Ticks per evidence of the burn clock. Derived per layout so that with no upgrades the burn lands SCRUB_LAND x the average wave gap after the last wave's tick; L.SCRUB_N > 0 overrides it (tests). */
  function scrubNOf(name) { var at = L.LAYOUTS[name].at, last = at[at.length - 1], gap = at.length > 1 ? (last - at[0]) / (at.length - 1) : 0; return (last + L.SCRUB_LAND * gap) / L.EVIDENCE; }
  function scrubN() { return L.SCRUB_N > 0 ? L.SCRUB_N : scrubNOf(CURNAME); }
  var UT = { PATROL: { rate: 'RATE', breach: 1, scout: false, blurb: 'plain walker' }, SCOUT: { rate: 'RATE', breach: 1, scout: true, blurb: 'sees hidden barricades' },
    BREACHER: { rate: 'RATE', breach: 'BREACH_MULT', scout: false, blurb: 'breaks barricades 3x faster' } };
  var SQUAD_TYPES = ['PATROL', 'SCOUT', 'BREACHER'];
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' }, TYPE_LETTERS = ['A', 'D', 'H', 'S'];
  // an installation's class fixes its type letter: the counter cycle on the corp units then reads GUNNER x2 on HEAL units, SAPPER on ATTACK, HACKER on DEFEND, FIXER on STATUS (each x0.5 on the unit type that beats it)
  var CLASS_TYPE = { GUNNER: 'A', SAPPER: 'D', HACKER: 'S', FIXER: 'H' }, TYPE_CLASS = { A: 'GUNNER', D: 'SAPPER', S: 'HACKER', H: 'FIXER' };
  var BASEFAM = { GUNNER: 'PIN', SAPPER: 'WALL', HACKER: 'JACK', FIXER: 'MEND' }, BASE_BLURB = { GUNNER: 'PIN: stops the most advanced unit on its streets for a few ticks, then cools down', SAPPER: 'WALL: raises one barricade on a street you aim it at; units stop until they break it', HACKER: 'JACK: jams one unit for a long stop; aim its spoof at a street round it and every unit that reaches that street\'s junction takes it', FIXER: 'MEND: slows units on its streets a little, scrubs evidence while no unit is in its zone, and repairs barricades nobody is breaking' };
  var BEATS = { D: 'A', A: 'H', H: 'S', S: 'D' }; // the counter cycle DEFEND > ATTACK > HEAL > STATUS > DEFEND: the key's wedges beat the value's units
  /** Multiplier of a wedge of type wt on a unit of corp type ut: x2 if wt beats ut, x0.5 if ut beats wt, else 1 (units without a type: 1). */
  function counter(wt, ut) { if (!ut || !wt) return 1; return BEATS[wt] === ut ? L.COUNTER_X : BEATS[ut] === wt ? L.COUNTER_HALF : 1; }
  function tk(x) { return Math.max(1, Math.round(x)); }
  /** A stat table read at a (fractional) strength: linear between entries; past the end it continues the last step (sat = true: it stays at the last value). */
  function tv(a, x, sat) { x = Math.max(0, x); var n = a.length - 1, i = Math.floor(x); if (x >= n) return sat ? a[n] : a[n] + (a[n] - a[n - 1]) * (x - n); return a[i] + (a[i + 1] - a[i]) * (x - i); }
  function r2(v) { return Math.round(v * 100) / 100; }
  /** The effective strength of a same-family stack on one class: the average strength of its picks times STACK_CURVE for the number of picks (x1, x2.5, x4.5). */
  function effStr(sum, n) { return Math.min(L.STR_MAX, r2(sum / n * L.STACK_CURVE[Math.min(n, L.STACK_CURVE.length) - 1])); }
  function scaleSlow(m, f) { return Math.min(1, Math.max(0.05, 1 - (1 - m) * f)); }
  /** The corp type of squad i's k-th unit (seeded by deal only: the briefing and the raid agree). One dominant type per deal fills DOM_SHARE of the units. */
  function dominant(seed) { return TYPE_LETTERS[Math.floor(hrand(seed, 900, 0, 0) * 4)]; }
  function unitCt(seed, i, k) { var d = dominant(seed); if (hrand(seed, 910 + i, k, 1) < L.DOM_SHARE) return d; var o = TYPE_LETTERS.filter(function (x) { return x !== d; }); return o[Math.floor(hrand(seed, 910 + i, k, 2) * 3)]; }
  /** The unit type of squad i's k-th unit: a steady cycle over PATROL, SCOUT, BREACHER. */
  function squadType(i, k) { return SQUAD_TYPES[(i * 2 + k) % SQUAD_TYPES.length]; }
  /** The will of a corp unit of this type in this raid: the type's base, times the layout's and the commander's will multiplier (levers), rounded to a whole number. */
  function unitWill(s, type, wave) { var lay = L.LAYOUTS[s.layout || CURNAME], w = lay.will[Math.min(wave || 0, lay.will.length - 1)]; return Math.max(1, Math.round(L.WILL_UNIT[type] * w * (L.CMD_WILL[s.cmd] || 1))); }
  /** The speed multiplier of squad i's units (the corp power curve). */
  function speedOf(i) { var sp = L.LAYOUTS[CURNAME].speed; return sp[Math.min(i, sp.length - 1)]; }
  function uRate(u) { return utRate(u.type) * (u.sp || 1); }
  function squadSize(i) { return L.LAYOUTS[CURNAME].n[Math.min(i, L.LAYOUTS[CURNAME].n.length - 1)]; }
  function squadTypes(i) { var o = []; for (var k = 0; k < squadSize(i); k++) o.push(squadType(i, k)); return o; }
  /** The corp briefing (known before the raid): per squad the corp types coming. No routes, no entries. */
  function briefing(seed) {
    var out = { squads: [] }, i, k; for (i = 0; i < nWaves(); i++) { var ts = []; for (k = 0; k < squadSize(i); k++) ts.push(unitCt(seed, i, k)); var cn = {}; TYPE_LETTERS.forEach(function (x) { cn[x] = ts.filter(function (y) { return y === x; }).length; }); out.squads.push({ squad: i + 1, types: ts, counts: cn }); }
    return out;
  }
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
    REWIRE: { cls: 'FIXER', blurb: 'allies whose zone shares a street with it re-arm their cooldowns faster' },
    // burn families (round 4): each speeds the burn clock, tied to its class's job (FIXER also has DRAIN above)
    SMOKE: { cls: 'GUNNER', blurb: 'burn: evidence burns faster for every unit this class has pinned on its streets' },
    THERMITE: { cls: 'SAPPER', blurb: 'burn: evidence burns faster for every barricade of this class that stands' },
    WIPE: { cls: 'HACKER', blurb: 'burn: evidence burns faster for every unit this class has jammed on its streets' },
    SCORCH: { cls: 'FIXER', blurb: 'burn: the quiet-street scrub of this class is stronger' }
  };
  var BURN_FAMS = ['SMOKE', 'THERMITE', 'WIPE', 'SCORCH', 'DRAIN'];
  var FAMILY_ORDER = ['FOLLOW-UP', 'HOT', 'AIM', 'VIRUS', 'DELAY', 'BLAST', 'MARK', 'JAM', 'HAYWIRE', 'REFLECT', 'DRAIN', 'REWIRE', 'SMOKE', 'THERMITE', 'WIPE', 'SCORCH'];
  // ---- cards (cards.json, plays_as any, common / uncommon / rare of the 12 raid families): id:FAMILY:RARITY ----
  var CARD_SRC = 'ALL:BLAST:U VIRUS:VIRUS:C JAM:JAM:C MARK:MARK:C WEAKENED:JAM:C TOXIN:DRAIN:C EXPOSED:MARK:C EXPLOIT:MARK:C SIDEEFFECT:MARK:R CORRODE:VIRUS:C THORNS:REFLECT:C DELAY:DELAY:C REFLECT:REFLECT:C CASCADE:FOLLOW-UP:C BOMB:DELAY:C FOLLOWUP:FOLLOW-UP:C COUNTER:REFLECT:C PAYLOAD:VIRUS:U DETONATE:DELAY:U FORTIFY:REFLECT:C INCUBATE:VIRUS:R CARRIER:VIRUS:R DEADLINE:DELAY:R BULWARK:REFLECT:R BREACH:FOLLOW-UP:R SPOILS:FOLLOW-UP:R HOT:HOT:C SALVO:HOT:U FIRENOW:HOT:C BELT:HOT:R MOMENTUM:FOLLOW-UP:R BLAST:BLAST:C FIRESTORM:BLAST:U WIDEBAND:BLAST:R KILLLIST:MARK:R PAINT:MARK:C EXECUTE:MARK:U BLACKOUT:JAM:C SCRAMBLE:JAM:C SHORTCIRCUIT:JAM:R AIM:AIM:C NUDGE:AIM:C LOCKON:AIM:C FOCUS:AIM:R ANCHOR:AIM:U HAYWIRE:HAYWIRE:C PUPPET:HAYWIRE:U FEEDBACK:HAYWIRE:R DRAIN:DRAIN:C TRIAGE:DRAIN:C LIFELINE:DRAIN:R TURRET:REWIRE:C MEDIC:REWIRE:C WALLMODE:REWIRE:C SIGMODE:REWIRE:C SOLDER:REWIRE:R OVERDRAW:DRAIN:C RAMPAGE:FOLLOW-UP:U SMOKEBOMB:SMOKE:C FLARE:SMOKE:C WHITEOUT:SMOKE:U CURTAIN:SMOKE:R FUSE:THERMITE:C SLAG:THERMITE:C TORCH:THERMITE:U INFERNO:THERMITE:R FORMAT:WIPE:C PURGE:WIPE:C SHRED:WIPE:U ZEROFILL:WIPE:R KINDLE:SCORCH:C CINDER:SCORCH:C EMBER:SCORCH:U PYRE:SCORCH:R';
  var CARDS = {}, CARD_LIST = [];
  CARD_SRC.split(' ').forEach(function (t) { var p = t.split(':'), c = { id: p[0], fam: p[1], cls: FAMILIES[p[1]].cls, rar: p[2], str: L.STR[p[2]] }; CARDS[c.id] = c; CARD_LIST.push(c); });
  var STARTER = {
    GUNNER: ['FOLLOWUP', 'CASCADE', 'HOT', 'FIRENOW', 'AIM', 'NUDGE', 'SMOKEBOMB', 'FLARE'],
    SAPPER: ['VIRUS', 'CORRODE', 'DELAY', 'BOMB', 'BLAST', 'PAYLOAD', 'FUSE', 'SLAG'],
    HACKER: ['MARK', 'EXPOSED', 'JAM', 'WEAKENED', 'HAYWIRE', 'PAINT', 'FORMAT', 'PURGE'],
    FIXER: ['REFLECT', 'THORNS', 'DRAIN', 'TOXIN', 'TURRET', 'MEDIC', 'KINDLE', 'CINDER'],
};
  // one combo per class pair (key = the two classes in OP_ORDER order)
  var COMBOS = { KILLBOX: 'KILL BOX', CHAINPIN: 'CHAIN PIN', GHOST: 'GHOST WALL', REGROW: 'REGROW', COVER: 'COVER FIRE', FIREWALL: 'FIREWALL' };
  var COMBO_PAIRS = { KILLBOX: ['GUNNER', 'SAPPER'], CHAINPIN: ['GUNNER', 'HACKER'], GHOST: ['SAPPER', 'HACKER'], REGROW: ['SAPPER', 'FIXER'], COVER: ['GUNNER', 'FIXER'], FIREWALL: ['HACKER', 'FIXER'] };
  var COMBO_BLURB = { KILLBOX: 'units held at a barricade take triple suppression', CHAINPIN: 'a jammed unit is pinned for a long time the moment it is released', GHOST: 'every barricade is spoofed: the corp nav walks into it',
    REGROW: 'a broken barricade rebuilds once at full size', COVER: 'gunfire is twice as strong (pins last longer, slows bite harder)', FIREWALL: 'corp hacks and EMP are blocked this round' };
  // a combo is built when one type owns the first signature family and one owns the second, on installations that share a street (one signature family per pair per class)
  var COMBO_SIG = { KILLBOX: ['FOLLOW-UP', 'BLAST'], CHAINPIN: ['AIM', 'JAM'], COVER: ['HOT', 'DRAIN'], GHOST: ['DELAY', 'MARK'], REGROW: ['VIRUS', 'REFLECT'], FIREWALL: ['HAYWIRE', 'REWIRE'] };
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
    R = def.R; NBC = R - 1; NB = NBC * NBC; RIVER_ROW = def.gen ? def.gen.riverRow : -1;
    SEGS.length = 0; ALLEYS.length = 0; ADJ.length = 0; BLOCKSEGS.length = 0; for (k in SEGBY) delete SEGBY[k]; for (k in SEGBLOCKS) delete SEGBLOCKS[k];
    for (r = 0; r < R; r++) for (c = 0; c < R; c++) ADJ[nid(r, c)] = [];
    (def.gen ? genDistrict(def.gen) : plazaDistrict(def.plaza, def.R)).split(' ').forEach(function (tok) {
      var id = tok.split(':')[0], len = +tok.split(':')[1], m = /^([hvx])(\d+)_(\d+)$/.exec(id), p1 = +m[2], p2 = +m[3];
      if (m[1] === 'h') addSeg(id, nid(p1, p2), nid(p1, p2 + 1), len); else if (m[1] === 'v') addSeg(id, nid(p1, p2), nid(p1 + 1, p2), len); else addSeg(id, p1, p2, len);
    });
    BRIDGES.length = 0; if (def.gen && def.gen.riverRow >= 0) def.gen.bridgeCols.forEach(function (bc) { BRIDGES.push('v' + def.gen.riverRow + '_' + bc); });
    SEGS.forEach(function (sg) { SEGBLOCKS[sg.id] = []; });
    for (r = 0; r < R - 1; r++) for (c = 0; c < R - 1; c++) { var bi = r * NBC + c, ss = ['h' + r + '_' + c, 'h' + (r + 1) + '_' + c, 'v' + r + '_' + c, 'v' + r + '_' + (c + 1)].filter(function (x) { return !!SEGBY[x]; }); BLOCKSEGS[bi] = ss; ss.forEach(function (x) { SEGBLOCKS[x].push(bi); }); }
    ALLEYS.forEach(function (id) { var al = SEGBY[id], ra = Math.floor(al.a / R), ca = al.a % R, rb = Math.floor(al.b / R), cb = al.b % R, bi = Math.min(ra, rb) * NBC + Math.min(ca, cb); BLOCKSEGS[bi].push(id); SEGBLOCKS[id].push(bi); });
    FRONTS.length = 0; ENTRIES.length = 0; def.fronts.forEach(function (f) { FRONTS.push(f.slice()); f.forEach(function (e) { ENTRIES.push(e); }); });
    CACHES.length = 0; def.caches.forEach(function (x) { CACHES.push(x); }); SITE = CACHES[0];
  }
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
  // ---- the three map layouts: RIVER (the mock O map, 5 waves), GRID (downtown blocks, no river, 4 waves), PLAZA (a ring road round a square, 3 waves) ----
  var LAYOUT_DEFS = {
    RIVER: { R: 7, gen: { R: 7, seed: 2, riverRow: 2, bridgeCols: [2, 5], alleys: 3, drops: 6 }, fronts: [[0, 1, 2, 3, 4, 5, 6, 7, 13]], caches: [45], title: 'RIVER', blurb: 'a river with two bridges, five waves' },
    GRID: { R: 7, gen: { R: 7, seed: 5, riverRow: -1, bridgeCols: [], alleys: 4, drops: 9 }, fronts: [[0, 1, 2, 3, 4, 5, 6, 7, 13]], caches: [45], title: 'GRID', blurb: 'downtown blocks, no river, four waves' },
    PLAZA: { R: 6, plaza: { seed: 3, lo: 2, hi: 3 }, fronts: [[0, 1, 2, 3, 4, 5, 6, 11]], caches: [33], title: 'PLAZA', blurb: 'a ring road round a square, three waves' }
  };
  /** The PLAZA district: the full lattice with the square in the middle left open (no street touches the interior nodes), so the streets form a ring round it. */
  function plazaDistrict(g, Rn) {
    var toks = [], r, c, inside = function (n) { var rr = Math.floor(n / Rn), cc = n % Rn; return rr >= g.lo && rr <= g.hi && cc >= g.lo && cc <= g.hi; };
    function add(id, a, b) { if (inside(a) || inside(b)) return; toks.push(id + ':' + (6 + 2 * Math.floor(hrand(g.seed, 41, hashId(id), 0) * 4))); }
    for (r = 0; r < Rn; r++) for (c = 0; c < Rn - 1; c++) add('h' + r + '_' + c, r * Rn + c, r * Rn + c + 1);
    for (r = 0; r < Rn - 1; r++) for (c = 0; c < Rn; c++) add('v' + r + '_' + c, r * Rn + c, (r + 1) * Rn + c);
    return toks.join(' ');
  }
  var DEF = LAYOUT_DEFS.RIVER;
  var OPR = ['GUNNER', 'SAPPER', 'HACKER', 'FIXER'];
  var OPS = { GUNNER: { cls: 'GUNNER', tag: 'G' }, SAPPER: { cls: 'SAPPER', tag: 'S' }, HACKER: { cls: 'HACKER', tag: 'H' }, FIXER: { cls: 'FIXER', tag: 'F' } };
  FAMILIES.AIM.blurb = 'suppress the chosen unit type (the closest one) within 2 streets of the zone';
  var WIN_KINDS = { burn: 'BURN' };
  /** Make layout `name` the current one (graph, entries, site, wave table). A no-op when it already is. */
  function useLayout(name) { if (!LAYOUT_DEFS[name]) name = 'RIVER'; if (CURNAME === name) return; CURNAME = name; buildGraph(LAYOUT_DEFS[name]); }
  useLayout('RIVER');
  var NOS = { ban: null, blocks: {}, cmd: null }; // an empty board: unhindered routes ignore every barricade and every stop
  /** Ticks a unit of the squad speed sp needs from a node to the site when nothing stops it. */
  function unhTicks(from, sp) { var p = route(NOS, from, 'PATROL', CACHES[0]); return p ? routeTicks(NOS, p, 'PATROL', sp) : 9999; }
  /** The first tick at which a unit may reach the site (FIRST_ARRIVAL_MIN: not before the second pause). */
  function arrMinTick() { return waveAt(Math.min(L.FIRST_ARRIVAL_MIN, nWaves()) - 1); }
  /** Is squad i (0-based) the last one: the FINAL PUSH, from the near entries? */
  function isFinalPush(i) { return nWaves() > 1 && i === nWaves() - 1; }
  var POOLC = {};
  /** The nodes squad i may enter at. The last squad (FINAL PUSH): the NEAR_POOL nodes whose unhindered arrival tick is nearest the no-upgrade burn finish (+ FINAL_SLACK), so it meets the burn. An earlier squad: the entry pool nodes it needs more ticks from than the second pause allows (FIRST_ARRIVAL_MIN); the farthest ones if too few. */
  function entryPool(i) {
    var key = [CURNAME, i, scrubN(), L.FIRST_ARRIVAL_MIN, L.FINAL_SLACK, L.LAYOUTS[CURNAME].slack, L.NEAR_POOL, L.LAYOUTS[CURNAME].speed.join(), L.LAYOUTS[CURNAME].at.join()].join('|'), c = POOLC[key]; if (c) return c;
    var sp = speedOf(i), out, num = function (a, b) { return a - b; };
    if (isFinalPush(i)) { var target = Math.ceil(scrubN() * L.EVIDENCE - 1e-9) - waveAt(i) + L.FINAL_SLACK + (L.LAYOUTS[CURNAME].slack || 0), cand = [], nd; for (nd = 0; nd < R * R; nd++) { if (nd === CACHES[0] || !ADJ[nd].length) continue; cand.push({ n: nd, d: Math.abs(unhTicks(nd, sp) - target) }); }
      cand.sort(function (a, b) { return a.d - b.d || a.n - b.n; }); out = cand.slice(0, L.NEAR_POOL).map(function (x) { return x.n; }).sort(num); }
    else { var need = Math.max(0, arrMinTick() + 1 - waveAt(i)); out = FRONTS[0].filter(function (e) { return unhTicks(e, sp) >= need; }); if (out.length < L.ENTRIES_PER) out = FRONTS[0].slice().sort(function (a, b) { return unhTicks(b, sp) - unhTicks(a, sp) || a - b; }).slice(0, Math.max(L.ENTRIES_PER, 4)).sort(num); }
    POOLC[key] = out; return out;
  }
  /** The corp entries of squad i (0-based): ENTRIES_PER nodes of that squad's pool, seeded by the deal, never the same pair twice in a row. Known one pause ahead (the page shows the next ones). */
  function entriesAt(seed, i) {
    if (i < 0 || i >= nWaves()) return [];
    var prev = i > 0 ? entriesAt(seed, i - 1).join() : '', salt, out, base = entryPool(i);
    for (salt = 0; salt < 30; salt++) { var pool = base.slice(); out = []; for (var k = 0; k < L.ENTRIES_PER && pool.length; k++) out.push(pool.splice(Math.floor(hrand(seed, 300 + i, k + 10 * salt, 5) * pool.length), 1)[0]); out.sort(function (a, b) { return a - b; }); if (out.join() !== prev) break; }
    return out;
  }
  var BASE_L = JSON.parse(JSON.stringify(L));

  // ---- the corp commander (one per raid, a fixed stated behavior, never reads the build), the bonus rooftops ----
  var COMMANDERS = ['LOCKDOWN', 'DECOY', 'OVERWATCH', 'SIEGE'];
  var CMD_INFO = {
    LOCKDOWN: { sticker: 'padlock', rule: 'Each pause one installation class is switched off for the next wave (a different class each pause).' },
    DECOY: { sticker: 'mask', rule: 'Each pause one extra squad route is drawn that is false: nobody walks it. It is crossed out once the wave spawns.' },
    OVERWATCH: { sticker: 'rotor', rule: 'A helicopter watches a 2x2-block square; corp units inside take half the will drain. It moves to a new spot each pause.' },
    SIEGE: { sticker: 'ram', rule: 'Corp units break barricades twice as fast.' }
  };
  var BONUS_INFO = { AMP: { sticker: 'amp', blurb: 'AMP: the installation on this rooftop drains' }, OVERCLOCK: { sticker: 'bolt', blurb: 'OVERCLOCK: the installation on this rooftop acts faster (its cooldowns are shorter)' } };
  function commanderOf(seed) { return COMMANDERS[Math.floor(hrand(seed, 1200, 0, 0) * COMMANDERS.length)]; }
  /** The class LOCKDOWN switches off during pause p (0-based): a seeded rotation, never the same class twice in a row. */
  function lockClassAt(seed, p) { var a = OPR.slice(), i; for (i = 3; i > 0; i--) { var j = Math.floor(hrand(seed, 1210, i, 3) * (i + 1)), x = a[i]; a[i] = a[j]; a[j] = x; } return a[((p % 4) + 4) % 4]; }
  /** The OVERWATCH square at pause p: the top-left block {r, c} of an OW_SIZE x OW_SIZE block square, seeded, a new spot each pause. */
  function owSpotAt(seed, p) {
    var span = NBC - L.OW_SIZE + 1, prev = p > 0 ? owSpotAt(seed, p - 1) : null, salt, o = { r: 0, c: 0 };
    for (salt = 0; salt < 30; salt++) { o = { r: Math.floor(hrand(seed, 1220 + p, salt, 6) * span), c: Math.floor(hrand(seed, 1220 + p, salt, 7) * span) }; if (!prev || o.r !== prev.r || o.c !== prev.c) break; }
    return o;
  }
  /** Is the unit inside the OVERWATCH square (its position in node units against the square)? */
  function inOverwatch(s, u) {
    if (!s.ow) return false; var a = nrc(u.node), pos = { r: a.r, c: a.c };
    if (u.seg !== null && u.to !== null) { var b = nrc(u.to), t = Math.min(1, u.prog / segLen(s, u.seg)); pos.r = a.r + (b.r - a.r) * t; pos.c = a.c + (b.c - a.c) * t; }
    return pos.r >= s.ow.r && pos.r <= s.ow.r + L.OW_SIZE && pos.c >= s.ow.c && pos.c <= s.ow.c + L.OW_SIZE;
  }
  function validBlock(b) { return b >= 0 && b < NB && BLOCKSEGS[b].length > 0; }
  /** The bonus rooftops of a deal: BONUS_N[0]..BONUS_N[1] seeded blocks that have streets, kinds AMP, OVERCLOCK, then seeded. Returns {block: kind}. */
  function bonusRooftops(seed) {
    var ok = [], b, out = {}; for (b = 0; b < NB; b++) if (validBlock(b)) ok.push(b);
    var n = L.BONUS_N[0] + Math.floor(hrand(seed, 1300, 1, 1) * (L.BONUS_N[1] - L.BONUS_N[0] + 1)), k;
    for (k = 0; k < n && ok.length; k++) { var i = Math.floor(hrand(seed, 1301, k, 2) * ok.length), kind = k === 0 ? 'AMP' : k === 1 ? 'OVERCLOCK' : (hrand(seed, 1302, k, 3) < 0.5 ? 'AMP' : 'OVERCLOCK'); out[ok.splice(i, 1)[0]] = kind; }
    return out;
  }
  /** The decoy route of wave w (0-based): a false entry of the pool that is none of the wave's true entries. Seeded. */
  function decoyEntryAt(seed, w) { var tr = entriesAt(seed, w), pool = entryPool(w).filter(function (e) { return tr.indexOf(e) < 0; }); if (!pool.length) pool = FRONTS[0].filter(function (e) { return tr.indexOf(e) < 0; }); return pool[Math.floor(hrand(seed, 1400 + w, 0, 8) * pool.length)]; }
  function curPause(s) { return s.phase === 'setup' ? 0 : Math.max(0, s.squadNext - 1); }
  function ensure(s) { if (s && s.layout) useLayout(s.layout); }
  function breachOf(s, t) { return utBreach(t) * (s.cmd === 'SIEGE' ? L.SIEGE_X : 1); }

  // ---- installations, upgrades and combos ----
  var RANK = { C: 1, U: 2, R: 3 };
  function instIds(levels) { var o = []; OPR.forEach(function (c) { for (var i = 1; i <= levels[c]; i++) o.push(OPS[c].tag + i); }); return o; }
  function totalLevels(levels) { var n = 0; OPR.forEach(function (o) { n += levels[o]; }); return n; }
  /** A full deck (DECK_MAX cards) per operative: its starter plus the highest-rarity class cards it lacks (ties by id). For the power table. */
  function fullDecks() { var o = {}; OPR.forEach(function (k) { var d = STARTER[k].slice(), pool = CARD_LIST.filter(function (c) { return c.cls === OPS[k].cls && d.indexOf(c.id) < 0; }).sort(function (a, b) { return RANK[b.rar] - RANK[a.rar] || (a.id < b.id ? -1 : 1); }); while (d.length < L.DECK_MAX && pool.length) d.push(pool.shift().id); o[k] = d; }); return o; }
  function starterDecks() { var o = {}; OPR.forEach(function (k) { o[k] = STARTER[k].slice(); }); return o; }
  /** The operative seated on installation type t this pause (an offer from it goes to t). */
  function ringOfType(s, t) { for (var i = 0; i < OPR.length; i++) if (s.rt[OPR[i]] === t) return OPR[i]; return null; }
  /** The effective upgrades of every type, rebuilt from the picks: one per family, its strength the sum of the stacked picks up to STR_MAX (card and rarity: the best pick). */
  function rebuild(s) {
    TYPE_LETTERS.forEach(function (t) {
      var by = {};
      s.owned[t].forEach(function (p) { var e = by[p.fam]; if (!e) e = by[p.fam] = { cls: p.cls, n: 0, sum: 0, best: p }; e.n++; e.sum += p.str; if (RANK[p.rar] >= RANK[e.best.rar]) e.best = p; });
      s.stack[t] = FAMILY_ORDER.filter(function (f) { return !!by[f]; }).map(function (f) {
        var e = by[f], key = t + f; if (!s.wuidOf[key]) s.wuidOf[key] = ++s.wuid;
        return { card: e.best.card, fam: f, cls: e.cls, rar: e.best.rar, str: effStr(e.sum, e.n), n: e.n, opn: e.best.opn, slot: 0, uid: s.wuidOf[key], type: t };
      });
    });
  }
  function hasFam(s, t, fam) { return s.stack[t].some(function (w) { return w.fam === fam; }); }
  function famCount(s, t, fam) { return s.owned[t].filter(function (p) { return p.fam === fam; }).length; }
  function placed(s) { return s.insts.filter(function (i) { return s.ops[i] !== null; }); }
  function mine(s, op) { var b = s.ops[op]; return b === null || b === undefined ? [] : BLOCKSEGS[b]; }
  function zoneOf(b) { return BLOCKSEGS[b] || []; }
  function shared(s, a, b) { var za = mine(s, a), zb = mine(s, b); return za.filter(function (x) { return zb.indexOf(x) >= 0; }); }
  function acts(s, op) { return s.ops[op] !== null && s.ops[op] !== undefined && !s.off[op]; }
  function clsOf(s, op) { return s.landed[op] ? s.landed[op].cls : null; }
  /** An installation is shielded from a LOCKDOWN while the FIREWALL combo is built (HAYWIRE and REWIRE on touching types). */
  function shielded(s, i) { return !!s.jack.FIREWALL; }
  /** The streets where combo `kind` is built: an installation whose type owns signature family 1 and an installation whose type owns family 2 (the same one if its type owns both) cover them. actingOnly: both must be working now (not offline). */
  function comboStreets(s, kind, actingOnly) {
    var g = COMBO_SIG[kind], out = [];
    s.insts.forEach(function (i) {
      if (s.ops[i] === null || (actingOnly && !acts(s, i)) || !hasFam(s, s.itype[i], g[0])) return;
      s.insts.forEach(function (j) {
        if (s.ops[j] === null || (actingOnly && !acts(s, j)) || !hasFam(s, s.itype[j], g[1])) return;
        (i === j ? mine(s, i) : shared(s, i, j)).forEach(function (x) { if (out.indexOf(x) < 0) out.push(x); });
      });
    });
    return out.sort();
  }
  var MEMO = typeof WeakMap !== 'undefined' ? new WeakMap() : null;
  /** The combos that work right now: {KILLBOX: [streets], ...} (memoized per tick and per build change). */
  function liveCombos(s) {
    var key = s.tick + '/' + s.ver + '/' + s.phase, m = MEMO && MEMO.get(s); if (m && m.key === key) return m.v;
    var o = {}; if (!s.noCombos) Object.keys(COMBO_PAIRS).forEach(function (k) { var sg = comboStreets(s, k, true); if (sg.length) o[k] = sg; }); if (MEMO) MEMO.set(s, { key: key, v: o }); return o;
  }
  /** Recompute what each installation carries (its type's best upgrade), the structural combos (the FIREWALL shield) and what the commander does this pause: LOCKDOWN takes a class offline, OVERWATCH places its square. */
  function refresh(s) {
    ensure(s); s.ver = (s.ver || 0) + 1; rebuild(s); s.landed = {}; s.off = {}; s.lock = null; s.ow = null;
    s.insts.forEach(function (i) { if (s.ops[i] === null) return; var st = s.stack[s.itype[i]]; s.landed[i] = st.length ? st[st.length - 1] : null; });
    s.jack = {}; if (!s.noCombos) Object.keys(COMBO_PAIRS).forEach(function (k) { if (comboStreets(s, k, false).length) s.jack[k] = 1; });
    var p = curPause(s);
    if (s.cmd === 'LOCKDOWN' && p >= L.LOCK_FIRST) { s.lock = lockClassAt(s.spinSeed, p); s.insts.forEach(function (i) { if (s.ops[i] !== null && s.cls[i] === s.lock && !shielded(s, i)) s.off[i] = 1; }); }
    if (s.cmd === 'OVERWATCH') s.ow = owSpotAt(s.spinSeed, p);
    if (s.phase === 'setup' || s.phase === 'plan') plantWalls(s);
  }
  /** The placed installations in the densest 2x2 group of rooftops (ties: the first by block index); the corp EMP knocks them out. */
  function densest2x2(s) {
    var best = [], r, c; for (r = 0; r < NBC - 1; r++) for (c = 0; c < NBC - 1; c++) { var bl = [r * NBC + c, r * NBC + c + 1, (r + 1) * NBC + c, (r + 1) * NBC + c + 1], m = s.insts.filter(function (i) { return s.ops[i] !== null && bl.indexOf(s.ops[i]) >= 0; }); if (m.length > best.length) best = m; }
    return best;
  }
  /** The combos that work now, for the page: [{kind, name, fams, segs}]. */
  function combosLive(s) { var l = liveCombos(s); return Object.keys(COMBO_PAIRS).filter(function (k) { return l[k]; }).map(function (k) { return { kind: k, name: COMBOS[k], fams: COMBO_SIG[k], segs: l[k] }; }); }
  /** One combo for the build panel: state live (works now), apart (both families owned but the installations do not touch or are offline), one (one family owned, `need` is the other), none. */
  function comboStatus(s, kind) {
    var g = COMBO_SIG[kind], has = [0, 1].map(function (k) { return TYPE_LETTERS.filter(function (t) { return hasFam(s, t, g[k]) && s.insts.some(function (i) { return s.itype[i] === t && s.ops[i] !== null; }); }); });
    var segs = liveCombos(s)[kind] || [], st = segs.length ? 'live' : has[0].length && has[1].length ? 'apart' : has[0].length || has[1].length ? 'one' : 'none';
    return { kind: kind, name: COMBOS[kind], fams: g, state: st, need: st === 'one' ? (has[0].length ? g[1] : g[0]) : null, segs: segs, types: has };
  }
  function comboOn(s, kind, seg) { var l = liveCombos(s)[kind]; return !!l && l.indexOf(seg) >= 0; }
  function comboFire(s, kind, seg, key, text) {
    s.comboAt[seg] = { name: COMBOS[kind], tick: s.tick };
    if (!s.comboSeen[key]) { s.comboSeen[key] = 1; log(s, 'combo', 'COMBO ' + COMBOS[kind] + ': ' + text); s.comboFired[kind] = (s.comboFired[kind] || 0) + 1; COMBO_PAIRS[kind].forEach(function (o) { s.segRec[o].combos.push(COMBOS[kind]); }); }
  }
  function credit(s, key, n) { if (n <= 0) return; var o = s.curW ? s.curW.opn : (s.cls[key] || key); if (s.segRec[o]) s.segRec[o].stall += n; }
  function label(s, op) { return op + ' (' + s.cls[op] + ')'; }

  // ---- barricades and routes ----
  function blockMax(s, seg) { var b = s.blocks[seg]; return b ? b.max : 0; }
  function blockRem(s, seg) { var b = s.blocks[seg]; return b ? Math.max(0, Math.ceil(b.max - b.dmg)) : 0; }
  function ghosted(s, seg) { return !!s.blocks[seg] && comboOn(s, 'GHOST', seg); }
  function navRem(s, seg, type) { var b = s.blocks[seg]; if (!b || ghosted(s, seg) || (b.hidden && !UT[type].scout)) return 0; return blockRem(s, seg); }
  function segLen(s, seg) { return SEGBY[seg].len; }
  function utRate(t) { return L[UT[t].rate]; }
  function utBreach(t) { var b = UT[t].breach; return typeof b === 'string' ? L[b] : b; }
  function edgeCost(s, seg, type) { return (s.ban === seg ? 100000 : 0) + segLen(s, seg) + Math.ceil(navRem(s, seg, type) / breachOf(s, type)) * L.RATE * L.NAV_WALL; }
  /** The corp's shortest route (array of nodes) from a node to a goal, or null. */
  function route(s, from, type, tg) {
    var goal = tg === undefined || tg === null ? CACHES[0] : tg, dist = [], prev = [], done = [], i;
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
  function routeTicks(s, p, type, sp) { var t = 0; for (var i = 0; i + 1 < p.length; i++) { var sg = segBetween(p[i], p[i + 1]); t += Math.ceil(segLen(s, sg) / (utRate(type) * (sp || 1))) + Math.ceil(blockRem(s, sg) / breachOf(s, type)); } return t; }
  /** The route with one street banned for this call (a unit that was just spoofed does not walk straight back). */
  function routeBan(s, from, type, tg, ban) { var keep = s.ban; s.ban = ban || null; var p = route(s, from, type, tg); s.ban = keep; return p; }

  // ---- state ----
  /** Setup phase: place the installations (N = sum of operative levels). opts (tests): {levels: {GUNNER: 2, ...}}. */
  function newRaid(seed, decks, opts) {
    opts = opts || {}; var lay = opts.layout || LAYOUT_NAMES[Math.floor(hrand(seed, 1100, 0, 0) * LAYOUT_NAMES.length)]; useLayout(lay); var levels = {}; OPR.forEach(function (k) { levels[k] = opts.levels && opts.levels[k] !== undefined ? opts.levels[k] : L.LEVEL0; });
    var n = totalLevels(levels), ids = instIds(levels), s = { seed: seed, spinSeed: seed, rng: (seed * 2654435761) >>> 0, tick: 0, phase: 'setup', squadNext: 0, units: [], nextUid: 1, blocks: {}, broken: {},
      levels: levels, n: n, insts: ids, ops: {}, itype: {}, decks: decks ? JSON.parse(JSON.stringify(decks)) : starterDecks(), landed: {}, off: {}, cd: {}, once: {},
      rt: {}, offers: [], decided: false, pickedId: null, rerolls: 0, cls: {}, wallTarget: {}, spoofAim: {}, burnSeg: {}, noted: {}, ban: null, owned: { A: [], D: [], H: [], S: [] }, wuidOf: {}, puid: 0, ver: 0, visited: {}, converted: 0, spins: [], layout: lay, noPicks: !!opts.noPicks, noCombos: !!opts.noCombos, cmd: opts.commander || commanderOf(seed), bonus: null, lock: null, ow: null, will: 0, willMax: 0, hits: [], rep: freshRep(), segRep: freshRep(), slowSrc: {}, snaps: [], arrival: null, arriver: null, scrubBonus: 0, cacheArr: {}, slow: {}, fired: [], firedLog: [], acts: [],
      comboAt: {}, comboSeen: {}, comboFired: {}, removed: [], result: null, log: [], segRec: null, recaps: [], stallTotal: 0, stack: { A: [], D: [], H: [], S: [] }, roundT0: 0, wuid: 0, jack: {}, jackFired: {}, curW: null, entries: [] };
    OPR.forEach(function (c) { ids.filter(function (i) { return i.charAt(0) === OPS[c].tag; }).forEach(function (i) { s.cls[i] = c; s.itype[i] = CLASS_TYPE[c]; s.ops[i] = null; s.cd[i] = {}; }); });
    s.bonus = opts.bonus ? (Array.isArray(opts.bonus) ? opts.bonus.reduce(function (a, x) { a[x.block] = x.kind; return a; }, {}) : opts.bonus) : bonusRooftops(seed);
    s.willMax = 0; for (var qi = 0; qi < nWaves(); qi++) squadTypes(qi).forEach(function (t) { s.willMax += unitWill(s, t, qi); }); s.will = s.willMax;
    s.segRec = freshRec(); log(s, 'setup', 'SETUP (' + lay + ', ' + nWaves() + ' waves, commander ' + s.cmd + '): place ' + n + ' installations on rooftops: ' + OPR.map(function (c) { return levels[c] + ' ' + c; }).join(', ') + ', move them as often as you like. Then Start.'); refresh(s);
    return s;
  }
  function freshRep() { var o = {}; OPR.forEach(function (k) { o[k] = { drain: 0, x2: 0, broken: 0, ticks: 0, bonus: 0, burn: 0 }; }); return o; }
  function freshRec() { var o = {}; OPR.forEach(function (k) { o[k] = { stall: 0, combos: [], dbl: {}, half: {} }; }); return o; }
  function closeSegment(s) { var rec = {}, bs = Object.keys(s.burnSeg).sort(), bt = 0; bs.forEach(function (k) { bt += s.burnSeg[k]; }); log(s, 'burn', 'BURN this wave (ticks ' + s.roundT0 + ' to ' + s.tick + '): clock +' + r2((s.tick - s.roundT0) / scrubN()) + (bs.length ? ', ' + bs.map(function (k) { return k + ' +' + r2(s.burnSeg[k]); }).join(', ') + ' (all but the clock +' + r2(bt) + ')' : ', no upgrade burn') + '; evidence burned so far ' + r2(burnProgress(s)) + ' of ' + evPer() + '.'); s.burnSeg = {}; OPR.forEach(function (k) { var sr = s.segRep[k]; rec[k] = { stall: Math.round(s.segRec[k].stall), combos: s.segRec[k].combos.slice(), dbl: Object.keys(s.segRec[k].dbl).length, half: Object.keys(s.segRec[k].half).length, drain: Math.round(sr.drain), x2: Math.round(sr.x2), broken: sr.broken, ticks: sr.ticks, bonus: Math.round(sr.bonus * 10) / 10, burn: Math.round(sr.burn * 100) / 100 }; }); s.recaps.push({ tick: s.tick, rec: rec }); s.segRec = freshRec(); s.segRep = freshRep(); }
  function spawnUnit(s, type, node, squad, ct, tg, front) { var u = { id: s.nextUid++, type: type, ct: ct || null, squad: squad, tg: tg === undefined ? CACHES[0] : tg, front: front || 0, entry: node, node: node, seg: null, to: null, prog: 0, stall: 0, stop: 0, jamStop: 0, pinned: false, atSite: false, out: 0, mark: 0, virus: null, hot: 0, hotSeg: null, hotTick: -1, spoofed: {}, will: unitWill(s, type, squad - 1), wmax: unitWill(s, type, squad - 1), sp: speedOf(squad - 1), noBack: null, broke: 0, spoofTick: -99, stopBy: null, lastCls: null, slowT: -1 }; s.units.push(u); return u; }
  function spawnSquad(s) {
    if (s.squadNext > 0) closeSegment(s);
    var i = s.squadNext++;
    s.entries = entriesAt(s.entryAlt && i > s.entryKnown ? s.seed + s.entryAlt : s.seed, i); squadTypes(i).forEach(function (t, k) { spawnUnit(s, t, s.entries[k % s.entries.length], i + 1, unitCt(s.seed, i, k), CACHES[0], 0); });
    s.snaps = []; s.phase = 'plan'; s.converted = 0;
    log(s, 'squad', 'PAUSE ' + (i + 1) + ': squad ' + (i + 1) + (isFinalPush(i) ? ' (the FINAL PUSH)' : '') + ' appears at the corp entries (' + squadTypes(i).map(function (t, k) { return t + '/' + TYPE_NAME[unitCt(s.seed, i, k)]; }).join(', ') + '). Four upgrade offers (one per class) are on the table: pick one (or use the one reroll), move installations as often as you like, then Run. Next pause the corp enters at ' + (entriesAt(s.seed, i + 1).join(' and ') || 'nowhere (last squad)') + '.');
    spin(s, i);
  }
  function clone(s) { var c = JSON.parse(JSON.stringify(s, function (k, v) { return (k === 'snaps' || k === 'firedLog') ? undefined : v; })); c.snaps = []; c.log = []; c.firedLog = []; return c; }
  function snap(s) { s.snaps.push(JSON.stringify(s, function (k, v) { return k === 'snaps' ? undefined : v; })); }
  /** Take back the last action of this pause (a pick, a skip, a reroll, a type change, a placement). The log and the spin record stay. */
  function undo(s) { if ((s.phase !== 'plan' && s.phase !== 'setup') || !s.snaps.length) return false; var keep = { log: s.log, spins: s.spins }, o = JSON.parse(s.snaps.pop()); for (var k in o) s[k] = o[k]; for (k in keep) s[k] = keep[k]; return true; }
  function liveUnits(s) { return s.units.filter(function (u) { return !u.atSite && !u.out && !u.broke; }); }
  /** The corp will meter: the remaining will of every unit still in the raid, plus the full will of the squads that have not entered yet. */
  function willMeter(s) { var n = 0, i; s.units.forEach(function (u) { if (!u.out && !u.broke) n += u.will; }); for (i = s.squadNext; i < nWaves(); i++) squadTypes(i).forEach(function (t) { n += unitWill(s, t, i); }); return n; }
  /** The class of installation that beats corp unit type ct (x2) and the class it resists (x0.5). */
  function beaterClass(ct) { for (var k in BEATS) if (BEATS[k] === ct) return TYPE_CLASS[k]; return null; }
  function resistClass(ct) { return TYPE_CLASS[BEATS[ct]]; }
  function bump(s, cls, key, n) { s.rep[cls][key] += n; s.segRep[cls][key] += n; }
  /** One stall tick of one source on a unit: drain its will (amount already carries the x2 / x0.5), record the hit for the page, break it at 0. */
  function drain(s, u, op, amount, c) {
    if (u.broke || u.out || amount <= 0) return; var cls = (op && s.cls[op]) || 'SAPPER', ev = null, k, ow = inOverwatch(s, u), bk = op && s.ops[op] !== undefined && s.ops[op] !== null ? s.bonus[s.ops[op]] : null, extra = 0;
    if (ow) amount *= L.OW_HALF; if (bk === 'AMP') { extra = amount * L.BONUS_AMP; amount += extra; }
    u.will = Math.max(0, u.will - amount); u.lastCls = cls; bump(s, cls, 'drain', amount); if (c > 1) bump(s, cls, 'x2', amount); if (extra) bump(s, cls, 'bonus', extra);
    for (k = 0; k < s.hits.length; k++) if (s.hits[k].op === op && s.hits[k].uid === u.id) ev = s.hits[k];
    if (ev) ev.drain += amount; else { s.hits.push({ tick: s.tick, op: op, cls: cls, uid: u.id, drain: amount, c: c, seg: u.seg, ow: ow, amp: bk === 'AMP' }); bump(s, cls, 'ticks', 1); }
    if (u.will <= 0) breakUnit(s, u);
  }
  /** At 0 will a unit breaks: it turns round on its street and walks back to where it came in (no kill). */
  function breakUnit(s, u) {
    u.broke = s.tick || 1; u.will = 0; u.stop = 0; u.pinned = false; u.jamStop = 0; s.brokeN = (s.brokeN || 0) + 1; bump(s, u.lastCls || 'SAPPER', 'broken', 1);
    if (u.seg !== null) { var t = u.node; u.node = u.to; u.to = t; u.prog = Math.max(0, segLen(s, u.seg) - u.prog); }
    log(s, 'break', 'BROKE: ' + u.type + ' #' + u.id + ' (' + TYPE_NAME[u.ct] + ' unit) has no will left and walks back out (' + (u.lastCls || '?') + ' broke it).');
  }
  /** A broken unit walks back to its entry along its route and leaves the map. */
  function retreat(s, u) {
    if (u.out || u.atSite) return;
    if (u.seg === null) { if (u.node === u.entry) { u.out = s.tick; return; } var p = route(s, u.node, u.type, u.entry); if (!p || p.length < 2) { u.out = s.tick; return; } u.seg = segBetween(u.node, p[1]); u.to = p[1]; u.prog = 0; }
    u.prog = Math.min(segLen(s, u.seg), u.prog + uRate(u));
    if (u.prog >= segLen(s, u.seg)) { u.node = u.to; u.seg = null; u.to = null; if (u.node === u.entry) u.out = s.tick; }
  }
  /** What a unit shows on its token: a status and a countdown (broken, jammed, pinned, walled, slowed, spoofed), or null. */
  function unitStatus(s, u) {
    if (u.broke) return { kind: 'BROKE', n: 0 };
    if (u.stop > 0) return { kind: u.jamStop ? 'JAMMED' : u.pinned ? 'PINNED' : 'STOPPED', n: u.stop };
    if (u.seg !== null && s.blocks[u.seg] && u.prog >= segLen(s, u.seg)) return { kind: 'WALLED', n: 0 };
    if (((s.slow || {})[u.id] || []).length || (u.virus && u.virus.t > 0)) return { kind: 'SLOWED', n: u.virus && u.virus.t > 0 ? u.virus.t : 0 };
    if (s.tick - u.spoofTick <= 3) return { kind: 'SPOOFED', n: 4 - (s.tick - u.spoofTick) };
    return null;
  }
  function onMine(s, op) { var m = mine(s, op); return liveUnits(s).filter(function (u) { return u.seg !== null && m.indexOf(u.seg) >= 0; }); }

  // ---- setup ----
  /** Place one installation of a class on a free block rooftop (setup only). Returns '' or the refusal. */
  function place(s, b, cls) {
    ensure(s); if (s.phase !== 'setup') return 'Installations are placed before the first pause (later they move).'; if (!validBlock(b)) return 'Pick a block rooftop that has streets round it.';
    if (OPR.indexOf(cls) < 0) return 'Pick a class.';
    for (var k in s.ops) if (s.ops[k] === b) return 'There is already an installation on that rooftop.';
    var id = s.insts.filter(function (i) { return s.cls[i] === cls && s.ops[i] === null; })[0]; if (!id) return 'All ' + s.levels[cls] + ' ' + cls + ' installations are placed (a class has as many as its operative\'s level).';
    snap(s); s.ops[id] = b; s.wallTarget[id] = null; s.spoofAim[id] = null; refresh(s); return '';
  }
  /** Take the installation off a rooftop (setup only). */
  function unplace(s, b) { ensure(s); if (s.phase !== 'setup') return 'Installations only come back at setup (later they move).'; var id = s.insts.filter(function (i) { return s.ops[i] === b; })[0]; if (!id) return 'Nothing there.'; snap(s); s.ops[id] = null; s.spoofAim[id] = null; removeWalls(s, id); refresh(s); return ''; }
  /** Leave setup: needs every installation placed. */
  function startRaid(s) {
    ensure(s); if (s.phase !== 'setup') return 'Already started.'; var left = s.insts.filter(function (i) { return s.ops[i] === null; }).length; if (left) return 'Place ' + left + ' more installation' + (left > 1 ? 's' : '') + ' first.';
    s.snaps = []; spawnSquad(s); return '';
  }
  /** The corp commander can be changed at setup (the picker). Returns '' or the refusal. */
  function setCommander(s, name) { if (s.phase !== 'setup') return 'The commander is chosen at setup.'; if (COMMANDERS.indexOf(name) < 0) return 'No such commander.'; s.cmd = name; refresh(s); return ''; }

  // ---- the pause: the three offers and the commander's rule ----
  function perm4(seed, pause, salt) { var a = TYPE_LETTERS.slice(), i; for (i = 3; i > 0; i--) { var j = Math.floor(hrand(seed, pause, 60 + i, salt) * (i + 1)), t = a[i]; a[i] = a[j]; a[j] = t; } return a; }
  /** The offers of pause `pause` (0..4), draw number rr (0 = the first, 1 = after the reroll): ONE PER CLASS (GUNNER, SAPPER, HACKER, FIXER), each a random family from that operative's deck at a random rarity (never below the drawn card's own). Seeded by the deal, the layout, the commander, the pause and the draw, never by what the player did. */
  function drawOffers(s, pause, rr) {
    var sd = (s.spinSeed + hashId(s.layout + '/' + s.cmd)) | 0, out = [], CUR = ['C', 'U', 'R'];
    OPR.forEach(function (op, k) {
      var deck = s.decks[op], dc = CARDS[deck[Math.floor(hrand(sd, pause, 20 + k, 12 + 5 * rr) * deck.length)]], tot = 0, acc = 0, x, rar = 'R', q, pool, card;
      CUR.forEach(function (c) { tot += L.OFFER_W[c]; }); x = hrand(sd, pause, 30 + k, 13 + 5 * rr) * tot;
      for (q = 0; q < 3; q++) { acc += L.OFFER_W[CUR[q]]; if (x < acc) { rar = CUR[q]; break; } }
      if (RANK[rar] < RANK[dc.rar]) rar = dc.rar;
      for (q = RANK[rar] - 1; q >= 0; q--) { pool = CARD_LIST.filter(function (c) { return c.fam === dc.fam && c.rar === CUR[q]; }).sort(function (a, b) { return a.id < b.id ? -1 : 1; }); if (pool.length) break; }
      card = pool[Math.floor(hrand(sd, pause, 40 + k, 14 + 5 * rr) * pool.length)];
      out.push({ id: 'O' + (k + 1), op: op, fam: card.fam, cls: card.cls, rar: card.rar, str: card.str, card: card.id, type: CLASS_TYPE[op] });
    });
    return out;
  }
  /** The effective strength a same-family stack on `type` would have after taking one more pick of strength addStr. */
  function stackAfter(s, type, fam, addStr) { var ps = s.owned[type].filter(function (p) { return p.fam === fam; }), sum = addStr; ps.forEach(function (p) { sum += p.str; }); return effStr(sum, ps.length + 1); }
  /** The stat line of a family at effective strength x: what it does, in numbers (never what that does to the result). */
  function statText(fam, x) {
    var c = Math.round;
    switch (fam) {
      case 'FOLLOW-UP': return 'pins ' + L.PIN_CHAIN + ' units ' + c(tv(L.PIN, x)) + ' ticks each, cooldown ' + L.PIN_CD;
      case 'HOT': return 'suppress +' + c(100 * L.HOT_STEP * x) + '% per tick a unit stays on one street (floor ' + c(100 * L.HOT_MIN) + '% speed)';
      case 'AIM': return 'the closest unit type within 2 streets walks at x' + r2(tv(L.SLOW, x, true)) + ' speed';
      case 'VIRUS': return 'barricade ' + c(tv(L.VIRUS_WALL, x)) + ' HP; units that break it walk at x' + r2(tv(L.SLOW, x, true)) + ' speed for ' + L.VIRUS_TICKS + ' ticks';
      case 'DELAY': return 'hidden barricade, ' + c(tv(L.DELAY_WALL, x)) + ' HP';
      case 'BLAST': return 'barricade ' + c(tv(L.BLAST_TICKS, x)) + ' HP plus a second one on an adjacent street';
      case 'MARK': return 'marks ' + tk(x) + ' unit' + (tk(x) === 1 ? '' : 's') + ' for ' + L.MARK_TICKS + ' ticks: allies\' effects on them are doubled';
      case 'JAM': return 'jams a unit ' + c(tv(L.JAM, x)) + ' ticks, cooldown ' + L.JAM_CD;
      case 'HAYWIRE': return 'two units sharing a street stop ' + c(tv(L.HAY_STOP, x)) + ' ticks, cooldown ' + L.HAY_CD;
      case 'REFLECT': return 'barricades in its zone repair ' + c(100 * tv(L.REFLECT_REC, x, true)) + '% of every hit they take';
      case 'DRAIN': return '+' + r2(L.DRAIN_EV * x) + ' burn per stalled unit per tick in its zone';
      case 'REWIRE': return 'allies sharing a street re-arm ' + r2(x) + ' ticks faster';
      case 'SMOKE': return '+' + r2(tv(L.BURN_PIN, x)) + ' burn per pinned unit per tick';
      case 'THERMITE': return '+' + r2(tv(L.BURN_WALL, x)) + ' burn per standing wall per tick';
      case 'WIPE': return '+' + r2(tv(L.BURN_JAM, x)) + ' burn per jammed unit per tick';
      case 'SCORCH': return 'quiet-street scrub x' + r2(1 + L.SCORCH_X * x);
    }
    return '';
  }
  /** A new pause: the corp buff of this pause is known, the three offers are drawn, moves are reset. pause is 0..4. */
  function spin(s, pause) {
    var rec = { pause: pause, types: {}, offers: [], buff: '' };
    OPR.forEach(function (op) { s.rt[op] = CLASS_TYPE[op]; rec.types[op] = CLASS_TYPE[op]; });
    s.decided = false; s.offers = drawOffers(s, pause, 0);
    refresh(s); rec.buff = s.cmd + (s.lock ? ':' + s.lock : '') + (s.ow ? ':' + s.ow.r + '_' + s.ow.c : ''); rec.offers = s.offers.map(function (o) { return o.id + ':' + o.card + ':' + o.type; }); s.spins.push(rec);
    log(s, 'spin', 'Offers: ' + s.offers.map(function (o) { return o.fam + ' ' + o.rar + ' (' + o.op + ', to the ' + TYPE_CLASS[o.type] + ' class)'; }).join(', ') + '. Commander ' + s.cmd + ': ' + cmdNote(s) + '.');
  }
  /** What the commander does this pause, in words (for the log and the page). */
  function cmdNote(s) {
    if (s.cmd === 'LOCKDOWN') return s.lock ? s.lock + ' installations are offline for this wave' : 'no class is offline this wave'; if (s.cmd === 'OVERWATCH') return 'the helicopter watches the square at block row ' + s.ow.r + ', column ' + s.ow.c;
    if (s.cmd === 'DECOY') return 'one of the drawn routes of the next squad is false'; return 'corp units break barricades x' + L.SIEGE_X + ' faster';
  }
  /** The offer that would be taken by default: the highest strength not at the stack cap, ties by id (bots' default policy and "Skip to next pause"). Null when none can be taken. */
  function autoPick(s) { var best = null; s.offers.forEach(function (o) { if (famCount(s, o.type, o.fam) >= L.FAM_CAP) return; if (!best || o.str > best.str) best = o; }); return best; }
  /** Take offer `id` (O1..O3): it installs on its type for the rest of the raid and stacks. Returns '' or the refusal. */
  function pick(s, id) {
    if (s.phase !== 'plan') return 'Picks are for the pause.'; if (s.noPicks) return 'This raid is played with no picks.'; if (s.decided) return 'You already chose this pause (Undo takes it back).';
    var o = s.offers.filter(function (x) { return x.id === id; })[0]; if (!o) return 'That offer is not on the table.';
    if (famCount(s, o.type, o.fam) >= L.FAM_CAP) return o.fam + ' is already stacked ' + L.FAM_CAP + ' deep on ' + TYPE_CLASS[o.type] + ': pick another offer or skip.';
    snap(s); give(s, o.type, o.card, o.op); s.decided = true; s.pickedId = id;
    log(s, 'land', 'PICK ' + o.card + ' (' + o.fam + ' ' + o.rar + ', ' + o.op + ') installs on ' + TYPE_CLASS[o.type] + ': ' + famCount(s, o.type, o.fam) + ' of ' + L.FAM_CAP + ' stacked, strength ' + s.stack[o.type].filter(function (w) { return w.fam === o.fam; })[0].str + '.'); return '';
  }
  /** Install a card as a lasting upgrade on a type (the pick, and the test hook). op: the operative (default: its class). */
  function give(s, type, cardId, op) {
    var c = CARDS[cardId], opn = op || OPR.filter(function (o) { return OPS[o].cls === c.cls; })[0];
    s.owned[type].push({ uid: ++s.puid, card: c.id, fam: c.fam, cls: c.cls, rar: c.rar, str: c.str, opn: opn, type: type, pause: Math.max(0, s.squadNext - 1) }); refresh(s);
  }
  /** Pass the pick. Only allowed when no offer on the table can be taken (every one is stacked to the cap); otherwise a pick is taken each pause. */
  function skip(s) {
    if (s.phase !== 'plan') return 'Picks are for the pause.'; if (s.decided) return 'You already chose this pause (Undo takes it back).'; if (autoPick(s) && !s.noPicks) return 'Take one of the offers (a pick is taken each pause).';
    snap(s); s.decided = true; s.pickedId = null; log(s, 'land', 'No offer can be taken (all stacked to the cap): nothing picked this pause.'); return '';
  }
  function rerollsLeft(s) { return L.REROLLS - s.rerolls; }
  /** Draw four new offers (once per raid). Returns '' or the refusal. */
  function reroll(s) {
    if (s.phase !== 'plan') return 'Rerolls are for the pause.'; if (s.decided) return 'You already chose this pause (Undo takes it back).'; if (rerollsLeft(s) <= 0) return 'The reroll is spent (one per raid).';
    snap(s); s.rerolls++; s.offers = drawOffers(s, s.squadNext - 1, s.rerolls); s.spins[s.spins.length - 1].offers = s.offers.map(function (o) { return o.id + ':' + o.card + ':' + o.type; });
    log(s, 'nudge', 'REROLL: four new offers: ' + s.offers.map(function (o) { return o.fam + ' ' + o.rar + ' (' + o.op + ', to ' + TYPE_CLASS[o.type] + ')'; }).join(', ') + '.'); return '';
  }
  /** Move one installation to a free rooftop, at setup and at every pause, as often as you like (free; Undo takes it back). Its upgrades stay with its class; a SAPPER's barricade is rebuilt in its new zone. Returns '' or the refusal. */
  function move(s, id, b) {
    ensure(s); if (s.phase !== 'plan' && s.phase !== 'setup') return 'Installations move at setup and at a pause.'; if (!s.cls[id] || s.ops[id] === null) return 'Pick a placed installation.'; if (!validBlock(b)) return 'Pick a block rooftop that has streets round it.';
    if (s.ops[id] === b) return 'It already stands there.'; for (var k in s.ops) if (s.ops[k] === b) return 'There is already an installation on that rooftop.';
    var from = s.ops[id]; snap(s); s.ops[id] = b; s.wallTarget[id] = null; s.spoofAim[id] = null; removeWalls(s, id); refresh(s);
    if (s.phase === 'plan') log(s, 'land', 'MOVE ' + id + ' (' + s.cls[id] + ') from rooftop ' + from + ' to ' + b + '.'); return '';
  }
  // ---- the SAPPER's wall ----
  function removeWalls(s, id) { Object.keys(s.blocks).forEach(function (sg) { if (s.blocks[sg].inst === id) delete s.blocks[sg]; }); }
  function wallsOf(s, id) { return Object.keys(s.blocks).filter(function (sg) { return s.blocks[sg].inst === id; }).sort(); }
  /** What a SAPPER's barricade is: the base size, changed by the class's VIRUS / DELAY / BLAST upgrades (VIRUS slows what breaks it, DELAY hides it from the corp nav, BLAST adds a second one next door). */
  function wallSpec(s) {
    var hp = L.WALL_HP, spec = { hidden: false, virus: 0, blast: 0, hp: hp };
    s.stack.D.forEach(function (w) { if (w.fam === 'VIRUS') { hp = Math.max(hp, Math.round(tv(L.VIRUS_WALL, w.str))); spec.virus = w.str; } else if (w.fam === 'DELAY') { hp = Math.max(hp, Math.round(tv(L.DELAY_WALL, w.str))); spec.hidden = true; } else if (w.fam === 'BLAST') { hp = Math.max(hp, Math.round(tv(L.BLAST_TICKS, w.str))); spec.blast = w.str; } });
    spec.hp = hp; return spec;
  }
  function routeUse(s) { var use = {}; squadRoutes(s).forEach(function (r) { for (var k = 0; k + 1 < r.nodes.length; k++) { var sg = segBetween(r.nodes[k], r.nodes[k + 1]); use[sg] = (use[sg] || 0) + 1; } }); return use; }
  /** The street a SAPPER walls by default: the free street of its zone that the most drawn routes use (ties by street id). */
  function autoWall(s, id, list) { var use = routeUse(s), best = null, bn = -1; (list || mine(s, id)).slice().sort().forEach(function (sg) { if (s.blocks[sg]) return; var n = use[sg] || 0; if (n > bn) { bn = n; best = sg; } }); return best; }
  /** Put every placed SAPPER's barricade on the map (setup and pauses): untouched ones are rebuilt with the current upgrades, damaged ones stand until broken, a broken one is raised again at the next pause. */
  function plantWalls(s) {
    s.insts.forEach(function (id) {
      if (s.cls[id] !== 'SAPPER') return; if (s.ops[id] === null) { removeWalls(s, id); return; }
      var have = wallsOf(s, id); if (have.some(function (sg) { return s.blocks[sg].dmg > 0; })) return; if (s.off[id]) return; // an offline SAPPER (LOCKDOWN) raises no new barricade; one already standing stays
      removeWalls(s, id); var spec = wallSpec(s), tg = s.wallTarget[id]; if (!tg || mine(s, id).indexOf(tg) < 0 || s.blocks[tg]) tg = autoWall(s, id); if (!tg) return; s.wallTarget[id] = tg;
      var mk = function (sg) { var b = { dmg: 0, max: spec.hp, src: 'WALL', op: id, opn: 'SAPPER', type: 'D', inst: id, hidden: spec.hidden }; if (spec.virus) b.virus = spec.virus; s.blocks[sg] = b; delete s.broken[sg]; };
      mk(tg);
      if (spec.blast) { var adj = adjacentSegs(tg).filter(function (x) { return !s.blocks[x]; }), b2 = autoWall(s, id, adj); if (b2) mk(b2); }
    });
  }
  /** Aim a SAPPER's barricade at one of the four streets around its rooftop (setup and pauses; free). Returns '' or the refusal. */
  function setWall(s, id, seg) {
    if (s.phase !== 'setup' && s.phase !== 'plan') return 'Barricades are aimed at setup and at a pause.'; if (s.cls[id] !== 'SAPPER' || s.ops[id] === null) return 'Pick a placed SAPPER installation.';
    if (mine(s, id).indexOf(seg) < 0) return 'The barricade goes on one of the streets around its rooftop.'; if (s.blocks[seg] && s.blocks[seg].inst !== id) return 'There is already a barricade on that street.';
    if (wallsOf(s, id).some(function (sg) { return s.blocks[sg].dmg > 0; })) return 'That barricade is damaged: it holds where it stands until it breaks.';
    snap(s); s.wallTarget[id] = seg; removeWalls(s, id); plantWalls(s); return '';
  }
  function baseWedge(s, op) { var c = s.cls[op]; return { fam: BASEFAM[c], cls: c, rar: 'C', str: 0, card: 'BASE', opn: c, uid: 'b' + c, base: true, n: 1, type: CLASS_TYPE[c] }; }
  function entSeed(s, i) { return s.entryAlt && i > s.entryKnown ? s.seed + s.entryAlt : s.seed; }
  /** The grease-pencil routes the corp nav walks from the entries and the barricades standing now: live units from where they are, plus the squad that enters at the next pause (at setup: squads 1 and 2). {squad, type, from, nodes}. No ETA and no outcome. */
  function squadRoutes(s) {
    ensure(s); var out = [], seen = {}, i; if (s.phase === 'done') return out;
    liveUnits(s).forEach(function (u) { var from = u.seg !== null ? u.to : u.node, p = planPath(s, from, u.type, u.tg, u.spoofed, u.noBack); if (!p) return; var key = u.squad + ':' + u.type + ':' + p.join('-'); if (seen[key]) return; seen[key] = 1; out.push({ squad: u.squad, type: u.type, from: 'unit', nodes: p, uid: u.id }); });
    var last = s.phase === 'setup' ? 1 : s.squadNext;
    for (i = s.phase === 'setup' ? 0 : s.squadNext; i <= last && i < nWaves(); i++) entriesAt(entSeed(s, i), i).forEach(function (e) { var p = planPath(s, e, 'PATROL', CACHES[0]); if (p) out.push({ squad: i + 1, type: 'PATROL', from: 'entry', nodes: p }); });
    if (s.cmd === 'DECOY') { // the commander's false route: drawn exactly like the squad's real ones (no marking) until its wave has spawned, then shown crossed out for that one pause
      var w = s.phase === 'setup' ? 0 : s.squadNext, rv = s.phase !== 'setup' && s.squadNext - 1 >= 0 && s.squadNext - 1 < nWaves() ? s.squadNext - 1 : -1;
      if (w < nWaves()) { var de = decoyEntryAt(s.spinSeed, w), dp = planPath(s, de, 'PATROL', CACHES[0]); if (dp) out.push({ squad: w + 1, type: 'PATROL', from: 'entry', nodes: dp }); }
      if (rv >= 0) { var re = decoyEntryAt(s.spinSeed, rv), rp = planPath(s, re, 'PATROL', CACHES[0]); if (rp) out.push({ squad: rv + 1, type: 'PATROL', from: 'entry', nodes: rp, fake: true }); }
    }
    return out;
  }
  /** Aim a HACKER's spoof at one of the streets round its rooftop (setup and pauses; free; null clears it). Every unit that reaches an end of that street from another street takes it (once per unit and junction) when the detour costs at most SPOOF_MAX ticks more. Returns '' or the refusal. */
  function setSpoof(s, id, seg) {
    if (s.phase !== 'setup' && s.phase !== 'plan') return 'The spoof is aimed at setup and at a pause.'; if (s.cls[id] !== 'HACKER' || s.ops[id] === null) return 'Pick a placed HACKER installation.';
    if (seg !== null && seg !== undefined && mine(s, id).indexOf(seg) < 0) return 'The spoof branch is one of the streets around its rooftop.';
    snap(s); s.spoofAim[id] = seg || null; return '';
  }
  /** The spoof a unit meets at a node: a working HACKER whose aimed street ends at this node, when the unit's own next street is not that one and the detour is at most SPOOF_MAX. p = the unit's own route from the node. Returns {op, seg, to, q, extra} or null. */
  function spoofAt(s, node, type, tg, seen, p) {
    if (!p || p.length < 2 || (seen && seen[node])) return null;
    for (var k = 0; k < s.insts.length; k++) {
      var h = s.insts[k]; if (s.cls[h] !== 'HACKER' || !acts(s, h) || (L.SPOOF_CD > 0 && cdOf(s, h, 'SP') > 0)) continue;
      var g = s.spoofAim[h]; if (!g || mine(s, h).indexOf(g) < 0) continue;
      var o = SEGBY[g], other = o.a === node ? o.b : o.b === node ? o.a : -1; if (other < 0 || p[1] === other) continue;
      if (unhTicks(other, 1) >= unhTicks(node, 1)) continue; /* the branch never sends a unit away from the site */ var q = routeBan(s, other, type, tg, g); if (!q || q.indexOf(node) >= 0) continue;
      var cost = Math.ceil(segLen(s, g) / utRate(type)) + routeTicks(s, q, type), nat = routeTicks(s, p, type); if (cost > nat + L.SPOOF_MAX) continue;
      return { op: h, seg: g, to: other, q: q, extra: cost - nat };
    }
    return null;
  }
  /** The nodes a unit walks from a node to the goal on the board as it stands now, spoofs included (the grease-pen line). seen = the unit's junctions already spoofed; nb = {node, seg} of its last spoof. */
  function planPath(s, from, type, tg, seen, nb) {
    var goal = tg === undefined || tg === null ? CACHES[0] : tg, path = [from], node = from, used = {}, guard = 0, k; for (k in (seen || {})) used[k] = 1;
    while (node !== goal && guard++ < 80) {
      var p = routeBan(s, node, type, goal, nb && nb.node === node ? nb.seg : null); if (!p || p.length < 2) return path.length > 1 ? path : null;
      var sp = spoofAt(s, node, type, goal, used, p);
      if (sp) { used[node] = 1; nb = { node: sp.to, seg: sp.seg }; node = sp.to; } else { node = p[1]; nb = null; }
      path.push(node);
    }
    return path;
  }
  /** Leave the pause: needs a pick or a skip. The corp's buff of this pause lands in its tray (and stacks); then the corp walks. Returns '' or the refusal. */
  function begin(s) {
    if (s.phase !== 'plan') return ''; if (!s.decided) return 'Pick one of the four offers before Run.'; refresh(s);
    var owned = [];
    TYPE_LETTERS.forEach(function (t) { if (s.stack[t].length) owned.push(TYPE_CLASS[t] + ' ' + s.stack[t].map(function (w) { return w.fam + (w.n > 1 ? ' x' + w.n : '') + ' ' + w.str; }).join(', ')); });
    log(s, 'land', 'BUILD going into the run: ' + (owned.join('; ') || 'nothing yet') + '.');
    s.pausesRun = (s.pausesRun || 0) + 1; if (combosLive(s).length) s.comboPauses = (s.comboPauses || 0) + 1;
    combosLive(s).forEach(function (j) { s.jackFired[j.kind] = (s.jackFired[j.kind] || 0) + 1; log(s, 'combo', 'COMBO LIVE ' + j.name + ' (' + j.fams.join(' + ') + ' on ' + j.segs.length + ' shared street' + (j.segs.length > 1 ? 's' : '') + '): ' + COMBO_BLURB[j.kind] + '.'); });
    s.roundT0 = s.tick; s.cmdLog = (s.cmdLog || []); s.cmdLog.push({ pause: s.squadNext - 1, cmd: s.cmd, lock: s.lock, ow: s.ow, offline: Object.keys(s.off).length });
    log(s, 'core', 'COMMANDER ' + s.cmd + ': ' + CMD_INFO[s.cmd].rule + ' This run: ' + cmdNote(s) + (s.cmd === 'LOCKDOWN' ? ' (offline: ' + (Object.keys(s.off).join(', ') || 'none; FIREWALL shields them') + ')' : '') + '.');
    s.phase = 'run'; s.snaps = []; return '';
  }
  function unitEta(s, u) { var from = u.seg !== null ? u.to : u.node, p = routeOf(s, from, u.type, u.tg); if (!p) return null; return routeTicks(s, p, u.type) + (u.seg !== null ? Math.ceil((segLen(s, u.seg) - u.prog) / utRate(u.type)) : 0); }
  /** The corp side of the race, a raw clock of one unit: the ticks it needs to reach the site if nothing stopped it from now (no wall, no stop), and the streets it still has to walk. The arrival is never earlier than the second pause (FIRST_ARRIVAL_MIN). */
  function unhinderedInfo(s, u) {
    var from = u.seg !== null ? u.to : u.node, p = route(NOS, from, u.type, u.tg === undefined ? CACHES[0] : u.tg); if (!p) return null;
    var rem = u.seg !== null ? Math.max(0, Math.ceil((segLen(s, u.seg) - u.prog) / uRate(u))) : 0, ticks = Math.max(rem + routeTicks(NOS, p, u.type, u.sp), arrMinTick() + 1 - s.tick);
    return { ticks: ticks, tick: s.tick + ticks, streets: p.length - 1 + (u.seg !== null ? 1 : 0) };
  }
  /** The lead live unit: the one whose unhindered arrival is first (ties by id). {uid, tick, ticks, streets} or null. */
  function leadUnit(s) { var best = null; liveUnits(s).forEach(function (u) { var inf = unhinderedInfo(s, u); if (!inf) return; if (!best || inf.streets < best.streets || (inf.streets === best.streets && (inf.tick < best.tick || (inf.tick === best.tick && u.id < best.uid)))) best = { uid: u.id, tick: inf.tick, ticks: inf.ticks, streets: inf.streets }; }); return best; }
  function threat(s, u, ctx) { if (ctx.thr[u.id] === undefined) { var t = unitEta(s, u); ctx.thr[u.id] = t === null ? 9999 : t; } return ctx.thr[u.id]; }
  function byThreat(s, ctx, list) { return list.slice().sort(function (a, b) { return threat(s, a, ctx) - threat(s, b, ctx) || a.id - b.id; }); }
  function hw(w) { return w && w.half ? L.FORCE_HALF : 1; }
  function cdOf(s, op, a) { return s.cd[op][a] || 0; }
  function addSlow(s, u, m, op) { (s.slow[u.id] = s.slow[u.id] || []).push(m); (s.slowSrc[u.id] = s.slowSrc[u.id] || []).push({ m: m, op: op }); }
  function slowOf(u, m) { return u.mark > 0 ? Math.max(0.05, 1 - (1 - m) * 2) : m; }
  function pauseKey(s) { return s.squadNext; }
  /** The marked unit takes double from an ally: say so once per unit and family. */
  function markNote(s, u, fam) { var k = 'M' + u.id + fam; if (!s.comboSeen[k]) { s.comboSeen[k] = 1; log(s, 'mark', 'MARK doubles ' + fam + ' on ' + u.type + ' #' + u.id + '.'); } }
  /** KILL BOX: a unit held at a barricade (it has reached it and is breaking it) on a street both GUNNER and SAPPER act on. */
  function boxed(s, u) { return u.seg !== null && !!s.blocks[u.seg] && u.prog >= segLen(s, u.seg) && comboOn(s, 'KILLBOX', u.seg); }
  /** A GUNNER slow on a unit: doubled in a KILL BOX; it slows the unit's walk and its breaking. */
  function gunSlow(s, u, m, op) {
    if (boxed(s, u)) { m = Math.max(0.05, 1 - (1 - m) * (L.KILL_X * L.COMBO_X)); comboFire(s, 'KILLBOX', u.seg, 'K' + pauseKey(s) + u.seg, 'units held at the barricade on ' + u.seg + ' take double suppression.'); }
    if (comboOn(s, 'COVER', u.seg)) { m = Math.max(0.05, 1 - (1 - m) * (L.COVER_MULT * L.COMBO_X)); comboFire(s, 'COVER', u.seg, 'Q' + pauseKey(s) + u.seg, 'gunfire on ' + u.seg + ' is stronger (the FIXER keeps the guns running).'); }
    addSlow(s, u, m, op);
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
    /** The multiplier of an installation's wedge on a unit: the type counter (the installation's type vs the unit's type) times a FORCEd wedge's half times ARMOR. Counted for the recap. */
  function tm(s, op, u, w) { var c = counter(s.itype[op], u.ct), o = w.opn; if (c > 1) s.segRec[o].dbl[u.id] = 1; else if (c < 1) s.segRec[o].half[u.id] = 1; return c * hw(w); }
  /** What a barricade does to the unit that breaks it: x2 holds it twice as long (damage divided by the counter). */
  function bf(s, u) { var b = s.blocks[u.seg]; if (!b || !b.opn) return 1; var c = counter(b.type, u.ct); if (c > 1) s.segRec[b.opn].dbl[u.id] = 1; else if (c < 1) s.segRec[b.opn].half[u.id] = 1; return c; }
  function raise(s, op, sg, max, src, extra) { var b = { dmg: 0, max: max, src: src, op: op, opn: (s.curW || s.landed[op]).opn, type: s.itype[op] }; for (var k in (extra || {})) b[k] = extra[k]; s.blocks[sg] = b; delete s.broken[sg]; credit(s, op, max); }
  var EFF = {};
  EFF['FOLLOW-UP'] = function (s, op, w, ctx) {
    if (cdOf(s, op, 'FU' + w.uid) > 0) return null;
    var cand = byThreat(s, ctx, onMine(s, op).filter(function (u) { return !u.pinned; })); if (!cand.length) return null;
    var segs = [], names = [];
    cand.slice(0, L.PIN_CHAIN).forEach(function (u) {
      var t = tv(L.PIN, w.str) * tm(s, op, u, w); if (u.mark > 0) { t *= 2; markNote(s, u, 'FOLLOW-UP'); }
      if (boxed(s, u)) { t *= (L.KILL_X * L.COMBO_X); comboFire(s, 'KILLBOX', u.seg, 'K' + pauseKey(s) + u.seg, 'units held at the barricade on ' + u.seg + ' take double suppression.'); }
      if (comboOn(s, 'COVER', u.seg)) { t *= (L.COVER_MULT * L.COMBO_X); comboFire(s, 'COVER', u.seg, 'Q' + pauseKey(s) + u.seg, 'the pin on ' + u.seg + ' is stronger (the FIXER keeps the guns running).'); }
      t = tk(t); u.stop = u.stop > 0 ? u.stop + t : t; u.stopBy = op; u.pinned = true; segs.push(u.seg); names.push(u.type + ' #' + u.id); credit(s, op, t);
    });
    s.cd[op]['FU' + w.uid] = L.PIN_CD; return { segs: segs, text: 'FOLLOW-UP pins ' + names.join(' then ') + ' (' + tv(L.PIN, w.str) + ' ticks each)' };
  };
  EFF.HOT = function (s, op, w, ctx) {
    var us = onMine(s, op); if (!us.length) return null;
    us.forEach(function (u) {
      if (u.hotSeg !== u.seg) { u.hot = 0; u.hotSeg = u.seg; }
      u.hot += 1; u.hotTick = s.tick;
      var m = scaleSlow(Math.max(L.HOT_MIN, 1 - L.HOT_STEP * w.str * u.hot), tm(s, op, u, w)); gunSlow(s, u, m, op); credit(s, op, (1 - m) * (u.mark > 0 ? 2 : 1)); if (u.mark > 0) markNote(s, u, 'HOT');
    });
    return { segs: mine(s, op).slice(), text: null, note: 'HOT: units that stay on one street get slower every tick' };
  };
  EFF.AIM = function (s, op, w, ctx) {
    var rc = reach2(s, op), us = liveUnits(s).filter(function (u) { return u.seg !== null && rc.indexOf(u.seg) >= 0; }); if (!us.length) return null;
    var type = byThreat(s, ctx, us)[0].type, segs = [];
    us.forEach(function (u) { if (u.type === type) { var am = scaleSlow(tv(L.SLOW, w.str, true), tm(s, op, u, w)); gunSlow(s, u, am, op); segs.push(u.seg); credit(s, op, 1 - am); if (u.mark > 0) markNote(s, u, 'AIM'); } });
    return { segs: segs, text: null, note: 'AIM: every ' + type + ' within 2 streets of the zone at x' + tv(L.SLOW, w.str, true) + ' speed' };
  };
  EFF.VIRUS = function () { return null; };  // passive: changes the SAPPER's barricade (wallSpec)
  EFF.DELAY = function () { return null; };  // passive
  EFF.BLAST = function () { return null; };  // passive
  EFF.WALL = function () { return null; };   // the SAPPER's own job: its barricade stands on the map from setup on (plantWalls)
  EFF.PIN = function (s, op, w, ctx) {
    if (cdOf(s, op, 'PIN') > 0) return null;
    var cand = byThreat(s, ctx, onMine(s, op).filter(function (u) { return !u.pinned && u.stop <= 0; })); if (!cand.length) return null;
    var u = cand[0], t = L.GUN_PIN * tm(s, op, u, w); if (u.mark > 0) { t *= 2; markNote(s, u, 'PIN'); }
    if (boxed(s, u)) { t *= (L.KILL_X * L.COMBO_X); comboFire(s, 'KILLBOX', u.seg, 'K' + pauseKey(s) + u.seg, 'units held at the barricade on ' + u.seg + ' take double suppression.'); }
    if (comboOn(s, 'COVER', u.seg)) { t *= (L.COVER_MULT * L.COMBO_X); comboFire(s, 'COVER', u.seg, 'Q' + pauseKey(s) + u.seg, 'the pin on ' + u.seg + ' is stronger (the FIXER keeps the guns running).'); }
    t = tk(t); u.stop = t; u.stopBy = op; u.pinned = true; s.cd[op].PIN = L.GUN_CD; credit(s, op, t);
    return { segs: [u.seg], text: 'PIN stops ' + u.type + ' #' + u.id + ' for ' + t + ' ticks' };
  };
  EFF.JACK = function (s, op, w, ctx) {
    if (cdOf(s, op, 'JK') > 0) return null;
    var us = onMine(s, op).filter(function (u) { return u.stop <= 0; }); if (!us.length) return null;
    var u = byThreat(s, ctx, us)[0], t = L.HACK_JAM * tm(s, op, u, w); if (u.mark > 0) { t *= 2; markNote(s, u, 'JACK'); }
    t = tk(t); u.stop = t; u.stopBy = op; u.jamStop = 1; u.pinned = false; s.cd[op].JK = L.HACK_CD; credit(s, op, t);
    return { segs: [u.seg], text: 'JAM stops ' + u.type + ' #' + u.id + ' for ' + t + ' ticks' };
  };
  /** SCORCH multiplier of a FIXER's quiet-street scrub (the FIXER class's strongest SCORCH stack). */
  function scorchX(s) { var w = s.stack.H.filter(function (x) { return x.fam === 'SCORCH'; })[0]; return 1 + (w ? L.SCORCH_X * w.str : 0); }
  EFF.MEND = function (s, op, w) {
    var did = false, hold = {}, oc = s.bonus[s.ops[op]] === 'OVERCLOCK' ? 1 + L.BONUS_SPEED : 1; liveUnits(s).forEach(function (u) { if (u.seg !== null && u.prog >= segLen(s, u.seg)) hold[u.seg] = 1; });
    onMine(s, op).forEach(function (u) { var m = scaleSlow(L.FIX_SLOW, counter(s.itype[op], u.ct)); addSlow(s, u, m, op); credit(s, op, 1 - m); did = true; });
    reach2(s, op).forEach(function (sg) { var b = s.blocks[sg]; if (b && b.dmg > 0 && !hold[sg]) { var r = Math.min(b.dmg, L.FIX_REPAIR * oc); b.dmg -= r; credit(s, op, r); did = true; } });
    if (onMine(s, op).length === 0) { var base = L.FIX_SCRUB * oc, sc = base * scorchX(s); addBurn(s, 'FIXER', 'MEND', base, op, 'the streets are quiet'); if (sc > base) addBurn(s, 'FIXER', 'SCORCH', sc - base, op, 'SCORCH x' + r2(scorchX(s))); did = true; }
    return did ? { segs: [], text: null, note: 'MEND: slows units on its streets, scrubs evidence while they are empty, repairs barricades nobody is breaking' } : null;
  };
  EFF.MARK = function (s, op, w, ctx) {
    var us = byThreat(s, ctx, onMine(s, op)).slice(0, tk(w.str * hw(w))); if (!us.length) return null; var fresh = [];
    us.forEach(function (u) { if (!(u.mark > 0)) fresh.push(u.type + ' #' + u.id); u.mark = L.MARK_TICKS + 1; });
    return { segs: us.map(function (u) { return u.seg; }), text: fresh.length ? 'MARK on ' + fresh.join(', ') + ': allies\' effects on it are doubled' : null, note: 'MARK: allies\' effects on the marked unit are doubled' };
  };
  EFF.JAM = function (s, op, w, ctx) {
    if (cdOf(s, op, 'JM' + w.uid) > 0) return null;
    var us = onMine(s, op).filter(function (u) { return u.stop <= 0; }); if (!us.length) return null;
    var u = byThreat(s, ctx, us)[0], t = tv(L.JAM, w.str) * tm(s, op, u, w);
    if (u.mark > 0) { t *= 2; markNote(s, u, 'JAM'); }
    t = tk(t); u.stop = t; u.stopBy = op; u.jamStop = 1; u.pinned = false; s.cd[op]['JM' + w.uid] = L.JAM_CD; credit(s, op, t);
    return { segs: [u.seg], text: 'JAM stops ' + u.type + ' #' + u.id + ' for ' + t + ' ticks' };
  };
  function toughness(u) { return { PATROL: 1, SCOUT: 2, BREACHER: 4 }[u.type]; }
  EFF.HAYWIRE = function (s, op, w, ctx) {
    if (cdOf(s, op, 'HW' + w.uid) > 0) return null;
    var segs = mine(s, op).slice().sort(), us = onMine(s, op), done = [], text = [];
    segs.forEach(function (sg) {
      var pair = byThreat(s, ctx, us.filter(function (u) { return u.seg === sg && !u.fight; })).slice(0, 2); if (pair.length < 2) return;
      pair.forEach(function (u) { var t = tv(L.HAY_STOP, w.str) * tm(s, op, u, w); if (u.mark > 0) { t *= 2; markNote(s, u, 'HAYWIRE'); } t = tk(t); u.stop = Math.max(u.stop, t); u.stopBy = op; u.fight = 1; credit(s, op, t); });
      done.push(sg); text.push(pair[0].type + ' #' + pair[0].id + ' and ' + pair[1].type + ' #' + pair[1].id + ' turn on each other on ' + sg);
      if (w.rar === 'R' && (s.once['K' + op + pauseKey(s)] || 0) < L.HAY_KILLS) { // only the rare HAYWIRE removes a unit
        var loser = pair.slice().sort(function (a, b) { return toughness(a) - toughness(b) || b.id - a.id; })[0];
        loser.out = s.tick; s.removed.push({ id: loser.id, tick: s.tick, by: w.card }); s.once['K' + op + pauseKey(s)] = (s.once['K' + op + pauseKey(s)] || 0) + 1;
        log(s, 'out', 'FRIENDLY FIRE (' + w.card + '): ' + loser.type + ' #' + loser.id + ' is taken out by its own side.');
      }
    });
    us.forEach(function (u) { u.fight = 0; });
    if (!done.length) return null; s.cd[op]['HW' + w.uid] = L.HAY_CD; return { segs: done, text: 'HAYWIRE: ' + text.join('; ') + ' (stopped ' + tv(L.HAY_STOP, w.str) + ' ticks)' };
  };
  EFF.REFLECT = function () { return null; };  // passive, applied where barricades take their hits
  EFF.DRAIN = function () { return null; };    // passive, applied where stall is dealt
  EFF.REWIRE = function () { return null; };   // acts when the wheels spin
  EFF.SMOKE = function () { return null; };    // passive: burn (burnTick)
  EFF.THERMITE = function () { return null; }; // passive: burn (burnTick)
  EFF.WIPE = function () { return null; };     // passive: burn (burnTick)
  EFF.SCORCH = function () { return null; };   // passive: scales MEND's quiet-street scrub
  EFF.GLITCH = function () { return null; };   // a dead wedge: the corp's hack left nothing here

  EFF.REFLECT = function () { return null; };  // passive, applied where barricades take their hits
  EFF.DRAIN = function () { return null; };    // passive, applied where stall is dealt
  EFF.REWIRE = function (s, op, w) {           // re-arms allies whose zone shares a street with it
    var segs = [], hit = false;
    s.insts.forEach(function (j) { if (j === op || !acts(s, j)) return; var sh = shared(s, op, j); if (!sh.length) return; Object.keys(s.cd[j]).forEach(function (k) { if (s.cd[j][k] > 0) { s.cd[j][k] = Math.max(0, s.cd[j][k] - w.str); hit = true; } }); if (hit) segs = segs.concat(sh); });
    return hit ? { segs: segs, text: null, note: 'REWIRE: allies sharing a street re-arm ' + w.str + ' tick(s) faster' } : null;
  };

  // ---- one tick ----
  function replan(s, u) { var p = routeOf(s, u.to, u.type, u.tg); if (p && p.length > 1 && p[1] === u.node) { var t = u.node; u.node = u.to; u.to = t; u.prog = Math.max(0, segLen(s, u.seg) - u.prog); log(s, 'reroute', u.type + ' #' + u.id + ' comes out of its stop, sees a closed street ahead and takes the long way.'); } }
  /** CHAIN PIN: a unit released from a JAM on a street a GUNNER and a HACKER installation both act on is pinned at once. */
  function chainPin(s, u) {
    if (!comboOn(s, 'CHAINPIN', u.seg)) return false;
    var t = (L.CHAIN_PIN * L.COMBO_X) * (u.mark > 0 ? 2 : 1); u.stop = t; u.pinned = true; u.stopBy = s.insts.filter(function (g) { return s.cls[g] === 'GUNNER' && acts(s, g) && mine(s, g).indexOf(u.seg) >= 0; })[0] || 'G1'; credit(s, 'GUNNER', t);
    comboFire(s, 'CHAINPIN', u.seg, 'C' + u.id + s.tick, 'the jammed ' + u.type + ' #' + u.id + ' is pinned the moment the jam ends (' + t + ' ticks).'); return true;
  }
  function evPer() { return L.EVIDENCE / CACHES.length; }
  function scrubbedAt(s, tick) { return Math.min(evPer(), Math.floor(tick / scrubN() + s.scrubBonus + 1e-9)); }
  function scrubbed(s) { return scrubbedAt(s, s.tick); }
  var BURN_OF = { GUNNER: 'SMOKE', SAPPER: 'THERMITE', HACKER: 'WIPE' }, BURN_WHAT = { GUNNER: 'unit', SAPPER: 'standing wall', HACKER: 'jammed unit' };
  /** The burn bonus of the present state, per tick: the SMOKE / THERMITE / WIPE families of acting installations (units held pinned / jammed on its streets, barricades of its own that stand), by class, with the counts it is made of. */
  function burnFam(s) {
    var out = { GUNNER: 0, SAPPER: 0, HACKER: 0, n: { GUNNER: 0, SAPPER: 0, HACKER: 0 } }, fam = function (t, f) { return s.stack[t].filter(function (w) { return w.fam === f; })[0]; };
    s.insts.forEach(function (op) {
      if (!acts(s, op)) return; var c = s.cls[op], oc = s.bonus[s.ops[op]] === 'OVERCLOCK' ? 1 + L.BONUS_SPEED : 1, w, n;
      if (c === 'GUNNER' && (w = fam('A', 'SMOKE'))) { n = onMine(s, op).filter(function (u) { return u.pinned && u.stop > 0; }).length; out.n.GUNNER += n; out.GUNNER += n * tv(L.BURN_PIN, w.str) * hw(w) * oc; }
      else if (c === 'SAPPER' && (w = fam('D', 'THERMITE'))) { n = wallsOf(s, op).length; out.n.SAPPER += n; out.SAPPER += n * tv(L.BURN_WALL, w.str) * hw(w) * oc; }
      else if (c === 'HACKER' && (w = fam('S', 'WIPE'))) { n = onMine(s, op).filter(function (u) { return u.jamStop && u.stop > 0; }).length; out.n.HACKER += n; out.HACKER += n * tv(L.BURN_JAM, w.str) * hw(w) * oc; }
    });
    return out;
  }
  /** Burn gained this tick by one source: adds it to the burn, to the class report and to this wave's totals, and the first time per pause the log gets the number. */
  function addBurn(s, cls, fam, n, op, what) {
    if (n <= 0) return; s.scrubBonus += n; s.rep[cls].burn += n; s.segRep[cls].burn += n; s.burnSeg[fam] = (s.burnSeg[fam] || 0) + n;
    var k = 'B' + fam + (op || cls) + pauseKey(s); if (!s.noted[k]) { s.noted[k] = 1; log(s, 'burn', fam + (op ? ' (' + op + ')' : '') + ': +' + Math.round(n * 1000) / 1000 + ' evidence burned this tick (' + what + ').'); }
  }
  /** The burn rate of the present state, in evidence per tick, as a stat: the clock (1 / scrubN) plus every burn family working now (FIXER quiet-street scrub with SCORCH, DRAIN on units stalled in its zone, SMOKE, THERMITE, WIPE). A number about our side's present, never a finish tick. */
  function burnRate(s) {
    var b = burnFam(s), r = 1 / scrubN() + b.GUNNER + b.SAPPER + b.HACKER;
    s.insts.forEach(function (op) {
      if (!acts(s, op)) return; var oc = s.bonus[s.ops[op]] === 'OVERCLOCK' ? 1 + L.BONUS_SPEED : 1;
      if (s.cls[op] === 'FIXER' && onMine(s, op).length === 0) r += L.FIX_SCRUB * scorchX(s) * oc;
      s.stack[s.itype[op]].forEach(function (w) { if (w.fam === 'DRAIN') r += liveUnits(s).filter(function (u) { return u.seg !== null && mine(s, op).indexOf(u.seg) >= 0 && (u.stop > 0 || (s.blocks[u.seg] && u.prog >= segLen(s, u.seg))); }).length * w.str * hw(w) * L.DRAIN_EV; });
    });
    return r;
  }
  /** Burn progress in evidence (fractional): the clock plus everything the upgrades have added. */
  function burnProgress(s) { return Math.min(evPer(), s.tick / scrubN() + s.scrubBonus); }
  /** The tick of every wave (for the burn bar's marks). */
  function waveTicks() { return L.LAYOUTS[CURNAME].at.slice(); }
  function finish(s, kind) {
    var res;
    if (kind === 'arrive') { var arr = Object.keys(s.cacheArr).map(function (k) { return s.cacheArr[k]; }), lost = arr.reduce(function (a, x) { return a + x.lost; }, 0); res = { kind: 'arrive', win: false, tick: s.tick, lost: lost }; }
    else if (kind === 'timeout') res = { kind: 'timeout', win: false, tick: s.tick, lost: evPer() - scrubbed(s) };
    else res = { kind: kind, win: true, tick: s.tick, lost: 0 };
    s.result = res; s.phase = 'done'; closeSegment(s);
    log(s, 'end', kind === 'arrive' ? 'The ' + s.arriver + ' reaches the site at tick ' + res.tick + '. ' + res.lost + ' evidence unscrubbed comes off integrity.' : 'WON by ' + WIN_KINDS[kind] + ' at tick ' + res.tick + ': ' + (kind === 'burn' ? 'the burn finished before any corp unit reached the site.' : 'time ran out.'));
  }
  /** A slowed unit loses will for the slow it is under, once a tick per source, counter-weighted (a virus slow counts as the SAPPER's). */
  function slowDrain(s, u) {
    if (u.slowT === s.tick) return; u.slowT = s.tick;
    (s.slowSrc[u.id] || []).forEach(function (x) { if (u.broke) return; var e = slowOf(u, x.m), c = counter(s.itype[x.op], u.ct); drain(s, u, x.op, (1 - e) * L.WILL_TICK * c, c); });
    if (!u.broke && u.virus && u.virus.t > 0) { var c2 = counter('D', u.ct), e2 = slowOf(u, scaleSlow(tv(L.SLOW, u.virus.n, true), c2)); drain(s, u, u.virus.op, (1 - e2) * L.WILL_TICK * c2, c2); }
  }
  /** The drained share of the corp's total will (0..1): the will meter (informational: broken units are delay, never a win). */
  function drainedShare(s) { return s.willMax > 0 ? 1 - willMeter(s) / s.willMax : 0; }
  function step(s) {
    ensure(s); if (s.phase !== 'run') return;
    s.tick++; s.fired = []; s.acts = []; s.slow = {}; s.slowSrc = {}; s.hits = [];
    var stalledNow = {}, ctx = { thr: {} }, noted = s.noted = s.noted || {}, stallSum = 0, drainBy = {}, drains = [], refl = {};
    var plan = function (u) { if (!u.atSite && !u.out && !u.broke && u.seg === null) {
      var nb = u.noBack && u.noBack.node === u.node ? u.noBack.seg : null, p = routeBan(s, u.node, u.type, u.tg, nb), sp = spoofAt(s, u.node, u.type, u.tg, u.spoofed, p);
      if (sp) { u.spoofed[u.node] = 1; u.spoofTick = s.tick; u.noBack = { node: sp.to, seg: sp.seg }; s.curW = baseWedge(s, sp.op); credit(s, sp.op, 2); s.curW = null; s.spoofs = (s.spoofs || 0) + 1; if (L.SPOOF_CD > 0) s.cd[sp.op].SP = L.SPOOF_CD;
        s.fired.push({ op: sp.op, fam: 'SPOOF', card: 'BASE', str: 0 }); s.firedLog.push({ tick: s.tick, op: sp.op, fam: 'SPOOF', card: 'BASE' }); s.acts.push({ op: sp.op, fam: 'SPOOF', segs: [sp.seg] });
        log(s, 'fire', label(s, sp.op) + ' [JACK] SPOOF: ' + u.type + ' #' + u.id + ' reaches node ' + u.node + ' and is sent down ' + sp.seg + ' to node ' + sp.to + ' instead of ' + segBetween(u.node, p[1]) + ' (' + (sp.extra >= 0 ? '+' : '') + sp.extra + ' ticks on its way).'); u.seg = sp.seg; u.to = sp.to; }
      else { u.seg = segBetween(u.node, p[1]); u.to = p[1]; }
      u.prog = 0; u.stall = 0; } };
    s.units.forEach(function (u) { if (u.broke && !u.out) retreat(s, u); });
    s.units.forEach(plan);
    s.insts.forEach(function (op) {
      Object.keys(s.cd[op]).forEach(function (k) { if (s.cd[op][k] > 0) s.cd[op][k]--; });
      var before = {}, oc = acts(s, op) && s.bonus[s.ops[op]] === 'OVERCLOCK'; Object.keys(s.cd[op]).forEach(function (k) { before[k] = s.cd[op][k]; });
      if (!acts(s, op)) return;
      [baseWedge(s, op)].concat(s.stack[s.itype[op]]).forEach(function (w) { s.curW = w; var res = EFF[w.fam](s, op, w, ctx); if (!res) return;
      s.fired.push({ op: op, fam: w.fam, card: w.card, str: w.str }); s.firedLog.push({ tick: s.tick, op: op, fam: w.fam, card: w.card }); s.acts.push({ op: op, fam: w.fam, segs: res.segs });
      if (oc) Object.keys(s.cd[op]).forEach(function (k) { if (s.cd[op][k] > (before[k] || 0)) s.cd[op][k] = Math.max(1, Math.round(s.cd[op][k] * (1 - L.BONUS_SPEED))); });
      var nk = op + w.fam + pauseKey(s);
      if (res.text) log(s, 'fire', label(s, op) + ' [' + w.card + ', ' + w.fam + ' ' + w.str + '] ' + res.text + '.'); else if (res.note && !noted[nk]) { noted[nk] = 1; log(s, 'fire', label(s, op) + ' [' + w.card + ', ' + w.fam + ' ' + w.str + '] ' + res.note + '.'); }
      }); s.curW = null;
    });
    s.insts.forEach(function (op) {
      if (!acts(s, op)) return; s.stack[s.itype[op]].forEach(function (w) {
      if (w.fam === 'REFLECT') mine(s, op).forEach(function (sg) { var rec = tv(L.REFLECT_REC, w.str, true) * hw(w); if (!refl[sg] || rec > refl[sg].rec) refl[sg] = { rec: rec, op: op, w: w }; });
      else if (w.fam === 'DRAIN') { var dk = op + '#' + w.uid; drains.push({ key: dk, op: op, w: w }); drainBy[dk] = {}; }
      });
    });
    var inDrain = function (u) { drains.forEach(function (d) { if (mine(s, d.op).indexOf(u.seg) >= 0) drainBy[d.key][u.id] = 1; }); };
    s.units.forEach(function (u) {
      plan(u); if (u.atSite || u.out || u.broke) return;
      if (u.mark > 0) u.mark--; if (u.virus && u.virus.t > 0) u.virus.t--; if (u.hotTick !== s.tick) { u.hot = 0; u.hotSeg = null; }
      var len = segLen(s, u.seg);
      if (u.stop > 0) { stallSum += 1; inDrain(u); var sb = u.stopBy || null, sc = sb ? counter(s.itype[sb], u.ct) : 1; drain(s, u, sb, L.WILL_TICK * sc, sc); if (u.broke) return; u.stop--; if (u.stop === 0) { u.pinned = false; var jm = u.jamStop; u.jamStop = 0; if (jm && chainPin(s, u)) return; replan(s, u); } return; }
      if (u.prog < len) {
        var m = 1; (s.slow[u.id] || []).forEach(function (x) { m *= slowOf(u, x); });
        if (u.virus && u.virus.t > 0) { var vm = slowOf(u, scaleSlow(tv(L.SLOW, u.virus.n, true), counter('D', u.ct))); m *= vm; credit(s, 'SAPPER', 1 - vm); }
        slowDrain(s, u); if (u.broke) return;
        stallSum += Math.max(0, 1 - m); u.prog = Math.min(len, u.prog + uRate(u) * m);
      }
      if (u.prog >= len) {
        if (s.blocks[u.seg]) {
          var hm = 1; (s.slow[u.id] || []).forEach(function (x) { hm *= slowOf(u, x); });
          stalledNow[u.seg] = (stalledNow[u.seg] || 0) + breachOf(s, u.type) * hm / bf(s, u); u.stall++; stallSum += 1; inDrain(u); slowDrain(s, u); if (u.broke) return; var wb = s.blocks[u.seg], wc = counter('D', u.ct); drain(s, u, wb.inst || wb.op, L.WILL_TICK * wc, wc); if (u.broke) return;
          if (u.stall === 1) { log(s, 'stall', u.type + ' #' + u.id + ' stops at the barricade on ' + u.seg + '.'); if (ghosted(s, u.seg)) comboFire(s, 'GHOST', u.seg, 'G' + u.seg + pauseKey(s), 'the barricade on ' + u.seg + ' is spoofed: the corp nav walked into it.'); }
        } else if (u.to === (u.tg === undefined ? CACHES[0] : u.tg) && s.tick <= arrMinTick()) { /* FIRST_ARRIVAL_MIN: it waits one street short of the site until the second pause */ } else { u.node = u.to; u.seg = null; u.to = null; if (u.node === (u.tg === undefined ? CACHES[0] : u.tg)) { u.tg = u.node; u.atSite = true; if (s.arrival === null) { s.arrival = s.tick; s.arriver = u.type + ' #' + u.id; }
          if (!s.cacheArr[u.tg]) s.cacheArr[u.tg] = { tick: s.tick, lost: evPer() - scrubbedAt(s, s.tick), by: u.type + ' #' + u.id }; } }
      }
    });
    Object.keys(stalledNow).sort().forEach(function (sg) {
      var b = s.blocks[sg], hit = stalledNow[sg], fac = 1;
      if (refl[sg]) { var rf = refl[sg]; fac = 1 - rf.rec; s.curW = rf.w; credit(s, rf.op, hit * rf.rec); s.curW = null; s.fired.push({ op: rf.op, fam: 'REFLECT', card: rf.w.card, str: rf.w.str }); s.firedLog.push({ tick: s.tick, op: rf.op, fam: 'REFLECT', card: rf.w.card }); s.acts.push({ op: rf.op, fam: 'REFLECT', segs: [sg] });
        var nk = 'REFLECT' + rf.op + pauseKey(s) + sg; if (!noted[nk]) { noted[nk] = 1; log(s, 'fire', label(s, rf.op) + ' [' + rf.w.card + ', REFLECT ' + rf.w.str + '] the barricade on ' + sg + ' repairs ' + Math.round(rf.rec * 100) + '% of every hit it takes.'); } }
      b.dmg += hit * fac;
      if (blockRem(s, sg) <= 0) {
        if (!b.regrown && comboOn(s, 'REGROW', sg)) { var nm = Math.max(1, Math.ceil(b.max * L.REGROW * L.COMBO_X)); s.blocks[sg] = { dmg: 0, max: nm, src: b.src, op: b.op, opn: b.opn, type: b.type, hidden: b.hidden, virus: b.virus, inst: b.inst, regrown: 1 }; credit(s, 'SAPPER', nm);
          comboFire(s, 'REGROW', sg, 'R' + sg + s.tick, 'the barricade on ' + sg + ' rebuilds once (' + nm + ' ticks).'); }
        else { delete s.blocks[sg]; s.broken[sg] = s.tick; log(s, 'break', 'The barricade on ' + sg + ' is broken.');
          if (b.virus) liveUnits(s).forEach(function (u) { if (u.seg === sg && u.prog >= segLen(s, sg)) { u.virus = { t: L.VIRUS_TICKS, n: b.virus, op: b.inst }; log(s, 'virus', u.type + ' #' + u.id + ' leaves the VIRUS barricade infected.'); } }); }
      }
    });
    drains.forEach(function (d) { var op = d.op, dn = Object.keys(drainBy[d.key]).length, w = d.w; if (dn > 0) { var dv = dn * w.str * hw(w) * L.DRAIN_EV; addBurn(s, 'FIXER', 'DRAIN', dv, op, dn + ' stalled unit' + (dn === 1 ? '' : 's') + ' in its zone'); s.fired.push({ op: op, fam: 'DRAIN', card: w.card, str: w.str }); s.firedLog.push({ tick: s.tick, op: op, fam: 'DRAIN', card: w.card }); s.acts.push({ op: op, fam: 'DRAIN', segs: [] });
    } });
    var bfm = burnFam(s); OPR.forEach(function (c) { if (bfm[c]) addBurn(s, c, BURN_OF[c], bfm[c], null, bfm.n[c] + ' ' + BURN_WHAT[c] + (bfm.n[c] === 1 ? '' : 's')); });
    s.stallTotal += stallSum; s.will = willMeter(s);
    if (scrubbed(s) >= evPer()) return finish(s, 'burn');
    if (Object.keys(s.cacheArr).length >= CACHES.length) return finish(s, 'arrive');
    if (s.tick >= L.MAX_T) return finish(s, 'timeout');
    if (s.squadNext < nWaves() && s.tick >= waveAt(s.squadNext)) return spawnSquad(s);
  }
  /** Leave the pause and run until the next squad appears or the raid ends. */
  function resume(s) { if (s.phase === 'plan') { if (!s.decided) { var a = s.noPicks ? null : autoPick(s); if (a) pick(s, a.id); else skip(s); } begin(s); } var g = 0; while (s.phase === 'run' && g++ < 2000) step(s); }
  /** The result if you act no more (bots and tests only: the page never shows it). */
  function outcome(s) { var c = clone(s); if (c.phase === 'setup') { var r = startRaid(c); if (r) return null; } while (c.phase !== 'done') resume(c); return c.result; }
  /** The raid played from a script: {setup: [[block, class], ...], pauses: [{pick: 0..2 (offer index), skip: true, reroll: true, moves: [[id, block], ...], walls: [[id, seg], ...]}, ...]}. A pause with none of these takes the default pick. */
  function playScript(seed, script, decks, opts) {
    var s = newRaid(seed, decks, opts), i = 0; (script.setup || []).forEach(function (x) { place(s, x[0], x[1]); }); (script.setupMoves || []).forEach(function (m) { move(s, m[0], m[1]); }); startRaid(s);
    while (s.phase !== 'done') { var st = (script.pauses || [])[i++] || {}; if (st.reroll) reroll(s); if (st.pick !== undefined && s.offers[st.pick]) pick(s, s.offers[st.pick].id); (st.moves || []).forEach(function (m) { move(s, m[0], m[1]); }); (st.walls || []).forEach(function (m) { setWall(s, m[0], m[1]); }); resume(s); }
    return s;
  }
  function segInfo(s, sg) { var b = s.blocks[sg]; return { block: blockRem(s, sg), hidden: !!(b && b.hidden), src: b ? b.src : '', broken: !!s.broken[sg], alley: SEGBY[sg].alley, combo: s.comboAt[sg] && s.tick - s.comboAt[sg].tick <= 2 ? s.comboAt[sg].name : '' }; }

  // ---- the deckbuilding layer: after a raid, take 1 of 3 cards into an operative's deck or remove one card ----
  function newDraft(seed, round) {
    var d = { seed: seed, round: round, actions: L.DRAFT_ACTIONS, offers: {}, log: [] };
    OPR.forEach(function (op, oi) {
      var pool = CARD_LIST.filter(function (c) { return c.cls === OPS[op].cls; }).sort(function (a, b) { return a.id < b.id ? -1 : 1; }), out = [];
      for (var j = 0; j < 3; j++) { var tot = 0; pool.forEach(function (c) { tot += L.DRAFT_W[c.rar]; }); var x = hrand(seed, 500 + round, oi, j) * tot, k = 0; while (k < pool.length - 1 && x >= L.DRAFT_W[pool[k].rar]) { x -= L.DRAFT_W[pool[k].rar]; k++; } out.push(pool[k].id); pool.splice(k, 1); }
      d.offers[op] = out;
    });
    return d;
  }
  function draftTake(d, decks, op, id) {
    if (d.actions <= 0) return 'No draft action left this round.'; if (d.offers[op].indexOf(id) < 0) return 'That card is not on offer.'; if (decks[op].length >= L.DECK_MAX) return op + '\'s deck is full (' + L.DECK_MAX + ' cards): remove a card first.';
    decks[op].push(id); d.actions--; d.log.push(op + ' takes ' + id + ' (' + CARDS[id].fam + ', ' + CARDS[id].rar + ').'); return '';
  }
  function draftRemove(d, decks, op, idx) {
    if (d.actions <= 0) return 'No draft action left this round.'; if (decks[op].length <= L.DECK_MIN) return op + '\'s deck cannot go under ' + L.DECK_MIN + ' cards.';
    if (!(idx >= 0 && idx < decks[op].length)) return 'No such card.'; var id = decks[op].splice(idx, 1)[0]; d.actions--; d.log.push(op + ' removes ' + id + ' (' + decks[op].length + ' cards left to draw offers from).'); return '';
  }
  /** Chance that a drawn deck card is of a family (what thinning changes). */
  function odds(deck, fam) { var n = 0; deck.forEach(function (id) { if (CARDS[id].fam === fam) n++; }); return n / deck.length; }

  var API = {
    LEVERS: L, BASE_L: BASE_L, OPR: OPR, OPS: OPS, UT: UT, SQUAD_TYPES: SQUAD_TYPES, TYPE_NAME: TYPE_NAME, TYPE_LETTERS: TYPE_LETTERS, BEATS: BEATS, FAMILIES: FAMILIES, FAMILY_ORDER: FAMILY_ORDER, CARDS: CARDS, CARD_LIST: CARD_LIST, STARTER: STARTER, COMBOS: COMBOS, COMBO_PAIRS: COMBO_PAIRS, COMBO_BLURB: COMBO_BLURB, EFF: EFF, WIN_KINDS: WIN_KINDS,
    SEGS: SEGS, SEGBY: SEGBY, ADJ: ADJ, BLOCKSEGS: BLOCKSEGS, SEGBLOCKS: SEGBLOCKS, ALLEYS: ALLEYS, CACHES: CACHES, FRONTS: FRONTS, ENTRIES: ENTRIES, BRIDGES: BRIDGES,
    LAYOUT_NAMES: LAYOUT_NAMES, LAYOUT_DEFS: LAYOUT_DEFS, COMMANDERS: COMMANDERS, CMD_INFO: CMD_INFO, BONUS_INFO: BONUS_INFO,
    useLayout: useLayout, nWaves: nWaves, waveAt: waveAt, scrubN: scrubN, commanderOf: commanderOf, lockClassAt: lockClassAt, owSpotAt: owSpotAt, inOverwatch: inOverwatch, decoyEntryAt: decoyEntryAt, bonusRooftops: bonusRooftops, validBlock: validBlock, setCommander: setCommander, cmdNote: cmdNote, breachOf: breachOf, drainedShare: drainedShare, unitWill: unitWill, burnRate: burnRate, burnProgress: burnProgress, waveTicks: waveTicks, scrubNOf: scrubNOf, burnFam: burnFam, curPause: curPause,
    squadType: squadType, squadTypes: squadTypes, briefing: briefing, counter: counter, dominant: dominant, unitCt: unitCt,
    totalLevels: totalLevels, starterDecks: starterDecks, fullDecks: fullDecks, BURN_FAMS: BURN_FAMS, newRaid: newRaid, clone: clone, undo: undo, place: place, unplace: unplace, startRaid: startRaid, move: move, setWall: setWall, wallsOf: wallsOf, plantWalls: plantWalls, squadRoutes: squadRoutes, setSpoof: setSpoof, spoofAt: spoofAt, planPath: planPath, leadUnit: leadUnit, unhinderedInfo: unhinderedInfo, isFinalPush: isFinalPush, entryPool: entryPool, arrMinTick: arrMinTick, statText: statText, stackAfter: stackAfter, tv: tv, speedOf: speedOf, uRate: uRate, NOS: NOS, baseWedge: baseWedge, squadSize: squadSize, CLASS_TYPE: CLASS_TYPE, TYPE_CLASS: TYPE_CLASS, BASEFAM: BASEFAM, BASE_BLURB: BASE_BLURB, spin: spin, entriesAt: entriesAt, drawOffers: drawOffers, autoPick: autoPick, pick: pick, skip: skip, reroll: reroll, rerollsLeft: rerollsLeft, give: give, famCount: famCount, hasFam: hasFam, rebuild: rebuild, combosLive: combosLive, liveCombos: liveCombos, comboStreets: comboStreets, comboStatus: comboStatus, densest2x2: densest2x2, COMBO_SIG: COMBO_SIG, RANK: RANK, begin: begin, step: step, resume: resume, outcome: outcome, playScript: playScript,
    refresh: refresh, ringOfType: ringOfType, placed: placed, mine: mine, zoneOf: zoneOf, shared: shared, acts: acts, comboOn: comboOn, shielded: shielded,
    route: route, routeOf: routeOf, routeTicks: routeTicks, liveUnits: liveUnits, segBetween: segBetween, adjacentSegs: adjacentSegs, nid: nid, nrc: nrc, segInfo: segInfo, scrubbed: scrubbed, scrubbedAt: scrubbedAt, evPer: evPer, utRate: utRate, utBreach: utBreach, segLen: segLen, blockRem: blockRem, ghosted: ghosted,
    willMeter: willMeter, beaterClass: beaterClass, resistClass: resistClass, unitStatus: unitStatus, newDraft: newDraft, draftTake: draftTake, draftRemove: draftRemove, odds: odds, hrand: hrand, onMine: onMine, closeSegment: closeSegment, genDistrict: genDistrict };
  // the layout-dependent numbers are live (they change when another layout becomes current)
  ['R', 'SITE', 'NB', 'NBC', 'RIVER_ROW'].forEach(function (k) { Object.defineProperty(API, k, { enumerable: true, get: function () { return ({ R: R, SITE: SITE, NB: NB, NBC: NBC, RIVER_ROW: RIVER_ROW })[k]; } }); });
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.RG = API;
})(typeof window !== 'undefined' ? window : this);
