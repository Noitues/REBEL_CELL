// Node API for Mock S: plays a campaign of four raids with no browser. new Game({seed, jump}) -> g.state(), g.map(), g.apply(move), g.help().
// jump: true starts at raid 3 with picks. For one raid alone: new Game({seed, raid: 4, power: ["TINKER", "CHAIN"]}).
// The state holds only what the screen shows. Same seed and moves = same campaign.
// By hand: node node_api.js <moves.json> prints the state after the moves in the file: {"seed": 1, "jump": false, "moves": [...]}
'use strict';
const S = require('./sim.js');
const HELP = {
  hack: '{type:"hack", how:"quiet"|"loud"}', loan: '{type:"loan", loan:"GLUE"} or {type:"loan"} for none', block: '{type:"block", street:"A1-B1"}  (planning; the same again takes it back)', trap: '{type:"trap", corner:"B1", kind:"JAM"}  (planning; the same corner again takes it back)',
  undo: '{type:"undo"}  (planning only)', start: '{type:"start"}', step: '{type:"step"}', run: '{type:"run"}  (steps until something is worth a look, and says what)', fire: '{type:"fire", corner:"B1"} or {type:"fire", street:"A1-B1"}  (a trap, or a bridge to raise or a street under the motorway to shut)',
  drive: '{type:"drive", from:"A1-B1", to:"B1-C1"}  (DRIVER: moves a roadblock, once a stage)', rearm: '{type:"rearm", corner:"B1"}  (TINKER: a sprung trap is ready again, once a stage)',
  card: '{type:"card", card:"GHOST"}  (once a raid; gone for the campaign)', loot: '{type:"loot", prize:0|1}  (again: back to burning)', fall: '{type:"fall", corner:"B1"} or {type:"fall"}  (takes that trap along)',
  close: '{type:"close"}  (after a raid: on to the picks)', pick: '{type:"pick", pick:"TINKER"}  (between raids)'
};

