// The game log of the joined campaign. Seed + moves is the whole game: raid moves under the names of Slow Burn, netrun moves as {m: "net", a: [id]}.
// In the page every game is kept as in Slow Burn 13 (games/<id>), where the page is allowed to. Read one back: node log.js <game.json>
'use strict';
(function (root) {
  const WAIT = 3000;
  /** The game in words, one line a move; the planning of a raid (placing, taking back) as one line. */
  function tell(G, game) {
    const S = G.S, out = ['Campaign ' + game.seed + (game.jump === 'raid4' ? ' from raid 4' : game.jump === 'last' ? ' from the last netrun' : '') + ', build ' + game.build], small = ['block', 'trap', 'undo', 'post', 'guard']; let plan = 0;
    const j = G.replay(game, (e, j, r, i) => {
      if (i) return; const a = e.a || [], no = e.no ? '  REFUSED: ' + e.no : '', say = t => { if (plan) { out.push('  planned: ' + plan + ' moves'); plan = 0; } out.push('  ' + e.t + 's ' + t + no); };
      if (small.includes(e.m)) { plan++; return; } if (e.m === 'net') { const s = j.C.S; say('net ' + a[0] + (s ? ' (turn ' + s.turn + ', integrity ' + s.integ + ')' : '')); return; }
      if (e.m === 'closeRaid') { const q = j.c.results[j.c.results.length - 1]; say('RAID ' + (q ? j.c.results.length + ', HEAT ' + q.heat + ': ' + q.left + ' evidence left, -' + q.cost + '%, HQ ' + j.c.hq + '%' : '')); return; }
      if (e.m === 'run') say('chose netrun ' + 'ABC'[a[0]] + (a[1] ? ', giving up ' + a[1] : '')); else if (e.m === 'runner') say(a[0] + ' runs: ' + G.where()); else if (e.m === 'back') say('back to the map'); else if (e.m === 'skip') say('TEST: won without playing'); else if (e.m === 'on') say('went on'); else say(e.m + (e.n > 1 ? ' x' + e.n : '') + (a.length ? ' ' + JSON.stringify(a) : ''));
      if (j.hand && e.m !== 'on') out.push(j.hand.net + ': ' + j.hand.say.join(' ')); if (j.end) out.push(j.end.won ? 'CAMPAIGN WON by ' + j.end.sign : 'CAMPAIGN LOST: ' + j.end.why);
    }); out.push('Now: ' + G.where() + ', HQ ' + j.c.hq + '%, crew ' + (j.c.crew.map(q => q.sign).join(' ') || 'nobody')); return out;
  }
  /** The page: keeps the running game a little after each move, one write at a time. note() after every move; show(text) tells the player. */
  function keep(G, show) {
    let db = null, busy = false, timer = 0, failed = 0; const queue = new Map(), ids = new WeakMap(), none = () => show('Game log: off here');
    const pack = j => ({ build: G.BUILD, seed: j.seed, jump: j.jump, at: j.at, saved: new Date().toISOString(), raid: j.c.results.length + 1, phase: G.phase(), hq: j.c.hq, crew: j.c.crew.map(x => x.sign + ' ' + x.kind), power: j.c.power, nets: j.nets, results: j.c.results.map(q => Object.assign({}, q)), decks: j.C.crew.map(o => o.cs + ' ' + o.deck.length), end: j.end, count: j.moves.length, moves: JSON.stringify(j.moves) });
    const later = () => { if (!timer) timer = root.setTimeout(save, WAIT * Math.min(20, 1 + failed)); };
    function save() { timer = 0; if (!db || busy || !queue.size) return; const [id, j] = queue.entries().next().value; queue.delete(id); busy = true; db.doc('games/' + id).set(pack(j)).then(() => { failed = 0; show('Game log: saved'); }, () => { failed++; if (!queue.has(id)) queue.set(id, j); show('Game log: not saved, trying again'); }).then(() => { busy = false; if (queue.size) later(); }); }
    if (root.claude && root.claude.use) root.claude.use('db').then(x => { db = x; if (!db) { none(); return; } show('Game log: on'); if (queue.size) later(); }, none); else none();
    return () => { const j = G.game; if (!j) return; if (!ids.has(j)) { j.at = new Date().toISOString(); ids.set(j, 'k' + Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36)); } queue.set(ids.get(j), j); if (db) later(); };
  }
  if (typeof module === 'object' && module.exports) {
    module.exports = { tell };
    if (require.main === module) { const j = JSON.parse(require('fs').readFileSync(process.argv[2], 'utf8')), d = j.data || j; if (typeof d.moves === 'string') d.moves = JSON.parse(d.moves); console.log(tell(require('./node_api.js').core(), d).join('\n')); }
  } else root.JoinedLog = { tell, keep };
})(typeof self !== 'undefined' ? self : this);
