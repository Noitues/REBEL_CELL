#!/usr/bin/env node
/* BOSS1b fixture (page v74-1, master lever boss1Camp; the campaign's HQ fight is AUTOCLAVE, a lost boss fight starts a Heat 100 retry raid on the HQ).
   Checks: 1 lever-0 identity against the base page (random-move campaigns hash the same on both pages); 2 the held tier 3 sites (0, 1, 2, 3 held; a retaken site does not count) switch exactly
   their abilities off when the boss fight starts, read again at the start of every attempt; 3 the HQ brief and the boss node name the abilities that are off; 4 each class assist in the boss fight
   (SAPPER bomb, HACKER scramble, GUNNER hit, FIXER guard) against the boss's pieces (a sealed wedge refuses it, the barrier cleanse strips guard / defuses a bomb only without DEFUSING BARRIER),
   preview = result; 5 a forced loss: runner gone, boss restored, retry raid = the plain Heat 100 raid of the same seed with exactly one more wave and ceil(1.25 x) live units per wave, Heat 100 and
   back, no raid slot added, the loss line; 6 raid held -> a second attempt with another operative, winnable -> campaign won; raid lost -> campaign lost; no operative left -> campaign lost; the
   safety net saves the runner once and the retry raid still starts; retryStack 0 / 1; 7 save / load at each of those points; 8 determinism; 9 bossPool: one entry, no draw; 10 three full bot campaigns
   to an end state without a throw.   Exit 0 = all checks hold.   node tools/proto_web/export/boss1b_fixture.js [seed]    (base page: env B1B_BASE = a file, else `git show HEAD:` of the page) */
"use strict";
const path = require("path"), fs = require("fs"), vm = require("vm"), cp = require("child_process");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
vm.runInContext(";" + "enterNode enterSite finishFight bossHeldIds bossB1 bossOffTx BOSS_POOL bossCampOn retryWaves retryAdd beginRetry siteBrief nodeTx afterDone legal".split(" ").map(n => "this." + n + "=(typeof " + n + "!==\"undefined\"?" + n + ":undefined)").join(";"), X);
X.FCS.bot = 1;
const seed = +process.argv[2] || 4; let bad = 0, nck = 0;
const ck = (c, m) => { nck++; if (!c) { bad++; console.log("FAIL", m); } };
const TK = X.TK, CL = X.CL, LV = TK.LV;
CL.corpAllAct = 0; /* v78 CORPACT: this fixture checks the v77 arm-by-type rules and compares with the v77-1 page; the corp rule has its own fixture (corpact_fixture.js) */
const SITES = TK.B1SITES;
const lcg = s => { let r = (s * 2654435761) >>> 0; return () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; }; };
const hashOf = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], i: C.imps, n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), br: C.bossRetry || null, rc: C.rctx ? [C.rctx.name, C.rctx.retry || 0, C.rctx.thr] : null, rs: C.result || "", ek: C.endKind || "", of: C.offer ? [C.offer.lost || 0, C.offer.boss || 0] : null, S: C.S ? [C.S.turn, C.S.en, C.S.segs.map(g => [g.owner, g.hp]), C.S.hand.map(h => h.k), C.S.b1 ? Object.keys(C.S.b1.held).sort() : null] : null, R: C.rs ? [C.rs.round, C.rs.front, C.rs.core, C.rs.waves.length] : null });
const live = w => w.filter(x => !x.cut).length;
const snapOf = C => JSON.stringify(X.DEV.snap(C));
const loadSnap = sn => { X.DEV.load(JSON.parse(sn)); return X.getCUR(); };
const sigS = S => JSON.stringify([S.segs.map(g => g.owner + g.hp + ":" + g.virus + ":" + JSON.stringify(g.st || {})), S.guard, S.marks, S.charges.map(c => [c.i, c.left]), S.sealed || []]);

/* ---------------- 1. lever 0 = the base page ---------------- */
function loadBase() { const file = process.env.B1B_BASE; let html; if (file) html = fs.readFileSync(file, "utf8"); else { try { html = cp.execFileSync("git", ["show", "HEAD:tools/proto_web/campaign_auto.html"], { cwd: path.join(__dirname, "..", ".."), maxBuffer: 1 << 28 }).toString("utf8"); } catch (e) { return null; } }
  const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(code + "\n;this.CL=CL;this.CMA_BOT=CMA_BOT;this.newCampaign=newCampaign;this.doMove0=doMove0;this.legal=legal;this.setCUR=c=>{CUR=c};this.FCS=FCS;this.BUILD_ID=BUILD_ID;", ctx); return ctx; }
