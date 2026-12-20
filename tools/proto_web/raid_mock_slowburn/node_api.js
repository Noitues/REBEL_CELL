// Node API for Mock S: plays a raid with no browser. new Game({seed}) -> g.state(), g.map(), g.apply(move), g.help().
// The state holds only what the screen shows. Same seed and moves = same raid.
// By hand: node node_api.js <moves.json> prints the state after the moves in the file: {"seed": 1, "moves": [...]}
'use strict';
const S = require('./sim.js');
const HELP = {
  hack: '{type:"hack", how:"quiet"|"loud"}', loan: '{type:"loan", loan:"GLUE"} or {type:"loan"} for none', block: '{type:"block", street:"A1-B1"}  (planning; the same again takes it back)', trap: '{type:"trap", corner:"B1", kind:"JAM"}  (planning; the same corner again takes it back)',
  undo: '{type:"undo"}  (planning only)', start: '{type:"start"}', step: '{type:"step"}', run: '{type:"run"}  (steps until something is in reach)', fire: '{type:"fire", corner:"B1"} or {type:"fire", street:"A1-B1"}  (a trap, or a bridge to raise or a street under the motorway to shut)',
  card: '{type:"card", card:"GHOST"}  (once a stage; gone for the campaign)', loot: '{type:"loot", prize:0|1}  (again: back to burning)', fall: '{type:"fall", corner:"B1"} or {type:"fall"}  (takes that trap along)'
};

class Game {
  constructor(opts) { this.s = S.newRaid((opts || {}).seed || 1); this.moves = []; }
  help() { return HELP; }
  id(n) { return n < 0 ? null : S.mapOf(this.s).nodes[n].id; }
  street(e) { const q = S.mapOf(this.s).edges[e]; return this.id(q.a) + '-' + this.id(q.b); }
  corner(id) { const n = S.mapOf(this.s).nodes.find(q => q.id === id); return n ? n.i : -1; }
  edge(name) { const e = S.mapOf(this.s).edges.find(q => { const a = this.id(q.a), b = this.id(q.b); return a + '-' + b === name || b + '-' + a === name; }); return e ? e.i : -1; }
  /** The fixed board of this stage. */
  map() { const m = S.mapOf(this.s); return { name: m.name, entry: this.id(m.entry), exit: this.id(m.exit), corners: m.nodes.map(n => ({ id: n.id, x: n.x, y: n.y, tunnel: n.tunnel >= 0, plaza: n.plaza })), streets: m.edges.map(e => ({ id: this.street(e.i), kind: e.kind })) }; }
  /** What the screen shows now. */
  state() {
    const s = this.s, o = { phase: s.phase, stage: s.stage + 1, evidence: s.ev, steps: s.steps };
    if (s.phase === 'loan') o.offer = s.offer.map(k => Object.assign({ id: k }, S.LOANS[k])); if (s.learned) o.learned = s.learned;
    if (s.phase === 'plan' || s.phase === 'run') Object.assign(o, { limits: S.limits(s), kit: S.KINDS.filter(k => s.kit[k]).map(k => k + ' x' + S.left(s, k) + ': ' + S.TRAP[k].say(S.trapLen(s, k))), roadblocks: s.blocks.map(e => this.street(e)), traps: s.traps.map(t => ({ corner: this.id(t.n), kind: t.kind, found: t.found, now: s.phase === 'run' ? S.why(s, { trap: t.n }) || 'ready' : 'set' })), firstAtExitIn: S.eta(s), units: S.live(s).map(u => ({ name: S.unitName(u), at: this.id(u.n), arrivesIn: u.n < 0 ? u.wait : 0, held: u.hold, back: u.back, cutting: u.cut, smashing: !!u.smash, way: S.route(s, u).map(n => this.id(n)).join(' ') })) });
    if (s.phase === 'run') Object.assign(o, { features: S.mapOf(s).features.map(f => f.type + ' ' + this.street(f.edges[0]) + ': ' + (S.why(s, { feature: f.i }) || 'ready')), cards: s.sacrificed ? [] : s.cards.map(k => k + ': ' + S.CARDS[k].say()), prizes: s.stretch ? s.prizes.map(p => p.kind + ' ' + p.got + '/' + p.need) : [], looting: s.loot });
    if (s.phase === 'fall') o.keep = s.traps.map(t => this.id(t.n) + ' ' + t.kind); if (s.phase === 'done') Object.assign(o, { result: s.result, burned: S.burned(s), prizes: s.haul, cardsGone: s.gone }); return o;
  }
  /** Makes a move. Returns {ok, why} or what happened. */
  apply(m) {
    const s = this.s, said = e => ({ ok: !e, why: e }); this.moves.push(m); const one = () => S.step(s).map(e => Object.assign({}, e, e.n !== undefined ? { n: this.id(e.n) } : {}, e.e !== undefined ? { e: this.street(e.e) } : {}));
    if (m.type === 'hack') return said(S.hack(s, m.how)); if (m.type === 'loan') return said(S.loan(s, m.loan || null)); if (m.type === 'block') return said(S.block(s, this.edge(m.street))); if (m.type === 'trap') return said(S.trap(s, this.corner(m.corner), m.kind)); if (m.type === 'undo') return said(S.undo(s)); if (m.type === 'start') return said(S.start(s)); if (m.type === 'loot') return said(S.loot(s, m.prize));
    if (m.type === 'step') return s.phase === 'run' ? { ok: true, events: one() } : said('Not now.'); if (m.type === 'run') { if (s.phase !== 'run') return said('Not now.'); let ev = [], n = 0; do { ev = ev.concat(one()); n++; } while (s.phase === 'run' && !ev.length && !S.contact(s).length); return { ok: true, steps: n, events: ev }; }
    if (m.type === 'fire') { const f = m.street && S.mapOf(s).features.find(q => q.edges.includes(this.edge(m.street))), r = S.fire(s, m.street ? { feature: f ? f.i : -1 } : { trap: this.corner(m.corner) }); return r.err ? said(r.err) : { ok: true, line: r.line, bought: r.bought }; }
    if (m.type === 'card') { const r = S.sacrifice(s, m.card); return r.err ? said(r.err) : { ok: true, line: r.line, bought: r.bought }; } if (m.type === 'fall') return said(S.fall(s, m.corner ? this.corner(m.corner) : null)); return said('No such move: ' + m.type);
  }
}
module.exports = { Game, HELP };
if (require.main === module) { const j = JSON.parse(require('fs').readFileSync(process.argv[2], 'utf8')), g = new Game({ seed: j.seed }); j.moves.forEach((m, i) => { const r = g.apply(m); if (i >= j.moves.length - 12) console.log(JSON.stringify(m), '->', JSON.stringify(r)); }); console.log(JSON.stringify(g.state(), null, 1).replace(/\n\s{3,}/g, ' ')); }
