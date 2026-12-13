#!/usr/bin/env node
// Breach raid: CLI for playtesters. Game moves only.
//   node play.js new <state.json> --heat 25|50|75|100 --layout square|L|alley|overpass [--seed n] [--credits n] [--hq n]
//   node play.js show <state.json>      board, crew, kits, next wave, HQ, pulls
//   node play.js moves <state.json> [word]   every legal move, numbered (optional filter word, e.g. perch, stack, bonus)
//   node play.js do <state.json> <move number | move text>
//   node play.js stats                  every unit / class / status stat
//   node play.js roads --heat 50 --layout L --seed 2   DEV: the roads each of the 3 waves will use (the player only sees the next wave)
const fs = require('fs');
const path = require('path');
const Sim = require('./sim.js');
const LV = Sim.LEVERS;

function arg(args, name, def) { const i = args.indexOf('--' + name); return i >= 0 ? args[i + 1] : def; }
function load(f) { return JSON.parse(fs.readFileSync(f, 'utf8')); }
function save(f, S) { fs.writeFileSync(f, JSON.stringify(S)); }
function cellText(c) { return c ? c[0] + ',' + c[1] : '-'; }

function stackLine(S, s) {
  const p = Object.keys(s.pieces).filter(function (t) { return s.pieces[t]; }).map(function (t) { return t + 'x' + s.pieces[t]; }).join(' ');
  return s.id + ' [' + (p || 'empty') + '] at ' + cellText(s.cell) + '  HP ' + s.hp + '/' + s.maxHp + (s.out ? '  BROKEN (returns at the next wave break with ' + LV.brokenReturnPct + '% HP)' : '');
}

function show(S) {
  const out = [];
  out.push('BREACH  heat ' + S.heat + '  layout ' + S.layout + '  seed ' + S.seed);
  out.push('HQ integrity ' + S.hq + '/' + LV.hqMax + '   pulls ' + S.pulls + '/' + LV.pullsToFall + ' (site falls at ' + LV.pullsToFall + ')   credits ' + S.credits);
  if (S.phase === 'over') {
    const r = S.result;
    out.push('RAID OVER: ' + (r.lost ? 'HQ at 0, CAMPAIGN LOST' : r.fell ? 'SITE FELL' : r.held ? 'HELD, no pulls' : 'HELD with ' + r.pulls + ' pull(s)'));
  } else out.push('Phase: plan for wave ' + (S.wave + 1) + ' of ' + LV.waves + (S.wave === 0 ? ' (briefing: bonuses, talents, kit splits still open)' : ' (re-place: damage stays)'));
  out.push('');
  out.push(Sim.renderBoard(S));
  out.push('Legend: > < ^ v corp route arrows (next wave)   I intel spot   E entry   = overpass (V/Z arrows)   : alley (u/n arrows)');
  out.push('  # central roof  o facing roof  + * perch (any roof beside a road/alley/overpass; a stack may stand on ANY road or alley cell)  1-4 defender on its perch  B bot perch');
  out.push('  a b c d lowercase = stack A of defender 1..4, UPPERCASE = stack B   x broken stack   @ Burning Car  % roadblock  ~ slow zone (funnel tools: tool roadblock|car|slow x,y  and  tool off x,y)');
  out.push('');
  out.push('CREW (defenders; the sit-out is the operative who just ran):');
  for (const o of S.crew) {
    const pend = Sim.pendingTalents(o);
    out.push(' ' + o.id + '  ' + o.cls + ' L' + o.lv + '  perch ' + cellText(o.perch) + '  reach ' + Sim.opReach(o) + '  talents: ' + (o.talents.join(', ') || 'none') + (pend > 0 ? '  (' + pend + ' talent pick open)' : ''));
    for (const s of S.stacks) if (s.op === o.id) out.push('     ' + stackLine(S, s));
  }
  if (S.sit) out.push(' sit-out ' + S.sit.cls + ' L' + S.sit.lv + ': help, every stack with a ' + Sim.CLASSES[S.sit.cls].main + ' piece gets +' + LV.helpBonus + ' ' + Sim.CLASSES[S.sit.cls].main);
  const b = S.bought;
  out.push(' one-raid bonuses: bot ' + (b.bot ? 'bought' : 'no') + ', boost ' + (b.boost ? '+' + LV.boostAmount + ' ' + b.boost : 'no') + ', car ' + (b.car ? 'bought' : 'no') + ', roadblock ' + (b.roadblock ? 'bought' : 'no') + ', slow ' + (b.slow ? 'bought' : 'no'));
  const stock = Sim.toolStock(S); out.push(' funnel tools (stock: roadblock ' + stock.roadblock + ', car ' + stock.car + ', slow ' + stock.slow + '): ' + (S.tools.map(function (t) { return t.kind + ' at ' + cellText(t.cell); }).join(', ') || 'none placed'));
  if (S.closed) out.push(' BOSS: a road is closed (' + S.closed.map(cellText).join(' ') + '), routes are redrawn');
  if (S.shifted) out.push(' BOSS: intel spots moved, routes end at the new spots');
  if (S.phase !== 'over') {
    out.push('');
    out.push('NEXT WAVE ' + (S.wave + 1) + ' (exact):');
    for (const u of Sim.wavePlan(S, S.wave)) {
      const U = Sim.UNITS[u.kind];
      out.push(' ' + u.id + ' ' + u.kind + ' ' + U.name + ' HP ' + u.hp + '  road ' + u.road + '  enters tick ' + u.spawn + '  route ' + u.path.length + ' cells: ' + u.path.map(cellText).join(' '));
    }
    for (let w = S.wave + 1; w < LV.waves; w++) out.push('LATER wave ' + (w + 1) + ': about ' + Sim.waveCount(S, w) + ' units (routes and mix shown when it is next)');
  }
  return out.join('\n');
}

