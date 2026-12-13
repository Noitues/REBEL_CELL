// Node check for Mock A. Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./lineups_sim.js');
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }

// 1. counter cycle: DEFEND > ATTACK > HEAL > STATUS > DEFEND
ok(S.mult('D', 'A') === 2 && S.mult('A', 'H') === 2 && S.mult('H', 'S') === 2 && S.mult('S', 'D') === 2, 'counter x2 along the cycle');
ok(S.mult('A', 'D') === 0.5 && S.mult('H', 'A') === 0.5 && S.mult('S', 'H') === 0.5 && S.mult('D', 'S') === 0.5, 'counter x0.5 against the cycle');
ok(S.mult('A', 'A') === 1 && S.mult('D', 'H') === 1, 'neutral pairs x1');

// 2. fixed scripted raids (inputs fixed, no RNG)
const GOOD = [ // thoughtful: counters on every road, found by exhaustive search (final intel 4/6 after the ease pass)
  [['SAPPER'], ['HACKER'], ['GUNNER', 'FIXER']],
  [['GUNNER', 'SAPPER'], ['FIXER'], []],
  [['SAPPER'], ['GUNNER', 'HACKER'], ['FIXER']]];
const CARELESS = [0, 1, 2].map(() => [['GUNNER', 'SAPPER', 'FIXER', 'HACKER'], [], []]); // stack one road, leave two open
function runRaid(plan) {
  const raid = S.newRaid(), out = [];
  for (let w = 0; w < plan.length && !raid.over; w++) {
    const avail = Object.keys(S.OPS).filter(i => raid.resting.indexOf(i) < 0);
    const lines = plan[w].map(l => l.filter(id => avail.indexOf(id) >= 0));
    out.push(S.playWave(raid, lines));
  }
  return { raid, out };
}
function digest(r) { return JSON.stringify([r.raid.hq, r.raid.won, r.raid.history, r.out.map(o => o.roads.map(x => x.events.map(e => e.text)))]); }
const g1 = runRaid(GOOD), g2 = runRaid(GOOD), c1 = runRaid(CARELESS), c2 = runRaid(CARELESS);
ok(digest(g1) === digest(g2), 'good raid is deterministic (same result twice)');
ok(digest(c1) === digest(c2), 'careless raid is deterministic (same result twice)');
ok(g1.raid.over && g1.raid.won && g1.raid.hq > 0, 'thoughtful assignment holds the site (intel ' + g1.raid.hq + '/' + S.HQ_START + ')');
ok(c1.raid.over && !c1.raid.won, 'careless assignment loses the site (intel ' + c1.raid.hq + ')');

// 3. every hit is explained; counter shown
const texts = g1.out.flatMap(o => o.roads.flatMap(r => r.events.map(e => e.text)));
ok(texts.some(t => /x2 \(/.test(t)) && texts.some(t => /x0\.5 \(/.test(t)), 'log shows x2 and x0.5 counters');
ok(texts.some(t => /\+2 marked/.test(t)), 'log shows GUNNER +2 on a marked unit (HACKER synergy)');
ok(g1.out.every(o => o.roads.every(r => r.events.filter(e => e.kind === 'hit').every(e => / = \d+$/.test(e.text) || /: \d+$/.test(e.text)))), 'every hit line ends in its number');

// 4. knocked-out operatives rest next wave and cannot be assigned
let rest = null;
{ const raid = S.newRaid(); S.playWave(raid, [['HACKER'], [], []]); rest = raid.resting.slice();
  let threw = false; if (rest.length) { try { S.playWave(raid, [rest, [], []]); } catch (e) { threw = true; } }
  ok(rest.length === 0 || threw, 'resting operatives are rejected (' + (rest.join(',') || 'none KO') + ')'); }

// 5. thoughtful vs random: win rate of a seeded random assigner is low
let wins = 0, N = 2000, seed = 7;
function rnd() { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff; }
for (let t = 0; t < N; t++) {
  const rd = S.newRaid();
  while (!rd.over) {
    const av = Object.keys(S.OPS).filter(i => rd.resting.indexOf(i) < 0), lines = [[], [], []];
    av.sort(() => rnd() - 0.5).forEach(i => lines[Math.floor(rnd() * 3)].push(i));
    S.playWave(rd, lines);
  }
  if (rd.won) wins++;
}
console.log('info random assignment win rate: ' + (100 * wins / N).toFixed(1) + '%');
ok(wins / N < 0.25, 'random assignment usually loses (<25%; designer: raids were too hard, so thought should win comfortably)');

// 6. the page script parses and refers to real files
const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8');
const m = html.match(/<script>([\s\S]*)<\/script>/);
let parsed = true; try { new vm.Script(m[1]); } catch (e) { parsed = false; console.log(e.message); }
ok(parsed && html.includes('src="lineups_sim.js"'), 'index.html script parses and loads lineups_sim.js');

if (process.argv.includes('--log')) {
  function dump(title, r) {
    console.log('\n=== ' + title + ' ===');
    r.out.forEach((o, w) => { console.log('-- wave ' + (w + 1) + ' --');
      o.roads.forEach(rd => rd.events.forEach(e => { if (e.kind !== 'round') console.log((e.kind === 'start' || e.kind === 'recap' ? '' : '   ') + e.text); }));
      console.log('   intel now ' + r.raid.history[w].hq + '/' + S.HQ_START); });
    console.log('RESULT: ' + (r.raid.won ? 'SITE HELD' : 'SITE FALLS') + ', intel ' + r.raid.hq);
  }
  dump('GOOD (counters on every road)', g1);
  dump('CARELESS (everyone on North Rd)', c1);
}
console.log(fails ? '\nCHECK FAILED (' + fails + ')' : '\nCHECK OK');
process.exit(fails ? 1 : 0);
