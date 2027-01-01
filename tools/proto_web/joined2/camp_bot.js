// The bot of the joined campaign: everything between the raids and the streets. It gives out levels, picks talents and stickers, chooses netruns by tier and Heat, repairs and recruits, and decides when to try the corp HQ. It goes by what a player sees.
// Raids are played by raid_bot.js, streets by bot.js. The numbers are guesses of what things are worth, not measured. step(kit, opts) does one thing and returns what it was.
'use strict';
(function (root) {
  /** What a talent is worth on the street: the health it saves in one fight against a tier 3 enemy, measured (node bal_talents.js fights, README); PACK, BANK, MENDER, CROSS and HEAD by hand. What it is worth in a raid stands in raid_bot.js; CELL: what works for the whole cell, in the same measure. */
  const FIGHT = { PIERCE: 6.3, QUICK: 2, RESON: 1.9, W_LINES: 1.6, TRANSF: 1.3, EXEC: 0.9, CHAINB: 0.3, FORT: 0.3, NECRO: 0.3, AFTER: 0.3, HANDOFF: 0.3, BADW: 0.3, REFIT: 0.3, W_COUNTER: 0.1, AP: 0.3, OVERRIDE: 0, W_GHOST: 2.4, W_DEADSHOT: 2.1, STATIC: 1.9, RANGEFINDER: 1.8, W_WRECK: 1.8, W_FOREMAN: 1.1, CQB: 0.9, VETHANDS: 0.4, SWARMTAC: 0, OVERSEER: 0, HAGGLE: 0, SHRAPNEL: -1 /* J2.12, tier 3 enemies */, SCOPE: 4, COMBO: 0.4, HOLSTER: 0, HEAD: 0.3, CROSS: 0.3, PACK: 1.5, BANK: 1, MENDER: 2.2, TRAINER: 1.5 }, CELL = { PACK: 1, TRAINER: 1.5, MENDER: 2, BANK: 2, HEAD: 1.2 };
  const MINOR = { SKEET: 4.1, W_TRACER: 3.9, DMG: 3.7, STAR: 3.3, FAR: 2.7, W_ACID: 2.5, W_SPIKE: 2.1, STEADY: 1.6, TANK: 1.5, W_EDGE: 1.5, REACH: 1.4, SHOT: 1.4, DEEP: 0.6, W_SANDBAG: 0.4, REDLINE: 0.4, RETOOL: 0.2, W_PATCH: 0.2 };
  /** Stickers, the best first. */
  const STICKERS = ['SAFEHOUSE', 'OPEN', 'DISCIPLINE', 'SUPPLY', 'GHOST', 'BENCH', 'ENTRENCH', 'HARDLINE', 'BUDGET', 'SCORCHED', 'EARLY', 'LEAK'], KEEP = { repair: 6, recruit: 0 };
  /** HQ health (%) a piece bought for a raid saves, by kind of raid, as measured (bal_buy.js): the first, second and third roadblock, and a trap of each kind. */
  const PIECE = { WALL: [[0.2, 0.7, 3, 1], [0.1, 0.5, 2.2, 0.7], [0.1, 0.4, 1.6, 0.5]], ORDERS: [0.3, 1, 3, 1.5], JAM: [0.5, 1.5, 5, 2], FOAM: [0.5, 1.5, 4.5, 2], FIRE: [0.5, 1.5, 5.5, 2.5], DARK: [0.6, 2, 6.5, 3], second: 0.7 };
  /** How strong somebody is: levels, implants, cards more than the starter deck. */
  const strength = o => 0.8 * (o.level - 1) + 0.25 * o.imps.length + 0.07 * (o.deck.length - 10), turn = (o, C) => (o.id + C.seed) % 4, byStrength = C => C.crew.slice().sort((a, b) => strength(b) - strength(a) || turn(a, C) - turn(b, C) || a.id - b.id), pickRunner = C => byStrength(C)[0];
  /**
   * The plans it can follow. hqAt: tries the corp HQ after so many tier 3 netruns won, or when a raid is coming that the HQ may not stand; who: 'plan' sends whoever is worth most with every netrun up to the next raid in view, 'best' always the strongest, 'spread' whoever ran least; somebody locked is pulled out when that is worth the Heat;
   * levels: 'two' everybody to level 2, then the strongest, 'stack' the strongest first, 'spread' whoever has the fewest; repair: 'early' whenever there are credits, 'late' only for an HQ in danger; more: netruns of tier 1 won before tier 2 is tried; bench: how many people are brought on, one netrun after the other; hold: what it is worth to have somebody free when a raid comes; back: what the levels of those who help are worth to a runner.
   */
  const PLAN = { hqAt: 5, who: 'plan', levels: 'two', repair: 'early', more: 2, bench: 4, hold: 1, later: 0.97, back: 0.5, out: 0.8, sure: 0.7, loss: 9, buy: true, least: 0.03, core: 'deal' /* the talent of level 2 goes by the seed: they are worth about the same, and so all of them are played; 'best' takes the one measured best */ };
  /** The three to compare (J2.6). star: one runner for everything, pulled out every time, all levels to them; crew: nobody is pulled out as long as anybody is free, levels to whoever has the fewest; mixed: free choice, planned up to the next raid. */
  const PLANS = { star: { who: 'best', levels: 'stack', bench: 1 }, crew: { out: 99, levels: 'spread' }, mixed: {} };
  /** How strong somebody has to be for an even chance on a street of tier 1 to 3 and at the corp HQ, and how much more or less changes it: read off played campaigns, as a player learns it by playing. */
  const NEED = [0, -5, 1.2, 2.5, 12.5], WIDE = 1.2;
  /** What a raid of each kind may take from the HQ, in percent: below that it is time to try the corp HQ. */
  const DANGER = [5, 20, 45, 70];
  function make(G, B, plan) {
    const P = Object.assign({}, PLAN, PLANS[(plan || {}).plan], plan), S = G.S, N = G.N, GR = G.GR, raidWorth = id => (B.lineWorth(id) || 0) + (CELL[id] || 0);
    const worth = q => q.core ? 1 + (FIGHT[q.core] || 0) + raidWorth(q.core) : FIGHT[q.major] + raidWorth(q.major) + (q.cross ? raidWorth(q.cross) : 0) + q.minors.reduce((v, k) => v + (MINOR[k] || 0) + raidWorth(k), 0);
    /** The next level, as the plan says. */
    function levels() { const j = G.game, l = j.C.crew.filter(o => !G.levelOf(o.cs).no); if (!l.length) return null; const o = l.sort((a, b) => (P.levels === 'two' ? (a.level > 1) - (b.level > 1) : P.levels === 'spread' ? a.level - b.level : 0) || strength(b) - strength(a) || turn(a, j.C) - turn(b, j.C) || a.id - b.id)[0], q = G.levelOf(o.cs).offers.map((x, i, l) => ({ i, v: x.core && P.core === 'deal' ? (i === (j.C.seed + o.id) % l.length ? 1 : 0) : worth(x) })).sort((a, b) => b.v - a.v || a.i - b.i)[0]; return ['level', o.cs, q.i]; }
    /** A cracked sticker worth more than a whole one changes places with the least of those. */
    function mend() { const j = G.game, n = G.cracked(), rank = k => k ? STICKERS.indexOf(k) : 99; let a = -1, b = -1; j.root.forEach((k, i) => { if (i < n ? k && (a < 0 || rank(k) < rank(j.root[a])) : b < 0 || rank(k) > rank(j.root[b])) { if (i < n) a = i; else b = i; } }); return a >= 0 && b >= 0 && rank(j.root[a]) < rank(j.root[b]) ? ['shift', a, b] : null; }
    /** What netrun q is worth: what the way to the corp HQ still needs, ground, a recruit, and the Heat it costs. */
    function runWorth(q) {
      const j = G.game, c = j.c, need1 = j.won[1] < Math.max(GR.OPEN2, P.more), need2 = j.won[2] < GR.HQ, step = q.retake ? 0 : q.tier === 1 ? need1 ? 10 : 1 : q.tier === 2 ? need2 ? 12 : 3 : 9;
      return step + 0.15 * q.size + (S.siteKind(c, q.d) && c.held.filter(d => S.siteKind(c, d) === q.kind).length < S.LEVERS.SITE_MOST ? 1 : 0) + (q.recruit ? c.crew.length < 3 ? 8 : 4 : 0) - 0.4 * G.heatOf(q) - (G.drawsOf(q) !== null ? 1.5 : 0) + (c.held.length < 2 ? 4 : 0) + leads(q);
    }
    /** What a netrun is worth for the tier 3 districts it brings in reach, as long as none is. */
    function leads(q) { const j = G.game, w = S.G.worldOf(j.c.seed), l = j.c.runs.concat(j.shut); if (j.won[2] < GR.HQ - 1 || j.won[3] >= P.hqAt || l.some(x => x.tier === 3)) return 0; return [q.d].concat(q.wins).some(d => w.districts[d].next.some(x => j.city.tier[x] === 3 && !j.had.includes(x))) ? 5 : 0; }
    /** How often each level of help counts more than the first, by class numbers: 0 at level 1. */
    const help = o => { const h = N.helpOf(o), h1 = N.helpOf(o, 1); return h.n * h.times * (h.wide ? 1.4 : 1) * ((h1.pause || 0) + 1) / ((h.pause || 0) + 1) / h1.n - 1; };
    /** Somebody with the crew at their back. */
    const backed = o => strength(o) + P.back * G.game.C.crew.reduce((v, x) => v + (x === o ? 0 : help(x)), 0);
    /** The chance of o on a street of this tier, 4 is the corp HQ (easier with every ability of the boss that is off), as this bot sees it. */
    const chance = (o, tier) => 1 / (1 + Math.exp((NEED[tier] - (tier === 4 ? 0.7 * G.game.won[3] : 0) - backed(o)) / WIDE));
    const HEATED = 0.4, ran = o => G.game.nets.filter(q => q.sign === o.cs).length;
    /** What it is worth that o runs q: what is won and learned there against who may be lost. Pulling somebody out first is not in it. */
    function value(o, q, w) { const rank = byStrength(G.game.C).indexOf(o), heat = HEATED * G.heatOf(q), p = chance(o, q.retake ? 1 : q.tier), s = strength(o), learns = rank < P.bench ? Math.max(1, 7 - 0.6 * s) : 0; return p * (w + heat + learns) - (1 - p) * (P.loss + 1.5 * s) - heat; }
    /** The best netrun for o: {i, o, v}. */
    const bestFor = o => G.game.c.runs.map((q, i) => ({ i, o, v: value(o, q, runWorth(q)) })).sort((a, b) => b.v - a.v || a.i - b.i)[0];
    /** The next netrun and who runs it, with everything that can follow before the next raid in view: {i, o, v}. */
    function ahead() {
      const j = G.game, runs = j.c.runs, crew = j.C.crew, W = runs.map(runWorth), V = crew.map(o => runs.map((q, i) => ({ i, v: value(o, q, W[i]) })).sort((a, b) => b.v - a.v || a.i - b.i).slice(0, 4)), price = k => GR.PULL_OUT[Math.min(k, GR.PULL_OUT.length - 1)], line = h => GR.LINES.filter(x => h >= x).length, top = GR.LINES[GR.LINES.length - 1];
      const go = (heat, locked, used, depth, n8) => { const out = P.out * price(n8);
        let best = null; crew.forEach((o, k) => { const pays = locked >> k & 1; V[k].forEach(({ i, v }) => {
          if (used >> i & 1) return; const h0 = heat + (pays ? price(n8) : 0); if (line(h0) > line(heat)) { const t0 = -out - 1.5; if (!best || t0 > best.v + 1e-9) best = { i, o, v: t0 }; return; } // the pull itself draws the raid
          const h1 = h0 + G.heatOf(runs[i]), raid = line(h1) > line(heat) || heat >= top; let t = v - (pays ? out : 0); const now = locked | 1 << k;
          if (raid) t += crew.some((x, n) => !(now >> n & 1)) ? P.hold : 0; else if (depth < 3) { const more = go(h1, now, used | 1 << i, depth + 1, n8 + (pays ? 1 : 0)); if (more && more.v > 0) t += P.later * more.v; }
          if (!best || t > best.v + 1e-9) best = { i, o, v: t };
        }); }); return best;
      };
      return go(j.heat, crew.reduce((v, o, k) => v | (G.lockOf(o.cs) ? 1 << k : 0), 0), 0, 0, j.pulled);
    }
    /** The next netrun and who runs it, as the plan says; whoever is locked has to be pulled out first. */
    function best() {
      const l = byStrength(G.game.C); if (P.who === 'best') return bestFor(l[0]); if (P.who === 'spread') { const free = l.filter(o => !G.lockOf(o.cs)); return bestFor((free.length ? free : l).slice().sort((a, b) => ran(a) - ran(b) || strength(b) - strength(a) || a.id - b.id)[0]); } return ahead();
    }
    /** Whether to try the corp HQ now: never without somebody strong, unless every netrun left is as hopeless and draws a raid; with as many of the boss's tricks gone as the plan says, before a raid the HQ may not stand, or when every netrun draws a raid anyway. */
    function goes() {
      const j = G.game, c = j.c; if (!G.hqOpen()) return false; if (!c.runs.length) return true; if (P.who === 'plan' && chance(pickRunner(j.C), 4) >= P.sure) return true; if (backed(pickRunner(j.C)) < NEED[4] - 5) return j.heat >= GR.LINES[GR.LINES.length - 1] && c.runs.every(q => q.tier === 3 && !q.retake); if (j.heat >= GR.LINES[GR.LINES.length - 1] || j.won[3] >= P.hqAt) return true;
      const kind = G.drawsOf(c.runs[bestFor(pickRunner(j.C)).i]); return kind !== null && kind > 0 && c.hq <= DANGER[kind];
    }
    let want = null; // who was chosen together with the netrun
    /** Who runs the netrun that was chosen. */
    const who = () => { const l = G.free(); if (G.isLast()) return pickRunner(G.game.C).cs; if (want && l.some(o => o.cs === want)) return want; const q = G.game.c.runs[G.game.pend.i], w = runWorth(q); return l.slice().sort((a, b) => value(b, q, w) - value(a, q, w) || a.id - b.id)[0].cs; };
    /** At the stop before a raid: what gives the most HQ health for a credit, a repair or a piece for the raid at hand; null when there is nothing worth it. saved: the most a piece can save, no more than the raid is likely to cost. */
    function stopBuy() {
      const j = G.game, c = j.c, kind = G.coming().kind, have = j.C.credits - (c.crew.length < 3 ? G.recruitPrice() : 0), l = [], bag = G.game.bag; if (!G.noRepair() && have >= G.repairPrice()) l.push({ m: ['repair'], v: Math.min(GR.HEAL, S.LEVERS.HQ - c.hq) / G.repairPrice() });
      if (P.buy) { if (!G.noBuy('WALL') && have >= G.buyPrice('wall')) l.push({ m: ['buy', 'WALL'], v: (PIECE.WALL[bag.blocks] || [])[kind] / G.buyPrice('wall') }); if (have >= G.buyPrice('trap')) S.KINDS.forEach(k => { if (!G.noBuy(k)) l.push({ m: ['buy', k], v: PIECE[k][kind] * Math.pow(PIECE.second, bag.traps.length) * (bag.traps.includes(k) ? 0.9 : 1) / G.buyPrice('trap') }); }); }
      const b = l.filter(x => x.v > P.least).sort((x, y) => y.v - x.v)[0]; return b ? b.m : null;
    }
    /** What is kept back on the map for those pieces. */
    const forPieces = () => P.buy && G.repairPrice() > G.buyPrice('trap') ? G.buyPrice('trap') : 0;
    function atMap() {
      const j = G.game, c = j.c, l = levels(); if (l) return l; const m = mend(); if (m) return m; if (!G.noRecruit() && (c.crew.length < 3 || j.C.credits >= G.recruitPrice() + 12)) return ['recruit']; if (G.phase() === 'stop') { const b = stopBuy(); return b || ['stand']; } if (!G.noRepair() && (c.hq <= 60 || P.repair === 'early') && j.C.credits >= G.repairPrice() + (c.crew.length < 3 ? G.recruitPrice() : KEEP.repair) + (c.hq > 40 ? forPieces() : 0)) return ['repair'];
      if (goes() || !c.runs.length) { const o = pickRunner(j.C); return G.lockOf(o.cs) ? ['pull', o.cs] : ['hq']; } const b = best(); want = b.o.cs; return G.lockOf(want) ? ['pull', want] : ['run', b.i];
    }
    /** Does the next thing outside a raid and a street; the name of the phase it was. */
    function step() {
      const j = G.game, c = j.c, p = G.phase(), must = no => { if (no) throw new Error(p + ': ' + no); };
      if (p === 'gain') { const adds = k => { const d = B.swapFor(c, k); return d === 'none' ? -1 : B.adds(c, k); }, k = c.offer.slice().sort((x, y) => adds(y) - adds(x))[0], d = B.swapFor(c, k); must(S.pick(c, d === 'none' ? null : k, d === 'none' ? undefined : d)); }
      else if (p === 'work') must(S.leave(c, B.bestWork(c) || B.anyWork(c))); else if (p === 'hand') must(G.move('on')); else if (p === 'stick') { const k = G.stickers().slice().sort((a, b) => STICKERS.indexOf(a) - STICKERS.indexOf(b))[0]; must(G.move('stick', k, [4, 3, 2, 1, 0].find(i => !j.root[i]))); }
      else if (p === 'map' || p === 'stop') must(G.move(...atMap())); else if (p === 'runner') must(G.move('runner', who())); return p;
    }
    return { back: o => Math.round(100 * G.game.C.crew.reduce((v, x) => v + (x === o ? 0 : help(x)), 0)) / 100, step, atMap, levels, mend, runWorth, goes, worth, pickRunner, who, strength, P };
  }
  make.PLANS = PLANS;
  if (typeof module === 'object' && module.exports) module.exports = make; else root.CampBot = make;
})(typeof self !== 'undefined' ? self : this);
