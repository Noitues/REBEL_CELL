// Full tag and status sheet: the target vocabulary for four-wedge (designer 2026-12-04, via the port coordinator).
// Rows = every tag and status of tag template v1.2 (tags.json TS-A) plus what the StS family pass implies, mapped onto
// the twelve four-wedge families and proposed sub-families. Writes data/tag_status_sheet.json and .csv, and prints the
// gap summary. Usage: node tag_status_sheet.js <power_template dir>
const fs = require('fs');
const root = process.argv[2] || '.';

// Shared status reading (ruled four-wedge): a status card on a wedge of yours.
const SR = ['hits add it', 'allies it guards are immune to it', 'cleanses it', 'doubles it on foes'];
const SAME = x => [x, x, x, x];
// fw: EXISTS (in four-wedge as built, same name) | RENAME (in four-wedge under another name, or the template word changes)
//     | NEW (target, not built) | CUT (drop from the vocabulary) | RAID (raid-only; no netrun reading)
// tier: CORE (first Godot build) | EXP1 (each family's second sub-family) | EXP2 (later breadth) | RAID
// dep: what the row waits on (Q7 = misfit list ruling; M# = a misfit; AQ2 = audit v2 Q2, still open; JQ2 = StS pass Q2, being explained)
const F = (id, kind, fam, sub, plain, sts, read, mode, fw, tier, tpl, dep, note) =>
  ({ id, kind, family: fam, sub_family: sub, plain, sts, on_attack: read[0], on_defend: read[1], on_heal: read[2], on_status: read[3], mode, fw, tier, template: tpl || '', depends: dep || '', note: note || '' });
const NA = ['-', '-', '-', '-'];
const R = [];
const add = (...a) => R.push(F(...a));

// ---------- FAMILY TAGS (the tag every object of the family carries) ----------
const famRows = [
  ['VIRUS', 'CORRODE', 'counters that ripen on corp wedges'], ['DELAY', 'FUSE', 'later and bigger'], ['BLAST', 'BLAST', 'reach pays'],
  ['FOLLOW-UP', 'MOMENTUM', 'a wedge that does its job completely goes again'], ['HOT', 'SURGE', 'many actions, each better'],
  ['AIM', 'STEER', 'the needles: what counts twice and where'], ['MARK', 'HUNT', 'the target takes more'], ['JAM', 'JAM', 'their action shrinks or stops'],
  ['HAYWIRE', '', 'their effects land on whoever is next to them'], ['REFLECT', 'GUARD', 'defense that stays and strikes back'],
  ['DRAIN', '', 'health is a weapon'], ['REWIRE', 'RIG', 'make a wedge something else']];
for (const [f, t, p] of famRows) add('FAM_' + f.replace('-', ''), 'FAMILY TAG', f, '-', p, '-', NA, 'BOTH', t ? 'RENAME' : 'EXISTS', 'CORE', t, '',
  t ? `template family ${t} becomes ${f}` : 'four-wedge family; new to the template');
add('FAM_FLOW', 'FAMILY TAG', 'POOL', 'ENERGY', 'energy and cost cuts (pool cards, no build)', 'Energy relics', NA, 'BOTH', 'RENAME', 'CORE', 'FLOW', '', 'template family FLOW becomes the ENERGY pool');
add('FAM_INTEL', 'FAMILY TAG', 'POOL', 'DRAW', 'draw and seeing ahead (pool cards, no build)', 'draw, Scry', NA, 'BOTH', 'RENAME', 'CORE', 'INTEL', '', 'template family INTEL becomes the DRAW pool');

// ---------- WEDGE TYPES ----------
for (const [w, p] of [['ATTACK', 'hits the nearest foe on each side for 1'], ['DEFEND', 'gives the nearest ally on each side 1 block'],
  ['HEAL', 'heals the nearest ally on each side 1'], ['STATUS', 'does nothing until it holds a status card']])
  add('WEDGE_' + w, 'WEDGE TYPE', 'BASIC', 'Wedge', p, 'card type', NA, 'NETRUN', 'EXISTS', 'CORE', 'segment_type', '', 'replaces the template segment types (CACHE, CORE, FIREWALL, ICE, NODE, RELAY, SPAWNER, TURRET)');

// ---------- STATUSES: harmful (land on a wedge; shared reading) ----------
add('VIRUS', 'STATUS', 'VIRUS', 'Tick', 'loses n when the turn ends, then n drops by 1; ignores block', 'Poison', SR, 'BOTH', 'EXISTS', 'CORE', 'INFECTED', '', 'raid: VIRUS damage type, DOT');
add('CORRODE', 'STATUS', 'VIRUS', 'Corrode', 'gains no block while corrode lasts (one effect, ruled 12-06)', 'Corrosion, Expose (removes block)', SR, 'BOTH', 'NEW', 'EXP1', 'CORRODE', '', 'answers block-heavy corps; gives VIRUS a second counter that is not damage');
add('BURN', 'STATUS', 'VIRUS', 'Burn', 'takes n each time it acts, then n drops by 1 (punishes acting, not waiting)', 'Constrict, Burn status card', SR, 'BOTH', 'NEW', 'EXP2', 'BURNING', '', 'raid: BURN damage type');
add('MARK', 'STATUS', 'MARK', 'Mark', 'the next n hits on it do +2', 'Mark (Watcher), Lock-On', SR, 'BOTH', 'EXISTS', 'CORE', 'MARKED', '', '');
add('EXPOSED', 'STATUS', 'MARK', 'Exposed', 'takes +1 from every source (hits, ticks, splash); n turns', 'Vulnerable', SR, 'BOTH', 'NEW', 'EXP1', 'EXPOSED', '',
  'the power card EXPOSED (a jammed wedge takes +1) is now SHORT CIRCUIT (four-wedge phase 0, v16)');
