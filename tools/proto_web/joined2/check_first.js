// Checks of J2.13, part A: the corp acts from the first turn of every fight. Part of check.js.
'use strict';
const FW = require('./fw.js'), GR = require('./growth.js');
module.exports = (ok, same) => {
  const OPT = { mode: 'block', integ: 30, shields: 0, toll: 2, bench: ['GUNNER', 'FIXER'] }, fams = Object.keys(FW.FAMILIES), make = (eid, f, wait, more) => { const F = FW.FAMILIES[f]; return FW.newFight(eid, 11, f, FW.STARTER(F.sig).concat(F.grow), Object.assign({}, OPT, wait === undefined ? {} : { wait }, more)); };
  /** Who does nothing in turn 1 by the enemy's own rule. */
  const REST = { waiting: s => [3, 7, 11], night: s => s.w.map((w, i) => i).filter(i => s.w[i].o === 'C' && s.w[i].t === 'ATTACK') };
  return {
    /** Every enemy and boss acts in turn 1, or does not by its own rule; the forecast of turn 1 is the result, whatever is played first; with the old rule nobody acts. */
    first() {
      let turns = 0, hurt = 0; const calm = []; const ids = Object.keys(FW.ENEMIES).filter(k => FW.ENEMIES[k].tier !== 'GUIDED'), info = (s, i) => FW.info(s, i), corp = s => s.w.map((w, i) => i).filter(i => s.w[i].o === 'C'), health = s => s.w.reduce((n, w) => n + (w.o === 'P' ? w.hp : 0), 0) + s.integ * 100;
      ids.forEach((eid, e) => {
        const s = make(eid, 'virus', 0), old = make(eid, 'virus', 1), plain = make(eid, 'virus'); same(FW.digest(old), FW.digest(plain), eid + ': one turn of waiting is the rule of before'); same(corp(old).filter(i => info(old, i).acts).length, 0, eid + ' waits with the old rule');
        const rest = (REST[eid] ? REST[eid](s) : []).join(), idle = corp(s).filter(i => !info(s, i).acts && s.w[i].t !== 'NULL').join(); same(idle, rest, eid + ': who rests in turn 1'); corp(s).forEach(i => same(s.w[i].st.JAM, 0, eid + ' is not jammed')); if (rest) rest.split(',').forEach(i => ok(FW.idle(s, +i), eid + ' says why wedge ' + i + ' rests'));
        const p = FW.preview(s), h = health(s); ok(corp(s).some(i => info(s, i).acts > 0), eid + ' acts'); const r = FW.endTurn(s); same(p.board, r.board, eid + ': the forecast of turn 1 before the first card'); if (health(s) < h) hurt++; else calm.push(eid);
        // with cards first
        fams.forEach((f, n) => { const z = make(eid, f, 0, { corpDamage: n % 3 }); let k = 0; for (let c = 0; c < 2 + n % 3; c++) { const l = FW.moves(z); if (!l.length) break; const m = l[(k = k * 7 + e * 5 + n + c) % l.length]; FW.play(z, m.h, m.i); } if (z.outcome) return; const q = FW.preview(z), y = FW.endTurn(z); turns++; same(q.board, y.board, eid + ' ' + f + ': the forecast of turn 1'); });
      });
      ok(hurt > ids.length * 0.8, 'turn 1 hurts in ' + hurt + ' of ' + ids.length + ' fights, not in: ' + calm); const s = make('rapid', 'virus', 0), j = s.x.at; ok(j >= 0 && s.w[j].o === 'P', 'RAPID RESPONSE claims from turn 1'); s.w.forEach(w => { w.st.JAM = 9; }); FW.endTurn(s); same(s.w[j].o, 'C', 'and takes it'); const w = make('rapid', 'virus', 1); same(w.x.at, -1, 'with the old rule from turn 2');
      // what a street gives its fights
      const N = require('./node_api.js').core().N, cell = () => { const C = N.cell(3, [{ sign: 'MOTH', kind: 'HACKER' }]); N.start(C, 'MOTH', { name: 'A', tier: 2, seed: 9, lv: GR.STREET[2] }); return C; }, was = GR.CORP_WAITS; [0, 1].forEach(v => { GR.CORP_WAITS = v; const C = cell(); same(N.setup(C, N.next(C)[0]).opt.wait, v, 'the lever reaches the street'); }); GR.CORP_WAITS = was; same(was, 0, 'and the game does not wait'); same(GR.NEUTRAL.CORP_WAITS, 1, 'the old rule with the levers at rest'); console.log('  ' + ids.length + ' enemies, ' + turns + ' first turns with cards');
    }
  };
};