function stats() {
  const out = ['UNITS (HP shown before the Heat multiplier x' + JSON.stringify(LV.heatMult) + ')'];
  for (const k of Object.keys(Sim.UNITS)) {
    const u = Sim.UNITS[k];
    out.push(' ' + k + ' ' + u.name + ': types ' + u.types.join('+') + ', HP ' + u.hp + ', damage ' + u.dmg + ', armor ' + u.armor + ', moves every ' + u.moveEvery + ' tick(s), ' + u.cls + (u.cls === 'big' ? ' (no alleys)' : u.cls === 'boss' ? ' (ignores the alley rule)' : ' (alleys ok)'));
  }
  out.push('STACK: HP ' + LV.stackBaseHp + ' + ' + LV.stackHpPerPiece + ' per piece. Piece value 1 each, summed per type.');
  out.push(' ATTACK: value hits per tick, each ' + LV.attackDmg + ' damage, on the unit nearest its intel spot within 1 cell (armor: each hit -armor, min 1)');
  out.push(' DEFEND: wall ' + LV.wallPerDefend + ' per value on its cell, +' + LV.wallRegen + '/tick; units must break it; no DEFEND = no block; walls refill each wave');
  out.push(' HEAL: ' + LV.healPerValue + ' HP per value per tick to the most damaged own stack within 1');
  out.push(' STATUS: every ' + LV.statusInterval + ' ticks, JAM on a unit within 1 (HACKER talents change the status)');
  out.push('CLASSES (buff on stacks within 2 cells of the roof (buffRange); stacks reach 2 cells (stackRange); level 1 kit; level 3 adds a piece and a second stack; level 5 values x' + LV.level5Mult + ' rounded up):');
  for (const c of Object.keys(Sim.CLASSES)) out.push(' ' + c + ' main ' + Sim.CLASSES[c].main + ', kit ' + JSON.stringify(Sim.CLASSES[c].kit) + ' +1 ' + Sim.CLASSES[c].l3 + ', talents ' + Sim.CLASSES[c].talents.join(' / '));
  out.push(' GUNNER: ATTACK +1; talents reach+1 / ATTACK applies MARK 1.  SAPPER: DEFEND gets THORNS 1; wall +3 / THORNS +1.');
  out.push(' FIXER: HEAL +1 and heals walls; HEAL also removes JAM / HEAL +1.  HACKER: STATUS every ' + LV.hackerInterval + ' ticks; level-2 talent VIRUS or TOXIN instead of JAM, level-4 talent EXPOSED or WEAKENED applied on top.');
  out.push('CORP STATUS SOURCES: Jammer JAM (HAYWIRE from Heat ' + LV.jammerHaywireHeat + '); Shield also puts CORRODE on the wall it hits from Heat ' + LV.shieldCorrodeHeat + '; Boss CORRODE. Each wave draws ' + JSON.stringify(LV.roadsPerWave) + ' road(s) (Heat: roads) from the layout.');
  out.push('STATUSES: JAM skip next action. MARK next hit +n. EXPOSED +n on every damage. WEAKENED -n damage dealt. VIRUS n damage each tick, no healing. TOXIN next heal becomes damage. CORRODE DEFEND cannot rebuild. HAYWIRE hits the nearest thing, either side. THORNS attackers take damage.');
  out.push('Order each tick: status ticks, units enter (1 per tick per entry), our stacks act, corp acts, corp moves (a wall in the next cell is attacked instead), a unit on its intel spot pulls intel and leaves.');
  return out.join('\n');
}

