// Slay the Spire family pass (designer 2026-12-02, "Start it" 2026-12-04).
// Allocates every StS 2 card, relic and power into a REBEL_CELL four-wedge family by rules on its text.
// Usage: node sts_family_pass.js <sts eng dir> <rules version: 1|2> <out.csv>
//   v1 = the nine families + three paper families as they stand (pass 1).
//   v2 = the reworked identities (pass 2, outliers reallocated); see STS_FAMILY_PASS.md.
// Deterministic: rules are applied in a fixed order; ties go to the order in FAM.
const fs = require('fs');
const [dir, ver, out] = process.argv.slice(2);
const V = +ver;
const L = f => JSON.parse(fs.readFileSync(dir + '/' + f + '.json', 'utf8'));
const clean = s => (s || '').replace(/\[energy:(\d+)\]/g, '$1 energy').replace(/\[star:(\d+)\]/g, '$1 star').replace(/\[\/?[a-z]+\]/g, '').replace(/\s+/g, ' ').trim();

// family order = tie-break order
const FAM = ['VIRUS', 'DELAY', 'BLAST', 'FOLLOWUP', 'HOT', 'AIM', 'MARK', 'JAM', 'REFLECT', 'HAYWIRE', 'DRAIN', 'REWIRE'];
const POOL = ['ORB', 'BODY', 'HPCOST', 'BASIC', 'DRAW', 'ENERGY', 'ENGINE', 'JUNK', 'RUN', 'ENEMY'];