add('TRACED', 'STATUS', 'MARK', 'Mark', 'same as MARK', 'Tracking', NA, 'BOTH', 'CUT', '-', 'TRACED', '', 'template alias of MARKED');
add('JAM', 'STATUS', 'JAM', 'Jam', 'skips its next n actions', 'Stun', SR, 'BOTH', 'EXISTS', 'CORE', 'JAMMED', 'JQ2', 'the designer asked for more explanation of JAM\'s strength');
add('WEAKENED', 'STATUS', 'JAM', 'Weaken', 'its next n actions are -1 each (never below 0)', 'Weak', SR, 'BOTH', 'NEW', 'EXP1', 'WEAKENED', 'JQ2', 'the cheap, partial form StS uses most');
add('STUNNED', 'STATUS', 'JAM', 'Jam', 'acts once even under a needle', 'Stun (rare, costly)', NA, 'NETRUN', 'CUT', '-', 'STUNNED', '', 'cut 12-06: on a THREAT it is exactly JAM 1; BLACKOUT stays +1 jam on a THREAT (frozen rule 14)');
add('HAYWIRE', 'STATUS', 'HAYWIRE', 'Haywire', 'its next n actions land on both neighbors, whoever owns them', 'none (nearest: Thorns, Misery)', ['NOW card: on a corp wedge only', '-', '-', '-'], 'NETRUN', 'EXISTS', 'CORE', '', '', 'new state id for the template');
add('TOXIN', 'STATUS', 'DRAIN', 'Toxin', 'the next n heals that land on it are damage instead', 'none (anti-heal)', SR, 'NETRUN', 'NEW', 'EXP1', '', '', 'the designer\'s idea (12-03); answers PURGE WARD');
add('CORRUPTED', 'STATUS', 'HAYWIRE', 'Haywire', 'old RAM debuff', '-', NA, 'NETRUN', 'CUT', '-', 'CORRUPTED', '', 'retired with the old combat; HAYWIRE takes the hacked-wedge fantasy');
add('DRAINED', 'STATUS', 'POOL', 'ENERGY', 'energy drain on the holder', 'Waste Away', NA, 'RAID', 'RAID', 'RAID', 'DRAINED', '', 'no netrun reading (the corp has no energy)');
for (const [s, p, t] of [['SLOWED', 'moves slower', 'SLOWED'], ['FROZEN', 'cannot move or act for n ticks', 'FROZEN'], ['HELD', 'held in place', 'HELD'],
  ['PULLED', 'pulled toward a point', 'PULLED'], ['KNOCKED', 'pushed back', 'KNOCKED'], ['DISRUPTED', 'robot / vehicle / device stops a tick', 'DISRUPTED']])
  add(s, 'STATUS', s === 'PULLED' || s === 'KNOCKED' ? 'AIM' : 'JAM', 'Raid', p, '-', NA, 'RAID', 'RAID', 'RAID', t, '', 'raid unit state');

