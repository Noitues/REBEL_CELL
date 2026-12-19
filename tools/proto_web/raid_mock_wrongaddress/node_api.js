// Node API for Mock R: plays a raid with no browser. new Game({seed}) -> g.state(), g.legal(), g.apply(move), g.preview(answer), g.help(), g.text().
// The state holds only what the screen shows. Same seed and moves = same raid.
'use strict';
const S = require('./sim.js'); const L = S.LEVERS, T = S.TRAITS;

const HELP = {
  frame: '{type:"frame", b:B}  (first move of a raid: the building that takes the fall; later once more, for evidence)',
  say: '{type:"say", value:N}  (what the corp hears today; with no answer it hears the truth; N is the place in the trait\'s list of values)',
  dress: '{type:"dress", loud:false, b:B, ch:[[trait,value]]}  (loud: two changes; not your own, not a searched building, not a backed trait)',
  plant: '{type:"plant", loud:true|false, t:trait}  (support for a lead that fits the frame)',
  jam: '{type:"jam", loud:true|false, team:N}',
  hold: '{type:"hold", loud:false}  (the corp asks its next best question)  or {type:"hold", loud:true, t:trait}  (you choose the question)',
  undo: '{type:"undo"}  (takes back this turn\'s crew move or new frame, or the answer)',
  end: '{type:"end"}  (END TURN)',
  preview: 'g.preview(N) plays the whole turn with answer N on a copy: facts, this turn only'
};
const name = t => T[t].name;

