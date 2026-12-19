// Node API for Mock Q: plays a raid with no browser. new Game({seed, map}) -> g.state(), g.legal(), g.apply(move), g.help().
// The state holds only what the screen shows. Same seed and moves = same raid.
'use strict';
const S = require('./sim.js'); const L = S.LEVERS;

const HELP = {
  trick: '{type:"trick", kind:"closure", street:"h2_1"} or {type:"trick", kind:"light"|"address", node:N}  (planning)',
  untrick: 'the same fields with type "untrick"  (planning: takes it back)',
  post: '{type:"post", cell:0-3, node:N}  (planning: where a cell starts; cells are 0 GUNNER, 1 SAPPER, 2 HACKER, 3 FIXER)',
  pick: '{type:"pick", play:"DECOY"}  (planning: take or drop one of the plays; ' + L.PICKS + ' needed)',
  start: '{type:"start"}  (planning: the raid begins)',
  move: '{type:"move", cell:C, node:N}  (up to ' + L.MOVE + ' streets or alleys)',
  strike: '{type:"strike", cell:C, loud:true|false, at:X, fade:N, to:M}  (at: a squad id for GUNNER and FIXER, a junction for HACKER, a street id for SAPPER; to: FIXER only, where the call sends it; fade: the junction the cell ends on)',
  low: '{type:"low", cell:C}  (stay put; a hot cell nobody is after goes cold)',
  play: '{type:"play", play:P, a:.., b:..}  (one a turn: SWAP a,b cells; DECOY, FRESH a junction; WIPE a scene number; CLOSE a street id; RUN a cell, b junction; RED, COLD nothing)',
  undo: '{type:"undo"}  (takes back the last order or play of this turn)',
  end: '{type:"end"}  (END TURN: the evidence burns, then every squad moves as shown)'
};

