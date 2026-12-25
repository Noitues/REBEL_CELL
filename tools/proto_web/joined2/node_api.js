// Node API of the joined campaign: plays it with no browser. const { Game } = require('./node_api.js'), g = new Game({seed: 1}); g.state(), g.help(), g.apply(move), g.map(), g.save(), Game.load(saved).
// Raid moves are those of Slow Burn 13 ({type: "start"}, {type: "block", street: "C1-C2"} ...; g.help() lists them), netrun moves are ids ({type: "net", id: "play:2@5"}: card 2 of the hand on wedge 5; g.state().moves lists what is possible).
// Between the raids you are at your HQ: g.state() then lists the netruns on offer, the levels to give, the wedges of /root and the prices.
// jump: 'raid2' (after two raids) or 'last' (the corp HQ is open). The state holds only what the screen shows. The same seed and moves give the same campaign.
// By hand: node node_api.js <game.json> prints the state after the moves in the file: {"seed": 1, "moves": [{"type": ...}, ...]}
'use strict';
const path = require('path'), S = require('./raid_rules.js'), Raid = require('./raid_api.js'), FW = require('./fw.js'), Street = require('./street.js'), GROW = require('./growth.js'), joined = require('./joined.js');
let CORE = null;
/** The rules, joined once: they take the place of the moves in sim.js for the running game only. */
const core = () => CORE || (CORE = joined(S, Street(FW, require('./streetgen.js'), GROW), GROW));
let BOTS = null;
/** The bots of the netruns. */
const bots = () => BOTS || (BOTS = require('./bot.js')(core().N));
const HELP = Object.assign({}, Raid.HELP, {
  netrun: '{type:"netrun", choice:0}  (at your HQ: a number of state().netruns; nothing is won yet)', hq: '{type:"hq"}  (the corp HQ, once it is open)', level: '{type:"level", who:"MOTH", choice:0}  (one level for somebody: a number of their offers)', stick: '{type:"stick", what:"OPEN", wedge:0}  (the sticker you earned: one of the three, on a wedge of /root without one)', shift: '{type:"shift", from:0, to:4}  (two wedges of /root change places)', repair: '{type:"repair"}', recruit: '{type:"recruit"}', back: '{type:"back"}  (back to the map while you choose who runs)', runner: '{type:"runner", who:"MOTH"}  (who runs the street, with their own deck; lost there = lost for good)',
  net: '{type:"net", id:"go:3"}  (one of state().moves)', on: '{type:"on"}  (after the line that says what the netrun changed)', skip: '{type:"skip"}  (test only: the netrun counts as won, with an average haul)', bot: '{type:"bot"}  (test only: the strong bot plays the street to its end)'
});
class Game extends Raid.Game {
  constructor(opts) { const o = opts || {}; super({ seed: 1 }); this.G = core(); this.j = this.G.begin(o.seed || 1, o.jump || false); this.c = this.j.c; this.moves = []; }
  static load(saved) { const g = new Game({ seed: saved.seed }); g.j = g.G.replay(saved); g.c = g.j.c; return g; }
  save() { return JSON.parse(JSON.stringify(this.G.saved())); }
  help() { return HELP; }
  digest() { this.G.game = this.j; return this.G.digest(); }
  /** What a wheel looks like, wedge by wedge: whose, what it does, health, what is on it; under a needle: (needle). Wedges are numbered as on the page; the wheel turns under the needles. */
  wheel(s) { const FW = this.G.N.FW; return s.w.map((w, i) => { const st = Object.keys(w.st).filter(k => w.st[k] > 0).map(k => k + ' ' + w.st[k]), I = FW.info(s, i); return i + ' ' + (w.o === 'P' ? 'yours' : 'corp') + ' ' + w.t + ' ' + w.hp + (w.blk ? ' block ' + w.blk : '') + (w.b.length ? ' [' + w.b.map(k => FW.cname(k)).join(', ') + ']' : '') + (st.length ? ' {' + st.join(', ') + '}' : '') + (FW.pointed(s, i) ? ' (needle)' : '') + (w.sl ? ' sealed ' + w.sl : '') + (I.acts && !I.idle ? ' acts x' + I.acts + ' on ' + I.tg.join(' ') : ''); }); }
  state() {
    const G = this.G, j = this.j, N = G.N, C = j.C; G.game = j; const p = G.phase(), FW = N.FW, deck = o => { const m = {}; o.deck.forEach(k => { m[k] = (m[k] || 0) + 1; }); return Object.keys(m).sort().map(k => FW.cname(k) + (m[k] > 1 ? ' x' + m[k] : '')).join(', '); };
    const one = o => o.cs + ' (' + o.cls + '), level ' + o.level + ', ' + FW.FAMILIES[N.familyOf(o)].nm + ', deck: ' + deck(o) + '; implants: ' + (o.imps.map(N.chipName).join(', ') || 'none'), cell = { where: G.where(), hq: j.c.hq + '%', crew: C.crew.map(one), lost: C.lost.map(o => o.cs), credits: C.credits };
    if (p === 'end') return Object.assign({ phase: 'end' }, cell, { end: j.end }); if (p === 'hand') return Object.assign({ phase: 'hand' }, cell, { news: j.hand.say });
    if (p === 'runner') return Object.assign({ phase: 'runner' }, cell, { street: G.target().name, tier: G.isLast() ? 'the corp HQ' : G.target().tier });
    if (p === 'net') { const s = C.S, v = s && !s.outcome ? FW.preview(s).after : null; return Object.assign({ phase: 'net', screen: C.screen }, cell, { runner: j.who, health: C.run.hp + '/' + C.run.max, notSafe: C.run.loose }, s ? { enemy: FW.ENEMIES[s.eid].nm, rule: FW.ENEMIES[s.eid].say, ruleNow: (L => L ? L.hub.concat(L.marks.map(m => 'wedge ' + m[0] + ': ' + m[1])).join('; ') : undefined)(FW.look(s, v)), turn: s.turn, energy: s.en, integrity: s.integ + '/' + N.RULES.SCALE, wheel: this.wheel(s), hand: s.hand.map((k, i) => i + ' ' + FW.cname(k) + ' (' + FW.costOf(s, k) + ')'), powers: Object.keys(s.pw).map(FW.cname), ifSentNow: v ? v.w.map((w, i) => i + (w.o === 'P' ? ' yours ' : ' corp ') + w.hp).join(', ') : undefined, over: s.outcome || undefined } : {}, { moves: N.moves(C).map(m => m.id + '  ' + m.tx) }); }
    const GR = G.GR, name = k => GR.LINES_OF[k].name, root = j.root.map((k, i) => k ? { wedge: i, sticker: GR.STICKER[k].name, text: GR.STICKER[k].say, cracked: i < G.cracked() } : { wedge: i, empty: true, cracked: i < G.cracked() }), minor = k => FW.PERKS[k].nm + ' (' + FW.PERKS[k].line + ')';
    if (p === 'gain') { const S = G.S, c = j.c; return Object.assign({ phase: 'gain' }, cell, { picks: c.gains, offer: c.offer.map(k => k + ': ' + S.cardOf(k, S.nextRank(c, k))), have: S.distinct(c.power).map(k => k + ' ' + S.ROMAN[S.rankIn(c.power, k)]), mustReplace: S.distinct(c.power).length >= S.LEVERS.MAX_PICKS }); }
    if (p === 'stick') return Object.assign({ phase: 'stick' }, cell, { offer: G.stickers().map(k => ({ id: k, name: GR.STICKER[k].name, text: GR.STICKER[k].say })), root });
    if (p === 'map') return Object.assign({ phase: 'map' }, cell, { heat: j.heat, lines: GR.LINES, won: { tier1: j.won[1], tier2: j.won[2], tier3: j.won[3] }, corpHQ: G.hqOpen() ? 'open' : 'closed until ' + GR.HQ + ' tier 2 netruns are won', bossOff: G.bossOff().map(k => G.boss().names[k]), boss: { name: G.boss().nm, rule: G.boss().say, abilities: G.boss().abilities.filter(k => !G.bossOff().includes(k)).map(k => G.boss().names[k] + ': ' + G.boss().lines[k]) }, root, repair: { price: G.repairPrice(), no: G.noRepair() || undefined }, recruit: { price: G.recruitPrice(), who: G.candidate().sign + ' (' + G.candidate().kind + ')', no: G.noRecruit() || undefined },
      netruns: j.c.runs.map((q, i) => { const a = G.ahead(i), l = G.leak(i); return { choice: i, site: G.siteName(q.d), district: q.d, tier: q.tier, retake: q.retake || undefined, blocks: q.size, heat: G.heatOf(q), upgrade: GR.UPGRADES[q.tier] > 0, recruit: q.recruit ? q.recruit.sign + ' (' + q.recruit.kind + ')' : undefined, switchesOff: q.ability ? G.boss().names[q.ability] : undefined, raid: !a ? 'none' : a.none ? 'they would find no way' : 'of Heat ' + GR.LINES[a.kind] + (a.hard ? ', HARD' : '') + ', for the ' + G.siteName(a.target), enemies: l ? l.map(e => FW.ENEMIES[e.eid].nm + (e.n > 1 ? ' x' + e.n : '')) : undefined }; }),
      levels: { toGive: j.levels, own: j.free, who: C.crew.filter(o => !G.levelOf(o.cs).no).map(o => ({ who: o.cs, level: o.level, offers: G.levelOf(o.cs).offers.map(q => q.core ? name(q.core) + ' (street: card ' + FW.cname(FW.FAMILIES[FW.SIGNATURES[q.core]].sig) + ', ' + FW.FAMILIES[FW.SIGNATURES[q.core]].idea + ') (raid: ' + GR.LINES_OF[q.core].say + ')' : FW.PERKS[q.major].nm + ' (street: ' + FW.PERKS[q.major].line + ') (raid: ' + GR.LINES_OF[q.major].say + ')' + (q.cross ? ' with ' + name(q.cross) : '') + ', ' + q.minors.map(minor).join(', ')) })) } });
    return Object.assign(super.state(), { cell }, p === 'raid' ? { raidLines: G.S.linesNow(j.c.s).map(q => q.who + ': ' + q.name + ' (' + q.say + ')' + (q.cell ? ' everywhere' : q.on ? ' round the ' + G.siteName(q.d) : ' no post')) } : {});
  }
  apply(m) {
    const G = this.G, j = this.j; G.game = j; const say = no => ({ ok: !no, why: no || '' });
    if (m.type === 'netrun') return say(G.move('run', +m.choice)); if (m.type === 'level') return say(G.move('level', m.who, +m.choice)); if (m.type === 'stick') return say(G.move('stick', m.what, +m.wedge)); if (m.type === 'shift') return say(G.move('shift', +m.from, +m.to)); if (['hq', 'repair', 'recruit'].includes(m.type)) return say(G.move(m.type)); if (m.type === 'net') return say(G.move('net', m.id)); if (m.type === 'runner') return say(G.move('runner', m.who)); if (m.type === 'on' || m.type === 'back' || m.type === 'skip') return say(G.move(m.type));
    if (m.type === 'bot') { if (G.phase() !== 'net') return say('Not now.'); playStreet(G); return say(''); }
    if (['hand', 'runner', 'net', 'end', 'map', 'stick'].includes(G.phase()) && m.type !== 'look') return say('Not now.'); return super.apply(m);
  }
}
/** A bot plays the street of the running game ('strong' or 'simple'); its moves go into the log like those of a player. */
function playStreet(G, which) { bots().street(G.game.C, which || 'strong', id => G.move('net', id)); if (G.phase() === 'net') throw new Error('the street does not end: ' + G.game.C.screen); }
module.exports = { Game, HELP, core, bots, playStreet };
if (require.main === module) { const f = JSON.parse(require('fs').readFileSync(process.argv[2], 'utf8')), g = new Game(f); f.moves.forEach((m, i) => { const r = g.apply(m); if (i >= f.moves.length - 12) console.log(JSON.stringify(m), '->', JSON.stringify(r).slice(0, 400)); }); console.log(JSON.stringify(g.state(), null, 1)); }
