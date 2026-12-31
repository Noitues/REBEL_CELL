// The raid bots of the joined campaign: plain and careful from ../raid_mock_slowburn13/bal.js, on the rules of this folder. They see only what the page shows, and with no raid lines they make the very moves they make there (check.js, part speed).
// plain: places on the way they take, springs whatever catches 2 or more. careful: tries several plans (also some that hold one of each back), springs a trap when waiting would not make it buy more,
// places what it held when that buys most, burns a card when it pays, keeps the best play that lengthens their ways, stays behind when that makes the raid cost less. Both lay about a third of their traps each round.
'use strict';
const RULES = require('./raid_rules.js');
// What a raid comes to is asked again and again of the same raid. The answers are kept on it (c8) until something is done to it, by one of these; a copy starts with those of its raid.
const S = Object.create(RULES); ['block', 'trap', 'twin', 'wire', 'gate', 'rewire', 'undo', 'start', 'settle', 'drive', 'rearm', 'aim', 'retool', 'spring', 'fire', 'stay', 'sacrifice', 'step', 'advance', 'post', 'guard'].forEach(k => { S[k] = (s, ...a) => { s.c8 = null; const r = RULES[k](s, ...a); s.c8 = null; return r; }; });
const kept = s => s.c8 || (s.c8 = { eta: -1, arr: null, front: undefined }); S.arrivals = s => { const q = kept(s); return q.arr || (q.arr = RULES.arrivals(s)); };
S.front = s => { const q = kept(s); if (q.front === undefined) { const a = S.arrivals(s), at = u => a[u.id] === undefined ? BIG : a[u.id]; let b = null; for (const u of s.units) if (!u.out && !u.ram && u.from <= s.round && (!b || at(u) < at(b))) b = u; q.front = b ? b.id : -1; } return q.front < 0 ? undefined : s.units[q.front]; };
const Q = { quick: true }, L = S.LEVERS, BIG = 999, ROUNDS = 3, MOST = 90; // MOST: more evidence than any raid has
// what a bot counts: the steps until the site is reached, in the last raid the evidence that burns until the HQ is; soon: steps until the first unit is where it goes
const eta = s => { const q = kept(s); if (q.eta < 0) q.eta = S.lasts4(s); return q.eta; }, soon = s => s.goals ? Math.min(250, ...Object.values(S.arrivals(s))) : S.eta(s), placeNow = s => S.now8(s, Math.min(s.round, s.goals.length));
const share3 = s => s.goals ? S.KINDS.reduce((n, k) => n + S.kitIn(s, placeNow(s), k) - S.spare(s, k), 0) + Math.ceil(S.KINDS.reduce((n, k) => n + S.spare(s, k), 0) / (ROUNDS - s.round)) : Math.min(s.stock.traps, Math.ceil(s.stock.traps / (ROUNDS - s.round))); // the traps are for the whole raid: about a third each round
/** Roadblocks for a plan; those raid lines add go up after it, each where it helps most (gifts). */
const hands = s => S.blocksLeft(s) - s.gifts.filter(g => g.what === 'WALL').length - (s.phase === 'plan' && s.lines && s.lines.W_COUNTER && S.blocksLeft(s) > 1 ? 1 : 0) /* COUNTERWEIGHT: one kept to go up behind them */;
const rand = seed => { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = Math.imul(a ^ (a >>> 15), a | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
const street = (m, a, b) => m.adj[a].find(l => l.to === b).e;

// ---- planning ----
/** The part of a way where pieces may go and that lies in this round; where that is nearly nothing (the corp's ground), the first corners of the way where they may. */
function stretchOf(s, ns) { const m = S.mapOf(s); if (s.goals) return ns.filter(n => !S.noTrap(s, n) && !S.trapsAt(s, n).length && S.placeAt(s, n) === placeNow(s)); const end = s.round < m.lines.length ? m.lines[s.round] : 0, ok = ns.filter(n => !S.noTrap(s, n) && !S.trapsAt(s, n).length), l = ok.filter(n => m.rest[n] >= end - 1); return l.length > 3 ? l : ok.slice(0, 6); }
const leader = s => s.goals && s.phase === 'plan' && S.live(s).find(u => u.from === s.round && u.n < 0) || S.front(s);
/** Roadblocks one after the other, each where the first unit loses most; as good, where most units still share the way. */
function planBlocks(s, n, together) {
  const m = S.mapOf(s), sum = () => { const a = S.arrivals(s); let v = eta(s) * 1000; S.live(s).forEach(u => { v += a[u.id]; }); return v + (together ? together * 1000 * shared(s) : 0); };
  for (let k = 0; k < n && hands(s) > 0; k++) {
    const u = leader(s); if (!u) return; const r = S.route(s, u), list = []; r.forEach((x, i) => { const e = i ? street(m, r[i - 1], x) : -1; if (i && !S.canBlock(s, e) && list.length < 9) list.push(e); }); let b = -1, v = sum() + 200;
    for (const e of list) { if (S.block(s, e)) continue; const w = sum(); if (w > v) { v = w; b = e; } S.block(s, e); } if (b < 0) return; S.block(s, b);
  }
}
/** How many corners of this round everyone on the map passes. */
function shared(s) { const w = S.live(s).filter(u => u.n >= 0).map(u => S.route(s, u)); return w.length ? stretchOf(s, w[0]).filter(n => w.every(x => x.includes(n))).length : 0; }
const kindsLeft = s => [].concat(...S.KINDS.map(k => Array(s.goals ? S.kitIn(s, placeNow(s), k) : s.kit[k]).fill(k)));
/** Traps on the given corners, one kind after the other. */
function setTraps(s, at, kinds) { let i = 0; for (const n of at) { if (i >= kinds.length || s.stock.traps < 1) return; if (S.trapsAt(s, n).length) continue; if (!S.trap(s, n, kinds[i])) i++; else if (s.goals) { const j = kinds.findIndex((k, q) => q > i && S.canSet(s, n, k)); if (j > 0 && !S.trap(s, n, kinds[j])) { kinds = kinds.filter((_, q) => q !== j); } } } }
const evenly = (l, n) => Array.from({ length: Math.min(n, l.length) }, (_, i) => l[Math.floor((i + 0.5) * l.length / Math.min(n, l.length))]);
function shuffle(l, r) { const o = l.slice(); for (let i = o.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)), t = o[i]; o[i] = o[j]; o[j] = t; } return o; }
/** A random plan on and beside the way. */
function randomTraps(s, r, n) { const m = S.mapOf(s), u = leader(s); if (!u) return; const way = stretchOf(s, S.route(s, u)), near = new Set(way); way.forEach(x => m.adj[x].forEach(l => { if (r() < 0.25) near.add(l.to); })); setTraps(s, shuffle([...near], r).slice(0, n + 2), shuffle(kindsLeft(s), r).slice(0, n)); }
const wipe = s => { while (!S.undo(s)); };
/** The plain bot's plan: roadblocks spread over the way, traps spread over what is left. hold: keep one of each back. */
function lay(s) { const m = S.mapOf(s), n = hands(s); for (let i = 0; i < n; i++) { const w2 = S.route(s, leader(s)), es = w2.slice(1).map((x, j) => street(m, w2[j], x)).filter(e => !S.canBlock(s, e)); if (!es.length) break; const e = es[Math.floor((i + 0.5) * es.length / n)]; S.block(s, e); } setTraps(s, evenly(stretchOf(s, S.route(s, leader(s))), share3(s)), shuffle(kindsLeft(s), rand(s.seed + s.round))); }