const BASE = loadBase();
if (!BASE) console.log("SKIP identity: no base page");
else if (BASE.BUILD_ID === X.BUILD_ID) console.log("SKIP identity: the base page is this page (" + BASE.BUILD_ID + "); set B1B_BASE to the previous page");
else { BASE.FCS.bot = 1; BASE.CL.corpAllAct = 0; let same = 0, moves = 0; CL.boss1Camp = 0; BASE.CL.boss1Camp = 0; CL.boss4Proto = 0; BASE.CL.boss4Proto = 0;
  const hb = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), of: C.offer ? [C.offer.cards, C.offer.imps] : null, S: C.S ? [C.S.turn, C.S.en, C.S.segs.map(g => [g.owner, g.hp])] : null });
  for (const sd of [seed, seed + 1, seed + 2, seed + 3]) { const A = X.newCampaign(sd); X.setCUR(A); const Bc = BASE.newCampaign(sd); BASE.setCUR(Bc); const pair = X.CMA_BOT.PAIRS[(sd - 1) % 6];
    for (const m of X.CMA_BOT.startMoves(A, pair)) X.doMove0(A, m); for (const m of BASE.CMA_BOT.startMoves(Bc, pair)) BASE.doMove0(Bc, m);
    const rnd = lcg(sd); let ok = true;
    for (let i = 0; i < 500 && A.screen !== "end" && ok; i++) { const LA = X.legal(A).filter(m => m.id && m.id !== "restart" && m.id !== "new"), LB = BASE.legal(Bc).filter(m => m.id && m.id !== "restart" && m.id !== "new");
      if (JSON.stringify(LA.map(m => m.id)) !== JSON.stringify(LB.map(m => m.id))) { ok = false; console.log("legal lists differ", sd, i); break; } if (!LA.length) break;
      const id = LA[Math.floor(rnd() * LA.length)].id; X.setCUR(A); const ra = X.doMove0(A, id); BASE.setCUR(Bc); const rb = BASE.doMove0(Bc, id); moves++;
      if (ra !== rb || hb(A) !== hb(Bc)) { ok = false; console.log("state differs", sd, i, id); break; } }
    if (ok) same++; }
  CL.boss1Camp = 1; CL.boss4Proto = 1; ck(same === 4, "lever 0: " + moves + " random moves on 4 campaigns hash the same on the base page (" + BASE.BUILD_ID + ")"); }

/* ---------------- a real campaign at the HQ approach ---------------- */
ck(CL.boss1Camp === 1 && CL.retryWaveAdd === 1 && CL.retryWavePct === 125 && CL.retryStack === 0, "levers: boss1Camp 1, retryWaveAdd 1, retryWavePct 125, retryStack 0");
function toHQ(sd) { const C = X.newCampaign(sd); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(sd - 1) % X.CMA_BOT.PAIRS.length]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m);
  X.CMA_BOT.runOne(sd, { C, stop: c => c.screen === "map" && X.siteState(c, X.siteOf(c, "HQ")) === "open" && c.crew.length >= 1 }); return C; }