// ---------- STATES on your wedges (helpful) ----------
add('BLOCK', 'STATE', 'REFLECT', 'Keep', 'soaks damage; yours clears when the turn ends', 'Block', ['REFLECT: adds its block to the hit', 'gives it', '-', '-'], 'BOTH', 'EXISTS', 'CORE', 'GUARDED', '', '');
add('IMMUNE', 'STATE', 'REFLECT', 'Guard', 'one status cannot land on it (from the DEFEND reading)', 'Artifact', NA, 'BOTH', 'EXISTS', 'CORE', 'RESISTANT', '', 'template RESISTANT, ADAPT and ANTIVIRUS merge here');
add('FORTIFIED', 'STATE', 'REFLECT', 'Keep', 'its block does not clear', 'Barricade, Blur', NA, 'BOTH', 'RENAME', 'CORE', 'GUARDED (WALL)', '', 'BULWARK (all wedges) and FORTIFY (one wedge, one turn) already do it; the state gives it a name and a chip');
add('THORNS', 'STATE', 'REFLECT', 'Return', 'a wedge that hits it takes n', 'Thorns, Flame Barrier', ['-', 'allies it guards gain THORNS 1', '-', '-'], 'BOTH', 'NEW', 'EXP1', 'GUARDED (THORNS)', 'M5', 'absorbs PRIMED (12-06); four-wedge proposes the REFLECT guard grants it (one return rule, one sticker)');
add('PLATING', 'STATE', 'REFLECT', 'Keep', 'gains n block when the turn ends, then n drops by 1', 'Plating, Plated Armor', NA, 'BOTH', 'NEW', 'EXP2', 'GUARDED (PLATING)', 'AQ2', 'the minor RIG used PLATING as an opening bonus (audit Q2, open)');
add('GUARD', 'STATE', 'REFLECT', 'Guard', 'on the guard wedge: it takes the hits aimed at its neighbors', 'Intercept, Osty', NA, 'BOTH', 'NEW', 'EXP2', 'GUARDED', '', 'ruled 12-06: the effect sits on the guard card, one count on one wedge, no link between wedges (FOREMAN: guard covers neighbors)');
add('REGEN', 'STATE', 'DRAIN', 'Toxin', 'heals n when the turn ends, then n drops by 1', 'Regen', NA, 'BOTH', 'NEW', 'EXP2', '', '', 'TOXIN\'s opposite; a HEAL wedge holding it spreads it');
add('EMPOWERED', 'STATE', 'BASIC', 'Basics', 'its next action is +n (AMP as a state)', 'Vigor, Strength', NA, 'BOTH', 'RENAME', 'CORE', 'EMPOWERED', '', 'AMP is the card; the corp\'s enrage is EMPOWERED on its side');
add('HASTED', 'STATE', 'HOT', 'Count', 'acts n more times this turn (OVERCLOCK as a state)', 'Double Tap, Burst', NA, 'BOTH', 'RENAME', 'CORE', 'HASTED', '', 'OVERCLOCK is the card');
add('HOT', 'STATE', 'HOT', 'Ramp', 'each action after the first is +2, +3, +4', 'Rampage, Kingly Punch', SAME('same on all four'), 'NETRUN', 'EXISTS', 'CORE', '', '', 'signature');
add('LATE', 'STATE', 'DELAY', 'Late', 'acts once more in the late step, after the corp', 'none (ours)', SAME('same on all four'), 'NETRUN', 'RENAME', 'CORE', 'DELAYED', '', 'the DELAY buff; LATE names the state on the wheel');
add('CHARGED', 'STATE', 'DELAY', 'Charge', 'sits out now; its next action counts double (no number on the sticker)', 'Dark orb, The Bomb', ['sits out now, counts double next turn', 'same', 'same', 'same'], 'BOTH', 'RENAME', 'EXP1', 'CHARGED', '', 'TIME BOMB and DETONATE already do it; the state also lets the corp charge (two-sided delayed charges, ruled 11-30)');
add('PRIMED', 'STATE', 'REFLECT', 'Return', 'acts the moment a corp wedge hits it', 'Flame Barrier, Caltrops', NA, 'BOTH', 'CUT', '-', '', '', 'folded into THORNS 12-06: a nested action in the corp turn; THORNS already answers "hit me and pay"');
add('LOCKED_ON', 'STATE', 'AIM', 'Needle', 'counts as under a needle (acts twice)', 'Burst, Echo Form', SAME('same on all four'), 'NETRUN', 'EXISTS', 'CORE', '', '', 'the card LOCK-ON');
add('CONVERTED', 'STATE', 'REWIRE', 'Convert', 'acts as another wedge type this turn', 'stances', ['TURRET MODE', 'WALL MODE', 'FIELD MEDIC', 'SIGNAL MODE'], 'NETRUN', 'EXISTS', 'CORE', '', '', 'the four MODE cards; STAND DOWN converts a corp wedge');
add('SOLDERED', 'STATE', 'REWIRE', 'Solder', 'its conversion is permanent', 'Armaments, Forge', NA, 'NETRUN', 'CUT', '-', '', '', 'no per-wedge state since four-wedge v15: SOLDER (a power) changes the wedge\'s type for good; see the verb SOLDER');
add('COPYING', 'STATE', 'REWIRE', 'Mirror', 'acts as a copy of the wedge on its left', 'Dual Wield', NA, 'NETRUN', 'NEW', 'EXP2', '', '', 'MIRROR IMAGE (paper); renamed from MIRRORED, MIRROR is the guard flag (ruled 12-06, GQ2 A)');

// ---------- GUARD FLAGS (four-wedge as built: a DEFEND holding the card guards its allies until its side's next block reset or the spin) ----------
// Names proposed 12-06 (phase 0 follow-up); the stickers RFL, CTR, MIR already show on the wheel.
add('REFLECTING', 'STATE', 'REFLECT', 'Return', 'a guarded wedge sends the damage its block stopped back to the attacker', 'Reflect (Regent), Flame Barrier', ['-', 'REFLECT on a DEFEND gives it to the allies it guards', '-', '-'], 'NETRUN', 'RENAME', 'CORE', 'GUARDED (THORNS)', '', 'the "reflect guard" flag (sticker RFL); stays separate from THORNS until phase 2 (ruled 12-06, GQ1 A)');
add('COUNTER', 'STATE', 'REFLECT', 'Return', 'a corp wedge that hits a guarded wedge gets 1 jam', 'none', ['-', 'COUNTERMEASURE (DEFEND only)', '-', '-'], 'NETRUN', 'RENAME', 'CORE', '', 'M8, Q7', 'the "counter guard" flag (sticker CTR)');
add('MIRROR', 'STATE', 'REFLECT', 'Guard', 'a status aimed at a guarded wedge goes back to the sender', 'Artifact, reflected', ['-', '-', '-', 'REFLECT on a STATUS wedge'], 'NETRUN', 'RENAME', 'CORE', 'RESISTANT', '', 'the "mirror" flag (sticker MIR); the flag keeps the word (ruled 12-06, GQ2 A)');
add('LEECH', 'STATE', 'DRAIN', 'Drain', 'a guarded wedge restores health equal to the damage its block stopped', 'Reaper, lifesteal', ['-', 'DRAIN on a DEFEND gives it to the allies it guards', '-', '-'], 'NETRUN', 'RENAME', 'CORE', '', '', 'the "drain guard" flag (ruled 12-04)');