class Game {
  constructor(opts) { const o = opts || {}, seed = o.seed || 1; this.c = S.newCampaign(seed, !!o.jump); if (o.raid) { this.c.raid = o.raid - 1; this.c.power = o.power || []; this.c.s = S.newRaid(S.raidSeed(seed, o.raid - 1), { raid: o.raid - 1, power: this.c.power }); } this.moves = []; }
  get s() { return this.c.s; }
  help() { return HELP; }
  id(n) { return n < 0 ? null : S.mapOf(this.s).nodes[n].id; }
  street(e) { const q = S.mapOf(this.s).edges[e]; return this.id(q.a) + '-' + this.id(q.b); }
  corner(id) { const n = S.mapOf(this.s).nodes.find(q => q.id === id); return n ? n.i : -1; }
  edge(name) { const e = S.mapOf(this.s).edges.find(q => { const a = this.id(q.a), b = this.id(q.b); return a + '-' + b === name || b + '-' + a === name; }); return e ? e.i : -1; }
  /** The fixed board of this stage. */
  map() { const m = S.mapOf(this.s); return { name: m.name, walked: m.lead.map(n => this.id(n)), exit: this.id(m.exit), corners: m.nodes.map(n => ({ id: n.id, x: n.x, y: n.y, tunnel: n.tunnel >= 0 })), streets: m.edges.map(e => ({ id: this.street(e.i), kind: e.kind })) }; }
  /** What the screen shows now. */
  state() {
    const c = this.c, s = this.s, o = { phase: c.phase === 'raid' ? s.phase : c.phase, raid: c.raid + 1, hq: c.hq, brings: c.power.map(k => k + ': ' + S.POWER[k].say()) }; if (c.results.length) o.results = c.results;
    if (c.phase !== 'raid') { if (c.phase === 'pick') Object.assign(o, { picks: c.picks, offer: c.offer.map(k => k + ' (' + S.KIND_NAME[S.POWER[k].kind] + '): ' + S.POWER[k].say()), coming: S.coming(c).map(x => x[0] + (x[1] ? ' from stage ' + (x[1] + 1) : '')) }); return o; }
    Object.assign(o, { stage: s.stage + 1, evidence: s.ev, steps: s.steps }); if (s.phase === 'hack') o.coming = s.units.map(u => S.unitName(u) + (u.from ? ' from stage ' + (u.from + 1) : ''));
    if (s.phase === 'loan') { o.offer = s.offer.map(k => Object.assign({ id: k }, S.LOANS[k])); o.dealt = s.kit; }
    if (s.phase === 'plan' || s.phase === 'run') Object.assign(o, { limits: S.limits(s), kit: S.KINDS.filter(k => s.kit[k]).map(k => k + ' x' + S.left(s, k) + ': ' + S.TRAP[k].say(S.trapLen(s, k), S.has(s, k + '2'))), roadblocks: s.blocks.map(e => this.street(e)), traps: s.traps.map(t => ({ corner: this.id(t.n), kind: t.kind, found: t.found, catches: S.caught(s, t).map(S.unitName).join(', '), now: s.phase === 'run' ? S.why(s, { trap: t.n }) || 'ready' : 'set' })), firstAtExitIn: S.eta(s), units: S.live(s).map(u => ({ name: S.unitName(u), at: this.id(u.n), arrivesIn: u.n < 0 ? u.wait : 0, held: u.hold, back: u.back, cutting: u.cut, smashing: !!u.smash, hears: !!S.hears(s, u), way: S.route(s, u).map(n => this.id(n)).join(' ') })) });
    if (s.phase === 'run') Object.assign(o, { features: S.mapOf(s).features.map(f => f.type + ' ' + this.street(f.edges[0]) + ': ' + (S.why(s, { feature: f.i }) || 'ready')), cards: s.sacrificed ? [] : s.cards.map(k => k + ': ' + S.CARDS[k].say()), prizes: s.stretch ? s.prizes.map(p => p.kind + ' ' + p.got + '/' + p.need) : [], looting: s.loot });
    if (s.phase === 'fall') o.keep = s.traps.map(t => this.id(t.n) + ' ' + t.kind); if (s.phase === 'done') Object.assign(o, { result: s.result, burned: S.burned(s), prizes: s.haul, cardsGone: s.gone }); return o;
  }
  /** Makes a move. Returns {ok, why} or what happened. */
  apply(m) {
    const c = this.c, s = this.s, said = e => ({ ok: !e, why: e }); this.moves.push(m); if (m.type === 'pick') return said(S.pick(c, m.pick)); if (m.type === 'close') return said(S.closeRaid(c)); if (c.phase !== 'raid') return said('Not now.');
    const one = () => { const ev = S.step(s), stop = S.halt(s, ev).map(w => w.say + (w.x ? ' (at ' + (w.x.trap !== undefined ? this.id(w.x.trap) : this.street(S.mapOf(s).features[w.x.feature].edges[0])) + ')' : '')); return { ev: ev.map(e => Object.assign({}, e, e.n !== undefined ? { n: this.id(e.n) } : {}, e.e !== undefined ? { e: this.street(e.e) } : {})), stop }; };
    if (m.type === 'hack') return said(S.hack(s, m.how)); if (m.type === 'loan') return said(S.loan(s, m.loan || null)); if (m.type === 'block') return said(S.block(s, this.edge(m.street))); if (m.type === 'trap') return said(S.trap(s, this.corner(m.corner), m.kind)); if (m.type === 'undo') return said(S.undo(s));
    if (m.type === 'start') { const e = S.start(s); if (e) return said(e); const l = S.news(s); S.tell(s, l); return { ok: true, stop: l.map(w => w.say) }; } if (m.type === 'loot') return said(S.loot(s, m.prize)); if (m.type === 'drive') return said(S.drive(s, this.edge(m.from), this.edge(m.to))); if (m.type === 'rearm') return said(S.rearm(s, this.corner(m.corner)));
    if (m.type === 'step' || m.type === 'run') { if (s.phase !== 'run') return said('Not now.'); let ev = [], n = 0, r; do { r = one(); ev = ev.concat(r.ev); n++; } while (m.type === 'run' && s.phase === 'run' && !r.stop.length && !r.ev.some(e => e.type === 'prize')); return { ok: true, steps: n, events: ev, stop: r.stop }; }
    if (m.type === 'fire') { const f = m.street && S.mapOf(s).features.find(q => q.edges.includes(this.edge(m.street))), r = S.fire(s, m.street ? { feature: f ? f.i : -1 } : { trap: this.corner(m.corner) }); return r.err ? said(r.err) : Object.assign({ ok: true }, r); }
    if (m.type === 'card') { const r = S.sacrifice(s, m.card); return r.err ? said(r.err) : Object.assign({ ok: true }, r); } if (m.type === 'fall') return said(S.fall(s, m.corner ? this.corner(m.corner) : null)); return said('No such move: ' + m.type);
  }
}
module.exports = { Game, HELP };
if (require.main === module) { const j = JSON.parse(require('fs').readFileSync(process.argv[2], 'utf8')), g = new Game(j); j.moves.forEach((m, i) => { const r = g.apply(m); if (i >= j.moves.length - 12) console.log(JSON.stringify(m), '->', JSON.stringify(r)); }); console.log(JSON.stringify(g.state(), null, 1).replace(/\n\s{3,}/g, ' ')); }
