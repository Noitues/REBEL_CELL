// Checks of J2.9: what lost ground costs (ground), helpers who rest (rest), the stop at your HQ before a raid (halt). Run by check.js.
'use strict';
const js = v => JSON.stringify(v), FW = require('./fw.js'), deckOf = f => FW.STARTER(FW.FAMILIES[f].sig);
module.exports = (ok, same, T) => {
  const { kit, raidStep, lose, winFight } = T, G9 = require('./growth.js');
  const make = (eid, toll, opt) => FW.newFight(eid, 7, 'virus', deckOf('virus'), Object.assign({ mode: 'block', integ: 30, toll }, opt));
  /** SEND IT with the forecast held against it; quietly: nobody acts by themselves, so what happens is the rule. */
  const send = s => { const p = FW.preview(s), r = FW.endTurn(s); same(p.board, r.board, s.eid + ': the forecast is the result'); return p.after; }, quietly = (s, k) => { for (let i = 0; i < (k || 1); i++) { s.w.forEach(w => { w.st.JAM = 9; }); send(s); } return s; };
  const hp = s => s.integ, mine = s => s.w.map((w, i) => i).filter(i => s.w[i].o === 'P');
  return {
    /** Every wedge the corp takes costs the same, in whatever way it takes it; with the lever at rest the old rule stands. */
    ground() {
      for (const toll of [0, 2, 3]) {
        const cost = toll || 1, byRule = toll, at = (s, t, n) => same(30 - hp(s), n, t + ' costs ' + n + ' at ' + toll), bare = (id, o) => { const s = make(id, toll, o); s.ib = 0; return s; };
        { const s = bare('dish'), i = mine(s)[0]; s.w[i].hp = 1; s.w[i].st.VIRUS = 1; quietly(s); same(s.w[i].o, 'C', 'broken'); at(s, 'a wedge broken by VIRUS', cost); }
        { const s = bare('dish'), l = mine(s).slice(0, 3); l.forEach(i => { s.w[i].hp = 1; s.w[i].st.VIRUS = 1; }); quietly(s); at(s, 'three in one turn', 3 * cost); }
        { const s = make('dish', toll), i = mine(s)[0], n = s.ib; ok(n > 0, 'a shield'); s.w[i].hp = 1; s.w[i].st.VIRUS = 1; quietly(s); same(s.ib, n - 1, 'one shield is used'); at(s, 'behind a shield it', 0); }
        { const s = bare('dish', { perks: ['I_HAIRTRIGGER'] }), l = mine(s).slice(0, 2); l.forEach(i => { s.w[i].hp = 1; s.w[i].st.VIRUS = 1; }); quietly(s); at(s, 'HAIR TRIGGER: the first counts twice, the second once, that', 3 * cost); }
        { const s = bare('codeblue'), i = 2; s.w[i].hp = 1; s.w[i].st.VIRUS = 1; quietly(s); same(s.w[i].o, 'P', 'taken'); at(s, 'taking one', 0); quietly(s); same(s.w[i].o, 'C', 'revived'); at(s, 'CODE BLUE: one revived', byRule); }
        { const s = bare('culture'), j = s.x.at; quietly(s); same(s.w[j].o, 'C', 'a bud'); at(s, 'CULTURE TANK: a bud', byRule); }
        { const s = bare('overflow'), j = s.x.at; quietly(s); same(s.w[j].o, 'C', 'a patient'); at(s, 'OVERFLOW WARD: a patient', byRule); }
        { const s = bare('rapid'); quietly(s); const j = s.x.at, h = hp(s); ok(j >= 0, 'one is marked'); quietly(s); same(s.w[j].o, 'C', 'claimed'); same(h - hp(s), cost, 'RAPID RESPONSE: a claim costs ' + cost); }
        { const B = FW.ENEMIES.informed, s = bare('informed', { held: FW.BOSS.informed.abilities }), left = n => { let k = s.w.filter(w => w.o === 'C').length; s.w.forEach(w => { if (w.o === 'C' && k > n) { w.o = 'P'; w.hp = 8; k--; } }); }; left(B.ph2); quietly(s); ok(FW.canDeal(s), 'an offer'); if (toll) ok(FW.offerSay(s).includes('AND ' + toll + ' HEALTH'), 'the offer names the price: ' + FW.offerSay(s)); FW.deal(s); left(B.ph3); const h = hp(s), n = mine(s).length; quietly(s); same(n - mine(s).length, 1, 'the bill takes one'); same(h - hp(s), byRule, 'INFORMED CONSENT: the bill costs ' + byRule); }
      }
      // every enemy, random hands: from the same board the price of a turn is so many wedges times the lever, and never less than what the board shows lost
      const R = { rng: 77 }, SG = require('./street.js') && kit().N.SG, rnd = n => Math.floor(SG.rnd(R) * n), foes = Object.keys(FW.ENEMIES).filter(k => k !== 'training'), fams = Object.keys(FW.FAMILIES); let turns = 0, lost = 0, both = 0;
      for (let k = 0; k < foes.length * 6; k++) {
        const f = fams[k % fams.length], s = FW.newFight(foes[k % foes.length], k + 1, f, deckOf(f), { mode: 'block', integ: 9000, toll: 2, corpDamage: k % 4 * 2 }); s.ib = 0;
        for (let t = 0; t < 14 && !s.outcome; t++) {
          for (let c = 0; c < 4; c++) { const l = FW.moves(s); if (!l.length) break; const m = l[rnd(l.length)]; FW.play(s, m.h, m.i); } if (s.outcome) break; const two = FW.clone(s), five = FW.clone(s), was = s.w.map(w => w.o), h = s.integ; five.toll = 5; const p = FW.preview(s).after; FW.endTurn(two); FW.endTurn(five); FW.endTurn(s); turns++;
          const n = (h - s.integ) / 2, seen = p.w.filter((w, i) => was[i] === 'P' && w.o === 'C').length; same(p.integ, s.integ, s.eid + ': health as forecast'); same(h - five.integ, 5 * n, s.eid + ': 5 for each at 5'); ok(n >= seen, s.eid + ': ' + n + ' paid, ' + seen + ' seen lost'); lost += n; if (n > seen) both++;
        }
      }
      ok(lost > 300, lost + ' wedges lost'); ok(both > 5, both + ' turns with one lost and won back'); console.log('  ' + turns + ' turns, ' + lost + ' wedges lost, ' + both + ' turns with one lost and won back');
      // lost at health 0, never below; the digest knows the lever only when it is on
      { const s = make('dish', 3, { integ: 2 }); s.ib = 0; const i = mine(s)[0]; s.w[i].hp = 1; s.w[i].st.VIRUS = 1; quietly(s); same(s.outcome + s.integ, 'lose0', 'lost at health 0'); } ok(FW.digest(make('dish', 2)) !== FW.digest(make('dish', 3)), 'the digest tells them apart');
      // the screens take the number from the lever
      const was = G9.WEDGE_COST, say = n => { G9.WEDGE_COST = n; return G9.STREET_SAY.I_HAIRTRIGGER; }; ok(/costs 4 health/.test(say(2)) && /costs 6 health/.test(say(3)) && /costs 2 health/.test(say(0)), 'HAIR TRIGGER says its price'); G9.WEDGE_COST = was;
      const src = ['fight_glue.js', 'fw_rules.js', 'fw_bosses.js', 'net_ui.js', 'hq_ui.js', 'joined_page.js'].map(f => require('fs').readFileSync(require('path').join(__dirname, f), 'utf8')).join('\n'); ok(!/costs 1 health/.test(src), 'no text has the number written in');
    },
    /** Whoever helped rests for as many of the runner's fights as the lever says; counted over a street, a replay and a save. */
    rest() {
      G9.set({ 'HELP.REST': [2, 2, 1, 1, 0] }); const seen = {}; let used = 0, blocked = 0, saved = 0;
      for (let seed = 1; seed <= 6; seed++) {
        const K = kit(), { G, N } = K, j = G.begin(seed, seed % 2 ? 'raid2' : false), C = j.C; let g = 0; C.crew.forEach((o, i) => { o.level = 1 + (i + seed) % 5; }); const model = {}, lv = C.crew.map(o => o.level); let fightNo = 0, mark = null;
        while (G.phase() !== 'net' && g++ < 60) if (!raidStep(K, 'plain', null, { keep: true })) G.move('runner', G.free()[0].cs); same(Object.keys(C.run.rest).length, 0, 'everybody starts rested'); ok(N.helpers(C).every(h => !h.rest), 'and says so');
        g = 0; while (C.run && g++ < 200) {
          if (C.screen === 'street') { const h = N.helpers(C); h.forEach(q => same(q.rest, model[q.id] || 0, 'before the step it is known who rests')); G.move('net', 'go:' + N.next(C)[0].id); continue; }
          if (C.screen === 'fight') {
            fightNo++; const s = C.S, h = N.helpers(C), did = {}; h.forEach(q => { const r = model[q.id] || 0; same(s.as[q.id], r ? 0 : 1, q.id + (r ? ' rests' : ' can help, once')); if (r) { blocked++; ok(FW.whyHelp(s, q.id, 0).includes('RESTS: ' + r + ' more fight'), 'it says how long: ' + FW.whyHelp(s, q.id, 0)); ok(N.move(C, 'assist:' + q.id + '@0'), 'and cannot be pressed'); } });
            h.filter((q, i) => !model[q.id] && (fightNo + i) % 2).forEach(q => { const m = FW.assists(s).find(x => x.a === q.id); if (!m) return; const a = FW.clone(s); same(G.move('net', 'assist:' + q.id + '@' + m.i), '', q.id + ' helps'); FW.assist(a, q.id, m.i); same(FW.digest(a), FW.digest(s), 'one and the same'); did[q.id] = q.pause || 0; used++; ok(!FW.canAssist(s, q.id, m.i), 'once in a fight'); });
            h.forEach(q => { if (did[q.id] !== undefined) model[q.id] = did[q.id]; else model[q.id] = Math.max(0, (model[q.id] || 0) - 1); }); s.outcome = 'win'; G.move('net', 'continue'); if (C.run) h.forEach(q => same(C.run.rest[q.id] || 0, model[q.id], q.id + ' after fight ' + fightNo)); continue;
          }
          if (!C.run) break; const id = N.moves(C).map(m => m.id).find(x => /^(card:skip|imp:skip|leave)$/.test(x)); if (!id || G.move('net', id)) break;
        }
        seen[fightNo] = 1; ok(fightNo >= 3, fightNo + ' fights'); void lv; void mark;
      }
      ok(used > 15 && blocked > 15, used + ' helps, ' + blocked + ' times somebody rested'); ok(typeof winFight === 'function', '');
      // real fights by the bot, saved in the middle and played back: the same people rest
      for (let seed = 1; seed <= 3; seed++) { const K = kit(), { G, N, A } = K, j = G.begin(seed); let g = 0; while (G.phase() !== 'net' && g++ < 60) if (!raidStep(K, 'plain', null, { keep: true })) G.move('runner', G.free()[0].cs); g = 0; while (G.phase() === 'net' && g++ < 400) { for (const id of A.bots().next(j.C, 'strong')) if (G.phase() === 'net') G.move('net', id); if (G.phase() === 'net' && Object.keys(j.C.run.rest).length && saved < 6 * seed) { const save = JSON.parse(js(G.saved())), d = G.digest(), r = js(j.C.run.rest), K2 = kit(); K2.G.replay(save); same(K2.G.digest(), d, 'the save plays back the same'); same(js(K2.G.game.C.run.rest), r, 'with the same people resting'); saved++; } } void N; } ok(saved > 5, saved + ' saves with somebody resting');
    },
    /** One stop at your HQ before a raid a netrun drew: won, lost, and after a lost try at the corp HQ; the raid named there is the one that comes, and a talent given there works in it. */
    halt() {
      const how = { won: 0, lost: 0, corp: 0, pull: 0 }; let talents = 0, working = 0, deals = 0;
      const stop = (K, kind) => {
        const { G, S } = K, j = G.game, c = j.c; void S; same(G.phase(), 'stop', kind + ': a stop at the HQ'); if (G.phase() !== 'stop') return; how[kind]++; same(G.hqOpen() && !G.move('hq'), false, 'no try at the corp HQ now'); ok(G.move('run', 0) && G.move('pull', j.C.crew[0].cs) && G.move('on'), 'no netrun, no pull-out'); same(c.runs.length + (G.ahead ? 0 : 0), 0, 'none on offer');
        j.C.credits += 200; const a0 = G.coming(), say = G.where(); ok(/YOUR HQ/.test(say) && /RAID/.test(say), 'it says where you are: ' + say); if (!G.noRepair()) { const h = c.hq; same(G.move('repair'), '', 'repair'); ok(c.hq > h, 'repaired'); deals++; } if (!G.noRecruit()) { const n = c.crew.length; same(G.move('recruit'), '', 'recruit'); same(c.crew.length, n + 1, 'one more'); deals++; } if (j.root[0] || j.root[1]) { const w = js(j.root); same(G.move('shift', 0, 1), '', 'stickers change places'); ok(js(j.root) !== w || j.root[0] === j.root[1], 'they did'); }
        const o = j.C.crew.find(x => !G.levelOf(x.cs).no); let got = null; if (o) { const q = G.levelOf(o.cs).offers[0], before = (o.talents || []).slice(); same(G.move('level', o.cs, 0), '', 'the level'); got = { cs: o.cs, id: q.core || q.major, before }; } same(G.phase(), 'stop', 'still there'); const a = G.coming(); same(js([a.kind, a.hard, a.target, a.from, a.pair]), js([a0.kind, a0.hard, a0.target, a0.from, a0.pair]), 'the same raid'); const d = G.digest(); G.coming(); same(G.digest(), d, 'looking changes nothing');
        same(G.move('stand'), '', 'to the posts'); same(G.phase(), 'raid', 'the raid'); const s = c.s; same(js([s.raid, s.seed, s.start]), js([a.s.raid, a.s.seed, a.s.start]), 'the raid that was named'); same(js([c.start, c.next, c.pair]), js([a.from, a.target, a.pair]), 'on that way');
        if (got) { const l = s.talents && s.talents[got.cs] || []; if (l.includes(got.id)) { talents++; const q = s.crew.find(x => x.sign === got.cs); ok(q, 'they are there'); const w = S.linesNow ? S.linesNow(s) : null; if (w && w.some(z => z.who === q.sign)) working++; } } ok(G.move('stand'), 'only once');
      };
      for (let seed = 1; seed <= 14; seed++) {
        const K = kit(), { G } = K, j = G.begin(seed); let g = 0; while (G.phase() !== 'map' && g++ < 60) if (!raidStep(K, 'plain', null, { keep: true })) G.move('skip'); if (seed % 5 === 4) { j.heat = 1; G.move('run', 0); G.move('skip'); g = 0; while (G.phase() !== 'map' && g++ < 20) raidStep(K, 'plain', null, { keep: true }); j.heat = 24; same(G.move('pull', Object.keys(j.locks)[0]), '', 'pulled out'); same(G.phase(), 'raid', 'a raid drawn from the HQ by a pull-out comes at once'); how.pull++; continue; } j.heat = 24;
        G.move('run', 0); if (seed % 2) { G.move('runner', G.free()[0].cs); G.move('skip'); g = 0; while (!['map', 'stop', 'raid', 'end'].includes(G.phase()) && g++ < 20) raidStep(K, 'plain', null, { keep: true }); stop(K, 'won'); }
        else { G.move('runner', G.free()[0].cs); if (j.C.screen !== 'street') G.move('net', 'card:skip'); G.move('net', 'abandon'); G.move('net', 'abandon:confirm'); G.move('net', 'continue'); g = 0; while (!['map', 'stop', 'raid', 'end'].includes(G.phase()) && g++ < 20) raidStep(K, 'plain', null, { keep: true }); stop(K, 'lost'); }
      }
      for (let seed = 1; seed <= 3; seed++) { const K = kit(), { G } = K, j = G.begin(seed, 'last'); let g = 0; while (!(G.phase() === 'map' && G.hqOpen()) && g++ < 60) if (!raidStep(K, 'plain', null, { keep: true })) G.move('skip'); same(G.move('hq'), '', 'to the corp HQ'); lose(K); g = 0; while (!['map', 'stop', 'raid', 'end'].includes(G.phase()) && g++ < 20) raidStep(K, 'plain', null, { keep: true }); void j; stop(K, 'corp'); }
      // played honestly: a save at the stop plays back to the very same place, and the raid after it is the same
      let kept = 0; for (let seed = 1; seed <= 6; seed++) { const K = kit(), { G } = K, j = G.begin(seed); let g = 0; while (!['stop', 'end'].includes(G.phase()) && g++ < 120) if (!raidStep(K, 'plain')) if (G.move('skip')) break; if (G.phase() !== 'stop') continue; const o = j.C.crew.find(x => !G.levelOf(x.cs).no); if (o) G.move('level', o.cs, 0); if (G.phase() === 'stick') { raidStep(K, 'plain'); same(G.phase(), 'stop', 'a sticker earned at the stop, and back to it'); } const save = JSON.parse(js(G.saved())), d = G.digest(); { const { N } = K, U = require('./net_ui.js')(N, () => ''), H = require('./hq_ui.js').HqUI(G, U), a = G.coming(), h = H.html({ run: -1, wedge: -1, who: '' }).h; ok(!/undefined|NaN|\[object/.test(h), 'the screen is whole'); ok(h.includes('data-a="stand"') && h.includes(G.raidName() + ' COMES NOW') && !/data-a="(hq|run|pull)/.test(h), 'the raid is named, with the way on and nothing else'); ok((a.pair || [a.target]).every(q => h.includes(G.siteName(q)) || /your HQ/.test(h)), 'and the site'); same(G.digest(), d, 'looking changes nothing'); } G.move('stand'); const raid = js(j.c.s); G.replay(save); same(G.phase() + G.digest(), 'stop' + d, 'saved and played back at the stop'); G.move('stand'); same(js(G.game.c.s), raid, 'the same raid'); kept++; } ok(kept > 2, kept + ' saves at the stop');
      same(Object.keys(how).filter(k => !how[k]).join(), '', 'every case: ' + js(how)); ok(talents > 3 && working > 0, talents + ' talents given at the stop were in the raid, ' + working + ' of them with a line of their own at once'); ok(deals > 5, deals + ' deals at the stop'); console.log('  ' + js(how) + ', ' + talents + ' talents at work, ' + deals + ' repairs and recruits');
    },
  };
};
