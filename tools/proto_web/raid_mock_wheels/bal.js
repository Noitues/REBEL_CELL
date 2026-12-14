// Balance bots for Mock K (Operative Wheels): they position the operatives through the sim's public API (no DOM). Usage: node bal.js [deals=12] [bestTries=4] [--variant V1..V5] [--brief] [--json]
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

/** The rooftops a bot tries: all blocks on small maps, the busiest CAND_MAX on big ones (keeps a tuning batch bounded). */
const CAND_MAX = 14; let candCache = null;
function cands(s) { if (S.NB <= CAND_MAX) return Array.from({ length: S.NB }, (_, i) => i); if (candCache && candCache.v === S.VARIANT && candCache.n === S.SEGS.length) return candCache.l; const cover = []; for (let b = 0; b < S.NB; b++) cover[b] = 0; S.CACHES.forEach(c => S.ENTRIES.forEach(e => S.SQUAD_TYPES.forEach(t => { const p = S.routeOf(s, e, t, c); for (let i = 0; i + 1 < p.length; i++) S.SEGBLOCKS[S.segBetween(p[i], p[i + 1])].forEach(b => cover[b]++); }))); const l = cover.map((v, b) => ({ b, v })).sort((x, y) => y.v - x.v || x.b - y.b).slice(0, CAND_MAX).map(x => x.b); candCache = { v: S.VARIANT, n: S.SEGS.length, l }; return l; }
function bestRoof(s, op) {
  const cur = s.ops[op]; let best = cost(s), pick = cur;
  for (let b = 0; b < S.NB; b++) { if (b === cur || !cands(s).includes(b)) continue; const c = S.clone(s); if (S.assign(c, op, b) !== '') continue; const v = cost(c); if (v < best) { best = v; pick = b; } }
  if (pick !== cur) { S.assign(s, op, pick); return true; } return false;
}
/** Put each operative on a busy rooftop: blocks ranked by how many corp routes (every entry, every unit type) run along their streets. */
function seedRoofs(s, rnd) {
  const cover = []; for (let b = 0; b < S.NB; b++) cover[b] = 0;
  S.CACHES.forEach(c => S.ENTRIES.forEach(e => S.SQUAD_TYPES.forEach(t => { const p = S.routeOf(s, e, t, c); for (let i = 0; i + 1 < p.length; i++) { const sg = S.segBetween(p[i], p[i + 1]); S.SEGBLOCKS[sg].forEach(b => cover[b]++); } })));
  const rank = cover.map((v, b) => ({ b, v: v + (rnd ? rnd() * 2 : 0) })).sort((x, y) => y.v - x.v || x.b - y.b).map(x => x.b);
  S.OP_ORDER.forEach(op => { if (s.ops[op] === null) for (let k = 0; k < rank.length; k++) if (S.assign(s, op, rank[k]) === '') break; });
}
function sweeps(s, rnd, n) { let any = false; for (let k = 0; k < n; k++) { let ch = false; (rnd ? shuffle(S.OP_ORDER, rnd) : S.OP_ORDER).forEach(op => { if (bestRoof(s, op)) ch = true; }); if (!ch) break; any = true; } return any; }