// ---------- WHEEL STATES (rules, not cards) ----------
add('THREAT', 'WHEEL STATE', 'AIM', 'Needle', 'a corp wedge under a needle: acts twice and adds the enemy\'s status', 'enemy intent', NA, 'NETRUN', 'EXISTS', 'CORE', '', '', 'needs a state id in the template');
add('UNDER_NEEDLE', 'WHEEL STATE', 'AIM', 'Needle', 'under a needle a wedge acts twice', 'Echo Form', NA, 'NETRUN', 'EXISTS', 'CORE', '', '', '');
add('JUST_TAKEN', 'WHEEL STATE', 'FOLLOW-UP', 'Spoils', 'changed sides this turn: 4 health, cleared, sits out until next turn', '-', NA, 'NETRUN', 'EXISTS', 'CORE', '', '', 'BREACH and NOW takes act at once');
add('REVEALED', 'WHEEL STATE', 'AIM', 'Spin', 'where the needles land next is shown', 'Scry, Frozen Eye', ['-', '-', '-', 'PROBE: shows the next spin'], 'BOTH', 'EXISTS', 'CORE', 'REVEALED', '', 'DEEP SCAN, PROBE; raid: a revealed unit');
add('ANCHORED', 'WHEEL STATE', 'AIM', 'Spin', 'the wheel does not turn this turn', '-', NA, 'NETRUN', 'EXISTS', 'CORE', 'HELD', '', 'the card ANCHOR');
add('LOW_HEALTH', 'FILTER', 'FOLLOW-UP', 'Repeat', 'a wedge at 2 or less (EXECUTIONER), 3 or less (HOLLOW POINT)', 'Fatal checks', NA, 'BOTH', 'EXISTS', 'CORE', 'LOW_HP', '', '');
add('HURT', 'FILTER', 'MARK', 'Mark', 'already hit this turn (HOLLOW POINTS)', '-', NA, 'BOTH', 'EXISTS', 'CORE', 'HURT', '', '');
add('SEALED', 'STATE', 'REFLECT', 'Guard', 'cannot be targeted', '-', NA, 'BOTH', 'CUT', '-', 'SEALED', '', 'an answer nothing reads; IMMUNE covers it');

// ---------- DAMAGE TAGS (on cards; minors add them, ruled "minors add tag interactions") ----------
add('DOT', 'DAMAGE TAG', 'VIRUS', 'Tick', 'the damage repeats each turn', 'Poison', NA, 'BOTH', 'RENAME', 'CORE', 'DOT', '', 'in a netrun DOT = it applies VIRUS');
add('SPREAD', 'DAMAGE TAG', 'VIRUS', 'Spread', 'when the holder breaks, its counter passes to its neighbors', 'Corpse Explosion', NA, 'NETRUN', 'RENAME', 'EXP1', '', '', 'the power CARRIER does it today');
add('EXPLOSIVE', 'DAMAGE TAG', 'BLAST', 'Splash', 'also touches the neighbors of each target', 'Cleave-style', NA, 'BOTH', 'RENAME', 'CORE', 'EXPLOSIVE', '', 'BLAST and FIRESTORM carry it');
add('LINE', 'DAMAGE TAG', 'BLAST', 'Line', 'continues past the target to the next corp wedge', 'Omnislice', NA, 'BOTH', 'RENAME', 'EXP1', 'LINE', '', 'the major OVERPENETRATION does it today');
add('CHAIN', 'DAMAGE TAG', 'FOLLOW-UP', 'Carry', 'what a target does not need moves on to the next', 'Omnislice', NA, 'BOTH', 'RENAME', 'CORE', 'CHAIN', '', 'CASCADE');
add('SPLIT', 'DAMAGE TAG', 'BLAST', 'Splash', 'its number is split between the target and one more in reach', 'Ricochet', NA, 'BOTH', 'NEW', 'EXP2', 'SPLIT', 'AQ2', 'proposed for the minor W_RELAY (audit Q2, open)');
add('INDIRECT', 'DAMAGE TAG', 'AIM', 'Target', 'reaches past position (the needled wedges, wherever they are)', '-', NA, 'BOTH', 'RENAME', 'CORE', 'INDIRECT', '', 'AIM');
add('DELAYED', 'DAMAGE TAG', 'DELAY', 'Late', 'lands later', 'The Bomb', NA, 'BOTH', 'RENAME', 'CORE', 'DELAYED', '', 'DELAY, TIME BOMB');
add('TRAP', 'DAMAGE TAG', 'REFLECT', 'Return', 'fires on contact', 'Caltrops', NA, 'BOTH', 'NEW', 'EXP2', 'TRAP', '', 'netrun form = THORNS (PRIMED folded in, 12-06); raid: mines');
add('PIERCE', 'DAMAGE TAG', 'VIRUS', 'Tick', 'ignores block', 'HP loss', NA, 'BOTH', 'RENAME', 'CORE', 'PIERCE', 'M10, Q7', 'VIRUS ignores block; AP ROUNDS gives it to every ATTACK wedge (misfit M10)');
add('AP', 'DAMAGE TAG', 'VIRUS', 'Tick', 'ignores armor', '-', NA, 'RAID', 'RAID', 'RAID', 'AP', '', 'raid armor; netrun has no armor, PIERCE covers it');
add('DISRUPT', 'DAMAGE TAG', 'JAM', 'Jam', 'stops it for an action', 'Stun', NA, 'BOTH', 'RENAME', 'CORE', 'DISRUPT', '', 'netrun reading = JAM 1');
add('KNOCKBACK', 'DAMAGE TAG', 'AIM', 'Spin', 'moves the target: in a netrun the wheel turns 1', '-', NA, 'BOTH', 'RENAME', 'CORE', 'KNOCKBACK', '', 'NUDGE');
add('SILENT', 'DAMAGE TAG', 'POOL', 'DRAW', 'no noise, no reveal', '-', NA, 'RAID', 'RAID', 'RAID', 'SILENT', '', 'stealth');

