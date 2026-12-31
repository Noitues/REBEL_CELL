// The bots of the netruns. simple: the bot of the four-wedge checks with the plainest street around it. strong: a search over the cards of a turn and a plan for the street; it knows only what a player can see.
// What a player cannot see and the strong bot does not use: how far the wheel turns next (it counts all five turns as equally likely, unless a card or the enemy's own rule shows it), the order of the draw pile (it shuffles a copy), what a node will offer.
'use strict';
(function (root) {
  const WORTH = typeof require === 'function' ? require('./worth.json') : {}, SPINS = [-2, -1, 1, 2, 3];
  function bots(N) {
    const { FW, SG, RULES } = N;
    /**
     * A copy of a fight, faster than FW.clone and the same. Every field is written out: the bot spends most of its time here, and a copy made field by field is several times as quick. check.js holds the lists against the engine's own.
     */
    const cpSt = q => ({ VIRUS: q.VIRUS, JAM: q.JAM, MARK: q.MARK, HAYWIRE: q.HAYWIRE, WEAKENED: q.WEAKENED, TOXIN: q.TOXIN, EXPOSED: q.EXPOSED, CORRODE: q.CORRODE, THORNS: q.THORNS });
    const few = q => { for (const k in q) return Object.assign({}, q); return {}; };
    const cpW = w => { const c = cpW0(w); if (w.jm !== undefined) c.jm = w.jm; if (w.fs !== undefined) c.fs = w.fs; if (w.ft !== undefined) c.ft = w.ft; if (w.cw !== undefined) c.cw = w.cw; if (w.pd !== undefined) c.pd = w.pd; return c; };
    const cpW0 = w => ({ o: w.o, t: w.t, hp: w.hp, max: w.max, blk: w.blk, kb: w.kb, st: cpSt(w.st), res: few(w.res), b: w.b.length ? w.b.slice() : [], fl: w.fl, rf: w.rf, cm: w.cm, mir: w.mir, hw: w.hw, sto: w.sto.length ? w.sto.slice() : [], core: w.core, sd: w.sd, fu: w.fu, dr: w.dr, sr: w.sr, sl: w.sl, ch: w.ch });
    const cpBz = z => z && { ph: z.ph, p3: z.p3, cur: z.cur, out: z.out.slice(), off: Object.assign({}, z.off) };
    /** The state of an enemy's rule: numbers, and lists of numbers or of short lists. */
    const cpX = x => { if (!x) return null; const c = {}; for (const k in x) { const v = x[k]; c[k] = Array.isArray(v) ? v.length && Array.isArray(v[0]) ? v.map(q => q.slice()) : v.slice() : v; } return c; };
    function cp(s) {
      const w = new Array(s.w.length); for (let i = 0; i < w.length; i++) w[i] = cpW(s.w[i]);
      return { eid: s.eid, fam: s.fam, seed: s.seed, rng: s.rng, turn: s.turn, rot: s.rot, en: s.en, enr: s.enr, outcome: s.outcome, w, hand: s.hand.slice(), draw: s.draw.slice(), discard: s.discard.slice(), pw: few(s.pw), late: [], q: [], done: {}, spoil: s.spoil, kl: s.kl, belt: s.belt, bonus: s.bonus, reveal: s.reveal, show: s.show, rec: s.rec, anchor: s.anchor, lite: true, mode: s.mode, integ: s.integ, ib: s.ib, down: s.down, life: s.life, fuI: {}, pk: s.pk, tk: few(s.tk), fk: few(s.fk), cred: s.cred, disc: s.disc, sn: s.sn, chb: s.chb, ens: s.ens, gd: s.gd, gi: s.gi, as: few(s.as), bz: cpBz(s.bz), x: cpX(s.x), dmg: s.dmg, hlp: s.hlp, toll: s.toll, ...(s.tl ? { tl: s.tl } : null), predT: s.predT };
    }
    const rngOf = seed => ({ rng: seed | 0 });
    /** The fight as a player knows it: the draw pile in an order of the bot's own. */
    function masked(s, salt) { const c = cp(s), r = rngOf(Math.imul(s.seed ^ 0x3C6EF372, 31 + s.turn) ^ Math.imul(salt || 0, 0x9E3779B1)); c.draw = SG.shuffle(r, c.draw.sort()); c.rng = Math.floor(SG.rnd(r) * 0x7FFFFFFF); return c; }
    /** The next turn starts, the wheel having turned by k. */
    function advance(c, k) { const E = FW.ENEMIES[c.eid], keep = E.spins; E.spins = [k]; try { FW.advance(c); } finally { E.spins = keep; } }
    const shown = s => s.anchor ? [0] : s.show || s.pw.DEEPSCAN || FW.openWheel(s) ? [FW.spinOf(s)] : SPINS;
    /** The turn after the next one: the real one where the wheel is open, else a middling one. */
    const later = s => s.anchor ? 0 : FW.openWheel(s) ? FW.spinOf(s) : 1;

    // ---- simple ----
    function simpleScore(s) { let v = 0; for (let i = 0; i < 12; i++) { const w = s.w[i], k = w.o === 'P' ? 1 : -1; v += k * ((k > 0 ? w.hp : FW.share(s, i)) + 4 - w.st.VIRUS * 1.5 - w.st.JAM - w.st.MARK); } return v - FW.apart(s) + (s.outcome === 'win' ? 100 : s.outcome === 'lose' ? -100 : 0); }
    function simpleRoll(s) { const c = FW.clone(s); c.lite = true; for (let t = 0; t < 3 && !c.outcome; t++) FW.endTurn(c); return simpleScore(c); }
    /** One move of the four-wedge checks' bot: a free card, else the card whose position three turns on (played out without cards, with the real turns of the wheel) is best, else SEND IT. */
    function simpleMove(s) {
      const l = FW.moves(s), id = m => 'play:' + m.h + (m.i < 0 ? '' : '@' + m.i), free = l.find(m => m.i === -1 && FW.costOf(s, s.hand[m.h]) === 0); if (free) return id(free);
      let best = simpleRoll(s), bm = null; if (FW.canDeal(s)) { const c = FW.clone(s); FW.deal(c); const v = simpleRoll(c); if (v > best + 1e-9) return 'deal'; } for (const m of l) { const c = FW.clone(s); FW.play(c, m.h, m.i); const v = (c.outcome ? simpleScore(c) : simpleRoll(c)) + (FW.CARDS[s.hand[m.h]].k === 'power' ? 1 : 0); if (v > best + 1e-9) { best = v; bm = m; } } return bm ? id(bm) : 'end';
    }

    // ---- strong ----
    const W = { own: 6, hp: 0.6, corp: 6, chp: 0.9, apart: 0.9, cond: 5, owe: 6, virus: 1.4, jam: 1, mark: 0.9, weak: 0.5, toxin: 0.4, exposed: 0.9, corrode: 0.4, haywire: 1, health: 14, toll: 0.5, shield: 0.5, power: 2.5, assist: 5, rest: 14, cash: 1.5, beam: 6, ends: 6, bossBeam: 10, next: 0.65, far: 0.4, win: 1000 };
    const bad = w => w.st.VIRUS * W.virus + w.st.JAM * W.jam + w.st.MARK * W.mark + w.st.WEAKENED * W.weak + w.st.TOXIN * W.toxin + w.st.EXPOSED * W.exposed + w.st.CORRODE * W.corrode + w.st.HAYWIRE * W.haywire;
    function value(s, from) {
      const each = W.health / (s.toll > 1 ? 1 + (s.toll - 1) * W.toll : 1), lost = (from - s.integ) * each; const cash = s.fk.hag ? FW.paid(s) * W.cash : 0; if (s.outcome === 'win') return W.win - lost - s.turn * 2 + cash; let v = 0, own = 0; for (let i = 0; i < 12; i++) { const w = s.w[i]; if (w.o === 'P') { own++; v += W.own + w.hp * W.hp - Math.min(4, bad(w)) * 0.7 + Math.min(3, w.blk) * 0.2; } else v -= W.corp + Math.max(0, FW.share(s, i)) * W.chp + Math.min(4, w.blk) * 0.3 - Math.min(w.hp, bad(w)); }
      if (s.outcome === 'lose') return -W.win + own; if (s.bz) v -= 6 * (3 - Math.min(3, s.bz.ph)); if (s.x) v -= threat(s) + FW.apart(s) * W.apart; return v - lost + cash + s.ib * FW.tollOf(s) * each * W.shield; /* a shield is a lost wedge that costs nothing later on: worth a part of it while the fight goes on */
    }
    /** What an enemy's rule holds in store beyond what the wedges show and the next turns play out. All of it is on screen. */
    function threat(s) {
      const x = s.x, w = s.w; switch (FW.ENEMIES[s.eid].rule) {
        case 'codeblue': return x.r.reduce((a, [j]) => a + (w[j].o === 'P' && w[(j + 1) % 12].o !== 'P' && w[(j + 11) % 12].o !== 'P' ? 7 : 0), 0);
        case 'informed': return [0, 1, 2, 3, 4, 5].reduce((a, i) => a + (x.on >> i & 1), 0) * W.cond + x.owe * W.owe; case 'helix': { let n = 0; for (let i = 0; i < 6; i++) { const a = w[i], b = w[i + 6]; if (a.o === b.o && FW.fits(a.t, b.t)) n += a.o === 'C' ? 2.5 : -2; } return n + (n > 0 ? 0 : -2); } case 'nerve': return x.on ? 8 : 0; case 'blood': return x.bag * 1.2; case 'consent': return x.on ? 4 : 0;
        case 'gene': { let n = 0; for (let i = 0; i < 6; i++) if (w[i].o === 'C' && w[i + 6].o === 'C') n++; return n * 1.5; } default: return 0;
      }
    }
    /** What the board comes to if the turn ends here: this SEND IT as it is, then the next one without cards after each way the wheel may turn. */
    function quick(s, from) { const c = cp(s); FW.resolve(c); return { c, v: value(c, from) }; }
    function deep(q, s, from) {
      if (q.c.outcome) return q.v; const l = shown(q.c); let sum = 0; for (const k of l) { const d = cp(q.c); advance(d, k); FW.resolve(d); let v = value(d, from); if (!d.outcome && W.far) { const e = cp(d); advance(e, later(e)); FW.resolve(e); v = v * (1 - W.far) + value(e, from) * W.far; } sum += v; } return q.v * (1 - W.next) + sum / l.length * W.next;
    }
    const bonus = (s0, s, hold) => (Object.keys(s.pw).length - Object.keys(s0.pw).length) * W.power * Math.max(0.2, 1.6 - s0.turn * 0.2) - Object.keys(s0.as).reduce((a, k) => a + (s0.as[k] - s.as[k]) * (hold && hold[k] !== undefined ? hold[k] : W.assist), 0);
    const DRAWS = new Set(['BOOTSTRAP']), FREE = new Set(['BATTERY', 'OVERDRIVE']);
    /** The moves for the rest of this turn, by a beam search over what can be played: [ids], the last one 'end' unless something is drawn on the way: then it stops there and looks again. */
    function plan(s, hold) {
      const first = s.hand.findIndex((k, h) => DRAWS.has(k) && FW.canPlay(s, h, -1)); if (first >= 0) return ['play:' + first]; const gift = s.hand.findIndex((k, h) => k === 'BATTERY' && FW.canPlay(s, h, -1)); if (gift >= 0 && s.hand.length > 1) return ['play:' + gift];
      const boss = FW.ENEMIES[s.eid].tier === 'BOSS', wide = boss ? W.bossBeam : W.beam, tips = boss ? W.bossBeam : W.ends, from = s.integ, base = masked(s), q0 = quick(base, from), ends = [{ s: base, l: [], q: q0, v: q0.v }], seen = new Set(); let beam = ends.slice();
      for (let depth = 0; depth < 14 && beam.length; depth++) {
        const out = []; for (const b of beam) {
          const l = FW.moves(b.s).map(m => ({ id: 'play:' + m.h + (m.i < 0 ? '' : '@' + m.i), m })).concat(FW.assists(b.s).map(m => ({ id: 'assist:' + m.a + '@' + m.i, a: m })), FW.canDeal(b.s) ? { id: 'deal', deal: true } : []);
          for (const x of l) { const c = cp(b.s); if (x.deal) FW.deal(c); else if (x.a) FW.assist(c, x.a.a, x.a.i); else FW.play(c, x.m.h, x.m.i); const key = keyOf(c); if (seen.has(key)) continue; seen.add(key); const drew = b.drew || (c.rng !== b.s.rng || c.draw.length !== b.s.draw.length ? b.l.length + 1 : 0); if (c.outcome === 'win') return drew && drew <= b.l.length ? b.l.slice(0, drew) : b.l.concat(x.id, 'continue'); const q = quick(c, from); out.push({ s: c, l: b.l.concat(x.id), drew, q, v: q.v + bonus(base, c, hold) + (c.en > 0 ? c.hand.length * 0.05 : 0) }); }
        }
        out.sort((a, b) => b.v - a.v); beam = out.slice(0, wide); ends.push(...out.slice(0, tips));
      }
      ends.sort((a, b) => b.v - a.v); let best = null, top = -1e9; for (const e of ends.slice(0, tips * 2)) { const v = deep(e.q, e.s, from) + bonus(base, e.s, hold); if (v > top) { top = v; best = e; } } return best.drew ? best.l.slice(0, best.drew) : best.l.concat('end');
    }
    const keyOf = s => s.rot + '|' + s.en + '|' + s.hand.slice().sort().join() + '|' + Object.keys(s.pw).join() + '|' + s.w.map(w => w.o + w.hp + w.t[0] + w.blk + w.b.slice().sort().join('.') + (w.sd || '') + (w.hw ? 'h' : '') + (w.ch || '') + (w.jm || w.fs || w.ft || w.cw ? '~' + w.jm + w.fs + w.ft + w.cw : '') + Object.values(w.st).join('')).join('/') + Object.values(s.as).join('') + (s.fk.hag ? 'h' + s.fk.hag : '') + (s.x ? JSON.stringify(s.x) + (s.tk.plays || 0) : '');

    /** Plays a fight alone (for measurements): bot 'simple' or 'strong'; note(id, fight) before every move. Returns the fight. */
    function duel(q, bot, stop, note) { /* q.offer: 'never' or 'always' takes what a boss offers; else as the bot thinks best */ let s = FW.newFight(q.eid, q.seed, q.fam, q.deck, q.opt), g = 0; s.lite = true; while (!s.outcome && g++ < 4000 && s.turn <= (stop || 60)) { if (q.offer === 'never' && s.x && s.x.open) s.x.open = 0; const l = q.offer === 'always' && FW.canDeal(s) ? ['deal'] : bot === 'strong' ? plan(s) : [simpleMove(s)]; for (const id of l) { if (note) note(id, s); if (id === 'end') FW.endTurn(s); else if (id === 'deal') FW.deal(s); else { const [a, b] = id.split(':'); if (a === 'continue') break; const [h, i] = b.split('@'); if (a === 'assist') FW.assist(s, h, +i); else FW.play(s, +h, i === undefined ? -1 : +i); } } } return s; }

    // ---- the street ----
    const T = { min: 1.5, chip: 0, buy: 6, buyChip: 6, hurt: 0.55 };
    /** What a card or implant is worth to this runner: measured once by fights with and without it (worth.json), less for a second power of the same name, less for the third copy of anything. */
    function worth(o, k) { const q = WORTH[N.familyOf(o)] || {}, v = q[k] || 0, had = o.deck.filter(x => x === k).length; if (FW.CARDS[k] && FW.CARDS[k].k === 'power' && had) return -5; return v - Math.max(0, had - 1) * 3; }
    const top = (l, f) => l.map((k, i) => ({ k, i, v: f(k) })).sort((a, b) => b.v - a.v || a.i - b.i)[0];
    /** What a node promises: an elite an implant and a better card, a find an implant once, a MAINFRAME what the purse can buy; hurt people keep away from fights. */
    function nodeWorth(C, n) { const R = C.run, hp = R.hp / R.max, low = hp < T.hurt ? (T.hurt - hp) * 20 : 0; return { fight: 3 - low, elite: 7 - low * 2, rack: 7 - low * 1.5, boss: 0, shop: 1 + Math.min(4, N.purse(C) / 10) + low, event: (R.find ? 2.5 : 4.5) + low * 0.8 }[n.type]; }
    /** What the best way on from node n is worth. */
    function ahead(C, n) { const memo = {}, best = n => memo[n.id] !== undefined ? memo[n.id] : memo[n.id] = nodeWorth(C, n) + (n.links.length ? Math.max(...n.links.map(id => best(N.node(C, id)))) : 0); return best(n); }
    const route = C => top(N.next(C), n => ahead(C, n)).k;
    /** What it costs to use each helper now: they rest for the fights that follow, so whoever is needed in one of those, an elite or the end of the street, is better held back for it. */
    const NEED = { fight: 0.4, elite: 1.2, rack: 1.4, boss: 3 };
    function holds(C) {
      const out = {}, next = []; let n = N.here(C), g = 0; const now = n && NEED[n.type] || 0; while (n && n.links.length && next.length < 6 && g++ < 12) { n = top(n.links.map(id => N.node(C, id)), x => ahead(C, x)).k; if (NEED[n.type]) next.push(NEED[n.type]); }
      N.helpers(C).forEach(h => { out[h.id] = W.assist + (h.pause ? W.rest * Math.max(0, Math.max(0, ...next.slice(0, h.pause)) - now * 0.5) * Math.sqrt(h.n / N.helpOf({ cs: h.id, cls: h.c, level: 1 }).n) : 0); }); return out;
    }
    /** The next moves of a street, [ids]. */
    function strong(C) {
      const o = N.runner(C), R = C.run, f = C.offer, P = N.prices(C), have = N.purse(C); if (C.screen === 'street') return ['go:' + route(C).id]; if (C.screen === 'fight') return C.S.outcome ? ['continue'] : plan(C.S, holds(C));
      if (C.screen === 'reward') { if (!f.impTaken) return ['imp:' + (worth(o, f.imp) >= T.chip ? f.imp : 'skip')]; const q = top(f.cards, k => worth(o, k)); if (q.v < T.min && have >= P.reroll + 12 && !f.rerolls) return ['reroll']; return ['card:' + (q.v >= T.min ? q.k : 'skip')]; }
      if (C.screen === 'shop') { { const l = N.chipsOf(f).filter(k => have >= N.chipPrice(k)), q = l.length && top(l, k => worth(o, k)); if (q && q.v >= T.buyChip) return ['buyimp:' + q.k]; } if (R.max - R.hp >= 6 && have >= P.patch) return ['patch']; const l = f.buy.filter(k => have >= N.cardPrice(k)), q = l.length && top(l, k => worth(o, k)); if (q && q.v >= T.buy) return ['buy:' + q.k]; return ['leave']; }
      if (f.what === 'STASH') { if (f.chip && worth(o, f.chip) >= T.chip) return ['implant']; if (R.max - R.hp >= 5) return ['heal']; return ['card']; } if (f.what === 'CRATE' && have >= 3) return ['pry']; if (f.what === 'MARKET' && have >= 20) return ['buy']; return ['leave'];
    }
    /** The plain street around the simple bot: the first way on, the first card of its own family, every implant, a patch-up when hurt. */
    function simple(C) {
      const o = N.runner(C), R = C.run, f = C.offer, F = FW.FAMILIES[N.familyOf(o)], own = F.grow.concat(F.sig); if (C.screen === 'street') return ['go:' + N.next(C)[0].id]; if (C.screen === 'fight') return [C.S.outcome ? 'continue' : simpleMove(C.S)];
      if (C.screen === 'reward') { if (!f.impTaken) return ['imp:' + f.imp]; return ['card:' + (f.cards.find(k => own.includes(k)) || f.cards[0])]; } if (C.screen === 'shop') return [R.max - R.hp >= 6 && N.purse(C) >= N.prices(C).patch ? 'patch' : 'leave'];
      if (f.what === 'STASH') return [R.max - R.hp >= 5 ? 'heal' : f.chip ? 'implant' : 'leave']; return ['leave'];
    }
    /** The bot's next moves for the street C, by name. */
    const next = (C, which) => which === 'simple' ? simple(C) : strong(C);
    /** Plays the street of C to its end; move: how a move is made (the joined game notes it), else straight to the rules. */
    function street(C, which, move) { let g = 0; while (C.run) { if (g++ > 5000 || C.S && C.S.turn > 80) { const l = C.screen === 'fight' ? 'end' : 'abandon'; if (g > 9000) throw new Error('the street does not end'); (move || (id => N.move(C, id)))(l); continue; } for (const id of next(C, which)) { const no = move ? move(id) : N.move(C, id); if (no) throw new Error('the bot\'s move ' + id + ' is refused: ' + no); if (!C.run || id !== 'continue' && C.screen === 'fight' && C.S.outcome) break; /* a play can end a fight before the turn does (CONTRAINDICATION) */ } } }
    return { W, T, NEED, holds, plan, simpleMove, duel, value, masked, cp, next, street, worth };
  }
  if (typeof module === 'object' && module.exports) module.exports = bots; else root.Bots = bots;
})(typeof self !== 'undefined' ? self : this);
