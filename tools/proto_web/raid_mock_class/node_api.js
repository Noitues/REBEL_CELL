// Node API for Mock P round 5: a clean way to play a raid with no browser, for critics and bots.
// new Game({layout, commander, seed}) -> g.legal() lists the legal moves, g.apply(move) takes one, g.state() reads everything the screen shows.
// Everything is deterministic: the same options and the same moves give the same raid. No DOM, no Math.random. See README "Playing from node".
'use strict';
const S = require('./class_sim.js');
const L = S.LEVERS;

const MOVE_HELP = {
  layout: '{type:"layout", name:"RIVER"|"GRID"|"PLAZA"}  (setup only; restarts the board, the deal stays)',
  commander: '{type:"commander", name:"LOCKDOWN"|"DECOY"|"OVERWATCH"|"SIEGE"}  (setup only)',
  place: '{type:"place", cls:"GUNNER"|"SAPPER"|"HACKER"|"FIXER", block:N}  (setup: put one unplaced installation of that class on a free rooftop)',
  unplace: '{type:"unplace", block:N}  (setup: take the installation off a rooftop)',
  move: '{type:"move", inst:"G1", block:N}  (setup and every pause: any number, free)',
  aim: '{type:"aim", inst:"S1", seg:"h2_3"}  (a SAPPER aims its barricade at one of the streets round its rooftop)',
  spoof: '{type:"spoof", inst:"H1", seg:"h2_3"|null}  (a HACKER aims its spoof at one of the streets round its rooftop: every unit that reaches that street\'s junction takes it; null clears the aim; no aim = no spoof)',
  undo: '{type:"undo"}  (takes back the last placement, move, aim, pick or reroll of this pause)',
  start: '{type:"start"}  (setup: needs every installation placed; the first squad appears and the first pause begins)',
  pick: '{type:"pick", offer:"O1"|...|"O4"}  (a pick is taken at each pause, before run; the four offers are one per class)',
  reroll: '{type:"reroll"}  (once per raid: four new offers)',
  skip: '{type:"skip"}  (only when no offer can be taken)',
  run: '{type:"run"}  (leave the pause and run until the next squad appears or the raid ends)'
};