// ---- springing ----
/** Steps bought by springing x. */
const gainOf = (s, x, e) => worth(tried(s, x)) - e;
const tried = (s, x) => { const c = S.copy(s); S.spring(c, x); return c; }, worth = s => { const e = eta(s); return s.load && !s.goals ? e + S.num(s, 'LOADING', 'n') * Math.min(e, s.load) : e; };
/** The FREIGHT YARD's best drop now: on the next streets of the first unit, or on a truck, bike or commander; with a roadblock taken away where that is needed. */
function yardOptions(s) {
  if (s.yard < 1 || s.phase !== 'run') return []; const u = leader(s), m = S.mapOf(s), es = new Set(); if (!u || u.n < 0) return []; const r = S.route(s, u).slice(0, 7); r.slice(1).forEach((n, i) => es.add(street(m, r[i], n))); S.onMap(s).forEach(q => { if (!S.SPECIAL.includes(q.kind) || q.back) return; const w = S.route(s, q); if (w.length > 1) es.add(street(m, w[0], w[1])); });
  return [...es].filter(e => S.inYard(s, e)).map(e => { const l = S.openers(s, e); return l.length ? { yard: e, off: l[0] } : { yard: e }; }).filter(x => !S.why(s, x));
}
/** What can be sprung now: traps, and the street features just ahead of the first unit. */
function options(s) {
  const o = [...new Set(s.traps.map(t => t.n))].map(n => ({ trap: n })), u = leader(s), m = S.mapOf(s); if (u && m.features.length) { const r = S.route(s, u).slice(0, 4), es = r.slice(1).map((n, i) => street(m, r[i], n)); m.features.forEach(f => { if (es.includes(f.edges[0]) && !S.spent(s, f)) o.push({ feature: f.i }); }); } return o.filter(x => !S.why(s, x)).concat(yardOptions(s));
}
/**
 * Places what was held back: the roadblock where it buys most, once that is 3 steps or the last good street is about to be passed; the trap just ahead of the biggest group.
 * One of each a round; more with LAST MINUTE.
 */
function late(s, tally) { const n = s.power.includes('MINUTE') ? 4 : 1; for (let i = 0; i < n; i++) { const was = s.placed.blocks.length + s.placed.traps.length; late1(s, tally); if (s.phase !== 'run' || s.placed.blocks.length + s.placed.traps.length === was) return; } }
function late1(s, tally) {
  if (s.phase !== 'run') return; const m = S.mapOf(s), u = leader(s); if (!u || u.n < 0) return; const last = s.round === ROUNDS - 1;
  if (S.handBlock(s) && WALLS.has(s.aims)) { lateAim(s, tally); if (s.phase !== 'run' || soon(s) > 4 && !!s.aims) return; }
  if (S.handBlock(s) && !u.back && !u.hold) { const r = S.route(s, u).slice(0, 9), e0 = eta(s); let b = null; for (let i = 1; i < r.length; i++) { const e = street(m, r[i - 1], r[i]); if (S.canBlock(s, e)) continue; const c = S.copy(s); c.ghost = true; S.block(c, e); const v = eta(c) - e0; if (!b || v > b.v) b = { e, v, i }; } if (b && (b.v >= (s.stock.blocks > 1 ? 2 : 3) || s.market > 0 && b.v > 0 && s.due[s.round] - s.t <= 4 || b.v > 0 && last && b.i <= 3)) { S.block(s, b.e); if (tally) tally('LATE BLOCK', b.v); } }
  if (s.phase === 'run' && S.handTrap(s) && (last || !s.live.trap)) { const r = S.route(s, u), on = S.onMap(s).filter(q => !q.back), i = r.findIndex((n, j) => j > 1 && !S.noTrap(s, n) && !S.trapsAt(s, n).length); if (i > 0 && i <= 4) { const n = r[i], near = on.filter(q => { const w = S.route(s, q).indexOf(n); return w >= 0 && w <= i + 2; }).length; if (near >= Math.min(3, on.length) || last && m.rest[u.n] <= 4) { const k = ['FOAM', 'ORDERS', 'JAM', 'FIRE', 'DARK'].find(q => s.kit[q] > 0); if (k && !S.trap(s, n, k) && tally) tally('LATE TRAP', 0); } } }
}
/** What a piece is to the table of combos: a kind of trap, BOX for a container, or BRIDGE. */
const pieceOf = (s, x) => x.trap !== undefined ? S.trapsAt(s, x.trap)[0].kind : x.feature !== undefined && S.mapOf(s).features[x.feature].type === 'BRIDGE' ? 'BRIDGE' : 'BOX';
// ---- combos ----
/** Combos that show only some steps after the piece that sets them off; those a late roadblock or a gate sets off or gets ready; those whose first piece may go at any time. */
const LATER = new Set(['BOOMERANG', 'HEADON', 'WRONGWAY', 'PINBALL', 'FLYTRAP', 'SIGNALS']), WALLS = new Set(['SPILL', 'SLAMMED', 'BOXED', 'MARKETDAY']), FREE = new Set(['PINBALL', 'CUTOFF', 'BOXED']);
/** Whether springing x now, or in the next steps if it is one that takes time, brings combo k about. */
function makes(s, x, k) { const c = S.copy(s); c.ghost = true; c.combo = []; S.spring(c, x); const h = () => c.combo.some(q => q.kind === k); if (h()) return true; if (LATER.has(k)) for (let i = 0; i < 4 && c.phase === 'run'; i++) { S.advance(c); if (h()) return true; } return false; }
/** Whether FALSE ORDERS sprung now get combo k ready: some steps later its second piece brings it about. */
function sets(s, x, k) { if (!['PINBALL', 'CUTOFF'].includes(k) || pieceOf(s, x) !== 'ORDERS') return false; const c = S.copy(s); c.ghost = true; S.spring(c, x); for (let i = 0; i < 6 && c.phase === 'run'; i++) { S.advance(c); if (options(c).concat(S.ready(c)).some(y => S.COMBO[k].on.includes(pieceOf(c, y)) && !S.why(c, y) && makes(c, y, k))) return true; } return false; }
const lures = (s, x) => !!s.aims && (makes(s, x, s.aims) || sets(s, x, s.aims));
const where1 = (s, x) => { const m = S.mapOf(s); return x.trap !== undefined ? x.trap : m.edges[x.feature !== undefined ? m.features[x.feature].edges[0] : x.yard].a; }, duos = new Map(S.COMBOS.map(k => [k, S.COMBO[k]]).filter(q => q[1].with.length));
/** Two pieces one after the other in the same step, for the combos of the table: {x: what brings the state about, y: what sets the combo off, now}. In look-aheads only for the one it aims for. */
function pairs(s, e) {
  if (s.ghost && !s.duo && !s.aims) return []; const o = [], can = options(s), all = can.concat(S.ready(s).filter(q => !can.some(x => x.trap === q.trap && x.feature === q.feature))), P = new Map(all.map(q => [q, pieceOf(s, q)])), m = S.mapOf(s);
  for (const x of can) for (const y of all) { if (x === y || m.hop(where1(s, x))[where1(s, y)] > 4) continue; const px = P.get(x), py = P.get(y), l = [...duos].filter(([k, C]) => k !== s.blind && (!s.aims || k === s.aims) && (C.on.includes(py) && C.with.includes(px) || k === 'FLYTRAP' && C.on.includes(px) && C.with.includes(py))); if (!l.length) continue; const c = tried(s, x); if (S.why(c, y)) continue; const d = S.copy(c); d.combo = []; S.spring(d, y); const hit = l.find(([k]) => d.combo.some(q => q.kind === k) || LATER.has(k) && s.aims === k && makes(c, y, k)); if (hit) o.push({ x, y, now: worth(d) - e + fan(s, hit[0]), combo: hit[0] }); }
  return o;
}
/** What a combo is worth beyond its steps to a bot that aims for it. */
const fan = (s, k) => s.aims === k ? 4 : 0;
/** Whether a bot that aims for a combo keeps piece x for it, unless they are nearly in. */
function saves(s, x) { const k = s.aims; if (!k || s.round === ROUNDS - 1 && soon(s) <= 3) return false; const C = S.COMBO[k], p = pieceOf(s, x); return (C.on.includes(p) || C.with.includes(p) && (!FREE.has(k) || p === 'ORDERS')) && !lures(s, x); }
/** The held roadblock for a combo it sets off or gets ready: on the street where that happens and buys most. */
function lateAim(s, tally) {
  const k = s.aims, m = S.mapOf(s), es = new Set(), e0 = eta(s); if (k === 'MARKETDAY' && !s.market) return; S.onMap(s).forEach(u => { const r = S.route(s, u).slice(0, 6); for (let i = 1; i < r.length; i++) { es.add(street(m, r[i - 1], r[i])); if (k === 'MARKETDAY') m.adj[r[i]].forEach(l => es.add(l.e)); } }); let b = null;
  for (const e of es) { if (S.canBlock(s, e)) continue; const c = S.copy(s); c.ghost = true; c.combo = []; S.block(c, e); const good = k === 'MARKETDAY' ? c.traps.some(t => ['JAM', 'FOAM'].includes(t.kind) && !c.cool && !S.why(c, { trap: t.n }) && makes(c, { trap: t.n }, k)) : c.combo.some(q => q.kind === k); if (!good) continue; const v = eta(c) - e0; if (!b || v > b.v) b = { e, v }; } if (b) { S.block(s, b.e); if (tally) tally('LATE BLOCK', b.v); }
}
/** Whether the pieces of combo k are there in this raid: in the kit, in the streets near their way, and who it needs in the column. */
function there(s, k) {
  const m = S.mapOf(s), C = S.COMBO[k], from = m.hop(m.lead[m.lead.length - 1]), close = n => from[n] + m.rest[n] <= m.way + 4, at = e => close(m.edges[e].a), near = f => f.edges.some(at), who = q => s.units.some(u => u.kind === q), has = p => S.KINDS.includes(p) ? s.kit[p] > 0 || s.traps.some(t => t.kind === p) : p === 'BOX' ? s.yard > 0 || m.features.some(f => f.type === 'OVERPASS' && near(f)) : p === 'BRIDGE' ? m.features.some(f => f.type === 'BRIDGE' && near(f)) : p === 'WALL' ? true : p === 'GATE' ? s.gates.some(g => g.es.some(at)) : p === 'STALL' ? !!s.sites.MARKET : p === 'GRID' ? [...m.jam.keys()].some(n => close(n)) : p === 'RUBBLE' ? [...m.slow.keys()].some(at) : p === 'ONEWAY' ? [...m.one.keys()].some(at) : p === 'DOOR' ? s.power.includes('DOOR') : false;
  return C.on.some(has) && (!C.with.length || C.with.some(has)) && (k !== 'CITY' || s.kit.DARK > 1) && (!['GOOD', 'HIJACK', 'TAILBACK', 'BACKFIRE', 'BARRICADE'].includes(k) || who('TRUCK')) && (!['MUTINY', 'SILENCE'].includes(k) || who('COMMANDER')) && (!['WIPEOUT', 'SPILL'].includes(k) || who('BIKE')) && (k !== 'BUSY' || who('SCOUT')) && (k !== 'CROSSED' || !!s.sites.RADIO) && (k !== 'LOADING' || !!s.sites.HARBOR);
}
/**
 * Springs a trap only when waiting up to four more steps would not make that same trap buy more; two for a combo when that buys more than one by itself and more than waiting.
 * Looks ahead only as far as the choice needs: the pair first, then single pieces from the best one down, each until waiting is known to be better.
 */
