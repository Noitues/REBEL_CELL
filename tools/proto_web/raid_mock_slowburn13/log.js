// The game log of Mock S, version 13. In the page it notes every move and saves each game to the page's own storage (games/<id>).
// The sim is deterministic, so seed + moves is the whole game. Read one back: node log.js <game.json> (one stored document, as JSON).
'use strict';
(function (root) {
  const BUILD = '13.0', MOVES = ['guard', 'post', 'block', 'trap', 'undo', 'start', 'step', 'fire', 'drive', 'rearm', 'twin', 'wire', 'gate', 'rewire', 'sacrifice', 'stay'], WHOLE = ['closeRaid', 'pick', 'leave', 'run'], WAIT = 3000;
  const errOf = r => typeof r === 'string' ? r : r && r.err || '';

  /** Wraps the moves of S, so that those of the running game are noted. on(game) is called after each. */
  function watch(S, on, now) {
    const log = { game: null }; let c = null, t0 = 0;
    const note = (name, args, r) => {
      const q = log.game, last = q.moves[q.moves.length - 1], why = errOf(r), t = Math.round((now() - t0) / 1000);
      if (name === 'step' && last && last.m === 'step') { last.n++; last.t = t; } else { const e = { m: name, t }; if (name === 'step') e.n = 1; if (args.length) e.a = args; if (why) e.no = why; q.moves.push(e); }
      q.hq = c.hq; q.raid = c.raid + 1; q.phase = c.phase; q.power = c.power.slice(); q.works = c.lasting.map(x => Object.assign({}, x)); q.held = S.blocksHeld(c); q.crew = c.crew.map(x => x.sign + ' ' + x.kind); q.results = c.results.map(x => Object.assign({}, x)); on(q);
    };
    const start = S.newCampaign; S.newCampaign = (seed, jump) => { c = start(seed, jump); t0 = now(); log.game = { build: BUILD, seed, jump: jump || false, moves: [] }; return c; };
    MOVES.forEach(name => { const f = S[name]; S[name] = (s, ...a) => { const mine = c && s === c.s && c.phase === 'raid', r = f(s, ...a); if (mine) note(name, a, r); return r; }; });
    WHOLE.forEach(name => { const f = S[name]; S[name] = (q, ...a) => { const r = f(q, ...a); if (q === c) note(name, a.map(x => x === undefined ? null : x), r); return r; }; });
    return log;
  }

  /** Plays a logged game again. each(move, campaign, raid state before, result) is called after every move. */
  function replay(S, game, each) {
    const c = S.newCampaign(game.seed, game.jump);
    game.moves.forEach(e => { for (let i = 0; i < (e.n || 1); i++) { const s = c.s, whole = WHOLE.includes(e.m), r = S[e.m](whole ? c : s, ...(e.a || [])); if (each) each(e, c, s, r, i); } });
    return c;
  }

  /** The game in words, one line a move. */
  function tell(S, game) {
    const out = ['Campaign ' + game.seed + (game.jump === 'last' ? ' from the last map' : game.jump ? ' from raid 3' : '') + ', build ' + game.build]; let ran = 0, from = 0;
    const id = (s, n) => S.mapOf(s).nodes[n].id, street = (s, e) => { const q = S.mapOf(s).edges[e]; return id(s, q.a) + '-' + id(s, q.b) + ' (' + q.kind + ')'; };
    const where = (s, z) => z === S.DMZ ? ' in the DMZ' : ''; const c = replay(S, game, (e, k, s, r, i) => {
      const a = e.a || [], say = t => out.push('  ' + e.t + 's ' + t + (e.no ? '  REFUSED: ' + e.no : ''));
      if (e.m === 'step') { if (!i) { ran = 0; from = s.ev; } ran++; if (ran === e.n || s.phase !== 'run') say('ran ' + ran + ' steps, evidence ' + from + ' to ' + s.ev + (s.phase === 'plan' ? ', round ' + (s.round + 1) : s.phase === 'stay' ? s.asks && s.asks.length ? ', a site has fallen' : ', they stand at the site' : s.safe ? ', they are too late' : s.phase === 'done' ? ', raid over' : '')); return; }
      if (e.m === 'fire') say('sprang ' + (a[0].trap !== undefined ? 'the trap at ' + id(s, a[0].trap) : a[0].yard !== undefined ? 'the FREIGHT YARD container on ' + street(s, a[0].yard) + (a[0].off !== undefined ? ', roadblock ' + street(s, a[0].off) + ' removed' : '') : S.mapOf(s).features[a[0].feature].type + ' ' + street(s, S.mapOf(s).features[a[0].feature].edges[0])) + (r.line ? ': ' + r.line : ''));
      else if (e.m === 'guard') say(a[0] + ' holds the site' + (s.skill ? ' (' + s.skill + ')' : '')); else if (e.m === 'post') say((a[1] || 'somebody') + ' to the ' + (S.SITE[S.siteKind(k, a[0])] || { name: 'HQ' }).name); else if (e.m === 'block') say((s.phase === 'run' ? s.thrown.includes(a[0]) ? 'the MARKET throws a ' : 'held back until now: ' : '') + 'roadblock ' + street(s, a[0]) + where(s, S.mapOf(s).lane[a[0]])); else if (e.m === 'trap') say((s.phase === 'run' ? 'held back until now: ' : '') + a[1] + ' at ' + id(s, a[0]) + where(s, S.mapOf(s).zone[a[0]])); else if (e.m === 'drive') say('moved roadblock ' + street(s, a[0]) + ' to ' + street(s, a[1])); else if (e.m === 'stay') say(a[0] ? (s.left.length ? s.left[s.left.length - 1].sign + ' stays behind at the ' + S.placeName(s, s.left[s.left.length - 1].i) : s.who + ' stays behind') + ' and burns on: ' + s.ev + ' left' : s.phase === 'done' ? s.who + ' leaves with ' + s.ev + ' left' : 'whoever was at the site that fell gets out, to the HQ'); else if (e.m === 'rearm') say('rearmed ' + id(s, a[0])); else if (e.m === 'wire') say('TRIPWIRES on the trap at ' + id(s, a[0])); else if (e.m === 'twin') say('DOUBLE UP on the trap at ' + id(s, a[0])); else if (e.m === 'gate') say('STEEL GATE ' + street(s, a[0]) + ': ' + (s.gates.some(g => g.es.includes(a[0]) && g.open) ? 'open' : 'shut')); else if (e.m === 'rewire') say('REWIRE: trap from ' + id(s, a[0]) + ' to ' + id(s, a[1]));
      else if (e.m === 'closeRaid') { const q = k.results[k.results.length - 1]; out.push('RAID ' + (q.raid + 1) + (q.hard ? ', HARD' : ', NORMAL') + ', HEAT ' + q.heat + ': ' + q.left + ' evidence left, -' + q.cost + '%' + (q.up ? ', ' + q.up + ' upgrades won' : '') + (q.back ? ', +' + q.back + '%' : '') + (q.took ? ', lost ' + q.took : '') + (q.gone ? ', lost ' + q.who : '') + (q.clean ? ', its blocks are contested' : '') + (q.works ? ', ' + q.works + ' lasting work' + (q.works > 1 ? 's' : '') + ' lost with it' : '') + ', ' + q.held + ' blocks held, HQ now ' + k.hq + '%'); } else if (e.m === 'leave') say(a[0] ? 'kept a play as ' + S.WORK[a[0].kind].name + ' at ' + (a[0].e !== undefined ? 'street ' + a[0].e : 'corner ' + a[0].n) + (a[0].from !== undefined ? ', shut from corner ' + a[0].from : '') : 'kept no play'); else if (e.m === 'run') say('netrun ' + 'ABC'[a[0]] + ': ' + S.blocksHeld(k) + ' blocks held, next a ' + (k.hard ? 'HARD' : 'NORMAL') + ' raid from the ' + S.siteKind(k, k.start)); else say(e.m + (a.length ? ' ' + a.filter(x => x !== null).join(' for ') : ''));
    });
    out.push('Now: ' + (c.phase === 'end' ? 'campaign over' : 'raid ' + (c.raid + 1) + ', ' + (c.phase === 'raid' ? c.s.phase : c.phase)) + ', HQ ' + c.hq + '%, picks ' + (c.power.join(' ') || 'none')); return out;
  }

  /** The page: saves the running game a little after each move, one write at a time. show(text) tells the player. */
  function keep(S, show) {
    let db = null, busy = false, timer = 0, failed = 0; const queue = new Map(), ids = new WeakMap();
    const pack = q => ({ build: q.build, seed: q.seed, jump: q.jump, at: q.at, saved: new Date().toISOString(), raid: q.raid, phase: q.phase, hq: q.hq, held: q.held, crew: q.crew, power: q.power, works: q.works, results: q.results, count: q.moves.length, moves: JSON.stringify(q.moves) });
    const save = () => {
      timer = 0; if (!db || busy || !queue.size) return; const [id, q] = queue.entries().next().value; queue.delete(id); busy = true;
      db.doc('games/' + id).set(pack(q)).then(() => { failed = 0; show('Game log: saved'); }, () => { failed++; if (!queue.has(id)) queue.set(id, q); show('Game log: not saved, trying again'); }).then(() => { busy = false; if (queue.size) later(); });
    };
    const later = () => { if (!timer) timer = root.setTimeout(save, WAIT * Math.min(20, 1 + failed)); };
    watch(S, q => { if (!ids.has(q)) { q.at = new Date().toISOString(); ids.set(q, 'g' + Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36)); } queue.set(ids.get(q), q); later(); }, () => Date.now());
    const none = () => show('Game log: off here');
    if (root.claude && root.claude.use) root.claude.use('db').then(x => { db = x; if (!db) { none(); return; } show('Game log: on'); if (queue.size) later(); }, none); else none();
  }

  if (typeof module === 'object' && module.exports) {
    module.exports = { watch, replay, tell };
    if (require.main === module) { const j = JSON.parse(require('fs').readFileSync(process.argv[2], 'utf8')), d = j.data || j; if (typeof d.moves === 'string') d.moves = JSON.parse(d.moves); console.log(tell(require('./sim.js'), d).join('\n')); }
  } else keep(root.SlowBurn, t => { const e = root.document.getElementById('logged'); if (e) e.textContent = t; });
})(typeof window === 'undefined' ? globalThis : window);