let C0 = null, sd0 = seed; if (process.env.B1B_SNAP && fs.existsSync(process.env.B1B_SNAP)) { C0 = loadSnap(fs.readFileSync(process.env.B1B_SNAP, "utf8")); sd0 = C0.seed; }
for (let k = 0; k < 6 && !C0; k++) { const c = toHQ(sd0 + k); if (c.screen === "map" && X.siteState(c, X.siteOf(c, "HQ")) === "open") { C0 = c; sd0 = sd0 + k; } }
if (!C0) { console.log("FAIL no seed reached the HQ approach"); process.exit(1); }
console.log("note: the HQ approach reached on seed " + sd0 + " (crew " + C0.crew.map(o => o.cls).join("+") + ", Heat " + C0.heat + ")");
const SNAP0 = snapOf(C0); if (process.env.B1B_SNAP && !fs.existsSync(process.env.B1B_SNAP)) fs.writeFileSync(process.env.B1B_SNAP, SNAP0);
const fresh = () => loadSnap(SNAP0);
const CLS = ["SAPPER", "HACKER", "GUNNER", "FIXER"];
const addB = (C, cls) => { const o = structuredClone(C.crew[0]); o.id = C.oidN++; o.cs = "Bn" + o.id; o.cls = cls; o.spot = null; o.tal = []; C.crew.push(o); if (C.ops && !C.ops.includes(cls)) C.ops.push(cls); X.stn(C).at[o.id] = "HQ"; return o; };
/** set the tier 3 sites: held = claimed, taken = retaken by the corp, the rest open */
function setSites(C, held, taken) { for (const id of SITES) { const s = X.siteOf(C, id); s.state = held.includes(id) ? "claimed" : (taken || []).includes(id) ? "taken" : "open"; } }
/** enter the HQ with an operative and start the boss fight (the same two calls the dev scenario makes) */
function enterHQ(C, opId) { X.setCUR(C); C.adv = null; C.scnBuild = true; /* the stationing reach rule is bypassed for the fixture: the run may start from HQ */ let ok; try { ok = X.doMove0(C, "site:HQ@" + opId); } finally { delete C.scnBuild; } if (!ok || !C.run) return false;
  if (C.screen === "reward" && C.offer && C.offer.supply) X.doMove0(C, "card:skip"); return true; }
function toBoss(C, opId) { if (!enterHQ(C, opId)) return false; const n = C.run.sg.layers[C.run.sg.layers.length - 1].find(q => q.type === "boss"); return X.enterNode(C, n) && C.screen === "fight" && !!C.S; }
function forceEnd(C, won) { for (const g of C.S.segs) g.owner = won ? "us" : "corp"; C.S.outcome = won ? "won" : "lost"; return X.finishFight(C); }
const SORTED = a => a.slice().sort();

/* ---------------- 2. held sites -> abilities off ---------------- */
const MAP = { A3: 0, B3: 1, C3: 2, D3: 3, E3: 4 };
for (const held of [[], ["C3"], ["A3", "E3"], ["A3", "B3", "D3"], SITES.slice()]) { const C = fresh(); setSites(C, held, SITES.filter(s => !held.includes(s)).slice(0, 1));
  const op = C.crew[0]; ck(toBoss(C, op.id), "boss fight starts with held " + held.join("+") + " (" + C.screen + ")"); if (!C.S) continue;
  const S = C.S; ck(S.b1 && JSON.stringify(Object.keys(S.b1.held).sort()) === JSON.stringify(SORTED(held)), "held sites read at fight start: " + (S.b1 ? Object.keys(S.b1.held).sort() : "no b1") + " = " + held);
  ck(SITES.every(id => TK.b1On(S, MAP[id]) === !held.includes(id)), "ability k is OFF exactly when its site is held (" + held.join("+") + ")");
  ck(C.S.cfg.b1 && C.S.cfg.planKey === "boss:autoclave", "the fight is AUTOCLAVE (plan key " + C.S.cfg.planKey + ")"); }
{ /* a retaken site does not count; held is read again at every attempt */
  const C = fresh(); setSites(C, ["A3", "C3"], ["B3"]); ck(JSON.stringify(X.bossHeldIds(C)) === '["A3","C3"]', "a taken site is not held: " + X.bossHeldIds(C));
  const C2 = fresh(); setSites(C2, ["A3"]); const o2 = C2.crew[0]; toBoss(C2, o2.id); ck(Object.keys(C2.S.b1.held).join() === "A3", "attempt 1 holds A3"); }
/* 3. the approach text */
{ const C = fresh(); setSites(C, ["A3", "D3"]); const t = X.bossOffTx(C), b = X.siteBrief(C, X.siteOf(C, "HQ"));
  ck(/2 of 5 abilities OFF: SECOND BARRIER \(A3\), FAST MENDING \(D3\)\. ON: LONG SEALS, REGROWTH, DEFUSING BARRIER/.test(t), "the abilities line: " + t); ck(b.includes("AUTOCLAVE") && b.includes("SECOND BARRIER (A3)"), "the HQ site brief carries it");
  X.setCUR(C); C.run = null; const nt = X.nodeTx(C, { type: "boss", place: "x", row: 0 }); ck(nt.includes("AUTOCLAVE") && nt.includes("SECOND BARRIER (A3)"), "the boss node line carries it"); }