function hold(s, tally) {
  if (s.ghost) sidesOf(s);
  for (let g = 0; g < 6 && s.phase === 'run'; g++) {
    const e = worth(s), list = options(s).filter(x => !saves(s, x)).map(x => ({ x, now: gainOf(s, x, e) + (lures(s, x) ? fan(s, s.aims) : 0) })).filter(q => q.now > 0), two = pairs(s, e).filter(q => q.now > 1).sort((p, q) => q.now - p.now)[0]; if (!list.length && !two) return;
    // the next four steps if nothing is sprung, each worked out when it is asked for; null once the raid is over
    const next = [], at = k => { while (next.length <= k) { const was = next.length ? next[next.length - 1] : null; if (next.length && !was) { next.push(null); continue; } const c = S.copy(was ? was.c : s); if (!was) { c.ev = BIG; c.ghost = true; c.duo = !s.ghost; } S.step(c); next.push(c.phase !== 'run' ? null : { c, e: worth(c), yard: -1 }); } return next[k]; };
    if (two) { let ok = true; for (let k = 0; k < 4 && ok; k += 2) { const q = at(k); if (!q) break; if (pairs(q.c, q.e).some(p => p.now > two.now)) ok = false; } if (ok && two.now >= 0) { const one = q => { if (tally) tally(q, 0); S.spring(s, q); }; one(two.x); if (!S.why(s, two.y)) one(two.y); S.settle(s); continue; } }
    const waits = q => { for (let k = 0; k < 4; k++) { const n = at(k); if (!n) return false; if (q.x.yard !== undefined) { if (n.yard < 0) n.yard = Math.max(0, ...yardOptions(n.c).map(x => gainOf(n.c, x, n.e))); if (n.yard > q.now) return true; } else if (!S.why(n.c, q.x) && gainOf(n.c, q.x, n.e) + (k % 2 && lures(n.c, q.x) ? fan(s, s.aims) : 0) > q.now) return true; } return false; };
    const b = list.filter(q => !(two && (key(q.x) === key(two.x) || key(q.x) === key(two.y)))).sort((p, q) => q.now - p.now).find(q => !waits(q)); if (!b) return; if (tally) tally(b.x, b.now); S.spring(s, b.x); S.settle(s);
  }
}
const key = x => JSON.stringify(x);
/** Springs at once whatever buys time, most first. */
function greedy(s) { for (let g = 0; g < 6 && s.phase === 'run'; g++) { const e = worth(s), b = options(s).map(x => ({ x, v: worth(tried(s, x)) - e })).sort((p, q) => q.v - p.v)[0]; if (!b || b.v <= 0) return; S.spring(s, b.x); } }
/** Springs whatever catches n or more, and shuts what the first unit is about to walk into. */
const catches = n => (s, tally, o) => { for (const x of S.contact(s)) { if (s.phase !== 'run' || S.why(s, x)) continue; const now = x.trap === undefined ? BIG : S.catchAt(s, x.trap).length, shuts = x.trap !== undefined && S.trapsAt(s, x.trap).some(t => S.gateLike(s, t.kind)); if (now < n && !(shuts && now)) continue; if (x.yard !== undefined && x.off === undefined && S.why(s, x)) continue; if (tally) tally(x, worth(tried(s, x)) - worth(s)); const e = eta(s), q = S.fire(s, x); if (o && s.phase === 'run' && eta(s) !== e + q.bought) o.wrong++; } };
/** Plays on with a policy to the next round line (or the end) and says how long the raid would last then: steps from now. */
function rollout(s, policy, span) { const c = S.copy(s); c.combo = []; c.ev = BIG; c.ghost = true; if (c.phase === 'plan') S.start(c); const t0 = c.steps, r0 = c.round; let past = 0; for (let g = 0; g < 90 && c.phase === 'run'; g++) { if (c.round > r0 && ++past > (span || 3)) break; late(c); if (S.drives(c) > L.DRIVES || c.gates.length) crew(c, { fires: {} }); policy(c); S.step(c); } return (s.goals ? BIG - c.ev : c.steps - t0) + (c.phase === 'run' ? eta(c) : 0) + (s.aims && c.combo.some(q => q.kind === s.aims) ? 8 : 0); }

