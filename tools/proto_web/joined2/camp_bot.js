// The bot of the joined campaign: everything between the raids and the streets. It gives out levels, picks talents and stickers, chooses netruns by tier and Heat, repairs and recruits, and decides when to try the corp HQ. It goes by what a player sees.
// Raids are played by raid_bot.js, streets by bot.js. The numbers are guesses of what things are worth, not measured. step(kit, opts) does one thing and returns what it was.
'use strict';
(function (root) {
  /** What a major is worth on the street, by hand; what it is worth in a raid stands in raid_bot.js. */
  const FIGHT = { EXEC: 3, HEAD: 1.5, HOLSTER: 1.5, OVERRIDE: 1.5, PIERCE: 3, AP: 3, COMBO: 2.5, FORT: 1.5, CROSS: 1, PACK: 3, BANK: 0.5, MENDER: 0.5, TRAINER: 1, QUICK: 4, RESON: 3, SCOPE: 3 }, CELL = { HAGGLE: 1.5, PACK: 0.5, TRAINER: 1, MENDER: 1, BANK: 1.5 };
  const MINOR = { SHOT: 1.5, DMG: 1.5, W_EDGE: 1.2, W_RELAY: 1.2, W_TRIGGER: 1.5, SKEET: 1.4, STEADY: 1.3, FAR: 1.2, W_PATCH: 1, W_SANDBAG: 1, W_RIG: 1 };
  /** Stickers, the best first. */
  const STICKERS = ['SAFEHOUSE', 'OPEN', 'DISCIPLINE', 'SUPPLY', 'GHOST', 'BENCH', 'ENTRENCH', 'HARDLINE', 'BUDGET', 'SCORCHED', 'EARLY', 'LEAK'], KEEP = { repair: 6, recruit: 0 };
  /** Who runs: whoever has the most cards, implants and levels (the first of the crew when they are alike). */
  const strength = o => o.deck.length + 2 * o.imps.length + 2 * o.level, pickRunner = C => C.crew.slice().sort((a, b) => strength(b) - strength(a))[0];
  function make(G, B) {
    const S = G.S, N = G.N, GR = G.GR, raidWorth = id => (B.LINE[id] || 0) + (CELL[id] || 0);
    const worth = q => q.core ? 1 + raidWorth(q.core) : FIGHT[q.major] + 0.6 * raidWorth(q.major) + (q.cross ? 0.6 * raidWorth(q.cross) : 0) + q.minors.reduce((v, k) => v + (MINOR[k] || 0.8), 0);
    /** The next level: everybody to level 2 first, then whoever runs best. */
    function levels() { const j = G.game, l = j.C.crew.filter(o => !G.levelOf(o.cs).no); if (!l.length) return null; const o = l.sort((a, b) => (a.level > 1) - (b.level > 1) || strength(b) - strength(a) || a.id - b.id)[0], q = G.levelOf(o.cs).offers.map((x, i) => ({ i, v: worth(x) })).sort((a, b) => b.v - a.v || a.i - b.i)[0]; return ['level', o.cs, q.i]; }
    /** A cracked sticker worth more than a whole one changes places with the least of those. */
    function mend() { const j = G.game, n = G.cracked(), rank = k => k ? STICKERS.indexOf(k) : 99; let a = -1, b = -1; j.root.forEach((k, i) => { if (i < n ? k && (a < 0 || rank(k) < rank(j.root[a])) : b < 0 || rank(k) > rank(j.root[b])) { if (i < n) a = i; else b = i; } }); return a >= 0 && b >= 0 && rank(j.root[a]) < rank(j.root[b]) ? ['shift', a, b] : null; }
    /** What netrun q is worth: what the way to the corp HQ still needs, ground, a recruit, and the Heat it costs. */
    function runWorth(q) {
      const j = G.game, c = j.c, need1 = j.won[1] < GR.OPEN2, need2 = j.won[2] < GR.HQ, step = q.retake ? 0 : q.tier === 1 ? need1 ? 10 : 1 : q.tier === 2 ? need2 ? 12 : 3 : 9;
      return step + 0.15 * q.size + (S.siteKind(c, q.d) && c.held.filter(d => S.siteKind(c, d) === q.kind).length < S.LEVERS.SITE_MOST ? 1 : 0) + (q.recruit ? c.crew.length < 3 ? 8 : 4 : 0) - 0.4 * G.heatOf(q) - (G.drawsOf(q) !== null ? 1.5 : 0) + (c.held.length < 2 ? 4 : 0);
    }
    /** Whether to try the corp HQ now: with most of the boss's tricks gone, or before a raid the HQ would not stand, as long as somebody strong is there. */
    function goes() { const j = G.game, c = j.c, best = pickRunner(j.C), l = c.runs.filter(q => q.tier === 3); if (!G.hqOpen()) return false; if (c.hq <= 30 && j.heat >= 60) return true; if (!l.length) return true; if (best.level < 4 && j.heat < 75) return false; return j.won[3] >= 2 || j.heat >= 90 || c.crew.length < 2; }
    function atMap() {
      const j = G.game, c = j.c, l = levels(); if (l) return l; const m = mend(); if (m) return m; if (!G.noRecruit() && (c.crew.length < 3 || j.C.credits >= G.recruitPrice() + 12)) return ['recruit']; if (!G.noRepair() && (c.hq <= 60 || j.C.credits >= G.repairPrice() + 20) && j.C.credits >= G.repairPrice() + KEEP.repair) return ['repair'];
      if (goes() || !c.runs.length) return ['hq']; return ['run', c.runs.map((q, i) => ({ i, v: runWorth(q) })).sort((a, b) => b.v - a.v || a.i - b.i)[0].i];
    }
    /** Does the next thing outside a raid and a street; the name of the phase it was. */
    function step() {
      const j = G.game, c = j.c, p = G.phase(), must = no => { if (no) throw new Error(p + ': ' + no); };
      if (p === 'gain') { const adds = k => { const d = B.swapFor(c, k); return d === 'none' ? -1 : B.adds(c, k); }, k = c.offer.slice().sort((x, y) => adds(y) - adds(x))[0], d = B.swapFor(c, k); must(S.pick(c, d === 'none' ? null : k, d === 'none' ? undefined : d)); }
      else if (p === 'work') must(S.leave(c, B.bestWork(c) || B.anyWork(c))); else if (p === 'hand') must(G.move('on')); else if (p === 'stick') { const k = G.stickers().slice().sort((a, b) => STICKERS.indexOf(a) - STICKERS.indexOf(b))[0]; must(G.move('stick', k, [4, 3, 2, 1, 0].find(i => !j.root[i]))); }
      else if (p === 'map') must(G.move(...atMap())); else if (p === 'runner') must(G.move('runner', pickRunner(j.C).cs)); return p;
    }
    return { step, atMap, levels, mend, runWorth, goes, worth, pickRunner };
  }
  if (typeof module === 'object' && module.exports) module.exports = make; else root.CampBot = make;
})(typeof self !== 'undefined' ? self : this);