// [family, regex, weight]. Weight 3 = the family's core mechanic, 2 = a clear reader/maker, 1 = a lean.
const R1 = [
  ['VIRUS', /\bpoison/i, 3], ['VIRUS', /\bdoom\b/i, 2], ['VIRUS', /loses? \d+ HP (at|each)|at the (start|end) of (its|their|this creature's) turn,? (it )?loses?/i, 2],
  ['DELAY', /next turn|start of your next|in \d+ turns|at the end of \d+ turns|after \d+ turns|countdown/i, 3], ['DELAY', /\bretain/i, 2], ['DELAY', /end of your turn, deal|end of your turn,.*damage/i, 1],
  ['BLAST', /\bALL enemies|each enemy|every enemy/i, 3], ['BLAST', /hits? ALL|to ALL/i, 1],
  ['FOLLOWUP', /\bfatal\b|if this kills|when an enemy dies|whenever an enemy dies|on kill|kills an enemy|is killed/i, 3], ['FOLLOWUP', /\breplay\b|return(s)? it to your hand|play it again/i, 2],
  ['HOT', /\b(\d+|X) times\b/i, 2], ['HOT', /increase (this|its) damage|deals? \d+ additional damage for each|for each (attack|card) (you('ve)? )?played this turn|each time .* this turn/i, 3], ['HOT', /\bshivs?\b/i, 2], ['HOT', /\bvigor\b/i, 1],
  ['AIM', /played an extra time|played twice|play(ed)? (it )?an additional time|extra time/i, 3], ['AIM', /\bscry\b|top of your draw pile|look at the top|choose .* (from|in) your draw pile|draw pile into your hand/i, 2], ['AIM', /lowest HP|highest HP/i, 1],
  ['MARK', /\bvulnerable\b/i, 3], ['MARK', /\bmark\b|takes? (additional|more|double|\d+ times the) damage|deal(s)? double damage to/i, 2],
  ['JAM', /\bweak(ened)?\b/i, 3], ['JAM', /\bstun(ned)?\b|loses? \d+ strength|lose strength|intent|cannot (attack|act)|\bslow\b|\bshackle/i, 2],
  ['REFLECT', /\bthorns\b|deal(s)? \d+ damage back|blocked damage|damage equal to your block|whenever you gain block,? deal|reflect/i, 3], ['REFLECT', /\bplating\b|plated|block is not removed|barricade|\bblur\b/i, 3], ['REFLECT', /\bbuffer\b|\bintangible\b/i, 1],
  ['HAYWIRE', /attacks? (an?|the) (other|another|random) enem|enemies (attack|damage) each other|confus|redirect/i, 3],
  ['DRAIN', /\bheal|\bregen\b|max HP|lifesteal|unblocked damage .* heal|steal/i, 2], ['DRAIN', /lose \d+ HP|lose HP|whenever you lose HP/i, 2],
  ['REWIRE', /\btransform|\bstance\b|\bupgrade\b|becomes? (an?|the)|change(s)? .* into|copy of|\bforge\b/i, 2],
];
const RULES = R1;
// Pass 2 (after the identities, STS_FAMILY_PASS.md section 3): reallocation of pass-1 outliers.
// [pass-1 family or '*', regex on the text, new family]. First match wins; then the pass-2 hand overrides.
const REALLOC = [
  // taking pays: kill rewards join FOLLOW-UP (checked first, from any family)
  ['*', /\bfatal\b|if this kills|whenever an enemy dies|dies to doom|whenever ANYONE dies/i, 'FOLLOWUP'],
  // ORB: our wedges ARE orbs (sit in a slot, act every turn, can be fired now). Spread by what the orb does.
  ['ORB', /evoke .*(twice|\d+ times|X times)|trigger the passive|triggers its passive|passive ability of/i, 'HOT'],
  ['ORB', /\bdark\b/i, 'DELAY'], ['ORB', /\bfrost\b/i, 'REFLECT'], ['ORB', /\bplasma\b/i, 'ENERGY'],
  ['ORB', /\bglass\b|lightning|\bthunder/i, 'BLAST'], ['ORB', /./, 'BASIC'],
  // BODY (Osty / summons): a body that soaks for you is a guard; its attacks are basic or ramp
  ['BODY', /absorbs|summon \d+\.?$|^summon|gain \d+ block|block equal|covering|dies and you gain/i, 'REFLECT'],
  ['BODY', /additional time for each|for ALL your other|hits an additional/i, 'HOT'], ['BODY', /\bsoul/i, 'DRAW'],
  ['BODY', /./, 'BASIC'],
  // HP as a cost: health is DRAIN's currency both ways
  ['HPCOST', /./, 'DRAIN'],
  // cards from nowhere are the DRAW pool, not REWIRE (REWIRE changes what a thing IS)
  ['REWIRE', /random .*(card|attack|power|colorless)|choose 1 of 3|generates?|add (1|2|3) random/i, 'DRAW'],
];

const POOLR = [
  ['JUNK', /\b(curse|status|wound|dazed|burn|slimed|void)\b|exhaust/i],
  ['DRAW', /\bdraw\b|discard/i], ['ENERGY', /\benergy\b|\bstar\b|costs? 0|cost 1 less|free to play/i],
  ['RUN', /\bgold\b|card reward|rest site|merchant|\bshop\b|\bpotion|max HP|upon pickup|\bfloor\b|\bmap\b|\belite\b|\bboss\b|relic/i],
  ['BASIC', /\bstrength\b|\bdexterity\b|\bfocus\b|gain \d+ block|deal \d+ damage/i],
];
// outlier clusters StS has and the families do not name (pass 1); pass 2 decides where they go
const CLUSTER = [['BODY', /\bosty\b|\bsummon|\bminion/i], ['ORB', /\bchannel|\borbs?\b|\bevoke|\bfocus\b|lightning|frost\b|plasma|\bglass\b/i]];
const RUN_FIRST = /upon pickup|rest site|\byou rest\b|whenever you rest|\bshop\b|merchant|card reward|\bgold\b|\? room|max HP|end of combat|boss combat|elite|\bchest|\bpotion|your deck|enter a/i;
const HP_COST = /lose \d+ HP|lose HP/i;
// hand overrides: data/sts_family_overrides_p<ver>.txt, lines "NAME | FAMILY | why" (NAME may be prefixed card: / relic: / power:)
const loadOvr = n => { const o = {}; const f = __dirname + '/../data/sts_family_overrides_p' + n + '.txt';
  if (fs.existsSync(f)) for (const l of fs.readFileSync(f, 'utf8').split(/\r?\n/)) { const m = l.split('|').map(x => x.trim()); if (m[0] && !m[0].startsWith('#') && m[1]) o[m[0].toUpperCase()] = m[1]; }
  return o; };
const OVR1 = loadOvr(1), OVR2 = loadOvr(2);
const ovOf = (O, kind, x) => O[(kind + ':' + x.name).toUpperCase()] || O[x.name.toUpperCase()] || O[x.id];
const ENEMY_HINT = /this creature|this enemy|\bwhile .* is alive|when killed|stolen|upon dying|revives|Osty's attacks|Corpse Slug|Turret Operator|Magi Knight|Spectral Knight|Battleworn|Axebot|escape|Hatch|Sandpit|Slumber|Asleep/i;

function classify(text, name) {
  const s = {}; FAM.forEach(f => s[f] = 0);
  const hit = {};
  for (const [f, re, w] of RULES) if (re.test(text) || re.test(name)) { s[f] += w; (hit[f] = hit[f] || []).push(String(re).slice(1, 24)); }
  const ranked = FAM.filter(f => s[f] > 0).sort((a, b) => s[b] - s[a] || FAM.indexOf(a) - FAM.indexOf(b));
  let primary = ranked[0] || '', second = ranked[1] || '';
  let pool = '';
  if (!primary) for (const [p, re] of POOLR) if (re.test(text)) { pool = p; break; }
  return { primary, second, pool: primary ? '' : (pool || 'NONE'), score: primary ? s[primary] : 0, tie: !!(second && s[second] === s[primary]) };
}

const rows = [];
const add = (kind, x, cls, type, rarity) => {
  const text = clean(x.description);
  const r = classify(text, x.name);
  let pool = r.pool;
  if (kind === 'power' && ENEMY_HINT.test(text)) { if (!r.primary || r.score < 3) pool = 'ENEMY'; }
  let fam = r.primary || pool;
  if (kind === 'card' && /^(curse|status|quest)$/.test(cls)) fam = 'JUNK';
  else if (RUN_FIRST.test(text) && r.score < 3) fam = 'RUN';
  else if (!r.primary && HP_COST.test(text)) fam = 'HPCOST';
  if (r.score < 3 && fam !== 'JUNK') for (const [cn, re] of CLUSTER) if (re.test(text)) { fam = cn; break; }
  const fam1 = ovOf(OVR1, kind, x) || fam;
  let fam2 = fam1;
  for (const [from, re, to] of REALLOC) if ((from === '*' || from === fam1) && re.test(text) && (!['ENEMY', 'JUNK', 'RUN'].includes(fam1) || from === '*')) { fam2 = to; break; }
  fam2 = ovOf(OVR2, kind, x) || fam2;
  rows.push({ kind, id: x.id, name: x.name, cls, type, rarity, family: V === 1 ? fam1 : fam2, p1: fam1, second: r.second, score: r.score, tie: r.tie, text });
};
for (const x of L('cards')) add('card', x, x.color, x.type, x.rarity);
for (const x of L('relics')) add('relic', x, x.pool, 'Relic', (x.rarity || '').replace(' Relic', ''));
for (const x of L('powers')) add('power', x, x.type, 'Power', '');

const q = v => '"' + String(v).replace(/"/g, '""') + '"';
fs.writeFileSync(out, 'kind,id,name,class,type,rarity,family,second,score,tie,text,pass1_family\n' +
  rows.map(r => [r.kind, r.id, r.name, r.cls, r.type, r.rarity, r.family, r.second, r.score, r.tie ? 1 : 0, r.text, r.p1].map(q).join(',')).join('\n') + '\n');
const c = {}; for (const r of rows) { c[r.family] = c[r.family] || { card: 0, relic: 0, power: 0 }; c[r.family][r.kind]++; }
console.log('family | cards | relics | powers | total');
for (const f of FAM.concat(POOL, ['NONE'])) if (c[f]) console.log(f, '|', c[f].card, '|', c[f].relic, '|', c[f].power, '|', c[f].card + c[f].relic + c[f].power);
console.log('ties', rows.filter(r => r.tie).length, 'weak (score 1)', rows.filter(r => r.score === 1).length, 'total', rows.length);