// ---------- DAMAGE TYPES ----------
for (const [t, f, s, n] of [['KINETIC', 'BASIC', 'Basics', 'plain damage'], ['ENERGY', 'BASIC', 'Basics', 'raid weapon type'], ['CRYO', 'JAM', 'Raid', 'raid: slows / freezes'], ['SONIC', 'BLAST', 'Splash', 'raid: area']])
  add('DT_' + t, 'DAMAGE TYPE', f, s, n, '-', NA, 'RAID', 'RAID', 'RAID', t, '', 'netrun damage has no type');
add('DT_BURN', 'DAMAGE TYPE', 'VIRUS', 'Burn', 'raid: sets BURNING; netrun: applies BURN', '-', NA, 'BOTH', 'NEW', 'EXP2', 'BURN', '', '');
add('DT_VIRUS', 'DAMAGE TYPE', 'VIRUS', 'Tick', 'raid: VIRUS damage; netrun: applies VIRUS', 'Poison', NA, 'BOTH', 'RENAME', 'CORE', 'VIRUS', '', '');

// ---------- KEYWORDS ----------
add('AREA', 'KEYWORD', 'BLAST', 'Area', 'reaches every wedge of a side', 'damage to ALL', NA, 'BOTH', 'NEW', 'CORE', 'AREA', '', 'v1.2 (audit Q5 A): TARGET ALL, FIRESTORM; combos read it, not names');
add('BLOODCOST', 'KEYWORD', 'DRAIN', 'Bloodcost', 'the wedge pays its own health (never integrity)', 'Hemokinesis, Offering', NA, 'NETRUN', 'NEW', 'CORE', '', '', 'OVERDRAW (built v12, Q5 agreed)');
add('EXHAUST', 'KEYWORD', 'POOL', 'JUNK', 'leaves the deck for the fight after use', 'Exhaust', NA, 'NETRUN', 'RENAME', 'CORE', 'EXHAUST', '', 'a played power already leaves the deck (frozen rule 4)');
add('INNATE', 'KEYWORD', 'POOL', 'DRAW', 'always in the opening hand', 'Innate', NA, 'NETRUN', 'NEW', 'EXP1', 'INNATE', '', 'the major SECOND HOLSTER');
add('RETAIN', 'KEYWORD', 'POOL', 'DRAW', 'stays in hand at turn end', 'Retain', NA, 'NETRUN', 'NEW', 'EXP2', 'RETAIN', '', '');
add('UNIQUE', 'KEYWORD', 'BASIC', 'Card', 'one copy per operative; never offered, never removed', '-', NA, 'NETRUN', 'RENAME', 'CORE', 'ONE_PER_CELL', '', 'signatures (ruled 12-04)');
add('JUNK', 'KEYWORD', 'POOL', 'JUNK', 'a junk card', 'Curse, Status', NA, 'NETRUN', 'NEW', 'EXP1', 'JUNK', '', 'DEAD CODE, GLITCH, BURN (ruled to stay cards)');
add('UNPLAYABLE', 'KEYWORD', 'POOL', 'JUNK', 'cannot be played', 'Unplayable', NA, 'NETRUN', 'NEW', 'EXP1', 'UNPLAYABLE', '', 'DEAD CODE');

// ---------- CARD KINDS and TARGETS ----------
for (const [k, p, t] of [['BUFF', 'sits on one of your wedges, used up when it acts', 'POS'], ['NOW', 'acts when played', 'ATTACK'], ['POWER', 'lasts the fight', 'POWER'],
  ['SIGNATURE', 'the operative\'s own card (its own band)', '']])
  add('KIND_' + k, 'CARD KIND', 'BASIC', 'Card', p, 'Skill / Attack / Power', NA, 'NETRUN', t ? 'RENAME' : 'EXISTS', 'CORE', t, '', t ? `template card_kind ${t} becomes ${k}` : '');
for (const [k, p, t] of [['OWN_WEDGE', 'one of your wedges (buffs)', 'OURS'], ['CORP_WEDGE', 'any corp wedge', 'CORP'], ['THREAT_WEDGE', 'a corp wedge under a needle', 'CORPV'],
  ['NEAR_NEEDLE', 'a wedge one step from a needle', 'ADJ'], ['NO_TARGET', 'none', 'NONE']])
  add('TG_' + k, 'TARGET', 'BASIC', 'Card', p, '-', NA, 'NETRUN', t ? 'RENAME' : 'EXISTS', 'CORE', t, '', '');