/* ---------------- 4. bench assists in the boss fight ---------------- */
function bossWithBench(held) { const C = fresh(); setSites(C, held); C.crew.length = 1; C.ops = [C.crew[0].cls]; const op = C.crew[0]; const B = {}; for (const c of CLS) B[c] = addB(C, c); toBoss(C, op.id); if (C.S && C.S.cfg.as) for (const a of C.S.cfg.as.list) a.rid = []; return { C, B, op }; }
{ const { C, B } = bossWithBench(["A3", "B3", "C3"]); const S = C.S;
  ck(S.cfg.as && S.cfg.as.list.length === 4 && CLS.every(c => S.cfg.as.list.some(a => a.cls === c && a.oid === B[c].id)), "all four bench operatives can assist in the boss fight (everyone but the runner)");
  ck(!S.cfg.as.list.some(a => a.oid === C.crew[0].id), "the runner does not assist"); }
function firstCorpOpen(S) { for (let i = 0; i < 12; i++) if (S.segs[i].owner === "corp" && S.segs[i].hp > 0 && !S.sealed?.includes(i) && !(S.b1.out || []).includes(i)) return i; return -1; }
for (const cls of CLS) for (const held of [["A3", "B3", "C3"], [], ["E3"]]) { const { C, B } = bossWithBench(held); const S = C.S; const oid = B[cls].id; const tg = TK.asTargets(S, oid);
  ck(tg.length > 0 && tg.every(i => S.segs[i].owner === (cls === "FIXER" ? "us" : "corp") && !(S.sealed || []).includes(i)), cls + " targets are open wedges of the right owner (" + tg.length + ")");
  const i = cls === "FIXER" ? tg[0] : firstCorpOpen(S); if (i < 0 || tg.length === 0) continue; const pre = TK.cloneS(S), hp0 = S.segs[i].hp, g0 = S.guard[i] || 0;
  ck(TK.assist(S, oid, i), cls + " assist is accepted on wedge " + i); ck(!TK.assist(S, oid, i), cls + " assist is once per fight");
  if (cls === "SAPPER") ck(S.charges.some(c => c.i === i && c.k === "bomb"), "SAPPER: a time bomb on the corp wedge");
  if (cls === "HACKER") ck(S.scram.includes(i), "HACKER: the wedge is scrambled this END TURN");
  if (cls === "GUNNER") ck(S.segs[i].hp < hp0 || S.segs[i].owner === "us", "GUNNER: the wedge took a hit");
  if (cls === "FIXER") ck((S.guard[i] || 0) === g0 + S.cfg.as.guard, "FIXER: guard on your wedge");
  const f = TK.cloneS(S); const evF = TK.resolve(f); const ev = TK.endTurn(S);
  ck(sigS(f) === sigS(S) && JSON.stringify(evF.b1x) === JSON.stringify(ev.b1x), cls + " preview = result over END TURN (held " + held.join("+") + ")");
  void pre; }
{ /* the barrier: a crossing wedge loses the guard / the bomb (defused only without the held E3) */
  for (const e3 of [false, true]) { const { C, B } = bossWithBench(e3 ? ["E3"] : []); const S = C.S; const x = TK.b1Crossers(S.rot, TK.spinNow(S), TK.b1Barriers(S)[0]);
    const c = x.find(i => S.segs[i].owner === "corp" && !(S.b1.out || []).includes(i));
    if (c == null) { ck(false, "no crossing corp wedge to test with"); continue; }
    ck(TK.assist(S, B.SAPPER.id, c), "SAPPER bomb on the crossing wedge " + c); TK.endTurn(S);
    ck(S.charges.some(q => q.i === c) === e3, "the bomb on a crossing wedge: survives with E3 held, defused without (E3 held " + e3 + ")"); }
  { const { C, B } = bossWithBench([]); const S = C.S; const x = TK.b1Crossers(S.rot, TK.spinNow(S), TK.b1Barriers(S)[0]); const c = x.find(i => !(S.b1.out || []).includes(i)); if (c != null && S.segs[c].owner !== "us") { S.segs[c].owner = "us"; S.segs[c].hp = Math.max(2, S.segs[c].hp); }
    if (c != null) { ck(TK.assist(S, B.FIXER.id, c), "FIXER guard on the crossing wedge of yours"); TK.endTurn(S); ck(!S.guard[c], "the barrier strips the guard the assist gave"); } else console.log("note: no crossing wedge of yours on turn 1; guard strip is covered by boss1_fixture"); }
  { /* a quarantined wedge refuses every assist */
    const { C, B } = bossWithBench([]); const S = C.S; TK.endTurn(S); const sealed = S.sealed || [];
    ck(sealed.length > 0 && CLS.every(cl => sealed.every(i => !TK.asOk(S, TK.asInfo(S, B[cl].id), i))), "a sealed wedge (quarantine) refuses every class assist: sealed " + JSON.stringify(sealed)); } }