class Game {
  constructor(opts) { opts = opts || {}; this.s = S.newRaid(opts.seed || 1, opts.map); this.moves = []; this.seen = 0; }
  /** How to write every move. */
  help() { return HELP; }
  street(id) { const e = S.mapOf(this.s).byId[id]; return e ? e.i : -1; }
  /** The fixed board: junctions with their places, streets and alleys, the site, the entries. */
  map() {
    const s = this.s, m = S.mapOf(s);
    return { name: m.name, site: s.site, entries: s.entries, sideEntries: m.side, junctions: m.nodes.map(n => ({ id: n.id, x: n.x, y: n.y, yard: n.yard })), streets: m.edges.map(e => ({ id: e.id, a: e.a, b: e.b, alley: e.alley, bridge: e.bridge })) };
  }
  /** Everything the screen shows now. */
  state() {
    const s = this.s, m = S.mapOf(s), id = e => m.edges[e].id, it = S.intents(s);
    const out = { phase: s.phase, turn: s.turn + 1, evidence: s.ev, burn: L.BURN, map: s.map, site: s.site,
      closures: s.close.map(id), lights: s.lights.slice(), addresses: s.addr.slice(),
      cells: s.cells.map((c, i) => ({ cell: i, cls: c.cls, node: c.n, hot: c.hot, out: c.out, ordered: c.order, hunted: S.hunted(s, i) })),
      squads: s.squads.map(q => { const t = it[q.id] || {}, r = S.routeOf(s, q); return { id: q.id, kind: q.kind, node: q.n, next: t.path, doing: t.mode, chases: t.cell >= 0 ? S.CLASSES[t.cell] : t.cell === -1 ? 'DECOY' : null, catches: t.catches >= 0 ? S.CLASSES[t.catches] : null, addsEvidence: t.adds || 0, heading: t.goal, stoppedFor: q.stop, braced: !!q.steady, patience: Math.max(0, L.PATIENCE - q.led), wary: Object.keys(S.BIT).filter(k => q.wary & S.BIT[k]), turnsToSite: r.turns, route: r.path }; }),
      coming: s.due.map(d => ({ id: d.id, kind: d.kind, turn: d.at + 1, entry: d.entry, turnsToSite: S.routeDue(s, d).turns })),
      blocked: s.fires.map(f => ({ street: id(f.e), turns: f.t, by: f.fire ? 'car' : 'bridge shut' })), streetsUsed: s.used.map(id), dark: s.dark.map(d => ({ nodes: d.ns, turns: d.t })), curfew: s.curfew,
      scenes: s.scenes.map((c, i) => ({ scene: i, node: c.n, evidence: c.ev })), decoys: s.decoys.map(d => ({ node: d.n, turns: d.t })),
      events: S.warned(s).map(e => ({ text: S.eventText(e), inTurns: e.at - s.turn, where: e.kind === 'BRIDGE' ? id(e.arg) : e.kind === 'COLUMN' ? e.arg : null })),
      plays: s.phase === 'plan' ? s.picks.slice() : s.plays.slice(), playUsed: s.played, result: s.result, log: s.log.slice(this.seen).map(l => l.text) };
    return out;
  }
  /** Every legal move now. Strikes list every target with every place to fade to. */
  legal() {
    const s = this.s, m = S.mapOf(s), o = [], id = e => m.edges[e].id;
    if (s.phase === 'done') return o;
    if (s.phase === 'plan') {
      m.edges.forEach(e => { if (!S.whyTrick(s, 'closure', e.i)) o.push({ type: 'trick', kind: 'closure', street: e.id }); });
      ['light', 'address'].forEach(k => m.nodes.forEach(n => { if (!S.whyTrick(s, k, n.id)) o.push({ type: 'trick', kind: k, node: n.id }); }));
      s.close.forEach(e => o.push({ type: 'untrick', kind: 'closure', street: id(e) })); s.lights.forEach(n => o.push({ type: 'untrick', kind: 'light', node: n })); s.addr.forEach(n => o.push({ type: 'untrick', kind: 'address', node: n }));
      s.cells.forEach((c, i) => m.nodes.forEach(n => { if (n.id !== s.site && s.entries.indexOf(n.id) < 0 && !s.cells.some(x => x.n === n.id)) o.push({ type: 'post', cell: i, node: n.id }); }));
      S.PLAY_ORDER.forEach(p => { if (s.picks.indexOf(p) >= 0 || s.picks.length < L.PICKS) o.push({ type: 'pick', play: p }); });
      if (s.picks.length === L.PICKS) o.push({ type: 'start' }); return o;
    }
    s.cells.forEach((c, i) => {
      if (S.freeCell(s, i)) return; o.push({ type: 'low', cell: i }); S.movesOf(s, i).forEach(n => o.push({ type: 'move', cell: i, node: n }));
      [false, true].forEach(loud => S.targets(s, i, loud).forEach(at => (c.cls === 'FIXER' ? S.callSpots(s, S.squad(s, at), loud) : [undefined]).forEach(to => S.fadesOf(s, i).forEach(fade => { const x = { type: 'strike', cell: i, loud, at: c.cls === 'SAPPER' ? id(at) : at, fade }; if (to !== undefined) x.to = to; o.push(x); }))));
    });
    s.plays.forEach(p => {
      const add = (a, b) => { if (!S.whyPlay(s, p, a, b)) { const x = { type: 'play', play: p }; if (a !== undefined) x.a = p === 'CLOSE' ? id(a) : a; if (b !== undefined) x.b = b; o.push(x); } };
      if (p === 'RED' || p === 'COLD') add(); else if (p === 'SWAP') { for (let a = 0; a < 4; a++) for (let b = a + 1; b < 4; b++) add(a, b); } else if (p === 'WIPE') s.scenes.forEach((x, i) => add(i)); else if (p === 'CLOSE') m.edges.forEach(e => add(e.i)); else if (p === 'RUN') { for (let a = 0; a < 4; a++) m.nodes.forEach(n => add(a, n.id)); } else m.nodes.forEach(n => add(n.id));
    });
    if (s.undo.length) o.push({ type: 'undo' }); o.push({ type: 'end' }); return o;
  }
  /** Takes one move. Returns '' or why it was refused. */
  apply(mv) {
    const s = this.s; let e = ''; this.seen = s.log.length;
    if (mv.type === 'trick' || mv.type === 'untrick') e = S[mv.type](s, mv.kind, mv.kind === 'closure' ? this.street(mv.street) : mv.node);
    else if (mv.type === 'post') e = S.post(s, mv.cell, mv.node); else if (mv.type === 'pick') e = S.pick(s, mv.play); else if (mv.type === 'start') e = S.start(s);
    else if (mv.type === 'move') e = S.doMove(s, mv.cell, mv.node); else if (mv.type === 'low') e = S.doLow(s, mv.cell);
    else if (mv.type === 'strike') e = S.doStrike(s, mv.cell, s.cells[mv.cell] && s.cells[mv.cell].cls === 'SAPPER' ? this.street(mv.at) : mv.at, mv.loud, mv.fade, mv.to);
    else if (mv.type === 'play') e = S.play(s, mv.play, mv.play === 'CLOSE' ? this.street(mv.a) : mv.a, mv.b);
    else if (mv.type === 'undo') { e = S.undo(s) ? '' : 'Nothing to undo.'; this.seen = Math.min(this.seen, s.log.length); }
    else if (mv.type === 'end') { if (s.phase !== 'raid') e = 'The raid is not running.'; else S.endTurn(s); } else e = 'Unknown move.';
    if (!e) this.moves.push(mv); return e;
  }
}
module.exports = { Game, HELP };
