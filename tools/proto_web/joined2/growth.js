// What a campaign grows by (J2.7): every number and every line of the netrun tiers, Heat, levels, raid lines, stickers and the HQ, in one table. No rules here: joined.js and raid_rules.js read it.
'use strict';
(function (root) {
  const G = {
    // ---- the shape ----
    /** Heat a netrun adds, won or lost, by tier; retake: a site you had and lost, a tier 1 netrun. */
    HEAT: { 1: 7, 2: 8, 3: 10, retake: 12 },
    /** The netrun that takes Heat over one of these draws that raid. Past the last one every netrun draws a raid of the last kind. */
    LINES: [25, 50, 75, 100],
    /** Netruns won that open the next tier; HQ: tier 2 netruns won that open the corp HQ. */
    OPEN2: 2, OPEN3: 3, HQ: 3,
    /** What every city has to offer, or another is drawn: districts by tier (tier 3 exactly so many), and so many of tier 1 and 2 that can be reached in that order. SIZE: the smallest district a netrun goes to. JITTER: blocks by which the way to your HQ may be off when tiers are given out. */
    CITY: { T1: 2, T2: 3, T3: 5, REACH1: 2, REACH2: 3, SIZE: 4, JITTER: 3, STEP: 1000, TRIES: 60 },
    /** Upgrades a won netrun pays, by tier; a raid is HARD when a netrun of this tier or higher draws it (the last kind always is); evidence more in each raid after the first of the last kind. */
    UPGRADES: { 1: 0, 2: 1, 3: 1 }, HARD_FROM: 2, MORE_EVIDENCE: 12,
    /** The chance that one of the netruns on offer brings a recruit, with a place free. */
    RECRUIT: 0.5,
    // ---- levels ----
    MAX_LEVEL: 5, OFFERS: 3, MINORS: 2, LEVELS_WON: 1,
    // ---- raid lines: their numbers ----
    LINE: { CQB: 8, SHRAPNEL: 8, SHRAPNEL_GIFT: 2, W_WRECK: 5, RANGEFINDER: 1, RANGE_LONG: 5, W_DEADSHOT: 8, VETHANDS: 5, SWARMTAC: 5, STATIC: 9, W_GHOST: 3, W_FOREMAN: 6, OVERSEER: 4, HAGGLE: 25, QUICK: 1, SCOPE: 1, SCOPE_GIFT: 4, COMBO: 4, EXEC: 8, OVERRIDE: 8, PIERCE: 1, PIERCE_LONG: 7, AP: 12, RESON: 8, RESON_US: 3, FORT: 5, HEAD: 30, HOLSTER: 3, PACK: 1, TRAINER: 1, TRAINER_WALL: 1, PACK_PLAY: 1, MENDER: 10, BANK: 25 },
    /** For measurements only: talents that do nothing on the street, or nothing in a raid. 'all', or a list of them; null in the game. */
    MUTE: { street: null, raid: null },
    // ---- what talents do on the street that the engine does not know (J2.7) ----
    /** TRAINER: levels more for everybody who helps; MENDER: health after every fight won, on the street's finer scale (27 to 33); BANK: credits after every fight won; CARD: the one signature card of each class, by its family (J2.12): in every starter deck, and what a level 2 talent changes. EXEC_CARD: health more at which EXECUTIONER takes a wedge in a fight of its own family (3 in the engine for the four-wedge page, 0 here: 2 health or less for everybody). */
    ON_STREET: { TRAINER: 1, MENDER: 4, BANK: 3, CARD: { GUNNER: 'chain', SAPPER: 'splash', HACKER: 'disable', FIXER: 'block' }, EXEC_CARD: 0 },
    // ---- what minors do in a raid (J2.7): a few small effects, by kind; several of a kind add up ----
    SMALL: { JAM: { n: 5, name: 'JAM', say: n => 'JAM holds ' + n + (n === 1 ? ' step' : ' steps') + ' longer here.' }, FOAM: { n: 5, name: 'FOAM', say: n => 'FOAM holds ' + n + (n === 1 ? ' step' : ' steps') + ' longer here.' }, FIRE: { n: 6, name: 'CAR FIRE', say: n => 'CAR FIRE burns ' + n + (n === 1 ? ' step' : ' steps') + ' longer here.' }, DARK: { n: 5, name: 'BLACKOUT', say: n => 'BLACKOUT lasts ' + n + (n === 1 ? ' step' : ' steps') + ' longer here.' }, TRUCK: { n: 3, name: 'TRUCK', say: n => 'A truck needs ' + n + (n === 1 ? ' step' : ' steps') + ' longer for a roadblock here.' }, DMZ: { n: 3, name: 'DMZ', say: n => n + ' more ' + (n === 1 ? 'piece' : 'pieces') + ' may go in the DMZ here.' } },
    /** Which of them each minor has: the one that is most like what it does on the street. */
    MINOR_RAID: { SHOT: 'JAM', W_TRACER: 'JAM', SIGNAL: 'JAM', W_SPIKE: 'FOAM', W_EDGE: 'FOAM', STEADY: 'FOAM', DEEP: 'FOAM', W_ACID: 'FIRE', W_FUSE: 'FIRE', REDLINE: 'FIRE', SHORTF: 'FIRE', STAR: 'DARK', SKEET: 'DARK', DMG: 'DARK', W_PATCH: 'TRUCK', W_SANDBAG: 'TRUCK', TANK: 'TRUCK', REACH: 'DMZ', W_RIG: 'TRUCK', FRESH: 'DARK', FAR: 'JAM', RETOOL: 'FIRE', W_RELAY: 'DMZ', W_TRIGGER: 'DMZ', W_TILL: 'DMZ' },
    // ---- the site lock and the help at the runner's back (J2.6) ----
    /** Heat for pulling somebody out of the site they are locked at: the first time after a raid, the second, every later one. */
    PULL_OUT: [16, 24, 32],
    /** What somebody who does not run does for the runner, by class and level 1 to 5: GUNNER damage, SAPPER a charge, HACKER JAM, FIXER block. TIMES: how often in a fight, by level; REST: for how many of the runner's fights they rest after a fight they helped in, by level (2: used in fight 1, back in fight 4; J2.9); WIDE: from the level with a 1 on it also does it to the next wedge of the same side to the left and to the right. */
    HELP: { GUNNER: [6, 15, 24, 33, 42], SAPPER: [9, 20, 32, 42, 52], HACKER: [3, 5, 6, 8, 9], FIXER: [6, 16, 28, 40, 52], TIMES: [1, 1, 1, 1, 1], REST: [2, 2, 2, 2, 2], WIDE: { HACKER: [0, 0, 1, 1, 1], FIXER: [0, 0, 1, 1, 1] } },
    // ---- ground lost hurts (J2.9) ----
    /** Health every wedge costs that the corp takes from the runner, in whatever way: broken, claimed, revived, billed. 0 = the old rule: 1 for a wedge that is broken, nothing for one an enemy's rule turns over. */
    WEDGE_COST: 2,
    /** Shields (▮) everybody begins a fight with, before implants; each takes one lost wedge (J2.10: none, they are earned). */
    SHIELDS: 0,
    /** Shields LAST LINE gives at the start of every fight, on top of giving block when the last one goes (designer 2026-12-27). */
    LAST_LINE: 1,
    // ---- every bit of evidence counts (J2.10) ----
    /** Percent of a raid's full cost with nothing burned, at each mark of the evidence bar (66, 75, 83, 92% burned) and with all of it burned: a straight line between them. null = the old rule: a jump at every mark. */
    RAID_COST: [100, 75, 50, 25, 10, 0],
    // ---- the HQ between raids ----
    /** [price, more each time]; health one repair gives; health of the HQ behind each wedge of /root. */
    REPAIR: [15, 6], RECRUITING: [40, 25], HEAL: 5, WEDGES: 5, STICKERS: 3,
    /** The sticker numbers. */
    STICK: { OPEN: 1, BUDGET: 2, HARDLINE: 0.5, SAFEHOUSE: 5, ENTRENCH: 1 },
    // ---- balance levers, tuned in J2.4, J2.7 and J2.9 (README, Balance); NEUTRAL below puts them all to rest ----
    /**
     * By tier of a netrun, 4 is the corp HQ. health: more health for every corp wedge; damage: more damage for every attack of the enemy; energy: more energy for you in the first turn of each fight; faster: turns the enemy speeds up earlier;
     * start: share of their health somebody starts the street with; heal: more health from everything that heals on the way; elite: the chance of an elite, in percent, null = as the street has it.
     */
    STREET: { 1: { health: 1, damage: -1, energy: 1, faster: 0, start: 1, heal: 0, elite: null }, 2: { health: 5, damage: 0, energy: 0, faster: 0, start: 1, heal: 0, elite: null }, 3: { health: 9, damage: 1, energy: 0, faster: 0, start: 1, heal: 0, elite: null }, 4: { health: 14, damage: 1, energy: 0, faster: 0, start: 1, heal: 0, elite: null } },
    /** The boss of the corp HQ, all five alike: percent more health for everything of it, damage: more for each of its hits and for what its rule does. The numbers of tier 4 above are for the street before it only. */
    BOSS: { health: 0, damage: 1 },
    /** Single enemies, on top of the two above: {enemy: {health, damage, faster}}; for a boss health is percent, as above. */
    FOE: { autoclave: { health: 130, damage: 3 }, bloom: { health: 440, damage: 0 }, triage: { health: 10, damage: 1, hit: 11, rush: 4, mass: 4 }, informed: { health: 320, damage: 0 }, helix: { health: 210, damage: 0 }, nerve: { health: -2 }, transfusion: { health: -2, damage: -1 }, graft: { health: -2, damage: -1 }, pill: { health: -2 } },
    /** By kind of raid, first to last: troopers more in every group, trucks and bikes more, evidence more. PRICE: on everything credits buy, on the street and at the HQ. */
    WAVE: { TROOPERS: [0, 2, 3, 2], SPECIALS: [0, 2, 2, 2], EVIDENCE: [16, 62, 68, 56] }, PRICE: 1
  };
  /** Changes numbers for a measurement or a test: {'STREET.1.health': 2, 'WAVE.EVIDENCE': [0, 4, 0, 0]}. Before a campaign begins, never in the game. */
  G.set = o => { Object.keys(o || {}).forEach(k => { const l = k.split('.'), z = l.pop(); let at = G; l.forEach(x => { at = at[x] = at[x] || {}; }); at[z] = o[k] && typeof o[k] === 'object' ? JSON.parse(JSON.stringify(o[k])) : o[k]; }); return G; };
  /** Whether talent k is switched off there for a measurement. */
  G.muted = (where, k) => { const m = G.MUTE[where]; return !!m && (m === 'all' || m.includes(k)); };
  const PLAIN = { health: 0, damage: 0, energy: 0, faster: 0, start: 1, heal: 0, elite: null };
  /** Every balance lever at rest: the raids are then those of Slow Burn 13 and the fights those of the four-wedge page. For G.set in the tests. */
  G.TRIAGE = { hit: 5, trickle: 1, rush: 3, mass: 2 }; // TRIAGE with the levers at rest: what one TURN AWAY takes, patients a turn in phase 1, in a wave of phase 2, a turn in phase 3 (FOE.triage has the ones in play)
  const FLAT = v => [v, v, v, v, v];
  G.NEUTRAL = { HELP: { GUNNER: FLAT(4), SAPPER: FLAT(6), HACKER: FLAT(2), FIXER: FLAT(4), TIMES: FLAT(1), REST: FLAT(0), WIDE: {} }, WEDGE_COST: 0, SHIELDS: 2, LAST_LINE: 0, RAID_COST: null, STREET: { 1: PLAIN, 2: PLAIN, 3: PLAIN, 4: PLAIN }, BOSS: { health: 0, damage: 0 }, FOE: {}, WAVE: { TROOPERS: [0, 0, 0, 0], SPECIALS: [0, 0, 0, 0], EVIDENCE: [0, 0, 0, 0] }, PRICE: 1 };
  const L = G.LINE, steps = n => n + (n === 1 ? ' step' : ' steps'), blocks = n => n + (n === 1 ? ' block' : ' blocks');
  /** The signatures and majors in a raid. at: 'area' (only where its owner is posted, and in the DMZ beside it) or 'cell' (everywhere, as long as its owner is in the crew). gift: an extra piece that goes only there. */
  G.LINES_OF = {
    CQB: { name: 'CLOSE QUARTERS', cls: 'SAPPER', at: 'area', say: 'While they walk ' + L.QUICK + ' more roadblock a round may go up here, right at them too. Whoever stands beside one is held ' + steps(L.CQB) + '.' },
    SHRAPNEL: { name: 'SHRAPNEL', cls: 'SAPPER', at: 'area', gift: 'FIRE', say: L.SHRAPNEL_GIFT + ' more CAR FIRE, only here; and CAR FIRE burns ' + steps(L.SHRAPNEL) + ' longer here.' },
    W_WRECK: { name: 'WRECKER', cls: 'SAPPER', at: 'area', gift: 'WALL', say: L.W_WRECK + ' more roadblocks, only here.' },
    RANGEFINDER: { name: 'RANGE FINDER', cls: 'GUNNER', at: 'area', say: 'JAM reaches ' + blocks(L.RANGEFINDER) + ' further here and holds ' + steps(L.RANGE_LONG) + ' longer.' },
    W_DEADSHOT: { name: 'DEADSHOT', cls: 'GUNNER', at: 'area', say: 'JAM holds ' + steps(L.W_DEADSHOT) + ' longer here.' },
    VETHANDS: { name: 'VETERAN HANDS', cls: 'GUNNER', at: 'area', gift: 'JAM', say: L.VETHANDS + ' more JAM, only here.' },
    SWARMTAC: { name: 'SWARM TACTICS', cls: 'HACKER', at: 'area', say: 'FALSE ORDERS send them ' + blocks(L.SWARMTAC) + ' further here.' },
    STATIC: { name: 'STATIC BURST', cls: 'HACKER', at: 'area', say: 'BLACKOUT lasts ' + steps(L.STATIC) + ' longer here.' },
    W_GHOST: { name: 'GHOST', cls: 'HACKER', at: 'area', say: L.W_GHOST + ' more pieces may go in the DMZ here.' },
    W_FOREMAN: { name: 'FOREMAN', cls: 'FIXER', at: 'area', say: 'A truck needs ' + steps(L.W_FOREMAN) + ' longer for a roadblock here.' },
    OVERSEER: { name: 'OVERSEER', cls: 'FIXER', at: 'area', gift: 'COPY', say: L.OVERSEER + ' more copied traps, only here.' },
    HAGGLE: { name: 'HAGGLER', cls: 'FIXER', at: 'cell', say: L.HAGGLE + ' credits after each raid.' },
    QUICK: { name: 'QUICK DRAW', at: 'area', gift: 'WALL', say: L.QUICK + ' more roadblock, only here; and ' + L.QUICK + ' more a round may go up here while they walk.' },
    SCOPE: { name: 'LONG SHOT', at: 'area', gift: 'FOAM', say: L.SCOPE_GIFT + ' more FOAM, only here; and ' + L.SCOPE + ' more trap a round may go up here while they walk.' },
    COMBO: { name: 'CHAIN RUNNER', at: 'area', say: 'The first named combo here in each round brings ' + L.COMBO + ' roadblocks back to your hand.' },
    EXEC: { name: 'EXECUTIONER', at: 'area', say: 'What the named combos hold here is held ' + steps(L.EXEC) + ' longer.' },
    OVERRIDE: { name: 'OVERRIDE', at: 'area', say: 'When a BLACKOUT ends, whoever stands in it here is held ' + steps(L.OVERRIDE) + '.' },
    PIERCE: { name: 'OVERPENETRATION', at: 'area', say: 'FOAM reaches ' + blocks(L.PIERCE) + ' further here and holds ' + steps(L.PIERCE_LONG) + ' longer.' },
    AP: { name: 'AP ROUNDS', at: 'area', say: 'JAM holds a truck ' + steps(L.AP) + ' longer here.' },
    RESON: { name: 'RESONANCE', at: 'area', say: 'A trap here that catches ' + L.RESON_US + ' or more holds them ' + steps(L.RESON) + ' longer.' },
    FORT: { name: 'FORTIFIER', at: 'area', say: 'A truck needs ' + steps(L.FORT) + ' longer for a roadblock here.' },
    HEAD: { name: 'HEADHUNTER', at: 'area', say: 'The first unit that is taken out here in a raid pays ' + L.HEAD + ' credits.' },
    HOLSTER: { name: 'SECOND HOLSTER', at: 'area', gift: 'ANY', say: L.HOLSTER + ' more traps, only here, of any kind your crew brings.' },
    CROSS: { name: 'CROSS-TRAINED', at: 'area', say: 'The raid line of another signature too.' },
    PACK: { name: 'PACK RAT', at: 'cell', say: L.PACK + ' more card is dealt for each raid, and you may burn ' + (1 + L.PACK_PLAY) + ' of them in a raid.' },
    TRAINER: { name: 'TRAINER', at: 'cell', say: L.TRAINER_WALL + ' more roadblock in the first round, and ' + L.TRAINER + ' more upgrade to choose from.' },
    MENDER: { name: 'MENDER', at: 'cell', say: L.MENDER + '% HQ health after each raid.' },
    BANK: { name: 'BANKER', at: 'cell', say: L.BANK + ' credits after each raid.' }
  };
  G.SIGS = Object.keys(G.LINES_OF).filter(k => G.LINES_OF[k].cls); G.MAJORS = Object.keys(G.LINES_OF).filter(k => !G.LINES_OF[k].cls);
  /** The one signature card of each class as it comes, in one line. */
  G.CARD_WAS = { FOLLOWUP: 'If the target already has it, the action repeats once.', BLAST: '+1 for each wedge it reaches beyond the first, up to +3.', JAM: 'Its action puts JAM on whoever it reaches. A wedge with JAM skips its next action.', REFLECT: 'Defense that hits back: what block stops is returned.' };
  /** What each talent of level 2 makes of it (J2.12; the rules are in fw_talents.js). say: the card in one line; on: what stands by the four types of wedge, ATTACK, DEFEND, HEAL, STATUS, null = as it was. */
  G.CHANGED = {
    W_DEADSHOT: { card: 'FOLLOWUP', say: 'If the target already has it, the action repeats: all of it on the weakest wedge it reaches.', on: null },
    RANGEFINDER: { card: 'FOLLOWUP', say: 'If the target already has it, the action repeats on the wedges under the needles, however far.', on: null },
    VETHANDS: { card: 'FOLLOWUP', say: 'If the target already has it, the action repeats, and goes on as long as that is so: each time 1 weaker.', on: null },
    W_WRECK: { card: 'BLAST', say: 'Breaks the block of the corp wedges in reach and uses it. +1 for each wedge it reaches beyond the first, up to +3.', on: ['block → damage', 'block → block', 'block → heal', 'block → damage'] },
    SHRAPNEL: { card: 'BLAST', say: 'Goes off after the corp has acted, at every wedge that acted, however far.', on: ['who acted', 'who they hit', 'who they hit', 'who acted'] },
    CQB: { card: 'BLAST', say: 'Reaches both sides: its number is also block for your wedges in reach. +1 for each wedge it reaches beyond the first, up to +3.', on: ['+ your block', '+ damage', '+ block', '+ your block'] },
    STATIC: { card: 'JAM', say: 'Its action puts JAM on whoever it reaches. A JAM that made a wedge skip goes on to the next corp wedge.', on: ['add', 'JAM moves on', 'JAM moves on', 'double'] },
    SWARMTAC: { card: 'JAM', say: 'Its JAM makes no wedge skip. As long as it holds, every hit on that wedge does 2 more, as with MARK.', on: null },
    W_GHOST: { card: 'JAM', say: 'Its JAM makes no wedge skip: the next action of that wedge harms its own side, or helps yours.', on: null },
    W_FOREMAN: { card: 'REFLECT', say: 'What block stops is stored: the next action of that wedge is so much stronger.', on: ['own block', 'who it guards', 'spare heal', 'statuses too'] },
    OVERSEER: { card: 'REFLECT', say: 'Defense that hits back: statuses are returned as well as damage.', on: ['+ its statuses', 'both return', '+ statuses', 'both return'] },
    HAGGLE: { card: 'REFLECT', say: 'Nothing goes back: a wedge heals for as much as its block stops.', on: ['own block', 'who it guards', 'healed, too', 'statuses too'] }
  };
  /** Majors that are never offered, and why. */
  G.NOT_OFFERED = { LEARN: 'levels are given, not earned by running' };
  /** Minors that can be offered; the engine says what they do. LONG ARM only with a signature that has a reach. */
  G.MINOR = ['SHOT', 'REACH', 'W_ACID', 'W_TRACER', 'W_SPIKE', 'STAR', 'DMG', 'W_EDGE', 'W_FUSE', 'W_PATCH', 'SIGNAL', 'W_SANDBAG', 'W_RIG', 'TANK', 'SKEET', 'W_RELAY', 'W_TRIGGER', 'W_TILL', 'FRESH', 'FAR', 'REDLINE', 'STEADY', 'DEEP', 'RETOOL', 'SHORTF'];
  /** The engine's own words for these speak to whoever builds with it; the page says this instead. */
  const O = G.ON_STREET;
  G.STREET_SAY = { AFTER: 'What your DELAY wedges do again after the corp ignores block.', W_FUSE: 'What your DELAY wedges do again after the corp is +1.', I_FUSEWIRE: 'Your DELAY wedges act again before the corp\'s ATTACK wedges, not after them.', I_DEMOLITIONS: 'JAM does not stop what your DELAY wedges do again after the corp (the JAM stays on the wedge).', I_QUICKCHANGE: 'The first TURRET MODE, WALL MODE, SIGNAL MODE or FIELD MEDIC you play each turn draws 1.', TRAINER: 'Whoever helps you helps as if ' + O.TRAINER + (O.TRAINER === 1 ? ' level' : ' levels') + ' higher.', MENDER: 'After each fight won: health +' + Math.round(O.MENDER / 2) + '.', BANK: 'Each fight won pays ' + O.BANK + ' credits more.', HOLSTER: 'Your signature card always starts in your opening hand.', CROSS: 'One copy of another signature card joins your deck.', HEAD: 'The first wedge you take in each fight pays 3 credits.', W_TILL: '+1 credit for each fight won.', SHOT: 'The number on your signature card is +1.', REACH: 'Your signature card reaches 1 wedge further.', I_ROOTACCESS: 'JAM, BROWNOUT and SCRAMBLE draw 1.', I_DEEPWELL: 'Skip a card reward: your next fight starts with +2 energy.', get I_HAIRTRIGGER() { return '+1 energy on turn 1 of every fight; the first wedge you lose costs ' + 2 * (G.WEDGE_COST || 1) + ' health.'; }, I_RECLAIM: 'Retaking a wedge the corp took from you gives one shield (▮), once a fight.', I_BALLAST: 'One more shield (▮) in every fight.', I_LASTLINE: 'One more shield (▮) in every fight. When your last shield is lost, every wedge of yours gains 2 block, kept through the corp\'s next turn.' };
  /** Two things of one name: what each is called wherever it is shown. */
  G.NAMES = { perks: { I_BLOODBANK: 'RED RESERVE', I_CAPACITOR: 'STORAGE COIL', I_OVERSEER: 'CARETAKER', I_HOLLOWPOINT: 'FINISHER', W_SPIKE: 'BARBS', W_FUSE: 'SLOW MATCH', W_RELAY: 'HEAD START' }, enemies: { blood: 'BLOOD BANK', triage: 'TRIAGE' }, cards: { TRIAGE: 'FIRST AID', BLACKOUT: 'BROWNOUT' } };
  const T = G.STICK;
  /** The stickers for /root. */
  G.STICKER = {
    OPEN: { name: 'OPEN SOURCE', say: T.OPEN + ' more card to choose from at every reward on the street.' },
    SUPPLY: { name: 'SUPPLY LINES', say: 'Whoever goes on a netrun first picks 1 of 3 cards for their deck.' },
    BUDGET: { name: 'BLACK BUDGET', say: 'Everything at the HQ costs ' + T.BUDGET + ' credits less, at least 1.' },
    HARDLINE: { name: 'HARDLINE', say: 'HQ repairs cost half.' },
    EARLY: { name: 'EARLY WARNING', say: 'A raid shows all its groups from the start.' },
    LEAK: { name: 'LEAK', say: 'The map shows which enemies wait in each netrun.' },
    DISCIPLINE: { name: 'CELL DISCIPLINE', say: 'The first level you give somebody counts as two.' },
    BENCH: { name: 'DEEP BENCH', say: 'Recruits arrive with a level to spend.' },
    SAFEHOUSE: { name: 'SAFEHOUSE', say: 'Your crew may be ' + T.SAFEHOUSE + '.' },
    SCORCHED: { name: 'SCORCHED EARTH', say: 'A lost site always turns into DMZ, even with evidence left.' },
    ENTRENCH: { name: 'ENTRENCH', say: 'Keep ' + T.ENTRENCH + ' more best play after each raid.' },
    GHOST: { name: 'GHOST PROTOCOL', say: 'The first netrun after a raid adds no Heat, up to Heat ' + G.LINES[G.LINES.length - 1] + '.' }
  };
  /** What earns a sticker, once each. */
  G.MILESTONE = { first: 'the first netrun won', clean: 'the first raid with all evidence burned', tier2: 'three tier 2 netruns won', five: '5 levels given out', tier3: 'the first tier 3 netrun won' };
  if (typeof module === 'object' && module.exports) module.exports = G; else root.Growth = G;
})(typeof self !== 'undefined' ? self : this);
