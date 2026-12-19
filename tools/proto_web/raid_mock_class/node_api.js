// Node API for Mock P: a clean way to play a raid with no browser, for critics and bots.
// new Game({layout, commander, seed}) -> g.legal() lists the legal moves, g.apply(move) takes one, g.state() reads everything the screen shows.
// Everything is deterministic: the same options and the same moves give the same raid. No DOM, no Math.random. See README "Playing from node".
// The state shows only what the screen shows: no projected finish, no ticks-to-break, no upgrade-impact preview.
'use strict';
const S = require('./class_sim.js');
const L = S.LEVERS;

const MOVE_HELP = {
  layout: '{type:"layout", name:"RIVER"|"GRID"|"PLAZA"}  (setup only; restarts the board, the deal stays)',
  commander: '{type:"commander", name:"LOCKDOWN"|"DECOY"|"OVERWATCH"|"SIEGE"}  (setup only)',
  place: '{type:"place", cls:"GUNNER"|"SAPPER"|"HACKER"|"FIXER", block:N}  (setup: put one unplaced installation of that class on a free rooftop)',
  unplace: '{type:"unplace", block:N}  (setup: take the installation off a rooftop)',
  move: '{type:"move", inst:"G1", block:N}  (setup: any number, free; each pause: at most MOVES_PER_PAUSE (' + S.LEVERS.MOVES_PER_PAUSE + ') relocations, state.relocations.left; moving a HACKER takes its signs down (logged))',
  aim: '{type:"aim", inst:"S1", seg:"h2_3"}  (a SAPPER aims its first trap at one of the streets round its rooftop)',
  sign: '{type:"sign", inst:"H1", node:N, seg:"h2_3"}  (setup and every pause: a HACKER puts a false sign at a junction in its reach (never on the site, an entry or an outpost), pointing down one street there; each unit takes a sign once; only a NAV itself ignores signs)',
  unsign: '{type:"unsign", node:N}  (setup and every pause: take a sign down)',
  undo: '{type:"undo"}  (takes back the last placement, move, aim, sign, shield, street work, pick or hold of this pause; a reroll is never refunded)',
  family: '{type:"family", name:"HOT"}  (setup: the first pick. Take one of the families in state.setupFamilies, one per class; its step 1 is installed. Choosing again swaps it. Needed before start)',
  start: '{type:"start"}  (setup: needs every installation placed and a family chosen; wave 1 comes on and plays out fully, then the first pause begins)',
  pick: '{type:"pick", offer:"O1"|...|"O4"|"F1", cap:1|2}  (one pick a pause, before run. cap only on a CAPSTONE offer, where it is required: 1 = its WIDE effect, 2 = its TALL effect (the offer lists both). One offer per class, its family\'s next step, up to the capstone at step ' + S.LEVERS.FAM_CAP + '; F1, when there is one, is a FUSION: a new effect that uses two classes, offered when one holds step 2 and the other step 1; it also installs the next step of the weaker of the two; at most ' + S.LEVERS.FUSION.max + ' a raid)',
  block: '{type:"block", street:"h2_3"}  (STREET WORK, one at setup and one at each pause, outside the relocations: the corp counts that street ' + S.LEVERS.WORK.block + ' longer, never a seal)',
  bait: '{type:"bait", street:"h2_3"}  (the other STREET WORK: the corp counts that street as ' + S.LEVERS.WORK.bait + ' long, burned or not, so it prefers it. At most ' + S.LEVERS.WORK.max + ' works stand; a newer one removes the oldest)',
  reroll: '{type:"reroll"}  (REROLLS + floor(waves x REROLL_PER_WAVE) per raid: four new offers)',
  leave: '{type:"leave"}  (at the last ' + S.LEVERS.EXIT_LAST + ' pauses, before anything else: the raid ends now, one tier milder than you stand (clean when the needed burn is met); state.exit.leave names it; banked prizes kept)',
  hold: '{type:"hold", wave:1|2}  (at the last ' + S.LEVERS.EXIT_LAST + ' pauses: play the next wave as PLAIN (1) or HARD (2), for that wave\'s prize; state.exit.waves shows both with their units, morale, entries, routes and prize; a rout in a HARD wave burns ' + S.LEVERS.CHOICE.hard.burn + ' units; a unit at the site then costs one tier more than where you stood (ELITES when you stood clean), and the banked prizes; then pick and run as usual)',
  shield: '{type:"shield", inst:"G1"}  (LOCKDOWN only, at a pause: costs ' + S.LEVERS.SHIELD_COST + ' relocation; that installation of the locked class keeps working through the next wave; at most one a wave)',
  skip: '{type:"skip"}  (only when no offer can be taken)',
  run: '{type:"run"}  (leave the pause: the next wave comes on and plays out fully (every unit routs home, takes an outpost or reaches the site), then the next pause, or the raid ends)'
};