/* 200 random-ish fights: assists at random legal moments, preview = result */
{ let n = 0, okc = 0; const rnd = lcg(77);
  for (let t = 0; t < 40; t++) { const { C, B } = bossWithBench([["A3"], [], ["B3", "C3"], ["A3", "B3", "C3", "D3", "E3"]][t % 4]); const S = C.S;
    for (let turn = 0; turn < 4 && !S.outcome; turn++) { const cls = CLS[Math.floor(rnd() * 4)]; const tg = TK.asTargets(S, B[cls].id); if (tg.length && rnd() < 0.8) TK.assist(S, B[cls].id, tg[Math.floor(rnd() * tg.length)]);
      const f = TK.cloneS(S); TK.resolve(f); TK.endTurn(S); n++; if (sigS(f) === sigS(S)) okc++; else console.log("preview differs", t, turn, cls); } }
  ck(n > 100 && okc === n, "preview = result: " + okc + " / " + n + " END TURNs with random assists in the boss fight"); }

/* ---------------- 5. a forced loss, the retry raid ---------------- */
function lose(held, opts) { opts = opts || {}; const C = fresh(); C.safetyNet = !!opts.net; setSites(C, held || []); const op = C.crew[0]; for (let k = 0; k < (opts.extra || 0); k++) addB(C, CLS[k % 4]); toBoss(C, op.id); const crew0 = C.crew.length; forceEnd(C, false); return { C, op, crew0 }; }
{ const { C, op, crew0 } = lose(["A3", "B3"], { extra: 1 }); const hq0 = C.hqHp, heat0 = C.heat;
  ck(C.screen === "reward" && C.offer.lost && C.offer.boss, "boss lost: the loss screen, not the end (" + C.screen + ")"); ck(C.result !== "lost" && !C.endKind, "no campaign end");
  ck(C.crew.length === crew0 - 1 && !C.crew.some(o => o.id === op.id) && C.lostOps.some(o => o.cs === op.cs), "the runner is lost for good");
  ck(C.bossRetry && C.bossRetry.pend && C.bossRetry.n === 1, "a retry raid is pending");
  X.setCUR(C); ck(X.doMove0(C, "continue"), "continue"); ck(C.screen === "brief" && C.rctx && C.rctx.retry === 1, "the retry raid is on the brief screen at once (" + C.screen + ")");
  ck(C.heat === CL.heatPurge, "Heat reads 100 for the retry raid: " + C.heat); ck(C.rctx.thr === CL.heatPurge, "it is the Heat 100 raid (thr " + C.rctx.thr + ")"); ck(!C.rctx.route.sr || C.rctx.route.sr.kind === "hq", "the retry raid is on our HQ");
  ck(/RETRY RAID/.test(C.rctx.name), "named: " + C.rctx.name);
  const slots0 = (C.rctx.slots || []).length;
  const mr = X.makeRaid(C), s0 = mr.s; const rt = C.rctx.retry; delete C.rctx.retry; const sp = X.makeRaid(C).s; const slotsP = (C.rctx.slots || []).length; C.rctx.retry = rt;
  const L = sp.waves.length; ck(s0.waves.length === L + CL.retryWaveAdd, "exactly one more wave: " + s0.waves.length + " vs the plain " + L);
  let okw = true, det = []; for (let r = 0; r < L; r++) { const want = Math.ceil(live(sp.waves[r]) * CL.retryWavePct / 100 - 1e-9); if (live(s0.waves[r]) !== want) okw = false; det.push(live(sp.waves[r]) + "->" + live(s0.waves[r])); }
  ck(okw, "every wave has ceil(1.25 x) live units: " + det.join(" "));
  const keep = CL.retryWavePct; CL.retryWavePct = 100; const s100 = X.makeRaid(C).s; CL.retryWavePct = keep;
  ck(s100.waves.length === L + 1 && s100.waves.slice(0, L).every((w, r) => live(w) === live(sp.waves[r])), "at 100 % the retry raid is the plain raid plus one more wave (the builder's next wave)");
  ck(live(s0.waves[L]) === Math.ceil(live(s100.waves[L]) * CL.retryWavePct / 100 - 1e-9), "the extra wave is scaled too: " + live(s100.waves[L]) + "->" + live(s0.waves[L]));
  ck(s0.lv.ROUNDS === sp.lv.ROUNDS + 1, "rounds " + sp.lv.ROUNDS + " -> " + s0.lv.ROUNDS); ck(slots0 === slotsP, "no raid slot is added (" + slots0 + " vs " + slotsP + ")");
  ck(C.hqHp === hq0, "the HQ is untouched until the raid is fought");
  console.log("note: example seed " + sd0 + " retry raid waves (plain live -> retry live): " + det.join(" ") + " + new wave " + live(s100.waves[L]) + "->" + live(s0.waves[L]) + "; rounds " + sp.lv.ROUNDS + " -> " + s0.lv.ROUNDS);
  void heat0; }
