// Mock G: Street Network (Dorfromantik). Pure deterministic sim (no DOM, no Math.random; seeded LCG for the deal). Works in node and in the page (global NW).
(function (root) {
  'use strict';
  var N = 9, INTEL_START = 8, PULL = 2, PLAYS = 2, DRAW = 3, MAX_T = 160, NWAVES = 3, RANGE = 1, MEND = 3, DOWN_WAVES = 2, PLAZA_COST = 2;
  var DIRS = [[-1, 0], [0, 1], [1, 0], [0, -1]], DNAME = ['N', 'E', 'S', 'W'];
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' };
  var BEATS = { D: 'A', A: 'H', H: 'S', S: 'D' }; // key beats value (x2)
  function mult(att, def) { if (!att || !def) return 1; return BEATS[att] === def ? 2 : (BEATS[def] === att ? 0.5 : 1); }
  function hitVal(base, m) { return Math.max(1, Math.round(base * m)); }
  function mtxt(m) { return m === 2 ? ' x2 (counter)' : (m === 0.5 ? ' x0.5 (resisted)' : ''); }
  function cid(r, c) { return 'r' + r + 'c' + c; }
  function parse(id) { var m = /^r(\d+)c(\d+)$/.exec(id); return m ? { r: +m[1], c: +m[2] } : null; }

  // ---- tiles: open sides at rotation 0 (rotating clockwise adds 1 to each side) ----
  var TILES = {
    straight: { name: 'STRAIGHT', open: [0, 2], rule: 'A plain street. Rotate for N-S or E-W.' },
    corner: { name: 'CORNER', open: [0, 1], rule: 'A bend: two sides open.' },
    tee: { name: 'T-JUNCTION', open: [1, 2, 3], rule: 'Three sides open: a branch the corp may take.' },
    plaza: { name: 'PLAZA', open: [0, 1, 2, 3], rule: 'Four sides open. Every unit spends ' + PLAZA_COST + ' ticks crossing it (slow).' },
    alley: { name: 'ALLEY', open: [0, 2], rule: 'A narrow street: only SMALL units (GRUNT, TECH, MEDIC) can use it; SHIELD and BRUTE cannot.' },
    dead: { name: 'DEAD END', open: [0], rule: 'One side open, a cul-de-sac: no unit can pass through. Replace a street with it to close the road.' },
    over: { name: 'OVERPASS', open: [0, 1, 2, 3], rule: 'Crosses another street: a unit goes straight through it and cannot turn.' }
  };
  var TILE_ORDER = ['straight', 'corner', 'tee', 'plaza', 'alley', 'dead', 'over'];
  var PILE = ['straight', 'straight', 'corner', 'corner', 'tee', 'tee', 'plaza', 'plaza', 'alley', 'dead', 'dead', 'over'];
  var UNITS = { GRUNT: { type: 'A', hp: 5, dmg: 2, big: false }, SHIELD: { type: 'D', hp: 8, dmg: 1, big: true }, MEDIC: { type: 'H', hp: 5, dmg: 1, heal: 2, big: false },
    TECH: { type: 'S', hp: 4, dmg: 2, big: false }, BRUTE: { type: 'A', hp: 10, dmg: 4, big: true } };
  var OPS = {
    GUNNER: { name: 'GUNNER', type: 'A', hp: 8, blurb: 'ATTACK: shoots the unit nearest the site within 1 tile for 4.' },
    SAPPER: { name: 'SAPPER', type: 'D', hp: 14, blurb: 'DEFEND: a tough rooftop post; hits up to 2 units within 1 tile for 3 each.' },
    FIXER: { name: 'FIXER', type: 'H', hp: 8, blurb: 'HEAL: mends every operative within 1 tile (itself included) for 3 each tick.' },
    HACKER: { name: 'HACKER', type: 'S', hp: 7, blurb: 'STATUS: stuns the unit nearest the site within 1 tile for 2 ticks (then it is immune for 1) and hits it for 2.' }
  };
  var OP_ORDER = ['GUNNER', 'SAPPER', 'FIXER', 'HACKER'];
  var OP_DMG = { GUNNER: 4, SAPPER: 3, HACKER: 2 }, FIX = 3, STUN = 2;
  var SITE = { r: 8, c: 4 }, ENTRIES = [{ id: 'A', r: 0, c: 2 }, { id: 'B', r: 0, c: 6 }];
  // the starting district: one street down each side of the block, a cross street joining them at row 2, and a street into each side of the site door
  function startTiles() {
    var t = {}; function put(r, c, kind, rot) { t[cid(r, c)] = { kind: kind, rot: rot, fixed: false }; }
    for (var r = 0; r <= 7; r++) { put(r, 2, 'straight', 0); put(r, 6, 'straight', 0); }
    put(2, 2, 'tee', 3); put(2, 6, 'tee', 1); put(8, 2, 'corner', 0); put(8, 6, 'corner', 3); put(8, 3, 'straight', 1); put(8, 5, 'straight', 1);
    for (var c = 3; c <= 5; c++) put(2, c, 'straight', 1);
    ENTRIES.forEach(function (e) { t[cid(e.r, e.c)] = { kind: 'straight', rot: 0, fixed: true }; });
    t[cid(SITE.r, SITE.c)] = { kind: 'over', rot: 0, fixed: true, site: true };
    return t;
  }
  var WAVES = [
    [[0, 'GRUNT'], [3, 'GRUNT'], [6, 'SHIELD'], [10, 'GRUNT'], [13, 'GRUNT']],
    [[0, 'GRUNT'], [3, 'TECH'], [6, 'GRUNT'], [9, 'MEDIC'], [12, 'SHIELD'], [15, 'GRUNT'], [18, 'TECH']],
    [[0, 'BRUTE'], [4, 'GRUNT'], [7, 'TECH'], [10, 'MEDIC'], [13, 'GRUNT'], [16, 'SHIELD'], [19, 'BRUTE'], [22, 'GRUNT']]
  ];

  function clone(o) { return JSON.parse(JSON.stringify(o)); }
  function nextRand(s) { s.rng = (Math.imul(s.rng, 1664525) + 1013904223) >>> 0; return s.rng; }
  function shuffle(s, arr) { var a = arr.slice(); for (var i = a.length - 1; i > 0; i--) { var j = nextRand(s) % (i + 1), t = a[i]; a[i] = a[j]; a[j] = t; } return a; }
  function log(s, kind, text, extra) { var e = { kind: kind, wave: s.wave + 1, tick: s.tick, text: text }; if (extra) for (var k in extra) e[k] = extra[k]; s.events.push(e); return e; }

  // ---- geometry and routes ----
  function opens(t) { return TILES[t.kind].open.map(function (d) { return (d + t.rot) % 4; }); }
  function hasOpen(t, d) { return opens(t).indexOf(d) >= 0; }
  function inB(r, c) { return r >= 0 && r < N && c >= 0 && c < N; }
  function cost(t) { return t.kind === 'plaza' ? PLAZA_COST : 1; }
  /** Shortest legal route (Dijkstra over cell + heading) from an entry to the site for small or big units. Returns the list of cell ids, or null. */
  function route(tiles, entryId, big) {
    var e = ENTRIES.filter(function (x) { return x.id === entryId; })[0];
    var best = {}, prev = {}, open = [{ r: e.r, c: e.c, hd: 2, d: 0, k: 0 }], k = 0, key = function (n) { return n.r + ',' + n.c + ',' + n.hd; };
    best[key(open[0])] = 0; var goal = null;
    while (open.length) {
      var bi = 0; for (var i = 1; i < open.length; i++) { var a = open[i], b = open[bi]; if (a.d < b.d || (a.d === b.d && a.k < b.k)) bi = i; }
      var cur = open.splice(bi, 1)[0]; if (cur.d > best[key(cur)]) continue;
      if (cur.r === SITE.r && cur.c === SITE.c) { goal = cur; break; }
      var t = tiles[cid(cur.r, cur.c)]; if (!t) continue;
      for (var d = 0; d < 4; d++) {
        if (d === (cur.hd + 2) % 4) continue;
        if (t.kind === 'over' && d !== cur.hd) continue;
        if (!hasOpen(t, d)) continue;
        var nr = cur.r + DIRS[d][0], nc = cur.c + DIRS[d][1]; if (!inB(nr, nc)) continue;
        var nt = tiles[cid(nr, nc)]; if (!nt || !hasOpen(nt, (d + 2) % 4)) continue;
        if (nt.kind === 'dead') continue;
        if (big && nt.kind === 'alley') continue;
        var nd = cur.d + cost(nt), nn = { r: nr, c: nc, hd: d, d: nd, k: ++k }, nk = key(nn);
        if (best[nk] === undefined || nd < best[nk]) { best[nk] = nd; prev[nk] = key(cur); open.push(nn); }
      }
    }
    if (!goal) return null;
    var out = [], kk = key(goal);
    while (kk) { var p = kk.split(','); out.push(cid(+p[0], +p[1])); kk = prev[kk]; }
    return out.reverse();
  }
  /** All live routes: per entry, one for big units and one for small units (they differ only when an alley is a shortcut). */
  function routes(tiles) {
    var o = {}; ENTRIES.forEach(function (e) { o[e.id] = { big: route(tiles, e.id, true), small: route(tiles, e.id, false) }; }); return o;
  }

  function newRaid(seed) {
    var s = { seed: seed | 0, rng: (Math.imul(seed | 0, 2654435761) + 12345) >>> 0, wave: 0, phase: 'plan', intel: INTEL_START, tick: 0, over: false, won: false, tiles: startTiles(), ops: {},
      hand: [], plays: 0, units: [], pending: [], events: [], nextUid: 1, snaps: [], playLog: [], assignLog: [], killed: 0, lost: 0, hands: [], R: null };
    OP_ORDER.forEach(function (k) { s.ops[k] = { r: null, c: null, hp: OPS[k].hp, max: OPS[k].hp, down: 0 }; });
    var pile = shuffle(s, PILE); for (var w = 0; w < NWAVES; w++) s.hands.push(pile.slice(w * DRAW, w * DRAW + DRAW));
    deal(s); return s;
  }
  function deal(s) { s.hand = s.hands[s.wave].map(function (k) { return { kind: k, used: false }; }); s.plays = 0; s.snaps = []; }
  function snapshot(s) { var c = clone(s); c.snaps = []; return c; }
  function restore(s, c) { var sn = s.snaps; Object.keys(s).forEach(function (k) { delete s[k]; }); Object.keys(c).forEach(function (k) { s[k] = c[k]; }); s.snaps = sn; }
  function opAt(s, r, c) { for (var k in s.ops) if (s.ops[k].r === r && s.ops[k].c === c) return k; return null; }

  // ---- tile placement ----
  /** Check placing hand card hi at (r, c) with rotation rot. Returns '' when legal, else the reason it is refused. */
  function why(s, hi, r, c, rot) {
    if (s.phase !== 'plan' || s.over) return 'Tiles can only be placed while planning.';
    if (s.plays >= PLAYS) return 'You already placed ' + PLAYS + ' tiles this wave.';
    var h = s.hand[hi]; if (!h || h.used) return 'That card is already placed.';
    if (!inB(r, c)) return 'Off the district.';
    var old = s.tiles[cid(r, c)]; if (old && old.fixed) return old.site ? 'That is the site door.' : 'That is a corp entry.';
    if (opAt(s, r, c)) return opAt(s, r, c) + ' stands on that rooftop: move them first.';
    var t = {}; for (var k in s.tiles) t[k] = s.tiles[k]; t[cid(r, c)] = { kind: h.kind, rot: ((rot % 4) + 4) % 4, fixed: false };
    for (var i = 0; i < ENTRIES.length; i++) { if (!route(t, ENTRIES[i].id, true)) return 'Refused: no route would remain from corp entry ' + ENTRIES[i].id + ' to the site (' + TILES[h.kind].name + ' at ' + cid(r, c) + ').'; }
    return '';
  }
  /** Place hand card hi at (r, c). Returns '' or the reason it was refused. */
  function place(s, hi, r, c, rot) {
    var m = why(s, hi, r, c, rot); if (m) return m;
    s.snaps.push(snapshot(s)); var h = s.hand[hi]; h.used = true; s.plays++; rot = ((rot % 4) + 4) % 4;
    s.tiles[cid(r, c)] = { kind: h.kind, rot: rot, fixed: false };
    s.playLog.push({ wave: s.wave + 1, card: h.kind, r: r, c: c, rot: rot }); return '';
  }
  /** Take back the last tile placed this wave. */
  function undo(s) { if (s.phase !== 'plan' || !s.snaps.length) return false; var c = s.snaps.pop(); restore(s, c); return true; }

  // ---- operatives ----
  /** Why op cannot stand on (r, c): '' if legal. Rooftops are lots with no tile, beside at least one street tile. */
  function opWhy(s, op, r, c) {
    if (s.phase !== 'plan') return 'Operatives can only move between waves.';
    var o = s.ops[op]; if (!o) return 'Unknown operative.'; if (o.down > 0) return op + ' is knocked out for ' + o.down + ' more wave(s).';
    if (!inB(r, c)) return 'Off the district.'; if (s.tiles[cid(r, c)]) return 'That is a street, not a rooftop.';
    var other = opAt(s, r, c); if (other && other !== op) return 'Already manned by ' + other + '.';
    var beside = false; for (var dr = -RANGE; dr <= RANGE; dr++) for (var dc = -RANGE; dc <= RANGE; dc++) if ((dr || dc) && inB(r + dr, c + dc) && s.tiles[cid(r + dr, c + dc)]) beside = true;
    if (!beside) return 'No street within ' + RANGE + ' tile of that roof: ' + op + ' would see nothing.';
    return '';
  }
  /** Put op on rooftop (r, c), or take it off with r = null. Returns '' or the reason it was refused. */
  function assign(s, op, r, c) {
    if (r === null) { if (s.phase !== 'plan') return 'Operatives can only move between waves.'; s.ops[op].r = null; s.ops[op].c = null; return ''; }
    var m = opWhy(s, op, r, c); if (m) return m; s.ops[op].r = r; s.ops[op].c = c; s.assignLog.push({ wave: s.wave + 1, op: op, r: r, c: c }); return '';
  }

  // ---- the wave ----
  function incoming(s) { return WAVES[Math.min(s.wave, NWAVES - 1)].map(function (x, i) { var u = UNITS[x[1]]; return { t: x[0], name: x[1], type: u.type, hp: u.hp, big: u.big, entry: ENTRIES[i % ENTRIES.length].id }; }); }
  /** Start the wave: the corp moves in at its entries. */
  function startWave(s) {
    if (s.phase !== 'plan' || s.over) return false;
    s.phase = 'run'; s.tick = 0; s.units = []; s.snaps = []; s.R = routes(s.tiles);
    s.pending = incoming(s); log(s, 'wave', 'WAVE ' + (s.wave + 1) + ' starts: ' + s.pending.length + ' corp units, intel ' + s.intel + '/' + INTEL_START + '.'); return true;
  }
  function live(s) { return s.units.filter(function (u) { return !u.dead && !u.gone; }); }
  function cheb(a, b) { return Math.max(Math.abs(a.r - b.r), Math.abs(a.c - b.c)); }
  function inRange(o, u) { return cheb(o, u) <= RANGE; }
  function front(list) { return list.slice().sort(function (a, b) { return b.idx - a.idx || a.id - b.id; }); }
  function killUnit(s, u, by) { u.dead = true; s.killed++; log(s, 'kill', u.name + '#' + u.id + ' is down (' + by + ').', { unit: u.id, r: u.r, c: u.c }); }
  function hitUnit(s, op, u, base) {
    var m = mult(OPS[op].type, u.type), dmg = hitVal(base, m); u.hp -= dmg;
    log(s, 'hit', op + ' hits ' + u.name + '#' + u.id + ' (' + TYPE_NAME[u.type] + ') at ' + cid(u.r, u.c) + ': ' + base + mtxt(m) + ' = ' + dmg, { by: 'op', op: op, unit: u.id, r: u.r, c: u.c, num: dmg });
    if (u.hp <= 0) killUnit(s, u, op);
  }
  function opAct(s, op) {
    var o = s.ops[op]; if (o.r === null || o.down > 0) return; var z = front(live(s).filter(function (u) { return inRange(o, u); }));
    if (op === 'GUNNER') { if (z.length) hitUnit(s, op, z[0], OP_DMG.GUNNER); }
    else if (op === 'SAPPER') { z.slice(0, 2).forEach(function (u) { if (!u.dead) hitUnit(s, op, u, OP_DMG.SAPPER); }); }
    else if (op === 'HACKER') { var u = z.filter(function (x) { return x.stun === 0 && x.imm === 0; })[0]; if (u) { u.stun = STUN; log(s, 'stun', 'HACKER stuns ' + u.name + '#' + u.id + ' at ' + cid(u.r, u.c) + ' for ' + STUN + ' ticks.', { by: 'op', op: op, unit: u.id, r: u.r, c: u.c }); hitUnit(s, op, u, OP_DMG.HACKER); } }
    else if (op === 'FIXER') { OP_ORDER.forEach(function (k) { var q = s.ops[k]; if (q.r === null || q.down > 0 || q.hp >= q.max || !inRange(o, q)) return; var h = Math.min(FIX, q.max - q.hp); q.hp += h;
      log(s, 'heal', 'FIXER mends ' + k + ' at ' + cid(q.r, q.c) + ': +' + h + ' (' + q.hp + '/' + q.max + ')', { by: 'op', op: op, r: q.r, c: q.c, num: h }); }); }
  }
  function strike(s, u) {
    if (u.dmg <= 0 || u.dead) return;
    var cand = OP_ORDER.filter(function (k) { var o = s.ops[k]; return o.r !== null && o.down === 0 && inRange(o, u); }).sort(function (a, b) { return s.ops[a].hp - s.ops[b].hp || (a < b ? -1 : 1); });
    if (!cand.length) return;
    var k = cand[0], o = s.ops[k], m = mult(u.type, OPS[k].type), dmg = hitVal(u.dmg, m); o.hp -= dmg;
    log(s, 'hit', u.name + '#' + u.id + ' hits ' + k + ' (' + TYPE_NAME[OPS[k].type] + ') at ' + cid(o.r, o.c) + ': ' + u.dmg + mtxt(m) + ' = ' + dmg + ' (' + Math.max(0, o.hp) + '/' + o.max + ' left)', { by: 'unit', unit: u.id, op: k, r: o.r, c: o.c, num: dmg });
    if (o.hp <= 0) { log(s, 'opdown', k + ' is knocked out (back in ' + DOWN_WAVES + ' waves).', { op: k, r: o.r, c: o.c }); o.r = null; o.c = null; o.hp = 0; o.down = DOWN_WAVES; s.lost++; }
  }
  function unitAct(s, u) {
    if (u.stun > 0) { u.stun--; if (u.stun === 0) u.imm = 1; return; }
    if (u.imm > 0) u.imm--;
    if (u.heal) { var al = live(s).filter(function (a) { return a !== u && a.hp < a.max && cheb(a, u) <= 2; }).sort(function (a, b) { return (a.hp / a.max) - (b.hp / b.max) || a.id - b.id; })[0];
      if (al) { var h = Math.min(u.heal, al.max - al.hp); al.hp += h; log(s, 'heal', u.name + '#' + u.id + ' mends ' + al.name + '#' + al.id + ': +' + h, { by: 'unit', unit: u.id, num: h }); return; } }
    if (u.wait > 0) { u.wait--; strike(s, u); return; }
    if (u.idx === u.route.length - 1) { u.pull++; if (u.pull >= PULL) { u.gone = true; s.intel = Math.max(0, s.intel - 1); log(s, 'intel', u.name + '#' + u.id + ' finished pulling at the site door and slipped away: intel -1 (' + s.intel + ' left).', { unit: u.id }); } return; }
    u.idx++; var p = parse(u.route[u.idx]); u.r = p.r; u.c = p.c; if (s.tiles[u.route[u.idx]].kind === 'plaza') u.wait = PLAZA_COST - 1;
    strike(s, u);
  }
  /** One tick of the wave: operatives fire, then units act. */
  function step(s) {
    if (s.phase !== 'run') return; var tk = s.tick;
    s.pending.filter(function (x) { return x.t === tk; }).forEach(function (x) { var t = UNITS[x.name], rt = s.R[x.entry][x.big ? 'big' : 'small'], p = parse(rt[0]);
      var u = { id: s.nextUid++, name: x.name, type: t.type, hp: t.hp, max: t.hp, dmg: t.dmg, heal: t.heal || 0, big: t.big, entry: x.entry, route: rt, idx: 0, r: p.r, c: p.c, stun: 0, imm: 0, pull: 0, wait: 0, dead: false, gone: false };
      s.units.push(u); log(s, 'land', x.name + '#' + u.id + ' (' + TYPE_NAME[u.type] + ') enters at ' + x.entry + '.', { unit: u.id }); });
    s.pending = s.pending.filter(function (x) { return x.t !== tk; });
    OP_ORDER.forEach(function (op) { opAct(s, op); });
    s.units.slice().forEach(function (u) { if (!u.dead && !u.gone) unitAct(s, u); });
    s.tick++;
    if (s.intel <= 0) return endWave(s);
    if (!s.pending.length && !live(s).length) return endWave(s);
    if (s.tick >= MAX_T) { live(s).forEach(function (u) { u.gone = true; }); return endWave(s); }
  }
  function endWave(s) {
    s.phase = 'plan';
    if (s.intel <= 0) { s.over = true; s.won = false; s.phase = 'done'; log(s, 'end', 'THE SITE FALLS: the corp pulled everything.'); return; }
    if (s.wave + 1 >= NWAVES) { s.over = true; s.won = true; s.phase = 'done'; log(s, 'end', 'SITE HELD with ' + s.intel + '/' + INTEL_START + ' intel left.'); s.wave++; return; }
    s.wave++;
    OP_ORDER.forEach(function (k) { var o = s.ops[k]; if (o.down > 0) { o.down--; if (o.down === 0) o.hp = Math.ceil(o.max / 2); } else if (o.hp < o.max) o.hp = Math.min(o.max, o.hp + MEND); });
    log(s, 'wave', 'Wave ' + s.wave + ' over. Operatives mend ' + MEND + '. Draw your next hand.'); deal(s);
  }
  /** Start (if needed) and run the current wave to its end. */
  function runWave(s) { if (s.phase === 'plan') startWave(s); var g = 0; while (s.phase === 'run' && g++ < 500) step(s); return s; }
  /** Replay a scripted raid: plays [{wave, card, r, c, rot}] and assigns [{wave, op, r, c}]. */
  function playRaid(plays, seed, assigns) {
    var s = newRaid(seed || 1);
    while (!s.over) {
      plays.filter(function (p) { return p.wave === s.wave + 1; }).forEach(function (p) { var i = -1; s.hand.forEach(function (h, k) { if (i < 0 && !h.used && h.kind === p.card) i = k; }); if (i >= 0) place(s, i, p.r, p.c, p.rot); });
      (assigns || []).filter(function (a) { return a.wave === s.wave + 1; }).forEach(function (a) { assign(s, a.op, a.r, a.c); });
      runWave(s);
    }
    return s;
  }
  var API = { N: N, INTEL_START: INTEL_START, PULL: PULL, PLAYS: PLAYS, DRAW: DRAW, NWAVES: NWAVES, RANGE: RANGE, MEND: MEND, DIRS: DIRS, DNAME: DNAME, TYPE_NAME: TYPE_NAME, mult: mult, mtxt: mtxt,
    TILES: TILES, TILE_ORDER: TILE_ORDER, UNITS: UNITS, OPS: OPS, OP_ORDER: OP_ORDER, SITE: SITE, ENTRIES: ENTRIES, WAVES: WAVES, cid: cid, parse: parse, opens: opens, hasOpen: hasOpen, route: route, routes: routes,
    newRaid: newRaid, why: why, place: place, undo: undo, opWhy: opWhy, assign: assign, opAt: opAt, incoming: incoming, startWave: startWave, step: step, runWave: runWave, playRaid: playRaid, clone: clone, live: live, cheb: cheb, startTiles: startTiles, inB: inB };
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.NW = API;
})(typeof window !== 'undefined' ? window : this);
