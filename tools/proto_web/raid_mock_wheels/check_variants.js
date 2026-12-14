// Mock K round 4 checks: the five variants (V1 base, V2 big district, V3 two fronts, V4 two caches, V5 long raid). Called from check.js.
'use strict';
module.exports = function (env) {
  const { S, ok, fs, path, vm, digest, logHas } = env;
  const NAMES = S.VARIANT_ORDER, NOISE = /noise|\bloud|quiet|runner/i;
  const script = pauses => Array.from({ length: pauses }, (_, p) => ({ ops: Object.fromEntries(S.OP_ORDER.map((o, k) => [o, (k * 7 + p * 3) % S.NB])) }));
  const texts = [];
  // ---- every variant: loads, is connected, plays to the end deterministically twice ----
  NAMES.forEach(v => {
    S.setVariant(v); const pauses = S.LEVERS.SQUAD_AT.length, NBC = S.R - 1, sc = script(pauses);
    let connected = true; S.CACHES.forEach(c => S.ENTRIES.forEach(e => { if (!S.routeOf(S.newRaid(1), e, 'PATROL', c)) connected = false; }));
    ok(S.NB === NBC * NBC && S.BLOCKSEGS.length === S.NB && connected && S.OP_ORDER.length === S.VARIANTS[v].ops.length && S.newRaid(1).phase === 'plan', v + ' (' + S.VARIANTS[v].name + ') loads: ' + NBC + 'x' + NBC + ' blocks, ' + S.SEGS.length + ' streets, ' + S.ENTRIES.length + ' entries, ' + S.CACHES.length + ' cache(s), ' + S.OP_ORDER.length + ' operatives, ' + pauses + ' pauses, every entry reaches every cache');
    const a = S.playScript(3, sc), b = S.playScript(3, sc), c = S.playScript(4, sc);
    ok(a.phase === 'done' && digest(a) === digest(b) && digest(a) !== digest(c), v + ' plays to the end deterministically twice (' + a.result.kind + ' at tick ' + a.result.tick + ', lost ' + a.result.lost + ', ' + a.firedLog.length + ' wedge effects); a different deal differs');
    ok(a.spins.length >= 1 && a.spins.length <= pauses && S.OP_ORDER.every(k => a.spins[0].landed[k] && a.spins[0].landed[k].card), v + ' spins every operative wheel at each pause (' + a.spins.length + ' of ' + pauses + ' pauses reached)');
    for (let sd = 1; sd <= 6; sd++) S.playScript(sd, sc).log.forEach(e => texts.push(e.text));
    Object.keys(S.FAMILIES).forEach(k => texts.push(S.FAMILIES[k].blurb)); Object.keys(S.COMBO_BLURB).forEach(k => texts.push(S.COMBO_BLURB[k])); S.OP_ORDER.forEach(k => texts.push(S.OPS[k].blurb)); texts.push(S.VARIANTS[v].blurb, S.VARIANTS[v].name);
    const lv = JSON.stringify(S.LEVERS); S.setVariant('V1'); S.setVariant(v); ok(JSON.stringify(S.LEVERS) === lv, v + ': switching variants restores and reapplies the levers exactly');
  });
  S.setVariant('V1'); ok(S.LEVERS.SQUAD_AT.join() === '0,10,20' && S.LEVERS.SQUAD_SIZE === 3 && S.R === 5 && S.OP_ORDER.length === 4, 'back on V1 the base levers return (3 pauses, squads of 3, 4 operatives)');
  ok(texts.length > 200 && texts.every(t => !NOISE.test(t)), 'no noise text anywhere in the sim: ' + texts.length + ' log lines, blurbs and names read across the variants, none says noise, loud, quiet or runner; no noise lever or state');
  ok(!('NOISE_AT' in S.LEVERS) && S.newRaid(1).noise === undefined && !S.UT.RUNNER, 'the noise meter, the RUNNER unit and its levers are gone');

  // ---- V2: big district ----
  { S.setVariant('V2'); const rv = S.SEGS.filter(g => /^v2_/.test(g.id));
    ok(S.R === 7 && S.NB === 36 && S.BRIDGES.length === 2 && rv.length === 2 && rv.every(g => S.BRIDGES.indexOf(g.id) >= 0) && S.ENTRIES.length === 4 && S.LEVERS.SQUAD_AT.length === 4 && S.OP_ORDER.length === 6, 'V2: 6x6 blocks with a river crossed only at 2 bridges, 4 entries, 4 pauses, 6 operatives');
    const d = S.starterDecks(); ok(S.OP_ORDER.join() === 'GUNNER,SAPPER,HACKER,FIXER,GUNNER2,SAPPER2' && d.GUNNER2.every(id => S.CARDS[id].cls === 'GUNNER') && d.SAPPER2.every(id => S.CARDS[id].cls === 'SAPPER') && d.GUNNER2.join() !== d.GUNNER.join() && d.SAPPER2.join() !== d.SAPPER.join() && S.OPS.GUNNER2.type === 'A' && S.OPS.SAPPER2.type === 'D', 'V2: the second GUNNER and SAPPER have decks of their own (same class, different cards)');
    const t = S.newRaid(2, undefined, { noHacks: true }); S.assign(t, 'GUNNER2', 20); S.assign(t, 'SAPPER', 20 + 1); S.force(t, 'GUNNER2', 'FOLLOWUP'); S.force(t, 'SAPPER', 'VIRUS');
    const zs = S.mine(t, 'GUNNER2'), zo = S.mine(t, 'SAPPER'), shared = zs.filter(x => zo.indexOf(x) >= 0);
    ok(shared.length > 0 && S.overlaps(t).some(o => o.kind === 'KILLBOX' && shared.indexOf(o.seg) >= 0) && S.comboOn(t, 'KILLBOX', shared[0]), 'V2: a combo counts the second GUNNER too (GUNNER2 + SAPPER zones overlap: KILL BOX on ' + shared[0] + ')'); }
  // ---- V3: two fronts ----
  { S.setVariant('V3'); let both = true, sq = 0, onFront = true;
    for (let sd = 1; sd <= 12; sd++) { const s = S.playScript(sd, script(3), undefined, { noHacks: true }), by = {}; s.units.forEach(u => { (by[u.squad] = by[u.squad] || new Set()).add(u.front); if (S.FRONTS[u.front].indexOf(u.entry) < 0) onFront = false; });
      Object.keys(by).forEach(q => { sq++; if (by[q].size !== 2) both = false; }); }
    ok(S.FRONTS.length === 2 && S.ENTRIES.length === 4 && S.OP_ORDER.length === 6 && sq >= 12 && both && onFront, 'V3: two corp entry sides (north and east); every one of the ' + sq + ' squads over 12 deals arrives on both fronts together, each unit at an entry of its own front'); }
  // ---- V4: two caches ----
  { S.setVariant('V4'); let two = 0, sumOk = true, firstOpen = true, deals = 0;
    for (let sd = 1; sd <= 12; sd++) { const s = S.newRaid(sd, undefined, { noHacks: true }); let g = 0, seen = false;
      while (s.phase !== 'done' && g++ < 400) { if (s.phase === 'plan') S.begin(s); S.step(s); if (!seen && Object.keys(s.cacheArr).length === 1) { seen = true; if (s.phase === 'done') firstOpen = false; } }
      deals++; const arr = Object.keys(s.cacheArr).map(k => s.cacheArr[k]); if (s.result.caches === 2) two++;
      if (s.result.lost !== arr.reduce((a, x) => a + x.lost, 0) || arr.some(x => x.lost !== S.evPer() - S.scrubbedAt(s, x.tick) && x.lost !== S.evPer() - Math.min(S.evPer(), Math.floor(x.tick / S.LEVERS.SCRUB_N)))) sumOk = false; }
    ok(S.CACHES.length === 2 && S.evPer() === S.LEVERS.EVIDENCE / 2 && two >= 8 && firstOpen && sumOk, 'V4: two caches with a scrub each (' + S.evPer() + ' evidence apiece); the first arrival at a cache loses only that cache\'s remaining evidence and the raid goes on; both caches fell in ' + two + ' of ' + deals + ' raids with nobody placed; lost = the sum over the caches reached');
    const u = S.newRaid(1, undefined, { noHacks: true }), tg = {}; u.units.forEach(x => { tg[x.tg] = 1; });
    ok(Object.keys(tg).length === 2, 'V4: the corp splits each squad between the two caches (targets ' + Object.keys(tg).join(' and ') + ')'); }
  // ---- V5: long raid ----
  { S.setVariant('V5'); ok(S.LEVERS.SQUAD_AT.length === 6 && S.LEVERS.SQUAD_SIZE === 2 && S.OP_ORDER.length === 6 && S.R === 7 && S.LEVERS.HACKS.length === 6, 'V5: the big district with 6 pauses and squads of 2 (a steady stream)');
    const b = S.briefing(3); ok(b.squads.length === 6 && b.squads.every(q => q.types.length === 2), 'V5: the corp briefing lists 6 squads of 2 unit types'); }
  S.setVariant('V1');

  // ---- the page: variant picker, every variant plays by the handlers, scaled SVG ----
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; let timers = 0;
  const mk = () => ({ innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 });
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: () => {} }, setInterval: () => 1, clearInterval: () => {}, setTimeout: f => { timers++; f(); return 1; }, clearTimeout: () => {}, console, Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'wheels_sim.js'), 'utf8'), ctx);
  let err = null; const run = s => vm.runInContext(s, ctx);
  try {
    vm.runInContext(code, ctx);
    ok(/pickVariant\('V1'\)/.test(els.variants.innerHTML) && NAMES.every(v => els.variants.innerHTML.indexOf("pickVariant('" + v + "')") >= 0) && /class="sel"/.test(els.variants.innerHTML), 'the page has a variant picker: a button for each of V1..V5, the current one marked');
    const pageText = () => Object.keys(els).map(k => els[k].innerHTML + ' ' + els[k].textContent).join(' ');
    const play = v => { run("pickVariant('" + v + "')"); let g = 0; while (run('raid.phase') !== 'done' && g++ < 12) { run("GA.OP_ORDER.forEach(function (o, k) { selOp = o; blockClick((k * 7 + raid.squadNext * 3) % GA.NB); }); skipRun()"); } return run("JSON.stringify(raid.log.map(function (e) { return e.tick + e.text; }))"); };
    NAMES.forEach(v => {
      const l1 = play(v), done = run('raid.phase') === 'done', bd = els.board.innerHTML, NB = run('GA.NB'), n = run('GA.OP_ORDER.length'), l2 = play(v);
      const vb = /viewBox="0 0 (\d+) (\d+)"/.exec(bd), S0 = vb ? +vb[1] : 0;
      ok(done && l1 === l2 && l1.length > 400, v + ' plays to the end by the page handlers, twice with the same log (' + els.banner.textContent.slice(0, 60) + ')');
      ok(new RegExp('blockClick\\(' + (NB - 1) + '\\)').test(bd) && !new RegExp('blockClick\\(' + NB + '\\)').test(bd) && (els.wheels.innerHTML.match(/onmousedown="opClick/g) || []).length === n && /width="100%"/.test(bd) && vb && S0 === 120 + 100 * (run('GA.R') - 1), v + ': the board has ' + NB + ' rooftops and ' + n + ' operative wheels, all mousedown handlers; the SVG scales (width 100%, viewBox ' + S0 + ' wide) to fit a ~800 px pane');
      ok(!NOISE.test(pageText().replace(/<style[\s\S]*?<\/style>/g, '')), v + ': no noise text on the page (scrub bar, briefing, info, log, legend)');
    });
    run("pickVariant('V3')"); const b3 = els.board.innerHTML; ok(/NORTH 1/.test(b3) && /EAST 1/.test(b3) && /both fronts/.test(els.brief.innerHTML), 'V3 page: the board marks the north and east entries and the briefing says both fronts');
    run("pickVariant('V4')"); const b4 = els.board.innerHTML; ok(/SAFEHOUSE/.test(b4) && /SITE/.test(b4) && /SITE: evidence/.test(els.scrub.innerHTML) && /SAFEHOUSE: evidence/.test(els.scrub.innerHTML), 'V4 page: two caches on the board and two scrub bars (SITE and SAFEHOUSE)');
    run("pickVariant('V2')"); ok(/RIVER/.test(els.board.innerHTML) && /GUNNER2/.test(els.wheels.innerHTML) && /SAPPER2/.test(els.wheels.innerHTML), 'V2 page: the river is drawn and the six wheels include the second GUNNER and SAPPER');
    run('tipBlock(30)'); ok(els.zg30 && els.zg30.style.display === 'block' && !/zg36/.test(els.board.innerHTML), 'V2 page: hover outlines work on the larger board (36 zone outlines)');
    run("pickVariant('V1')");
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'variant page handlers ran with no errors');
};
