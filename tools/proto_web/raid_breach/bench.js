#!/usr/bin/env node
// Balance tables: per Heat x layout x bot. Fixed seeds. Usage: node bench.js [--seeds n] [--bots random,greedy,planner,smart] [--heat 25] [--layout square]
const Sim = require('./sim.js');
const Bots = require('./bots.js');
function arg(name, def) { const i = process.argv.indexOf('--' + name); return i >= 0 ? process.argv[i + 1] : def; }
const N = Number(arg('seeds', 30));
const bots = arg('bots', 'random,greedy,planner,smart').split(',');
const heats = arg('heat') ? [Number(arg('heat'))] : [25, 50, 75, 100];
const layouts = arg('layout') ? [arg('layout')] : Sim.layouts.ORDER;

function pad(s, n) { s = String(s); return s + ' '.repeat(Math.max(0, n - s.length)); }
function cell() { return {}; }

const t0 = Date.now();
console.log(pad('heat', 5) + pad('layout', 10) + pad('bot', 8) + pad('held%', 7) + pad('pulls', 7) + pad('fell%', 7) + pad('perches used / total', 22) + 'top-3 share');
const total = {};
for (const heat of heats) for (const layout of layouts) for (const bot of bots) {
  let held = 0, pulls = 0, fell = 0; const usage = {};
  for (let seed = 1; seed <= N; seed++) {
    const S = Sim.newRaid({ heat: heat, layout: layout, seed: seed });
    const rng = Sim.mulberry32(seed * 31 + heat);
    Bots.playRaid(S, bot, rng, usage);
    if (S.result.held) held++;
    if (S.result.fell) fell++;
    pulls += S.result.pulls;
  }
  const B = Sim.board(layout), ks = Object.keys(usage), sum = ks.reduce(function (a, k) { return a + usage[k]; }, 0);
  const top = ks.map(function (k) { return usage[k]; }).sort(function (a, b) { return b - a; }).slice(0, 3).reduce(function (a, b) { return a + b; }, 0);
  console.log(pad(heat, 5) + pad(layout, 10) + pad(bot, 8) + pad((100 * held / N).toFixed(0), 7) + pad((pulls / N).toFixed(2), 7) + pad((100 * fell / N).toFixed(0), 7) +
    pad(ks.length + ' / ' + B.perches.length, 22) + (sum ? (100 * top / sum).toFixed(0) + '%' : '-'));
  const k = heat + ' ' + bot; total[k] = total[k] || { held: 0, n: 0 }; total[k].held += held; total[k].n += N;
}
console.log('--- held % over all layouts');
for (const k of Object.keys(total)) console.log(pad(k, 14) + (100 * total[k].held / total[k].n).toFixed(0) + '%');
console.log('seeds 1..' + N + ', ' + ((Date.now() - t0) / 1000).toFixed(1) + ' s');