add('TG_ANY_WEDGE', 'TARGET', 'REWIRE', 'Convert', 'any wedge, yours or the corp\'s', '-', NA, 'NETRUN', 'EXISTS', 'CORE', '', '', 'WALL MODE (four-wedge v14)');
add('TG_WEAK_CORP_WEDGE', 'TARGET', 'FOLLOW-UP', 'Repeat', 'a corp wedge under 3 health', 'Fatal', NA, 'NETRUN', 'EXISTS', 'CORE', '', '', 'EXECUTE (four-wedge v14: takes it; the threshold is the config value execHp)');

add('TG_HAYWIRE_WEDGE', 'TARGET', 'HAYWIRE', 'Puppet', 'a haywire corp wedge', '-', NA, 'NETRUN', 'EXISTS', 'CORE', '', '', 'PUPPET');

// ---------- VERBS (what a family does; template v1.1 verbs where one exists) ----------
const verb = (id, fam, sub, p, sts, fw, tier, tpl, note) => add(id, 'VERB', fam, sub, p, sts, NA, 'NETRUN', fw, tier, tpl, '', note);
verb('TAKE', 'FOLLOW-UP', 'Spoils', 'a corp wedge at 0 changes sides', 'kill', 'EXISTS', 'CORE', 'CAPTURE', '');
verb('REPEAT', 'FOLLOW-UP', 'Repeat', 'the wedge acts once more', 'Replay', 'EXISTS', 'CORE', 'REPEAT', 'FOLLOW-UP, OVERCLOCK, needles');
verb('ACT_NOW', 'HOT', 'Fire now', 'a wedge does its action at once, outside the order', 'Evoke', 'EXISTS', 'CORE', '', 'FIRE NOW, DETONATE, PUPPET (corp wedge)');
verb('CLEANSE', 'BASIC', 'Wedge', 'removes a status (the HEAL reading)', 'Orange Pellets', 'EXISTS', 'CORE', 'CLEAR', '');
verb('DOUBLE', 'BASIC', 'Wedge', 'doubles a status on foes (the STATUS reading)', 'Catalyst', 'EXISTS', 'CORE', '', '');
verb('DRAIN', 'DRAIN', 'Drain', 'the action goes the other way: a heal hurts foes, a hit heals itself, block is taken', 'Reaper', 'EXISTS', 'CORE', '', 'the DRAIN signature');
verb('MOVE_STATUS', 'DRAIN', 'Drain', 'moves statuses from your wedges onto foes', '-', 'EXISTS', 'CORE', 'MOVE', 'DRAIN on STATUS');
verb('TURN_WHEEL', 'AIM', 'Spin', 'turns the wheel one step before SEND IT', '-', 'EXISTS', 'CORE', 'ADVANCE', 'NUDGE');
verb('CONVERT', 'REWIRE', 'Convert', 'the wedge acts as another type', 'stance change', 'EXISTS', 'CORE', '', 'the MODE cards; WALL MODE on a corp wedge (STAND DOWN is gone, v14)');
verb('SOLDER', 'REWIRE', 'Solder', 'the wedge\'s type changes for good', 'Armaments, Forge', 'EXISTS', 'CORE', '', 'SOLDER (rare power, v15): every MODE card on your wedges is permanent');
add('FRIENDLY_FIRE', 'DAMAGE TAG', 'HAYWIRE', 'Feedback', 'damage a corp wedge deals to a corp wedge', 'none', NA, 'NETRUN', 'EXISTS', 'CORE', '', '', 'FEEDBACK (+1) reads it');
add('HAYWIRE_SPREAD', 'COUNT', 'HAYWIRE', 'Feedback', 'haywire lasts 1 more action per corp wedge it damages', 'none', NA, 'NETRUN', 'NEW', 'EXP1', 'PER_COUNT', 'M22, Q7', 'the scaler HAYWIRE lacks');

// ---------- TRIGGERS (hooks) ----------
const trig = (id, fam, sub, p, sts, fw, tier, tpl, note) => add(id, 'TRIGGER', fam, sub, p, sts, NA, 'NETRUN', fw, tier, tpl, '', note);
trig('ON_SEND_IT', 'BASIC', 'Turn', 'when you press SEND IT', 'end turn', 'EXISTS', 'CORE', 'ON_TURN_END', '');
trig('ON_ACT', 'HOT', 'Count', 'when a wedge acts (count of actions)', 'on play', 'EXISTS', 'CORE', 'ON_PLAY', 'HOT and SALVO read it');
trig('ON_HIT', 'MARK', 'Mark', 'when a hit lands on a wedge', 'on attack', 'EXISTS', 'CORE', 'ON_HIT', '');
trig('ON_TAKE', 'FOLLOW-UP', 'Spoils', 'when you take a corp wedge', 'Fatal', 'EXISTS', 'CORE', 'ON_TAKE', 'SPOILS, BREACH, CHAIN RUNNER');
trig('ON_LOSE', 'REFLECT', 'Guard', 'when the corp takes one of your wedges', 'on HP loss', 'EXISTS', 'CORE', 'ON_LOSE', 'integrity pips');
trig('ON_LATE', 'DELAY', 'Late', 'the late step', '-', 'EXISTS', 'CORE', '', 'new trigger word');
trig('ON_TICK', 'VIRUS', 'Tick', 'when statuses tick', 'start of turn poison', 'EXISTS', 'CORE', 'ON_TICK', '');
trig('ON_SPIN', 'AIM', 'Spin', 'when the wheel turns', '-', 'EXISTS', 'CORE', 'ON_POINTER_LANDS', '');
trig('ON_BLOCKED', 'REFLECT', 'Return', 'when block stops a hit', 'Flame Barrier', 'EXISTS', 'CORE', 'ON_BLOCKED', 'REFLECT, THORN COAT');
trig('ON_CONVERT', 'REWIRE', 'Convert', 'when a wedge changes type', 'stance change', 'NEW', 'EXP1', '', 'REWIRE payoff hook (misfit M21)');
trig('ON_STATUS_APPLIED', 'MARK', 'Hub', 'when you put any status on a wedge', 'Sleight of Flesh', 'NEW', 'EXP1', 'ON_APPLY', 'the status hub (M2, M23)');
trig('ON_ASSIST_USED', 'POOL', 'Bench', 'when a bench assist is used', '-', 'NEW', 'EXP1', 'ON_ASSIST_USED', 'v1.2 netrun trigger');
trig('ON_NODE_ENTER', 'POOL', 'Street', 'entering a street node', '-', 'NEW', 'EXP1', 'ON_NODE_ENTER', 'v1.2 street trigger');
trig('ON_STREET_REWARD', 'POOL', 'Street', 'taking or skipping a reward', '-', 'NEW', 'EXP1', 'ON_STREET_REWARD', 'v1.2 street trigger');

