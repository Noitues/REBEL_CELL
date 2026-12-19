// Node API for Mock R: plays a raid with no browser. new Game({seed}) -> g.state(), g.legal(), g.apply(move), g.help(), g.text().
// The state holds only what the screen shows. Same seed and moves = same raid.
'use strict';
const S = require('./sim.js'); const L = S.LEVERS, T = S.TRAITS;

const HELP = {
  say: '{type:"say", value:N}  (what the corp hears today; with no answer it hears the truth; N is the place in the trait\'s list of values)',
  jam: '{type:"jam", loud:true|false, team:N}',
  tip: '{type:"tip", loud:false, team:N, b:B}  (loud: every team, no team field; B is a building on the list, not yours)',
  dress: '{type:"dress", loud:false, b:B, ch:[[trait,value]]}  (loud: two changes; not your own, not a searched building, not a checked trait)',
  source: '{type:"source", loud:false}  (quiet: swap with the next lead; loud: the corp hears nothing today)',
  undo: '{type:"undo"}  (takes back this turn\'s crew move, or the answer)',
  end: '{type:"end"}  (END TURN)',
  preview: 'g.preview(N) tells what the list becomes with answer N: facts, not a forecast'
};
const name = (t, v) => S.said(t, v);

class Game {
  constructor(opts) { this.s = S.newRaid((opts && opts.seed) || 1); this.moves = []; this.seen = 0; }
  /** How to write every move. */
  help() { return HELP; }
  /** Everything the screen shows now. */
  state() {
    const s = this.s, q = S.lead(s), list = S.suspects(s), d = S.doubt(s), n = S.net(s);
    return { phase: s.phase, turn: s.turn + 1, evidence: s.ev, burn: L.BURN, yours: s.home, suspects: list, teamsDriveAt: L.SUSPECT_LIMIT,
      asks: q && { trait: q.t, name: T[q.t].name, again: q.again, values: T[q.t].vals, askedBefore: s.asked[q.t], truth: S.truth(s, q.t), lieCosts: S.lieCost(s, q.t) }, answer: s.ans, next: s.queue.slice(1, L.SHOWN).map(x => T[x.t].name),
      checksAtAsking: L.CHECKED, corpIsSure: S.sure(s), believes: s.leads.map(l => ({ trait: l.t, name: T[l.t].name, says: name(l.t, l.v), value: l.v, lie: l.lie, checked: l.sealed, backWithoutIt: S.suspects(s, l).length - list.length })), doubtedFirst: d && T[d.lead.t].name, burnedSources: s.burned.map(t => T[t].name), blackout: s.dark && { trait: T[s.dark.t].name, turns: s.dark.left },
      buildings: s.b.map(b => ({ id: b.id, col: b.id % S.COLS, row: Math.floor(b.id / S.COLS), traits: b.tr.slice(), kind: b.kind, searched: b.off, dressed: b.dressed.slice() })), bridgesOnStreets: s.bridges.slice(),
      teams: s.teams.map(t => ({ id: t.id, node: t.n, target: t.target, steps: t.target >= 0 ? n.dist[t.target][t.n] : null, searching: t.search, stopped: t.stop, jammed: t.jammed })),
      events: S.warned(s).map(e => ({ text: S.eventText(e), inTurns: e.at - s.turn })), crewMoveMade: s.crew, crewCosts: L.COST, result: s.result, log: s.log.slice(this.seen).map(l => l.text) };
  }
  preview(v) { const p = S.preview(this.s, v); return { suspects: p.list, nothingFits: p.empty, thrownOut: p.tossed.map(l => name(l.t, l.v) + (l.lie ? ' (lie)' : ' (true)')), teams: p.teams.map(t => ({ id: t.id, target: t.target, steps: t.path.length - 1, stopped: t.stop })) }; }
  /** Every legal move now. */
  legal() {
    const s = this.s, o = [], q = S.lead(s); if (s.phase !== 'raid') return o; if (q) T[q.t].vals.forEach((x, v) => o.push({ type: 'say', value: v })); const add = m => { if (!S.whyNot(s, m)) o.push(m); };
    if (!s.crew) [false, true].forEach(loud => {
      add({ type: 'source', loud }); s.teams.forEach(t => add({ type: 'jam', loud, team: t.id })); S.suspects(s).forEach(b => { if (loud) add({ type: 'tip', loud, b }); else s.teams.forEach(t => add({ type: 'tip', loud, team: t.id, b })); });
      const ch = []; T.forEach((t, i) => t.vals.forEach((x, v) => ch.push([i, v]))); s.b.forEach(b => ch.forEach((c, i) => { if (!loud) add({ type: 'dress', loud, b: b.id, ch: [c] }); else for (let j = i + 1; j < ch.length; j++) add({ type: 'dress', loud, b: b.id, ch: [c, ch[j]] }); }));
    });
    if (s.undo || s.ans !== null) o.push({ type: 'undo' }); o.push({ type: 'end' }); return o;
  }
  /** Takes one move. Returns '' or why it was refused. */
  apply(m) {
    const s = this.s; let e = ''; this.seen = s.log.length;
    if (m.type === 'say') e = S.answer(s, m.value); else if (m.type === 'undo') { if (!S.undo(s)) s.ans = null; this.seen = Math.min(this.seen, s.log.length); }
    else if (m.type === 'end') { if (s.phase !== 'raid') e = 'The raid is over.'; else S.endTurn(s); } else e = S.crew(s, m);
    if (!e) this.moves.push(m); return e;
  }
  /** The screen as a few lines of text, with what each answer would do. */
  text() {
    const x = this.state(), o = ['TURN ' + x.turn + ' evidence ' + x.evidence + '  yours ' + x.yours + '  suspects ' + x.suspects.map(b => b + (this.s.b[b].kind ? '(' + this.s.b[b].kind + ')' : '')).join(' ')]; if (x.result) return o.concat(JSON.stringify(x.result)).join('\n');
    o.push('believes: ' + x.believes.map(l => l.says + (l.lie ? ' LIE' : '') + (l.checked ? ' checked' : ' +' + l.backWithoutIt)).join(' | ') + (x.doubtedFirst ? '  doubted first: ' + x.doubtedFirst : '') + (x.burnedSources.length ? '  burned: ' + x.burnedSources : '') + (x.blackout ? '  blackout ' + x.blackout.trait + ' ' + x.blackout.turns : ''));
    o.push('teams: ' + x.teams.map(t => t.id + (t.stopped ? ' stopped ' + t.stopped : '') + (t.target < 0 ? ' waits' : ' -> ' + t.target + ' in ' + t.steps + (t.searching ? ' searching ' + t.searching : ''))).join(', ')); x.events.forEach(e => o.push('in ' + e.inTurns + ': ' + e.text));
    if (x.asks) { o.push('asks ' + x.asks.name + (x.asks.again ? ' again' : '') + ' (asking ' + (x.asks.askedBefore + 1) + ', checks from ' + L.CHECKED + ')' + ', next ' + x.next.join(', ')); x.asks.values.forEach((v, i) => { const p = this.preview(i); o.push('  [' + i + '] ' + v + (i === x.asks.truth ? ' TRUTH' : ' lie +' + x.asks.lieCosts) + ': ' + p.suspects.join(' ') + (p.nothingFits ? '  NOTHING FITS, throws out ' + p.thrownOut.join(', ') : '') + '  teams ' + p.teams.map(t => t.target + ' in ' + t.steps).join(', ')); }); } else o.push('no lead today');
    return o.join('\n');
  }
}
module.exports = { Game, HELP };
