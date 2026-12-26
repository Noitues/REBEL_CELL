// Checks of the fix round J2.5, parts of check.js: require('./check_fixes.js')(ok, same, tools) -> {ways1..ways4, tries, away, health, faces, wheel, posts, told}.
'use strict';
const path = require('path'), fs = require('fs');
module.exports = (ok, same, T) => {
  const CITIES = 50, SLOW = 6000;
  /** A raid finds its way in every city, whatever you hold: cities from to to, from the first three sites on, one more at a time until nothing is left to take, each kind of raid, now and then with a DMZ. */
  function ways(from, to) {
    const { G } = T.kit(), W = G.S.G, by = {}; let n = 0, corp = 0, slow = 0; for (let seed = from; seed <= to; seed++) {
      const j = G.begin(seed), w = W.worldOf(j.c.seed), r = W.rng(seed * 7 + 1); let held = w.start.slice(); for (;;) {
        const near = w.districts.filter(d => d.i !== w.home && d.size >= G.GR.CITY.SIZE && !held.includes(d.i) && d.next.some(i => i === w.home || held.includes(i))), open = (seed + held.length) % 3 || !near.length ? [] : [near[0].i];
        for (let kind = 0; kind < 4; kind++) { const t = Date.now(), at = 'city ' + seed + ', ' + held.length + ' sites, raid ' + kind; let q = null; try { q = G.streets(held, open, kind, 0); } catch (e) { ok(false, at + ': ' + e.message); continue; } slow = Math.max(slow, Date.now() - t); n++; by[held.length] = 1; const s0 = q.base.start; ok(s0 === G.CORP || !held.includes(s0) && s0 !== w.home, at + ': from ground that is not yours'); ok(q.next === w.home || held.includes(q.next), at + ': for something of yours'); if (q.pair) ok(q.pair.every(d => held.includes(d)), at + ': two of your sites'); if (s0 === G.CORP) corp++; }
        if (!near.length) break; held = held.concat(near[Math.floor(r() * near.length)].i);
      }
    } ok(n > CITIES * 40, n + ' raids'); ok(slow < SLOW, 'the longest search took ' + slow + ' ms'); console.log('  ' + n + ' raids with ' + Object.keys(by)[0] + ' to ' + Object.keys(by).pop() + ' sites held, ' + corp + ' from the corp HQ, the longest search ' + slow + ' ms');
  }
  /** The engine page of a fight on a document that is not there: {F: the page, els, set(fight)}. */
  function fightPage(FW) {
    const els = {}, el = () => ({ innerHTML: '', textContent: '', dataset: {}, style: {}, addEventListener() {}, setAttribute() {}, getAttribute: () => null, append() {}, appendChild() {}, remove() {}, querySelector: () => null, querySelectorAll: () => [], classList: { add() {}, remove() {}, toggle() {} } }), doc = { getElementById: id => els[id] || (els[id] = el()), createElement: el, createElementNS: el, querySelector: () => null, querySelectorAll: () => [], body: el(), addEventListener() {} };
    global.self = {}; delete require.cache[require.resolve('./fight_ui.js')]; require('./fight_ui.js'); const page = global.self.FightPage; delete global.self; let S = null; const F = page.run({ FW, document: doc, window: { setTimeout: () => 0, clearTimeout() {}, matchMedia: () => ({ matches: true }), addEventListener() {}, requestAnimationFrame: () => 0 }, state: () => S, move: () => '', last: () => null, canUndo: () => false, about: () => ({ step: 'ROUTER, STEP 1', cs: 'MOTH', cls: 'HACKER', deck: [], scale: 15 }) }); return { F, els, set: s => { S = s; } };
  }
  const plain = h => String(h).replace(/<[^>]*>/g, ' ').replace(/\s+/g, ' ');
  return {
    ways1: () => ways(1, CITIES), ways2: () => ways(CITIES + 1, 2 * CITIES), ways3: () => ways(2 * CITIES + 1, 3 * CITIES), ways4: () => ways(3 * CITIES + 1, 4 * CITIES),

    /** Every site of the city yours and the corp HQ lost to: the raid comes all the same, and whoever holds it may try the boss again, as often as there is somebody to go. */
    tries() {
      const K = T.kit(), { G, S } = K, W = S.G; let tried = 0, corp = 0; for (let seed = 1; seed <= 12; seed++) {
        const j = G.begin(seed, 'last'), c = j.c, w = W.worldOf(c.seed); let g = 0; while (G.phase() !== 'map' && g++ < 20) T.raidStep(K, 'plain', null, { keep: true }); if (seed % 2) { let l; while ((l = w.districts.filter(d => d.i !== w.home && d.size >= G.GR.CITY.SIZE && !c.held.includes(d.i) && d.next.some(i => i === w.home || c.held.includes(i)))).length) c.held.push(l[0].i); c.open = []; } j.heat = [60, 80, 100][seed % 3]; G.toMap(); if (seed % 2) same(c.runs.length, 0, 'nothing left to take');
        for (let k = 0; k < 2 && c.crew.length > 1; k++) {
          ok(G.hqOpen(), 'the corp HQ is open'); same(G.move('hq'), '', 'go there'); const who = c.crew[0].sign; T.lose(K); ok(!c.crew.some(q => q.sign === who), who + ' is lost'); let h = 0; while (G.phase() !== 'raid' && h++ < 9) T.raidStep(K, 'plain', null, { keep: true }); same(G.phase(), 'raid', 'city ' + seed + ', try ' + (k + 1) + ': a raid follows'); if (G.phase() !== 'raid') break; tried++; if (c.start === G.CORP) corp++; ok(c.next === w.home || c.held.includes(c.next), 'for your ground');
          T.raidStep(K, 'plain', null, { see: s => { s.result.cost = Math.min(s.result.cost, 5); } }); if (c.hq < 60) c.hq = 100; h = 0; while (!['map', 'end'].includes(G.phase()) && h++ < 12) T.raidStep(K, 'plain', null, { keep: true }); if (j.end) break;
        } } ok(tried > 12, tried + ' failed tries'); ok(corp > 0, corp + ' of the raids from the corp HQ'); console.log('  ' + tried + ' failed tries, a raid after each, ' + corp + ' of them from the corp HQ');
    },

    /** One number for health: what a fight starts with is what the street shows, after it, at every price and in every text, for every class and every value; and the fight itself is what it was. */
    /** TRIAGE's own numbers reach its fight and its card, and at rest the fight is the old one. */
    away() {
      const K = T.kit(), { G, N } = K, GR = G.GR, FW = N.FW, own = GR.FOE.triage; ok(own.hit > 0, 'the game has a number for TURN AWAY');
      const fight = foe => { GR.set({ FOE: foe }); const C = N.cell(3, [{ sign: 'MOTH', kind: 'HACKER' }]); N.start(C, 'MOTH', { hq: true, name: 'HQ', seed: 4099, boss: 'triage' }); const n = C.run.sg.layers.flat().find(x => x && x.type === 'boss'); C.run.foes[n.id] = 'triage'; const q = N.setup(C, n), E = FW.ENEMIES.triage; return { hit: E.hit, trickle: E.trickle, rush: E.rush, mass: E.mass, s: FW.newFight(q.eid, q.seed, q.fam, q.deck, q.opt) }; };
      const four = z => [z.hit, z.trickle, z.rush, z.mass].join(), rest = Object.values(GR.TRIAGE).join(), a = fight({ triage: own }), b = fight({}), c = fight({ triage: own }); same(four(b), rest, 'at rest'); same(four(a), Object.keys(GR.TRIAGE).map(k => own[k] || GR.TRIAGE[k]).join(), 'its own'); same(four(c), four(a), 'and again after a fight at rest');
      for (const z of [{ triage: own }, {}]) { const f = fight(z), s = f.s, due = s.x.q.filter(q => q[1] === s.turn), j = due[0][0], h = s.x.hp; s.hand = ['TURNAWAY']; s.en = 9; FW.play(s, 0, j); FW.endTurn(s); same(h - s.x.hp, f.hit * (due.length === 1 ? 2 : 1), 'one TURN AWAY takes that much, twice if nobody lands'); }
      GR.set({ FOE: { triage: own } });
    },
    health() {
      const K = T.kit(), { N } = K, U = require('./net_ui.js')(N, () => ''), SCALE = N.RULES.SCALE; for (const kind of ['GUNNER', 'SAPPER', 'HACKER', 'FIXER']) {
        const C = N.cell(3, [{ sign: 'MOTH', kind }]); N.start(C, 'MOTH', { name: 'A', tier: 1, seed: 5 }); const R = C.run, n = C.run.sg.layers[1] ? C.run.sg.layers.flat().find(q => q && q.type === 'fight') : null; same(N.health(R), SCALE, kind + ' starts whole'); for (let hp = 1; hp <= R.max; hp++) {
          R.hp = hp; const v = N.health(R); same(N.setup(C, n).opt.integ, v, kind + ' ' + hp + ': the fight starts with the number of the street'); ok(plain(U.html(C)).includes('health ' + v + ' of ' + SCALE), kind + ' ' + hp + ': the street says it'); same(N.integ({ hp: Math.min(hp, Math.floor(v * R.max / SCALE)), max: R.max }), v, kind + ' ' + hp + ': a fight that costs nothing leaves it');
          for (const [screen, offer, id, by] of [['shop', { buy: [], sold: [] }, 'patch', N.RULES.PATCH[0]], ['find', { what: 'STASH' }, 'heal', N.RULES.FIND_HEAL]]) { const D = JSON.parse(JSON.stringify(C)); D.credits = 999; const g = N.gain(D, by), was = N.health(D.run); D.run.hp = Math.min(D.run.max, D.run.hp + by); same(N.health(D.run) - was, g, kind + ' ' + hp + ': ' + id + ' gives what it says'); void screen; void offer; }
        } } const FW = N.FW, words = [].concat(Object.keys(FW.PERKS).filter(k => N.CHIPS.includes(k)).map(k => FW.PERKS[k].line), Object.keys(FW.CARDS).map(k => plain(fightPage(FW).F.cardText(k)))); words.forEach(t => ok(!/integrity|\bpips?\b/i.test(t), 'one word for health: ' + t));
    },

    /** Every card in its card. Measured in a browser at 1400 x 860 (hands of 5 to 10, and as an offer): these are the longest texts that fit there. A longer one has to be measured again (README, How to check). */
    faces() {
      const { N } = T.kit(), FW = N.FW, { F } = fightPage(FW), LONG = { name: 15, text: 132, cell: 16, all: 172 }; const most = { name: 0, text: 0, cell: 0, all: 0 }, put = (k, v, w) => { most[k] = Math.max(most[k], v); ok(v <= LONG[k], w + ': ' + k + ' is ' + v + ' long, at most ' + LONG[k] + ' fits'); }; let n = 0; Object.keys(FW.CARDS).forEach(k => { const h = F.face(k, 0), nm = plain((/class="nm"[^>]*>(.*?)<\/span>/.exec(h) || [])[1] || ''), tx = plain((/class="txt">(.*?)<\/span>/.exec(h) || [])[1] || ''), fx = [...h.matchAll(/<\/svg>(.*?)<\/div>/g)].map(m => plain(m[1])); n++; put('name', Math.max(...nm.split(/[ -]/).map(w => w.length)), k); put('text', tx.length, k); fx.forEach(t => put('cell', t.length, k)); put('all', tx.length + fx.join('').length, k); });
      const css = fs.readFileSync(path.join(__dirname, 'net_ui.js'), 'utf8'); ok(/#mid\{height:calc\(100vh - 58px\)\}/.test(css) && /#wheel\{flex:1 1 0/.test(css) && /#tip\{height:40px/.test(css), 'the fight is as high as the window'); console.log('  ' + n + ' cards, the longest: ' + JSON.stringify(most));
    },

    /** Every word on the wheel has its line in the legend: every enemy and boss, random cards of all kinds, every state drawn. */
    wheel() {
      const { N } = T.kit(), FW = N.FW, P = fightPage(FW), cards = Object.keys(FW.CARDS).filter(k => 'CUR'.includes(FW.CARDS[k].r)), perks = Object.keys(FW.PERKS).filter(k => FW.PERKS[k].st === 'FIGHT'), fams = Object.keys(FW.FAMILIES), not = {}, seen = {}; let r = 5, drawn = 0, hand = 0; const rnd = k => { r = (r * 1103515245 + 12345) & 0x7fffffff; return (r >> 8) % k; };
      for (const e of Object.keys(FW.ENEMIES)) for (let n = 0; n < (FW.ENEMIES[e].tier === 'BOSS' ? 16 : 5); n++) {
        const s = FW.newFight(e, 100 + n, fams[rnd(fams.length)], Array.from({ length: 24 }, () => cards[rnd(cards.length)]), { mode: 'block', integ: 15, perks: [0, 1, 2].map(() => perks[rnd(perks.length)]), bench: ['GUNNER'], corpHpBonus: n % 2 ? 0 : 4 }); P.set(s); const see = () => { P.F.show(); const q = P.F.words(), now = plain(P.els.now.innerHTML); drawn++; q.not.forEach(w => { not[w] = e; }); q.l.forEach(([w, t]) => { seen[t] = 1; if (!now.includes(plain(t))) not['not in the legend: ' + w] = e; }); hand = Math.max(hand, s.hand.length); };
        for (let t = 0; t < 14 && !s.outcome; t++) { see(); for (let c = 0; c < 4; c++) { const l = FW.moves(s); if (!l.length) break; s.en = Math.max(s.en, 3); const m = l[rnd(l.length)]; FW.play(s, m.h, m.i); see(); if (FW.canDeal(s) && rnd(2)) { FW.deal(s); see(); } } FW.endTurn(s); }
      } same(Object.keys(not).slice(0, 6).map(w => w + ' (' + not[w] + ')').join(', '), '', 'words without a line'); ok(seen['the corp wedge at this needle does nothing this turn: the enemy\'s rule keeps it still'], 'QUIET was seen'); ok(Object.keys(seen).length > 80, Object.keys(seen).length + ' meanings seen'); console.log('  ' + drawn + ' wheels, ' + Object.keys(seen).length + ' different words');
      const nm = FW.ENEMIES.blood.nm, im = FW.PERKS.I_BLOODBANK.nm; ok(nm !== im && /ENEMY/.test(nm) && /IMPLANT/.test(im), 'BLOOD BANK, enemy and implant, can be told apart'); const all = Object.values(FW.ENEMIES).map(q => q.nm).filter(x => Object.values(FW.PERKS).some(p => p.nm === x) ); same(all.join(), '', 'no other enemy shares its name with an implant');
    },

    /** The list of posts: a kind of site once, however many you hold, so that twelve and more fit; every site can still be reached through it. */
    posts() {
      const { G } = T.kit(), S = G.S, W = S.G, h = fs.readFileSync(path.join(__dirname, 'raid_ui.js'), 'utf8'), a = h.indexOf('function postList8()'), code = h.slice(a, h.indexOf('\n}\n', a) + 2), draw = Function('S', 's', 'who', 'btn', code + 'return postList8();'), btn = (act, t) => '<button data-act="' + act + '">' + t + '</button>'; let most = 0, sites = 0;
      for (let seed = 1; seed <= 8; seed++) { const j = G.begin(seed), c = j.c, w = W.worldOf(c.seed); let l; while (c.held.length < 12 && (l = w.districts.filter(d => d.i !== w.home && d.size >= G.GR.CITY.SIZE && !c.held.includes(d.i) && d.next.some(i => i === w.home || c.held.includes(i)))).length) c.held.push(l[l.length - 1].i); c.open = []; const again = kind => { j.due = { kind, hard: kind > 0 }; c.phase = 'wait'; const q = G.streets(c.held, [], kind, 0); return S.newRaid(seed, { raid: kind, hard: kind > 0, power: c.power, gone: [], world: c.seed, held: c.held, open: q.open, lasting: [], target: q.next, base: q.base, crew: c.crew, who: null, standing: c.standing, hq: c.hq }); };
        for (const kind of [1, 3]) { const s = again(kind), acts = html => [...html.matchAll(/data-act="post:(-?\d+)"/g)].map(m => +m[1]); if (!s.places.length) continue; sites = Math.max(sites, s.places.length); const kinds = new Set(s.places.filter(q => !q.must).map(q => q.kind)).size, n = acts(draw(S, s, null, btn)).length; same(n, s.places.filter(q => q.must).length + kinds, 'one line a kind'); most = Math.max(most, n); s.places.forEach(q => { const t = draw(S, s, null, btn); ok(q.kind ? plain(t).includes(S.SITE[q.kind].name) && t.includes(S.SITE[q.kind].say(1).replace(/"/g, '&quot;')) : t.includes('YOUR HQ'), 'its text is there'); });
          // everybody that fits on one kind: each press takes the next site of it
          const k = s.places.filter(q => !q.must).map(q => q.kind).find((x, i, l2) => l2.indexOf(x) !== i); if (!k) continue; const got = new Set(), all = s.places.filter(q => !q.must && q.kind === k).map(q => q.d); s.at = {}; s.crew.slice(0, all.length).forEach(q => { const d = acts(draw(S, s, q.sign, btn)).find(x => all.includes(x)); ok(!got.has(d), 'the next free one'); got.add(d); s.at[q.sign] = d; }); same(got.size, Math.min(all.length, s.crew.length), 'every site of the kind can be reached'); ok(plain(draw(S, s, null, btn)).includes(s.crew[0].sign), 'who is there is in the list'); } }
      ok(sites >= 12, sites + ' sites at most'); ok(most <= 10, most + ' lines at most'); console.log('  ' + sites + ' places in ' + most + ' lines');
    },

    /** What is said: who waits at each step and what it is for, and at the end what decided the campaign. */
    told() {
      const K = T.kit(), { G, N } = K, FW = N.FW, U = require('./net_ui.js')(N, () => ''); for (let seed = 1; seed <= 12; seed++) for (const q of [{ name: 'A', tier: 1 + seed % 3, seed }, { hq: true, name: 'CORP HQ', seed: 4099 }]) { const C = N.cell(seed, [{ sign: 'MOTH', kind: 'HACKER' }]); N.start(C, 'MOTH', q); const h = U.html(C); C.run.sg.layers.flat().forEach(n => { if (!n) return; const t = plain(U.say(C, n.id)); ok(h.includes('data-node="' + n.id + '"'), 'every step can be pointed at'); ok(['fight', 'elite', 'rack', 'boss'].includes(n.type) ? t.includes(plain(FW.ENEMIES[N.enemy(C, n)].say)) : n.type === 'event' ? /black market.*locked crate.*dead drop/.test(t) : /buy a card or an implant.*patch up/.test(t), n.type + ' says ' + t); ok(!/undefined|NaN/.test(t), t); }); }
      const why = {}; for (let seed = 1; seed <= 24; seed++) { const j = G.begin(seed, seed % 3 === 0 ? 'last' : false); let g = 0; while (G.phase() !== 'end' && g++ < 400) { const p = G.phase(); if (seed % 3 === 1 && p === 'raid') { T.raidStep(K, 'plain', null, { see: s => { s.result.cost = 60; s.result.left = 40; s.result.clean = false; } }); continue; } if (T.raidStep(K, 'plain', null, { hq: seed % 2 === 0 })) continue; if (seed % 3 === 1 || seed % 4 && G.game.nets.length % 2) G.move('skip'); else if (seed % 4 === 0 && G.isLast()) G.move('skip'); else T.lose(K); }
        if (!j.end) continue; why[j.end.won ? 'won' : j.end.why] = 1; const l = G.verdict(), t = l.join(' '); ok(l.length > 0 && l.length <= 2, l.length + ' lines'); ok(!/undefined|NaN|null/.test(t), t); if (j.end.won) ok(t.includes(j.end.sign), 'who won it'); if (j.end.why === 'hq') ok(/Your HQ fell in raid \d/.test(t), t); j.nets.filter(q => !q.won).forEach(q => ok(t.includes(q.sign), q.sign + ' is named: ' + t)); const cost = j.c.results.reduce((a, r) => Math.max(a, r.cost), 0); if (cost > 0 && !j.end.won) ok(t.includes(cost + '%'), 'the raid that cost most: ' + t); if (seed < 5) console.log('  ' + t); }
      ok(why.hq && why.nobody && why.won, 'all three ends: ' + Object.keys(why)); same(G.begin(2) && G.verdict().length, 0, 'nothing while it goes on');
    }
  };
};
