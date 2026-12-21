// Node API for Mock S, version 5: plays a campaign of four raids with no browser. new Game({seed, jump}) -> g.state(), g.map(), g.apply(move), g.help().
// jump: true starts at raid 3 with picks. For one raid alone: new Game({seed, raid: 4, power: ["FOAM2", "CHAIN"], hard: true}).
// The state holds only what the screen shows. Same seed and moves = same campaign.
// By hand: node node_api.js <moves.json> prints the state after the moves in the file: {"seed": 1, "jump": false, "moves": [...]}
'use strict';
const S = require('./sim.js');
const HELP = {
  guard: '{type:"guard", who:"MOTH"}  (from raid 2 on, before the raid: who of your crew holds the site)', block: '{type:"block", street:"C1-C2"}  (planning; the same again takes a new one back. While they walk: one you held back, once a round)', trap: '{type:"trap", corner:"C1", kind:"JAM"}  (the same)',
  undo: '{type:"undo"}  (planning only)', start: '{type:"start"}', step: '{type:"step"}', run: '{type:"run"}  (steps until something is worth a look, and says what; when they are too late it plays to the end)', fire: '{type:"fire", corner:"C1"} or {type:"fire", street:"C1-C2"}  (a trap, or a bridge to raise or a street under an overpass to shut)',
  drive: '{type:"drive", from:"C1-C2", to:"C2-C3"}  (a GUNNER holds the site: moves a roadblock while they walk, once a round)', rearm: '{type:"rearm", corner:"C1"}  (a FIXER holds the site: a sprung trap is ready again, once a round)', card: '{type:"card", card:"GHOST"}  (once a raid; gone for the campaign)',
  close: '{type:"close"}  (after a raid)', pick: '{type:"pick", pick:"JAM2", drop:"CHAIN"}  (what a raid paid; drop only when you carry five; no pick keeps what you have)', netrun: '{type:"netrun", run:0|1|2, drop:"CHAIN"|"none"}  (between raids: its blocks, its upgrade or recruit, and the kind of raid it draws; drop only when you carry five)'
};
class Game {
  constructor(opts) { const o = opts || {}, seed = o.seed || 1; this.c = S.newCampaign(seed, !!o.jump); if (o.raid) { this.c.raid = o.raid - 1; this.c.power = o.power || []; this.c.phase = 'raid'; this.c.hard = !!o.hard; this.c.s = S.newRaid(S.raidSeed(seed, o.raid - 1), { raid: o.raid - 1, hard: !!o.hard, power: this.c.power, world: seed, crew: this.c.crew }); } this.moves = []; }
  get s() { return this.c.s; }
  help() { return HELP; }
  id(n) { return n < 0 ? null : S.mapOf(this.s).nodes[n].id; }
  street(e) { const q = S.mapOf(this.s).edges[e]; return this.id(q.a) + '-' + this.id(q.b); }
  corner(id) { const n = S.mapOf(this.s).nodes.find(q => q.id === id); return n ? n.i : -1; }
  edge(name) { const p = String(name).split('-').map(x => this.corner(x)), l = p[0] >= 0 && p[1] >= 0 ? S.mapOf(this.s).edges.find(e => e.a === p[0] && e.b === p[1] || e.a === p[1] && e.b === p[0]) : null; return l ? l.i : -1; }
  /** The streets of this raid. fromSite: blocks to the site with nothing in the way; round: 1 to 3. */
  map() { const m = S.mapOf(this.s); return { site: this.id(m.exit), comesFrom: this.id(m.entry), walked: m.lead.map(n => this.id(n)), roundLines: m.lines, corners: m.nodes.map(n => ({ id: n.id, x: Math.round(n.x), y: Math.round(n.y), fromSite: m.rest[n.i], round: S.roundOf(m, n.i) + 1, ground: this.ground(m.zone[n.i]), tunnel: n.tunnel >= 0 })), streets: m.edges.map(e => ({ id: this.street(e.i), kind: e.kind, ground: this.ground(m.lane[e.i]) })), gates: m.gates.map(e => this.street(e)) }; }
  ground(z) { return z === S.YOURS ? 'yours' : z === S.DMZ ? 'DMZ' : 'corp'; }
  /** What the screen shows now. */
  state() {
    const c = this.c, s = this.s, o = { phase: c.phase === 'raid' ? s.phase : c.phase, raid: c.raid + 1, hq: c.hq, brings: c.power.map(k => k + ': ' + S.POWER[k].say()) }, later = x => x ? ', joins in round ' + (x + 1) : '', crewSay = q => q.sign + ' (' + q.kind + ')'; if (c.results.length) o.results = c.results; Object.assign(o, { blocksHeld: S.blocksHeld(c), blocksLeftClean: c.open.reduce((n, d) => n + S.G.worldOf(c.seed).districts[d].size, 0), crew: c.crew.map(crewSay) });
    if (c.phase !== 'raid') {
      if (c.phase !== 'end') Object.assign(o, { mustReplace: c.power.length >= S.LEVERS.MAX_PICKS, theyComeNextFor: 'site ' + c.next + ', ' + S.G.worldOf(c.seed).districts[c.next].size + ' blocks' }); if (c.phase === 'gain') Object.assign(o, { picks: c.gains, offer: c.offer.map(k => k + ' (' + S.KIND_NAME[S.POWER[k].kind] + '): ' + S.POWER[k].say()) });
      if (c.phase === 'map') o.netruns = c.runs.map((q, i) => 'ABC'[i] + ': +' + q.size + ' blocks' + (q.back ? ' (' + q.back + ' of them left clean before)' : '') + ', draws a ' + (q.hard ? 'HARD' : 'NORMAL') + ' raid, ' + S.preview(c, i).own + ' of your blocks on their way' + (q.power ? ', ' + q.power + ': ' + S.POWER[q.power].say() : '') + (q.recruit ? ', recruit ' + crewSay(q.recruit) : '')); return o;
    }
    const m = S.mapOf(s); Object.assign(o, { kind: s.hard ? 'HARD' : 'NORMAL', round: s.round + 1, evidence: s.ev, wouldCostHQ: S.fate(s, s.ev).cost, marks: S.zones(s).map(z => (z.to ? z.from + 1 + '-' + z.to + ' left' : 'nothing left') + ': ' + z.say), steps: s.steps, coming: S.known(s).filter(u => u.from > s.round).map(u => S.unitName(u) + later(u.from) + ' at ' + this.id(u.door)) });
    if (s.phase === 'crew') o.who = s.packs.map(q => crewSay(q) + ' brings ' + q.traps.join(', ') + (q.blocks ? ', ' + q.blocks + ' roadblock' : '') + '. Holding the site: ' + S.CLASS[q.kind].hold()); else o.holdsTheSite = s.who + ' (' + s.skill + '): ' + S.CLASS[s.skill].hold(); if (s.safe) o.tooLate = 'They are too late.';
    if (s.phase === 'plan' || s.phase === 'run') Object.assign(o, { toPlace: s.stock, stillAllowedInDMZ: S.room(s), canGoUpLive: s.phase === 'run' ? S.inHand(s) : null, kit: S.KINDS.filter(k => s.kit[k]).map(k => k + ' x' + s.kit[k] + ': ' + S.TRAP[k].say(S.trapLen(s, k), S.has(s, k + '2'))), roadblocks: s.blocks.map(e => this.street(e)), traps: s.traps.map(t => ({ corner: this.id(t.n), kind: t.kind, found: t.found, catches: S.caught(s, t).map(S.unitName).join(', '), now: s.phase === 'run' ? S.why(s, { trap: t.n }) || 'ready' : 'set' })), sprung: s.fired.map(t => this.id(t.n) + ' ' + t.kind), units: S.live(s).map(u => ({ name: S.unitName(u), at: this.id(u.n), arrivesIn: u.n < 0 ? u.wait : 0, held: u.hold, back: u.back, cutting: u.cut, smashing: !!u.smash, hears: !!S.hears(s, u), way: S.route(s, u).map(n => this.id(n)).join(' ') })) });
    if (s.phase === 'run') { const near = new Set([].concat(...S.live(s).map(u => S.route(s, u).slice(0, 8)))); Object.assign(o, { features: m.features.filter(f => f.edges.some(e => near.has(m.edges[e].a) && near.has(m.edges[e].b))).map(f => f.type + ' ' + this.street(f.edges[0]) + ': ' + (S.why(s, { feature: f.i }) || 'ready')), cards: s.sacrificed ? [] : s.cards.map(k => k + ': ' + S.CARDS[k].say()) }); }
    if (s.phase === 'done') Object.assign(o, { result: s.result, burned: S.burned(s), cardsGone: s.gone }); return o;
  }
  /** Makes a move. Returns {ok, why} or what happened. */
  apply(m) {
    const c = this.c, s = this.s, said = e => ({ ok: !e, why: e }); this.moves.push(m); if (m.type === 'pick') return said(S.pick(c, m.pick || null, m.drop)); if (m.type === 'netrun') return said(S.run(c, m.run, m.drop)); if (m.type === 'close') return said(S.closeRaid(c)); if (c.phase !== 'raid') return said('Not now.');
    const one = () => { const ev = S.step(s), stop = S.halt(s, ev).map(w => w.say + (w.x ? ' (at ' + (w.x.trap !== undefined ? this.id(w.x.trap) : this.street(S.mapOf(s).features[w.x.feature].edges[0])) + ')' : '')); return { ev: ev.map(e => Object.assign({}, e, e.n !== undefined ? { n: this.id(e.n) } : {}, e.e !== undefined ? { e: this.street(e.e) } : {})), stop }; };
    if (m.type === 'guard') return said(S.guard(s, m.who)); if (m.type === 'block') return said(S.block(s, this.edge(m.street))); if (m.type === 'trap') return said(S.trap(s, this.corner(m.corner), m.kind)); if (m.type === 'undo') return said(S.undo(s));
    if (m.type === 'start') { const e = S.start(s); if (e) return said(e); const l = S.news(s); S.tell(s, l); return { ok: true, stop: l.map(w => w.say) }; } if (m.type === 'drive') return said(S.drive(s, this.edge(m.from), this.edge(m.to))); if (m.type === 'rearm') return said(S.rearm(s, this.corner(m.corner)));
    if (m.type === 'step' || m.type === 'run') { if (s.phase !== 'run') return said('Not now.'); if (m.type === 'run' && !s.safe) { const l = S.news(s); if (l.length) { S.tell(s, l); return { ok: true, steps: 0, events: [], stop: l.map(w => w.say) }; } } let ev = [], n = 0, r; do { r = one(); ev = ev.concat(r.ev); n++; } while (m.type === 'run' && s.phase === 'run' && !r.stop.length); return { ok: true, steps: n, events: ev, stop: r.stop }; }
    if (m.type === 'fire') { const e = m.street ? this.edge(m.street) : -1, f = m.street && S.mapOf(s).features.find(q => q.edges.includes(e)), r = S.fire(s, m.street ? { feature: f ? f.i : -1 } : { trap: this.corner(m.corner) }); return r.err ? said(r.err) : Object.assign({ ok: true }, r); }
    if (m.type === 'card') { const r = S.sacrifice(s, m.card); return r.err ? said(r.err) : Object.assign({ ok: true }, r); } return said('No such move: ' + m.type);
  }
}
module.exports = { Game, HELP };
if (require.main === module) { const j = JSON.parse(require('fs').readFileSync(process.argv[2], 'utf8')), g = new Game(j); j.moves.forEach((m, i) => { const r = g.apply(m); if (i >= j.moves.length - 12) console.log(JSON.stringify(m), '->', JSON.stringify(r)); }); console.log(JSON.stringify(g.state(), null, 1).replace(/\n\s{3,}/g, ' ')); }
