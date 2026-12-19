// Mock R, Wrong Address, round 2: the rules. Deterministic: same seed and moves = same raid. No DOM, no Math.random.
// Spec: docs/design/raid_breach/MOCKS.md, "Mock R round 2". Every number is in LEVERS.
(function (root) {
  'use strict';
  var LEVERS = {
    EVIDENCE: 100,            // at the start
    BURN: 8,                  // burned a turn, never faster
    BACK: 3,                  // support a lead needs to be backed: never doubted again
    LIE: 2,                   // evidence a new lie leaves (the same lie again is free)
    CONTRA: 5,                // evidence a contradiction leaves: a different answer about a trait the corp believes
    MARKS: 2,                 // marks (contradictions, thrown-out leads) before the corp finds out the truth about a trait
    CAUGHT: 4,                // evidence added when a lie is thrown out
    MOVE: 8,                  // evidence it takes to move the frame (once)
    SPEED: 4,                 // street steps a team drives a turn (next door on the same street = 2, the next street = 4)
    SEARCH: 2,                // turns a search takes after the team arrives
    SURE: 2,                  // once every lead is backed teams drive this many times as fast and need no search
    STALL: 0.5,               // turns every team loses for each lead in force when the frame or a rival is searched (rounded up)
    SHAKE: 1, FRESH: 1, MORE: 0, FULL: 100, ONLY: 0,
    TEAMS: 2,
    COST: { dress: [2, 5], plant: [2, 5], jam: [2, 4], hold: [1, 3] }, // evidence: [quiet, loud]
    PLANT: [1, 2],            // support a plant adds: [quiet, loud]
    JAM: [1, 3],              // turns a team loses: [quiet, loud]
    FRIEND: 8,                // evidence added when a friend's building is searched
    BLACKOUT: 4,              // turns the corp cannot use one trait
    WARN: 2,                  // turns ahead a complication is announced
    EVENTS: [[3, 5], [7, 10]],// the turn (counted from 0) of each complication: [first, last]
    SHOWN: 3,                 // questions the corp has at hand
    NEAR: { one: 2, two: 5 }, // the deal: at least this many buildings differ from yours in 1 trait, and in 1 or 2
    EACH: 4,                  // the deal: at least this many buildings show each value of each trait, so no lie is empty
    HOME_AWAY: 5,             // the deal: your building is at least this many steps from every team
    TIERS: [{ at: 75, key: 'OPERATIVE', text: 'An operative is lost.' }, { at: 50, key: 'HEALTH', text: 'The next netrun starts at 75% health.' }, { at: 25, key: 'ELITES', text: 'The next netrun meets more elites.' }, { at: 0, key: 'INTEGRITY', text: 'HQ loses a little integrity.' }]
  };
  var TRAITS = [
    { id: 'bank', name: 'River bank', vals: ['west of the river', 'east of the river'], dress: false },
    { id: 'height', name: 'Height', vals: ['low', 'a tower'], dress: false },
    { id: 'power', name: 'Power draw', vals: ['low power draw', 'high power draw'], dress: true },
    { id: 'roof', name: 'Roof', vals: ['a garden roof', 'an antenna roof', 'a bare roof'], dress: true },
    { id: 'use', name: 'Use', vals: ['homes', 'a shop', 'a workshop'], dress: true },
    { id: 'light', name: 'Lights at night', vals: ['dark at night', 'lit at night'], dress: true }
  ];
  var CREW = {
    dress: { name: 'Dress', hint: 'change how a building looks', quiet: 'Change 1 trait of a building. At the frame, a look that fits adds 1 support.', loud: 'Change 2 traits of a building. At the frame, each look that fits adds 1 support.' },
    plant: { name: 'Plant', hint: 'support for a lead at the frame', quiet: 'A lead that fits the frame gets {n} support.', loud: 'A lead that fits the frame gets {n} support.' },
    jam: { name: 'Jam', hint: 'a driving team stands still', quiet: 'A driving team loses {n}.', loud: 'A driving team loses {n}.' },
    hold: { name: 'Hold back', hint: 'put this question away', quiet: 'The corp asks its next best question instead.', loud: 'You choose what the corp asks today.' }
  };
  var CREW_ORDER = ['dress', 'plant', 'jam', 'hold'];
  var EVENTS = { INFORMANT: 'An informant', AUDITOR: 'An auditor', TEAM: 'An extra team', BLACKOUT: 'A blackout' };
  var COLS = 6, ROWS = 4, LINES = 8, NB = COLS * ROWS, T = TRAITS.length, ALL = (1 << NB) - 1;

  // ---- streets: 8 north-south lines (the river runs between lines 3 and 4), 4 east-west streets, a door for each building ----
  // Node ids: junctions 0-31 (row * 8 + line), doors 32-55 (32 + building), halfway points 56-79 (north-south), 80-83 (bridges).
  var nets = {};
  function jn(r, l) { return r * LINES + l; } function door(b) { return 32 + b; }
  /** The street net for a pair of open bridges (rows): places, links, distances from every node to every door, and the next node on the way (ties: lower id). */
  function netOf(bridges) {
    var key = bridges.join('_'), n = nets[key], i, r, l, c; if (n) return n;
    n = { x: [], y: [], adj: [], dist: [], hop: [], bridges: bridges.slice() };
    var lx = [26, 128, 230, 332, 428, 530, 632, 734], sy = function (r) { return 138 + r * 146; };
    function node(id, x, y) { n.x[id] = x; n.y[id] = y; n.adj[id] = []; } function link(a, b) { n.adj[a].push(b); n.adj[b].push(a); }
    for (r = 0; r < ROWS; r++) for (l = 0; l < LINES; l++) node(jn(r, l), lx[l], sy(r));
    for (i = 0; i < NB; i++) { r = Math.floor(i / COLS); c = i % COLS; l = c < 3 ? c : c + 1; node(door(i), (lx[l] + lx[l + 1]) / 2, sy(r)); link(door(i), jn(r, l)); link(door(i), jn(r, l + 1)); }
    for (r = 0; r < ROWS - 1; r++) for (l = 0; l < LINES; l++) { i = 56 + r * LINES + l; node(i, lx[l], (sy(r) + sy(r + 1)) / 2); link(i, jn(r, l)); link(i, jn(r + 1, l)); }
    for (r = 0; r < ROWS; r++) { node(80 + r, (lx[3] + lx[4]) / 2, sy(r)); if (bridges.indexOf(r) >= 0) { link(80 + r, jn(r, 3)); link(80 + r, jn(r, 4)); } }
    n.adj.forEach(function (a) { a.sort(function (x, y) { return x - y; }); });
    for (i = 0; i < NB; i++) {
      var d = [], q = [door(i)], k = 0; for (c = 0; c < n.adj.length; c++) d[c] = 99; d[door(i)] = 0; while (k < q.length) { var u = q[k++]; n.adj[u].forEach(function (v) { if (d[v] === 99) { d[v] = d[u] + 1; q.push(v); } }); }
      n.dist[i] = d; n.hop[i] = d.map(function (x, a) { return x === 0 || x === 99 ? a : n.adj[a].find(function (v) { return d[v] === x - 1; }); });
    }
    nets[key] = n; return n;
  }
  function net(s) { return netOf(s.bridges); }
  /** The route from a node to a building's door. */
  function route(s, from, b) { var h = net(s).hop[b], p = [from], u = from; while (h[u] !== u) { u = h[u]; p.push(u); } return p; }

  // ---- the deal ----
  function rng(seed) { var x = (Math.imul(seed + 1, 2654435761) ^ 0x5bd1e995) >>> 0; return function (n) { x = (x + 0x6D2B79F5) >>> 0; var t = Math.imul(x ^ (x >>> 15), 1 | x); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return Math.floor(((t ^ (t >>> 14)) >>> 0) / 4294967296 * n); }; }
  function shuffle(a, r) { for (var i = a.length - 1; i > 0; i--) { var j = r(i + 1), t = a[i]; a[i] = a[j]; a[j] = t; } return a; }
  function six(v) { return TRAITS.map(function () { return v; }); }
  /** In how many traits two looks differ. */
  function apart(a, b) { var n = 0; for (var t = 0; t < T; t++) if (a[t] !== b[t]) n++; return n; }
  /** A raid: the same seed always deals the same district, teams, questions and complications. It waits for frame(). */
  function newRaid(seed) {
    var r = rng(seed), tries = 0, L = LEVERS, s, i, t;
    for (;;) {
      tries++; var br = shuffle([0, 1, 2, 3], r).slice(0, 2).sort(), tr = [], order = shuffle(Array.from({ length: NB }, function (_, k) { return k; }), r);
      // each building copies an earlier one and changes 1 trait, so look-alikes always exist
      order.forEach(function (id, k) {
        var a = k ? tr[order[r(k)]].slice() : TRAITS.map(function (x) { return r(x.vals.length); });
        if (k) { t = 1 + r(T - 1); a[t] = (a[t] + 1 + r(TRAITS[t].vals.length - 1)) % TRAITS[t].vals.length; }
        a[0] = id % COLS < 3 ? 0 : 1; tr[id] = a;
      });
      var corners = shuffle([jn(0, 0), jn(0, 7), jn(3, 0), jn(3, 7)], r), teams = []; for (i = 0; i < L.TEAMS; i++) teams.push(newTeam(i + 1, corners[i % 4]));
      s = { seed: seed, turn: 0, ev: L.EVIDENCE, phase: 'pick', bridges: br, tr: tr, dressed: tr.map(function () { return []; }), kind: tr.map(function () { return ''; }), off: 0, home: r(NB), frame: -1, moved: false,
        says: six(-1), sup: six(0), no: six(0), marks: six(0), last: six(0), heard: 0, shown: [], ask: -1, teams: teams, spare: corners[L.TEAMS % 4], dark: null, events: [], ans: null, crew: null, tossed: false, undo: null, result: null, log: [], rec: null };
      remask(s); s.shown = shuffle([0, 1, 2, 3, 4, 5], r); s.shown.forEach(function (x, k) { s.last[x] = k - T; }); s.shown.length = L.SHOWN;
      var d = tr.map(function (b, k) { return k === s.home ? 99 : apart(b, tr[s.home]); }), one = d.filter(function (x) { return x === 1; }).length, two = d.filter(function (x) { return x <= 2; }).length, twin = d.indexOf(0) >= 0;
      if (tries < 2000 && (twin || TRAITS.some(function (x, k) { return x.vals.some(function (y, v) { return bits(s.m[k * 3 + v]) < L.EACH; }); }) || one < L.NEAR.one || two < L.NEAR.two || teams.some(function (q) { return net(s).dist[s.home][q.n] < L.HOME_AWAY; }))) continue;
      var near = order.filter(function (id) { return d[id] <= 2; }), far = order.filter(function (id) { return d[id] >= 3 && id !== s.home; });
      if (near.length < 4 || far.length < 2) continue;
      near.slice(0, 2).forEach(function (id) { s.kind[id] = 'friend'; }); far.slice(0, 2).forEach(function (id) { s.kind[id] = 'rival'; }); s.kind[s.home] = 'home'; break;
    }
    var kinds = shuffle(Object.keys(EVENTS).sort(), r); L.EVENTS.forEach(function (w, k) { s.events.push({ kind: kinds[k], at: w[0] + r(w[1] - w[0] + 1), arg: r(T), done: false }); });
    s.ask = choose(s); aim(s); return s;
  }
  function newTeam(id, n) { return { id: id, n: n, target: -1, search: 0, stop: 0, jammed: false }; }
  /** A copy. Looks are shared: dressing a building replaces the arrays it changes. */
  function clone(s) {
    return { seed: s.seed, turn: s.turn, ev: s.ev, phase: s.phase, bridges: s.bridges, tr: s.tr, dressed: s.dressed, kind: s.kind, m: s.m, off: s.off, home: s.home, frame: s.frame, moved: s.moved,
      says: s.says.slice(), sup: s.sup.slice(), no: s.no.slice(), marks: s.marks.slice(), last: s.last.slice(), heard: s.heard, shown: s.shown.slice(), ask: s.ask, spare: s.spare, ans: s.ans, crew: s.crew, tossed: s.tossed, undo: null, result: s.result, rec: null,
      teams: s.teams.map(function (q) { return { id: q.id, n: q.n, target: q.target, search: q.search, stop: q.stop, jammed: q.jammed }; }), dark: s.dark && { t: s.dark.t, left: s.dark.left },
      events: s.events.map(function (e) { return { kind: e.kind, at: e.at, arg: e.arg, done: e.done }; }), log: s.log && s.log.slice() };
  }
  /** One step of the corp's turn: logged, and kept with a picture of the board when the page plays it back. `words` is called only when someone listens. */
  function step(s, words, kind, k, extra) {
    if (!s.log && !s.rec) return; var text = words(); if (s.log) s.log.push({ turn: s.turn + 1, text: text, kind: kind || '' });
    if (s.rec) { var c = clone(s); c.log = null; s.rec.push(Object.assign({ k: k, text: text, kind: kind || '', snap: c }, extra || {})); }
  }
  function note(s, text) { if (s.log) s.log.push({ turn: s.turn + 1, text: text, kind: 'cell' }); }

  // ---- what the corp believes: the leads it has heard and their support, never anything else ----
  function bits(m) { var n = 0; while (m) { m &= m - 1; n++; } return n; }
  /** For each value of each trait, the buildings that show it, as a bit mask. */
  function remask(s) { var m = [], t, b; for (t = 0; t < T * 3; t++) m[t] = 0; for (b = 0; b < NB; b++) for (t = 0; t < T; t++) m[t * 3 + s.tr[b][t]] |= 1 << b; s.m = m; }
  /** The suspects as a bit mask: every building that fits every lead and was not searched; `skip` leaves one lead out. */
  function listed(s, skip) { var m = ALL & ~s.off, dark = s.dark ? s.dark.t : -1; for (var t = 0; t < T; t++) if (s.says[t] >= 0 && t !== dark && t !== skip) m &= s.m[t * 3 + s.says[t]]; return m; }
  function ids(m) { var o = []; for (var b = 0; b < NB; b++) if (m >> b & 1) o.push(b); return o; }
  function suspects(s, skip) { return ids(listed(s, skip)); }
  function backed(s, t) { return s.says[t] >= 0 && s.sup[t] >= LEVERS.BACK; }
  /** Every trait backed: the corp is sure of what it is looking for. */
  function sure(s) { for (var t = 0; t < T; t++) if (!backed(s, t)) return false; return !s.dark; }
  /** A lead that fits the frame. */
  function fitsFrame(s, t) { return s.frame >= 0 && s.says[t] >= 0 && s.tr[s.frame][t] === s.says[t]; }
  /** The case against a building (the frame if none is given): the support of the leads that fit it. */
  function caseOf(s, b) { var n = 0; if (b === undefined) b = s.frame; if (b >= 0) for (var t = 0; t < T; t++) if (s.says[t] >= 0 && s.tr[b][t] === s.says[t]) n += Math.min(LEVERS.BACK, s.sup[t]); return n; }
  function caseFull() { return T * LEVERS.BACK; }
  /** The leads in the order they would fall: least support first, ties: the newest. Backed leads fall only when no weaker one is left; what the corp found out never does. */
  function doubt(s) { var o = []; for (var t = 0; t < T; t++) if (s.says[t] >= 0 && !known(s, t) && !(s.dark && s.dark.t === t)) o.push(t); return o.sort(function (a, b) { return s.sup[a] - s.sup[b] || s.no[b] - s.no[a]; }); }
  function said(t, v) { return TRAITS[t].vals[v]; }
  function truth(s, t) { return s.tr[s.home][t]; }
  function isLie(s, t) { return s.says[t] >= 0 && s.says[t] !== truth(s, t); }
  function fitText(n) { return n === 1 ? '1 building fits.' : n + ' buildings fit.'; }
  function turns(n) { return n + (n === 1 ? ' turn' : ' turns'); }

  // ---- the questions ----
  /** The size of the biggest group a question leaves on the list: smaller splits better. */
  function split(s, t) { var m = listed(s), x = 0; for (var v = 0; v < TRAITS[t].vals.length; v++) x = Math.max(x, bits(m & s.m[t * 3 + v])); return x; }
  /** The corp asks the shown question that splits its list best; ties: the first shown. */
  function choose(s) { var best = -1, bx = 99; for (var i = 0; i < s.shown.length; i++) { var x = split(s, s.shown[i]); if (x < bx) { bx = x; best = s.shown[i]; } } return best; }
  function askable(s, t) { return !backed(s, t) && !(s.dark && s.dark.t === t); }
  /** Drops what needs no asking, then fills up with the trait asked longest ago. */
  function refill(s) {
    s.shown = s.shown.filter(function (t) { return askable(s, t); });
    while (s.shown.length < LEVERS.SHOWN) { var best = -1; for (var t = 0; t < T; t++) if (askable(s, t) && s.shown.indexOf(t) < 0 && (best < 0 || s.last[t] < s.last[best])) best = t; if (best < 0) return; s.shown.push(best); }
  }
  function putAway(s, t) { s.shown = s.shown.filter(function (x) { return x !== t; }); s.last[t] = ++s.heard; }
  /** What an answer costs in evidence, and whether it contradicts what the corp believes. */
  function price(s, v) { var t = s.ask, old = s.says[t], c = old >= 0 && old !== v; return { contra: c, burns: c && s.marks[t] + 1 >= LEVERS.MARKS, same: old === v, ev: (c ? LEVERS.CONTRA : 0) + (v !== truth(s, t) && old !== v ? LEVERS.LIE : 0) }; }
  function believe(s, t, v, sup) { s.says[t] = v; s.sup[t] = sup; s.no[t] = ++s.heard; }
  /** From now on this source tells the truth: the corp never drops the lead, but it still needs support to be backed. */
  function findOut(s, t) { var v = truth(s, t), n = s.says[t] === v ? Math.max(1, s.sup[t]) : 1; s.marks[t] = LEVERS.MARKS; believe(s, t, v, n); }
  /** A mark against a trait; at MARKS the corp stops asking and finds out the truth for itself. */
  function mark(s, t) {
    if (++s.marks[t] < LEVERS.MARKS) return; findOut(s, t);
    step(s, function () { return 'The second mark on ' + TRAITS[t].name.toLowerCase() + ' burns the source. It tells the truth from now on: ' + said(t, truth(s, t)) + '.'; }, 'bad', 'hear', { t: t });
  }
  function hear(s, t, v, p) {
    var lie = v !== truth(s, t); putAway(s, t);
    if (p.same) { s.sup[t]++; step(s, function () { return 'The corp hears "' + said(t, v) + '" again: ' + (backed(s, t) ? 'backed, never doubted again.' : s.sup[t] + ' support.'); }, lie ? 'cell' : '', 'hear', { t: t }); return; }
    believe(s, t, v, p.contra ? 0 : 1);
    step(s, function () { return 'The corp hears "' + said(t, v) + '"' + (lie ? ' (your lie). ' : '. ') + (p.contra ? 'That is a new story: +' + LEVERS.CONTRA + ' evidence, no support, and a mark. ' : '') + fitText(bits(listed(s))); }, p.contra ? 'bad' : lie ? 'cell' : '', 'hear', { t: t }); if (p.contra) mark(s, t);
  }
  /** More evidence than the cell can hide: the corp finds a trace, and the source of its weakest lead burns. */
  function spill(s) {
    s.ev = LEVERS.FULL; var t = doubt(s)[0]; if (t === undefined) for (t = 0; t < T && (known(s, t) || s.says[t] >= 0); t++); if (t >= T) return; var lie = isLie(s, t); findOut(s, t);
    step(s, function () { return 'Too much evidence: the corp finds a trace. Your building is ' + said(t, truth(s, t)) + (lie ? ', and your lie is gone.' : '.'); }, 'bad', 'event');
  }
  function toss(s, t, words) {
    var lie = isLie(s, t), v = s.says[t]; s.says[t] = -1; s.sup[t] = 0; s.tossed = true; if (lie) s.ev += LEVERS.CAUGHT;
    step(s, function () { return words(said(t, v)) + (lie ? ' Your lie: +' + LEVERS.CAUGHT + ' evidence.' : ' It was true!') + ' ' + fitText(bits(listed(s))); }, lie ? 'bad' : 'event', 'toss', { t: t, lie: lie });
    s.shown = [t].concat(s.shown.filter(function (x) { return x !== t; })); mark(s, t);
  }
  /** When nothing fits, the weakest lead goes: one a turn at most. */
  function settle(s) { var d = doubt(s); if (!s.tossed && d.length && !listed(s)) toss(s, d[0], function (w) { return 'Nothing fits. The weakest lead goes: "' + w + '".'; }); }
  /** The source is burned: it tells the truth from now on. */
  function known(s, t) { return s.marks[t] >= LEVERS.MARKS; }

  // ---- the player's turn ----
  /** Why a building cannot be framed, or ''. */
  function whyNotFrame(s, b) { return s.phase === 'done' ? 'The raid is over.' : !(b >= 0 && b < NB) ? 'No such building.' : b === s.home ? 'That is your own building.' : s.off >> b & 1 ? 'It has been searched already.' : s.phase === 'raid' && s.moved ? 'You have moved the frame once already.' : b === s.frame ? 'It is the frame already.' : ''; }
  /** Picks the building that takes the fall; during the raid it can be moved once, for evidence. `fast` (bots) keeps no undo. */
  function frame(s, b, fast) {
    var e = whyNotFrame(s, b); if (e) return e; if (s.phase === 'pick') { s.frame = b; s.phase = 'raid'; note(s, 'You frame a building. Make every lead point at it.'); return ''; }
    save(s, fast); s.frame = b; s.moved = true; s.ev += LEVERS.MOVE; note(s, 'You move the frame: +' + LEVERS.MOVE + ' evidence. The leads that fit it count at once.'); return '';
  }
  function save(s, fast) { if (fast) return; var back = clone(s); back.undo = s.undo; s.undo = back; }
  /** What the corp is about to hear today: your pick, or the truth if you say nothing. -1: it asks nothing. */
  function word(s) { return s.ask < 0 ? -1 : s.ans === null ? truth(s, s.ask) : s.ans; }
  function answer(s, v) { if (s.phase !== 'raid') return s.phase === 'pick' ? 'Pick the building to frame first.' : 'The raid is over.'; if (s.ask < 0) return 'The corp asks nothing today.'; if (!(v >= 0 && v < TRAITS[s.ask].vals.length)) return 'No such answer.'; if (known(s, s.ask) && v !== truth(s, s.ask)) return 'This source is burned: it tells the truth.'; s.ans = v; return ''; }
  function cost(type, loud) { return LEVERS.COST[type][loud ? 1 : 0]; }
  function crewText(type, loud) { var k = loud ? 1 : 0; return (loud ? CREW[type].loud : CREW[type].quiet).replace('{n}', type === 'plant' ? LEVERS.PLANT[k] : turns(LEVERS.JAM[k])); }
  function team(s, id) { return s.teams.find(function (q) { return q.id === id; }) || null; }
  /** Why a crew move cannot be made, or ''. Moves: {type, loud, team, b, t, ch: [[trait, value], ..]}. */
  function whyNot(s, m) {
    if (s.phase !== 'raid') return s.phase === 'pick' ? 'Pick the building to frame first.' : 'The raid is over.'; if (s.crew) return 'One crew move a turn. Undo it to change your mind.'; if (!CREW[m.type]) return 'No such move.';
    if (m.type === 'jam') { var q = team(s, m.team); return !q ? 'No such team.' : there(q) ? 'It is parked, searching.' : q.jammed ? 'This team watches the lights until its next search.' : q.stop ? 'It is standing still already.' : ''; }
    if (m.type === 'plant') return !(m.t >= 0 && m.t < T) || s.says[m.t] < 0 ? 'The corp has heard nothing about that.' : s.frame < 0 ? 'You have no frame.' : !fitsFrame(s, m.t) ? 'That lead does not fit the frame.' : backed(s, m.t) ? 'That lead is backed already.' : '';
    if (m.type === 'dress') {
      if (!(m.b >= 0 && m.b < NB)) return 'No such building.'; if (m.b === s.home) return 'Not your own building: too many eyes on it.'; if (s.off >> m.b & 1) return 'It has been searched already.';
      if (!m.ch || !m.ch.length || m.ch.length > (m.loud ? 2 : 1) || m.ch.length === 2 && m.ch[0][0] === m.ch[1][0]) return 'Pick ' + (m.loud ? '2 traits' : '1 trait') + ' to change.';
      for (var i = 0; i < m.ch.length; i++) { var x = TRAITS[m.ch[i][0]]; if (!x || !x.dress) return 'You cannot change that.'; if (backed(s, m.ch[i][0])) return 'That lead is backed: a new look fools nobody.'; if (!(m.ch[i][1] >= 0 && m.ch[i][1] < x.vals.length) || s.tr[m.b][m.ch[i][0]] === m.ch[i][1]) return 'It looks like that already.'; } return '';
    }
    return s.ask < 0 ? 'The corp asks nothing today.' : m.loud ? (m.t >= 0 && m.t < T && m.t !== s.ask && askable(s, m.t) ? '' : 'It cannot ask about that.') : s.shown.length < 2 ? 'It has no other question.' : '';
  }
  /** Makes this turn's crew move. It works at once; undo() takes it back until END TURN. `fast` (bots) keeps no undo. */
  function crew(s, m, fast) {
    var e = whyNot(s, m); if (e) return e; save(s, fast); s.crew = { type: m.type, loud: !!m.loud }; s.ev += cost(m.type, m.loud); var k = m.loud ? 1 : 0;
    if (m.type === 'jam') { var q = team(s, m.team); q.stop += LEVERS.JAM[k]; q.jammed = true; note(s, 'You jam the lights ahead of team ' + q.id + '.'); }
    else if (m.type === 'plant') { s.sup[m.t] = Math.min(LEVERS.BACK, s.sup[m.t] + LEVERS.PLANT[k]); note(s, 'You plant proof at the frame: "' + said(m.t, s.says[m.t]) + '" has ' + s.sup[m.t] + ' support.'); }
    else if (m.type === 'dress') {
      s.tr = s.tr.slice(); s.dressed = s.dressed.slice(); s.tr[m.b] = s.tr[m.b].slice(); s.dressed[m.b] = s.dressed[m.b].concat(m.ch.map(function (c) { return c[0]; }));
      m.ch.forEach(function (c) { s.tr[m.b][c[0]] = c[1]; if (m.b === s.frame && s.says[c[0]] === c[1]) s.sup[c[0]] = LEVERS.FRESH ? 1 : s.sup[c[0]] + 1; }); remask(s); note(s, 'You dress ' + (m.b === s.frame ? 'the frame' : 'a building') + ': now ' + m.ch.map(function (c) { return said(c[0], c[1]); }).join(' and ') + '.');
    } else { s.ans = null; putAway(s, s.ask); s.ask = m.loud ? m.t : choose(s); note(s, 'You hold that question back: the corp asks about ' + TRAITS[s.ask].name.toLowerCase() + '.'); }
    return '';
  }
  function undo(s) { if (!s.undo) return false; var b = s.undo; Object.keys(b).forEach(function (k) { s[k] = b[k]; }); return true; }

  // ---- the corp's turn ----
  function warned(s) { return s.events.filter(function (e) { return !e.done && e.at - s.turn <= LEVERS.WARN; }); }
  function eventText(e) {
    var n = TRAITS[e.arg].name.toLowerCase(); return e.kind === 'INFORMANT' ? 'An informant tells the truth about ' + n + ', unless that lead is backed' : e.kind === 'AUDITOR' ? 'An auditor checks the weakest lead: a truth stands for good, a lie is thrown out' : e.kind === 'TEAM' ? 'An extra team arrives' : 'A blackout: for ' + LEVERS.BLACKOUT + ' turns the corp cannot use ' + n;
  }
  function happen(s, e) {
    var t = e.arg; e.done = true;
    if (e.kind === 'INFORMANT') {
      if (backed(s, t)) { step(s, function () { return 'The informant talks about ' + TRAITS[t].name.toLowerCase() + ', but that lead is backed: nobody listens.'; }, 'good', 'event'); return; }
      var lie = isLie(s, t); if (lie) s.ev += LEVERS.CAUGHT; findOut(s, t); step(s, function () { return 'The informant talks: your building is ' + said(t, truth(s, t)) + '.' + (lie ? ' Your lie is caught: +' + LEVERS.CAUGHT + ' evidence.' : ''); }, 'bad', 'event');
    } else if (e.kind === 'AUDITOR') {
      var d = doubt(s); if (!d.length || backed(s, d[0])) step(s, function () { return 'The auditor finds nothing left to check.'; }, 'good', 'event');
      else if (isLie(s, d[0])) toss(s, d[0], function (w) { return 'The auditor throws out "' + w + '".'; });
      else { findOut(s, d[0]); step(s, function () { return 'The auditor confirms "' + said(d[0], s.says[d[0]]) + '": the corp never drops it now.'; }, '', 'event'); }
    } else if (e.kind === 'TEAM') { s.teams.push(newTeam(s.teams.length + 1, s.spare)); step(s, function () { return 'Team ' + s.teams.length + ' arrives.'; }, 'bad', 'event'); }
    else { s.dark = { t: t, left: LEVERS.BLACKOUT }; step(s, function () { return 'Blackout: the corp cannot use ' + TRAITS[t].name.toLowerCase() + ' for ' + LEVERS.BLACKOUT + ' turns.'; }, 'event', 'event'); }
  }
  /** A team at the door of its target stays with it. */
  function there(q) { return q.target >= 0 && q.n === door(q.target); }
  function speed(s) { return LEVERS.SPEED * (sure(s) ? LEVERS.SURE : 1); }
  /** Where each team goes next: the nearest suspect no other team has. With no suspect left they go door to door. */
  function aim(s) {
    var m = listed(s) || ALL & ~s.off, n = net(s), taken = 0, i, b, q;
    for (i = 0; i < s.teams.length; i++) { q = s.teams[i]; if (q.target >= 0 && !(m >> q.target & 1)) { q.target = -1; q.search = 0; } if (there(q)) taken |= 1 << q.target; }
    for (i = 0; i < s.teams.length; i++) {
      q = s.teams[i]; if (there(q)) continue; q.target = -1; var best = -1, bd = 1e9;
      for (b = 0; b < NB; b++) if (m >> b & 1) { var d = n.dist[b][q.n] + (taken >> b & 1 ? 100 : 0); if (d < bd) { bd = d; best = b; } } q.target = best; if (best >= 0) taken |= 1 << best;
    }
  }
  function finish(s, kind) {
    var left = kind === 'found' ? Math.max(0, s.ev) : 0, tier = 'CLEAN', text = 'No penalty.';
    if (kind === 'found') for (var i = 0; i < LEVERS.TIERS.length; i++) if (left >= LEVERS.TIERS[i].at) { tier = LEVERS.TIERS[i].key; text = LEVERS.TIERS[i].text; break; }
    if (kind === 'framed' && s.kind[s.frame] === 'rival') text = 'No penalty, and the rival corp keeps the heat.'; if (kind === 'framed' && s.kind[s.frame] === 'friend') text = 'No penalty, but your friends take the fall: their help is gone.';
    s.phase = 'done'; s.result = { kind: kind, left: left, turns: s.turn + 1, tier: tier, text: text };
  }
  /** Turns every team loses if this building is searched now: the frame or a rival, by the support that points at it. */
  function stall(s, b) { return b === s.frame || s.kind[b] === 'rival' ? Math.ceil(caseOf(s, b) * LEVERS.STALL) : 0; }
  function searched(s, q) {
    var b = q.target, k = s.kind[b], framed = b === s.frame; q.search = 0; q.jammed = false;
    if (b === s.home) { finish(s, 'found'); step(s, function () { return 'Team ' + q.id + ' searches your building. The site falls.'; }, 'bad', 'found', { b: b }); return; }
    s.off |= 1 << b; q.target = -1; if (k === 'friend') s.ev += LEVERS.FRIEND; var n = stall(s, b);
    if (n) s.teams.forEach(function (x) { x.stop += n + (x.id > q.id ? 1 : 0); x.search = 0; });
    if (framed) { for (var t = 0; t < T; t++) if (fitsFrame(s, t) && !known(s, t)) s.sup[t] = 1; s.frame = -1; }
    step(s, function () { return 'Team ' + q.id + (framed ? ' searches the frame too early. The case breaks: its leads fall to 1 support, and every team loses ' + turns(n) + '.' : k === 'rival' ? ' broke into the rival corp! Every team loses ' + turns(n) + '.' : ' finds nothing. Wrong address: crossed off.') + (k === 'friend' ? ' Friends of the cell lived there: +' + LEVERS.FRIEND + ' evidence.' : ''); }, framed || k === 'friend' ? 'bad' : 'good', n ? 'feud' : 'empty', { b: b });
    var d = doubt(s); if (!framed && !s.tossed && d.length && !backed(s, d[0]) && LEVERS.SHAKE) toss(s, d[0], function (w) { return 'An empty building: the corp drops its weakest lead, "' + w + '".'; });
  }
  /** The case is complete: every lead backed, the frame fits them all and your building does not. */
  function complete(s) { if (s.frame < 0 || !sure(s)) return false; var m = listed(s); return LEVERS.ONLY ? m === 1 << s.frame : !!(m >> s.frame & 1) && !(m >> s.home & 1); }
  /** END TURN: evidence burns, the corp hears the answer, doubts its leads if nothing fits, then every team drives or searches. */
  function endTurn(s, rec) {
    if (s.phase !== 'raid') return []; s.rec = rec ? [] : null; s.undo = null; s.tossed = false; var w = word(s), p = w < 0 ? null : price(s, w), k;
    if (p) s.ev += p.ev; s.ev -= LEVERS.BURN;
    if (s.ev <= 0) { s.ev = 0; finish(s, 'burned'); step(s, function () { return 'The last evidence burns. You vanish clean.'; }, 'good', 'clean'); return done(s); }
    step(s, function () { return LEVERS.BURN + ' evidence burns.'; }, '', 'burn');
    if (s.dark && --s.dark.left <= 0) { s.dark = null; step(s, function () { return 'The power is back: the corp can use every trait again.'; }, 'event', 'event'); }
    if (p) hear(s, s.ask, w, p);
    if (s.ev > LEVERS.FULL) spill(s);
    if (LEVERS.MORE && s.turn && s.turn % LEVERS.MORE === 0) { s.teams.push(newTeam(s.teams.length + 1, s.spare)); step(s, function () { return 'Team ' + s.teams.length + ' arrives.'; }, 'bad', 'event'); }
    s.events.forEach(function (e) { if (!e.done && e.at === s.turn) happen(s, e); });
    if (complete(s)) { finish(s, 'framed'); step(s, function () { return 'The case is complete. Every team storms the wrong address, and you are gone.'; }, 'good', 'clean', { b: s.frame }); return done(s); }
    settle(s); aim(s); for (k = 0; k < s.teams.length && s.phase === 'raid'; k++) drive(s, s.teams[k]);
    if (s.phase === 'raid') { settle(s); refill(s); s.ask = choose(s); aim(s); s.turn++; s.ans = null; s.crew = null; }
    return done(s);
  }
  function drive(s, q) {
    if (q.stop > 0) { q.stop--; step(s, function () { return 'Team ' + q.id + ' stands still.'; }, '', 'stop', { team: q.id }); return; }
    if (q.target < 0) return; var mine = q.target === s.home;
    if (there(q)) { q.search++; if (q.search >= LEVERS.SEARCH || sure(s)) searched(s, q); else step(s, function () { return 'Team ' + q.id + ' is searching.'; }, mine ? 'bad' : '', 'search', { team: q.id, b: q.target }); return; }
    var h = net(s).hop[q.target], p = [q.n]; for (var i = speed(s); i > 0 && !there(q); i--) { q.n = h[q.n]; p.push(q.n); } if (there(q)) q.search = 0;
    step(s, function () { return 'Team ' + q.id + (there(q) ? ' arrives' + (mine ? ' at your building!' : q.target === s.frame ? ' at the frame!' : ' at a suspect.') : ' drives on.'); }, there(q) && (mine || q.target === s.frame) ? 'bad' : '', 'move', { team: q.id, path: p });
    if (there(q) && sure(s)) searched(s, q);
  }
  function done(s) { var r = s.rec || []; s.rec = null; return r; }
  /** Everything END TURN does with this answer, as facts: the whole turn is played on a copy. */
  function preview(s, v) {
    var c = clone(s); c.log = null; if (v !== undefined && c.ask >= 0) c.ans = v; var p = endTurn(c, true);
    return { state: c, steps: p, tossed: p.filter(function (x) { return x.k === 'toss'; }).map(function (x) { return { t: x.t, lie: x.lie }; }), list: suspects(c), falls: doubt(c).slice(0, 2), caseNow: caseOf(c), broken: s.frame >= 0 && c.frame < 0, found: c.phase === 'done' && c.result.kind === 'found' };
  }
  root.WA = { LEVERS: LEVERS, TRAITS: TRAITS, CREW: CREW, CREW_ORDER: CREW_ORDER, EVENTS: EVENTS, NB: NB, COLS: COLS, ROWS: ROWS, newRaid: newRaid, clone: clone, net: net, door: door, jn: jn, route: route, apart: apart, bits: bits, ids: ids, remask: remask, listed: listed, suspects: suspects, backed: backed, sure: sure, fitsFrame: fitsFrame, caseOf: caseOf, caseFull: caseFull, known: known, doubt: doubt, truth: truth, isLie: isLie, word: word, said: said, split: split, askable: askable, choose: choose, price: price, whyNotFrame: whyNotFrame, frame: frame, answer: answer, cost: cost, whyNot: whyNot, crew: crew, undo: undo, warned: warned, eventText: eventText, aim: aim, endTurn: endTurn, preview: preview, team: team, crewText: crewText, speed: speed, there: there, stall: stall };
  if (typeof module !== 'undefined' && module.exports) module.exports = root.WA;
})(typeof window !== 'undefined' ? window : {});
