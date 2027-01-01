// The joined campaign (J2.11): netruns of three tiers on a map you choose freely from, Heat that draws raids, and the corp HQ. The raids are those of Slow Burn 13 (S: raid_rules.js), a street with four-wedge fights (N: street.js) decides whether a netrun is won.
// What a campaign grows by is in growth.js (GR). Pure rules, no page: joined(S, N, GR) -> {begin, replay, digest, ...}. The same seed and moves give the same campaign, so seed + moves is the whole save.
'use strict';
(function (root) {
  const BUILD = 'J2.13', SAME = [] /* builds with the same rules: their saves go on */, STAY = 0.1 /* staying behind burns this share of the evidence a raid began with, in every raid (designer 2026-12-25) */, MOVES = ['guard', 'post', 'block', 'trap', 'undo', 'start', 'step', 'fire', 'spring', 'settle', 'drive', 'rearm', 'aim', 'twin', 'wire', 'gate', 'rewire', 'sacrifice', 'stay'], WHOLE = ['closeRaid', 'pick', 'leave'], OWN = ['run', 'hq', 'back', 'runner', 'net', 'skip', 'on', 'level', 'stick', 'shift', 'repair', 'recruit', 'pull', 'stand'];
  const errOf = r => typeof r === 'string' ? r : r && r.err || '', NOT = 'Not now.', POOR = 'Not enough credits.';

  function joined(S, N, GR) {
    const L = S.LEVERS, W = S.G, LAST_KIND = L.RAIDS - 1, TOP = GR.LINES[GR.LINES.length - 1], plain = { newCampaign: S.newCampaign, run: S.run }; L.STAY = STAY; L.STAY_LAST = STAY; MOVES.concat(WHOLE).forEach(k => { plain[k] = S[k]; });
    let J = null; // the running game; only its moves are noted
    const rngOf = (k, n) => W.rng(J.c.seed * 113 + k * 7 + n * 1009), siteKind = d => world().districts[d].kind, siteName = d => S.siteName(J.c.seed, d);
    const world = () => W.worldOf(J.c.seed), cap = s => s.charAt(0).toUpperCase() + s.slice(1);

    // ---- where the corp HQ stands ----
    /**
     * The corp HQ is a place on the map of its own: no district, no blocks of its own, never yours. w.districts[CORP] is that place; it is no part of the list, so nothing that goes through the districts meets it.
     * It stands OUT blocks outside of the last ground anybody can take, in the far part of the city; which place, the seed says. Raids start there only when no other corp site is left that they could come from.
     */
    const CORP = -9, OUT = [3, 5]; { const bare = W.worldOf; W.worldOf = seed => { const w = bare(seed); if (!w.districts[CORP]) w.districts[CORP] = corpSite(w); return w; }; Object.defineProperty(S.SITE, 'CORP', { value: { name: 'CORP HQ', mark: 'C', say: () => 'It is never yours.' } }); }
    function corpSite(w) {
      const own = new Set(), mine = new Set(), home = w.districts[w.home]; w.districts.forEach(d => d.lots.forEach(k => S.LOTS[k].corners.forEach(n => { own.add(n); if (d === home || d.size >= GR.CITY.SIZE) mine.add(n); }))); const d = W.far(S.CITY.adj, [...mine]), off = p => Math.hypot(p.x - home.x, p.y - home.y), l = W.PLACES.filter(p => !own.has(p.n) && d[p.n] >= OUT[0] && d[p.n] <= OUT[1]).sort((a, b) => off(b) - off(a) || a.n - b.n), p = l[Math.floor(W.rng(w.seed * 137 + 5)() * Math.ceil(l.length / 3))];
      return { i: CORP, site: p.n, house: p.house, x: p.x, y: p.y, lots: [], next: [], size: 0, kind: 'CORP' };
    }

    // ---- the city: which district is of which tier ----
    const CITIES = new Map(), bossOf = seed => N.BOSSES[(seed % N.BOSSES.length + N.BOSSES.length) % N.BOSSES.length];
    /** The boss of this campaign: {id, nm, say, abilities, names, lines}. */
    const boss = () => { const id = J.city.boss, E = N.FW.ENEMIES[id]; return Object.assign({ id, nm: E.nm, say: E.say }, N.FW.BOSS[id]); };
    /** The tiers of a city: {district: 1 to 3}, {district of tier 3: what of the boss it switches off}; null when it does not offer enough. By the way to your HQ, with some luck: the farthest are tier 3. Your first sites and districts too small for a netrun have none. */
    function tiersOf(seed) {
      const w = W.worldOf(seed), C = GR.CITY, r = W.rng(seed * 151 + 9), d = W.far(S.CITY.adj, w.districts[w.home].site), l = w.districts.filter(q => q.i !== w.home && !w.start.includes(q.i) && q.size >= C.SIZE).map(q => ({ i: q.i, v: d[q.site] + r() * C.JITTER })).sort((a, b) => a.v - b.v || a.i - b.i), n = l.length - C.T3; if (n < C.T1 + C.T2) return null;
      const one = Math.max(C.T1, Math.min(n - C.T2, Math.round(n / 2))), tier = {}, off = {}; l.forEach((q, k) => { tier[q.i] = k < one ? 1 : k < n ? 2 : 3; });
      const get = (most, had) => { const own = had.slice(); for (let i = 0; i < own.length; i++) w.districts[own[i]].next.forEach(x => { if (tier[x] <= most && !own.includes(x)) own.push(x); }); return own; }, a = get(1, [w.home].concat(w.start)), b = get(2, a), z = get(3, b), count = (o, t) => o.filter(x => tier[x] === t).length; if (count(a, 1) < C.REACH1 || count(b, 2) < C.REACH2 || count(z, 3) < C.T3) return null;
      const boss = bossOf(seed), abilities = N.FW.BOSS[boss].abilities; W.deal(abilities, abilities.length, r).forEach((k, i) => { const q = l.filter(x => tier[x.i] === 3)[i]; if (q) off[q.i] = k; }); return { seed, tier, off, boss };
    }
    /** The city of a campaign: the first from its seed on that offers enough. */
    function cityOf(seed) { if (CITIES.has(seed)) return CITIES.get(seed); let q = null; for (let k = 0; k < GR.CITY.TRIES && !q; k++) q = tiersOf(seed + k * GR.CITY.STEP); if (!q) throw new Error('no city offers enough: seed ' + seed); CITIES.set(seed, q); return q; }

    // ---- where the campaign is ----
    /** gain, raid, work (the raid half), map (at the HQ, between raids), stop (at the HQ, a raid at hand: J2.9), runner (who goes), net (on the street), hand (a line between the halves), stick (a sticker to place), end. */
    const phase = () => J.end ? 'end' : J.hand ? 'hand' : J.C.run ? 'net' : J.pend ? 'runner' : J.earn.length ? 'stick' : J.c.phase;
    /** At your HQ, between raids or with one at hand: levels, stickers, repair and recruiting. */
    const atHq = () => ['map', 'stop'].includes(phase());
    const isLast = () => !!J.pend && !!J.pend.hq;
    const raidNo = () => J.raids + 1, raidName = () => 'RAID ' + raidNo();
    /** In words, for the bar at the top. */
    function where() { const p = phase(); return { end: J.end && J.end.won ? 'CAMPAIGN WON' : 'CAMPAIGN LOST', gain: 'NEW UPGRADE', work: 'AFTER RAID ' + J.raids, map: 'YOUR HQ', stop: 'YOUR HQ, ' + raidName() + ' COMES', raid: raidName(), runner: J.pend ? target().name : '', net: J.C.run ? J.C.run.name : '', hand: J.hand ? 'AFTER ' + J.hand.net : '', stick: 'NEW STICKER' }[p]; }

    // ---- stickers on /root ----
    /** How many wedges are cracked: one for every fifth of the HQ's health that is gone. Wedge 1 cracks first. */
    const cracked = () => Math.min(GR.WEDGES, Math.floor((L.HQ - J.c.hq) / (L.HQ / GR.WEDGES)));
    /** Whether sticker k is on a wedge that is not cracked. */
    const has = k => { const i = J.root.indexOf(k); return i >= 0 && i >= cracked(); };
    const crewMax = () => has('SAFEHOUSE') ? GR.STICK.SAFEHOUSE : L.CREW_MAX;
    /** The three stickers to choose from for what was reached, none you have. */
    function stickers() { if (!J.earn.length) return []; const l = Object.keys(GR.STICKER).filter(k => !J.root.includes(k)); return W.deal(l, GR.STICKERS, rngOf(3, J.got.length)); }
    /** Places sticker k on an empty wedge, 0 to 4. */
    function stick(k, i) { if (phase() !== 'stick') return NOT; if (!stickers().includes(k)) return 'Not on offer.'; if (!(i >= 0 && i < GR.WEDGES) || J.root[i]) return 'Choose a wedge without a sticker.'; J.root[i] = k; J.got.push(J.earn.shift()); flow(); return ''; }
    /** Moves the sticker of one wedge to another, between raids; two change places. */
    function shift(a, b) { if (!atHq()) return NOT; const ok = i => i >= 0 && i < GR.WEDGES; if (!ok(a) || !ok(b) || a === b || !J.root[a]) return 'No sticker there.'; const x = J.root[a]; J.root[a] = J.root[b]; J.root[b] = x; redo(); return ''; }
    function earned(k) { if (!J.got.includes(k) && !J.earn.includes(k) && J.got.length + J.earn.length < GR.WEDGES) J.earn.push(k); }

    // ---- one crew ----
    /** The netrun half follows the raid half: who was lost is gone with their deck, who is new comes with a starter deck. */
    function sync() { J.C.crew.filter(o => !J.c.crew.some(q => q.sign === o.cs)).forEach(o => N.gone(J.C, o.cs)); Object.keys(J.locks).filter(k => !J.c.crew.some(q => q.sign === k)).forEach(k => { delete J.locks[k]; }); J.c.crew.filter(q => !J.C.crew.some(o => o.cs === q.sign)).forEach(q => N.join(J.C, q)); }
    /** What everybody brings to a raid: {call sign: [signature, majors, minors]}. */
    const talents = () => { const o = {}; J.C.crew.forEach(q => { o[q.cs] = N.brings(q); }); return o; };
    const cell = id => J.C.crew.some(o => N.talents(o).includes(id));
    /** After every move: the crew, what the raid half has to know, and whether the campaign is over. */
    function after() { sync(); const c = J.c; c.shape = { choice: cell('TRAINER') ? GR.LINE.TRAINER : 0, builds: has('ENTRENCH') ? GR.STICK.ENTRENCH : 0, scorch: has('SCORCHED') }; if (J.end) return; if (c.hq <= 0) J.end = { won: false, why: 'hq' }; else if (!c.crew.length && c.phase !== 'raid') J.end = { won: false, why: 'nobody' }; }
    /** Who could join next: {sign, kind}. */
    function candidate() { const c = J.c; let k = c.signs, sign = S.signOf(c.seed, k); while (c.crew.some(q => q.sign === sign) && k < c.signs + S.SIGNS.length) sign = S.signOf(c.seed, ++k); return { sign, kind: W.deal(S.CLASSES, 1, rngOf(5, c.signs))[0] }; }
    function joins(q) { J.c.crew = J.c.crew.concat(q); J.c.signs++; sync(); if (has('BENCH')) J.free[q.sign] = (J.free[q.sign] || 0) + 1; }

    // ---- the site lock (J2.6) ----
    /** Where somebody is locked: {d: the district, tier: of the netrun that put them there}, or null. */
    const lockOf = cs => J.locks[cs] || null;
    /** Those who may run now, in the order of the crew: everybody not locked at a site. */
    const free = () => J.C.crew.filter(o => !lockOf(o.cs));
    /** Where everybody locked stands, as a raid is given it: {call sign: district}. */
    const lockedAt = () => Object.fromEntries(Object.keys(J.locks).sort().map(k => [k, J.locks[k].d]));
    /** The kind of raid that pulling somebody out would draw now, or null: only a line that is crossed draws one, past the last there is none left. */
    const pullHeat = () => GR.PULL_OUT[Math.min(J.pulled, GR.PULL_OUT.length - 1)], pullDraws = () => { const h = J.heat + pullHeat(); return crossed(h) > crossed(J.heat) ? crossed(h) - 1 : null; };
    /** What pulling cs out means: {heat, kind: of the raid it draws or null, hard, no: why not}. */
    const pullOf = cs => { const l = lockOf(cs), kind = pullDraws(); return { heat: pullHeat(), kind, hard: !!l && kind !== null && hardOf(l, kind), no: !['map', 'runner'].includes(phase()) ? NOT : !l ? cs + ' is not locked at a site.' : '' }; };
    /** Pulls somebody out of the site they are locked at: free at once, for Heat. The site stays yours. A raid this draws comes now, with the hardness of the netrun they left; a netrun chosen before it is not begun. */
    function pull(cs) {
      const q = pullOf(cs); if (q.no) return q.no; const l = J.locks[cs]; J.locks = Object.assign({}, J.locks); delete J.locks[cs]; J.heat += q.heat; J.pulled++; J.pulls.push({ sign: cs, d: l.d, heat: J.heat, raid: q.kind !== null, after: J.nets.length }); if (q.kind === null) return '';
      J.due = { kind: q.kind, hard: q.hard, now: true }; J.pend = null; J.free8 = []; J.c.phase = 'wait'; flow(); return '';
    }

    // ---- levels ----
    /** What somebody may choose at the next level, and whether they may now: {offers, no: why not}. */
    const levelOf = cs => { const o = J.C.crew.find(x => x.cs === cs); return { offers: N.offers(J.C, cs), no: !o ? 'Nobody of that name.' : o.level >= GR.MAX_LEVEL ? 'Level ' + GR.MAX_LEVEL + ' is the highest.' : J.levels < 1 && !J.free[cs] ? 'No level to give.' : '' }; };
    /** One level for somebody, between raids: choice i of theirs. A level only they can use goes first. */
    function level(cs, i) {
      if (!atHq()) return NOT; const q = levelOf(cs); if (q.no) return q.no; if (!q.offers[i]) return 'Not on offer.'; const o = J.C.crew.find(x => x.cs === cs), first = o.level === 1, no = N.raise(J.C, cs, i); if (no) return no;
      if (J.free[cs]) { J.free[cs]--; if (!J.free[cs]) delete J.free[cs]; } else { J.levels--; J.spent++; if (first && has('DISCIPLINE')) J.free[cs] = (J.free[cs] || 0) + 1; } if (J.spent >= 5) earned('five'); return '';
    }

    // ---- the HQ between raids ----
    const priced = ([p, more], n, half) => Math.max(1, Math.ceil(Math.max(1, Math.round((p + more * n) * GR.PRICE)) * (half ? GR.STICK.HARDLINE : 1)) - (has('BUDGET') ? GR.STICK.BUDGET : 0));
    const repairPrice = more => priced(GR.REPAIR, J.repairs + (more || 0), has('HARDLINE')), recruitPrice = () => priced(GR.RECRUITING, J.recruits, false);
    const noRepair = () => !atHq() ? NOT : J.c.hq >= L.HQ ? 'The HQ is whole.' : J.C.credits < repairPrice() ? POOR : '', noRecruit = () => !atHq() ? NOT : J.c.crew.length >= crewMax() ? 'Your crew is full.' : J.C.credits < recruitPrice() ? POOR : '';
    function repair() { const no = noRepair(); if (no) return no; J.C.credits -= repairPrice(); J.paid += repairPrice(); J.repairs++; J.c.hq = Math.min(L.HQ, J.c.hq + GR.HEAL); redo(); return ''; }
    function recruit() { const no = noRecruit(); if (no) return no; J.C.credits -= recruitPrice(); J.paid += recruitPrice(); J.recruits++; joins(candidate()); redo(); return ''; }

    /** Pieces for the raid at hand (J2.13), at the stop before it: a roadblock (WALL) or a trap of any kind. Every one makes the next of its sort dearer for the rest of the campaign; taken back before the raid is opened it costs nothing. */
    const sortOf = k => k === 'WALL' ? 'wall' : S.KINDS.includes(k) ? 'trap' : '', inBag = sort => sort === 'wall' ? J.bag.blocks : J.bag.traps.length, buyPrice = (sort, more) => priced(GR.BUY[sort], J.bought[sort] + (more || 0), false), bagged = () => J.bag.blocks || J.bag.traps.length ? { blocks: J.bag.blocks, traps: J.bag.traps.slice() } : null;
    const noBuy = k => phase() !== 'stop' ? 'Only at your HQ with a raid at hand.' : !sortOf(k) ? 'No such piece.' : inBag(sortOf(k)) >= GR.BUY[sortOf(k)][2] ? 'No more than ' + GR.BUY[sortOf(k)][2] + ' for one raid.' : J.C.credits < buyPrice(sortOf(k)) ? POOR : '';
    function buy(k) { const no = noBuy(k); if (no) return no; const t = sortOf(k), p = buyPrice(t); J.C.credits -= p; J.paid += p; J.bought[t]++; J.bag = t === 'wall' ? { blocks: J.bag.blocks + 1, traps: J.bag.traps } : { blocks: J.bag.blocks, traps: J.bag.traps.concat(k) }; return ''; }
    function unbuy(k) { if (phase() !== 'stop') return NOT; const t = sortOf(k), i = J.bag.traps.lastIndexOf(k); if (!t || (t === 'wall' ? !J.bag.blocks : i < 0)) return 'You have not bought that.'; J.bought[t]--; const p = buyPrice(t); J.C.credits += p; J.paid -= p; J.bag = t === 'wall' ? { blocks: J.bag.blocks - 1, traps: J.bag.traps } : { blocks: J.bag.blocks, traps: J.bag.traps.filter((_, q) => q !== i) }; return ''; }

    // ---- Heat ----
    const crossed = h => GR.LINES.filter(x => h >= x).length;
    /** The Heat a netrun adds now. Past the last line the first netrun after a raid is no exception any more: there every one draws a raid. */
    const heatOf = q => J.cool && J.heat < TOP && has('GHOST') ? 0 : GR.HEAT[q.retake ? 'retake' : q.tier];
    /** The kind of raid a netrun draws, 0 to 3, or null. */
    const drawsOf = q => { if (J.heat >= TOP) return LAST_KIND; const h = J.heat + heatOf(q); return crossed(h) > crossed(J.heat) ? crossed(h) - 1 : null; };
    /** The Heat after n more, and where the next raid comes. */
    const heatSay = (n, ahead) => { const h = J.heat + (ahead ? n : 0), next = GR.LINES.find(v => v > h); return 'Heat ' + h + ' (+' + n + '). ' + (next ? 'Raid at ' + next + '.' : 'Every netrun draws a raid now.'); };
    const hardOf = (q, kind) => kind === LAST_KIND || q.tier >= GR.HARD_FROM;

    /** What changes at the HQ may change what is on offer; with a raid at hand nothing is. */
    const redo = () => { if (J.c.phase === 'map') toMap(); };

    // ---- netruns on offer ----
    const wonOf = t => J.won[t], openTier = t => t === 1 || t === 2 && wonOf(1) >= GR.OPEN2 || t === 3 && wonOf(2) >= GR.OPEN3, hqOpen = () => wonOf(2) >= GR.HQ;
    /** What of the boss is switched off. */
    const bossOff = () => J.off.slice().sort();
    /**
     * Every netrun beside your ground: c.runs, [{d, tier, retake, kind, wins: districts it adds, size: blocks, back: those of them you left clean, recruit, ability: what of the boss it switches off}], the tiers you have not reached in J.shut.
     * Ground in the DMZ comes back with any netrun beside it and is on offer itself only when nothing else is.
     */
    function toMap() {
      const c = J.c, w = world(), T = J.city.tier, mine = [w.home].concat(c.held), near = w.districts.filter(q => !mine.includes(q.i) && q.size >= GR.CITY.SIZE && q.next.some(i => mine.includes(i))), size = l => l.reduce((a, i) => a + w.districts[i].size, 0);
      const make = q => { const wins = W.wins(w, c.held, c.open, q.i), retake = J.had.includes(q.i) || !T[q.i]; return { d: q.i, tier: retake ? 1 : T[q.i], retake, kind: q.kind, wins, size: size(wins), back: size(wins.slice(1)), hard: false, power: null, recruit: null, ability: !retake && J.city.off[q.i] || null }; };
      const all = near.map(make); c.runs = all.filter(q => !c.open.includes(q.d) && openTier(q.tier)); J.shut = all.filter(q => !c.open.includes(q.d) && !openTier(q.tier)); if (!c.runs.length) c.runs = all.filter(q => c.open.includes(q.d)); if (!c.runs.length && !hqOpen()) { c.runs = J.shut; J.shut = []; }
      const r = rngOf(11, J.nets.length), roll = r(), at = Math.floor(r() * c.runs.length); if (c.runs.length && c.crew.length < crewMax() && roll < GR.RECRUIT) c.runs[at].recruit = candidate(); // the one who could be hired at the HQ: it is one person
      c.phase = 'map'; c.base = null; c.pair = null; c.offer = []; c.plays = []; c.builds = 0; c.next = aim(c.held);
    }

    // ---- raids ----
    /** The site they come for: fixed when the raid before it is over, another only when that one is not yours any more; your HQ when you hold nothing else. */
    const aim = held => !held.length ? world().home : held.includes(J.c.next) ? J.c.next : W.drawSite(world(), held, S.raidSeed(J.c.seed, J.raids), (l => l.length ? l : held)(held.filter(d => !J.c.hit.includes(d))));
    /**
     * The streets of a raid of this kind on this ground: {base, pair, next, dropped: works in the way of every draw, lifted for it}. They are drawn as in Slow Burn. Deep in the corp's ground a site can be too far from every corp district for that:
     * then they come for another of your sites, then for your HQ, then the same with other closed streets, then through the DMZ as if it was theirs. When you hold so much that all of this fails they start at the corp HQ, at Heat 100 straight for your HQ. That way is always there (check.js ways: 200 cities).
     */
    function streets(held, open, kind, turn) {
      const w = world(), seed = S.raidSeed(J.c.seed, kind) + turn * 100003, had = J.c.lasting, key = JSON.stringify([J.c.seed, held, open, kind, turn, aim(held), had]); if (J.ways.key === undefined) J.ways = { key: 1, map: new Map() }; if (J.ways.map.has(key)) return J.ways.map.get(key);
      const find = (w, lasting, open, tries) => { const from = new Map(), g = W.groundOf(w, held, open), able = (d, off) => { if (!from.has(d)) from.set(d, W.startsOf(w, held, open, d, lasting).filter(q => g.corners[q.n] !== W.YOURS).map(q => q.d)); return from.get(d).some(v => v >= W.LEVERS.WAY[0] - off && v <= W.LEVERS.WAY[1] + off); }; for (let k = 0; k < tries; k++) { const sd = seed + k * 1000003; if (kind === LAST_KIND && held.length && w === world()) for (const q of W.lastPairs(w, held, sd)) if (able(q.pair[0], LOOK[0])) { const base = W.drawLast(w, held, open, sd, q.pair, { lasting, view: q.view }); if (base) return { base, pair: q.pair, next: w.home }; } const first = kind === LAST_KIND ? w.home : aim(held), l = [first].concat(W.deal(held.filter(d => d !== first), held.length, W.rng(sd)), first === w.home ? [] : w.home); for (const d of l) if (able(d, LOOK[1])) { try { return { base: W.drawBase(w, held, open, sd, d, { lasting }), pair: null, next: d }; } catch (e) { if (!/no streets|nobody gets/.test(e.message)) throw e; } } } return null; };
      let q = null, dropped = 0, dmz = open; for (const o of open.length ? [open, []] : [open]) for (const d of had.length ? [0, had.length] : [0]) if (!q) { q = find(w, had.slice(0, had.length - (dropped = d)), dmz = o, 2); }
      if (!q) { const all = Object.assign({}, w, { districts: w.districts.concat(w.districts[CORP]) }); for (const d of had.length ? [0, had.length] : [0]) if (!q) q = find(all, had.slice(0, had.length - (dropped = d)), dmz = [], 12); } if (q) Object.assign(q, { dropped, open: dmz }); else throw new Error('no way for a raid: city ' + J.c.seed + ', held ' + held.join() + ', kind ' + kind); J.ways.map.set(key, q); return q;
    }
    const LOOK = [3, 11]; // blocks more or less than WAY that drawLast and drawBase ever go to: without a corp site in there they cannot find anything, and need not be asked
    const turnOf = kind => J.extra + (kind === LAST_KIND ? J.late : 0);
    /** What newRaid is given: this kind of raid on this ground with this crew. */
    function orders(kind, hard, held, open, crew) { const c = J.c, q = streets(held, open, kind, turnOf(kind)); return { q, seed: S.raidSeed(c.seed, kind) + turnOf(kind) * 100003, opts: { raid: kind, hard, power: c.power, gone: c.gone, world: c.seed, held, open: q.open, lasting: q.dropped ? c.lasting.slice(0, c.lasting.length - q.dropped) : c.lasting, target: q.next, base: q.base, crew, locks: lockedAt(), who: null, standing: c.standing, hq: c.hq, talents: talents(), dealt: cell('PACK') ? GR.LINE.PACK : 0, early: has('EARLY'), bought: bagged(), more: GR.WAVE.EVIDENCE[kind] + (kind === LAST_KIND ? J.late * GR.MORE_EVIDENCE : 0) } }; }
    /** The raid a netrun on the map would draw, won or lost: {kind, hard, from: the district they start from, target, pair, way, streets, s}, or null. It is the very raid that follows, but for what the crew changes until then. */
    function ahead(i, lost) { const c = J.c, q = c.runs[i], kind = q && drawsOf(q); if (!q || kind === null) return null; const g = lost ? c : W.after(world(), c.held, c.open, q.d), hard = hardOf(q, kind), o = orders(kind, hard, g.held, g.open, c.crew); const s = S.newRaid(o.seed, o.opts); return Object.assign({ kind, hard, from: o.q.base.start, target: o.q.next, pair: o.q.pair, s }, S.wayOf(s)); }
    /** The raid at hand while you stop at your HQ (J2.9): {kind, hard, target, from, pair, way, streets, s}, or null. The very raid that comes, but for what you still do before it. */
    function coming() { if (phase() !== 'stop') return null; const c = J.c, { kind, hard } = J.due, o = orders(kind, hard, c.held, c.open, c.crew), s = S.newRaid(o.seed, o.opts); return Object.assign({ kind, hard, from: o.q.base.start, target: o.q.next, pair: o.q.pair, s }, S.wayOf(s)); }
    /** On from that stop: the posts, then the raid. */
    function stand() { if (phase() !== 'stop') return NOT; openRaid(); return ''; }
    /** The raid that has just begun once more, for measurements. */
    const again = () => { const c = J.c, o = orders(c.raid, c.hard, c.held, c.open, c.crew); return S.newRaid(o.seed, o.opts); };
    function openRaid() { const c = J.c, { kind, hard } = J.due, o = orders(kind, hard, c.held, c.open, c.crew); J.due = null; c.raid = kind; c.hard = hard; c.pair = o.q.pair; c.next = o.q.next; c.base = o.q.base; c.start = c.base.start; c.lasting = o.opts.lasting; c.runs = []; c.offer = []; c.plays = []; c.phase = 'raid'; c.s = S.newRaid(o.seed, o.opts); c.met = S.KINDS.filter(k => c.met.includes(k) || c.s.kit[k] > 0); }
    /** After a raid, before what it leaves is chosen. */
    S.HOOK.next = c => {
      const s = c.s, r = c.results[c.results.length - 1], hunted = u => u.out && u.n >= 0 && S.lineAt(s, 'HEAD', u.n); J.raids++; r.no = J.raids; r.heat = J.heat; r.after = J.nets.length; J.free8 = Object.keys(J.locks).filter(k => c.crew.some(q => q.sign === k)).sort(); J.locks = {}; J.pulled = 0; J.bag = { blocks: 0, traps: [] }; if (s.raid === LAST_KIND) J.late++; else if (J.after) J.extra++; J.after = false; J.cool = true; const say = [], pay = (n, id) => { J.C.credits += n; J.earnt += n; say.push(GR.LINES_OF[id].name + ': ' + n + ' credits.'); };
      if (s.haggled) pay(s.haggled, 'HAGGLE'); if (s.units.some(hunted)) pay(GR.LINE.HEAD, 'HEAD'); if (cell('BANK')) pay(GR.LINE.BANK, 'BANK'); if (cell('MENDER')) { const n = Math.min(L.HQ - c.hq, GR.LINE.MENDER); c.hq += n; if (n) say.push('MENDER: ' + n + '% HQ health.'); }
      if (J.free8.length) say.unshift(freeSay()); r.cell = say; if (r.clean) earned('clean'); c.next = aim(c.held); c.pair = null; c.raid = Math.min(LAST_KIND, crossed(J.heat)); c.runs = []; const q = streets(c.held, c.open, c.raid, turnOf(c.raid)); c.base = q.base; c.start = q.base.start;
    };
    /** Who the raid just over set free, in a line, or ''. */
    const freeSay = () => { const l = J.free8; return l.length ? 'Free again: ' + (l.length > 1 ? l.slice(0, -1).join(', ') + ' and ' + l[l.length - 1] : l[0]) + '.' : ''; };
    S.HOOK.left = () => { toMap(); };
    S.HOOK.picked = c => { if (J.netPick) { J.netPick = false; c.phase = 'wait'; c.offer = []; flow(); } else S.toWork(c); };
    /** On to what comes: an upgrade a netrun paid, the raid it drew (after one stop at your HQ, but for a raid drawn from there by a pull-out), or the map. */
    function flow() { const c = J.c; if (J.end || J.hand || J.earn.length || c.phase !== 'wait') return; if (J.pays > 0) { J.pays--; c.gains = 1; S.offerPicks(c); if (c.offer.length) { J.netPick = true; c.phase = 'gain'; return; } } if (!J.due) toMap(); else if (J.due.now) openRaid(); else { c.phase = 'stop'; c.runs = []; J.shut = []; c.offer = []; } }

    // ---- netruns ----
    const lv = t => GR.STREET[t], street = q => ({ name: siteName(q.d), tier: q.tier, seed: q.d * 16 + Math.min(15, J.tried[q.d] || 0), d: q.d, lv: lv(q.tier), teach: q.tier === 2 && !q.retake && wonOf(2) === GR.HQ - 1, more: has('OPEN') ? GR.STICK.OPEN : 0, first: has('SUPPLY') });
    const lastStreet = () => ({ hq: true, name: 'CORP HQ', seed: 4099, tier: 4, lv: lv(4), off: bossOff(), more: has('OPEN') ? GR.STICK.OPEN : 0, first: has('SUPPLY') }); // the same street and boss at every try, and never stronger for it
    const target = () => !J.pend ? null : J.pend.hq ? lastStreet() : street(J.c.runs[J.pend.i]);
    /** Which enemies wait there: only with the sticker LEAK. */
    const leak = i => has('LEAK') ? N.peek(J.C, i === 'hq' ? lastStreet() : street(J.c.runs[i])) : null;
    /** Chooses netrun i on the map. Nothing of it is yours yet: what it pays waits until it is won. */
    function choose(i) { if (phase() !== 'map') return NOT; if (!J.c.runs[i]) return 'Not on offer.'; J.pend = { i }; return ''; }
    function hq() { if (phase() !== 'map') return NOT; if (!hqOpen()) return 'It opens after ' + GR.HQ + ' tier 2 netruns won.'; J.pend = { hq: true }; return ''; }
    function back() { if (phase() !== 'runner') return NOT; J.pend = null; return ''; }
    function runner(sign) { if (phase() !== 'runner') return NOT; if (!J.c.crew.some(q => q.sign === sign)) return 'Nobody of that name.'; if (lockOf(sign)) return sign + ' stays at the ' + siteName(lockOf(sign).d) + ' until ' + raidName().toLowerCase() + ' is over. PULL OUT frees them for ' + pullHeat() + ' Heat.'; J.free8 = []; J.who = sign; J.tries += isLast() ? 1 : 0; J.purse = J.C.credits; return N.start(J.C, sign, target()) ? '' : NOT; }
    function net(id) { if (phase() !== 'net') return NOT; const no = N.move(J.C, id); if (!no) landed(); return no; }
    /** The street is over: what it means for the rest. */
    function landed() { const r = J.C.jn; if (!r || J.C.run) return; J.C.jn = null; done(r.won, r.sign, r.layer, r.how, r.at, r.had); }
    /** What decided a campaign that is over, in two lines from what happened: who fell when and at the boss, and the raid that cost most. */
    function verdict() {
      const e = J.end; if (!e) return []; const R = J.c.results, lost = [], out = [], runs = J.nets, and = l => l.length > 1 ? l.slice(0, -1).join(', ') + ' and ' + l[l.length - 1] : l[0] || '', raidOf = r => 'raid ' + (r.no || R.indexOf(r) + 1);
      const left = R.slice(), hit = r => [...new Set([r.gone ? r.who : ''].concat((r.behind || []).map(x => x.sign)))].filter(x => x).forEach(sign => { lost.push({ sign, at: 'in ' + raidOf(r) }); }); runs.forEach((q, i) => { if (!q.won) lost.push({ sign: q.sign, last: q.last, at: q.last ? 'at the corp HQ' + (q.layer ? q.layer >= N.HQ_DEPTH ? ', by the boss' : ', on step ' + q.layer : '') : 'in netrun ' + (i + 1) }); while (left.length && left[0].after !== undefined && left[0].after <= i + 1) hit(left.shift()); }); left.forEach(hit);
      const last = R[R.length - 1], fell = !e.won && e.why === 'hq', worst = R.reduce((a, r) => r.cost > 0 && !(fell && r === last) && (!a || r.cost > a.cost) ? r : a, null), tries = lost.filter(q => q.last);
      if (e.won) out.push(e.sign + ' beat ' + boss().nm + ' at the corp HQ' + (tries.length ? ', after ' + and(tries.map(q => q.sign)) + ' fell there' : ' at the first try') + '.'); else if (e.why === 'hq') out.push('Your HQ fell in ' + (last ? raidOf(last) : 'the raid') + (last ? ': ' + last.left + ' evidence was left to burn, and that cost it ' + last.cost + '%' : '') + '.'); else { const q = lost.find(x => x.sign === e.sign) || lost[lost.length - 1]; out.push('Nobody is left to run' + (q ? ': ' + q.sign + ' was the last, lost ' + q.at + (e.at ? ', ' + e.at + (e.how ? ' (' + e.how + ')' : '') : '') : '') + '.'); }
      const rest = e.won || e.why === 'hq' ? lost : lost.filter(q => q.sign !== (e.sign || (lost[lost.length - 1] || {}).sign)); out.push([rest.length ? (e.won || e.why === 'hq' ? 'Lost: ' : 'Before that: ') + and(rest.map(q => q.sign + ' ' + q.at)) + '.' : e.won || e.why === 'hq' ? 'Nobody was lost.' : '', worst ? (fell ? 'The raid that cost most before it: ' : 'The raid that cost most: ') + raidOf(worst) + ', HQ -' + worst.cost + '%.' : ''].filter(x => x).join(' ')); return out.filter(x => x);
    }
    /** Test only: the netrun counts as won, with what the bot brings home on average. */
    function skip() { const p = phase(); if (p !== 'net' && p !== 'runner') return NOT; const sign = p === 'net' ? J.who : (free()[0] || {}).cs; if (!sign) return 'Everybody is locked at a site. Pull somebody out first.'; if (p === 'net') { if (!J.C.run.hq) J.C.street--; Object.assign(J.C, { run: null, S: null, offer: null, undo: [], screen: 'idle' }); } else { J.who = sign; J.tries += isLast() ? 1 : 0; } N.haul(J.C, sign); done(true, sign, 0); return ''; }
    function done(won, sign, layer, how, at, had) {
      const fell = place => [sign + ' is lost' + place + (at ? (place ? ', ' : ' ') + at : '') + (how ? ': ' + how : '') + '.'].concat(had ? 'Gone with ' + sign + ': ' + had + '.' : []);
      const c = J.c, last = isLast(), i = J.pend.i; J.who = null; J.pend = null; J.runner = sign; J.earnt += Math.max(0, J.C.credits - J.purse);
      if (last) {
        J.nets.push({ last: true, tier: 4, sign, won, layer, heat: J.heat, off: J.off.length }); if (won) { J.end = { won: true, why: 'boss', sign }; return; } c.crew = c.crew.filter(q => q.sign !== sign); sync(); if (!c.crew.length) { J.end = { won: false, why: 'nobody', sign, at: at || '', how: how || '' }; return; }
        const kind = Math.max(0, crossed(J.heat) - 1); J.due = { kind, hard: kind > 0 }; J.after = true; c.phase = 'wait'; J.hand = { won, sign, last: true, net: 'THE CORP HQ', say: [...fell(' at the corp HQ'), ...N.tale(J.C), 'They hit back: a raid as hard as the one at Heat ' + L.HEAT[kind] + ' comes now. It costs your HQ up to ' + L.FULL[kind] + '%, less with every bit of evidence you burn. ' + (L.FULL[kind] >= 100 ? 'If all evidence is left, the campaign ends, whatever health the HQ has.' : 'With ' + L.FULL[kind] + '% or less it can end the campaign. Your HQ has ' + c.hq + '%' + (c.hq > L.FULL[kind] ? ': it stands this time.' : '.')), c.crew.length + (c.crew.length === 1 ? ' person' : ' people') + ' left. Hold your HQ, and somebody may try again.'] }; return;
      }
      const q = c.runs[i], heat = heatOf(q), kind = drawsOf(q), say = [], name = 'NETRUN ' + (J.nets.length + 1); J.nets.push({ tier: q.tier, retake: q.retake, sign, won, layer, d: q.d, kind: q.kind, heat, raid: kind !== null }); J.tried[q.d] = (J.tried[q.d] || 0) + 1; J.heat += heat; J.cool = false; if (kind !== null) J.due = { kind, hard: hardOf(q, kind) };
      if (won) {
        const g = W.after(world(), c.held, c.open, q.d), t = q.tier; c.held = g.held; c.open = g.open; J.levels += GR.LEVELS_WON; J.gained += GR.LEVELS_WON; J.pays += GR.UPGRADES[t]; if (!q.retake) J.won[t]++; q.wins.forEach(d => { if (!J.had.includes(d)) J.had.push(d); }); if (q.recruit && c.crew.length < crewMax()) joins(q.recruit); sync(); J.locks = Object.assign({}, J.locks, { [sign]: { d: q.d, tier: t } }); J.lockedOnce++;
        say.push('You hold the ' + siteName(q.d) + '.', sign + ' stays there until ' + (kind !== null ? 'the raid that comes now' : raidName().toLowerCase()) + ' is over' + (J.lockedOnce === 1 ? ': no netruns, they hold the site if it is raided, and help in fights from there; PULL OUT frees them for ' + pullHeat() + ' Heat, dearer each time until the next raid.' : '.'), 'New: 1 level to give.'); if (q.recruit) say.push('New in the crew: ' + q.recruit.sign + ' (' + q.recruit.kind + ').'); if (q.ability) { J.off.push(q.ability); say.push(boss().nm + ' loses ' + boss().names[q.ability] + ' for good.'); }
        if (!q.retake && t === 1 && J.won[1] === GR.OPEN2) say.push('Tier 2 netruns are open.'); if (!q.retake && t === 2 && J.won[2] === GR.OPEN3) say.push('Tier 3 netruns and the corp HQ are open.'); earned('first'); if (J.won[2] >= 3) earned('tier2'); if (J.won[3] >= 1) earned('tier3');
      } else { c.crew = c.crew.filter(x => x.sign !== sign); sync(); say.push(...fell(''), ...N.tale(J.C), 'No new ground.'); if (!c.crew.length) { J.end = { won: false, why: 'nobody', sign, at: at || '', how: how || '' }; return; } }
      say.push(heat ? heatSay(heat) : 'GHOST PROTOCOL: no Heat.'); if (J.due) say.push('That draws a raid.'); c.phase = 'wait'; J.hand = { won, sign, net: name, say };
    }
    function on() { if (phase() !== 'hand') return NOT; J.hand = null; flow(); return ''; }
    const own = { stand, pull, run: choose, hq, back, runner, net, skip, on, level, stick, shift, repair, recruit, buy, unbuy };

    /** How many would be left after either answer to the question who stays behind: {stay, out}, -1 where the HQ would not stand. */
    function leftFor(s) { if (!s || s.raid !== LAST_KIND || s.phase !== 'stay') return null; const n = J.c.crew.length - s.left.length; if (s.asks.length) return { stay: n - 1, out: n }; const end = (ev, gone) => { const f = S.fate(s, ev); return J.c.hq - f.cost <= 0 ? -1 : n - (gone || f.gone ? 1 : 0); }; return { stay: end(Math.max(0, s.ev - S.stayBurns(s)), true), out: end(s.ev, false) }; }

    // ---- moves ----
    function note(name, args, r) {
      const no = errOf(r), l = J.moves, last = l[l.length - 1], a = args.map(x => x === undefined ? null : x); while (a.length && a[a.length - 1] === null && name !== 'leave' && name !== 'pick') a.pop();
      if (name === 'step' && last && last.m === 'step' && !no) last.n++; else { const e = { m: name, t: Math.round((J.now() - J.t0) / 1000) }; if (name === 'step') e.n = 1; if (a.length) e.a = a; if (no) e.no = no; l.push(e); } if (J.told) J.told(name, args, no);
    }
    // The page and the bots call the rules of Slow Burn as before. Those calls that belong to the running game are noted, and choosing a netrun no longer wins it.
    MOVES.forEach(k => { S[k] = (s, ...a) => { const mine = J && s === J.c.s && phase() === 'raid', r = plain[k](s, ...a); if (mine && (k !== 'settle' || r)) note(k, a, r); return r; }; });
    WHOLE.forEach(k => { S[k] = (c, ...a) => { const mine = J && c === J.c; if (mine) after(); const r = mine && !['gain', 'work', 'raid'].includes(phase()) ? NOT : plain[k](c, ...a); if (mine) { after(); note(k, a, r); } return r; }; });
    S.run = (c, i, drop) => J && c === J.c ? move('run', i) : plain.run(c, i, drop);
    /** Any move by its name, as in the log. */
    function move(name, ...a) { if (own[name]) { const r = own[name](...a); if (!errOf(r)) after(); note(name, a, r); return r; } if (MOVES.includes(name)) return errOf(S[name](J.c.s, ...a)); if (WHOLE.includes(name)) return errOf(S[name](J.c, ...a)); return 'No such move: ' + name; }

    // ---- a game ----
    /** jump: false, 'raid2' (the map after two raids) or 'last' (the corp HQ is open, one tier 3 netrun won): as if everything before was played, settled by the seed. */
    function begin(seed, jump) {
      const city = cityOf(seed), c = plain.newCampaign(city.seed, null); c.shape = { choice: 0, builds: 0, scorch: false }; c.base = null; c.next = -1;
      J = { seed, jump: jump || false, city, c, C: N.cell(city.seed, c.crew, city.boss), heat: 0, pulled: 0, cool: false, won: { 1: 0, 2: 0, 3: 0 }, had: c.held.slice(), off: [], shut: [], tried: {}, levels: 0, gained: 0, spent: 0, free: {}, root: Array(GR.WEDGES).fill(null), got: [], earn: [], repairs: 0, recruits: 0, bought: { wall: 0, trap: 0 }, bag: { blocks: 0, traps: [] }, paid: 0, earnt: 0, purse: 0, pays: 0, netPick: true, due: null, raids: 0, late: 0, extra: 0, after: false, runner: null, locks: {}, lockedOnce: 0, free8: [], pulls: [], pend: null, who: null, hand: null, end: null, nets: [], tries: 0, moves: [], ways: {}, now: () => Date.now(), t0: Date.now(), told: null };
      c.next = aim(c.held); after(); if (jump) { hurry(jump); J.locks = {}; J.free8 = []; } return J;
    }
    /** Everything up to a place in the campaign, not played but settled by the seed: netruns won, raids that leave a little, levels and stickers given out. */
    function hurry(to) {
      const r = rngOf(17, 0), pickOf = l => l[Math.floor(r() * l.length)]; let g = 0;
      while (!J.end && g++ < 400) { const c = J.c, p = phase(); if (p === 'map' && (to === 'last' ? hqOpen() && J.won[3] > 0 : J.raids >= 2) && !J.levels && !Object.keys(J.free).length) break;
        if (p === 'gain') { const k = pickOf(c.offer); plain.pick(c, k, S.mustDrop(c, k) ? c.power[0] : undefined); } else if (p === 'work') { if (plain.leave(c, c.plays.length ? (({ own, ...q }) => q)(c.plays[0].at) : null)) plain.leave(c, null); } else if (p === 'hand') on(); else if (p === 'stick') stick(stickers()[0], [4, 3, 2, 1, 0].find(i => !J.root[i]));
        else if (p === 'stop') stand(); else if (p === 'raid') { const s = c.s; s.ev = [0, 6, 10, 14][s.raid]; s.phase = 'done'; s.result = Object.assign({ clean: !s.ev, left: s.ev }, S.fate(s, s.ev), { gone: false, drop: 0 }); c.made = true; plain.closeRaid(c); if (c.hq < 60) c.hq = 60; }
        else if (p === 'map') { const o = J.C.crew.slice().sort((a, b) => a.level - b.level || a.id - b.id).find(x => !levelOf(x.cs).no); if (o) { level(o.cs, Math.floor(r() * levelOf(o.cs).offers.length)); after(); continue; } const t = to === 'last' && !J.won[3] ? 3 : 2, l = c.runs.map((q, i) => ({ q, i })).sort((a, b) => (Math.abs(a.q.tier - t) - Math.abs(b.q.tier - t)) || a.q.retake - b.q.retake || a.i - b.i); if (!free().length) { pull(J.C.crew[0].cs); after(); continue; } choose(l[0].i); const l2 = free(), who = l2[J.nets.length % l2.length].cs; J.who = who; N.haul(J.C, who); J.purse = J.C.credits; done(true, who, 0); } after(); }
      J.moves = [];
    }
    /** Plays a saved game again. */
    function replay(game, each) { begin(game.seed, game.jump); const j = J; (game.moves || []).forEach(e => { for (let i = 0; i < (e.n || 1); i++) { const r = move(e.m, ...(e.a || [])); if (each) each(e, j, r, i); } }); return j; }
    /** Why a saved game of another build cannot go on, or ''. */
    const tooOld = game => !game || game.build === BUILD || SAME.includes(game.build) ? '' : 'It was played with version ' + (game.build || 'unknown') + '. Since J2.10 a fight begins without shields and every bit of evidence burned saves HQ health; since J2.11 LAST LINE gives a shield; since J2.12 every class has one signature card and the talents are new; since J2.13 the corp acts from turn 1 of every fight, credits buy pieces for a raid and HAGGLER earns credits. So its moves do not fit any more.';
    const saved = () => ({ build: BUILD, seed: J.seed, jump: J.jump, moves: J.moves });
    /** What is the same after the same moves: of the raids alone, and of everything. */
    const digestRaid = c => N.hash([c.raid, c.hq, c.held, c.open, c.crew, c.power, c.gone, c.lasting, c.standing, c.results, c.phase, c.offer, c.next, c.start, c.runs.map(q => [q.d, q.tier, q.retake, q.recruit]), c.s && [c.s.t, c.s.round, c.s.ev, c.s.steps, c.s.phase, c.s.who, c.s.blocks, c.s.traps, c.s.gifts, c.s.lines, c.s.units.map(u => [u.id, u.n, u.kind]), c.s.crew, c.s.left]]);
    const digest = () => N.hash([digestRaid(J.c), N.digest(J.C), phase(), J.heat, J.cool, J.won, J.had, J.off, J.levels, J.spent, J.free, J.root, J.got, J.earn, J.repairs, J.recruits, J.bought, J.bag, J.pays, J.due, J.raids, J.late, J.extra, J.pend, J.hand, J.end, J.nets, J.tries, J.locks, J.free8, J.pulls, J.pulled]);
    return { BUILD, STAY, GR, CORP, verdict, leftFor, MOVES, WHOLE, OWN, S, N, plain, begin, replay, move, phase, where, raidName, isLast, target, street, lastStreet, saved, digest, digestRaid, sync, siteName, cap, cityOf, tiersOf, cracked, has, crewMax, stickers, levelOf, candidate, repairPrice, recruitPrice, noRepair, noRecruit, buyPrice, noBuy, inBag, heatOf, heatSay, drawsOf, hardOf, crossed, hqOpen, openTier, lockOf, free, pullOf, freeSay, boss, bossOff, ahead, again, coming, atHq, streets, leak, talents, cell, after, toMap, tooOld, get game() { return J; }, set game(j) { J = j; } };
  }
  if (typeof module === 'object' && module.exports) module.exports = joined; else root.Joined = joined;
})(typeof self !== 'undefined' ? self : this);
