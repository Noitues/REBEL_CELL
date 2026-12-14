// Balance bots for Mock K (Operative Wheels): they position the operatives through the sim's public API (no DOM). Usage: node bal.js [deals=12] [bestTries=4]
// The wheels spin by themselves (seeded), so the only decision a bot makes is where each operative stands at each pause.
// Prints evidence lost per bot (mean / min / max over the deals) and whether the targets are met:
// random loses 6+, smart loses 1-3, the best found reaches 0 in some deals; and the smart bot on starter decks vs a drafted deck (the drafted deck does better).
'use strict';
const S = require('./wheels_sim.js');
const L = S.LEVERS;

function rngOf(n) { let x = (n * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; }
const shuffle = (a, rnd) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
/** Lower is better: evidence lost first, then a later first arrival. */
const cost = s => { const r = S.outcome(s); return r.lost * 1000 - (r.kind === 'none' ? 999 : r.tick); };

function bestRoof(s, op) {
  const cur = s.ops[op]; let best = cost(s), pick = cur;
  for (let b = 0; b < 16; b++) { if (b === cur) continue; const c = S.clone(s); if (S.assign(c, op, b) !== '') continue; const v = cost(c); if (v < best) { best = v; pick = b; } }
  if (pick !== cur) { S.assign(s, op, pick); return true; } return false;
}
/** Put each operative on a busy rooftop: blocks ranked by how many corp routes (every entry, every unit type) run along their streets. */
function seedRoofs(s, rnd) {
  const cover = []; for (let b = 0; b < 16; b++) cover[b] = 0;
  S.ENTRIES.forEach(e => S.SQUAD_TYPES.forEach(t => { const p = S.routeOf(s, e, t); for (let i = 0; i + 1 < p.length; i++) { const sg = S.segBetween(p[i], p[i + 1]); S.SEGBLOCKS[sg].forEach(b => cover[b]++); } }));
  const rank = cover.map((v, b) => ({ b, v: v + (rnd ? rnd() * 2 : 0) })).sort((x, y) => y.v - x.v || x.b - y.b).map(x => x.b);
  S.OP_ORDER.forEach(op => { if (s.ops[op] === null) for (let k = 0; k < rank.length; k++) if (S.assign(s, op, rank[k]) === '') break; });
}
function sweeps(s, rnd, n) { let any = false; for (let k = 0; k < n; k++) { let ch = false; (rnd ? shuffle(S.OP_ORDER, rnd) : S.OP_ORDER).forEach(op => { if (bestRoof(s, op)) ch = true; }); if (!ch) break; any = true; } return any; }

/** The respin token: spend it on a dead or common wedge (never on a LOCKed or FROZEN wheel: the sim refuses). */
function spendTokens(s) { S.OP_ORDER.forEach(op => { const w = s.landed[op]; if (w && (w.glitch || w.str <= RESPIN_BELOW) && !S.canRespin(s, op)) S.respin(s, op); }); }
const RESPIN_BELOW = 1;
const BOTS = {
  random(s, rnd) { const blocks = shuffle(Array.from({ length: 16 }, (_, i) => i), rnd); S.OP_ORDER.forEach((op, i) => S.assign(s, op, blocks[i])); },
  greedy(s) { seedRoofs(s); },                                  // the busiest rooftops, nothing smarter
  smart(s) { spendTokens(s); seedRoofs(s); sweeps(s, null, 3); },               // busy rooftops, then each operative tries every rooftop until nothing improves
  variant(s, rnd) { spendTokens(s); seedRoofs(s, rnd); sweeps(s, rnd, 3); }     // randomized start and order: the "best found" family
};
function playBot(name, seed, variant, decks) {
  const s = S.newRaid(seed, decks), rnd = rngOf(seed * 7 + (variant || 0) * 131 + 1);
  while (s.phase !== 'done') { BOTS[name](s, rnd); S.resume(s); }
  return s.result;
}
/** The best result found for a deal: the smart bot plus randomized variants. */
function best(seed, tries, decks) { let r = playBot('smart', seed, 0, decks); for (let v = 1; v <= tries; v++) { const x = playBot('variant', seed, v, decks); if (x.lost * 1000 - x.tick < r.lost * 1000 - r.tick) r = x; } return r; }

/** A draft bot: the player's two actions, chosen by trying every legal one on a few training deals with the greedy bot (never the deal it is scored on). */
function draftDecks(trainSeeds, round) {
  const decks = S.starterDecks(), score = d => trainSeeds.reduce((a, sd) => a + playBot('greedy', sd, 0, d).lost, 0);
  const dr = S.newDraft(trainSeeds[0], round || 0);
  while (dr.actions > 0) {
    let bestD = null, bestV = score(decks);
    S.OP_ORDER.forEach(op => { dr.offers[op].forEach(id => { const d = JSON.parse(JSON.stringify(decks)); d[op].push(id); const v = score(d); if (v < bestV) { bestV = v; bestD = { kind: 'take', op, id }; } });
      decks[op].forEach((id, i) => { if (decks[op].length <= L.DECK_MIN) return; const d = JSON.parse(JSON.stringify(decks)); d[op].splice(i, 1); const v = score(d); if (v < bestV) { bestV = v; bestD = { kind: 'rm', op, i }; } }); });
    if (!bestD) break;
    if (bestD.kind === 'take') S.draftTake(dr, decks, bestD.op, bestD.id); else S.draftRemove(dr, decks, bestD.op, bestD.i);
  }
  return decks;
}

/** The draft the player makes for one deal: DRAFT_ROUNDS rounds of 'take 1 of the 3 offered cards' (the deal's real offers), each action picked by trial raids with the greedy bot on the given training deals.
 *  A player who read the briefing trains on deals with the SAME dominant corp type as this deal's briefing; a blind player trains on deals of mixed types. Never the deal it is scored on. */
const DRAFT_ROUNDS = 2, TRAIN_N = 4;
function draftTrained(seed, trainSeeds) {
  const decks = S.starterDecks(), score = d => trainSeeds.reduce((a, sd) => a + playBot('greedy', sd, 0, d).lost, 0);
  for (let round = 0; round < DRAFT_ROUNDS; round++) {
    const dr = S.newDraft(seed, round);
    while (dr.actions > 0) {
      let pick = null, bv = score(decks);
      S.OP_ORDER.forEach(op => dr.offers[op].forEach(id => { const d = JSON.parse(JSON.stringify(decks)); d[op].push(id); const v = score(d); if (v < bv) { bv = v; pick = { op, id }; } }));
      if (!pick) break; S.draftTake(dr, decks, pick.op, pick.id);
    }
  }
  return decks;
}
function briefTable(N) {
  const pool = []; for (let i = 100; i < 200; i++) pool.push(i);
  const mixed = pool.slice(0, TRAIN_N), same = sd => pool.filter(x => S.dominant(x) === S.dominant(sd)).slice(0, TRAIN_N), seeds = [];
  for (let i = 1; i <= N; i++) seeds.push(i);
  return { blind: stats(seeds.map(sd => playBot('smart', sd, 0, draftTrained(sd, mixed)))), briefed: stats(seeds.map(sd => playBot('smart', sd, 0, draftTrained(sd, same(sd))))) };
}
function stats(rs) { const c = rs.map(r => r.lost), m = c.reduce((a, b) => a + b, 0) / c.length; return { mean: m, min: Math.min(...c), max: Math.max(...c), zeros: c.filter(x => x === 0).length }; }
function table(N, tries) {
  const seeds = []; for (let i = 1; i <= N; i++) seeds.push(i);
  return { random: stats(seeds.map(sd => playBot('random', sd))), greedy: stats(seeds.map(sd => playBot('greedy', sd))), smart: stats(seeds.map(sd => playBot('smart', sd))), best: stats(seeds.map(sd => best(sd, tries))) };
}
/** The smart bot on starter decks vs a drafted deck, on deals the draft bot never trained on. */
function deckTable(N, trainN) {
  const train = []; for (let i = 0; i < trainN; i++) train.push(100 + i);
  const decks = draftDecks(train, 0), seeds = []; for (let i = 1; i <= N; i++) seeds.push(i);
  return { decks, starter: stats(seeds.map(sd => playBot('smart', sd))), drafted: stats(seeds.map(sd => playBot('smart', sd, 0, decks))) };
}
function report(N, tries) {
  const t = table(N, tries), f = x => x.toFixed(2), d = deckTable(N, 4);
  console.log('Operative Wheels balance over ' + N + ' deals (evidence lost of ' + L.EVIDENCE + '). Levers: SCRUB_N ' + L.SCRUB_N + ', NOISE_AT ' + L.NOISE_AT.join('/') + ', PIN ' + L.PIN.slice(1).join('/') + ', BLAST ' + L.BLAST_TICKS.slice(1).join('/') + '; best = smart + ' + tries + ' randomized variants.');
  console.log('bot     mean   min  max  zero-loss deals');
  Object.keys(t).forEach(k => console.log(k.padEnd(7) + ' ' + f(t[k].mean).padStart(5) + ' ' + String(t[k].min).padStart(4) + ' ' + String(t[k].max).padStart(4) + ' ' + String(t[k].zeros).padStart(6)));
  console.log('smart bot, starter decks: mean ' + f(d.starter.mean) + ' (min ' + d.starter.min + ', max ' + d.starter.max + ', zero ' + d.starter.zeros + ')');
  console.log('smart bot, drafted decks: mean ' + f(d.drafted.mean) + ' (min ' + d.drafted.min + ', max ' + d.drafted.max + ', zero ' + d.drafted.zeros + ')  deck sizes ' + S.OP_ORDER.map(o => o + ' ' + d.decks[o].length).join(', ') + '; drafted: ' + S.OP_ORDER.map(o => o + ' [' + d.decks[o].join(' ') + ']').join(' '));
  const bt = briefTable(N), okF = bt.briefed.mean < bt.blind.mean;
  console.log('smart bot, deck drafted blind (trained on mixed types): mean ' + f(bt.blind.mean) + '; drafted for the briefing (trained on deals of the briefed type): mean ' + f(bt.briefed.mean));
  const okR = t.random.mean >= 6, okS = t.smart.mean >= 1 && t.smart.mean <= 3, okB = t.best.min === 0, okD = d.drafted.mean < d.starter.mean;
  console.log('targets: random loses 6+ ' + (okR ? 'MET' : 'MISSED') + ' (' + f(t.random.mean) + '), smart loses 1-3 ' + (okS ? 'MET' : 'MISSED') + ' (' + f(t.smart.mean) + '), best found reaches 0 in some deals ' + (okB ? 'MET' : 'MISSED') + ' (' + t.best.zeros + ' of ' + N + '), drafted beats starter ' + (okD ? 'MET' : 'MISSED') + ' (' + f(d.drafted.mean) + ' vs ' + f(d.starter.mean) + '), deck drafted for the briefing beats one drafted blind ' + (okF ? 'MET' : 'MISSED') + ' (' + f(bt.briefed.mean) + ' vs ' + f(bt.blind.mean) + ')');
  return okR && okS && okB && okD && okF;
}
module.exports = { draftTrained, briefTable, BOTS, playBot, best, table, deckTable, draftDecks, report, cost };
if (require.main === module) { const ok = report(+process.argv[2] || 12, +process.argv[3] || 4); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1); }