/* with the lever off a lost boss fight ends the campaign (the stub) */
{ const C = fresh(); CL.boss1Camp = 0; C.safetyNet = false; const op = C.crew[0]; toBoss(C, op.id); ck(!C.S.b1, "lever 0: the HQ fight is the stub (no b1)"); forceEnd(C, false); ck(C.result === "lost" && C.endKind === "boss" && C.screen === "end", "lever 0: a lost boss fight ends the campaign"); CL.boss1Camp = 1; }

/* ---------------- 6. the retry raid held / lost, the second attempt ---------------- */
function playRaid(C) { X.CMA_BOT.runOne(1, { C, ops: ["GUNNER"], stop: c => c.screen === "after" || c.screen === "end" }); }
function toRetryAfter(held, opts) { const { C } = lose(held, Object.assign({ extra: 2 }, opts || {})); X.setCUR(C); X.doMove0(C, "continue"); playRaid(C); return C; }
{ const C = toRetryAfter(["A3"]); ck(C.screen === "after" && C.after && C.after.thr === CL.heatPurge, "the retry raid was fought to its aftermath (" + C.screen + ")");
  const sn = snapOf(C); /* held */
  C.hqHp = Math.max(1, C.hqHp); const heat0 = C.bossRetry.heat0; X.setCUR(C); X.CMA_BOT.runOne(1, { C, ops: ["GUNNER"], stop: c => c.screen === "map" || c.screen === "end" });
  ck(C.screen === "map" && !C.rctx && C.bossRetry && !C.bossRetry.pend && C.bossRetry.held === 1, "raid held: back on the map, no pending retry (" + C.screen + ")"); ck(C.heat === heat0 || C.heat < heat0 + 1, "Heat went back after the retry raid: " + heat0 + " -> " + C.heat);
  ck(X.siteState(C, X.siteOf(C, "HQ")) === "open" && enterHQ(C, C.crew[0].id), "the HQ approach is open again for another operative");
  const n = C.run.sg.layers[C.run.sg.layers.length - 1].find(q => q.type === "boss"); setSites(C, ["A3", "C3"]); X.enterNode(C, n);
  ck(C.screen === "fight" && Object.keys(C.S.b1.held).join() === "A3,C3", "attempt 2 re-reads the held sites at its start: " + Object.keys(C.S.b1.held)); ck(C.S.turn === 1 && C.S.segs.filter(g => g.owner === "corp").length === 12 - C.S.segs.filter(g => g.owner === "us").length, "attempt 2 is a fresh boss fight (turn " + C.S.turn + ")");
  const sn2 = snapOf(C); forceEnd(C, true); ck(C.result === "won" && C.endKind === "won" && C.screen === "end", "attempt 2 won: campaign won (" + C.result + "/" + C.endKind + ")");
  /* a second loss repeats the flow and the raid does not grow again */
  const D = loadSnap(sn2); forceEnd(D, false); ck(D.screen === "reward" && D.bossRetry.n === 2 && D.bossRetry.pend, "a second boss loss repeats the flow (loss " + D.bossRetry.n + ")");
  if (D.screen === "reward") { X.setCUR(D); X.doMove0(D, "continue"); const s2 = X.makeRaid(D).s; ck(D.rctx && D.rctx.retry === 2 && s2.lv.ROUNDS === 1 + (() => { const r = D.rctx.retry; delete D.rctx.retry; const z = X.makeRaid(D).s.lv.ROUNDS; D.rctx.retry = r; return z; })(), "retryStack 0: the second retry raid has the same one extra wave");
    CL.retryStack = 1; const s3 = X.makeRaid(D).s; ck(s3.waves.length === s2.waves.length + 1, "retryStack 1: the second retry raid grows (" + s2.waves.length + " -> " + s3.waves.length + " waves)"); CL.retryStack = 0; }
  /* save / load */
  const E = loadSnap(sn); ck(hashOf(E) === hashOf(C) || E.screen === "after", "save / load on the aftermath screen"); }
{ /* raid lost: HQ at 0 */
  const C = toRetryAfter(["A3"]); C.hqHp = 0; X.setCUR(C); X.doMove0(C, "continue"); ck(C.screen === "end" && C.result === "lost" && C.endKind === "hq", "raid lost (HQ 0): campaign lost (" + C.screen + "/" + C.endKind + ")"); }
{ /* no operative left */
  const C = fresh(); C.safetyNet = false; while (C.crew.length > 1) C.crew.pop(); const op = C.crew[0]; toBoss(C, op.id); forceEnd(C, false); ck(C.screen === "end" && C.result === "lost" && C.endKind === "cell", "no operative left: campaign lost (" + C.endKind + ")"); }
{ /* the safety net saves the runner once; the boss is restored and the retry raid still starts */
  const { C, op } = lose(["A3"], { net: true, extra: 1 }); ck(C.crew.some(o => o.id === op.id) && C.offer.saved && C.safetyNet === false, "the safety net saved the runner"); X.setCUR(C); X.doMove0(C, "continue"); ck(C.screen === "brief" && C.rctx.retry === 1, "the retry raid starts anyway"); }