function summary(r, S) {
  const lines = [];
  const key = r.log.filter(function (l) { return /destroyed|BROKEN|PULLS|timeout|jammed|enters/.test(l) && !/jammed, skips/.test(l); });
  lines.push('WAVE ' + S.wave + ' played, ' + r.ticks + ' ticks, ' + r.log.length + ' events. Key events:');
  const shown = key.slice(0, 40);
  for (const l of shown) lines.push('  ' + l);
  if (key.length > shown.length) lines.push('  ... ' + (key.length - shown.length) + ' more');
  lines.push('RESULT of wave: pulls this wave ' + r.pulls + ', total pulls ' + S.pulls + ', HQ ' + S.hq);
  if (S.phase === 'over') lines.push('RAID RESULT: ' + (S.result.lost ? 'CAMPAIGN LOST (HQ 0)' : S.result.fell ? 'SITE FELL' : S.result.held ? 'HELD (0 pulls)' : 'HELD with ' + S.result.pulls + ' pull(s)') + '   log hash ' + S.hash);
  return lines.join('\n');
}

function main(argv) {
  const cmd = argv[0], f = argv[1];
  if (cmd === 'stats') { console.log(stats()); return 0; }
  if (cmd === 'roads') {
    const S = Sim.newRaid({ heat: Number(arg(argv, 'heat', 50)), layout: arg(argv, 'layout', 'L'), seed: Number(arg(argv, 'seed', 1)) });
    console.log('heat ' + S.heat + ' layout ' + S.layout + ' seed ' + S.seed + ': roads per wave');
    for (let w = 0; w < LV.waves; w++) {
      const seen = {};
      console.log(' wave ' + (w + 1) + ': roads ' + S.roads[w].map(function (r) { return r.id; }).join(' + '));
      for (const u of Sim.wavePlan(S, w)) { const k = u.road + u.cls; if (seen[k]) continue; seen[k] = 1; const e = u.path[0], t = u.path[u.path.length - 1]; console.log('    road ' + u.road + ' (' + u.cls + '): enters ' + cellText(e) + ' -> intel ' + cellText(t) + ', ' + u.path.length + ' cells'); }
    }
    return 0;
  }
  if (!cmd || !f) { console.log(fs.readFileSync(__filename, 'utf8').split('\n').slice(1, 8).join('\n')); return 1; }
  if (cmd === 'new') {
    const heat = Number(arg(argv, 'heat')), layout = arg(argv, 'layout');
    if (!Sim.HEATS[heat] || !Sim.layouts.LAYOUTS[layout]) { console.log('need --heat 25|50|75|100 and --layout ' + Sim.layouts.ORDER.join('|')); return 1; }
    const S = Sim.newRaid({ heat: heat, layout: layout, seed: Number(arg(argv, 'seed', 1)), credits: arg(argv, 'credits') == null ? undefined : Number(arg(argv, 'credits')),
      hq: arg(argv, 'hq') == null ? undefined : Number(arg(argv, 'hq')) });
    save(f, S); console.log(show(S)); return 0;
  }
  const S = load(f);
  if (cmd === 'show') { console.log(show(S)); return 0; }
  if (cmd === 'moves') {
    const word = argv[2], M = Sim.legalMoves(S);
    M.forEach(function (m, i) { if (!word || m.text.indexOf(word) >= 0) console.log((i + 1) + '  ' + m.text); });
    return 0;
  }
  if (cmd === 'do') {
    const mv = argv.slice(2).join(' ');
    const r = Sim.applyMove(S, mv);
    if (!r.ok) { console.log(r.error); return 1; }
    save(f, S);
    if (r.sent) console.log(summary(r, S)); else console.log('ok: ' + mv);
    return 0;
  }
  console.log('unknown command ' + cmd); return 1;
}
process.exitCode = main(process.argv.slice(2));