class Game {
  /** opts: {seed (default 1), layout ("RIVER" default), commander (seeded default), levels ({GUNNER:2,...}), bonus ([] = no bonus rooftops), decks (operative decks), noPicks, noCombos}. */
  constructor(opts) {
    opts = Object.assign({ seed: 1 }, opts || {}); this.opts = opts; this.seed = opts.seed; this.decks = opts.decks;
    this.s = S.newRaid(this.seed, this.decks, { layout: opts.layout, commander: opts.commander, levels: opts.levels, bonus: opts.bonus, noPicks: opts.noPicks, noCombos: opts.noCombos });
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
    const lead = s.phase === 'plan' || s.phase === 'run' ? S.leadUnit(s) : null;
    const burn = { evidence: S.evPer(), progress: +S.burnProgress(s).toFixed(3), burned: S.scrubbed(s), ratePerTick: +S.burnRate(s).toFixed(4), clockPerTick: +(1 / S.scrubN()).toFixed(4), waveTicks: S.waveTicks(), lastWave: S.waveTicks()[S.nWaves() - 1], note: 'A stat: the burn rate now. No finish tick is predicted.' };
    const corpClock = lead ? { leadUnit: lead.uid, streetsToSite: lead.streets, note: 'the live unit with the fewest streets left to the site (a distance, not a time)' } : null;
    const walls = Object.keys(s.blocks).sort().map(sg => ({ street: sg, inst: s.blocks[sg].inst, hp: S.blockRem(s, sg), max: s.blocks[sg].max, hidden: !!s.blocks[sg].hidden, infects: !!s.blocks[sg].virus }));
    const stackOf = c => s.stack[S.CLASS_TYPE[c]].map(w => ({ family: w.fam, rarity: w.rar, strength: w.str, picks: w.n, card: w.card, blurb: S.FAMILIES[w.fam].blurb, stat: S.statText(w.fam, w.str) }));
    const upgrades = {}; S.OPR.forEach(c => { upgrades[c] = stackOf(c); });
    const installations = s.insts.map(i => ({ id: i, cls: s.cls[i], block: s.ops[i], bonus: s.ops[i] === null ? null : (s.bonus[s.ops[i]] || null), offline: !!s.off[i], zone: s.ops[i] === null ? [] : S.mine(s, i).slice(), walls: S.wallsOf(s, i), cooldowns: Object.assign({}, s.cd[i]), spoofAim: s.cls[i] === 'HACKER' ? (s.spoofAim[i] || null) : undefined }));
    const units = s.units.filter(u => !u.out).map(u => { const st = S.unitStatus(s, u), len = u.seg === null ? 0 : S.segLen(s, u.seg), inf = !u.atSite && !u.broke ? S.unhinderedInfo(s, u) : null; return { streetsToSite: inf ? inf.streets : null, isLead: !!lead && lead.uid === u.id, speed: u.sp, id: u.id, squad: u.squad, kind: u.type, corpType: S.TYPE_NAME[u.ct], weakTo: S.beaterClass(u.ct), resists: S.resistClass(u.ct), node: u.node, street: u.seg, toNode: u.to, progress: u.seg === null ? 0 : +u.prog.toFixed(2), streetLength: len, will: +u.will.toFixed(2), willMax: u.wmax, status: u.broke ? 'BROKE' : (st ? st.kind : null), statusTicks: st ? st.n : 0, atSite: !!u.atSite, broke: !!u.broke }; });
    const routes = S.squadRoutes(s).map(r => ({ squad: r.squad, from: r.from, kind: r.type, nodes: r.nodes.slice(), crossedOut: !!r.fake, finalPush: r.from === 'entry' && S.isFinalPush(r.squad - 1) }));
    const offers = s.phase === 'plan' ? s.offers.map(o => ({ id: o.id, family: o.fam, rarity: o.rar, strength: o.str, stat: S.statText(o.fam, o.str), statIfStacked: S.famCount(s, o.type, o.fam) < L.FAM_CAP ? S.statText(o.fam, S.stackAfter(s, o.type, o.fam, o.str)) : null, strengthIfStacked: S.stackAfter(s, o.type, o.fam, o.str), forClass: S.TYPE_CLASS[o.type], card: o.card, blurb: S.FAMILIES[o.fam].blurb, alreadyStacked: S.famCount(s, o.type, o.fam), takeable: S.famCount(s, o.type, o.fam) < L.FAM_CAP && !s.noPicks, burnFamily: S.BURN_FAMS.indexOf(o.fam) >= 0 })) : [];
    const p = S.curPause(s), cmd = { name: s.cmd, rule: S.CMD_INFO[s.cmd].rule, now: S.cmdNote(s), offlineClass: s.lock, offlineInstallations: Object.keys(s.off), overwatchSquare: s.ow ? { row: s.ow.r, col: s.ow.c, size: L.OW_SIZE } : null };
    if (s.cmd === 'LOCKDOWN' && p + 1 < S.nWaves()) cmd.nextOfflineClass = S.lockClassAt(s.spinSeed, p + 1);
    if (s.cmd === 'OVERWATCH' && p + 1 < S.nWaves()) { const o = S.owSpotAt(s.spinSeed, p + 1); cmd.nextOverwatchSquare = { row: o.r, col: o.c, size: L.OW_SIZE }; }
    const bonus = Object.keys(s.bonus).map(b => ({ block: +b, kind: s.bonus[b], blurb: S.BONUS_INFO[s.bonus[b]].blurb }));
    const br = S.briefing(s.seed).squads.map(q => ({ squad: q.squad, size: q.types.length, corpTypes: q.counts, beatenBy: Object.keys(q.counts).filter(k => q.counts[k] > 0).map(k => k + ': ' + S.beaterClass(k)) }));
    return {
      phase: s.phase, tick: s.tick, seed: s.seed, layout: s.layout, waves: S.nWaves(), squadsSpawned: s.squadNext, pause: s.phase === 'plan' ? p + 1 : null, deck: Object.keys(s.decks).reduce((o, k) => { o[k] = s.decks[k].length; return o; }, {}),
      burn, corpClock, commander: cmd, finalPush: { wave: S.nWaves(), entries: S.nWaves() > 1 ? S.entriesAt(s.seed, S.nWaves() - 1) : [] }, installations, benchLeft: S.OPR.reduce((o, c) => { o[c] = s.insts.filter(i => s.cls[i] === c && s.ops[i] === null).length; return o; }, {}), levels: Object.assign({}, s.levels),
      upgrades, combosLive: S.combosLive(s).map(c => ({ name: c.name, families: c.fams, streets: c.segs })), barricades: walls, units, routes, offers, picked: s.decided, rerollsLeft: S.rerollsLeft(s), bonusRooftops: bonus, briefing: br,
      corpWillLeft: +S.willMeter(s).toFixed(1), corpWillTotal: s.willMax, entriesNextSquad: s.phase === 'setup' ? S.entriesAt(s.seed, 0) : S.entriesAt(s.seed, s.squadNext), nextSquadIsFinalPush: S.isFinalPush(s.phase === 'setup' ? 0 : s.squadNext), unitKinds: Object.keys(S.UT).reduce((o, k) => { o[k] = S.UT[k].blurb; return o; }, {}),
      result: s.result ? Object.assign({}, s.result) : null, log: s.log.slice(-30).map(e => 't' + e.tick + ' ' + e.text)
    };
  }
  /** The legal moves now, grouped (one entry per kind and installation, with the lists of blocks / streets you may use). Apply one with apply({type, ...fields}). */
  legal() {
    const s = this.s, out = []; S.useLayout(s.layout); const free = []; for (let b = 0; b < S.NB; b++) if (S.validBlock(b) && !Object.keys(s.ops).some(i => s.ops[i] === b)) free.push(b);
    if (s.phase === 'done') return out;
    if (s.phase === 'setup') {
      S.LAYOUT_NAMES.filter(n => n !== s.layout).forEach(n => out.push({ type: 'layout', name: n })); S.COMMANDERS.filter(n => n !== s.cmd).forEach(n => out.push({ type: 'commander', name: n }));
      S.OPR.forEach(c => { if (s.insts.some(i => s.cls[i] === c && s.ops[i] === null) && free.length) out.push({ type: 'place', cls: c, blocks: free.slice() }); });
      const placedB = s.insts.filter(i => s.ops[i] !== null).map(i => s.ops[i]); if (placedB.length) out.push({ type: 'unplace', blocks: placedB });
    }
    s.insts.forEach(i => { if (s.ops[i] !== null) out.push({ type: 'move', inst: i, from: s.ops[i], blocks: free.slice() }); if (s.cls[i] === 'SAPPER' && s.ops[i] !== null && !S.wallsOf(s, i).some(sg => s.blocks[sg].dmg > 0)) { const segs = S.mine(s, i).filter(sg => !s.blocks[sg] || s.blocks[sg].inst === i); if (segs.length) out.push({ type: 'aim', inst: i, segs }); } });
    s.insts.forEach(i => { if (s.cls[i] === 'HACKER' && s.ops[i] !== null) out.push({ type: 'spoof', inst: i, segs: S.mine(s, i).slice(), current: s.spoofAim[i] || null }); });
    if (s.snaps.length) out.push({ type: 'undo' });
    if (s.phase === 'setup' && !s.insts.some(i => s.ops[i] === null)) out.push({ type: 'start' });
    if (s.phase === 'plan') {
      if (!s.decided) { s.offers.forEach(o => { if (!s.noPicks && S.famCount(s, o.type, o.fam) < L.FAM_CAP) out.push({ type: 'pick', offer: o.id, family: o.fam, rarity: o.rar, forClass: S.TYPE_CLASS[o.type] }); }); if (S.rerollsLeft(s) > 0) out.push({ type: 'reroll' }); if (s.noPicks || !S.autoPick(s)) out.push({ type: 'skip' }); }
      if (s.decided) out.push({ type: 'run' });
    }
    return out;
  }
  /** Take one move. Returns {ok, error, events (the new log lines), state}. An illegal move changes nothing. */
  apply(m) {
    const s = this.s; let err = ''; m = m || {};
    switch (m.type) {
      case 'layout': if (s.phase !== 'setup') err = 'The map is chosen at setup.'; else if (S.LAYOUT_NAMES.indexOf(m.name) < 0) err = 'No such layout.'; else { const cmd = s.cmd; this.opts = Object.assign({}, this.opts, { layout: m.name, commander: cmd }); this.s = S.newRaid(this.seed, this.decks, { layout: m.name, commander: cmd, levels: this.opts.levels, bonus: this.opts.bonus, noPicks: this.opts.noPicks, noCombos: this.opts.noCombos }); this.seen = this.s.log.length; } break;
      case 'commander': err = S.setCommander(s, m.name); break;
      case 'place': err = S.place(s, m.block, m.cls); break;
      case 'unplace': err = S.unplace(s, m.block); break;
      case 'move': err = S.move(s, m.inst, m.block); break;
      case 'aim': err = S.setWall(s, m.inst, m.seg); break;
      case 'spoof': err = S.setSpoof(s, m.inst, m.seg === undefined ? null : m.seg); break;
      case 'undo': err = S.undo(s) ? '' : 'Nothing to undo.'; break;
      case 'start': err = S.startRaid(s); break;
      case 'pick': err = S.pick(s, m.offer); break;
      case 'reroll': err = S.reroll(s); break;
      case 'skip': err = S.skip(s); break;
      case 'run': if (s.phase !== 'plan') err = 'Run is for a pause.'; else if (!s.decided) err = 'Pick one of the offers (or skip when none can be taken) before run.'; else S.resume(this.s); break;
      default: err = 'Unknown move type: ' + m.type + '. Legal types: ' + Object.keys(MOVE_HELP).join(', ') + '.';
    }
    const cur = this.s, events = cur.log.slice(this.seen).map(e => 't' + e.tick + ' ' + e.text); this.seen = cur.log.length;
    if (!err) this.moves.push(JSON.parse(JSON.stringify(m)));
    return { ok: !err, error: err, events, state: this.state() };
  }
  /** Run to the end with no further decisions (the default pick each pause), for a quick finish. Returns the result. */
  finish() { const s = this.s; if (s.phase === 'setup') { const e = S.startRaid(s); if (e) return { ok: false, error: e }; } while (s.phase !== 'done') S.resume(s); return s.result; }
  get done() { return this.s.phase === 'done'; }
  /** The move list so far (replay it with Game.replay for the same raid). */
  history() { return this.moves.slice(); }
  static replay(opts, moves) { const g = new Game(opts); for (const m of moves) { const r = g.apply(m); if (!r.ok) throw new Error('replay: ' + JSON.stringify(m) + ' -> ' + r.error); } return g; }
  static help() { return MOVE_HELP; }
}
module.exports = { Game, MOVE_HELP, sim: S };