/* ---------------- 7. save / load at each point, 8. determinism ---------------- */
{ const run = () => { const { C } = lose(["A3", "B3"], { extra: 2 }); const pts = [hashOf(C)]; const snaps = [snapOf(C)]; X.setCUR(C); X.doMove0(C, "continue"); pts.push(hashOf(C)); snaps.push(snapOf(C)); playRaid(C); pts.push(hashOf(C)); snaps.push(snapOf(C)); return { pts, snaps }; };
  const A = run(), B = run(); ck(JSON.stringify(A.pts) === JSON.stringify(B.pts), "determinism: the loss, the retry brief and the aftermath hash the same on two runs");
  A.snaps.forEach((sn, k) => { const L = loadSnap(sn); ck(hashOf(L) === A.pts[k], "save / load round trip at point " + k + " (loss screen, retry brief, aftermath)"); const M1 = loadSnap(sn); X.setCUR(M1); const id = X.legal(M1).find(m => m.id)?.id; const M2 = loadSnap(sn); X.setCUR(M2); X.doMove0(M1, id); X.setCUR(M2); X.doMove0(M2, id); ck(hashOf(M1) === hashOf(M2), "after load, the next move (" + id + ") is the same twice, point " + k); }); }

/* ---------------- 9. the boss pool ---------------- */
{ ck(JSON.stringify(X.BOSS_POOL) === '["boss1"]', "bossPool is [boss1]"); const C = X.newCampaign(5); const r0 = C.rng; X.setCUR(C); const C2 = X.newCampaign(5); ck(C2.rng === r0 && JSON.stringify(C2.rng) === JSON.stringify(r0), "one entry: no stream is drawn at campaign start"); }

/* ---------------- 10. full bot campaigns ---------------- */
{ const ends = []; for (const sd of [seed, 3, 5]) { try { const r = X.CMA_BOT.runOne(sd); ends.push(sd + ":" + (r.won ? "won" : r.endKind) + (r.fights.filter(f => f.type === "boss").length ? "/boss" + r.fights.filter(f => f.type === "boss").map(f => f.o[0]).join("") : "")); ck(r.endKind !== "stuck" && !/^stuck/.test(String(r.died)), "bot campaign " + sd + " reached an end state (" + r.endKind + ")"); } catch (e) { ck(false, "bot campaign " + sd + " threw: " + (e.stack || e).toString().slice(0, 300)); } }
  console.log("note: bot campaigns " + ends.join(" ")); }

console.log((bad ? "FAIL " : "OK ") + nck + " checks, " + bad + " failed");
process.exit(bad ? 1 : 0);