// ---- whole plans ----
const PLANS = {
  // roadblocks that keep one way for all, traps close together on it, sprung on the bunch
  recipe: (s, r) => { planBlocks(s, hands(s), 0.5); const u = leader(s), w = stretchOf(s, S.route(s, u)), i = Math.max(0, Math.floor(w.length * 0.55)); setTraps(s, w.slice(i).concat(w.slice(0, i).reverse()), shuffle(kindsLeft(s), r).slice(0, share3(s))); },
  spread: (s, r) => { planBlocks(s, hands(s), 0); const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, evenly(w, share3(s)), shuffle(kindsLeft(s), r)); },
  // traps beside and beyond the way, for the units that get sent round
  flank: (s, r) => { planBlocks(s, 1, 0); randomTraps(s, r, share3(s)); planBlocks(s, hands(s), 0); },
  // one roadblock and one trap are held back and go up while they walk
  reserve: (s, r) => { planBlocks(s, hands(s) - 1, 0); const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, evenly(w, Math.max(0, share3(s) - 1)), shuffle(kindsLeft(s), r)); },
  // the same, with the traps where the way is shared
  bait: (s, r) => { planBlocks(s, hands(s) - 1, 0.5); randomTraps(s, r, Math.max(0, share3(s) - 1)); },
  // the STEEL GATE opened for the first ones, to be shut behind them
  gate: (s, r) => { const g = s.gates.find(q => !q.open); if (g) S.gate(s, g.es[0]); planBlocks(s, hands(s), 0); const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, evenly(w, share3(s)), shuffle(kindsLeft(s), r)); },
  // the pieces of a combo next to each other where they come through; the rest spread
  combo: (s, r) => {
    const k = s.aims || S.COMBOS.filter(q => q !== s.blind && there(s, q))[Math.floor(r() * 30)], C = S.COMBO[k], m = S.mapOf(s), T0 = s.stock.traps - share3(s), late = WALLS.has(k) || k === 'BACKFIRE' || k === 'BARRICADE'; if (k === 'GATEJAM') { const g = s.gates.find(q => !q.open); if (g) S.gate(s, g.es[0]); } if (k) planBlocks(s, hands(s) - (WALLS.has(k) ? 1 : 0), late ? 0 : 0.5); else planBlocks(s, hands(s), 0);
    const way = S.route(s, leader(s)), w = stretchOf(s, way); if (!w.length) return; const has = q => s.kit[q] > 0, free = n => n !== undefined && !S.noTrap(s, n) && !S.trapsAt(s, n).length, put = (n, q) => free(n) && has(q) && !S.trap(s, n, q), kit = l => shuffle(l.filter(q => S.KINDS.includes(q) && has(q)), r);
    if (C) {
      const at = way.indexOf(w[Math.floor(r() * w.length)]), n = way[at], next = way[at + 1], prev = way[at - 1], on = kit(C.on)[0], by = kit(C.with).find(q => q !== on || s.kit[q] > 1), edges = way.slice(1).map((x, i) => street(m, way[i], x)), first = f => way.find((x, i) => i + 1 < way.length && free(x) && f(edges[i], i)), side = m.adj[n].map(l => l.to).filter(x => !way.includes(x) && free(x))[0];
      if (k === 'CRUSH') put(first(e => m.features.some(f => f.type === 'OVERPASS' && f.edges.includes(e))) || n, by); else if (k === 'BOOMERANG') { if (put(n, on)) put(prev, by); } else if (k === 'WRONGWAY') put(way.find((x, i) => i > 1 && free(x) && [way[i - 1], way[i - 2], x].some(y => m.adj[y].some(l => m.one.has(l.e)))) || n, on); else if (k === 'CUTOFF') put(way.find((x, i) => i && free(x) && [1, 2].some(d => m.features.some(f => f.type === 'BRIDGE' && f.edges.includes(edges[i - d])))) || n, by);
      else if (k === 'CROSSED') put(way.find(x => free(x) && m.zone[x] === S.DMZ), on); else if (k === 'MUD') put(way.find(x => free(x) && m.adj[x].some(l => m.slow.has(l.e))) || n, on); else if (k === 'SIGNALS') put(way.find(x => free(x) && m.hop(x).some((d, i) => d <= 2 && m.jam.has(i))) || n, on);
      else if (k === 'BACKFIRE' || k === 'BARRICADE') { const v = S.live(s).find(u => u.kind === 'TRUCK'), q = v ? S.route(s, v) : []; let done = false; for (let i = 1; i < q.length && !done; i++) if (s.blocks.includes(street(m, q[i - 1], q[i]))) done = put(q[i], on) || put(q[i - 1], on); if (!done) put(n, on); }
      else if (k === 'BUSY') { const l = shuffle(kindsLeft(s), r); if (put(n, l[0])) put(next, l.slice(1).find(has)); } else if (k === 'CITY') { put(n, on); put(way[at + 2 + Math.floor(r() * 3)], on); } else if (on) { put(n, on); if (by) put(r() < 0.7 || side === undefined ? next : side, by); }
    }
    if (s.stock.traps > T0) setTraps(s, evenly(stretchOf(s, S.route(s, leader(s))), s.stock.traps - T0), shuffle(kindsLeft(s), r).slice(0, s.stock.traps - T0));
  },
  // no detours now: every roadblock is kept, the traps do the work early
  early: (s, r) => { const w = stretchOf(s, S.route(s, leader(s))), n = share3(s); setTraps(s, w.slice(1, 1 + 2 * n).filter((_, i) => i % 2 === 0), shuffle(kindsLeft(s), r).slice(0, n)); }
};
const saved = s => ({ blocks: s.placed.blocks.slice(), traps: s.placed.traps.slice(), gates: s.gates.filter(q => q.open && !s.wasOpen.includes(q.es[0])).map(q => q.es[0]) }), again = (s, p) => { p.gates.forEach(e => S.gate(s, e)); p.blocks.forEach(e => S.block(s, e)); p.traps.forEach(t => S.trap(s, t.n, t.kind)); };
/** The best of some plans by playing this round out. Leaves it on the streets and returns {v, style}. */
function bestPlan(s, r, tries) {
  let best = null; const known = new Map() /* the same plan drawn twice is played out once */, deal = Math.floor(r() * 1e9); /* every plan has its own dice, so that an upgrade adds plans and changes none */ s.wasOpen = s.gates.filter(q => q.open).map(q => q.es[0]); for (const style of Object.keys(PLANS)) { if (style === 'gate' && !s.gates.some(q => !q.open && !S.noGate(s, q.es[0])) ) continue; for (let i = 0; i < (style === 'combo' && s.aims ? 6 * tries : tries); i++) { PLANS[style](s, rand(deal + 7919 * i + 104729 * Object.keys(PLANS).indexOf(style))); const plan = saved(s), id = JSON.stringify(plan); let v = known.get(id); if (v === undefined) { v = rollout(s, hold); known.set(id, v); } if (!best || v > best.v) best = { v, style, plan }; wipe(s); } } again(s, best.plan);
  // DOUBLE UP goes on the trap where it helps most
  for (const done = []; s.twin > 0 && done.length < s.placed.traps.length;) { let b = null; for (const q of s.placed.traps.slice()) { if (done.includes(q.n)) continue; S.twin(s, q.n); const v = rollout(s, hold); if (!b || v > b.v) b = { n: q.n, v }; S.undo(s); } S.twin(s, b.n); done.push(b.n); }
  // TRIPWIRES on the trap that does most by itself, early in the raid if it does enough
  if (s.wires && s.traps.length) { const v0 = rollout(s, hold, 8); let b = null; for (const q of s.traps.slice()) { if (q.cool || S.wire(s, q.n)) continue; const v = rollout(s, hold, 8); if (!b || v > b.v) b = { n: q.n, v }; S.undo(s); } if (b && b.v - v0 >= [3, 2, 0][s.round]) S.wire(s, b.n); } return { v: best.v, style: best.style };
}
// ---- a raid ----
/** The plain bot does what RUN tells it: a piece at its last chance is used, a roadblock moves once a round where that costs the first one 4 steps or more, and near the site a roadblock still in hand goes up on the next street that takes it. */
function heeds(s, tally) {
  if (s.moved < Math.min(1, S.drives(s))) { const b = bestDrive(s); if (b && b.v >= 4) S.drive(s, b.e, b.to); }
  for (const w of S.watch(s)) { if (s.phase !== 'run') return; if (!w.us || !w.less || S.why(s, w.x)) continue; const e = worth(s), b = worth(tried(s, w.x)) - e; tally(w.x, b); S.fire(s, w.x); }
  if (s.phase !== 'run' || !S.handBlock(s) || !S.nearSite(s).length) return; const m = S.mapOf(s), r = S.route(s, leader(s)); for (let i = 1; i < r.length; i++) { const e = street(m, r[i - 1], r[i]); if (!S.canBlock(s, e)) { S.block(s, e); return; } }
}
/** Whether somebody is locked at district d for this raid. */
const lockedPost = (s, d) => s.crew.some(q => s.locks[q.sign] === d);
/** The last raid: who goes where, as lists of [sign, district]: every order of the crew over the three places, a fourth at each post off the map or at the HQ. */
function rosters(s) {
  const open = s.places.filter(p => !lockedPost(s, p.d)) /* whoever is locked stays where they are */, must = open.filter(p => p.must).map(p => p.d), more = open.filter(p => !p.must).map(p => p.d).concat(must[must.length - 1]), signs = s.crew.filter(q => s.locks[q.sign] === undefined).map(q => q.sign), o = []; const go = (left, at) => { if (!left.length) { o.push(at); return; } if (at.length < must.length) { left.forEach(x => go(left.filter(y => y !== x), at.concat([[x, must[at.length]]]))); return; } more.filter(d => d === must[must.length - 1] || !at.some(q => q[1] === d)).forEach(d => go(left.slice(1), at.concat([[left[0], d]]))); };
  if (signs.length >= must.length) go(signs, []); else must.map((_, i) => i).forEach(skip => { const l = must.filter((_, i) => i !== skip).slice(-signs.length); const perm = (left, at) => { if (!left.length) { o.push(at); return; } left.forEach(x => perm(left.filter(y => y !== x), at.concat([[x, l[at.length]]]))); }; perm(signs, []); }); return o;
}
const send = (s, list) => list.forEach(([sign, d]) => { if (s.at[sign] !== d) S.post(s, d, sign); });
/** What a quick look says the last raid comes to with this roster: what burns. */
function guessLast(s, list) { const c = S.copy(s); c.ghost = true; send(c, list); play('plain', c, 1, Q); return c.ev; }
/** Every choice of posts still open: lists of districts, one for each free person. */
function postings(s) { const n = Math.min(S.unposted(s).length, S.openPlaces(s).length), l = S.openPlaces(s).map(p => p.d), o = []; const go = (i, k) => { if (k.length === n) { o.push(k); return; } for (let j = i; j < l.length; j++) go(j + 1, k.concat(l[j])); }; go(0, []); return o; }
/** What a raid line is worth to the bot where it works on the whole way, in evidence, as measured one by one (node bal_talents.js raids, README), rounded. */
const LINE = { RANGEFINDER: 2, W_LINES: 1.4, FORT: 1.3, PIERCE: 1.1, SWARMTAC: 1, QUICK: 0.8, SHRAPNEL: 0.7, W_FOREMAN: 0.6, AFTER: 0.6, TRANSF: 0.6, W_COUNTER: 0.5, CHAINB: 0.5, REFIT: 0.4, W_DEADSHOT: 0.3, NECRO: 0.3, SCOPE: 2.5, COMBO: 2, HEAD: 0.3, HOLSTER: 3.3 } /* J2.12; one that is not here was worth nothing the bot could make of it */;
/** The same for the small effects of minors, by kind. */
const SMALL = { JAM: 1.5, FOAM: 2, FIRE: 1.5, DARK: 2, TRUCK: 2, DMZ: 0.7 }, lineWorth = id => LINE[id] || SMALL[S.GROW.MINOR_RAID[id]] || 0;
/** How much of their usual way lies where lines of somebody at district d would work, 0 to 1. */
function covers(s, d) { const m = S.mapOf(s), r = s.way8 || (s.way8 = S.route(s, S.leadOf(m))), a = S.areaOf(s, d); return Math.min(1, r.filter(n => a[n]).length / 8); }
/** What somebody at district d adds: their raid lines on that ground, and the site there. */
const postWorth = (s, q, d) => (s.talents && s.talents[q.sign] || []).reduce((v, id) => v + lineWorth(id), 0) * covers(s, d) + 0.3 * (KIND[(s.places.find(p => p.d === d) || {}).kind] || 0);
/** The rest of the crew at the open places, whoever adds most first: with raid lines it matters who, and with many sites there are too many ways to try them all. */
function sendBest(s) { for (let g = 0; g < 12 && s.phase === 'crew'; g++) { const free = S.unposted(s), open = S.openPlaces(s); if (!free.length || !open.length) return; let b = null; free.forEach(q => open.forEach(p => { const v = postWorth(s, q, p.d); if (!b || v > b.v) b = { v, d: p.d, sign: q.sign }; })); if (S.post(s, b.d, b.sign)) return; } }
/** Whether posts are given that way: with raid lines, or with more sites than the first version had. */
const wide8 = s => !!s.talents || s.places.length > 7;
/** The pieces raid lines add, on their way where their owner is: they are nobody else's. A roadblock goes up where the raid then lasts longest, or is held back. */
function gifts(s) {
  for (const g of s.gifts.filter(x => x.what !== 'WALL')) { const u = leader(s); if (!u) return; const l = S.route(s, u).filter(n => S.inArea(s, g.who, n) && !S.noTrap(s, n) && !S.trapsAt(s, n).length); if (!l.length) continue; const kinds = g.what === 'ANY' ? ['ORDERS', 'FOAM', 'JAM', 'FIRE', 'DARK'] : [g.what], n = l[Math.floor(l.length / 2)]; for (const k of kinds) if (S.giftTrap(s, n, k) >= 0 && !S.trap(s, n, k)) break; }
  let few = null; // the best places of the first look: later roadblocks try only those, or a raid with many of them takes far too long
  for (let g = s.gifts.filter(x => x.what === 'WALL').length; g > 0; g--) { const m = S.mapOf(s), u = leader(s), r = u ? S.route(s, u) : [], v0 = rollout(s, hold), all = r.slice(1).map((n, i) => street(m, r[i], n)), seen = []; let b = null; for (const e of few ? few.filter(x => all.includes(x)) : all) { if (S.giftWall(s, e) < 0 || S.canBlock(s, e) || S.block(s, e)) continue; const v = rollout(s, hold) - v0; S.undo(s); seen.push({ e, v }); if (!b || v > b.v) b = { e, v }; } few = few || seen.sort((x, y) => y.v - x.v || x.e - y.e).slice(0, 5).map(x => x.e); if (!b || b.v < 1) return; S.block(s, b.e); }
}
const staff = (s, list) => list.forEach(d => S.post(s, d));
/** What a quick look says will be left: the raid played by the plain bot, with these posts, else the first that are open. */
function guess(s, who, list) { const c = S.copy(s); c.ghost = true; if (c.who !== who) S.guard(c, who); if (c.phase === 'crew') { if (wide8(c)) sendBest(c); else staff(c, list || postings(c)[0]); } c.phase = c.phase === 'crew' ? 'plan' : c.phase; play('plain', c, 1, Q); return c.ev; }
/** The street or corner a thing to spring belongs to, as RUN names it. */
const idOf = x => x.trap !== undefined ? 't' + x.trap : 'f' + x.feature;
/**
 * Plays one raid for a bot and returns its numbers. bot 'nothing' places nothing and springs nothing. opts: stay: 'never', 'always' or (default) only when the HQ is nearly gone.
 * first: the kinds of units that got in first; trucks: whether any came; blind: stops for something that cannot be clicked. used: {corner: times a trap was sprung there}.
 */
