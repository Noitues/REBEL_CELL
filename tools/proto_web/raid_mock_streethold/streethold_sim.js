// Mock D: Street Hold. Pure deterministic sim (no RNG, tick based). Works in node and the browser.
(function (root) {
  'use strict';
  var BEATS = { D: 'A', A: 'H', H: 'S', S: 'D' }; // key beats value: DEFEND>ATTACK>HEAL>STATUS>DEFEND
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' };
  var INTEL_START = 5, BEAT = 4, MOVE = 2, PULL = 4, RESPAWN = 6, MAX_TICKS = 160;
  // 8 street segments + the site block. Outer segments are van landing ends.
  var SEGS = {
    SITE: { name: 'Site block', adj: ['N2', 'W2', 'E2', 'S2'] },
    N2: { name: 'North ave', adj: ['N1', 'SITE', 'W2', 'E2'] }, N1: { name: 'North gate', adj: ['N2'] },
    W2: { name: 'West ave', adj: ['W1', 'SITE', 'N2', 'S2'] }, W1: { name: 'West gate', adj: ['W2'] },
    E2: { name: 'East ave', adj: ['E1', 'SITE', 'N2', 'S2'] }, E1: { name: 'East gate', adj: ['E2'] },
    S2: { name: 'South ave', adj: ['S1', 'SITE', 'W2', 'E2'] }, S1: { name: 'South gate', adj: ['S2'] }
  };
  var SEG_ORDER = ['SITE', 'N2', 'W2', 'E2', 'S2', 'N1', 'W1', 'E1', 'S1'];
  var OPS = {
    GUNNER: { id: 'GUNNER', name: 'GUNNER', type: 'A', hp: 14, dmg: 4, cd: 3, ability: 'Rifle: ATTACK, hits hard (x2 on HEAL)' },
    SAPPER: { id: 'SAPPER', name: 'SAPPER', type: 'D', hp: 22, dmg: 3, cd: 4, ability: 'Breaker: DEFEND, tough (x2 on ATTACK)' },
    FIXER:  { id: 'FIXER',  name: 'FIXER',  type: 'H', hp: 12, dmg: 2, cd: 3, heal: 4, ability: 'Patch: heals the most hurt friend in its segment +4 (hits when none hurt; x2 on STATUS)' },
    HACKER: { id: 'HACKER', name: 'HACKER', type: 'S', hp: 10, dmg: 3, cd: 4, stun: 2, ability: 'ICE: its hit stuns the target 2 ticks (x2 on DEFEND)' }
  };
  var OP_ORDER = ['GUNNER', 'SAPPER', 'FIXER', 'HACKER'];
  var UNITS = {
    grunt:  { key: 'grunt',  name: 'Grunt squad',  type: 'A', hp: 14, dmg: 4, cd: 3 },
    shield: { key: 'shield', name: 'Shield squad', type: 'D', hp: 20, dmg: 3, cd: 4 },
    medic:  { key: 'medic',  name: 'Medic squad',  type: 'H', hp: 12, dmg: 2, cd: 3, heal: 4 },
    jammer: { key: 'jammer', name: 'Jammer squad', type: 'S', hp: 12, dmg: 3, cd: 4, stun: 2 }
  };
  // 6 van landings (tick = a beat). A van is shown one beat (4 ticks) before it lands.
  var VANS = [
    { t: 4,  seg: 'N1', unit: 'grunt' },
    { t: 8,  seg: 'E1', unit: 'shield' },
    { t: 12, seg: 'W1', unit: 'jammer', hp: 4 },
    { t: 16, seg: 'S1', unit: 'medic', hp: 4 },
    { t: 16, seg: 'N1', unit: 'grunt', hp: 4 },
    { t: 24, seg: 'E1', unit: 'shield', hp: 6 }
  ];
  var LAST_LAND = 24;

  function mult(att, def) { return BEATS[att] === def ? 2 : (BEATS[def] === att ? 0.5 : 1); }
  function counterOf(t) { return Object.keys(BEATS).filter(function (k) { return BEATS[k] === t; })[0]; }
  // shortest path as a list of segments after `from` (adjacency order breaks ties)
  function path(from, to) {
    if (from === to) return [];
    var prev = {}; prev[from] = null; var q = [from];
    while (q.length) { var c = q.shift(); if (c === to) break;
      SEGS[c].adj.forEach(function (n) { if (!(n in prev)) { prev[n] = c; q.push(n); } }); }
    var p = [], c2 = to; while (c2 !== from) { p.unshift(c2); c2 = prev[c2]; } return p;
  }
  function eta(from, to) { return path(from, to).length * MOVE; }

  function mk(id, side, d, seg, bonus) {
    return { id: id, side: side, name: d.name, type: d.type, hp: d.hp + (bonus || 0), max: d.hp + (bonus || 0), dmg: d.dmg, cd: d.cd, cdc: 0,
      heal: d.heal || 0, stun: 0, stunPow: d.stun || 0, seg: seg, to: null, mv: 0, dest: seg, ko: 0, pull: 0, dead: false };
  }
  function newRaid() {
    var s = { tick: 0, intel: INTEL_START, over: false, won: false, squads: [], events: [], pulls: 0 };
    OP_ORDER.forEach(function (id) { s.squads.push(mk(id, 'ours', OPS[id], 'SITE')); });
    return s;
  }
  function byId(s, id) { return s.squads.filter(function (q) { return q.id === id; })[0]; }
  function ev(s, kind, seg, text, extra) { var e = { tick: s.tick, kind: kind, seg: seg, text: 't' + s.tick + ' ' + text }; if (extra) for (var k in extra) e[k] = extra[k]; s.events.push(e); }
  function order(s, id, dest) {
    var q = byId(s, id);
    if (!q || q.side !== 'ours') return 'no such squad';
    if (q.ko > 0) return q.name + ' is down (back at the site in ' + q.ko + ' ticks)';
    if (!SEGS[dest]) return 'no such street';
    q.dest = dest; return '';
  }
  function vansShown(s) { return VANS.filter(function (v) { return v.t >= s.tick && v.t - BEAT <= s.tick; }); }
  function atBeat(s) { return !s.over && s.tick % BEAT === 0; }
  function here(s, seg) { return s.squads.filter(function (q) { return q.hp > 0 && !q.dead && !q.ko && !q.to && q.seg === seg; }); }

  function step(s) {
    if (s.over) return;
    // 1. van landings
    VANS.forEach(function (v, i) { if (v.t === s.tick) { var q = mk('V' + (i + 1), 'corp', UNITS[v.unit], v.seg, v.hp); q.dest = 'SITE'; s.squads.push(q);
      ev(s, 'land', v.seg, 'Van ' + (i + 1) + ' lands at ' + SEGS[v.seg].name + ': ' + q.name + ' (' + TYPE_NAME[q.type] + ', ' + q.hp + ' HP)'); } });
    // 2. KO timers, transit, new moves (fixed squad order)
    s.squads.forEach(function (q) {
      if (q.dead) return;
      if (q.ko > 0) { q.ko--; if (q.ko === 0) { q.hp = Math.ceil(q.max * 0.6); q.seg = 'SITE'; q.dest = 'SITE'; q.cdc = 0; ev(s, 'back', 'SITE', q.name + ' is back at the site with ' + q.hp + ' HP'); } return; }
      if (q.to) { q.mv--; if (q.mv > 0) return; q.seg = q.to; q.to = null; }
      if (q.dest !== q.seg) {
        if (q.side === 'corp' && here(s, q.seg).some(function (x) { return x.side === 'ours'; })) return; // engaged: holds position
        q.to = path(q.seg, q.dest)[0]; q.mv = MOVE;
      }
    });
    // 3. corp squads alone at the site pull intel (first pull on arrival)
    s.squads.forEach(function (q) {
      if (q.side !== 'corp' || q.dead || q.hp <= 0 || q.to || q.seg !== 'SITE') return;
      q.pull++; if (q.pull >= PULL) { q.dead = true; s.intel--; s.pulls++; ev(s, 'intel', 'SITE', q.name + ' finishes pulling intel at the site and withdraws: intel -1 (' + Math.max(0, s.intel) + ' left)'); }
    });
    // 4. fights: collect, then apply together
    var acts = [];
    SEG_ORDER.forEach(function (seg) {
      var h = here(s, seg);
      h.forEach(function (q) {
        if (q.stun > 0) { q.stun--; q.cdc = 0; return; }
        if (q.cdc < q.cd) q.cdc++;
        if (q.cdc < q.cd) return;
        var foes = h.filter(function (x) { return x.side !== q.side; }), friends = h.filter(function (x) { return x.side === q.side; });
        if (q.heal) { var hurt = friends.filter(function (x) { return x.hp < x.max; }).sort(function (a, b) { return a.hp / a.max - b.hp / b.max; })[0];
          if (hurt) { acts.push({ k: 'heal', q: q, t: hurt, seg: seg }); q.cdc = 0; return; } }
        if (!foes.length) return;
        var t = foes.slice().sort(function (a, b) { return (mult(q.type, b.type) - mult(q.type, a.type)) || (a.hp - b.hp); })[0];
        acts.push({ k: 'hit', q: q, t: t, seg: seg }); q.cdc = 0;
      });
    });
    acts.forEach(function (a) {
      if (a.k === 'heal') { var g = Math.min(a.q.heal, a.t.max - a.t.hp); a.t.hp += g;
        ev(s, 'heal', a.seg, a.q.name + ' patches ' + a.t.name + ' at ' + SEGS[a.seg].name + ': +' + g + ' HP', { n: g, who: a.t.id }); return; }
      var m = mult(a.q.type, a.t.type), d = Math.max(1, Math.round(a.q.dmg * m)); a.t.hp -= d;
      var tag = m === 2 ? ' x2 (counter)' : (m === 0.5 ? ' x0.5 (resisted)' : '');
      ev(s, 'hit', a.seg, a.q.name + ' (' + TYPE_NAME[a.q.type] + ') hits ' + a.t.name + ' (' + TYPE_NAME[a.t.type] + ') at ' + SEGS[a.seg].name + ': ' + a.q.dmg + tag + ' = ' + d,
        { n: d, m: m, who: a.t.id });
      if (a.q.stunPow && a.t.hp > 0) { a.t.stun = a.q.stunPow; a.t.cdc = 0; ev(s, 'stun', a.seg, a.t.name + ' is stunned ' + a.q.stunPow + ' ticks', { who: a.t.id }); }
    });
    s.squads.forEach(function (q) {
      if (q.hp > 0 || q.dead || q.ko > 0) return;
      if (q.side === 'corp') { q.dead = true; ev(s, 'ko', q.seg, q.name + ' is destroyed at ' + SEGS[q.seg].name); }
      else { q.ko = RESPAWN; q.to = null; q.dest = q.seg; ev(s, 'ko', q.seg, q.name + ' is knocked out at ' + SEGS[q.seg].name + ' (back in ' + RESPAWN + ' ticks)'); }
    });
    // 5. end
    var corpLeft = s.squads.some(function (q) { return q.side === 'corp' && !q.dead; });
    if (s.intel <= 0) { s.over = true; s.won = false; ev(s, 'end', 'SITE', 'The site falls: no intel left'); }
    else if (s.tick >= LAST_LAND && !corpLeft) { s.over = true; s.won = true; ev(s, 'end', 'SITE', 'Street held with ' + s.intel + '/' + INTEL_START + ' intel'); }
    else if (s.tick >= MAX_TICKS) { s.over = true; s.won = true; }
    s.tick++;
  }
  function runToBeat(s) { do { step(s); } while (!s.over && !atBeat(s)); }
  // script: list of {tick, id, dest}, issued at that beat before it resumes
  function playRaid(script) {
    var s = newRaid(), g = 0;
    while (!s.over && g++ < 400) {
      script.forEach(function (o) { if (o.tick === s.tick) order(s, o.id, o.dest); });
      runToBeat(s);
    }
    return s;
  }
  var api = { BEATS: BEATS, TYPE_NAME: TYPE_NAME, INTEL_START: INTEL_START, BEAT: BEAT, MOVE: MOVE, RESPAWN: RESPAWN, PULL: PULL, SEGS: SEGS, SEG_ORDER: SEG_ORDER,
    OPS: OPS, OP_ORDER: OP_ORDER, UNITS: UNITS, VANS: VANS, mult: mult, counterOf: counterOf, path: path, eta: eta, newRaid: newRaid, byId: byId, order: order,
    vansShown: vansShown, atBeat: atBeat, here: here, step: step, runToBeat: runToBeat, playRaid: playRaid };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.SH = api;
})(typeof window !== 'undefined' ? window : this);