// ---------- SCALERS / COUNTS that families read ----------
add('PER_STATUS_KIND', 'COUNT', 'MARK', 'Hub', '+n per different status on the target', 'Rend', NA, 'NETRUN', 'NEW', 'EXP1', 'PER_COUNT', 'M2, M23, Q7', 'the MARK signature major (+1 of each status) is built in draft 3');
add('PER_REACH', 'COUNT', 'BLAST', 'Splash', '+n per wedge reached beyond the first', 'per enemy', NA, 'NETRUN', 'EXISTS', 'CORE', 'PER_COUNT', '', 'BLAST');
add('PER_TAKE', 'COUNT', 'FOLLOW-UP', 'Spoils', 'per wedge taken this turn / fight', 'Fatal', NA, 'NETRUN', 'EXISTS', 'CORE', 'PER_COUNT(takes)', '', 'SPOILS, MOMENTUM CELL');
add('PER_HEALTH_PAID', 'COUNT', 'DRAIN', 'Bloodcost', 'per health your wedges paid this turn', 'Rupture', NA, 'NETRUN', 'NEW', 'EXP1', 'PER_COUNT', 'M20', 'DRAIN payoff');

// ---------- engine constraints (four-wedge session, 2026-12-04): sticker, how it leaves, sides, hook ----------
// sticker: FILLED (harms the wedge it is on) / HOLLOW (helps it) / NONE (not shown as a sticker); color = the family's
// color, a sub-family status gets its own glyph inside that color (keeps about six colors). leaves: how n goes down.
// sides: BOTH (the corp can put it on our wedges too), PLAYER, ENEMY. hook: an existing moment, or NEW MOMENT (expensive).
const C = {
  VIRUS: ['FILLED', '-1 per tick', 'BOTH', 'tick'], CORRODE: ['FILLED', '-1 per tick', 'BOTH', 'block gain, tick'],
  BURN: ['FILLED', '-1 per action it takes', 'BOTH', 'when a wedge acts'], MARK: ['FILLED', '-1 per hit taken', 'BOTH', 'hit lands'],
  EXPOSED: ['FILLED', '-1 per tick', 'BOTH', 'hit lands, tick'], JAM: ['FILLED', '-1 per skipped action', 'BOTH', 'when a wedge acts (or skips)'],
  WEAKENED: ['FILLED', '-1 per action it takes', 'BOTH', 'when a wedge acts'], STUNNED: ['FILLED', '-1 per turn it would act twice', 'BOTH', 'when a wedge acts'],
  HAYWIRE: ['FILLED', '-1 per action', 'ENEMY TARGET (NOW card on a corp wedge only)', 'when a wedge acts'], TOXIN: ['FILLED', '-1 per heal turned', 'BOTH', 'heal lands'],
  BLOCK: ['HOLLOW', 'clears at turn end (yours) / at its turn start (corp)', 'BOTH', '-'], IMMUNE: ['HOLLOW', 'clears when the wedge changes sides', 'BOTH', 'status applied'],
  FORTIFIED: ['HOLLOW', '-1 per tick (n turns its block stays)', 'BOTH', 'tick'], THORNS: ['HOLLOW', '-1 per tick', 'BOTH', 'hit lands'],
  PLATING: ['HOLLOW', '-1 per tick', 'BOTH', 'tick'], GUARD: ['HOLLOW', 'used up when the turn ends', 'BOTH', 'hit lands'],
  REGEN: ['HOLLOW', '-1 per tick', 'BOTH', 'tick'], EMPOWERED: ['HOLLOW', 'used up when it acts', 'BOTH (corp enrage)', 'when a wedge acts'],
  HASTED: ['HOLLOW', 'used up this turn', 'BOTH', 'when a wedge acts'], HOT: ['HOLLOW', 'used up when it acts', 'PLAYER', 'when a wedge acts'],
  LATE: ['HOLLOW', 'used up in the late step', 'PLAYER', 'late step'], CHARGED: ['HOLLOW', 'used up on its next action', 'BOTH (two-sided charges)', 'when a wedge acts'],
  PRIMED: ['HOLLOW', '-1 per trigger', 'BOTH', 'hit lands'], LOCKED_ON: ['HOLLOW', 'used up when it acts', 'PLAYER', 'when a wedge acts'],
  CONVERTED: ['HOLLOW', 'this turn (for good after SOLDER)', 'BOTH (WALL MODE on a corp wedge)', 'resolve order uses the type it acts as'],
  COPYING: ['HOLLOW', 'this turn', 'PLAYER', 'when a wedge acts'],
  REFLECTING: ['HOLLOW', 'clears at the next block reset of its side in SEND IT and when the wheel turns (engine order C2, D2)', 'PLAYER', 'hit is blocked'], COUNTER: ['HOLLOW', 'clears at the next block reset of its side in SEND IT and when the wheel turns (engine order C2, D2)', 'PLAYER', 'hit lands'],
  MIRROR: ['HOLLOW', 'clears at the next block reset of its side in SEND IT and when the wheel turns (engine order C2, D2)', 'PLAYER', 'status applied'], LEECH: ['HOLLOW', 'clears at the next block reset of its side in SEND IT and when the wheel turns (engine order C2, D2)', 'PLAYER', 'hit is blocked'],
};
for (const r of R) { const c = C[r.id]; r.sticker = c ? c[0] : ''; r.leaves = c ? c[1] : ''; r.sides = c ? c[2] : ''; r.hook = c ? c[3] : ''; }

