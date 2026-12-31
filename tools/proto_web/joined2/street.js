// The netrun half of the joined campaign: a street as Campaign B draws it (streetgen.js), its fights the four-wedge fight (fw.js), and between them the rewards, the MAINFRAMEs, the finds.
// Pure rules, no page: Street(FW, SG) -> {cell, join, gone, start, moves, move, digest, ...}. The cell is one plain object; the same seed and moves give the same street.
// The seam between street and fight is the one of the Godot port (fw_street_adapter.gd, fw_loot.gd, fw_signature_draft.gd, fw_campaign_map.tres).
'use strict';
(function (root) {
  /** The numbers of the street around its fights. From Campaign B's levers and the port's loot table; nothing here is tuned for the joined game. */
  const RULES = {
    HP: { GUNNER: 30, SAPPER: 30, HACKER: 27, FIXER: 33 }, SCALE: 15, // run health by class; the fight counts it as integrity 0 to 15
    PATCH: [6, 6, 3], RACK_HEAL: 6, FIND_HEAL: 5, // a patch-up: health, price, more each time in the same MAINFRAME; a rack on the way; a dead drop
    CREDITS: { fight: 6, hard: 10 }, RAR: { fight: { C: 60, U: 30, R: 10 }, hard: { C: 30, U: 45, R: 25 } }, OFFER: 3, // hard: an elite or a rack
    CARD: { C: 8, U: 12, R: 18 }, REMOVE: [10, 5], SWAP: [9, 3], REROLL: [3, 2], DECK_MIN: 6, IMPLANT: 16, // [price, more each time]
    IMPLANTS: { BACKDOOR: 10, VIRALLOAD: 10, LIVEWIRE: 9, LONGNUDGE: 9, SNAPNUDGE: 9, DEADMAN: 9, OVERCHARGE: 9, PRIMED: 9, DEEPWELL: 10, OVERSEER: 10, ETCHING: 10, GYROSTAB: 10, SNARE: 10, MARKSMAN: 10, HOLLOWPOINT: 10, CHAINRX: 16, GHOSTPTR: 16, FAILSAFE: 18, ANTIBODY: 14, FILTER: 12, PLATED: 15, CORTEX: 17, LENS: 15, EMITTER: 15, THORNCOAT: 14, TRACKER: 15, HOTSTREAK: 17, DEMOLITIONS: 16, BLASTDOORS: 18, PLAGUE: 17, PARALLAX: 16, ROOTACCESS: 16, SHAPED: 17, NEURAL: 20, AUTOLOADER: 18, HAIRTRIGGER: 16, DOSSIERCHIP: 15, BUFFERED: 15, PYRE: 16, FUSEWIRE: 15, CLUSTERPACK: 16, LEDGERCHIP: 14, MOMCELL: 17, AUTODOC: 16, ACIDTIP: 16, HEATSINK: 24, SLEEPER: 26, CAPACITOR: 28, ZERODAY: 30, POWERCELL: 26, IRONHIDE: 22, OVERVOLT: 24, PILOTLIGHT: 16 },
    MARKET: [8, 5], CRATE: [3, 9], CRATE_W: [7, 3, 1], FINDS: [['MARKET', 4], ['CRATE', 4], ['STASH', 10]], SKIP_ENERGY: 2, // market: a look at three cards, what a sold card pays; crate: price, credits in it, odds of credits, a card, an implant
    MAJORS: 3, MINORS: 6
  };
  /** The six normal enemies of each tier; the corp HQ (4) has those of tier 3. MIX: how often names change places when a street is filled. SELDOM: percent of streets on which one of a lower tier turns up too, at the strength of the street. TEACH: the rack that is the small lesson for a boss. */
  const NORMALS = { 1: ['intake', 'sepsis', 'firebreak', 'waiting', 'belt', 'night'], 2: ['purge', 'strike', 'transfusion', 'pill', 'door', 'graft'], 3: ['dish', 'trial', 'blood', 'centrifuge', 'codeblue', 'billing'] }, SELDOM = 25, MIX = 300, TEACH = { autoclave: 'isolation', bloom: 'culture', triage: 'overflow', helix: 'gene', informed: 'consent' };
  /** Who may hold the corp HQ: the finished bosses. A campaign has one from its first day, by its seed. */
  const BOSSES = ['autoclave', 'bloom', 'triage', 'informed', 'helix'];
  const NODE = { fight: 'ROUTER', elite: 'ELITE', event: 'TERMINAL', shop: 'MAINFRAME', rack: 'SERVER RACK', boss: 'CORP HQ' }, RARITY = ['C', 'U', 'R'];

  function Street(FW, SG, GROW) {
    if (GROW.STREET_SAY) Object.keys(GROW.STREET_SAY).forEach(k => { FW.PERKS[k].line = GROW.STREET_SAY[k]; }); // words only
    if (GROW.ON_STREET) { FW.PERKS.EXEC.n2 = GROW.ON_STREET.EXEC_CARD; FW.PERKS.EXEC.line = 'A hit of yours that leaves a corp wedge at ' + FW.PERKS.EXEC.n + ' health or less takes it.'; }
    FW.CHANGED = GROW.CHANGED; Object.keys(GROW.CHANGED).forEach(k => { FW.PERKS[k].nm = GROW.LINES_OF[k].name; FW.PERKS[k].line = GROW.CHANGED[k].say; });
    if (GROW.NAMES) { Object.keys(GROW.NAMES.perks).forEach(k => { FW.PERKS[k].nm = GROW.NAMES.perks[k]; }); Object.keys(GROW.NAMES.enemies).forEach(k => { FW.ENEMIES[k].nm = GROW.NAMES.enemies[k]; }); Object.keys(GROW.NAMES.cards).forEach(k => { FW.CARDS[k].nm = GROW.NAMES.cards[k]; }); }
    const rnd = SG.rnd, pickOf = (C, l) => l[Math.floor(rnd(C) * l.length)], sortId = (a, b) => a < b ? -1 : a > b ? 1 : 0;
    const LOOT = Object.keys(FW.CARDS).filter(k => RARITY.includes(FW.CARDS[k].r)).sort(sortId), CHIPS = Object.keys(FW.PERKS).filter(k => FW.PERKS[k].kind === 'IMPLANT' && ['FIGHT', 'INPUT'].includes(FW.PERKS[k].st)).sort(sortId);
    /** What the street gives a class (J2.12): the cards of its three families, their signature cards too, and those of no family. By rarity, as LOOT. */
    const HOME = {}; Object.keys(FW.FAMILIES).forEach(f => FW.FAMILIES[f].grow.concat(FW.FAMILIES[f].sig).forEach(k => { HOME[k] = FW.FAMILIES[f].cls; })); const POOL = Object.fromEntries(Object.keys(RULES.HP).map(c => [c, LOOT.filter(k => !HOME[k] || HOME[k] === c)]));
    const CLASSES = Object.keys(RULES.HP), SIGS = Object.fromEntries(CLASSES.map(c => [c, Object.keys(FW.SIGNATURES).filter(k => FW.FAMILIES[FW.SIGNATURES[k]].cls === c).sort(sortId)]));
    let last = null, told = null, quiet = false;
    function hash(v) { const s = JSON.stringify(v); let h = 2166136261; for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619); return (h >>> 0).toString(16); }
    const str = t => { let h = 2166136261; for (let i = 0; i < t.length; i++) h = Math.imul(h ^ t.charCodeAt(i), 16777619); return h | 0; };

    // ---- the cell and its people ----
    /**
     * {boss: who holds the corp HQ, crew: [operative], lost: [those gone], credits: the cell's, rng, run, S: the fight, offer, screen, jn: how the street ended, street: how many streets were begun, met: {enemy: how often it was fought}, fights: [records]}; ups, jobs: HQ upgrades and side jobs, empty until they are designed.
     * An operative: {id, cs, cls, level, cross: the signature CROSS-TRAINED added, wheel: {core: the talent of level 2 that changes the card of their class, majors, minors}, deck: [cards], imps: [implants, in the order they came], use: what rising prices count}.
     */
    function cell(seed, crew, boss) { const C = { seed, boss: boss || 'autoclave', rng: (Math.imul(seed, 0x9E3779B1) ^ 0x51F15E) | 0, oid: 1, crew: [], lost: [], credits: 0, ups: [], jobs: [], street: 0, screen: 'idle', run: null, S: null, offer: null, jn: null, fights: [], met: {} }; crew.forEach(q => join(C, q)); return C; }
    /** The family of their fights: that of the one signature card of their class. */
    const familyOf = o => GROW.ON_STREET.CARD[o.cls], cardOf = o => FW.FAMILIES[familyOf(o)].sig;
    function join(C, q) { const o = { id: C.oid++, cs: q.sign, cls: q.kind, level: 1, cross: null, wheel: { core: null, majors: Array(RULES.MAJORS).fill(null), minors: Array(RULES.MINORS).fill(null) }, deck: [], imps: [], use: { remove: 0, swap: 0 } }; o.deck = FW.STARTER(cardOf(o)); C.crew.push(o); return o; }
    // ---- levels: level 2 is one of the three talents that change the card of the class, each one after that a major and two minors ----
    /** What somebody may choose at the next level: [{core}] or [{major, minors, cross}], by campaign, person and level, so that waiting or looking changes nothing. Nothing is offered that they have, or that would do nothing for them. */
    function offers(C, cs) {
      const o = C.crew.find(x => x.cs === cs); if (!o || o.level >= GROW.MAX_LEVEL) return []; if (o.level === 1) return SIGS[o.cls].map(core => ({ core }));
      const r = { rng: (Math.imul(C.seed, 40503) ^ str('level_' + o.level + '_' + o.cls + '_' + o.cs)) | 0 }, draw = l => l.splice(Math.floor(rnd(r) * l.length), 1)[0], majors = GROW.MAJORS_OF[o.cls].filter(k => !o.wheel.majors.includes(k)).sort(sortId), minors = GROW.MINOR.filter(k => !o.wheel.minors.includes(k) && !(k === 'REACH' && FW.SIG_REACH[cardOf(o)] === 'none')).sort(sortId), others = GROW.SIGS.filter(k => FW.SIGNATURES[k] !== familyOf(o)).sort(sortId), out = [];
      while (out.length < GROW.OFFERS && majors.length) { const major = draw(majors), l = minors.slice(), two = []; while (two.length < GROW.MINORS && l.length) two.push(draw(l)); out.push(Object.assign({ major, minors: two.sort(sortId) }, major === 'CROSS' ? { cross: draw(others) } : {})); } return out;
    }
    /** One level for somebody: choice i of offers. A talent of level 2 changes their card and adds none (J2.12). */
    function raise(C, cs, i) {
      const o = C.crew.find(x => x.cs === cs), q = o && offers(C, cs)[i]; if (!q) return 'Not on offer.'; const sig = k => FW.FAMILIES[FW.SIGNATURES[k]].sig, put = (l, k) => { const at = l.indexOf(null); if (at >= 0) l[at] = k; };
      if (q.core) o.wheel.core = q.core; else { put(o.wheel.majors, q.major); q.minors.forEach(k => put(o.wheel.minors, k)); if (q.cross) { o.cross = q.cross; if (!GROW.muted('street', 'CROSS')) o.deck.push(sig(q.cross)); } } o.level++; return '';
    }
    /** What somebody's choice does to the cards of their deck, or '' where it does nothing: before it is taken, or after it (done). */
    function swapSay(C, cs, i, done) {
      const o = C.crew.find(x => x.cs === cs), q = o && offers(C, cs)[i]; if (!q || !q.core && !q.cross) return ''; const mine = FW.cname(cardOf(o)); if (q.core) return done ? 'Every ' + mine + ' of ' + cs + ' is changed now, the ones found later too.' : 'Changes every ' + mine + ' in the deck, the ones found later too.'; const to = FW.cname(FW.FAMILIES[FW.SIGNATURES[q.cross]].sig);
      return done ? 'One more ' + to + ' is in the deck of ' + cs + '.' : 'One more card ' + to + ' in the deck.';
    }
    /** What somebody brings to a raid: their signature, their majors, and the signature CROSS-TRAINED gave them. */
    const talents = o => [o.wheel.core].concat(o.wheel.majors, o.cross).filter(k => k && !GROW.muted('raid', k));
    /** The same with their minors, which have a small effect each in a raid: what a raid is given. */
    const brings = o => talents(o).concat(o.wheel.minors.filter(k => k && GROW.MINOR_RAID[k] && !GROW.muted('raid', k)));
    /** Somebody lost: gone with their deck, their implants and their wheel. */
    function gone(C, cs) { const i = C.crew.findIndex(o => o.cs === cs); if (i < 0) return; const o = C.crew.splice(i, 1)[0]; C.lost.push({ cs: o.cs, cls: o.cls, deck: o.deck.length, imps: o.imps.length, level: o.level }); }
    const maxHp = o => RULES.HP[o.cls], runner = C => C.run ? C.crew.find(o => o.id === C.run.op) : null;

    // ---- a street ----
    const node = (C, id) => SG.streetNode(C.run.sg, id), here = C => C.run.pos === null ? null : node(C, C.run.pos), next = C => { const n = here(C); return n ? n.links.map(id => node(C, id)) : C.run.sg.layers[0]; };
    const isHard = n => n.type === 'elite' || n.type === 'rack', isEnd = (C, n) => n.layer === C.run.sg.depth;
    const fightSeed = (C, n) => (Math.imul(C.seed, 7919) + C.run.st * 7907 + (C.run.seed | 0) * 613 + n.id * 104729 + 13) | 0, seedOf = v => Math.max(1, v & 0x7FFFFFFF);
    /** The enemy of a node, settled when the street was entered. */
    const enemy = (C, n) => C.run.foes[n.id], metOf = (C, k) => C.met[k] || 0;
    /** Who waits where on a street. The boss at the corp HQ; a rack at the end, none again before every other was fought (q.teach: this one, if it was not fought yet); elites at the hard fights on the way; else the normal enemies of the tier. The ones fought least in this campaign come first, equal ones by the seed, and no way through the street has the same one twice. */
    function foesOf(C, teach) {
      const R = C.run, all = R.sg.layers.flat(), foes = {}, r = { rng: (Math.imul(C.seed, 7919) + R.st * 7907 + R.seed * 613 + 0x2F6E2B1) | 0 }, kind = n => !SG.isFightNode(n) || n.type === 'boss' || isEnd(C, n) ? '' : isHard(n) ? 'hard' : 'plain', least = (l, more) => SG.shuffle(r, l.slice().sort(sortId)).map(k => [k, metOf(C, k) + (more ? more(k) : 0)]).sort((a, b) => a[1] - b[1]).map(q => q[0]);
      const place = (what, pool, extra) => {
        const l = all.filter(n => kind(n) === what), above = {}, deep = {}; for (const n of all) { above[n.id] = above[n.id] || new Set(); deep[n.id] = deep[n.id] || 0; const mine = kind(n) === what; n.links.forEach(id => { above[id] = new Set([...(above[id] || []), ...above[n.id], ...(mine ? [n.id] : [])]); deep[id] = Math.max(deep[id] || 0, deep[n.id] + (mine ? 1 : 0)); }); }
        const longest = Math.max(0, ...l.map(n => deep[n.id] + 1)), names = pool.concat(least(extra(longest)).slice(0, Math.max(0, longest - pool.length) + (what === 'plain' && R.st > 1 && rnd(r) * 100 < SELDOM ? 1 : 0))), late = k => pool.includes(k) ? 0 : 1;
        const by = least(names, late), got = {}, kin = {}; l.forEach(n => { got[n.id] = by[deep[n.id]]; kin[n.id] = l.filter(m => above[n.id].has(m.id) || above[m.id].has(n.id)).map(m => m.id); }); // as many names as fights on the longest way: nobody twice on any way, but the same one all over a step
        // then names change places, always along everything they touch, so that it stays true: least fought first, different ones side by side
        const cost = g => { let c = 0; const side = {}; l.forEach(n => { const k = g[n.id], q = n.layer + k; c += (metOf(C, k) + late(k)) * 2 + (side[q] || 0); side[q] = (side[q] || 0) + 1; }); return c; }; let was = cost(got);
        for (let t = 0; t < MIX && l.length; t++) { const n = l[Math.floor(rnd(r) * l.length)].id, from = got[n], to = names[Math.floor(rnd(r) * names.length)]; if (to === from) continue; const next = Object.assign({}, got), todo = [n], done = {}; while (todo.length) { const x = todo.pop(); if (done[x]) continue; done[x] = 1; next[x] = got[x] === from ? to : from; kin[x].forEach(y => { if (got[y] === next[x]) todo.push(y); }); } const c = cost(next); if (c <= was) { Object.assign(got, next); was = c; } } Object.assign(foes, got);
      };
      /* The first step of a tier 2 or 3 street: no fight twice while another one fits that is met nowhere further on. It asks for no number of the dice, so the rest of the street is what it was. */
      const apart = () => { const had = {}, down = n => n.links.reduce((a, id) => a.concat(foes[id], down(SG.streetNode(R.sg, id))), []); (R.sg.layers[0] || []).filter(n => kind(n)).forEach(n => { const k = foes[n.id]; if (had[k]) { const hard = kind(n) === 'hard', own = hard ? FW.ELITES : NORMALS[Math.min(3, R.st)], more = hard ? [] : [1, 2].filter(t => t < R.st).flatMap(t => NORMALS[t]), no = down(n), fits = l => l.filter(x => !no.includes(x) && !R.sg.layers[0].some(q => foes[q.id] === x)).sort((a, b) => metOf(C, a) - metOf(C, b) || sortId(a, b))[0], x = fits(own) || fits(more); if (x) foes[n.id] = x; } had[foes[n.id]] = 1; }); };
      place('hard', FW.ELITES, () => []); place('plain', NORMALS[Math.min(3, R.st)], () => R.st === 1 ? NORMALS[2] : [1, 2, 3].filter(k => k < R.st && k < 3).flatMap(k => NORMALS[k]));
      const boss = C.boss, lesson = TEACH[boss], end = teach && !metOf(C, lesson) ? lesson : least(FW.RACKS, k => k === lesson && !metOf(C, k) ? 0.5 : 0)[0]; all.forEach(n => { if (n.type === 'boss') foes[n.id] = boss; else if (n.type === 'rack' && isEnd(C, n)) foes[n.id] = end; }); if (R.st > 1 && !R.hq) apart(); return foes;
    }
    const PLAIN = { health: 0, damage: 0, energy: 0, faster: 0, start: 1, heal: 0, elite: null };
    /** Which enemies wait on a street, before anybody goes: {name: how many}, those of the hard fights and the last one apart: [{eid, n, hard, end}]. */
    function peek(C, q) { const z = Object.assign({}, C, { run: null, crew: C.crew.slice() }), o = z.crew[0]; if (!o) return []; start(z, o.cs, Object.assign({}, q, { first: false })); const m = new Map(); z.run.sg.layers.forEach(l => l.forEach(n => { if (!SG.isFightNode(n)) return; const eid = enemy(z, n), k = eid + (isEnd(z, n) ? '!' : isHard(n) ? '+' : ''), e = m.get(k) || { eid, n: 0, hard: isHard(n), end: isEnd(z, n) }; e.n++; m.set(k, e); })); return [...m.keys()].sort(sortId).map(k => m.get(k)); }
    /** Enters a street: q = {name, tier 1 to 3, seed} or {hq: true, name, seed}; lv: the balance levers of its tier; off: what the boss can no longer do; more: cards more at every reward; first: a card to pick before the first step; teach: its rack is the one that teaches the boss. */
    function start(C, cs, q) {
      const o = C.crew.find(x => x.cs === cs); if (!o || C.run) return false; fell.delete(C); const lv = q.lv || PLAIN, was = SG.CL.elitePct; if (lv.elite !== null) SG.CL.elitePct = lv.elite; const st = q.hq ? 4 : q.tier, sg = SG.streetGen((Math.imul(C.seed, 40503) + (q.seed | 0) * 977) | 0, st, { depth: q.hq ? SG.CL.hqDepth : SG.CL.streetDepth, boss: !!q.hq }); SG.CL.elitePct = was;
      C.run = { op: o.id, st, hq: !!q.hq, name: q.name, seed: q.seed | 0, no: C.street, sg, pos: null, path: [], hp: Math.max(1, Math.round(maxHp(o) * lv.start)), max: maxHp(o), lv, off: q.off || [], more: q.more || 0, loose: 0, energy: 0, fights: 0, rest: {}, find: false, up: false, ask: false }; C.run.foes = foesOf(C, q.teach); if (!q.hq) C.street++; Object.assign(C, { screen: 'street', S: null, offer: null, jn: null }); C.undo = []; if (q.first) cards(C); return true;
    }
    function over(C, won) { const R = C.run, o = runner(C), n = here(C); if (won) bank(C); C.jn = { won, sign: o.cs, layer: n ? n.layer : 0, how: won || !C.S ? '' : C.S.down ? 'health 0' : 'no wedge left', at: won || !n ? '' : (C.S ? 'against ' + FW.ENEMIES[C.S.eid].nm : 'gave up') + ' on step ' + n.layer + ' of ' + R.sg.depth, had: won ? '' : 'level ' + o.level + ', ' + o.deck.length + ' cards, ' + (o.imps.length === 1 ? '1 implant' : o.imps.length + ' implants') }; Object.assign(C, { run: null, S: null, offer: null, screen: 'idle', undo: [] }); if (!won) gone(C, o.cs); }
    /** What was won on the street is safe with the cell from here on. */
    function bank(C) { C.credits += C.run.loose; C.run.loose = 0; }
    const purse = C => C.credits + C.run.loose, pay = (C, c) => { const t = Math.min(C.run.loose, c); C.run.loose -= t; C.credits -= c - t; };
    const heal = (C, n) => { C.run.hp = Math.min(C.run.max, C.run.hp + n + C.run.lv.heal); };
    /** On to the next step, or, after the last one, out of the street. */
    function onward(C) { C.offer = null; C.S = null; const n = here(C); if (n && isEnd(C, n)) { over(C, true); return; } C.screen = 'street'; }

    // ---- fights ----
    const integ = R => R.hp <= 0 ? 0 : Math.min(RULES.SCALE, Math.ceil(R.hp * RULES.SCALE / R.max)), healthAfter = (R, i) => i <= 0 ? 0 : Math.min(R.hp, Math.floor(i * R.max / RULES.SCALE));
    /**
     * Health as the player sees it, everywhere the same: 0 to SCALE, the number the fight counts. The street keeps the finer number (run.hp, 27 to 33 at most by class); one point here is about two of those.
     * gain: how much more it would show after a patch-up of n. aboutHeal: what n is worth in it, for a text that cannot know where it will stand.
     */
    const health = R => integ(R), gain = (C, n) => integ(Object.assign({}, C.run, { hp: Math.min(C.run.max, C.run.hp + n + C.run.lv.heal) })) - integ(C.run), aboutHeal = (C, n) => { const v = (n + C.run.lv.heal) * RULES.SCALE / C.run.max; return (v === Math.round(v) ? '' : 'about ') + Math.round(v); };
    /** What a fight gets from who runs: the talents on their wheel, sorted, then their implants in the order they came. */
    /** Everything somebody carries, for the panel beside a fight: [{name, say, fight: whether it does something in a fight}], what does first. */
    function carried(o) {
      const in8 = perksOf(o).concat(['HOLSTER', 'TRAINER'].filter(k => perkOn(o, k))), raid = k => GROW.LINES_OF[k] ? GROW.LINES_OF[k].say : GROW.MINOR_RAID[k] ? GROW.SMALL[GROW.MINOR_RAID[k]].say(GROW.SMALL[GROW.MINOR_RAID[k]].n) : '', sig = [...new Set([o.wheel.core, o.cross])].filter(k => k), all = [...new Set(o.wheel.majors.concat(o.wheel.minors, o.imps))].filter(k => k && k !== 'CROSS'), name = k => FW.PERKS[k] ? FW.PERKS[k].nm : GROW.LINES_OF[k].name;
      return all.filter(k => in8.includes(k)).map(k => ({ name: name(k), say: FW.PERKS[k].line, fight: true })).concat(all.filter(k => !in8.includes(k)).map(k => ({ name: name(k), say: [FW.PERKS[k] ? FW.PERKS[k].line : '', raid(k) ? 'In a raid: ' + raid(k) : ''].filter(x => x).join(' '), fight: false })), sig.map(k => ({ name: GROW.LINES_OF[k].name, say: (k === o.wheel.core ? FW.cname(cardOf(o)) + ' is changed: ' + GROW.CHANGED[k].say : 'Its card is in the deck.') + ' In a raid: ' + raid(k), fight: k === o.wheel.core })));
    }
    function perksOf(o) { const l = []; [o.wheel.core].concat(o.wheel.majors, o.wheel.minors).filter(k => k && !GROW.muted('street', k)).sort(sortId).concat(o.imps).forEach(k => { if (FW.PERKS[k] && FW.PERKS[k].st === 'FIGHT' && !l.includes(k)) l.push(k); }); return l; }
    /** What somebody does for the runner of a fight, at the level they have (or lv): {id: call sign, c: class, n: how much, times: in a fight, pause: fights they rest after it, if any}. */
    const helpOf = (o, lv) => { const i = Math.max(1, Math.min(GROW.MAX_LEVEL, lv || o.level)) - 1; const wide = (GROW.HELP.WIDE || {})[o.cls]; return Object.assign({ id: o.cs, c: o.cls, n: GROW.HELP[o.cls][i], times: GROW.HELP.TIMES[i] }, wide && wide[i] ? { wide: 1 } : {}, (GROW.HELP.REST || [])[i] ? { pause: GROW.HELP.REST[i] } : {}); };
    /** The same in short: JAM 2, 9 damage, twice. */
    const helpSay = h => ({ GUNNER: h.n + ' damage', SAPPER: 'charge ' + h.n, HACKER: 'JAM ' + h.n, FIXER: h.n + ' block' })[h.c] + (h.wide ? ' on 3 wedges' : '') + (h.times > 1 ? ', twice' : '');
    /** Everybody who does not run helps, free or locked at a site: each on their own. */
    const all8 = (C, o) => C.crew.filter(x => x !== o).sort((a, b) => a.id - b.id).map(x => helpFor(o, x)), restOf = (C, cs) => C.run && C.run.rest[cs] || 0;
    /** The same for the fight at hand: whoever rests has no help in it. rest: fights they still rest, this one counted. */
    const bench = (C, o) => all8(C, o).map(h => restOf(C, h.id) ? Object.assign(h, { times: 0, rest: restOf(C, h.id) }) : h);
    /** Who can help the runner in the next fight, and who rests for how many more: [{id, c, n, wide, rest: 0 or fights, pause}]. */
    const helpers = C => { const o = runner(C); return o ? all8(C, o).map(h => Object.assign(h, { rest: restOf(C, h.id) })) : []; };
    /** After a fight: whoever helped in it rests from the next one on, whoever rested is one fight nearer to helping again. */
    function rested(C, s) { const out = {}; all8(C, runner(C)).forEach(h => { const was = restOf(C, h.id), n = !was && s.as[h.id] < h.times ? h.pause || 0 : Math.max(0, was - 1); if (n) out[h.id] = n; }); C.run.rest = out; }
    /** What x does for runner o: a level more with TRAINER. */
    const helpFor = (o, x) => helpOf(x, x.level + (perkOn(o, 'TRAINER') ? GROW.ON_STREET.TRAINER : 0));
    function setup(C, n) { const o = runner(C), R = C.run, own = Object.assign({ health: 0, damage: 0, faster: 0 }, GROW.FOE[enemy(C, n)]); if (enemy(C, n) === 'triage') Object.keys(GROW.TRIAGE).forEach(k => { FW.ENEMIES.triage[k] = own[k] || GROW.TRIAGE[k]; }); return { eid: enemy(C, n), seed: seedOf(fightSeed(C, n)), fam: familyOf(o), deck: o.deck.slice(), opt: { mode: 'block', integ: integ(R), perks: perksOf(o), holster: perkOn(o, 'HOLSTER') ? cardOf(o) : '', enBonus: (o.imps.includes('I_DEEPWELL') ? R.energy : 0) + R.lv.energy, corpHpBonus: Math.max(0, n.type === 'boss' ? Math.round(FW.ENEMIES[enemy(C, n)].hp * (GROW.BOSS.health + own.health) / 100) : R.lv.health + own.health), corpDamage: (n.type === 'boss' ? GROW.BOSS.damage : R.lv.damage) + own.damage, enrageShift: Math.max(0, R.lv.faster + own.faster), wait: GROW.CORP_WAITS, held: R.off, toll: GROW.WEDGE_COST, shields: GROW.SHIELDS + (o.imps.includes('I_LASTLINE') ? GROW.LAST_LINE : 0), bench: bench(C, o) } }; }
    function fight(C, n) { const q = setup(C, n); C.S = FW.newFight(q.eid, q.seed, q.fam, q.deck, q.opt); C.run.energy = 0; C.run.fights++; C.met = Object.assign({}, C.met, { [q.eid]: metOf(C, q.eid) + 1 }); C.undo = []; C.screen = 'fight'; fell.delete(C); turnsOf.set(C, [[FW.owned(C.S, 'P'), C.S.integ]]); }
    /** What decided the last fight of a street that was lost, kept beside the game and not in it (played again it comes out the same): {enemy, turns: [[your wedges, health] before the fight and after each turn]}. */
    const turnsOf = new WeakMap(), fell = new WeakMap();
    /** It in two lines, or [] when the street was not lost in a fight. */
    function tale(C) {
      const q = fell.get(C); if (!q) return []; const l = q.turns, from = Math.max(0, l.length - 9), row = i => l.slice(from).map(x => x[i]).join(', '), drop = i => l.slice(1).reduce((b, x, k) => { const d = l[k][i] - x[i]; return d > b.d ? { d, t: k + 1 } : b; }, { d: 0, t: 0 }), w = drop(0), h = drop(1), turn = (from ? 'after turns ' + from : 'at the start and after turns 1') + ' to ' + (l.length - 1);
      return [q.enemy + ', ' + turn + ': your wedges ' + row(0) + '. Health ' + row(1) + '.', w.d && w.t === h.t ? 'Turn ' + w.t + ' cost most: ' + w.d + (w.d > 1 ? ' wedges' : ' wedge') + ' and ' + h.d + ' health.' : [w.d ? 'Turn ' + w.t + ' cost most wedges: ' + w.d + '.' : '', h.d ? 'Turn ' + h.t + ' cost most health: ' + h.d + '.' : ''].filter(x => x).join(' ')].filter(x => x);
    }
    function endFight(C) {
      const s = C.S, R = C.run, n = here(C), o = runner(C), won = s.outcome === 'win', was = R.hp; R.hp = won ? healthAfter(R, s.down ? 0 : s.integ) : 0; C.fights.push({ st: R.st, type: n.type, enemy: s.eid, layer: n.layer, cls: o.cls, fam: s.fam, won, turns: s.turn, from: was, to: R.hp, deck: o.deck.length, own: s.w.filter(w => w.o === 'P').length, ...(s.fk.hag ? { hag: FW.paid(s) } : {}), down: s.down, left: s.integ, helps: all8(C, o).filter(h => !restOf(C, h.id) && s.as[h.id] < h.times).length });
      if (!won || R.hp <= 0) { if (turnsOf.has(C)) fell.set(C, { enemy: FW.ENEMIES[s.eid].nm, turns: turnsOf.get(C) }); over(C, false); return; } if (n.type === 'boss') { over(C, true); return; } rested(C, s); const hard = isHard(n), cred = RULES.CREDITS[hard ? 'hard' : 'fight'] + (s.cred || 0) + (perkOn(o, 'BANK') ? GROW.ON_STREET.BANK : 0); R.loose += cred; if (perkOn(o, 'MENDER')) R.hp = Math.min(R.max, R.hp + GROW.ON_STREET.MENDER); const safe = n.type === 'rack'; if (safe) { if (!isEnd(C, n)) heal(C, RULES.RACK_HEAL); bank(C); }
      C.S = null; C.undo = []; C.offer = { cards: loot(C, hard), hard, rerolls: 0, taken: false, imp: hard ? chip(C, o) : null, impTaken: !hard, more: !hard && perkOn(o, 'PACK') ? 1 : 0, cred, turns: s.turn, safe }; if (!C.offer.imp) C.offer.impTaken = true; C.screen = 'reward';
    }
    const perkOn = (o, k) => o.wheel.majors.concat(o.wheel.minors).includes(k) && !GROW.muted('street', k);

    // ---- what is offered ----
    /** Three cards: for each one draw for the rarity, one for the card of that rarity; a rarity with none left gives the next lower one, then the next higher. */
    function loot(C, hard, n, shop, who) {
      const bd = RULES.RAR[hard ? 'hard' : 'fight'], out = []; while (out.length < (n || RULES.OFFER) + (n || shop ? 0 : C.run.more)) { let a = rnd(C) * 100, i = RARITY.findIndex(r => (a -= bd[r]) < 0); if (i < 0) i = 2; const x = rnd(C), order = [0, 1, 2].filter(q => q <= i).reverse().concat([0, 1, 2].filter(q => q > i)), l = order.map(q => POOL[(who || runner(C)).cls].filter(k => FW.CARDS[k].r === RARITY[q] && !out.includes(k))).find(q => q.length); if (!l) break; out.push(l[Math.floor(x * l.length)]); } return out;
    }
    const chipPool = o => CHIPS.filter(k => !o.imps.includes(k) && !(k === 'I_SNAPNUDGE' && o.imps.includes('I_LONGNUDGE')) && !(k === 'I_LONGNUDGE' && o.imps.includes('I_SNAPNUDGE')));
    /** One implant the runner does not have. */
    function chip(C, o) { const l = chipPool(o), x = rnd(C); return l[Math.floor(x * l.length)] || null; }
    /** n more, all different and none of them k. */
    function chipsBut(C, o, k, n) { const l = []; for (let i = 0; i < n; i++) { const q = chipPool(o).filter(x => x !== k && !l.includes(x)), x = rnd(C); if (q.length) l.push(q[Math.floor(x * q.length)]); } return l; }
    /** The implants a MAINFRAME still has. */
    const chipsOf = f => [f.chip].concat(f.more || []).filter(k => k);
    /** At most one free implant a netrun from what is found on the way. */
    function foundChip(C) { const k = chip(C, runner(C)); if (!k || C.run.find) return null; C.run.find = true; return k; }
    const times = v => GROW.PRICE === 1 ? v : Math.max(1, Math.round(v * GROW.PRICE)), cardPrice = k => times(RULES.CARD[FW.CARDS[k].r] || RULES.CARD.C), chipPrice = k => times(RULES.IMPLANTS[k.slice(2)] || RULES.IMPLANT), rising = ([p, more], n) => times(p + more * n);
    const swapPool = (k, cls) => (POOL[cls] || LOOT).filter(x => x !== k && FW.CARDS[x].r === FW.CARDS[k].r);
    function enter(C, n) {
      const R = C.run, o = runner(C); R.path.push(n.id); R.pos = n.id; R.ask = false; if (SG.isFightNode(n)) { fight(C, n); return; } if (n.type === 'shop') { const [more, imps] = perksOf(o).includes('HAGGLE') ? GROW.HAGGLE_SHOP : [0, 0]; C.offer = { buy: loot(C, false, more ? RULES.OFFER + more : 0, true), chip: chip(C, o), patches: 0, swapped: [] }; if (imps) C.offer.more = chipsBut(C, o, C.offer.chip, imps); C.screen = 'shop'; return; }
      const all = RULES.FINDS.reduce((a, q) => a + q[1], 0); let x = rnd(C) * all; const what = RULES.FINDS.find(q => (x -= q[1]) < 0) || RULES.FINDS[2]; C.offer = { what: what[0] }; if (what[0] === 'STASH') C.offer.chip = foundChip(C); C.screen = 'find';
    }
    /** Three cards to take one of, outside of a fight. */
    function cards(C) { C.offer = { cards: loot(C, false), hard: false, rerolls: 0, taken: false, imp: null, impTaken: true, more: 0, plain: true }; C.screen = 'reward'; }

    // ---- moves ----
    const prices = C => { const o = runner(C); return { remove: rising(RULES.REMOVE, o.use.remove), swap: rising(RULES.SWAP, o.use.swap), patch: rising([RULES.PATCH[1], RULES.PATCH[2]], C.offer && C.offer.patches || 0), reroll: rising(RULES.REROLL, C.offer && C.offer.rerolls || 0) }; };
    const POOR = 'Not enough credits.', NOT = 'Not on offer.', LATER = 'That is not possible now.', NAMES = { fight: 'a fight', elite: 'a hard fight that pays an implant too', rack: 'a hard fight', shop: 'a shop, no fight. For credits: buy a card or an implant, remove or swap a card, patch up', event: 'a find, no fight. One of three: a black market (buy a card or sell one), a locked crate (credits, a card or an implant), or a dead drop (health, a card or an implant)', boss: 'the boss of the corp HQ: beat it and the campaign is won' };
    const chipName = k => FW.PERKS[k].nm, distinct = l => [...new Set(l)];
    /** Plays one move. Returns why not, or ''. */
    function move(C, id) { const no = act(C, String(id)); if (!no && told) told(id); return no; }
    /** Whether a move showed something nobody could know (a card drawn, a die thrown): it cannot be taken back then. */
    const drew = (s, was) => s.rng !== was.rng || s.draw.length !== was.draw.length;
    function act(C, id) {
      const R = C.run; if (!R) return LATER; const o = runner(C), at = id.indexOf(':'), a = at < 0 ? id : id.slice(0, at), b = at < 0 ? '' : id.slice(at + 1), f = C.offer, P = prices(C);
      if (C.screen === 'street') {
        if (a === 'go') { const n = next(C).find(q => String(q.id) === b); if (!n) return 'That step is not next.'; enter(C, n); return ''; }
        if (id === 'abandon') { R.ask = true; return ''; } if (id === 'abandon:cancel') { R.ask = false; return ''; } if (id === 'abandon:confirm' && R.ask) { over(C, false); return ''; } return LATER;
      }
      if (C.screen === 'fight') {
        const s = C.S; if (s.outcome) { if (a !== 'continue') return 'The fight is over.'; endFight(C); return ''; }
        if (a === 'end') { if (quiet) s.lite = true; last = FW.endTurn(s); s.lite = false; C.undo = []; const t = turnsOf.get(C); if (t) t.push([FW.owned(s, 'P'), s.outcome === 'lose' && s.down ? 0 : s.integ]); return ''; }
        if (a === 'undo') { if (!C.undo.length) return 'Nothing to take back.'; C.S = C.undo.pop(); return ''; }
        if (a === 'play') { const [h, i] = b.split('@'), k = s.hand[+h], w = i === undefined ? -1 : +i; if (!/^\d+$/.test(h) || i !== undefined && !/^\d+$/.test(i) || !FW.canPlay(s, +h, w)) return s.hand[+h] && (w < 0 || s.w[w]) ? FW.whyPlay(s, +h, w) : 'No such card or wedge.'; const snap = FW.clone(s); FW.play(s, +h, w); if (k === 'BOOTSTRAP' || drew(s, snap)) C.undo = []; else C.undo.push(snap); return ''; }
        if (id === 'deal') { if (!FW.canDeal(s)) return LATER; const snap = FW.clone(s); FW.deal(s); C.undo.push(snap); return ''; }
        if (a === 'assist') { const [c, i] = b.split('@'); if (!/^\d+$/.test(i || '') || !FW.canAssist(s, c, +i)) return FW.whyHelp(s, c, +i); const snap = FW.clone(s); FW.assist(s, c, +i); if (drew(s, snap)) C.undo = []; else C.undo.push(snap); return ''; } return LATER;
      }
      if (C.screen === 'reward') {
        if (a === 'card' && !f.taken) { if (b === 'skip') { if (o.imps.includes('I_DEEPWELL')) R.energy += RULES.SKIP_ENERGY; } else if (f.cards.includes(b)) o.deck.push(b); else return NOT; if (f.more) { f.more--; f.cards = loot(C, f.hard); } else f.taken = true; if (f.impTaken && f.taken) onward(C); return ''; }
        if (a === 'imp' && !f.impTaken) { if (b === f.imp) o.imps.push(b); else if (b !== 'skip') return NOT; f.impTaken = true; if (f.taken) onward(C); return ''; }
        if (id === 'reroll' && !f.taken) { if (purse(C) < P.reroll) return POOR; pay(C, P.reroll); f.rerolls++; f.cards = loot(C, f.hard); return ''; } return LATER;
      }
      if (C.screen === 'shop') {
        if (a === 'leave') { onward(C); return ''; }
        if (a === 'buy') { if (!f.buy.includes(b)) return NOT; if (purse(C) < cardPrice(b)) return POOR; pay(C, cardPrice(b)); o.deck.push(b); f.buy = f.buy.filter(k => k !== b); return ''; }
        if (a === 'buyimp') { if (!chipsOf(f).includes(b)) return NOT; if (purse(C) < chipPrice(b)) return POOR; pay(C, chipPrice(b)); o.imps.push(b); if (f.chip === b) f.chip = null; else f.more = f.more.filter(k => k !== b); return ''; }
        if (a === 'remove') { if (!o.deck.includes(b)) return 'No such card in the deck.'; if (o.deck.length <= RULES.DECK_MIN) return 'A deck keeps ' + RULES.DECK_MIN + ' cards.'; if (purse(C) < P.remove) return POOR; pay(C, P.remove); o.use.remove++; o.deck.splice(o.deck.indexOf(b), 1); return ''; }
        if (a === 'swap') { const i = o.deck.indexOf(b), l = i < 0 ? [] : swapPool(b, o.cls); if (!l.length) return 'No such card in the deck.'; if (purse(C) < P.swap) return POOR; pay(C, P.swap); o.use.swap++; o.deck[i] = pickOf(C, l); f.swapped.push([b, o.deck[i]]); return ''; }
        if (a === 'patch') { if (R.hp >= R.max) return 'Health is full.'; if (purse(C) < P.patch) return POOR; pay(C, P.patch); f.patches++; heal(C, RULES.PATCH[0]); return ''; } return LATER;
      }
      if (C.screen === 'find') {
        if (a === 'leave') { onward(C); return ''; }
        if (f.what === 'MARKET') { if (id === 'buy') { if (purse(C) < RULES.MARKET[0]) return POOR; pay(C, RULES.MARKET[0]); cards(C); return ''; } if (a === 'sell') { if (!o.deck.includes(b)) return 'No such card in the deck.'; if (o.deck.length <= RULES.DECK_MIN) return 'A deck keeps ' + RULES.DECK_MIN + ' cards.'; o.deck.splice(o.deck.indexOf(b), 1); R.loose += RULES.MARKET[1]; onward(C); return ''; } }
        if (f.what === 'CRATE' && id === 'pry') { if (purse(C) < RULES.CRATE[0]) return POOR; pay(C, RULES.CRATE[0]); let x = rnd(C) * RULES.CRATE_W.reduce((p, q) => p + q, 0); const i = RULES.CRATE_W.findIndex(q => (x -= q) < 0), k = i === 2 ? foundChip(C) : null; if (i === 1) { cards(C); return ''; } if (k) { o.imps.push(k); C.offer = { what: 'OPEN', got: k }; return ''; } R.loose += RULES.CRATE[1]; C.offer = { what: 'OPEN', got: '' }; return ''; }
        if (f.what === 'STASH') { if (id === 'heal') { if (R.hp >= R.max) return 'Health is full.'; heal(C, RULES.FIND_HEAL); onward(C); return ''; } if (id === 'implant') { if (!f.chip) return NOT; o.imps.push(f.chip); onward(C); return ''; } if (id === 'card') { cards(C); return ''; } }
      } return LATER;
    }
    /** What can be done now: [{id, tx}]. All of it is accepted by move. */
    function moves(C) {
      const R = C.run, l = [], add = (id, tx) => l.push({ id, tx }); if (!R) return l; const o = runner(C), f = C.offer, P = prices(C), rich = p => purse(C) >= p;
      if (C.screen === 'street') { next(C).forEach(n => add('go:' + n.id, about(C, n))); if (R.ask) { add('abandon:confirm', 'Yes, give up: ' + o.cs + ' is lost'); add('abandon:cancel', 'No, keep running'); } else add('abandon', 'Give up this netrun (asks again: ' + o.cs + ' is lost)'); }
      else if (C.screen === 'fight') { const s = C.S; if (s.outcome) { add('continue', s.outcome === 'win' ? 'Go on' : 'Go on: ' + o.cs + ' is lost'); return l; } FW.moves(s).forEach(m => add('play:' + m.h + (m.i < 0 ? '' : '@' + m.i), FW.cname(s.hand[m.h]) + (m.i < 0 ? '' : ' on wedge ' + m.i))); FW.assists(s).forEach(m => add('assist:' + m.a + '@' + m.i, m.a + ' helps, ' + helpSay(Object.assign({ times: 1 }, FW.helperOf(s, m.a))) + ': wedge ' + m.i)); if (FW.canDeal(s)) add('deal', 'Take the offer: ' + FW.offerSay(s)); if (C.undo.length) add('undo', 'Take back the last card'); add('end', 'SEND IT'); }
      else if (C.screen === 'reward') { if (!f.taken) { f.cards.forEach(k => add('card:' + k, FW.cname(k))); add('card:skip', 'No card'); if (rich(P.reroll)) add('reroll', 'Three others, ' + P.reroll + ' credits'); } if (!f.impTaken) { add('imp:' + f.imp, chipName(f.imp) + ': ' + FW.PERKS[f.imp].line); add('imp:skip', 'No implant'); } }
      else if (C.screen === 'shop') { f.buy.filter(k => rich(cardPrice(k))).forEach(k => add('buy:' + k, 'Buy ' + FW.cname(k) + ', ' + cardPrice(k))); chipsOf(f).filter(k => rich(chipPrice(k))).forEach(k => add('buyimp:' + k, 'Buy ' + chipName(k) + ', ' + chipPrice(k))); if (o.deck.length > RULES.DECK_MIN && rich(P.remove)) distinct(o.deck).forEach(k => add('remove:' + k, 'Remove ' + FW.cname(k) + ', ' + P.remove)); if (rich(P.swap)) distinct(o.deck).filter(k => swapPool(k, o.cls).length).forEach(k => add('swap:' + k, 'Swap ' + FW.cname(k) + ' for another of its kind, ' + P.swap)); if (R.hp < R.max && rich(P.patch)) add('patch', 'Patch up: health +' + gain(C, RULES.PATCH[0]) + ', ' + P.patch); add('leave', 'Move on'); }
      else if (C.screen === 'find') { if (f.what === 'MARKET') { if (rich(RULES.MARKET[0])) add('buy', 'Look at three cards and take one, ' + RULES.MARKET[0] + ' credits'); if (o.deck.length > RULES.DECK_MIN) distinct(o.deck).forEach(k => add('sell:' + k, 'Sell ' + FW.cname(k) + ' for ' + RULES.MARKET[1])); } else if (f.what === 'CRATE') { if (rich(RULES.CRATE[0])) add('pry', 'Pry it open, ' + RULES.CRATE[0] + ' credits'); } else if (f.what === 'STASH') { if (R.hp < R.max) add('heal', 'Patch up: health +' + gain(C, RULES.FIND_HEAL)); if (f.chip) add('implant', 'Take the implant: ' + chipName(f.chip)); add('card', 'Take one of three cards'); } add('leave', 'Move on'); } return l;
    }
    /** What a node is for: a fight, what a rack does, what a TERMINAL and a MAINFRAME offer. */
    const purpose = (C, n) => n.type === 'rack' ? isEnd(C, n) ? 'the last one: win it and the netrun is won' : 'a hard fight that pays an implant too. After it your credits are safe, and it heals ' + aboutHeal(C, RULES.RACK_HEAL) : NAMES[n.type];
    /** A node in words. */
    const about = (C, n) => NODE[n.type] + ': ' + (SG.isFightNode(n) ? FW.ENEMIES[enemy(C, n)].nm + '. ' + FW.ENEMIES[enemy(C, n)].say + ' ' : '') + purpose(C, n) + ' (step ' + n.layer + ', ' + n.place + ')';

    /** What a won street brings on average, for the test buttons only: measured with the strong bot (node bal.js streets). */
    const HAUL = { cards: 7, imps: 3, credits: 50 };
    function haul(C, cs) { const o = C.crew.find(x => x.cs === cs); if (!o || C.run) return; C.street++; for (let i = 0; i < HAUL.cards; i++) o.deck.push(loot(C, false, 1, false, o)[0]); for (let i = 0; i < HAUL.imps; i++) { const k = chip(C, o); if (k) o.imps.push(k); } C.credits += HAUL.credits; }
    /** What is the same after the same moves. */
    const digest = C => { const { undo, ...z } = C; return hash([z, (undo || []).length]); };
    return { NORMALS, TEACH, BOSSES, metOf, chipsOf, FW, SG, GROW, offers, raise, swapSay, tale, talents, brings, helpFor, peek, RULES, NODE, LOOT, CHIPS, SIGS, HAUL, cell, join, gone, start, move, moves, digest, hash, haul, POOL, familyOf, cardOf, runner, node, here, next, enemy, setup, helpOf, helpSay, bench, helpers, perksOf, carried, fightSeed, HQ_DEPTH: SG.CL.hqDepth, about, purpose, health, gain, purse, prices, cardPrice, chipPrice, chipName, swapPool, isEnd, isHard, maxHp, integ, lastTurn: () => last, listen: f => { told = f; }, quiet: v => { quiet = v; } };
  }
  if (typeof module === 'object' && module.exports) module.exports = Street; else root.Street = Street;
})(typeof self !== 'undefined' ? self : this);
