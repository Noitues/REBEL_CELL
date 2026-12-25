// Node API of the joined campaign: plays it with no browser. const { Game } = require('./node_api.js'), g = new Game({seed: 1}); g.state(), g.help(), g.apply(move), g.map(), g.save(), Game.load(saved).
// Raid moves are those of Slow Burn 13 ({type: "start"}, {type: "block", street: "C1-C2"} ...; g.help() lists them), netrun moves are ids ({type: "net", id: "play:2@5"}: card 2 of the hand on wedge 5; g.state().moves lists what is possible).
// jump: 'raid4' or 'last' (the last netrun). The state holds only what the screen shows. The same seed and moves give the same campaign.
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
  netrun: '{type:"netrun", choice:"A", drop:"NAME" or "none"}  (on the map: which of the three; nothing is won yet. drop only when state() says you must replace one)', back: '{type:"back"}  (back to the map while you choose who runs)', runner: '{type:"runner", who:"MOTH"}  (who runs the street, with their own deck; lost there = lost for good)',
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
    if (p === 'net') { const s = C.S, v = s && !s.outcome ? FW.preview(s).after : null; return Object.assign({ phase: 'net', screen: C.screen }, cell, { runner: j.who, health: C.run.hp + '/' + C.run.max, notSafe: C.run.loose }, s ? { enemy: FW.ENEMIES[s.eid].nm, turn: s.turn, energy: s.en, integrity: s.integ + '/' + N.RULES.SCALE, wheel: this.wheel(s), hand: s.hand.map((k, i) => i + ' ' + FW.cname(k) + ' (' + FW.costOf(s, k) + ')'), powers: Object.keys(s.pw).map(FW.cname), ifSentNow: v ? v.w.map((w, i) => i + (w.o === 'P' ? ' yours ' : ' corp ') + w.hp).join(', ') : undefined, over: s.outcome || undefined } : {}, { moves: N.moves(C).map(m => m.id + '  ' + m.tx) }); }
    return Object.assign(super.state(), { cell });
  }
  apply(m) {
    const G = this.G, j = this.j; G.game = j; const say = no => ({ ok: !no, why: no || '' });
    if (m.type === 'netrun') return say(G.move('run', 'ABC'.indexOf(m.choice), m.drop)); if (m.type === 'net') return say(G.move('net', m.id)); if (m.type === 'runner') return say(G.move('runner', m.who)); if (m.type === 'on' || m.type === 'back' || m.type === 'skip') return say(G.move(m.type));
    if (m.type === 'bot') { if (G.phase() !== 'net') return say('Not now.'); playStreet(G); return say(''); }
    if (['hand', 'runner', 'net', 'end'].includes(G.phase()) && m.type !== 'look') return say('Not now.'); return super.apply(m);
  }
}
/** A bot plays the street of the running game ('strong' or 'simple'); its moves go into the log like those of a player. */
function playStreet(G, which) { bots().street(G.game.C, which || 'strong', id => G.move('net', id)); if (G.phase() === 'net') throw new Error('the street does not end: ' + G.game.C.screen); }
module.exports = { Game, HELP, core, bots, playStreet };
if (require.main === module) { const f = JSON.parse(require('fs').readFileSync(process.argv[2], 'utf8')), g = new Game(f); f.moves.forEach((m, i) => { const r = g.apply(m); if (i >= f.moves.length - 12) console.log(JSON.stringify(m), '->', JSON.stringify(r).slice(0, 400)); }); console.log(JSON.stringify(g.state(), null, 1)); }