// ---------- phases (four-wedge FOUR_WEDGE_STATUS_PHASES.md, ruled 12-06) and the order of the new statuses ----------
const PH = { WEAKENED: 1, TOXIN: 1, EXPOSED: 1, PER_STATUS_KIND: 1, ON_STATUS_APPLIED: 1,
  THORNS: 2, CORRODE: 2, CHARGED: 2, SPREAD: 2, LINE: 2, INNATE: 2, BURN: 3, DT_BURN: 3, REGEN: 3, PLATING: 3, COPYING: 3, TRAP: 3 };
const ORDER_NEW = ['WEAKENED', 'TOXIN', 'EXPOSED', 'THORNS', 'CORRODE', 'CHARGED', 'BURN', 'REGEN', 'PLATING', 'COPYING'];
for (const r of R) {
  r.phase = PH[r.id] != null ? String(PH[r.id]) : (r.fw === 'CUT' || r.fw === 'RAID') ? '-' : r.tier === 'CORE' ? '0' : 'later';
  r.status_order = ORDER_NEW.includes(r.id) ? String(ORDER_NEW.indexOf(r.id) + 1) : '';
}

// ---------- output ----------
const cols = Object.keys(R[0]);
fs.writeFileSync(root + '/data/tag_status_sheet.json', JSON.stringify({ note: 'Full tag and status sheet (2026-12-04). Generated by scripts/tag_status_sheet.js; read with TAG_STATUS_SHEET.md and the review page.', rows: R }, null, 1) + '\n');
const q = v => '"' + String(v).replace(/"/g, '""') + '"';
fs.writeFileSync(root + '/data/tag_status_sheet.csv', cols.join(',') + '\n' + R.map(r => cols.map(c => q(r[c])).join(',')).join('\n') + '\n');

// gap: four-wedge has = EXISTS + RENAME; target = everything not CUT and not RAID
const FAMS = ['VIRUS', 'DELAY', 'BLAST', 'FOLLOW-UP', 'HOT', 'AIM', 'MARK', 'JAM', 'HAYWIRE', 'REFLECT', 'DRAIN', 'REWIRE', 'BASIC', 'POOL'];
const g = {}; for (const f of FAMS) g[f] = { has: 0, target: 0, core: 0, exp1: 0, exp2: 0, subs: new Set(), subsHave: new Set() };
for (const r of R) { const x = g[r.family]; if (!x || r.fw === 'CUT' || r.fw === 'RAID') continue; x.target++; x.subs.add(r.sub_family);
  if (r.fw !== 'NEW') { x.has++; x.subsHave.add(r.sub_family); } if (r.tier === 'CORE') x.core++; if (r.tier === 'EXP1') x.exp1++; if (r.tier === 'EXP2') x.exp2++; }
console.log('family | four-wedge has | target | sub-families (has / target) | core | exp1 | exp2');
let T = { has: 0, target: 0 };
for (const f of FAMS) { const x = g[f]; T.has += x.has; T.target += x.target;
  console.log(`${f} | ${x.has} | ${x.target} | ${x.subsHave.size} / ${x.subs.size} | ${x.core} | ${x.exp1} | ${x.exp2}`); }
const k = {}; for (const r of R) { k[r.kind] = k[r.kind] || {}; k[r.kind][r.fw] = (k[r.kind][r.fw] || 0) + 1; }
console.log('total', T, 'rows', R.length); console.log(JSON.stringify(k));

// review page: the template with the rows inlined
const tpl = fs.readFileSync(__dirname + '/tag_status_sheet.tpl.html', 'utf8');
fs.writeFileSync(root + '/TAG_STATUS_SHEET.html', tpl.replace('/*DATA*/null', JSON.stringify({ rows: R })));
