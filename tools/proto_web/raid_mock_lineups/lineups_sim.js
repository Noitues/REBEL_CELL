// Mock A: road lineups. Pure deterministic sim (no RNG). Works in node and the browser.
(function (root) {
  'use strict';
  var BEATS = { D: 'A', A: 'H', H: 'S', S: 'D' }; // key beats value: DEFEND>ATTACK>HEAL>STATUS>DEFEND
  var TYPE_NAME = { A: 'ATTACK', D: 'DEFEND', H: 'HEAL', S: 'STATUS' };
  var HQ_START = 6, MAX_ROUNDS = 30;

  var OPS = {
    GUNNER: { id: 'GUNNER', type: 'A', hp: 10, dmg: 3, ability: 'Marksman: +2 damage vs MARKED units' },
    SAPPER: { id: 'SAPPER', type: 'D', hp: 14, dmg: 2, ability: 'Guard: takes 1 less from every hit while in front (min 1)' },
    FIXER:  { id: 'FIXER',  type: 'H', hp: 9,  dmg: 2, ability: 'Patch: each round heals the most hurt ally +3' },
    HACKER: { id: 'HACKER', type: 'S', hp: 8,  dmg: 2, ability: 'Mark: each round marks the enemy front' }
  };
  var UNITS = {
    grunt:  { id: 'grunt',  name: 'Grunt',  type: 'A', hp: 6, dmg: 2, ability: '' },
    shield: { id: 'shield', name: 'Shield', type: 'D', hp: 8, dmg: 2, ability: '' },
    medic:  { id: 'medic',  name: 'Medic',  type: 'H', hp: 5, dmg: 1, ability: 'Heals most hurt ally +2 each round' },
    jammer: { id: 'jammer', name: 'Jammer', type: 'S', hp: 5, dmg: 2, ability: 'Jams your front: -1 damage each round' },
    mortar: { id: 'mortar', name: 'Mortar', type: 'A', hp: 7, dmg: 3, ability: 'Shells your BACK unit for 2 each round' }
  };
  var WAVES = [
    [['grunt', 'grunt'], ['shield', 'medic'], ['jammer', 'grunt']],
    [['grunt', 'medic'], ['shield', 'jammer'], ['grunt', 'jammer']],
    [['mortar', 'grunt'], ['grunt', 'medic', 'jammer'], ['shield', 'grunt']]
  ];
  var ROAD_NAMES = ['North Rd', 'East Rd', 'South Rd'];

  // Counter multiplier of attacker type vs defender type.
  function mult(att, def) { return BEATS[att] === def ? 2 : (BEATS[def] === att ? 0.5 : 1); }

  // Damage breakdown, so the UI and log can explain every hit.
  function calcHit(att, def) {
    var base = att.dmg, parts = [String(att.dmg)];
    if (att.team === 'op' && att.id === 'GUNNER' && def.marked) { base += 2; parts.push('+2 marked'); }
    if (att.jammed) { base -= 1; parts.push('-1 jammed'); }
    var m = mult(att.type, def.type);
    var dmg = Math.max(1, Math.ceil(base * m));
    var guard = 0;
    if (def.team === 'op' && def.id === 'SAPPER') { dmg = Math.max(1, dmg - 1); guard = 1; }
    return { dmg: dmg, base: base, mult: m, parts: parts, guard: guard };
  }

  function mk(team, def) {
    return { team: team, id: def.id, name: def.name || def.id, type: def.type, hp: def.hp, max: def.hp, dmg: def.dmg,
             ability: def.ability, marked: false, jammed: false, alive: true, logged: false };
  }
  function snapUnit(u) {
    return { id: u.id, name: u.name, type: u.type, hp: u.hp, max: u.max, dmg: u.dmg, marked: u.marked, jammed: u.jammed, alive: u.alive, team: u.team };
  }
  function alive(a) { return a.filter(function (u) { return u.alive; }); }

  // One road fight. opIds: front-to-back operative ids. foeIds: corp unit ids front-to-back.
  function fightRoad(roadIdx, opIds, foeIds) {
    var ops = opIds.map(function (id) { return mk('op', OPS[id]); });
    var foes = foeIds.map(function (id) { return mk('corp', UNITS[id]); });
    var events = [], round = 0;
    function snap() { return { ops: ops.map(snapUnit), foes: foes.map(snapUnit) }; }
    function ev(kind, text, extra) {
      var e = extra || {}; e.kind = kind; e.text = text; e.round = round; e.road = roadIdx; e.snap = snap(); events.push(e); return e;
    }
    function mostHurt(arr) {
      var best = null;
      alive(arr).forEach(function (u) { if (u.hp < u.max && (!best || (u.max - u.hp) > (best.max - best.hp))) best = u; });
      return best;
    }
    function explain(att, def, h) {
      var s = att.name + ' hits ' + def.name + ': ' + h.parts.join(' ');
      if (h.mult !== 1) s += ' x' + h.mult + ' (' + TYPE_NAME[att.type] + ' vs ' + TYPE_NAME[def.type] + ')';
      if (h.guard) s += ' -1 guard';
      return s + ' = ' + h.dmg;
    }
    ev('start', ROAD_NAMES[roadIdx] + ': ' + (ops.length ? ops.map(function (o) { return o.id; }).join(' > ') : 'NOBODY') +
       ' vs ' + foes.map(function (f) { return f.name; }).join(' > '));
    while (alive(ops).length && alive(foes).length && round < MAX_ROUNDS) {
      round++;
      ev('round', 'Round ' + round);
      alive(ops).forEach(function (o) {
        var fe = alive(foes)[0];
        if (o.id === 'HACKER' && fe) { fe.marked = true; ev('mark', 'HACKER marks ' + fe.name + ' (GUNNER deals +2 to it)', { target: 'foe0' }); }
        if (o.id === 'FIXER') {
          var a = mostHurt(ops);
          if (a) { var h = Math.min(3, a.max - a.hp); a.hp += h; ev('heal', 'FIXER patches ' + a.id + ' +' + h + ' HP', { heal: h, target: 'op:' + a.id }); }
        }
      });
      alive(foes).forEach(function (f) {
        var fo = alive(ops)[0];
        if (f.id === 'medic') {
          var a = mostHurt(foes);
          if (a) { var h = Math.min(2, a.max - a.hp); a.hp += h; ev('heal', 'Medic patches ' + a.name + ' +' + h + ' HP', { heal: h, target: 'foe:' + a.id }); }
        }
        if (f.id === 'jammer' && fo) { fo.jammed = true; ev('jam', 'Jammer jams ' + fo.id + ' (-1 damage this round)', { target: 'op0' }); }
      });
      var of = alive(ops)[0], ff = alive(foes)[0];
      var h1 = calcHit(of, ff), h2 = calcHit(ff, of);
      ff.hp -= h1.dmg; of.hp -= h2.dmg;
      ev('hit', explain(of, ff, h1), { hit: { side: 'foe0', dmg: h1.dmg, mult: h1.mult } });
      ev('hit', explain(ff, of, h2), { hit: { side: 'op0', dmg: h2.dmg, mult: h2.mult } });
      alive(foes).forEach(function (f) {
        if (f.id === 'mortar') {
          var al = alive(ops), b = al[al.length - 1];
          if (b) { b.hp -= 2; ev('hit', 'Mortar shells ' + b.id + ' at the back of the line: 2', { hit: { side: 'op:' + b.id, dmg: 2, mult: 1 } }); }
        }
      });
      ops.forEach(function (o) { o.jammed = false; });
      ops.forEach(function (o) { if (o.alive && o.hp <= 0) { o.alive = false; o.hp = 0; ev('down', o.id + ' is knocked out'); } });
      foes.forEach(function (f) {
        if (f.alive && f.hp <= 0) {
          f.alive = false; f.hp = 0;
          var nx = alive(foes)[0];
          ev('down', f.name + ' is destroyed' + (nx ? ': ' + nx.name + ' steps up' : ''));
        }
      });
    }
    var left = alive(foes).length;
    var held = left === 0;
    var survivors = alive(ops).map(function (o) { return o.id; });
    var ko = ops.filter(function (o) { return !o.alive; }).map(function (o) { return o.id; });
    var recap = ROAD_NAMES[roadIdx] + (held ? ' HELD' : ' LOST: ' + left + ' corp unit' + (left === 1 ? '' : 's') + ' left, intel -' + left) +
      '. Survivors: ' + (survivors.join(', ') || 'none') + '. Knocked out: ' + (ko.join(', ') || 'none') + '.';
    ev('recap', recap);
    return { road: roadIdx, events: events, held: held, pulls: held ? 0 : left, ko: ko, survivors: survivors, recap: recap, rounds: round };
  }

  function newRaid() { return { wave: 0, hq: HQ_START, resting: [], over: false, won: false, history: [] }; }

  // lines: 3 arrays of operative ids (front first). Returns a list of problems (empty = ok).
  function validate(raid, lines) {
    var seen = {}, errs = [];
    lines.forEach(function (l) {
      l.forEach(function (id) {
        if (seen[id]) errs.push(id + ' assigned twice');
        seen[id] = 1;
        if (raid.resting.indexOf(id) >= 0) errs.push(id + ' is resting');
      });
    });
    return errs;
  }

  function playWave(raid, lines) {
    var errs = validate(raid, lines);
    if (errs.length) throw new Error(errs.join('; '));
    var w = WAVES[raid.wave], roads = [], pulls = 0, ko = [];
    for (var r = 0; r < 3; r++) {
      var res = fightRoad(r, lines[r], w[r]);
      roads.push(res); pulls += res.pulls; ko = ko.concat(res.ko);
    }
    raid.hq -= pulls;
    raid.resting = ko; // knocked-out operatives rest the next wave; survivors recover fully
    raid.history.push({ wave: raid.wave + 1, pulls: pulls, hq: raid.hq });
    raid.wave++;
    if (raid.hq <= 0) { raid.over = true; raid.won = false; }
    else if (raid.wave >= WAVES.length) { raid.over = true; raid.won = true; }
    return { roads: roads, pulls: pulls, hq: raid.hq };
  }

  var api = { OPS: OPS, UNITS: UNITS, WAVES: WAVES, ROAD_NAMES: ROAD_NAMES, TYPE_NAME: TYPE_NAME, HQ_START: HQ_START, mult: mult,
              calcHit: calcHit, fightRoad: fightRoad, newRaid: newRaid, playWave: playWave, validate: validate };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.LineupsSim = api;
})(typeof window !== 'undefined' ? window : this);
