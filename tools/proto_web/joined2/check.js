#!/usr/bin/env node
// Checks of the joined campaign J2: node check.js [part ...]. The parts run side by side, at most 4 processes.
'use strict';
const fs = require('fs'), path = require('path'), { fork } = require('child_process'), SIM = path.join(__dirname, '../raid_mock_slowburn13/sim.js'), BAL = path.join(__dirname, '../raid_mock_slowburn13/bal.js');
let bad = 0, n = 0; const ok = (v, t) => { n++; if (!v) { bad++; console.log('  FAILED ' + t); } }, same = (a, b, t) => ok(a === b, t + ' (' + String(a).slice(0, 80) + ' / ' + String(b).slice(0, 80) + ')'), js = v => JSON.stringify(v);

const PARTS = {
  /** The made files are what the sources give now, and nothing asks for anything outside. */
  files() {
    const M = require('./make_net.js'); Object.keys(M.FILES).forEach(f => ok(M.fresh(f), f + ' is what make_net.js makes now')); ok(M.read(path.join(__dirname, 'fw.js')).includes(M.engine()), 'the engine block is that of ' + M.SOURCE + ', word for word');
    const h = M.read(path.join(__dirname, 'index.html')); ok(!/<iframe|https?:/.test(h), 'no iframe, nothing from outside'); (h.match(/src="[^"]+"/g) || []).forEach(q => ok(fs.existsSync(path.join(__dirname, q.slice(5, -1))), q + ' is there')); ['joined.js', 'joined_page.js', 'log.js', 'raid_ui.js', 'fight_ui.js', 'street.js', 'net_ui.js', 'bot.js'].forEach(f => ok(!/https?:\/\/(?!www\.w3\.org)/.test(M.read(path.join(__dirname, f))), f + ' asks for nothing outside'));
  },
  /** The golden fights and offers of the four-wedge page, replayed through the copied engine. */
  goldens() {
    const FW = require('./fw.js'), G = require('./make_net.js').goldens(), CFG0 = JSON.parse(js(FW.CFG)); let fights = 0, steps = 0;
    const dig = s => { const d = JSON.parse(FW.digest(s)); if (typeof d[d.length - 1] === 'string') d[d.length - 1] = JSON.parse(d[d.length - 1]); return js(d); }, bd = b => js(typeof b === 'string' ? JSON.parse(b) : b), ev = r => js(r.ev.map(e => [e.k, e.i, e.o || '', e.late ? 1 : 0]));
    Object.keys(G).sort().filter(f => f !== 'offers.json').forEach(f => {
      const g = G[f]; Object.assign(FW.CFG, JSON.parse(js(CFG0)), g.cfg || {}); const s = FW.newFight(g.enemy, g.seed, g.family, g.deck, { mode: g.mode, perks: g.perks, holster: g.holster, enBonus: g.en_bonus, corpHpBonus: g.corp_hp_bonus, enrageShift: g.enrage_shift, held: g.held, bench: g.bench }); fights++; let off = dig(s) === js(g.start) ? '' : 'start';
      g.steps.forEach((st, k) => { if (off) return; steps++; if (st.play) { if (s.hand[st.play[0]] !== st.card) off = 'card ' + k; FW.play(s, st.play[0], st.play[1]); } else if (st.assist) FW.assist(s, st.assist[0], st.assist[1]); else { const p = FW.preview(s), r = FW.endTurn(s); if (bd(p.board) !== bd(r.board)) off = 'preview ' + k; if (bd(r.board) !== js(st.board)) off = 'board ' + k; if (st.events && ev(r) !== js(st.events)) off = 'events ' + k; } if (dig(s) !== js(st.digest)) off = off || 'digest ' + k; });
      if (!off && g.end && (s.outcome !== g.end.outcome || s.turn !== g.end.turn)) off = 'end'; same(off, '', f);
    }); Object.assign(FW.CFG, CFG0); ok(fights >= 97, fights + ' golden fights'); console.log('  ' + fights + ' fights, ' + steps + ' steps');
    G['offers.json'].offers.forEach((x, i) => { const r = FW.newRun(x.family, x.seed, ''); same(js(FW.offer(r)), js(x.after_fight_1), 'offer ' + i); same(js(FW.rewardPool(r)), js(x.reward_pool), 'pool ' + i); FW.take(r, x.taken); same(js(FW.offer(r)), js(x.after_fight_2), 'second offer ' + i); });
  }
};
if (require.main === module) {
  const a = process.argv.slice(2); if (a[0] === 'part') { Promise.resolve(PARTS[a[1]]()).then(() => { process.send({ n, bad }); process.disconnect(); }); }
  else { const todo = a.length ? a : Object.keys(PARTS), t0 = Date.now(); let open = 0, all = 0, wrong = 0; const next = () => { while (open < 4 && todo.length) { const k = todo.shift(), t = Date.now(); let out = '', got = null; open++; const p = fork(__filename, ['part', k], { silent: true }); p.stdout.on('data', d => { out += d; }); p.stderr.on('data', d => { out += d; }); p.on('message', m => { got = m; }); p.on('close', () => { open--; const no = !got || got.bad; if (got) all += got.n; if (no) wrong += got ? got.bad : 1; console.log((no ? 'FAILED ' : 'passed ') + k + (got ? ', ' + got.n + ' tests' : ', it crashed') + ', ' + Math.round((Date.now() - t) / 1000) + ' s' + (out ? '\n' + out.split('\n').slice(0, 14).join('\n').trimEnd() : '')); if (!open && !todo.length) { console.log((wrong ? wrong + ' failed' : 'all passed') + ', ' + all + ' tests, ' + Math.round((Date.now() - t0) / 1000) + ' s'); process.exitCode = wrong ? 1 : 0; } else next(); }); } }; next(); }
}