/** The respin token: spend it on a dead or common wedge (never on a LOCKed or FROZEN wheel: the sim refuses). */
function spendTokens(s) { S.OP_ORDER.forEach(op => { const w = s.landed[op]; if (w && (w.glitch || w.str <= RESPIN_BELOW) && !S.canRespin(s, op)) S.respin(s, op); }); }
const RESPIN_BELOW = 1;
const BOTS = {
  random(s, rnd) { const blocks = shuffle(Array.from({ length: S.NB }, (_, i) => i), rnd); S.OP_ORDER.forEach((op, i) => S.assign(s, op, blocks[i])); },
  greedy(s) { seedRoofs(s); },                                  // the busiest rooftops, nothing smarter
  smart(s) { spendTokens(s); seedRoofs(s); sweeps(s, null, 3); },               // busy rooftops, then each operative tries every rooftop until nothing improves
  variant(s, rnd) { spendTokens(s); seedRoofs(s, rnd); sweeps(s, rnd, 3); }     // randomized start and order: the "best found" family
};
function playBot(name, seed, variant, decks, opts) {
  const s = S.newRaid(seed, decks, opts), rnd = rngOf(seed * 7 + (variant || 0) * 131 + 1), layout = [];
  while (s.phase !== 'done') { BOTS[name](s, rnd); layout.push(S.OP_ORDER.map(o => s.ops[o]).join('.')); S.resume(s); }
  return Object.assign({}, s.result, { layout: layout.join('|'), combos: Object.keys(s.comboFired).reduce((a, k) => a + s.comboFired[k], 0), hacks: s.hackLog.filter(h => !h.blocked).length });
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
/** The per-variant metrics of docs/design/raid_breach/MOCKS.md round 4 (all over N deals, evidence lost of L.EVIDENCE). */
function metrics(N, tries, withBrief) {
  const seeds = []; for (let i = 1; i <= N; i++) seeds.push(i);
  const rnd = playBotsAll('random', seeds), grd = playBotsAll('greedy', seeds), smt = playBotsAll('smart', seeds), mean = rs => rs.reduce((a, r) => a + r.lost, 0) / rs.length;
  let zeros = 0, layouts = 0, bestSum = 0;
  seeds.forEach(sd => { const all = [smt[sd - 1]]; for (let v = 1; v <= tries; v++) all.push(playBot('variant', sd, v)); const bl = Math.min(...all.map(r => r.lost)); const win = all.filter(r => r.lost === bl); bestSum += bl; if (bl === 0) zeros++; layouts += new Set(win.map(r => r.layout)).size; });
  const nh = seeds.map(sd => playBot('smart', sd, 0, undefined, { noHacks: true })), hackLoss = mean(smt) - mean(nh);
  const m = { random: mean(rnd), greedy: mean(grd), smart: mean(smt), best: bestSum / N, zeros, gap: mean(rnd) - mean(smt), layouts: layouts / N, combos: smt.reduce((a, r) => a + r.combos, 0) / N, hackLoss, hacksPerRaid: smt.reduce((a, r) => a + r.hacks, 0) / N, mid: smt.map(r => r.lost).join(',') };
  if (withBrief) { const bt = briefTable(N); m.briefGain = bt.blind.mean - bt.briefed.mean; m.blind = bt.blind.mean; m.briefed = bt.briefed.mean; }
  return m;
}
function playBotsAll(name, seeds) { return seeds.map(sd => playBot(name, sd, 0)); }
/** Targets of round 4: random 6+, smart 1-3, best 0 in some deals, gap (random - smart) at least V1's gap. */
function targets(m, v1gap) { return { random: m.random >= 6, smart: m.smart >= 1 && m.smart <= 3, zero: m.zeros > 0, gap: m.gap >= (v1gap === undefined ? 0 : v1gap) }; }
function report(N, tries, withBrief) {
  const f = x => x.toFixed(2), m = metrics(N, tries, withBrief), tg = targets(m), ok = tg.random && tg.smart && tg.zero;
  console.log('Operative Wheels ' + S.VARIANT + ' (' + S.VARIANTS[S.VARIANT].name + ') over ' + N + ' deals, evidence lost of ' + L.EVIDENCE + '; best = smart + ' + tries + ' randomized variants.');
  console.log('random ' + f(m.random) + ', greedy ' + f(m.greedy) + ', smart ' + f(m.smart) + ' (per deal ' + m.mid + '), best ' + f(m.best) + ', zero-loss deals ' + m.zeros + '/' + N + ', gap random-smart ' + f(m.gap) + ', distinct winning layouts per deal ' + f(m.layouts) + ', combos per raid ' + f(m.combos) + ', extra loss per hack ' + f(m.hacksPerRaid ? m.hackLoss / m.hacksPerRaid : 0) + ' (' + f(m.hackLoss) + ' per raid)' + (withBrief ? ', briefing gain ' + f(m.briefGain) + ' (' + f(m.briefed) + ' vs ' + f(m.blind) + ')' : ''));
  console.log('targets: random 6+ ' + (tg.random ? 'MET' : 'MISSED') + ', smart 1-3 ' + (tg.smart ? 'MET' : 'MISSED') + ', best 0 in some deals ' + (tg.zero ? 'MET' : 'MISSED'));
  if (process.argv.includes('--json')) console.log('JSON ' + JSON.stringify({ variant: S.VARIANT, N, tries, m, tg }));
  return ok;
}
module.exports = { draftTrained, briefTable, BOTS, playBot, best, table, deckTable, draftDecks, report, cost, metrics, targets };
if (require.main === module) {
  const a = process.argv.slice(2), vi = a.indexOf('--variant'), v = vi >= 0 ? a[vi + 1] : 'V1'; S.setVariant(v);
  const pos = a.filter((x, i) => !x.startsWith('--') && !(vi >= 0 && i === vi + 1));
  const ok = report(+pos[0] || 12, +pos[1] || 4, a.includes('--brief')); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1);
}
