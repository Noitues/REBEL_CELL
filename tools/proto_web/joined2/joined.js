// The joined campaign: Slow Burn 13 (S: raids, map, ground, upgrades) leads, a street with four-wedge fights (N: street.js) decides whether the netrun you choose on the map is won.
// Pure rules, no page: joined(S, N) -> {begin, replay, digest, ...}. The same seed and moves give the same campaign, so seed + moves is the whole save.
'use strict';
(function (root) {
  const BUILD = 'J2.0', STAY = 0.1 /* staying behind burns this share of the evidence a raid began with, in every raid (designer 2026-12-25) */, MOVES = ['guard', 'post', 'block', 'trap', 'undo', 'start', 'step', 'fire', 'spring', 'settle', 'drive', 'rearm', 'twin', 'wire', 'gate', 'rewire', 'sacrifice', 'stay'], WHOLE = ['closeRaid', 'pick', 'leave'], OWN = ['run', 'back', 'runner', 'net', 'skip', 'on'];
  const errOf = r => typeof r === 'string' ? r : r && r.err || '';

  function joined(S, N) {
    const L = S.LEVERS; L.STAY = STAY; L.STAY_LAST = STAY; const plain = { newCampaign: S.newCampaign, run: S.run }; MOVES.concat(WHOLE).forEach(k => { plain[k] = S[k]; });
    let J = null; // the running game; only its moves are noted
    const world = () => S.G.worldOf(J.c.seed), siteName = d => S.SITE[world().districts[d].kind].name;

    /** Where the joined campaign is: gain, raid, work, map (the raid half), runner (who goes), net (on the street), hand (a line between the halves), end. */
    const phase = () => J.end ? 'end' : J.hand ? 'hand' : J.C.run ? 'net' : J.pend ? 'runner' : J.c.phase === 'end' ? 'runner' : J.c.phase;
    /** Whether the last netrun is what comes, or is being run. */
    const isLast = () => !J.end && J.c.phase === 'end';
    /** In words, for the bar at the top. */
    function where() {
      const p = phase(), raid = 'RAID ' + (J.c.raid + 1 + J.again), net = J.c.phase === 'end' ? 'LAST NETRUN' : 'NETRUN ' + J.c.raid; if (p === 'end') return J.end.won ? 'CAMPAIGN WON' : 'CAMPAIGN LOST';
      return { gain: J.c.raid ? 'AFTER RAID ' + J.c.raid : 'BEFORE RAID 1', work: 'AFTER RAID ' + J.c.raid, map: 'MAP', raid, runner: net, net, hand: 'AFTER ' + (J.hand ? J.hand.net : '') }[p];
    }

    // ---- one crew ----
    /** The netrun half follows the raid half: who was lost is gone with their deck, who is new comes with a starter deck. */
    function sync() { J.C.crew.filter(o => !J.c.crew.some(q => q.sign === o.cs)).forEach(o => N.gone(J.C, o.cs)); J.c.crew.filter(q => !J.C.crew.some(o => o.cs === q.sign)).forEach(q => N.join(J.C, q)); }
    /** After every move of the raid half: the crew, and whether the campaign is over. */
    function after() { sync(); if (J.end) return; if (J.c.phase === 'end' && !J.c.won) J.end = { won: false, why: 'hq' }; else if (!J.c.crew.length && J.c.phase !== 'raid') J.end = { won: false, why: 'nobody' }; }

    // ---- netruns ----
    /** The street behind netrun i of the map: its tier is the number of raids played, its own seed. */
    const street = i => ({ name: siteName(J.c.runs[i].d), tier: Math.min(3, J.c.raid), seed: J.c.runs[i].d * 16 + J.c.raid, d: J.c.runs[i].d });
    const LAST = { hq: true, name: 'CORP HQ', seed: 4099, tier: 4 }; // the same street and boss at every try, and never stronger for it
    const target = () => isLast() ? LAST : J.pend ? street(J.pend.i) : null;
    /** Chooses netrun i on the map. Nothing of it is yours yet: what it pays waits until it is won. drop: the upgrade to give up for the new one, as in Slow Burn. */
    function choose(i, drop) { const c = J.c; if (phase() !== 'map') return 'Not now.'; const no = plain.run(Object.assign({}, c, { results: c.results.map(q => Object.assign({}, q)) }), i, drop); if (no) return no; J.pend = { i, drop }; return ''; }
    function back() { if (phase() !== 'runner' || !J.pend) return 'Not now.'; J.pend = null; return ''; }
    function runner(sign) { if (phase() !== 'runner') return 'Not now.'; if (!J.c.crew.some(q => q.sign === sign)) return 'Nobody of that name.'; J.who = sign; J.tries += isLast() ? 1 : 0; return N.start(J.C, sign, target()) ? '' : 'Not now.'; }
    function net(id) { if (phase() !== 'net') return 'Not now.'; const no = N.move(J.C, id); if (!no) landed(); return no; }
    /** The street is over: what it means for the rest. */
    function landed() { const r = J.C.jn; if (!r || J.C.run) return; J.C.jn = null; done(r.won, r.sign, r.layer); }
    /** Test only: the netrun counts as won, with what the bot brings home on average. */
    function skip() { if (phase() === 'net') { const sign = J.who; if (!J.C.run.hq) J.C.street--; Object.assign(J.C, { run: null, S: null, offer: null, undo: [], screen: 'idle' }); N.haul(J.C, sign); done(true, sign, 0); return ''; } if (phase() !== 'runner') return 'Not now.'; const sign = J.c.crew[0].sign; J.who = sign; J.tries += isLast() ? 1 : 0; N.haul(J.C, sign); done(true, sign, 0); return ''; }
    function done(won, sign, layer) {
      const c = J.c, last = isLast(), t = target(), say = []; J.who = null;
      if (last) { J.nets.push({ last: true, tier: 4, sign, won, layer }); if (won) { J.end = { won: true, why: 'boss', sign }; return; } c.crew = c.crew.filter(q => q.sign !== sign); sync(); if (!c.crew.length) { J.end = { won: false, why: 'nobody', sign }; return; } again(c); const k = c.pair ? c.pair.length : 0; J.hand = { won, sign, last: true, net: 'LAST NETRUN', say: [sign + ' is lost at the corp HQ.', 'They hit back: a raid on ' + (k ? (k > 1 ? 'two sites' : 'your last site') + ', then your HQ.' : 'your HQ. Nothing else is left to hold.'), c.crew.length + (c.crew.length === 1 ? ' person' : ' people') + ' left. Hold the HQ, and somebody may try again.'] }; return; }
      const { i, drop } = J.pend, q = c.runs[i], name = 'NETRUN ' + c.raid; J.pend = null; J.nets.push({ tier: t.tier, sign, won, layer, d: q.d, kind: q.kind });
      if (won) {
        const had = S.rankIn(c.power, q.power); plain.run(c, i, drop); sync(); say.push(sign + ' is back.', 'You hold the ' + S.SITE[q.kind].name + '.'); const now = q.power ? S.rankIn(c.power, q.power) : 0; if (now > had) say.push('New: ' + S.POWER[q.power].name + (now > 1 ? ' ' + S.ROMAN[now] : '') + '.'); if (q.recruit) say.push('New in the crew: ' + q.recruit.sign + ' (' + q.recruit.kind + ').');
      } else { c.crew = c.crew.filter(x => x.sign !== sign); sync(); say.push(sign + ' is lost.', 'No new ground.'); if (!c.crew.length) { J.end = { won: false, why: 'nobody', sign }; return; } noGround(c); }
      J.hand = { won, sign, net: name, say };
    }
    /** The raid that follows a lost netrun: on the ground you had, over the streets Slow Burn draws when there is no netrun to take. */
    function noGround(c) {
      const w = S.G.worldOf(c.seed), seed = S.raidSeed(c.seed, c.raid), last = c.raid === L.RAIDS - 1, b = last && c.held.length ? S.G.offerLast(w, c.held, c.open, seed, c.lasting) : null;
      c.base = b ? b.base : S.G.drawBase(w, c.held, c.open, seed, c.next, { lasting: c.lasting }); c.pair = b ? b.pair : null; c.start = c.base.start; c.hard = last || c.runs.some((q, i) => q.hard && i === lostOf(c)); c.runs = []; c.plays = []; c.builds = 0;
      Object.assign(c.results[c.results.length - 1] || {}, { heldThen: S.blocksHeld(c) }); c.phase = 'work'; plain.leave(c, null);
    }
    /**
     * The raid that follows a lost try at the corp HQ, by the rules of the last raid: it comes for places you still hold, two at most, and then for the HQ. Places that fell in a last raid are not held any more.
     * With none left it comes for the HQ alone, with the evidence of a raid on the HQ alone. Its streets and its people are drawn anew.
     */
    function again(c) {
      const w = S.G.worldOf(c.seed); c.held = c.held.filter(d => !J.fell.includes(d)); J.fell = []; c.lasting = S.standOn(c, c.held, c.open); const g = S.groundNow(c); c.standing = Object.assign({}, c.standing, { blocks: c.standing.blocks.filter(e => g.streets[e] === S.YOURS), traps: c.standing.traps.filter(q => g.corners[q.n] === S.YOURS) });
      J.again++; const seed = S.raidSeed(c.seed, L.RAIDS - 1) + J.again, b = c.held.length ? S.G.offerLast(w, c.held, c.open, seed, c.lasting) : null; delete c.won;
      Object.assign(c, { raid: L.RAIDS - 1, next: w.home, base: b ? b.base : S.G.drawBase(w, c.held, c.open, seed, w.home, { lasting: c.lasting }), pair: b ? b.pair : null, hard: true, runs: [], plays: [], offer: [], builds: 0, gains: 0, phase: 'raid' }); c.start = c.base.start;
      c.s = S.newRaid(seed, { raid: c.raid, hard: true, power: c.power, gone: c.gone, world: c.seed, held: c.held, open: c.open, lasting: c.lasting, target: c.next, base: c.base, crew: c.crew, who: null, standing: c.standing, hq: c.hq }); c.met = S.KINDS.filter(k => c.met.includes(k) || c.s.kit[k] > 0);
    }
    const lostOf = c => { const q = J.nets[J.nets.length - 1]; return c.runs.findIndex(x => x.d === q.d); };
    function on() { if (phase() !== 'hand') return 'Not now.'; J.hand = null; return ''; }
    const own = { run: choose, back, runner, net, skip, on };

    /** Who would be left for the last netrun after either answer to the question who stays behind: {stay, out}, -1 where the HQ would not stand; null in the other raids. Before the raid is over it counts nobody else as lost. */
    function leftFor(s) { if (!s || J.c.raid !== L.RAIDS - 1 || s.phase !== 'stay') return null; const n = J.c.crew.length - s.left.length; if (s.asks.length) return { stay: n - 1, out: n }; const end = (ev, gone) => { const f = S.fate(s, ev); return J.c.hq - f.cost <= 0 ? -1 : n - (gone || f.gone ? 1 : 0); }; return { stay: end(Math.max(0, s.ev - S.stayBurns(s)), true), out: end(s.ev, false) }; }

    // ---- moves ----
    function note(name, args, r) {
      const no = errOf(r), l = J.moves, last = l[l.length - 1], a = args.map(x => x === undefined ? null : x); while (a.length && a[a.length - 1] === null && name !== 'leave' && name !== 'pick') a.pop();
      if (name === 'step' && last && last.m === 'step' && !no) last.n++; else { const e = { m: name, t: Math.round((J.now() - J.t0) / 1000) }; if (name === 'step') e.n = 1; if (a.length) e.a = a; if (no) e.no = no; l.push(e); } if (J.told) J.told(name, args, no);
    }
    // The page and the bots call the rules of Slow Burn as before. Those calls that belong to the running game are noted, and choosing a netrun no longer wins it.
    MOVES.forEach(k => { S[k] = (s, ...a) => { const mine = J && s === J.c.s && phase() === 'raid', r = plain[k](s, ...a); if (mine && (k !== 'settle' || r)) note(k, a, r); return r; }; });
    WHOLE.forEach(k => { S[k] = (c, ...a) => { const mine = J && c === J.c, s = c.s, r = mine && (J.hand || J.pend || J.end) ? 'Not now.' : plain[k](c, ...a); if (mine && k === 'closeRaid' && !r && s.goals) J.fell = s.goals.filter(q => q.fell).map(q => q.d); if (mine) { after(); note(k, a, r); } return r; }; });
    S.run = (c, i, drop) => J && c === J.c ? move('run', i, drop) : plain.run(c, i, drop);
    /** Any move by its name, as in the log. */
    function move(name, ...a) { if (own[name]) { const r = own[name](...a); note(name, a, r); return r; } if (MOVES.includes(name)) return errOf(S[name](J.c.s, ...a)); if (WHOLE.includes(name)) return errOf(S[name](J.c, ...a)); return 'No such move: ' + name; }

    // ---- a game ----
    /** jump: false, 'raid4' (at the last raid) or 'last' (at the last netrun), as if everything before was played, settled by the seed. */
    function begin(seed, jump) {
      const c = plain.newCampaign(seed, jump ? 'last' : false); J = { seed, jump: jump || false, c, C: N.cell(seed, c.crew), pend: null, who: null, hand: null, end: null, nets: [], tries: 0, again: 0, fell: [], moves: [], now: () => Date.now(), t0: Date.now(), told: null };
      if (jump) { [1, 2].forEach(t => { const q = c.crew[(t - 1) % c.crew.length]; N.haul(J.C, q.sign); }); const i = Math.max(0, c.runs.findIndex(q => q.power)), who = c.crew[c.crew.length - 1].sign; if (c.phase === 'map') { N.haul(J.C, who); plain.run(c, i, c.runs[i].power && S.mustDrop(c, c.runs[i].power) ? 'none' : undefined); } sync(); }
      if (jump === 'last') { const s = c.s; s.ev = 14; s.phase = 'done'; s.result = Object.assign({ clean: false, left: s.ev }, S.fate(s, s.ev), { gone: false, drop: 0 }); plain.closeRaid(c); after(); }
      return J;
    }
    /** Plays a saved game again. */
    function replay(game, each) { begin(game.seed, game.jump); const j = J; (game.moves || []).forEach(e => { for (let i = 0; i < (e.n || 1); i++) { const r = move(e.m, ...(e.a || [])); if (each) each(e, j, r, i); } }); return j; }
    const saved = () => ({ build: BUILD, seed: J.seed, jump: J.jump, moves: J.moves });
    /** What is the same after the same moves: of the raids alone, and of everything. */
    const digestRaid = c => N.hash([c.raid, c.hq, c.held, c.open, c.crew, c.power, c.gone, c.lasting, c.standing, c.results, c.phase, c.offer, c.next, c.start, c.runs.map(q => [q.d, q.hard, q.power, q.recruit]), c.s && [c.s.t, c.s.round, c.s.ev, c.s.steps, c.s.phase, c.s.who, c.s.blocks, c.s.traps, c.s.units.map(u => [u.id, u.n, u.kind]), c.s.crew, c.s.left]]);
    const digest = () => N.hash([digestRaid(J.c), N.digest(J.C), phase(), J.pend, J.hand, J.end, J.nets, J.tries, J.again, J.fell]);
    return { BUILD, STAY, leftFor, MOVES, WHOLE, OWN, S, N, plain, begin, replay, move, phase, where, isLast, target, street, saved, digest, digestRaid, sync, siteName, get game() { return J; }, set game(j) { J = j; } };
  }
  if (typeof module === 'object' && module.exports) module.exports = joined; else root.Joined = joined;
})(typeof self !== 'undefined' ? self : this);
