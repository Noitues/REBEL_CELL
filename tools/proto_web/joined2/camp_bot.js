// The bot of the joined campaign: everything between the raids and the streets. It gives out levels, picks talents and stickers, chooses netruns by tier and Heat, repairs and recruits, and decides when to try the corp HQ. It goes by what a player sees.
// Raids are played by raid_bot.js, streets by bot.js. The numbers are guesses of what things are worth, not measured. step(kit, opts) does one thing and returns what it was.
'use strict';
(function (root) {
  /** What a major is worth on the street, by hand; what it is worth in a raid stands in raid_bot.js. */
  const FIGHT = { EXEC: 3, HEAD: 1.5, HOLSTER: 1.5, OVERRIDE: 1.5, PIERCE: 3, AP: 3, COMBO: 2.5, FORT: 1.5, CROSS: 1, PACK: 3, BANK: 0.5, MENDER: 0.5, TRAINER: 1, QUICK: 4, RESON: 3, SCOPE: 3 }, CELL = { HAGGLE: 1.5, PACK: 0.5, TRAINER: 1, MENDER: 1, BANK: 1.5 };
  const MINOR = { SHOT: 1.5, DMG: 1.5, W_EDGE: 1.2, W_RELAY: 1.2, W_TRIGGER: 1.5, SKEET: 1.4, STEADY: 1.3, FAR: 1.2, W_PATCH: 1, W_SANDBAG: 1, W_RIG: 1 };
  /** Stickers, the best first. */
  const STICKERS = ['SAFEHOUSE', 'OPEN', 'DISCIPLINE', 'SUPPLY', 'GHOST', 'BENCH', 'ENTRENCH', 'HARDLINE', 'BUDGET', 'SCORCHED', 'EARLY', 'LEAK'], KEEP = { repair: 6, recruit: 0 };
  /** How strong somebody is: levels, implants, cards more than the starter deck. */
  const strength = o => 0.8 * (o.level - 1) + 0.25 * o.imps.length + 0.07 * (o.deck.length - 10), turn = (o, C) => (o.id + C.seed) % 4, byStrength = C => C.crew.slice().sort((a, b) => strength(b) - strength(a) || turn(a, C) - turn(b, C) || a.id - b.id), pickRunner = C => byStrength(C)[0];
  /**
   * The plans it can follow. hqAt: tries the corp HQ after so many tier 3 netruns won, or when a raid is coming that the HQ may not stand; who: 'fit' sends whoever gains most for the risk, 'best' always the strongest, 'home' keeps the strongest for the corp HQ;
   * levels: 'two' everybody to level 2, then the strongest, 'stack' the strongest first, 'spread' whoever has the fewest; repair: 'early' whenever there are credits, 'late' only for an HQ in danger; more: netruns of tier 1 won before tier 2 is tried; bench: how many people are brought on, one netrun after the other.
   */
  const PLAN = { hqAt: 5, who: 'fit', levels: 'two', repair: 'early', more: 2, bench: 2 };
  /** How strong somebody has to be for an even chance on a street of tier 1 to 3 and at the corp HQ, and how much more or less changes it: read off played campaigns, as a player learns it by playing. */
  const NEED = [0, -2, 2.3, 7, 13], WIDE = 1;
  /** What a raid of each kind may take from the HQ, in percent: below that it is time to try the corp HQ. */
  const DANGER = [5, 20, 45, 70];
  function make(G, B, plan) {
    const P = Object.assign({}, PLAN, plan), S = G.S, N = G.N, GR = G.GR, raidWorth = id => (B.LINE[id] || 0) + (CELL[id] || 0);
    const worth = q => q.core ? 1 + raidWorth(q.core) : FIGHT[q.major] + 0.6 * raidWorth(q.major) + (q.cross ? 0.6 * raidWorth(q.cross) : 0) + q.minors.reduce((v, k) => v + (MINOR[k] || 0.8), 0);
    /** The next level, as the plan says. */
    function levels() { const j = G.game, l = j.C.crew.filter(o => !G.levelOf(o.cs).no); if (!l.length) return null; const o = l.sort((a, b) => (P.levels === 'two' ? (a.level > 1) - (b.level > 1) : P.levels === 'spread' ? a.level - b.level : 0) || strength(b) - strength(a) || turn(a, j.C) - turn(b, j.C) || a.id - b.id)[0], q = G.levelOf(o.cs).offers.map((x, i) => ({ i, v: worth(x) })).sort((a, b) => b.v - a.v || a.i - b.i)[0]; return ['level', o.cs, q.i]; }
    /** A cracked sticker worth more than a whole one changes places with the least of those. */
    function mend() { const j = G.game, n = G.cracked(), rank = k => k ? STICKERS.indexOf(k) : 99; let a = -1, b = -1; j.root.forEach((k, i) => { if (i < n ? k && (a < 0 || rank(k) < rank(j.root[a])) : b < 0 || rank(k) > rank(j.root[b])) { if (i < n) a = i; else b = i; } }); return a >= 0 && b >= 0 && rank(j.root[a]) < rank(j.root[b]) ? ['shift', a, b] : null; }
    /** What netrun q is worth: what the way to the corp HQ still needs, ground, a recruit, and the Heat it costs. */
    function runWorth(q) {
      const j = G.game, c = j.c, need1 = j.won[1] < Math.max(GR.OPEN2, P.more), need2 = j.won[2] < GR.HQ, step = q.retake ? 0 : q.tier === 1 ? need1 ? 10 : 1 : q.tier === 2 ? need2 ? 12 : 3 : 9;
      return step + 0.15 * q.size + (S.siteKind(c, q.d) && c.held.filter(d => S.siteKind(c, d) === q.kind).length < S.LEVERS.SITE_MOST ? 1 : 0) + (q.recruit ? c.crew.length < 3 ? 8 : 4 : 0) - 0.4 * G.heatOf(q) - (G.drawsOf(q) !== null ? 1.5 : 0) + (c.held.length < 2 ? 4 : 0) + leads(q);
    }
    /** What a netrun is worth for the tier 3 districts it brings in reach, as long as none is. */
    function leads(q) { const j = G.game, w = S.G.worldOf(j.c.seed), l = j.c.runs.concat(j.shut); if (j.won[2] < GR.HQ - 1 || j.won[3] >= P.hqAt || l.some(x => x.tier === 3)) return 0; return [q.d].concat(q.wins).some(d => w.districts[d].next.some(x => j.city.tier[x] === 3 && !j.had.includes(x))) ? 5 : 0; }
    /** The chance of o on a street of this tier, 4 is the corp HQ, as this bot sees it. */
    const chance = (o, tier) => 1 / (1 + Math.exp((NEED[tier] - strength(o)) / WIDE));
    /** Who runs q, and what that is worth: what is won and learned there against who may be lost. */
    function pick(q) {
      const l = byStrength(G.game.C), able = P.who === 'best' ? l.slice(0, 1) : P.who === 'home' && l.length > 1 ? l.slice(1) : l, w = runWorth(q), heat = 0.4 * G.heatOf(q), tier = q.retake ? 1 : q.tier;
      return able.map(o => { const p = chance(o, tier), s = strength(o), learns = l.indexOf(o) < P.bench ? Math.max(1, 7 - 0.6 * s) : 0; return { o, v: p * (w + heat + learns) - (1 - p) * (4 + 1.5 * s) - heat }; }).sort((a, b) => b.v - a.v)[0];
    }
    /** The netrun worth most now: {i, o: who runs, v}. */
    const best = () => G.game.c.runs.map((q, i) => Object.assign({ i }, pick(q))).sort((a, b) => b.v - a.v || a.i - b.i)[0];
    /** Whether to try the corp HQ now: never without somebody strong, unless every netrun left is as hopeless and draws a raid; with as many of the boss's tricks gone as the plan says, before a raid the HQ may not stand, or when every netrun draws a raid anyway. */
    function goes() {
      const j = G.game, c = j.c; if (!G.hqOpen()) return false; if (!c.runs.length) return true; if (strength(pickRunner(j.C)) < NEED[3]) return j.heat >= GR.LINES[GR.LINES.length - 1] && c.runs.every(q => q.tier === 3 && !q.retake); if (j.heat >= GR.LINES[GR.LINES.length - 1] || j.won[3] >= P.hqAt) return true;
      const kind = G.drawsOf(c.runs[best().i]); return kind !== null && kind > 0 && c.hq <= DANGER[kind];
    }
    /** Who runs the netrun that was chosen. */
    const who = () => (G.isLast() ? pickRunner(G.game.C) : pick(G.game.c.runs[G.game.pend.i]).o).cs;
    function atMap() {
      const j = G.game, c = j.c, l = levels(); if (l) return l; const m = mend(); if (m) return m; if (!G.noRecruit() && (c.crew.length < 3 || j.C.credits >= G.recruitPrice() + 12)) return ['recruit']; if (!G.noRepair() && (c.hq <= 60 || P.repair === 'early') && j.C.credits >= G.repairPrice() + (c.crew.length < 3 ? G.recruitPrice() : KEEP.repair)) return ['repair'];
      if (goes() || !c.runs.length) return ['hq']; return ['run', best().i];
    }
    /** Does the next thing outside a raid and a street; the name of the phase it was. */
    function step() {
      const j = G.game, c = j.c, p = G.phase(), must = no => { if (no) throw new Error(p + ': ' + no); };
      if (p === 'gain') { const adds = k => { const d = B.swapFor(c, k); return d === 'none' ? -1 : B.adds(c, k); }, k = c.offer.slice().sort((x, y) => adds(y) - adds(x))[0], d = B.swapFor(c, k); must(S.pick(c, d === 'none' ? null : k, d === 'none' ? undefined : d)); }
      else if (p === 'work') must(S.leave(c, B.bestWork(c) || B.anyWork(c))); else if (p === 'hand') must(G.move('on')); else if (p === 'stick') { const k = G.stickers().slice().sort((a, b) => STICKERS.indexOf(a) - STICKERS.indexOf(b))[0]; must(G.move('stick', k, [4, 3, 2, 1, 0].find(i => !j.root[i]))); }
      else if (p === 'map') must(G.move(...atMap())); else if (p === 'runner') must(G.move('runner', who())); return p;
    }
    return { step, atMap, levels, mend, runWorth, goes, worth, pickRunner, who, strength, P };
  }
  if (typeof module === 'object' && module.exports) module.exports = make; else root.CampBot = make;
})(typeof self !== 'undefined' ? self : this);