function play(bot, s, seed, opts) {
  const r = rand(seed * 977 + 5), a = opts || {}; if (a.endless) { s.ev = BIG * 10; s.start = s.ev; } const o = { real: true, stops: 0, idle: 0, blind: 0, wrong: 0, fires: {}, bought: {}, caught: {}, used: {}, pieces: 0, twice: 0, outside: 0, played: [0, 0, 0] }, careful = bot === 'careful', deaf = careful && !!a.quick /* it never acts on what RUN stops for, so in quick runs nobody asks */, kindOf = x => typeof x === 'string' ? x : x.yard !== undefined ? 'YARD' : x.trap !== undefined ? S.trapsAt(s, x.trap).map(t => t.kind).join('+') : S.mapOf(s).features[x.feature].type;
  const tally = (x, b) => { const k = kindOf(x); o.fires[k] = (o.fires[k] || 0) + 1; o.bought[k] = (o.bought[k] || 0) + b; if (x.trap !== undefined) { o.used[x.trap] = (o.used[x.trap] || 0) + 1; o.caught[k] = (o.caught[k] || 0) + S.catchAt(s, x.trap).length; } if (typeof x !== 'string') { o.pieces++; o.played[s.round]++; } };
  /** RUN's lines: each has something to click, and nothing that would work is missing. */
  const look = l => { l.forEach(w => { if (w.x && w.us && S.why(s, w.x) && !/^Choose/.test(S.why(s, w.x))) o.blind++; }); };
  for (let g = 0; g < 400 && s.phase !== 'done'; g++) {
    if (s.phase === 'crew' && s.goals) { const l = shuffle(rosters(s), r); if (careful && wide8(s)) { const w = l.map(k => ({ k, v: k.reduce((v, [sign, d]) => v + postWorth(s, s.crew.find(q => q.sign === sign), d), 0) })).sort((x, y) => y.v - x.v).map(q => q.k); l.splice(0, l.length, ...w.slice(0, 6), ...l.filter(k => !w.slice(0, 6).includes(k)).slice(0, 6)); } send(s, a.roster ? a.roster : !careful ? l[0] : l.slice(0, 12).map(k => ({ k, v: guessLast(s, k) })).sort((x, y) => x.v - y.v)[0].k); if (s.phase === 'crew') throw new Error('roster: ' + s.seed); continue; }
    if (s.phase === 'crew') { const can = s.crew.filter(q => s.locks[q.sign] === undefined); let who = s.who || can[seed % can.length].sign; /* the plain bot never uses these two skills; what they are worth is known by now */ if (!s.who && careful && can.length > 1) who = can.map(q => ({ k: q.sign, v: guess(s, q.sign) - ({ FIXER: 2, GUNNER: 0.5 }[q.kind] || 0) })).sort((x, y) => x.v - y.v)[0].k; if (!s.who) S.guard(s, who); if (s.phase !== 'crew') continue; if (careful && wide8(s)) { sendBest(s); if (s.phase === 'crew') throw new Error('posts: ' + s.seed); continue; }
      const l = postings(s); staff(s, a.posts ? a.posts : l.length < 2 ? l[0] : careful ? l.map(k => ({ k, v: guess(s, who, k) - k.reduce((v, d) => v + 0.3 * KIND[s.places.find(p => p.d === d).kind], 0) })).sort((x, y) => x.v - y.v)[0].k : l[Math.floor(r() * l.length)]); if (s.phase === 'crew') throw new Error('posts: ' + s.seed); continue; }
    if (s.phase === 'stay' && s.asks.length) { const v = a.stay === 'always' || a.stay !== 'never' && careful && pays4(s); o.places = (o.places || 0) + 1; if (v) o.behind = (o.behind || 0) + 1; S.stay(s, v); o.halted = true; continue; }
    if (s.phase === 'stay') { const c = S.choice(s), pays = c.leave.cost - c.stay.cost; o.asked = true; o.before = s.ev; S.stay(s, a.stay === 'never' || bot === 'nothing' ? false : a.stay === 'always' && s.goals ? true : pays > 0 && s.hq > c.stay.cost && (s.hq <= c.leave.cost || pays >= 15 && s.crew.length > 2)); continue; }
    if (s.phase === 'plan') { if (careful) { bestPlan(s, r, a.tries || 3); takeBack(s); } else if (bot === 'plain') { lay(s); s.placed.traps.slice(0, s.twin).forEach(q => S.twin(s, q.n)); if (s.wires && s.placed.traps.length) S.wire(s, s.placed.traps[0].n); } if (s.gifts.length) gifts(s); S.start(s); if (s.phase !== 'run') continue; if (deaf) continue; const n = S.news(s); S.tell(s, n); if (n.length) o.stops++; look(n); o.halted = n.length > 0; continue; }
    if (careful) {
      late(s, tally); tricks(s, o); if (s.phase !== 'run') continue; sidesOf(s); hold(s, tally); if (s.phase !== 'run') continue; crew(s, o); if (s.phase !== 'run') continue;
      if (!s.sacrificed && s.cards.length && s.round === ROUNDS - 1 && soon(s) <= 2 && s.ev > soon(s)) { const e = eta(s), q = s.cards.map(k => { const c = S.copy(s); if (S.sacrifice(c, k).err) return { k, v: -1 }; return { k, v: k === 'OVERCLOCK' ? Math.min(L.CARD_FAST, eta(c)) : k === 'REWIRE' ? (useRewire(c), rollout(c, hold) - rollout(s, hold)) : eta(c) - e }; }).sort((x, y) => y.v - x.v)[0]; if (q.v > 0) { S.sacrifice(s, q.k); if (q.k === 'REWIRE') useRewire(s); o.card = q.k; } }
    } else if (bot === 'plain' && o.halted) { catches(2)(s, tally, o); heeds(s, tally); }
    if (s.phase !== 'run') continue; if (!deaf) { const n = S.urgent(s); if (n.length) { S.tell(s, n); o.stops++; look(n); } } /* what you did changed what there is to see: RUN says so before the first step */
    if (s.aims && s.combo && s.combo.some(q => q.kind === s.aims)) s.aims = null; /* once a raid is what it aims for */
    const ev = S.step(s); if (deaf) continue; const lines = S.halt(s, ev); if (s.phase === 'run') look(lines); ev.forEach(e => { if (e.type === 'sprung') { o.wired = (o.wired || 0) + 1; o.used[e.n] = (o.used[e.n] || 0) + 1; o.pieces++; } }); o.halted = lines.length > 0; if (ev.some(e => e.type === 'line')) { o.stops++; o.lines = (o.lines || 0) + 1; } if (o.halted) { o.stops++; if (!a.quick) { const e = worth(s), c = lines.some(w => !w.us) || S.ready(s).some(x => !S.why(s, x) && worth(tried(s, x)) > e) || !!S.inHand(s); if (!c) o.idle++; } }
  }
  const burnt = Math.min(MOST, BIG * 10 - s.ev), /* endless: with nobody left it would burn for ever */ left = o.before === undefined ? s.ev : o.before, all = v => S.costOf(s, v) >= L.HQ; o.burnt = burnt; o.twice = Object.values(o.used).filter(n => n > 1).length; o.corners = Object.keys(o.used).length + o.pieces - Object.values(o.used).reduce((x, y) => x + y, 0); o.fatal = all(left) && all(Math.max(0, left - S.stayBurns(s)));
  { const m = S.mapOf(s); o.first = s.units.filter(u => S.arrived(m, u)).map(u => u.kind); o.trucks = s.units.some(u => u.kind === 'TRUCK'); }
  o.combos = {}; (s.combo || []).filter(q => S.isNamed(q.kind)).forEach(q => { o.combos[q.kind] = (o.combos[q.kind] || 0) + 1; });
  return Object.assign(o, { rounds: s.marks.slice(), steps: s.steps, moved: s.acts.filter(q => /ROADBLOCK moved|moved/i.test(q.name)).length, posts8: [s.places.length - (s.goals ? 1 : 0), s.crew.length], fell: s.goals ? s.goals.map(g => g.fell) : null, by: s.goals ? [0, 1, 2].map(i => s.units.filter(u => !u.out && u.n === S.mapOf(s).exit && u.from === i).length) : null, last: !!s.goals, outside: s.outside, who: s.who, skill: s.skill, hard: s.hard, start: s.start, inside: s.streets.way - s.streets.out, gates: s.streets.gates.length, way: s.streets.way, units: s.units.length, sites: s.sites, left4: s.left.length, behind: o.behind || 0, places: o.places || 0 }, s.result);
}
/** Whether staying at a place that has fallen makes the careful bot's end of the last raid cost less: both answers played on, the one at the HQ counted out where that one stays. */
function pays4(s) { const end = yes => { const c = S.copy(s); c.ghost = true; S.stay(c, yes); if (c.phase === 'done') return 0; return Math.max(0, c.ev - rollout(c, hold)); }, cost = v => S.costOf(s, v), a = cost(end(false)), b = cost(end(true)); return b < a && s.hq > b; }
/** REWIRE: the ready traps nobody is about to walk into go to where the first unit is heading. */
function useRewire(s) { for (let k = 0; k < L.REWIRE && s.phase === 'run'; k++) { const u = leader(s); if (!u) return; const r = S.route(s, u), t = s.traps.filter(q => !q.cool && !r.includes(q.n))[0], to = r.slice(2).find(n => !S.noTrap(s, n) && !S.trapsAt(s, n).length); if (!t || to === undefined || S.rewire(s, t.n, to)) return; } }
/** GHOST: FALSE ORDERS that could spring now are sent down the side street that costs them most. */
function sidesOf(s) { if (!s.lines || !(s.lines.W_GHOST || S.GROW.TALENT_REACH === 'own')) return; s.traps.slice().forEach(t => { if (S.sideOf(s, t) < 0 || S.why(s, { trap: t.n })) return; const e = eta(s), l = S.sides(s, t.n).map(to => { const c = S.copy(s); c.ghost = true; S.aim(c, t.n, to); return { to, v: eta(tried(c, { trap: t.n })) - e }; }).sort((a, b) => b.v - a.v || a.to - b.to); if (l.length > 1 && l[0].to !== S.sideOf(s, t)) S.aim(s, t.n, l[0].to); }); }
/** What talents let one do with traps while they walk (J2.12): turned into another kind, moved to the next corner, laid again from the hand; and roadblocks behind those who run back. */
function tricks(s, o) {
  if (!s.lines || s.phase !== 'run') return; const e = eta(s), v = (c, n) => S.why(c, { trap: n }) ? -1 : eta(tried(c, { trap: n })) - e, soon8 = (c, n) => { let b = -1; for (let i = 0; i < 6 && c.phase === 'run'; i++) { b = Math.max(b, v(c, n) + (S.why(c, { trap: n }) ? 0 : i)); S.advance(c); } return b; }, go = (list, least, name) => { const b = list.sort((p, q) => q.v - p.v)[0]; if (!b || b.v < least || b.act(s)) return; o.fires[name] = (o.fires[name] || 0) + 1; }, on = act => { const c = S.copy(s); c.ghost = true; return act(c) ? null : c; };
  const turn = S.turnAt(s); if (turn.length) go([].concat(...turn.map(n => { const c0 = S.copy(s); c0.ghost = true; const was = Math.max(0, soon8(c0, n)); return S.KINDS.map(k => { const act = z => S.retool(z, n, k), c = on(act); return { act, v: c ? soon8(c, n) - was : -1 }; }); })), s.round === ROUNDS - 1 ? 1 : 3, 'TURN');
  const u = leader(s), m = S.mapOf(s); if (!u || s.phase !== 'run') return; const near = S.route(s, u).slice(0, 7);
  const old = s.traps.filter(t => S.canRefit(s, t) && S.why(s, { trap: t.n })); if (old.length) go([].concat(...old.map(t => m.adj[t.n].filter(l => near.includes(l.to) || !near.includes(t.n)).map(l => { const act = z => S.rewire(z, t.n, l.to), c = on(act), was = S.copy(s); was.ghost = true; return { act, v: c ? soon8(c, l.to) - Math.max(0, soon8(was, t.n)) : -1 }; }))), 3, 'REFIT');
  if (S.canAgain(s) && s.crew.some(q => S.owns(s, q.sign, 'W_FOREMAN'))) { const l = []; S.sprungAt(s).forEach(n => { const act0 = z => S.rearm(z, n), c0 = on(act0), k = (s.fired.filter(t => t.n === n).slice(-1)[0] || {}).kind; if (!c0 || !k || c0.traps.some(t => t.n === n)) return; near.slice(1).forEach(to => { const act = z => S.rearm(z, n) || S.trap(z, to, k), c = on(act); if (!c) return; l.push({ act, v: soon8(c, to) }); }); }); go(l, s.round === ROUNDS - 1 ? 2 : 4, 'FOREMAN'); }
  if (s.lines.QUICK && s.kit.JAM > 0 && s.round === ROUNDS - 1 && s.live.trap) for (const n of near.slice(2, 6)) { if (s.kit.JAM < 1 || !S.noTrap(s, n, 'JAM') && !S.trapsAt(s, n).length && !S.tal(s, 'QUICK', { n, kind: 'JAM' })) break; S.trap(s, n, 'JAM'); }
  if (s.lines.EXEC && s.kit.JAM > 0) go(near.slice(0, 2).map(n => { const act = z => S.trap(z, n, 'JAM'), c = on(act); return { act, v: c ? v(c, n) : -1 }; }), 2, 'AT THEM'); if (s.lines.OVERRIDE && s.kit.DARK > 0) go(near.slice(0, 1).map(n => { const act = z => S.trap(z, n, 'DARK'), c = on(act); return { act, v: c ? v(c, n) : -1 }; }), 1, 'ON THEM');
  if (s.lines.W_COUNTER && s.stock.blocks > 0) { const l = new Set(); S.onMap(s).filter(q => q.back > 1).forEach(q => { let t = q.trail; for (let i = 0; t && t.p && i < q.back; i++, t = t.p) l.add(street(m, t.n, t.p.n)); }); go([...l].map(x => { const act = z => S.block(z, x), c = on(act); return { act, v: c ? eta(c) - e : -1 }; }), 3, 'BEHIND'); }
}
/** TRANSFUSION: ready traps nobody will pass any more are taken back and laid again on their way. */
function takeBack(s) { if (!s.lines || s.phase !== 'plan') return; const ways = new Set([].concat(...S.known(s).map(u => S.route(s, u)))), old = s.traps.filter(t => !t.cool && !t.wired && !s.placed.traps.some(q => q.n === t.n) && S.tal(s, 'TRANSF', t) && !S.reach(s, t).some(n => ways.has(n))); old.forEach(t => { if (S.trap(s, t.n, t.kind)) return; const w = stretchOf(s, S.route(s, leader(s))); if (w.length) S.trap(s, w[Math.floor(w.length / 2)], t.kind); }); }
/** The FIXER's trap, moved roadblocks and STEEL GATES, used when they buy something. */
function crew(s, o) {
  if (S.canAgain(s)) { const e = eta(s), l = S.sprungAt(s).map(n => { const c = S.copy(s); c.ghost = true; if (S.rearm(c, n)) return { n, v: -1 }; if (S.trapsAt(c, n).some(t => t.wired)) return { n, v: eta(c) - e }; return { n, v: S.why(c, { trap: n }) ? -1 : eta(tried(c, { trap: n })) - e }; }).sort((x, y) => y.v - x.v)[0]; if (l && l.v >= (s.round === ROUNDS - 1 ? 2 : 4) && !S.rearm(s, l.n)) o.fires.REPAIR = (o.fires.REPAIR || 0) + 1; }
  for (const g of s.gates) { if (s.phase !== 'run' || S.noGate(s, g.es[0])) continue; const e = eta(s), c = S.copy(s); c.ghost = true; c.combo = []; if (g.open) { if (S.gate(c, g.es[0]) || (s.aims === 'GATEJAM' && soon(s) > 6 ? !c.combo.length || gainAll(s, c) < 3 : gainAll(s, c) < 2)) continue; S.gate(s, g.es[0]); o.fires.GATE = (o.fires.GATE || 0) + 1; break; }
    // open it, and shut their way with a roadblock held back or moved, so that they turn round and come through it
    if (!S.handBlock(s) && s.moved >= S.drives(s)) continue; const u = leader(s); if (!u || u.n < 0) continue; const r = S.route(s, u).slice(0, 9), m = S.mapOf(s); S.gate(c, g.es[0]); let b = null; for (let i = 1; i < r.length; i++) { const to = street(m, r[i - 1], r[i]); [-1].concat(s.moved < S.drives(s) ? s.blocks.filter(x => !m.steel.has(x)) : []).forEach(x => { const d = S.copy(c); d.ghost = true; if (x < 0 ? S.handBlock(s) ? S.block(d, to) : true : S.drive(d, x, to)) return; const v = eta(d) - e; if (!b || v > b.v) b = { v, x, to }; }); }
    if (b && b.v >= 4) { S.gate(s, g.es[0]); if (s.phase === 'run') { if (b.x < 0) S.block(s, b.to); else S.drive(s, b.x, b.to); } o.fires.GATE = (o.fires.GATE || 0) + 1; break; } }
  // a roadblock swung like a door: the street behind them opens, the one ahead shuts; at once when that is 6 steps or more, else when waiting would not make it more
  for (let k = 0; k < 3 && s.phase === 'run' && s.moved < S.drives(s) && s.blocks.length; k++) {
    const b = bestDrive(s); if (!b || b.v < 2) break; if (b.v < 6 && o.real) { const c = S.copy(s); c.ghost = true; let more = 0; for (let i = 0; i < 2; i++) { S.step(c); if (c.phase !== 'run' || c.round !== s.round) break; const q = bestDrive(c); if (q) more = Math.max(more, q.v); } if (more > b.v) break; }
    if (S.drive(s, b.e, b.to)) break; o.fires.MOVE = (o.fires.MOVE || 0) + 1; if (o.bought) o.bought.MOVE = (o.bought.MOVE || 0) + b.v;
  }
}
/** What c buys against s: for the first unit, and a third of the mean over all of them. */
function gainAll(s, c) { const a = S.arrivals(s), b = S.arrivals(c), l = S.live(s); return eta(c) - eta(s) + l.reduce((v, u) => v + ((b[u.id] || 0) - (a[u.id] || 0)), 0) / Math.max(1, l.length) / 3; }
/** The move of a roadblock that buys most now: {e, to, v}, or null. */
function bestDrive(s) { const m = S.mapOf(s), u = leader(s); if (!u) return null; const r = S.route(s, u), e0 = eta(s); let b = null; for (let i = 1; i < Math.min(r.length, 10); i++) { const to = street(m, r[i - 1], r[i]); if (s.blocks.includes(to)) continue; for (const e of s.blocks.filter(x => !m.steel.has(x)).map(x => ({ x, d: S.apart(s, x, to) })).filter(q => q.d <= S.driveFar(s, q.x)).sort((p, q) => p.d - q.d || p.x - q.x).slice(0, 4).map(q => q.x)) { const c = S.copy(s); c.ghost = true; if (S.drive(c, e, to)) continue; const v = eta(c) - e0; if (!b || v > b.v) b = { e, to, v }; } } return b; }

