// Mock R, Wrong Address: the rules. Deterministic: same seed and moves = same raid. No DOM, no Math.random.
// Spec: docs/design/raid_breach/MOCKS.md, "Mock R". Every number is in LEVERS.
(function (root) {
  'use strict';
  var LEVERS = {
    EVIDENCE: 100,            // at the start
    BURN: 5,                  // burned a turn, never faster
    LIE: 1,                   // evidence the first lie through a source leaves
    LIE_STEP: 1,              // each later lie through the same source leaves this much more
    CAUGHT: 4,                // evidence added when the corp throws out a lie
    SUSPECT_LIMIT: 6,         // teams drive only when this many suspects or fewer are left
    SPEED: 4,                 // street steps a team drives a turn (next door on the same street = 2, the next street = 4)
    SEARCH: 2,                // turns a search takes after the team arrives
    SURE: 2,                  // once every lead is checked the corp is sure: teams drive this many times as fast and need no search
    CHANGES: 1,               // the deal: each building copies another and changes 1 to this many traits
    TEAMS: 2,
    COST: { jam: [1, 3], tip: [1, 2], dress: [1, 4], source: [2, 5] }, // evidence: [quiet, loud]
    MEMORY: 4,                // the corp works with this many leads, plus the checked ones; a new one pushes out the oldest
    CHECKED: 3,               // times the corp asks about a trait before it checks: a truth told then stands for good
    JAM: [2, 4],              // turns a team loses: [quiet, loud]
    FEUD: 3,                  // turns every team loses when a rival building is searched
    FEUD_LEADS: 3,            // leads in force it takes to start the feud
    FRIEND: 8,                // evidence added when a friend's building is searched
    BLACKOUT: 4,              // turns the corp cannot use one trait
    WARN: 2,                  // turns ahead a complication is announced
    EVENTS: [[4, 7], [9, 12]],// the turn (counted from 0) of each complication: [first, last]
    SHOWN: 3,                 // leads the player sees: this turn's and the next 2
    NEAR: { one: 2, two: 5 }, // the deal: at least this many buildings differ from yours in 1 trait, and in 1 or 2
    EACH: 4,                  // the deal: at least this many buildings show each value of each trait, so no lie is empty
    HOME_AWAY: 5,             // the deal: your building is at least this many steps from every team
    TIERS: [{ at: 75, key: 'OPERATIVE', text: 'An operative is lost.' }, { at: 50, key: 'HEALTH', text: 'The next netrun starts at 75% health.' }, { at: 25, key: 'ELITES', text: 'The next netrun meets more elites.' }, { at: 0, key: 'INTEGRITY', text: 'HQ integrity is lost.' }]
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
    jam: { name: 'Jam a light', hint: 'a driving team stands still', quiet: 'A driving team loses {n} turns.', loud: 'A driving team loses {n} turns.' },
    tip: { name: 'Anonymous tip', hint: 'send a team to a suspect', quiet: 'One team goes to a suspect you pick.', loud: 'Every team goes to a suspect you pick.' },
    dress: { name: 'Dress a building', hint: 'change how another one looks', quiet: 'Change 1 trait of a building.', loud: 'Change 2 traits of a building.' },
    source: { name: 'Move the source', hint: 'hold back today\'s lead', quiet: 'Swap this lead with the next one.', loud: 'The corp hears nothing today; this lead goes to the back.' }
  };
  var CREW_ORDER = ['jam', 'tip', 'dress', 'source'];
  var EVENTS = { INFORMANT: 'An informant', AUDITOR: 'An auditor', TEAM: 'An extra team', BLACKOUT: 'A blackout' };
  var COLS = 6, ROWS = 4, LINES = 8, NB = COLS * ROWS, T = TRAITS.length;

  // ---- streets: 8 north-south lines (the river runs between lines 3 and 4), 4 east-west streets, a door for each building ----
  // Node ids: junctions 0-31 (row * 8 + line), doors 32-55 (32 + building), halfway points 56-79 (north-south), 80-83 (bridges).
  var nets = {};
  function jn(r, l) { return r * LINES + l; } function door(b) { return 32 + b; }
  /** The street net for a pair of open bridges (rows): places, links, and the distance from every node to every door. */
  function netOf(bridges) {
    var key = bridges.join('_'), n = nets[key], i, r, l, c; if (n) return n;
    n = { x: [], y: [], adj: [], dist: [], bridges: bridges.slice() };
    var lx = [26, 128, 230, 332, 428, 530, 632, 734], sy = function (r) { return 138 + r * 146; };
    function node(id, x, y) { n.x[id] = x; n.y[id] = y; n.adj[id] = []; } function link(a, b) { n.adj[a].push(b); n.adj[b].push(a); }
    for (r = 0; r < ROWS; r++) for (l = 0; l < LINES; l++) node(jn(r, l), lx[l], sy(r));
    for (i = 0; i < NB; i++) { r = Math.floor(i / COLS); c = i % COLS; l = c < 3 ? c : c + 1; node(door(i), (lx[l] + lx[l + 1]) / 2, sy(r)); link(door(i), jn(r, l)); link(door(i), jn(r, l + 1)); }
    for (r = 0; r < ROWS - 1; r++) for (l = 0; l < LINES; l++) { i = 56 + r * LINES + l; node(i, lx[l], (sy(r) + sy(r + 1)) / 2); link(i, jn(r, l)); link(i, jn(r + 1, l)); }
    for (r = 0; r < ROWS; r++) { node(80 + r, (lx[3] + lx[4]) / 2, sy(r)); if (bridges.indexOf(r) >= 0) { link(80 + r, jn(r, 3)); link(80 + r, jn(r, 4)); } }
    n.adj.forEach(function (a) { a.sort(function (x, y) { return x - y; }); });
    for (i = 0; i < NB; i++) { var d = [], q = [door(i)], k = 0; for (c = 0; c < n.adj.length; c++) d[c] = 99; d[door(i)] = 0; while (k < q.length) { var u = q[k++]; n.adj[u].forEach(function (v) { if (d[v] === 99) { d[v] = d[u] + 1; q.push(v); } }); } n.dist[i] = d; }
    nets[key] = n; return n;
  }
  function net(s) { return netOf(s.bridges); }
  /** The route from a node to a building's door; ties go to the lower node id. */
  function route(s, from, b) { var n = net(s), d = n.dist[b], p = [from], u = from; while (d[u] > 0) { u = n.adj[u].find(function (v) { return d[v] === d[u] - 1; }); p.push(u); } return p; }

  // ---- the deal ----
  function rng(seed) { var x = (Math.imul(seed + 1, 2654435761) ^ 0x5bd1e995) >>> 0; return function (n) { x = (x + 0x6D2B79F5) >>> 0; var t = Math.imul(x ^ (x >>> 15), 1 | x); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return Math.floor(((t ^ (t >>> 14)) >>> 0) / 4294967296 * n); }; }
  function shuffle(a, r) { for (var i = a.length - 1; i > 0; i--) { var j = r(i + 1), t = a[i]; a[i] = a[j]; a[j] = t; } return a; }
  function apart(a, b) { var n = 0; for (var t = 0; t < T; t++) if (a[t] !== b[t]) n++; return n; }
  /** A raid: the same seed always deals the same district, teams, leads and complications. */
  function newRaid(seed) {
    var r = rng(seed), tries = 0, L = LEVERS, s, i, t;
    for (;;) {
      tries++; var br = shuffle([0, 1, 2, 3], r).slice(0, 2).sort(), bs = [], order = shuffle(Array.from({ length: NB }, function (_, k) { return k; }), r);
      // each building copies an earlier one and changes 1 or 2 traits, so look-alikes always exist
      order.forEach(function (id, k) {
        var tr = k ? bs[order[r(k)]].tr.slice() : TRAITS.map(function (x) { return r(x.vals.length); });
        if (k) for (i = 1 + r(L.CHANGES); i > 0; i--) { t = 1 + r(T - 1); tr[t] = (tr[t] + 1 + r(TRAITS[t].vals.length - 1)) % TRAITS[t].vals.length; }
        tr[0] = id % COLS < 3 ? 0 : 1; bs[id] = { id: id, tr: tr, kind: '', off: false, dressed: [] };
      });
      var corners = shuffle([jn(0, 0), jn(0, 7), jn(3, 0), jn(3, 7)], r), teams = []; for (i = 0; i < L.TEAMS; i++) teams.push(newTeam(i + 1, corners[i]));
      s = { seed: seed, turn: 0, ev: L.EVIDENCE, phase: 'raid', bridges: br, b: bs, home: r(NB), teams: teams, spare: corners[L.TEAMS], leads: [], heard: 0, burned: [], last: [0, 0, 0, 0, 0, 0], lies: [0, 0, 0, 0, 0, 0], asked: [0, 0, 0, 0, 0, 0], queue: shuffle([0, 1, 2, 3, 4, 5], r).map(function (x) { return { t: x, locked: false, again: false }; }), dark: null, events: [], ans: null, crew: null, undo: null, result: null, log: [], rec: null };
      var d = bs.map(function (b) { return b.id === s.home ? 99 : apart(b.tr, bs[s.home].tr); }), one = d.filter(function (x) { return x === 1; }).length, two = d.filter(function (x) { return x <= 2; }).length, twin = d.indexOf(0) >= 0;
      if (tries < 2000 && (twin || TRAITS.some(function (x, k) { return x.vals.some(function (y, v) { return bs.filter(function (b) { return b.tr[k] === v; }).length < L.EACH; }); }) || one < L.NEAR.one || two < L.NEAR.two || teams.some(function (q) { return net(s).dist[s.home][q.n] < L.HOME_AWAY; }))) continue;
      var near = order.filter(function (id) { return d[id] <= 2; }), far = order.filter(function (id) { return d[id] >= 3 && id !== s.home; });
      if (near.length < 4 || far.length < 2) continue;
      near.slice(0, 2).forEach(function (id) { bs[id].kind = 'friend'; }); far.slice(0, 2).forEach(function (id) { bs[id].kind = 'rival'; }); bs[s.home].kind = 'home'; break;
    }
    var kinds = shuffle(Object.keys(EVENTS).sort(), r); L.EVENTS.forEach(function (w, k) { s.events.push({ kind: kinds[k], at: w[0] + r(w[1] - w[0] + 1), arg: r(T), done: false }); });
    say(s, 'The site falls in the end. Keep the corp away from your building while the evidence burns.', ''); return s;
  }
  function newTeam(id, n) { return { id: id, n: n, target: -1, search: 0, tip: -1, stop: 0, jammed: false }; }
  function clone(s) {
    return { seed: s.seed, turn: s.turn, ev: s.ev, phase: s.phase, bridges: s.bridges, home: s.home, spare: s.spare, heard: s.heard, ans: s.ans, crew: s.crew, undo: null, result: s.result, rec: null,
      b: s.b.map(function (b) { return { id: b.id, tr: b.tr.slice(), kind: b.kind, off: b.off, dressed: b.dressed }; }),
      teams: s.teams.map(function (q) { return { id: q.id, n: q.n, target: q.target, search: q.search, tip: q.tip, stop: q.stop, jammed: q.jammed }; }),
      burned: s.burned.slice(), last: s.last.slice(), lies: s.lies.slice(), asked: s.asked.slice(), leads: s.leads.map(function (l) { return { t: l.t, v: l.v, lie: l.lie, sealed: l.sealed, no: l.no }; }), queue: s.queue.slice(), dark: s.dark && { t: s.dark.t, left: s.dark.left },
      events: s.events.map(function (e) { return { kind: e.kind, at: e.at, arg: e.arg, done: e.done }; }), log: s.log && s.log.slice() };
  }
  function say(s, text, kind) { if (s.log) s.log.push({ turn: s.turn + 1, text: text, kind: kind || '' }); }
  /** One step of the corp's turn: logged, and kept with a picture of the board when the page wants to play it back. */
  function step(s, text, kind, k, extra) { say(s, text, kind); if (s.rec) { var c = clone(s); c.log = null; s.rec.push(Object.assign({ k: k, text: text, kind: kind || '', snap: c }, extra || {})); } }

  // ---- what the corp believes: the leads it has heard, never anything else ----
  function counts(s, l) { return !(s.dark && s.dark.t === l.t); }
  /** Does a building fit the leads (leaving one out if asked)? */
  function fits(s, b, skip) { for (var i = 0; i < s.leads.length; i++) { var l = s.leads[i]; if (l !== skip && b.tr[l.t] !== l.v && counts(s, l)) return false; } return true; }
  /** The suspects: every building that fits every lead and has not been searched. */
  function suspects(s, skip) { var o = []; for (var i = 0; i < NB; i++) if (!s.b[i].off && fits(s, s.b[i], skip)) o.push(i); return o; }
  /** The lead the corp would throw out if its list ran empty now: the one whose removal brings back the most buildings, ties: the newest. */
  function doubt(s) {
    var best = null; s.leads.forEach(function (l) { if (l.sealed || !counts(s, l)) return; var back = suspects(s, l).length; if (!best || back > best.back || back === best.back && l.no > best.lead.no) best = { lead: l, back: back }; }); return best;
  }
  function said(t, v) { return TRAITS[t].vals[v]; }
  /** A lead thrown out: a true one is asked again first; a burned source tells the truth on its own next turn. */
  function checked(s, t) { return s.leads.some(function (l) { return l.t === t && l.sealed; }); }
  function reask(s, t, locked) { s.queue = s.queue.filter(function (q) { return q.t !== t; }); if (locked) s.burned.push(t); else s.queue.unshift({ t: t, locked: false, again: true }); }
  /** Burned sources talk: their leads are checked and cannot be faked. */
  function talk(s) { var l = s.burned; s.burned = []; l.forEach(function (t) { if (!s.leads.some(function (x) { return x.t === t && x.sealed; })) seal(s, t); }); return l; }
  /** Evidence a lie about this trait would leave now. */
  function lieCost(s, t) { return LEVERS.LIE + LEVERS.LIE_STEP * s.lies[t]; }
  /** With nothing new to ask, the corp asks again about what it has not checked, the longest ago first. */
  function fill(s) { TRAITS.map(function (x, t) { return t; }).filter(function (t) { return !checked(s, t) && s.burned.indexOf(t) < 0 && !s.queue.some(function (q) { return q.t === t; }); }).sort(function (a, b) { return s.last[a] - s.last[b] || a - b; }).forEach(function (t) { if (s.queue.length < LEVERS.SHOWN) s.queue.push({ t: t, locked: false, again: true }); }); }
  /** The unchecked lead the next one pushes out, or null. */
  function fading(s) { var l = s.leads.filter(function (x) { return !x.sealed; }).sort(function (a, b) { return a.no - b.no; }); return l.length >= LEVERS.MEMORY ? l[0] : null; }
  /** The corp hears a lead: it replaces what that source said before. At the third asking a truth is checked. */
  function hear(s, w) { var q = s.queue.shift(), lie = w.v !== truth(s, w.t); dropLead(s, s.leads.find(function (l) { return l.t === w.t; })); s.asked[w.t]++; if (lie) s.lies[w.t]++; s.leads.push({ t: w.t, v: w.v, lie: lie, sealed: !lie && (q.locked || s.asked[w.t] >= LEVERS.CHECKED), no: ++s.heard }); s.last[w.t] = s.heard; var l = s.leads.filter(function (x) { return !x.sealed; }).sort(function (a, b) { return a.no - b.no; }); while (l.length > LEVERS.MEMORY) dropLead(s, l.shift()); return lie; }
  function dropLead(s, l) { s.leads = s.leads.filter(function (x) { return x !== l; }); }
  /** While nothing fits, the corp throws out a lead. */
  function settle(s) {
    var guard = 0; while (!suspects(s).length && guard++ < T + 1) {
      var d = doubt(s); if (!d) return; dropLead(s, d.lead);
      var n = suspects(s).length; reask(s, d.lead.t, d.lead.lie); if (d.lead.lie) s.ev += LEVERS.CAUGHT;
      step(s, 'Nothing fits. The corp throws out "' + said(d.lead.t, d.lead.v) + '": without it ' + n + (n === 1 ? ' building fits. ' : ' buildings fit. ') + (d.lead.lie ? 'That was your lie: +' + LEVERS.CAUGHT + ' evidence, and the source will tell the truth.' : 'That was true! It will ask again.'), d.lead.lie ? 'bad' : 'good', 'toss', { t: d.lead.t });
    }
  }

  // ---- the player's turn ----
  /** Today's lead, or null. */
  function lead(s) { return s.queue.length && s.phase === 'raid' && !(s.crew && s.crew.type === 'source' && s.crew.loud) ? s.queue[0] : null; }
  function truth(s, t) { return s.b[s.home].tr[t]; }
  /** What the corp is about to hear today: your pick, or the truth if you say nothing. */
  function word(s) { var q = lead(s); return !q ? null : { t: q.t, v: s.ans === null || q.locked ? truth(s, q.t) : s.ans }; }
  function answer(s, v) {
    var q = lead(s); if (s.phase !== 'raid') return 'The raid is over.'; if (!q) return 'The corp asks nothing today.'; if (!(v >= 0 && v < TRAITS[q.t].vals.length)) return 'No such answer.';
    if (q.locked && v !== truth(s, q.t)) return 'This source is burned: it tells the truth.'; s.ans = v; return '';
  }
  function cost(type, loud) { return LEVERS.COST[type][loud ? 1 : 0]; }
  function crewText(type, loud) { return (loud ? CREW[type].loud : CREW[type].quiet).replace('{n}', LEVERS.JAM[loud ? 1 : 0]); }
  function team(s, id) { return s.teams.find(function (q) { return q.id === id; }) || null; }
  /** Why a crew move cannot be made, or ''. Moves: {type, loud, team, b, ch: [[trait, value], ..]}. */
  function whyNot(s, m) {
    var q, b; if (s.phase !== 'raid') return 'The raid is over.'; if (s.crew) return 'One crew move a turn. Undo it to change your mind.'; if (!CREW[m.type]) return 'No such move.';
    if (m.type === 'jam') { q = team(s, m.team); return !q ? 'No such team.' : q.search ? 'It is parked, searching.' : q.jammed ? 'This team watches the lights until its next search.' : q.stop ? 'It is standing still already.' : ''; }
    if (m.type === 'tip') {
      b = s.b[m.b]; if (!m.loud && !team(s, m.team)) return 'No such team.'; if (!b || suspects(s).indexOf(m.b) < 0) return 'Only a building on the list: nobody believes the tip otherwise.';
      if (m.b === s.home) return 'That is your own building.'; return '';
    }
    if (m.type === 'dress') {
      b = s.b[m.b]; if (!b) return 'No such building.'; if (b.id === s.home) return 'Not your own building: too many eyes on it.'; if (b.off) return 'It has been searched already.';
      if (!m.ch || !m.ch.length || m.ch.length > (m.loud ? 2 : 1) || m.loud && m.ch.length === 2 && m.ch[0][0] === m.ch[1][0]) return 'Pick ' + (m.loud ? '2 traits' : '1 trait') + ' to change.';
      for (var i = 0; i < m.ch.length; i++) { var t = TRAITS[m.ch[i][0]]; if (!t || !t.dress) return 'You cannot change that.'; if (checked(s, m.ch[i][0])) return 'The corp has checked that trait: a new look fools nobody.'; if (!(m.ch[i][1] >= 0 && m.ch[i][1] < t.vals.length) || b.tr[m.ch[i][0]] === m.ch[i][1]) return 'It looks like that already.'; } return '';
    }
    return s.queue.length < 2 ? 'There is no other lead to put first.' : s.queue[0].locked ? 'A burned source cannot be held back.' : '';
  }
  /** Makes this turn's crew move. It works at once; undo() takes it back until END TURN. */
  function crew(s, m) {
    var e = whyNot(s, m); if (e) return e; var back = clone(s); back.log = s.log && s.log.slice(); s.undo = back; s.crew = { type: m.type, loud: !!m.loud }; s.ev += cost(m.type, m.loud);
    if (m.type === 'jam') { var q = team(s, m.team); q.stop += LEVERS.JAM[m.loud ? 1 : 0]; q.jammed = true; say(s, 'You jam the lights ahead of team ' + q.id + '.', 'cell'); }
    else if (m.type === 'tip') { s.teams.forEach(function (x) { if (m.loud || x.id === m.team) { x.tip = m.b; } }); say(s, 'You phone in a tip.', 'cell'); }
    else if (m.type === 'dress') { var b = s.b[m.b]; m.ch.forEach(function (c) { b.tr[c[0]] = c[1]; b.dressed = b.dressed.concat([c[0]]); }); say(s, 'You dress a building: now ' + m.ch.map(function (c) { return said(c[0], c[1]); }).join(' and ') + '.', 'cell'); }
    else { s.ans = null; var x = s.queue.shift(); if (m.loud) s.queue.push(x); else s.queue.splice(1, 0, x); say(s, m.loud ? 'You bury the lead: the corp hears nothing today.' : 'You move the source: another lead comes first.', 'cell'); }
    return '';
  }
  function undo(s) { if (!s.undo) return false; var b = s.undo; Object.keys(b).forEach(function (k) { s[k] = b[k]; }); s.undo = null; return true; }

  // ---- the corp's turn ----
  function warned(s) { return s.events.filter(function (e) { return !e.done && e.at - s.turn <= LEVERS.WARN; }); }
  function eventText(e) {
    return e.kind === 'INFORMANT' ? 'An informant tells the corp the truth about: ' + TRAITS[e.arg].name.toLowerCase() : e.kind === 'AUDITOR' ? 'An auditor checks the oldest lead the corp has not checked yet' : e.kind === 'TEAM' ? 'An extra team arrives' : 'A blackout: for ' + LEVERS.BLACKOUT + ' turns the corp cannot use: ' + TRAITS[e.arg].name.toLowerCase();
  }
  function seal(s, t) { s.leads = s.leads.filter(function (l) { return l.t !== t; }); s.queue = s.queue.filter(function (q) { return q.t !== t; }); s.leads.push({ t: t, v: truth(s, t), lie: false, sealed: true, no: ++s.heard }); }
  function happen(s, e) {
    var old; e.done = true;
    if (e.kind === 'INFORMANT') { old = s.leads.find(function (l) { return l.t === e.arg; }); if (old && old.lie) s.ev += LEVERS.CAUGHT; seal(s, e.arg); step(s, 'The informant talks: your building is ' + said(e.arg, truth(s, e.arg)) + '.' + (old && old.lie ? ' Your lie is caught: +' + LEVERS.CAUGHT + ' evidence.' : ''), old && !old.lie ? '' : 'bad', 'event'); }
    else if (e.kind === 'AUDITOR') {
      old = s.leads.filter(function (l) { return !l.sealed && s.burned.indexOf(l.t) < 0; }).sort(function (a, b) { return a.no - b.no; })[0];
      if (!old) step(s, 'The auditor finds nothing left to check.', '', 'event');
      else if (old.lie) { dropLead(s, old); reask(s, old.t, true); s.ev += LEVERS.CAUGHT; step(s, 'The auditor finds your lie "' + said(old.t, old.v) + '": +' + LEVERS.CAUGHT + ' evidence, and the source will tell the truth.', 'bad', 'toss', { t: old.t }); }
      else { old.sealed = true; s.queue = s.queue.filter(function (q) { return q.t !== old.t; }); step(s, 'The auditor confirms "' + said(old.t, old.v) + '": the corp will never doubt it now.', '', 'event'); }
    } else if (e.kind === 'TEAM') { s.teams.push(newTeam(s.teams.length + 1, s.spare)); step(s, 'Team ' + s.teams.length + ' arrives.', 'bad', 'event'); }
    else { s.dark = { t: e.arg, left: LEVERS.BLACKOUT }; step(s, 'Blackout: the corp cannot use ' + TRAITS[e.arg].name.toLowerCase() + ' for ' + LEVERS.BLACKOUT + ' turns.', 'event', 'event'); }
  }
  /** A team at the door of its target stays with it. */
  function there(q) { return q.target >= 0 && q.n === door(q.target); }
  function speed(s) { return LEVERS.SPEED * (sure(s) ? LEVERS.SURE : 1); }
  /** Every trait checked: the corp knows what it is looking for. */
  function sure(s) { var n = 0; s.leads.forEach(function (l) { if (l.sealed) n++; }); return n === T; }
  /** Where each team goes next: a tip first, then the nearest suspect no other team has; with more than SUSPECT_LIMIT suspects they wait. */
  function aim(s) {
    var list = suspects(s), n = net(s), taken = {}, go = list.length <= LEVERS.SUSPECT_LIMIT;
    s.teams.forEach(function (q) { if (q.tip >= 0 && list.indexOf(q.tip) < 0) q.tip = -1; if (q.target >= 0 && list.indexOf(q.target) < 0) { q.target = -1; q.search = 0; } if (q.tip >= 0 && q.tip !== q.target) { q.target = q.tip; q.search = 0; } if (q.tip >= 0 || there(q)) taken[q.target] = 1; });
    s.teams.forEach(function (q) {
      if (q.tip >= 0 || there(q)) return; q.target = -1; if (!go) return; var best = -1, bd = 1e9;
      list.forEach(function (b) { var d = n.dist[b][q.n] + (taken[b] ? 100 : 0); if (d < bd) { bd = d; best = b; } }); q.target = best; if (best >= 0) taken[best] = 1;
    });
  }
  function finish(s, kind) {
    var left = kind === 'clean' ? 0 : Math.max(0, s.ev), tier = 'CLEAN', text = 'No penalty.';
    if (kind !== 'clean') for (var i = 0; i < LEVERS.TIERS.length; i++) if (left >= LEVERS.TIERS[i].at) { tier = LEVERS.TIERS[i].key; text = LEVERS.TIERS[i].text; break; }
    s.phase = 'done'; s.result = { kind: kind, left: left, burned: Math.max(0, LEVERS.EVIDENCE - left), turns: s.turn + 1, tier: tier, text: text };
  }
  function searched(s, q) {
    var b = s.b[q.target], i; q.search = 0; q.tip = -1; q.jammed = false;
    if (b.id === s.home) { finish(s, 'found'); step(s, 'Team ' + q.id + ' searches your building. The site falls.', 'bad', 'found', { b: b.id }); return; }
    b.off = true; q.target = -1;
    if (b.kind === 'rival' && s.leads.filter(function (l) { return counts(s, l); }).length >= LEVERS.FEUD_LEADS) { s.teams.forEach(function (x) { x.stop += LEVERS.FEUD + (x.id > q.id ? 1 : 0); x.search = 0; }); step(s, 'Team ' + q.id + ' broke into the rival corp! The two corps feud: every team stops for ' + LEVERS.FEUD + ' turns.', 'good', 'feud', { b: b.id }); }
    else if (b.kind === 'friend') { s.ev += LEVERS.FRIEND; step(s, 'Team ' + q.id + ' turned over a friend\'s place: +' + LEVERS.FRIEND + ' evidence.', 'bad', 'empty', { b: b.id }); }
    else step(s, 'Team ' + q.id + ' finds nothing. Wrong address: crossed off.', 'good', 'empty', { b: b.id });
  }
  /** END TURN: the evidence burns, the corp hears the lead, doubts its leads if nothing fits, then every team drives or searches. */
  function endTurn(s, rec) {
    if (s.phase !== 'raid') return []; s.rec = rec ? [] : null; s.undo = null; var w = word(s), k;
    var lie = w && w.v !== truth(s, w.t); if (lie) s.ev += lieCost(s, w.t); s.ev -= LEVERS.BURN;
    if (s.ev <= 0) { s.ev = 0; finish(s, 'clean'); step(s, 'The last evidence burns. You vanish clean.', 'good', 'clean'); return done(s); }
    step(s, LEVERS.BURN + ' evidence burns.', '', 'burn');
    if (s.dark && --s.dark.left <= 0) { s.dark = null; step(s, 'The power is back: the corp can use every trait again.', 'event', 'event'); }
    talk(s).forEach(function (t) { var n = suspects(s).length; step(s, 'The burned source tells the truth: your building is ' + said(t, truth(s, t)) + '. ' + n + (n === 1 ? ' building fits.' : ' buildings fit.'), 'bad', 'hear', { t: t }); });
    if (w) { hear(s, w); var n = suspects(s).length; step(s, 'The corp hears: "' + said(w.t, w.v) + '"' + (lie ? ' (your lie). ' : '. ') + n + (n === 1 ? ' building fits.' : ' buildings fit.'), lie ? 'cell' : '', 'hear', { t: w.t }); }
    s.events.forEach(function (e) { if (!e.done && e.at === s.turn) happen(s, e); });
    settle(s); aim(s);
    for (k = 0; k < s.teams.length && s.phase === 'raid'; k++) {
      var q = s.teams[k]; if (q.stop > 0) { q.stop--; step(s, 'Team ' + q.id + ' stands still.', '', 'stop', { team: q.id }); continue; }
      if (q.target < 0) continue;
      if (q.n === door(q.target)) { q.search++; if (q.search >= LEVERS.SEARCH || sure(s)) searched(s, q); else step(s, 'Team ' + q.id + ' is searching.', q.target === s.home ? 'bad' : '', 'search', { team: q.id, b: q.target }); continue; }
      var p = route(s, q.n, q.target).slice(0, speed(s) + 1); q.n = p[p.length - 1]; var there = q.n === door(q.target); if (there) q.search = 0;
      if (there && sure(s)) { step(s, 'Team ' + q.id + ' arrives: the corp is sure of itself.', 'bad', 'move', { team: q.id, path: p }); searched(s, q); continue; }
      step(s, 'Team ' + q.id + (there ? ' arrives' + (q.target === s.home ? ' at your building!' : q.tip >= 0 ? ' where the tip sent it.' : ' at a suspect.') : ' drives on.'), there && q.target === s.home ? 'bad' : '', 'move', { team: q.id, path: p });
    }
    if (s.phase === 'raid') { settle(s); fill(s); aim(s); s.turn++; s.ans = null; s.crew = null; }
    return done(s);
  }
  function done(s) { var r = s.rec || []; s.rec = null; return r; }
  /** What END TURN does to the corp's list with this answer: facts, before the teams move. */
  function preview(s, v) {
    var c = clone(s), q = lead(c), o = { list: [], tossed: [] }; c.log = null; c.ans = v === undefined ? c.ans : v; var w = word(c); if (c.dark && --c.dark.left <= 0) c.dark = null;
    talk(c); if (w) { hear(c, w); } o.empty = !suspects(c).length;
    c.events.forEach(function (e) { if (!e.done && e.at === c.turn) happen(c, e); }); var b4 = c.leads.slice(); settle(c); o.tossed = b4.filter(function (l) { return c.leads.indexOf(l) < 0; }); o.list = suspects(c); o.limit = LEVERS.SUSPECT_LIMIT; aim(c);
    o.teams = c.teams.map(function (t) { return { id: t.id, target: t.target, path: t.target >= 0 ? route(c, t.n, t.target) : [t.n], stop: t.stop, search: t.search }; }); o.state = c; return o;
  }
  root.WA = { LEVERS: LEVERS, TRAITS: TRAITS, CREW: CREW, CREW_ORDER: CREW_ORDER, EVENTS: EVENTS, NB: NB, COLS: COLS, ROWS: ROWS, newRaid: newRaid, clone: clone, net: net, door: door, jn: jn, route: route, apart: apart, fits: fits, suspects: suspects, doubt: doubt, lead: lead, truth: truth, word: word, said: said, answer: answer, cost: cost, whyNot: whyNot, crew: crew, undo: undo, warned: warned, eventText: eventText, aim: aim, settle: settle, endTurn: endTurn, preview: preview, team: team, seal: seal, crewText: crewText, fading: fading, sure: sure, speed: speed, checked: checked, lieCost: lieCost };
  if (typeof module !== 'undefined' && module.exports) module.exports = root.WA;
})(typeof window !== 'undefined' ? window : {});