class Game {
  constructor(opts) { this.s = S.newRaid((opts && opts.seed) || 1); this.moves = []; this.seen = 0; }
  /** How to write every move. */
  help() { return HELP; }
  /** Everything the screen shows now. */
  state() {
    const s = this.s, q = s.ask, n = S.net(s), falls = S.doubt(s);
    return { phase: s.phase, turn: s.turn + 1, evidence: s.ev, burn: L.BURN, yours: s.home, frame: s.frame, frameMoved: s.moved, case: S.caseOf(s), caseFull: S.caseFull(), backedAt: L.BACK, suspects: S.suspects(s),
      asks: q < 0 || s.phase !== 'raid' ? null : { trait: q, name: name(q), values: T[q].vals, truth: S.truth(s, q), splitsTo: S.split(s, q), burned: S.known(s, q) }, alsoAtHand: s.shown.filter(t => t !== q).map(t => ({ name: name(t), splitsTo: S.split(s, t) })), answer: s.ans,
      leads: T.map((t, i) => ({ trait: i, name: t.name, says: s.says[i] < 0 ? null : t.vals[s.says[i]], value: s.says[i], lie: S.isLie(s, i), support: s.sup[i], backed: S.backed(s, i), fitsFrame: S.fitsFrame(s, i), marks: s.marks[i], burned: S.known(s, i) })), fallsFirst: falls.slice(0, 2).map(name), blackout: s.dark && { trait: name(s.dark.t), turns: s.dark.left },
      buildings: s.tr.map((tr, b) => ({ id: b, col: b % S.COLS, row: Math.floor(b / S.COLS), traits: tr.slice(), kind: s.kind[b], searched: !!(s.off >> b & 1), dressed: s.dressed[b].slice() })), bridgesOnStreets: s.bridges.slice(),
      teams: s.teams.map(t => ({ id: t.id, node: t.n, target: t.target, steps: t.target >= 0 ? n.dist[t.target][t.n] : null, atDoor: S.there(t), stopped: t.stop, jammed: t.jammed })),
      events: S.warned(s).map(e => ({ text: S.eventText(e), inTurns: e.at - s.turn })), crewMoveMade: s.crew, crewCosts: L.COST, moveCosts: L.MOVE, result: s.result, log: s.log.slice(this.seen).map(l => l.text) };
  }
  preview(v) { const p = S.preview(this.s, v), c = p.state; return { steps: p.steps.filter(x => x.k !== 'burn').map(x => x.text), suspects: p.list, caseAfter: p.caseNow, fallsNext: p.falls.map(name), evidence: c.ev, result: c.result, teams: c.teams.map(t => ({ id: t.id, target: t.target, steps: t.target >= 0 ? S.net(c).dist[t.target][t.n] : null, stopped: t.stop })) }; }
  /** Every legal move now. */
  legal() {
    const s = this.s, o = [], all = T.map((t, i) => i), q = s.ask; if (s.phase === 'done') return o; s.tr.forEach((x, b) => { if (!S.whyNotFrame(s, b)) o.push({ type: 'frame', b }); }); if (s.phase === 'pick') return o;
    if (q >= 0) T[q].vals.forEach((x, v) => { if (!S.known(s, q) || v === S.truth(s, q)) o.push({ type: 'say', value: v }); }); const add = m => { if (!S.whyNot(s, m)) o.push(m); };
    if (!s.crew) [false, true].forEach(loud => {
      s.teams.forEach(t => add({ type: 'jam', loud, team: t.id })); all.forEach(t => add({ type: 'plant', loud, t })); if (loud) all.forEach(t => add({ type: 'hold', loud, t })); else add({ type: 'hold', loud });
      const ch = []; T.forEach((t, i) => t.vals.forEach((x, v) => ch.push([i, v]))); s.tr.forEach((x, b) => ch.forEach((c, i) => { if (!loud) add({ type: 'dress', loud, b, ch: [c] }); else for (let j = i + 1; j < ch.length; j++) add({ type: 'dress', loud, b, ch: [c, ch[j]] }); }));
    });
    if (s.undo || s.ans !== null) o.push({ type: 'undo' }); o.push({ type: 'end' }); return o;
  }
  /** Takes one move. Returns '' or why it was refused. */
  apply(m) {
    const s = this.s; let e = ''; this.seen = s.log.length;
    if (m.type === 'say') e = S.answer(s, m.value); else if (m.type === 'frame') e = S.frame(s, m.b); else if (m.type === 'undo') { if (!S.undo(s)) s.ans = null; this.seen = Math.min(this.seen, s.log.length); }
    else if (m.type === 'end') { if (s.phase !== 'raid') e = s.phase === 'pick' ? 'Pick the building to frame first.' : 'The raid is over.'; else S.endTurn(s); } else e = S.crew(s, m);
    if (!e) this.moves.push(m); return e;
  }
  /** The screen as a few lines of text, with everything each answer would do this turn. */
  text() {
    const x = this.state(), s = this.s, tag = b => b + (b === s.frame ? '(FRAME)' : s.kind[b] ? '(' + s.kind[b] + ')' : ''), looks = b => S.TRAITS.map((t, i) => t.vals[s.tr[b][i]].replace(/^an? | of the river| power draw| at night| roof/g, '')).join(', ');
    if (x.result) return 'OVER: ' + JSON.stringify(x.result);
    if (x.phase === 'pick') return ['PICK THE FRAME. Yours is ' + s.home + ': ' + looks(s.home)].concat(s.tr.map((tr, b) => b === s.home ? '' : '  ' + tag(b) + ': ' + S.apart(tr, s.tr[s.home]) + ' lies, ' + Math.min(...s.teams.map(t => S.net(s).dist[b][t.n])) + ' steps from a team: ' + looks(b)).filter(Boolean)).join('\n');
    const o = ['TURN ' + x.turn + '  evidence ' + x.evidence + '  case ' + x.case + '/' + x.caseFull + '  yours ' + x.yours + (x.frame < 0 ? '  NO FRAME' : '  frame ' + x.frame + ': ' + looks(x.frame)) + '  suspects ' + (x.suspects.map(tag).join(' ') || 'none')];
    o.push('leads: ' + x.leads.map(l => l.name + ' ' + (l.says === null ? '-' : '"' + l.says + '"' + (l.lie ? ' LIE' : '') + ' ' + l.support + '/' + L.BACK + (l.fitsFrame ? ' fits' : ' NOT the frame')) + (l.burned ? ' burned' : l.marks ? ' marked' : '')).join(' | ') + (x.blackout ? '  blackout ' + x.blackout.trait + ' ' + x.blackout.turns : ''));
    o.push('falls first: ' + (x.fallsFirst.join(', then ') || 'nothing') + '.  teams: ' + x.teams.map(t => t.id + (t.stopped ? ' stopped ' + t.stopped : '') + (t.target < 0 ? ' waits' : t.atDoor ? ' at ' + tag(t.target) : ' -> ' + tag(t.target) + ' in ' + t.steps)).join(', ')); x.events.forEach(e => o.push('in ' + e.inTurns + ': ' + e.text));
    if (!x.asks) return o.concat('no question today').join('\n');
    o.push('asks ' + x.asks.name + ' (biggest group ' + x.asks.splitsTo + '); also at hand: ' + x.alsoAtHand.map(a => a.name + ' ' + a.splitsTo).join(', '));
    x.asks.values.forEach((v, i) => { if (x.asks.burned && i !== x.asks.truth) return; const p = this.preview(i), c = S.price(s, i); o.push('  [' + i + '] ' + v + (i === x.asks.truth ? ' TRUTH' : ' LIE') + (c.ev ? ' +' + c.ev : '') + (c.same ? ' same story' : c.contra ? ' NEW STORY' + (c.burns ? ', burns the source' : ', a mark') : '') + (s.frame >= 0 && s.tr[s.frame][x.asks.trait] === i ? ' (frame)' : '') + ': suspects ' + (p.suspects.map(tag).join(' ') || 'none') + ', case ' + p.caseAfter + ', evidence ' + p.evidence + '; ' + p.steps.filter(t => !/^The corp hears|drives on|stands still/.test(t)).join(' ')); });
    return o.join('\n');
  }
}
module.exports = { Game, HELP };