// ---- four raids in a row ----
/** What an upgrade is worth to the bot, in evidence: at rank I, and what each rank adds (node bal.js upgrades). */
const VALUE = {}; Object.entries({ LIFT: [2.5, 0.8], TALK: [2.5, 0.8], GLUE: [2.5, 0.8], GAS: [1.8, 0.7], LIGHTS: [1.6, 0.6], ROADS: [2, 0.7], WIRES: [2.6, 0.7], BONFIRE: [2.6, 0.6], NIGHT: [2.5, 0.5], LOOSE: [2.2, 0.5], DOUBLE: [2, 0.4], STICKY: [1.8, 0.7], DOOR: [1.5, 0.5], PASS: [1.4, 0.6], MINUTE: [1.2, 0.6] }).forEach(([k, [v, more]]) => { VALUE[k] = [v, more, more]; }); S.POWERS.forEach(k => { VALUE[k] = VALUE[k] || [1.5, 0.5, 0.5]; }); /* a new upgrade: something in the middle until it is measured */
const wish = (c, k) => VALUE[k][Math.min(2, S.rankIn(c.power, k))], held = (c, k) => VALUE[k].slice(0, S.rankIn(c.power, k)).reduce((a, b) => a + b, 0);
/** With four in hand a new one replaces the one worth least, or is left. */
const swapFor = (c, k) => { if (!S.mustDrop(c, k)) return undefined; const worst = S.distinct(c.power).sort((a, b) => held(c, a) - held(c, b))[0]; return wish(c, k) > held(c, worst) ? worst : 'none'; };
/** What taking it adds to what you have. */
const adds = (c, k) => { const d = swapFor(c, k); return d === 'none' ? 0 : wish(c, k) - (d ? held(c, d) : 0); };
/** What each kind of site is worth in a raid (node bal.js worth), in evidence. */
const KIND = { FREIGHT: 4, HARBOR: 4, MARKET: 4, POWER: 4, GARAGE: 4, RADIO: 3 };
const kindWorth = (c, q) => c.held.filter(d => S.siteKind(c, d) === q.kind).length >= L.SITE_MOST ? 0 : KIND[q.kind];
/** What a player sees in a netrun: how long their way is and how much of it lies before the border, the blocks, the kind of site, the upgrade or the recruit, and the kind of raid it draws. */
const worthRun = (c, i, want) => { const q = c.runs[i], p = S.preview(c, i); if (want) return q.hard === (want === 'hard') ? 99 : 0; return p.streets.length - L.PER_CORP * q.base.out + 0.12 * q.size + 0.7 * kindWorth(c, q) + (q.recruit ? 3 : q.power ? 0.6 * adds(c, q.power) : 0) + (q.hard && c.raid < L.RAIDS - 1 ? -1.5 : 0); };
/** Steps on foot from corner n to corner to over the streets of base b with these works. */
const G = S.G, stepsWith = (b, lasting) => { const W = G.worksOf(lasting), shut = new Set(b.works.concat([...W.dead])), adj = G.CITY.adj.map(l => l.some(q => shut.has(q.e)) ? l.filter(q => !shut.has(q.e)) : l); return { d: G.stepsTo(adj, W, b.site, false), adj, W }; };
/**
 * The best work the careful bot can think of: what it adds to the ways of the raids that may follow, and half of what it adds to the ways to the other sites it holds, when it outlives the next raid.
 */
