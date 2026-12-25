// Node API of the joined campaign: plays it with no browser. const { Game } = require('./node_api.js'), g = new Game({seed: 1}); g.state(), g.help(), g.apply(move), g.map(), g.save(), Game.load(saved).
// Raid moves are those of Slow Burn 13 ({type: "start"}, {type: "block", street: "C1-C2"} ...; g.help() lists them), netrun moves are ids of Campaign B ({type: "net", id: "play:2@5"}; g.state().moves lists what is possible).
// jump: 'raid4' or 'last' (the last netrun). The state holds only what the screen shows. The same seed and moves give the same campaign.
// By hand: node node_api.js <game.json> prints the state after the moves in the file: {"seed": 1, "moves": [{"type": ...}, ...]}
'use strict';
const path = require('path'), S = require('../raid_mock_slowburn13/sim.js'), Raid = require('../raid_mock_slowburn13/node_api.js'), makeNet = require('./netrun.js'), joined = require('./joined.js');
let CORE = null;
/** The rules, joined once: they take the place of the moves in sim.js for the running game only. */
const core = () => CORE || (CORE = joined(S, makeNet({})));
const HELP = Object.assign({}, Raid.HELP, {
  netrun: '{type:"netrun", choice:"A", drop:"NAME" or "none"}  (on the map: which of the three; nothing is won yet. drop only when state() says you must replace one)', back: '{type:"back"}  (back to the map while you choose who runs)', runner: '{type:"runner", who:"MOTH"}  (who runs the street, with their own deck; lost there = lost for good)',
  net: '{type:"net", id:"go:3"}  (one of state().moves)', on: '{type:"on"}  (after the line that says what the netrun changed)', skip: '{type:"skip"}  (test only: the netrun counts as won, with an average haul)', bot: '{type:"bot"}  (test only: the bot plays the street to its end)'
});
class Game extends Raid.Game {
  constructor(opts) { const o = opts || {}; super({ seed: 1 }); this.G = core(); this.j = this.G.begin(o.seed || 1, o.jump || false); this.c = this.j.c; this.moves = []; }
  static load(saved) { const g = new Game({ seed: saved.seed }); g.j = g.G.replay(saved); g.c = g.j.c; return g; }
  save() { return JSON.parse(JSON.stringify(this.G.saved())); }
  help() { return HELP; }
  digest() { this.G.game = this.j; return this.G.digest(); }
  /** What a wheel looks like: the segments from the top, clockwise. */
  wheel(s) { return s.segs.map((q, i) => i + ' ' + q.type + ' ' + (q.owner === 'us' ? 'yours' : 'corp') + ' ' + q.hp + (q.virus ? ' virus ' + q.virus : '')); }
  state() {
    const G = this.G, j = this.j, N = G.N, C = j.C; G.game = j; const p = G.phase(), deck = o => { const m = {}; o.deck.forEach(c => { const k = N.TK.cname(c.k) + (c.up ? '+' : ''); m[k] = (m[k] || 0) + 1; }); return Object.keys(m).sort().map(k => k + (m[k] > 1 ? ' x' + m[k] : '')).join(', '); };
    const cell = { where: G.where(), hq: j.c.hq + '%', crew: C.crew.map(o => o.cs + ' (' + o.cls + '), deck of ' + o.deck.length), lost: C.lostOps.map(o => o.cs), credits: C.credits, implants: C.imps.map(k => N.TK.INAME[k]) };
    if (p === 'end') return Object.assign({ phase: 'end' }, cell, { end: j.end }); if (p === 'hand') return Object.assign({ phase: 'hand' }, cell, { news: j.hand.say });
    if (p === 'runner') return Object.assign({ phase: 'runner' }, cell, { street: G.target().name, tier: G.isLast() ? 'the corp HQ' : G.target().tier, decks: C.crew.map(o => o.cs + ' (' + o.cls + '): ' + deck(o)), missing: G.isLast() ? Math.max(0, N.CL.crewPlaces - C.crew.length) : undefined });
    if (p === 'net') { const s = C.S; return Object.assign({ phase: 'net', screen: C.screen }, cell, { runner: j.who, health: (s ? Math.max(0, s.rhp) : C.run.hp) + '/' + C.run.maxHp }, s ? { turn: s.turn, energy: s.en, wheel: this.wheel(s), hand: s.hand.map((c, i) => i + ' ' + N.TK.cname(c.k) + (c.up ? '+' : '')), over: s.outcome || undefined } : {}, { moves: N.moves(C).map(m => m.id + '  ' + m.tx) }); }
    return Object.assign(super.state(), { cell });
  }
  apply(m) {
    const G = this.G, j = this.j; G.game = j; const say = no => ({ ok: !no, why: no || '' });
    if (m.type === 'netrun') return say(G.move('run', 'ABC'.indexOf(m.choice), m.drop)); if (m.type === 'net') return say(G.move('net', m.id)); if (m.type === 'runner') return say(G.move('runner', m.who)); if (m.type === 'on' || m.type === 'back' || m.type === 'skip') return say(G.move(m.type));
    if (m.type === 'bot') { if (G.phase() !== 'net') return say('Not now.'); playStreet(G); return say(''); }
    if (['hand', 'runner', 'net', 'end'].includes(G.phase()) && m.type !== 'look') return say('Not now.'); return super.apply(m);
  }
}
/** The bot of Campaign B plays the street of the running game; its moves go into the log like those of a player. */
function playStreet(G) { const j = G.game, z = JSON.parse(JSON.stringify(j.C, (k, v) => k === 'ban' ? undefined : v)); z.ban = j.C.ban; const l = []; G.N.listen(id => l.push(id)); G.N.bot(z); G.N.listen(null); for (const id of l) { const no = G.move('net', id); if (no) throw new Error('the bot\'s move ' + id + ' is refused: ' + no); if (G.phase() !== 'net') break; } if (G.phase() === 'net') throw new Error('the street does not end: ' + j.C.screen); }
module.exports = { Game, HELP, core, playStreet };
if (require.main === module) { const f = JSON.parse(require('fs').readFileSync(process.argv[2], 'utf8')), g = new Game(f); f.moves.forEach((m, i) => { const r = g.apply(m); if (i >= f.moves.length - 12) console.log(JSON.stringify(m), '->', JSON.stringify(r).slice(0, 400)); }); console.log(JSON.stringify(g.state(), null, 1)); }