/** One of an exit pause's two waves, as the screen shows it. */
function waveOf(s, v) { const w = S.waveInfo(s, v); return { wave: v, name: w.name, units: w.kinds.map((k, i) => ({ kind: k, morale: w.morale[i] })), armor: w.armor, speed: w.speed, entries: w.entries, spawns: w.spawns, routes: w.routes.map(r => ({ from: r.from, kind: r.kind, length: S.routeLen(r.nodes), nodes: r.nodes.slice() })), prize: { key: w.prize.key, text: w.prize.text } }; }

class Game {
  /** opts: {seed (default 1), layout ("RIVER" default), commander (seeded default), levels ({GUNNER:2,...}), bonus ([] = no bonus rooftops), decks (operative decks), noPicks, noFusions}. */
  constructor(opts) {
    opts = Object.assign({ seed: 1 }, opts || {}); this.opts = opts; this.seed = opts.seed; this.decks = opts.decks;
    this.s = S.newRaid(this.seed, this.decks, { layout: opts.layout, commander: opts.commander, levels: opts.levels, bonus: opts.bonus, noPicks: opts.noPicks, noFusions: opts.noFusions });
    this.moves = []; this.seen = this.s.log.length;
  }
  /** The static map of the current layout: nodes (row, col), streets (id, ends, length, alley), rooftop blocks (id, row, col, the streets round it, valid = takes an installation), the site, the entry pool. */
  map() {
    const s = this.s; S.useLayout(s.layout);
    const nodes = []; for (let n = 0; n < S.R * S.R; n++) nodes.push({ id: n, row: Math.floor(n / S.R), col: n % S.R });
    const streets = S.SEGS.map(x => ({ id: x.id, a: x.a, b: x.b, len: x.len, alley: x.alley, bridge: S.BRIDGES.indexOf(x.id) >= 0 }));
    const blocks = []; for (let b = 0; b < S.NB; b++) blocks.push({ id: b, row: Math.floor(b / S.NBC), col: b % S.NBC, valid: S.validBlock(b), streets: S.BLOCKSEGS[b].slice(), bonus: s.bonus[b] || null });
    return { layout: s.layout, nodeRows: S.R, blockRows: S.NBC, nodes, streets, blocks, site: S.CACHES[0], entryPool: S.FRONTS[0].slice(), riverRow: S.RIVER_ROW };
  }
  /** Everything the screen shows right now, as plain JSON. */
  state() {
    const s = this.s; S.useLayout(s.layout);
    const live = s.phase === 'plan' || s.phase === 'run';
    // the evidence burn fills as corp units rout (each = 1 / every unit of the raid); neededUnits = the units that must rout (the needed share of the raid's total, rounded up); tier marks sit on the bar where that much of the needed share is still to go
    const nd = S.neededShare(s); const burn = { text: S.burnText(s), routed: s.burned, neededUnits: S.neededUnits(s), units: s.unitsTotal, share: +S.burnShare(s).toFixed(3), needed: +nd.toFixed(3), baseNeeded: +S.baseNeeded().toFixed(3), baseCut: L.BURN_BASE_CUT, stillNeeded: +S.shortShare(s).toFixed(3), cuts: S.burnCuts(s), tierMarks: L.TIERS.filter(x => x.at > 0).map(x => ({ stillNeeded: x.at, burned: +(nd * (1 - x.at)).toFixed(3), tier: x.key, penalty: x.text })), waves: S.nWaves(), wavesHeld: s.waveEnds.length };
    const lead = live ? S.leadUnit(s) : null;
    const leadText = lead ? { unit: lead.uid, streets: lead.streets, length: lead.len, text: lead.streets + ' street' + (lead.streets === 1 ? '' : 's') + ', ' + lead.len + ' long' } : null;
    const traps = Object.keys(s.traps).sort().map(sg => { const i = S.segInfo(s, sg); return { street: sg, inst: i.inst, kind: i.trap, armed: i.armed, rearmIn: i.rearm }; });
    const stackOf = c => s.stack[S.CLASS_TYPE[c]].map(w => ({ family: w.fam, axis: S.FAMILIES[w.fam].axis, rarity: w.rar, strength: w.str, picks: w.n, maxPicks: L.FAM_CAP, card: w.card, blurb: S.FAMILIES[w.fam].blurb, stat: S.statText(w.fam, w.str, null, w.cap), capstone: w.cap ? S.capText(w.fam, w.alt) : null, capstoneChoice: w.cap ? (w.alt === 2 ? 'TALL' : 'WIDE') : null }));
    const upgrades = {}; S.OPR.forEach(c => { upgrades[c] = stackOf(c); });
    const installations = s.insts.map(i => ({ id: i, cls: s.cls[i], block: s.ops[i], bonus: s.ops[i] === null ? null : (s.bonus[s.ops[i]] || null), offline: !!s.off[i], dugIn: { level: s.dug[i] || 0, max: L.DUG.max, bonusPercent: Math.round(100 * (S.dugOf(s, i) - 1)) }, shielded: S.shielding(s, i), zone: s.ops[i] === null ? [] : S.mine(s, i).slice(),
      signs: s.cls[i] === 'HACKER' ? S.signsOf(s, i) : undefined, signCap: s.cls[i] === 'HACKER' ? S.signCap(s, i) : undefined }));
    const signs = Object.keys(s.signs).map(Number).sort((a, b) => a - b).map(n => ({ node: n, street: s.signs[n].seg, inst: s.signs[n].inst }));
    const units = s.units.filter(u => !u.out && !u.atSite).map(u => { const st = S.unitStatus(s, u), d = S.unitDist(s, u);
      return { id: u.id, kind: u.type, squad: u.squad, node: u.node, street: u.seg, to: u.to, morale: +u.morale.toFixed(1), moraleMax: u.mmax, rider: !!u.rider, routed: !!u.routed, walkingBack: u.rev > 0 ? u.rev : 0, status: st ? st.kind : 'WALKING', statusTicks: st ? st.n : 0, shaken: !!u.shaken, untouchable: !!u.hide, unconfirmed: S.unconfirmed(s, u), ignoresSigns: u.type === 'NAV', fromOutpost: !!u.fromOutpost,
        distance: d ? { streets: d.streets, length: d.len, text: d.streets + ' street' + (d.streets === 1 ? '' : 's') + ', ' + d.len + ' long' } : null }; });
    const atSite = s.units.filter(u => u.atSite && !u.ghost).length;
    const routes = S.squadRoutes(s).map(r => ({ squad: r.squad, from: r.from, kind: r.kind, length: S.routeLen(r.nodes), nodes: r.nodes.slice(), takesOutpost: r.takes })); // takesOutpost: the outpost the first unit on this route takes on its way, or null. from: entry | outpost | beat2 (the final push's second beat) | unit
    const offers = s.phase === 'plan' && !s.decided ? s.offers.map(o => ({ id: o.id, fusion: o.fusion ? o.fams.slice() : null, raisedByOutpost: !!o.raised, family: o.fam, axis: o.fusion ? 'FUSION' : S.FAMILIES[o.fam].axis, forClass: S.TYPE_CLASS[o.type], rarity: o.rar, strength: o.str, stat: o.addsText, burnCut: o.burnCut || 0, rider: o.rider ? { kind: o.rider.kind, wave: o.rider.wave + 1, n: o.rider.n, text: o.riderText /* extra units: outside the unit total; each one routed burns LEVERS.RIDER.burn as a bonus */ } : null, facts: S.offerNote(s, o), step: o.step, stepOf: o.fusion ? o.stepFam : undefined /* the family a FUSION also adds a step to */, bothSteps: !!o.two /* steps 1 and 2 in one pick */, capstone: !!o.capstone, capstoneEffects: o.capstone ? o.capEffects.slice() : null, picksOfFamily: o.fusion ? 0 : S.famCount(s, o.type, o.fam), maxPicks: o.fusion ? 1 : L.FAM_CAP })) : []; // what this pick adds (never what the stack becomes)
    const cmd = { name: s.cmd, rule: S.CMD_INFO[s.cmd].rule, favoredMix: (L.CMD_MIX[s.cmd] || []).slice(), favoredText: S.cmdMixText(s.cmd), now: S.cmdNote(s), offlineClass: s.lock, nextLocks: S.lockPlan(s).slice(1), shield: s.cmd === 'LOCKDOWN' ? { cost: L.SHIELD_COST, canShield: S.shieldable(s), shielded: s.insts.filter(i => S.shielding(s, i)) } : null, offlineInstallations: Object.keys(s.off), overwatchSquare: s.ow ? { row: s.ow.r, col: s.ow.c, size: L.OW_SIZE } : null };
    const bonus = Object.keys(s.bonus).map(b => ({ block: +b, kind: s.bonus[b], blurb: S.BONUS_INFO[s.bonus[b]].blurb }));
    const br = S.briefing(s.seed, s.cmd).squads.map(q => ({ squad: q.squad, size: q.kinds.length, kinds: q.counts, riders: S.ridersAt(s, q.squad - 1), finalPush: q.finalPush, choices: q.choices ? q.choices.map(c => ({ name: c.name, kinds: c.counts })) : null, counters: Object.keys(q.counts).filter(k => S.KIND_AXIS[k]).map(k => k + ' counters ' + S.KIND_AXIS[k] + ' (' + S.KIND_BLURB[k] + ')') }));
    return {
      phase: s.phase, tick: s.tick, seed: s.seed, layout: s.layout, relocations: { left: S.movesLeft(s), perPause: S.movesCap(s) }, signsStripped: s.signsStripped || 0, strippedAt: Object.keys(s.stripAt || {}).map(Number).sort((a, b) => a - b), cascadeRouts: s.cascadeRouts || 0, unitsTotal: s.unitsTotal, /* */ heat: L.HEAT, waves: S.nWaves(), doctrine: s.doctrine ? { axis: s.doctrine, effect: S.DOCTRINE_TEXT[s.doctrine] } : null, squadsSpawned: s.squadNext, pause: s.phase === 'plan' ? s.squadNext : null, /* the same number as the log's PAUSE n */
      burn, leadUnit: leadText, pauseSummary: live ? S.pauseSummary(s).map(x => ({ unit: x.uid, kind: x.kind, squad: x.squad, streets: x.streets, length: x.len, morale: x.morale, moraleMax: x.mmax, routed: x.routed, unconfirmed: x.unconfirmed })) : [],
      commander: cmd, installations, upgrades, fusions: s.fusions.map(id => ({ id, name: S.FUSIONS[id].name, families: S.FUSIONS[id].fams.slice(), effect: S.fusionText(id), working: !!S.liveFusions(s)[id], streets: S.meetStreets(s, id) })), traps, signs, noSignJunctions: S.noSignNodes(s), units, unitsAtSite: atSite, routes, offers,
      exit: (open => ({ fromPause: S.exitFrom(), open, barMetInWave: s.barMet || null, mustChoose: S.mustChoose(s), holding: s.holding, heldWaves: s.heldWaves.slice(), banked: s.banked.map(p => p.key), surplus: { burnedPastNeed: S.surplusOf(s), perRank: L.SURPLUS.per, ranksUsed: s.ranksUsed, ranksForNextPrize: S.ranksReady(s), prizeRanks: S.prizeRanks().map(p => p.key) },
        leave: open && !s.holding ? S.leaveText(s) : null, waves: open && !s.holding ? [1, 2].map(v => waveOf(s, v)) : null, held: open && s.holding ? waveOf(s, S.varOf(s, s.squadNext)) : null, hold: open ? (s.holding ? [S.holdText(s)] : [S.holdText(s, 1), S.holdText(s, 2)]) : null, arrivalText: open ? 'a unit at the site = ' + S.worseText(s.holding ? s.holdBase : S.standShare(s)) + '; ' + S.tierOf(L.ARRIVE_MET).name + ' if the need was met in that wave' : null, standTier: open ? S.tierOf(S.standShare(s)).key : null, leaveTier: open && !s.holding ? S.tierOf(S.leaveShare(s)).key : null, arrivalTier: open ? S.tierOf(S.arriveEnd(s.holding ? s.holdBase : S.standShare(s))).key : null,
        prizes: Array.from({ length: S.nWaves() - S.exitFrom() }, (_, k) => ({ wave: S.exitFrom() + k + 1, plain: S.prizeOf(S.exitFrom() + k, 1), hard: S.prizeOf(S.exitFrom() + k, 2) })).map(p => ({ wave: p.wave, PLAIN: { key: p.plain.key, text: p.plain.text }, HARD: { key: p.hard.key, text: p.hard.text } })) }))(s.exitOpen && s.phase === 'plan'),
      burnedStreets: Object.keys(s.burnedSt).sort().map(sg => ({ street: sg, added: s.burnedSt[sg], ignored: S.workOn(s, sg) === 'bait' })), burnedCap: L.BURNED.cap,
      streetWork: { left: s.phase === 'plan' || s.phase === 'setup' ? s.workLeft : 0, perPause: L.WORK.perPause, max: L.WORK.max, works: s.works.map((w, i) => ({ street: w.street, how: w.how, countedLength: S.edgeCost(s, w.street), length: S.segLen(s, w.street), oldest: i === 0 && s.works.length >= L.WORK.max })) }, /* oldest: the next work removes it */
      corpGoesFor: s.hotStreet ? { street: s.hotStreet.street, routs: s.hotStreet.routs, hardEntries: s.squadNext < S.nWaves() ? S.nearestEntries(s.squadNext, s.hotStreet.street).slice(0, L.CHOICE.hard.entries).sort((a, b) => a - b) : [] } : null, /* the street that routed the most units in the last wave: HUNTERs and the HARD wave go for it */
      nextWaveGoal: s.phase === 'done' || s.squadNext >= S.nWaves() ? null : (n => (n === null ? { site: S.CACHES[0] } : { outpost: n }))(S.marchOn(s, s.squadNext)), riders: s.riders.map(r => ({ kind: r.kind, wave: r.wave + 1 })), ridersRouted: s.riderRouts,
      setupFamilies: s.phase === 'setup' ? s.setupFams.map(f => ({ family: f, forClass: S.FAMILIES[f].cls, axis: S.FAMILIES[f].axis, blurb: S.FAMILIES[f].blurb, adds: S.statText(f, S.effStr(1, 1)) })) : [], setupFamily: s.setupFam,
      wentToGround: Object.keys(s.groundAt).map(n => ({ junction: +n, units: s.groundAt[n].n, tick: s.groundAt[n].tick })), /* this wave, or the last one at a pause */
      picked: s.decided, rerollsLeft: S.rerollsLeft(s), bonusRooftops: bonus, briefing: br,
      entriesNextSquad: s.squadNext < S.nWaves() ? S.entriesOf(s, s.squadNext).concat(s.cmd === 'DECOY' ? S.decoyOf(s, s.squadNext) : []).sort((a, b) => a - b) : [],
      outpostShareNextSquad: s.squadNext < S.nWaves() ? +S.outpostShare(s.phase === 'setup' ? 0 : s.squadNext).toFixed(2) : null,
      outposts: S.outpostNodes(s).map(n => ({ node: n, taken: !!s.outposts[n], moraleMult: L.OUTPOST_MORALE, by: s.outposts[n] ? s.outposts[n].by : null, tick: s.outposts[n] ? s.outposts[n].tick : null })),
      nextSquadSpawns: s.phase === 'done' ? [] : (n => n < S.nWaves() ? S.drawnSpawns(s, n) : [])(s.squadNext),
      finalPush: { size: S.waveKinds(s, S.nWaves() - 1).length, rejoin: (s.rejoin || []).map(r => ({ kind: r.kind, outpost: r.node, unit: r.uid })), text: 'the final push: ' + S.waveKinds(s, S.nWaves() - 1).length + ' units' + ((s.rejoin || []).length ? ' +' + s.rejoin.length + ' that took an outpost' : ''), secondBeat: { afterTicks: L.PUSH.at, atLeast: L.PUSH.min, junction: S.approachOf(s, S.nWaves() - 1), pending: s.beat ? s.beat.units.map(p => p.kind) : null } },
      waveOpen: !!s.waveOpen, wavesHeld: s.waveEnds.length, hunted: Object.keys(s.hunted).map(i => ({ inst: i, offThroughPause: s.hunted[i] })),
      result: s.result ? Object.assign({}, s.result) : null, log: s.log.slice(-30).map(e => 't' + e.tick + ' ' + e.text)
    };
  }
  /** What a street work does to the drawn routes: how "block" | "bait" on a street -> [{from, entry, kind, before, after}] (walking lengths; the corp's routing rule, not a forecast of the fight). At an undecided exit pause, pass wave 1 or 2 to read that wave's routes. */
  routes(how, street, wave) { const s = this.s; S.useLayout(s.layout); const f = () => S.routeLengths(s, how, street).map(r => ({ from: r.from, entry: r.node, kind: r.kind, before: r.now, after: r.then })); return wave ? S.withWave(s, s.squadNext, wave, f) : f(); }
  /** The legal moves now, grouped (one entry per kind and installation, with the lists of blocks / streets / junctions you may use). Apply one with apply({type, ...fields}). */
  legal() {
    const s = this.s, out = []; S.useLayout(s.layout); const free = []; for (let b = 0; b < S.NB; b++) if (S.validBlock(b) && !Object.keys(s.ops).some(i => s.ops[i] === b)) free.push(b);
    if (s.phase === 'done' || s.phase === 'run') return out;
    if (s.phase === 'setup') {
      S.LAYOUT_NAMES.filter(n => n !== s.layout).forEach(n => out.push({ type: 'layout', name: n })); S.COMMANDERS.filter(n => n !== s.cmd).forEach(n => out.push({ type: 'commander', name: n }));
      S.OPR.forEach(c => { if (s.insts.some(i => s.cls[i] === c && s.ops[i] === null) && free.length) out.push({ type: 'place', cls: c, blocks: free.slice() }); });
      const placedB = s.insts.filter(i => s.ops[i] !== null).map(i => s.ops[i]); if (placedB.length) out.push({ type: 'unplace', blocks: placedB });
    }
    s.insts.forEach(i => { if (s.ops[i] !== null && (s.phase !== 'plan' || s.movesLeft > 0)) out.push({ type: 'move', inst: i, from: s.ops[i], blocks: free.slice() }); if (s.cls[i] === 'SAPPER' && s.ops[i] !== null) out.push({ type: 'aim', inst: i, segs: S.mine(s, i).slice() }); });
    s.insts.forEach(i => { if (s.cls[i] === 'HACKER' && s.ops[i] !== null) out.push({ type: 'sign', inst: i, nodes: S.signNodes(s, i), streets: S.signNodes(s, i).reduce((o, n) => { o[n] = S.SEGS.filter(x => x.a === n || x.b === n).map(x => x.id); return o; }, {}), placed: S.signsOf(s, i), cap: S.signCap(s, i) }); });
    if (S.shieldable(s).length) out.push({ type: 'shield', insts: S.shieldable(s), cost: L.SHIELD_COST });
    { const wm = S.workMoves(s); ['block', 'bait'].forEach(how => { if (wm[how].length) out.push({ type: how, streets: wm[how], removes: s.works.length >= L.WORK.max ? s.works[0].street : null, changes: wm[how].map(sg => ({ street: sg, routes: this.routes(how, sg).filter(r => r.before !== r.after) })).filter(x => x.routes.length) }); }); } // changes: the drawn routes whose length changes (a street not listed may still swap a route for one as long)
    if (Object.keys(s.signs).length) out.push({ type: 'unsign', nodes: Object.keys(s.signs).map(Number) });
    if (s.snaps.length) out.push({ type: 'undo' });
    if (s.phase === 'setup' && s.setupFams.length) out.push({ type: 'family', names: s.setupFams.filter(f => f !== s.setupFam), chosen: s.setupFam });
    if (s.phase === 'setup' && !s.insts.some(i => s.ops[i] === null) && (!s.setupFams.length || s.setupFam)) out.push({ type: 'start' });
    if (S.mustChoose(s)) { out.push({ type: 'leave', text: S.leaveText(s) }); out.push({ type: 'hold', wave: [1, 2], text: [S.holdText(s, 1), S.holdText(s, 2)] }); }
    else if (s.phase === 'plan') {
      if (!s.decided) {
        s.offers.forEach(o => { if (!s.noPicks && (o.fusion || S.famCount(s, o.type, o.fam) < L.FAM_CAP)) out.push({ type: 'pick', offer: o.id, fusion: o.fusion ? o.fams.slice() : undefined, family: o.fam, rarity: o.rar, forClass: S.TYPE_CLASS[o.type], cap: o.capstone ? [1, 2] : undefined, capstoneEffects: o.capstone ? o.capEffects.slice() : undefined }); });
        if (S.rerollsLeft(s) > 0 && !s.noPicks) out.push({ type: 'reroll' });
        if (!out.some(m => m.type === 'pick')) out.push({ type: 'skip' });
      }
      if (s.decided) out.push({ type: 'run' });
    }
    return out;
  }
  /** Take one move. Returns {ok, error, events (the new log lines), state}. An illegal move changes nothing. */
  apply(m) {
    const s = this.s; let err = ''; m = m || {};
    switch (m.type) {
      case 'layout': if (s.phase !== 'setup') err = 'The map is chosen at setup.'; else if (S.LAYOUT_NAMES.indexOf(m.name) < 0) err = 'No such layout.'; else { const cmd = s.cmd; this.opts = Object.assign({}, this.opts, { layout: m.name, commander: cmd }); this.s = S.newRaid(this.seed, this.decks, { layout: m.name, commander: cmd, levels: this.opts.levels, bonus: this.opts.bonus, noPicks: this.opts.noPicks, noFusions: this.opts.noFusions }); this.seen = 0; } break;
      case 'commander': err = S.setCommander(s, m.name); break;
      case 'family': err = S.chooseFamily(s, m.name); break;
      case 'place': err = S.place(s, m.block, m.cls); break;
      case 'unplace': err = S.unplace(s, m.block); break;
      case 'move': err = S.move(s, m.inst, m.block); break;
      case 'aim': err = S.setTrap(s, m.inst, m.seg); break;
      case 'sign': err = S.setSign(s, m.inst, m.node, m.seg); break;
      case 'unsign': err = S.clearSign(s, m.node); break;
      case 'undo': err = S.undo(s) ? '' : 'Nothing to undo.'; break;
      case 'start': err = S.startRaid(s); if (!err) S.resume(s); break;
      case 'pick': { const o = s.phase === 'plan' && !s.decided ? s.offers.find(x => x.id === m.offer) : null; if (o && o.capstone && m.cap !== 1 && m.cap !== 2) err = 'A CAPSTONE offer: choose its effect with cap: 1 (' + o.capEffects[0] + ') or cap: 2 (' + o.capEffects[1] + ').'; else err = S.pick(s, m.offer, m.cap); } break;
      case 'shield': err = S.shieldInst(s, m.inst); break;
      case 'reroll': err = S.reroll(s); break;
      case 'skip': err = S.skip(s); break;
      case 'leave': err = S.leave(s); break;
      case 'hold': err = S.mustChoose(s) && m.wave !== 1 && m.wave !== 2 ? 'HOLD offers two waves: wave 1 (PLAIN, ' + S.prizeFor(s, s.squadNext, 1).key + ') or wave 2 (HARD, ' + S.prizeFor(s, s.squadNext, 2).key + ').' : S.hold(s, m.wave); break;
      case 'block': case 'bait': err = S.streetWork(s, m.type, m.street); break;
      case 'run': if (s.phase !== 'plan') err = 'Run is for a pause.'; else if (S.mustChoose(s)) err = 'LEAVE or HOLD first (the exit is open at the last ' + L.EXIT_LAST + ' pauses).'; else if (!s.decided) err = 'Pick one of the offers (or skip when none can be taken) before run.'; else S.resume(this.s); break;
      default: err = 'Unknown move type: ' + m.type + '. Legal types: ' + Object.keys(MOVE_HELP).join(', ') + '.';
    }
    const cur = this.s, events = cur.log.slice(this.seen).map(e => 't' + e.tick + ' ' + e.text); this.seen = cur.log.length;
    if (!err) this.moves.push(JSON.parse(JSON.stringify(m)));
    return { ok: !err, error: err, events, state: this.state() };
  }
  /** Run to the end with no further decisions (the default pick each pause; it leaves once the needed burn is met, holds the PLAIN wave until then), for a quick finish. Returns the result. */
  finish() { const s = this.s; if (s.phase === 'setup') { if (s.setupFams.length && !s.setupFam) S.chooseFamily(s, s.setupFams[0]); const e = S.startRaid(s); if (e) return { ok: false, error: e }; } let g = 0; while (s.phase !== 'done' && g++ < 100) { if (s.phase === 'plan' && !S.mustChoose(s) && !s.decided) { if (s.offers.length) S.pick(s, s.offers[0].id); else S.skip(s); } S.resume(s); } return s.result; }
  get done() { return this.s.phase === 'done'; }
  /** The move list so far (replay it with Game.replay for the same raid). */
  history() { return this.moves.slice(); }
  static replay(opts, moves) { const g = new Game(opts); for (const m of moves) { const r = g.apply(m); if (!r.ok) throw new Error('replay: ' + JSON.stringify(m) + ' -> ' + r.error); } return g; }
  static help() { return MOVE_HELP; }
}
module.exports = { Game, MOVE_HELP, sim: S };