function bestWork(c) {
  const w = G.worldOf(c.seed), g = S.groundNow(c), bases = c.runs.length ? c.runs.map(q => q.base) : [c.base], far0 = c.held.filter(d => d !== c.next).concat(c.raid < L.RAIDS - 1 ? w.home : []).map(d => { const l = G.startsOf(w, c.held, c.open, d, c.lasting).filter(q => q.d >= L.WAY[0] && q.d <= L.WAY[1]).slice(0, 2); return l.length ? { site: w.districts[d].site, works: [], from: l.map(q => q.n) } : null; }).filter(q => q), all = bases.map(b => ({ site: b.site, works: b.works, from: [b.from].concat(b.joins), next: true })).concat(far0), was = all.map(b => stepsWith(b, c.lasting)), stays = q => S.goesWith(Object.assign({}, c, { lasting: [q] })).length === 0;
  const on = new Map(), met = new Map(); all.forEach((b, i) => b.from.forEach((n, j) => { const x = was[i]; let at = n; for (let k = 0; k < 60 && at !== b.site; k++) { const l = x.adj[at].find(q => !x.W.steel.has(q.e) && x.W.one.get(q.e) !== at && x.d[q.to] + 1 + (x.W.slow.has(q.e) ? L.RUBBLE : 0) === x.d[at]); if (!l) break; if (g.streets[l.e] === S.YOURS) { const o = on.get(l.e) || { v: 0, from: at }; o.v += (b.next ? 1 : 0.5) / (j + 1); on.set(l.e, o); } at = l.to; if (g.corners[at] === S.YOURS) met.set(at, (met.get(at) || []).concat({ b, j })); } }));
  const list = [...on.keys()].sort((x, y) => on.get(y).v - on.get(x).v || x - y).slice(0, 14), score = q => { const after = c.lasting.concat(S.whole(c, q, g)), lives = stays(q); let v = 0; all.forEach((b, i) => { const d = stepsWith(b, after).d, part = b.from.reduce((a, n, j) => a + Math.min(8, d[n] - was[i].d[n]) * (j ? 0.25 : 0.5), 0); v += b.next ? part / bases.length : lives ? 0.5 * part / Math.max(1, far0.length) : 0; }); return v; };
  let best = null; const add = (q, v) => { if ((!best || v > best.v) && !S.noWork(c, q, g)) best = { q, v }; };
  c.build.forEach(kind => {
    if (kind === 'GRID') { [...met.keys()].sort((x, y) => met.get(y).length - met.get(x).length || x - y).slice(0, 14).forEach(n => { const q = S.whole(c, { kind, n }, g), lives = stays(q); let v = 0; q.all.forEach(k => (met.get(k) || []).forEach(({ b, j }) => { v += L.GRID_SLOW * (j ? 0.25 : 0.5) * (b.next ? 1 / bases.length : lives ? 0.5 / Math.max(1, far0.length) : 0); })); add(q, v); }); return; }
    const ends = new Map(); if (kind === 'RUBBLE') { list.forEach(e => [G.CITY.edges[e].a, G.CITY.edges[e].b].forEach(n => ends.set(n, 1))); [...ends.keys()].sort((x, y) => x - y).forEach(n => { const q = { kind, n }; if (S.noWork(c, q, g)) return; add(q, score(q)); }); } else if (S.WORK[kind].on === 'street') list.forEach(e => { const q = kind === 'ONEWAY' ? { kind, e, from: on.get(e).from } : { kind, e }; if (S.noWork(c, q, g)) return; add(q, score(q)); });
  }); return best && best.q;
}
/** The best play of the raid where it would go first, for the plain bot. */
function anyWork(c) { const { own, ...q } = c.plays[0].at; return q; }
module.exports = { LINE, SMALL, lineWorth, postWorth, sendBest, gifts, rosters, send, postings, staff, guess, there, makes, play, bestWork, anyWork, swapFor, wish, held, adds, worthRun, PLANS, lay, late, stretchOf, planBlocks, setTraps, evenly, rollout, hold, greedy, catches, bestPlan, bestDrive, rand };
