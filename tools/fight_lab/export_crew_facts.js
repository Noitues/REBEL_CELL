// Writes fixtures/crew_facts.json: the crew facts of the browser build (buff cards, bench help, talents, implants, health, starting decks).
// Usage: node tools/fight_lab/export_crew_facts.js <browser build folder> <out folder>
// Read from the build's own tables. Where the build has no such fact the JSON says so; nothing is filled in.
const fs = require('fs'), path = require('path'), vm = require('vm');
const src = path.resolve(process.argv[2]), out = path.resolve(process.argv[3]);
const ctx = { console };
vm.createContext(ctx);
vm.runInContext('var self = globalThis, window = globalThis;', ctx);
const read = f => fs.readFileSync(path.join(src, f + '.js'), 'utf8');
['growth', 'raid', 'fw', 'streetgen', 'street'].forEach(f => vm.runInContext(read(f) + (f === 'fw' ? '\n;globalThis.FW = FW;' : ''), ctx, { filename: f + '.js' }));
const FW = ctx.FW, G = ctx.Growth, N = ctx.Street(FW, ctx.StreetGen, G);

// The card face words are constants inside the page script; take the two object literals out of it.
const ui = read('fight_ui');
function literal(name) {
  const at = ui.indexOf('const ' + name + '={');
  if (at < 0) throw new Error(name + ' not found');
  let i = ui.indexOf('{', at), depth = 0, q = '';
  for (let j = i; j < ui.length; j++) {
    const c = ui[j];
    if (q) { if (c === '\\') j++; else if (c === q) q = ''; continue; }
    if (c === '"' || c === "'" || c === '`') q = c;
    else if (c === '{') depth++;
    else if (c === '}' && !--depth) return vm.runInContext('(' + ui.slice(i, j + 1) + ')', ctx);
  }
}
const TXT = literal('CARDTXT'), FX = literal('CARDFX');
const RARITY = { C: 'common', U: 'uncommon', R: 'rare', Q: 'unique', J: 'junk', B: 'this fight only' };
const KINDS = ['ATTACK', 'DEFEND', 'HEAL', 'STATUS'];
const CLASSES = N.RULES.HP ? Object.keys(N.RULES.HP) : [];
const name = k => (G.NAMES.perks[k]) || (FW.PERKS[k] ? FW.PERKS[k].nm : G.LINES_OF[k].name);
const street = k => G.STREET_SAY[k] || (FW.PERKS[k] ? FW.PERKS[k].line : null);

const buff_cards = Object.keys(FW.CARDS).filter(k => FW.CARDS[k].k === 'buff').map(k => ({
  id: k, name: FW.cname(k), cost: k === 'SURGE' ? 'X (all your energy)' : FW.CARDS[k].cost, rarity: RARITY[FW.CARDS[k].r],
  only_on: FW.CARDS[k].only || null, words: TXT[k] || null,
  words_by_wedge_kind: FX[k] ? Object.fromEntries(KINDS.map((t, n) => [t, FX[k][n]])) : null
}));

const bench_help = Object.fromEntries(CLASSES.map(c => [c, {
  what: FW.ASSIST[c].line.replace(/\d+/, 'N'), goes_on: FW.ASSIST[c].tg === 'C' ? 'a corp wedge' : 'a wedge of yours',
  strength_by_level_1_to_5: G.HELP[c], uses_per_fight_by_level: G.HELP.TIMES, fights_of_rest_by_level: G.HELP.REST,
  also_the_wedge_on_each_side_by_level: G.HELP.WIDE[c] || [0, 0, 0, 0, 0], grows_with_level: true
}]));

const talents = {
  changes_the_signature_card_level_2: G.SIGS.map(k => ({ id: k, name: name(k), class: G.LINES_OF[k].cls, card: G.CHANGED[k].card, street_words: G.CHANGED[k].say,
    words_by_wedge_kind: G.CHANGED[k].on ? Object.fromEntries(KINDS.map((t, n) => [t, G.CHANGED[k].on[n]])) : null, raid_words: G.LINES_OF[k].say })),
  majors: G.MAJORS.map(k => ({ id: k, name: name(k), class: G.LINES_OF[k].cls, street_words: street(k), raid_words: G.LINES_OF[k].say })),
  minors: G.MINOR.map(k => ({ id: k, name: name(k), class: 'any' + (k === 'REACH' ? ' whose signature card has a reach' : ''), street_words: street(k),
    raid_words: G.MINOR_RAID[k] ? G.SMALL[G.MINOR_RAID[k]].say(G.SMALL[G.MINOR_RAID[k]].n) : null })),
  never_offered: Object.assign(Object.fromEntries(G.RETIRED.map(k => [k, 'retired: ' + name(k)])), G.NOT_OFFERED)
};
const implants = N.CHIPS.map(k => ({ id: k, name: name(k), class: 'any', words: street(k),
  price: N.RULES.IMPLANTS[k.slice(2)] || N.RULES.IMPLANT }));

const facts = {
  time_marks: { in_the_browser_build: false, note: 'The browser build has no time marks on cards: no blue or lime chevrons anywhere in its scripts or page. Their meaning cannot be read from it.' },
  help_strokes: { in_the_browser_build: false, note: 'No strokes I and II in the browser build. It shows the helper\'s strength as a number; strength grows with level (bench_help).' },
  wedge_kinds: KINDS,
  buff_cards, bench_help, talents, implants,
  levels: { max: G.MAX_LEVEL, level_2: 'one of the three signature talents of the class', level_3_and_up: 'one major and two minors, ' + G.OFFERS + ' offers to choose from' },
  health_by_class: Object.fromEntries(CLASSES.map(c => [c, N.RULES.HP[c]])),
  health_by_level: 'The same at every level: health depends on the class only.',
  health_in_a_fight: 'The fight counts it on a scale of 0 to ' + N.RULES.SCALE + ': ceil(health * ' + N.RULES.SCALE + ' / full health).',
  starting_deck: Object.fromEntries(CLASSES.map(c => [c, FW.STARTER(FW.FAMILIES[G.ON_STREET.CARD[c]].sig)])),
  signature_card: Object.fromEntries(CLASSES.map(c => [c, FW.FAMILIES[G.ON_STREET.CARD[c]].sig]))
};
fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(out, 'crew_facts.json'), JSON.stringify(facts, null, 1) + '\n');
console.log('buffs', buff_cards.length, 'no words', buff_cards.filter(c => !c.words).map(c => c.id).join() || '-', 'no kind words', buff_cards.filter(c => !c.words_by_wedge_kind).map(c => c.id).join() || '-',
  'talents', talents.changes_the_signature_card_level_2.length, talents.majors.length, talents.minors.length, 'implants', implants.length,
  'no street words', [...talents.majors, ...talents.minors].filter(t => !t.street_words).map(t => t.id).join() || '-');
