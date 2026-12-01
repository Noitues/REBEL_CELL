/* Generator of ops/{weapons,mods,devices,emplacements,units,doctrines,chains,roles,talents,traits}.ops.json (S1x raid operations). The committed JSON is its byte-identical output: `node ops/gen_raid_ops.js <export dir>` (needs <dir>/data/code_only.json and levers.json). Edit this file, regenerate, then re-export. */
const fs = require("fs");
const OPS = process.argv[2] + "/ops/";
const A = (f, m, n, c) => Object.assign({ op: "r_act", field: f, mode: m, n }, c ? { if: c } : {});
const AU = (to, radius, f, m, n, c) => Object.assign({ op: "r_aura", to, radius, field: f, mode: m, n }, c ? { if: c } : {});
const RM = (rule, n, extra) => Object.assign({ op: "rule_mod", rule, n }, extra || {});
const LV = id => ({ lv: id });
const tag = t => ({ c: "r_tag", tag: t });
const has = f => ({ c: "r_has", field: f });
const W = "campaign_auto.html";
const lvl = (id, mul) => mul === undefined ? { lv: id } : { lv: id, mul };

/* ---------- weapons: page WPN L1800-1830, W19 / v19 L1832-1870; wCalc L2371-2446 */
const SIL = A("silent_mul", "set", 2, tag("SILENT"));
const WIDE = [A("splash_behind", "set", 1, has("splash")), A("splash_ahead", "set", 1, has("splash"))];
const weapons = {
  SMG: { engine: ["WPN.SMG L1803", "wCalc L2379 s3 hose", "wCalc L2411 s4 ricochet"], base: [], star3: [A("hose", "set", 1)], star4: [A("chain_any", "set", 1), A("chain_max", "set", LV("s4Chain"))] },
  RAIL: { engine: ["WPN.RAIL", "wCalc s3 chain L2403", "wCalc s4 railbreak L2412"], base: [], star3: [A("chain", "set", 1)], star4: [A("ap", "set", 1), A("chain", "set", 1), A("chain_max", "set", LV("s4Chain"))] },
  GL: { engine: ["WPN.GL", "wCalc splash L2381", "s3 wide L2403", "s4 cluster L2413"], base: [A("splash", "set", 1)], star3: WIDE, star4: [A("splash_radius", "set", 1, has("splash"))] },
  FLAMER: { engine: ["WPN.FLAMER", "wCalc splash L2381", "s4 napalm L2414"], base: [A("splash", "set", 1)], star3: [], star4: [A("slick", "max", LV("s4Slow"))] },
  NAIL: { engine: ["WPN.NAIL (wall row field)", "s4 pin L2416 / dmgOf L2493"], base: [], star3: [], star4: [A("vs_held_dmg", "add", LV("s4VsHeld"))] },
  CHARGE: { engine: ["WPN.CHARGE (wall, blast row fields)", "s4 megacharge L2417"], base: [], star3: [], star4: [A("blast_radius", "max", 2, has("blast"))] },
  BARRIER: { engine: ["WPN.BARRIER (wall row field)", "s3 spikes L2403", "s4 reflect L2418"], base: [], star3: [A("spikes", "max", LV("s3Spikes"), has("wall"))], star4: [A("reflect", "set", 1, has("wall"))] },
  JAMMER: { engine: ["WPN.JAMMER (jam row field)", "s3 reach2 L2380", "s4 static L2419"], base: [], star3: [A("rng", "add", 2)], star4: [A("jam_dmg", "add", LV("s4JamDmg"), has("jam"))] },
  DRONES: { engine: ["WPN.DRONES", "s4 hardened L2420"], base: [], star3: [], star4: [A("unpin", "set", 1)] },
  LANCE: { engine: ["WPN.LANCE ap row flag L2380", "s4 shred L2421"], base: [A("ap", "set", 1)], star3: [], star4: [A("shred", "max", LV("s4Shred"))] },
  PISTOL: { engine: ["WPN.PISTOL tag SILENT L2373", "s4 assassin L2422"], base: [SIL], star3: [], star4: [A("silent_mul", "add", 1, has("silent_mul"))] },
  BLADE: { engine: ["WPN.BLADE tag SILENT", "s3 chain L2403", "s4 lunge L2374"], base: [SIL], star3: [A("chain", "set", 1)], star4: [A("rng", "add", LV("s4Reach"))] },
  LONG: { engine: ["WPN.LONG big L2380", "s4 antimat L2423"], base: [A("big", "set", 1), SIL], star3: [], star4: [A("ap", "set", 1), A("band_pct", "max", 0)] },
  SHOTGUN: { engine: ["WPN.SHOTGUN", "s3 ap L2403", "s4 buckshot L2424"], base: [], star3: [A("ap", "set", 1)], star4: [A("splash", "set", 1)] },
  MARKS: { engine: ["WPN.MARKS tag SILENT", "s3 reach2 L2380", "s4 pierce L2425"], base: [SIL], star3: [A("rng", "add", 2)], star4: [A("pierce_line", "set", LV("s4Pierce"))] },
  COIL: { engine: ["WPN.COIL vsJam L2380", "s3 wired L2403", "s4 overload3 L2426 / dmgOf L2503"], base: [A("vs_jam_mul", "set", 2)], star3: [A("wired_hits", "set", 1)], star4: [A("vs_jam_mul", "set", 3)] },
  WIRE: { engine: ["WPN.WIRE (wall, spikes row fields)", "s4 crowd L2427"], base: [], star3: [], star4: [A("crowd", "set", 1, has("wall"))] },
  SLICK: { engine: ["WPN.SLICK (slick row field)", "wCalc splash L2381", "s3 wide L2403", "s4 sticky L2415"], base: [A("splash", "set", 1)], star3: WIDE, star4: [A("slick", "add", LV("s4Slow"))] },
  LANEG: { engine: ["WPN.LANEG shape row (n 1 = row, 2 = diamond) inShape L1989", "s4 rowbarrage L2375"], base: [A("shape", "set", 1)], star3: [], star4: [A("rng", "add", LV("s4RowReach"))] },
  PULSE: { engine: ["WPN.PULSE shape row, ap L2380", "s4 arc L2428"], base: [A("shape", "set", 1), A("ap", "set", 1)], star3: [], star4: [A("wired_hits", "set", 1)] },
  MORTAR: { engine: ["WPN.MORTAR shape diamond, splash", "s4 tubecluster L2413"], base: [A("shape", "set", 2), A("splash", "set", 1)], star3: [], star4: [A("splash_radius", "set", 1, has("splash"))] },
  CROSS: { engine: ["WPN.CROSS xb L2397 / dmgOf L2493", "s4 crosssplash L2429"], base: [A("cross_dmg", "set", LV("xBonus"))], star3: [], star4: [A("cross_splash", "set", 1)] },
  BULWARK: { engine: ["WPN.BULWARK (wall row field)", "s4 mend L2430"], base: [], star3: [], star4: [A("wall_mend", "max", LV("s4Mend"), has("wall"))] },
  FLAK: { engine: ["WPN.FLAK splash", "s4 bigflak L2431"], base: [A("splash", "set", 1)], star3: [], star4: WIDE },
  BOUNTYG: { engine: ["WPN.BOUNTYG tag SILENT, pay row field L2397", "s4 bounty2 L2432"], base: [SIL], star3: [], star4: [A("pay", "set", LV("s4Bounty"))] }
};

/* ---------- mods: page MODS L1850-1866; wCalc mod branch L2417-2431 */
const mods = {
  REACH: { engine: ["wCalc xr L2373 (REACH mod +1 reach)"], ops: [A("rng", "add", 1)] },
  SLOW: { engine: ["wCalc mod SLOW L2419 slick max mdSlow"], ops: [A("slick", "max", LV("mdSlow"))] },
  ANTIAIR: { engine: ["wCalc mod ANTIAIR L2420 skeet; dmgOf L2492 (+2 on B, D)"], ops: [A("skeet_dmg", "add", 2)] },
  ANTIARM: { engine: ["wCalc mod ANTIARM L2421 tank; dmgOf L2492 (+2 on H, R)"], ops: [A("tank_dmg", "add", 2)] },
  SHRED: { engine: ["wCalc mod SHRED L2422 shred max mdShred; hit L2508"], ops: [A("shred", "max", LV("mdShred"))] },
  CHOKE: { engine: ["wCalc mod CHOKE L2423 (+mdChoke within 1 of a crossing, nearX L2338)"], ops: [A("dmg", "add", LV("mdChoke"), { c: "r_near_x" })] },
  SPLASH: { engine: ["wCalc mod SPLASH L2424 (splash, +1 splash damage when already a splash)"], ops: [A("splash", "set", 1), A("splash_add", "add", 1, has("splash"))] },
  OPENER: { engine: ["wCalc mod OPENER L2425; dmgOf L2503 / L2533 (first shot x mdOpenMul)"], ops: [A("opener_mul", "set", LV("mdOpenMul"))] },
  SOLO: { engine: ["wCalc mod SOLO L2427 (+mdSolo while alone, aloneOp L2337)"], ops: [A("dmg", "add", LV("mdSolo"), { c: "r_alone" })] },
  BELT: { engine: ["wCalc mod BELT L2426 shots + mdBelt"], ops: [A("shots", "add", LV("mdBelt"))] },
  HOT: { engine: ["wCalc mod HOT L2428 dmg + mdHot"], ops: [A("dmg", "add", LV("mdHot"))] }
};

/* ---------- devices: page DEV L1778-1796; resolveRound L2465-2556; opCalc L2364-2369 */
const devices = {
  BARRICADE: { engine: ["DEV.BARRICADE; round setup L2472 wall; opCalc L2369 cover armor"], ops: [RM("r_dev_wall", LV("devBarHp")), RM("r_dev_cover_armor", LV("barArmor"))] },
  MINE: { engine: ["DEV.MINE; move L2550 mine"], ops: [RM("r_dev_mine", LV("devMineDmg"))] },
  TAR: { engine: ["DEV.TAR; move L2551 tar"], ops: [RM("r_dev_tar", LV("tarTurns"))] },
  SHOCK: { engine: ["DEV.SHOCK; move L2552 shock"], ops: [RM("r_dev_shock", LV("devShockDmg"))] },
  DECOY: { engine: ["DEV.DECOY; rangedPhase L2514-2515 decoy takes the shot"], ops: [RM("r_dev_decoy", LV("decoyTake"))] },
  BEACON: { engine: ["DEV.BEACON; dmgOf L2501 beacon damage; opCalc L2364 reach"], ops: [RM("r_dev_beacon", LV("devBeaconDmg")), AU("ops", LV("beaconReach"), "reach_bonus", "add", LV("beaconRng"))] },
  SENTRY: { engine: ["DEV.SENTRY; round setup L2479 sentry act"], ops: [RM("r_dev_sentry", LV("devSentryDmg"))] },
  MAST: { engine: ["DEV.MAST; opCalc L2365"], ops: [AU("ops", LV("mastReach"), "reach_bonus", "add", LV("mastRng"))] },
  DRONE: { engine: ["DEV.DRONE; round setup L2477 drone mend"], ops: [AU("walls", LV("droneReach"), "wall_mend", "add", LV("droneMend"))] },
  LURE: { engine: ["DEV.LURE; move L2553 lure"], ops: [RM("r_dev_lure", LV("lureTurns"))] },
  GATE: { engine: ["DEV.GATE; move L2554-2555 gate"], ops: [RM("r_dev_gate", 1)] }
};
const linkfx = {
  "FIXER+GUNNER": { engine: ["LINKFX L1799; wind: kill L2488 / opCalc L2367"], ops: [RM("r_link", 1, { tag: "wind" })] },
  "FIXER+HACKER": { engine: ["LINKFX L1799; opCalc L2369 armor"], ops: [RM("r_link", 1, { tag: "armor" })] },
  "FIXER+SAPPER": { engine: ["LINKFX L1799; dugBase L2368"], ops: [RM("r_link", 1, { tag: "dug" })] },
  "GUNNER+HACKER": { engine: ["LINKFX L1799; dmgOf L2501 focus"], ops: [RM("r_link", 1, { tag: "focus" })] },
  "GUNNER+SAPPER": { engine: ["LINKFX L1799; dmgOf L2501 first"], ops: [RM("r_link", 1, { tag: "first" })] },
  "HACKER+SAPPER": { engine: ["LINKFX L1799; opCalc L2367 reach"], ops: [RM("r_link", 1, { tag: "reach" })] }
};

/* ---------- units: page UNITS L1771-1780; resolveRound L2462-2556 */
const rangedUnit = (kind, eng) => ({ engine: [eng, "rangedPhase L2514-2520"], ops: [RM("r_unit_ranged", 1, { tag: kind })] });
const units = {
  T: { engine: ["UNITS.T L1772 (row fields only)"], ops: [] },
  B: { engine: ["UNITS.B L1773 (row fields only)"], ops: [] },
  H: { engine: ["UNITS.H L1774; dmgOf L2504 armor"], ops: [RM("r_unit_armor", 1)] },
  R: { engine: ["UNITS.R L1775; dmgOf L2504 armor"], ops: [RM("r_unit_armor", 2)] },
  D: { engine: ["UNITS.D L1776; move L2543"], ops: [RM("r_unit_air", 1)] },
  S: rangedUnit("snipe", "UNITS.S L1777"),
  W: { engine: ["UNITS.W L1778; move L2540"], ops: [RM("r_unit_wreck", LV("wreckDmg"))] },
  M: rangedUnit("mortar", "UNITS.M L1779"),
  F: { engine: ["UNITS.F L1780; round setup L2462-2464, move L2539; rangedPhase L2514-2520"], ops: [RM("r_unit_flank", LV("flankBack")), RM("r_unit_ranged", 1, { tag: "flank" })] },
  E: { engine: ["UNITS.E L1781; move L2543; rangedPhase L2514-2520"], ops: [RM("r_unit_air", 1), RM("r_unit_ranged", 1, { tag: "emp" })] },
  /* v65 (C5, new_1201): the four units of the template's empty cells */
  A: { engine: ["UNITS.A; hit: shAbs (shield pool before hp)"], ops: [RM("r_unit_shield", LV("shA"))] },
  Z: { engine: ["UNITS.Z; tick start: reveal; inR: hidden units are no target"], ops: [RM("r_unit_stealth", LV("stealthR"))], text_levers: ["stealthR"] },
  K: { engine: ["UNITS.K; move: every slowEvery-th step"], ops: [RM("r_unit_slow", LV("slowEvery"))], text_levers: ["slowEvery"] },
  N: { engine: ["UNITS.N; round setup: swarmPack bodies a wave entry"], ops: [RM("r_unit_swarm", LV("swarmPack"))], text_levers: ["swarmPack", "HPN"] }
};

/* ---------- doctrines: doctrineWave L2031 (letters: T trooper, B bike, H heavy, R riot, D drone, S sniper, W wrecker, M mortar, E emp) */
const WV = (from, to, every, at) => ({ op: "r_wave", from, to, every, at });
const doctrines = {
  STANDARD: { engine: ["doctrineWave L2031 (no rewrite)"], ops: [] },
  ARMORED: { engine: ["doctrineWave L2031 ARMORED: T at i%3==1 -> R, every B -> T"], ops: [WV("T", "R", 3, 1), WV("B", "T", 1, 0)] },
  SWARM: { engine: ["doctrineWave L2031 SWARM: T at i%2==1 -> D, every H -> BDD"], ops: [WV("T", "D", 2, 1), WV("H", "BDD", 1, 0)] },
  BLITZ: { engine: ["doctrineWave L2031 BLITZ: T at i%3==0 -> B, then one more B per wave"], ops: [WV("T", "B", 3, 0), { op: "r_wave_append", to: "B" }] },
  SIEGE: { engine: ["doctrineWave L2031 SIEGE: T at i%4==1 -> S, every B -> W"], ops: [WV("T", "S", 4, 1), WV("B", "W", 1, 0)] },
  SHELLING: { engine: ["doctrineWave L2031 SHELLING: T at i%3==2 -> M"], ops: [WV("T", "M", 3, 2)] },
  JAMMING: { engine: ["doctrineWave L2031 JAMMING: T at i%3==1 -> E, B at i%2==0 -> E"], ops: [WV("T", "E", 3, 1), WV("B", "E", 2, 0)] },
  FLANKING: { engine: ["round setup L2462-2464 (flankers per round are the unit F rule: flankN, flankTick), no wave rewrite"], ops: [RM("r_unit_flank", LV("flankN"))] }
};

/* ---------- chains: CHAINS L1883-1890; resolveRound / dmgOf */
const chains = {
  "BLOCK + MEND": { engine: ["CHAINS L1884; wall_press L2544, tick_end L2559"], ops: [RM("r_ch_block_mend", LV("chCounter"))] },
  "ECON + COMBO": { engine: ["CHAINS L1889; kill L2488"], ops: [RM("r_ch_econ_combo", LV("chEconPay"))] },
  "HELD + BOMBARD": { engine: ["CHAINS L1883; dmgOf L2498, L2503; mine L2550"], ops: [RM("r_ch_held_bombard", LV("chHeldMul"))] },
  "PIN + SNIPE": { engine: ["CHAINS L1885; dmgOf L2496-2497, kill L2485-2486"], ops: [RM("r_ch_pin_snipe", LV("chPin"))] },
  "REDIRECT + HELD": { engine: ["CHAINS L1887; dmgOf L2500, move L2555"], ops: [RM("r_ch_redirect_held", LV("chRedirSlow"))] },
  "SHRED + ANY": { engine: ["CHAINS L1886; dmgOf L2499, hit L2508"], ops: [RM("r_ch_shred_any", LV("chExposePct"))] },
  "SUPPORT + REACH": { engine: ["CHAINS L1888; wCalc L2444-2445, dmgOf L2494-2495"], ops: [RM("r_ch_support_reach", LV("chSupDmg"))] }
};

/* ---------- emplacements: ASSETS L2000, SLOTTX; round setup L2469-2479, L2592 */
const emplacements = {
  TURRET: { engine: ["ASSETS.TURRET; round setup L2478"], asset: [RM("r_asset_turret", LV("turretReach"))], slot: [RM("r_asset_turret", LV("turretReach"))] },
  RELAY: { engine: ["ASSETS.RELAY; round end L2592 freeRR"], asset: [RM("r_asset_reroll", 1)], slot: [RM("r_asset_reroll", 1)] },
  NODE: { engine: ["ASSETS.NODE"], asset: [RM("r_asset_peek", 1)], slot: [RM("r_asset_peek", 1)] },
  SPAWNER: { engine: ["ASSETS.SPAWNER"], asset: [RM("r_asset_strike", 1)], slot: [RM("r_asset_strike", 1)] },
  CACHE: { engine: ["ASSETS.CACHE"], asset: [RM("r_asset_credits", 2)], slot: [RM("r_asset_credits", 2)] },
  FIREWALL: { engine: ["ASSETS.FIREWALL; round setup L2472"], asset: [RM("r_asset_barricade", LV("FWHP"))], slot: [RM("r_asset_barricade", LV("dsBarHp"))] }
};

/* ---------- roles: ROLES L1870, crewRoles L1906 (labels used by chainsReady) */
const roleNote = "label only: the chain readiness test (crewRoles / chainsReady L1906-1915) reads these role names, the role itself has no effect";

/* ---------- talents / traits / synergies: TALENTS L1953, TRAITS L1925, SYN L1940; wCalc / opCalc */
const talents = {
  AP: [[A("ap", "set", 1)], "wCalc L2379 r.ap (o.tal AP)"],
  BANK: [[RM("r_interest_cap", LV("bankInt"))], "imaxOf L2451 (once per crew)"],
  CQB: [[A("near_dmg", "add", LV("cqbDmg"))], "wCalc cqb L2433; dmgOf L2493"],
  CROSS: [[RM("r_extra_trait", 1)], "rollOffer / pickTalent L2328"],
  DMG: [[A("dmg", "add", 1)], "wCalc tc(o,DMG) L2379"],
  EXEC: [[A("exec", "set", 2)], "wCalc exec; hit L2511"],
  FORT: [[AU("walls", 1, "wall_hp", "add", 3)], "round setup L2474 (fort within 1 of its spot)"],
  HAGGLE: [[RM("r_shop_discount", 1)], "haggle / modCostS L2341 (once per crew)"],
  HEAD: [[A("head_pay", "set", 2)], "wCalc head; kill L2488"],
  HOLSTER: [[A("slots", "add", 1)], "slots L2232"],
  MENDER: [[AU("walls", 2, "wall_mend", "max", 1)], "tick_end L2559 mend"],
  OVERRIDE: [[A("vs_jam_dmg", "add", LV("overrideDmg"))], "wCalc override; dmgOf L2492"],
  OVERSEER: [[AU("devices", LV("tinkReach"), "tinker", "set", 1)], "tink L2465 (counts once with TINKER)"],
  PACK: [[RM("r_keep_extra", 1)], "keptOf L2334"],
  PIERCE: [[A("pierce_behind", "set", 1)], "wCalc pierce; shot L2534"],
  QUICK: [[A("t1extra", "add", 1)], "wCalc t1extra L2379"],
  RANGEFINDER: [[A("band_pct", "max", 0)], "wCalc L2433 bandP max 0"],
  REACH: [[A("reach_bonus", "add", 1)], "opCalc rb L2361 tc(o,REACH)"],
  RESON: [[A("reson", "set", 1)], "wCalc reson; hit L2530"],
  SCOPE: [[A("far_dmg", "add", LV("longShotDmg"))], "wCalc scope; dmgOf L2492 (distance >= longShotMin)"],
  SHOT: [[A("shots", "add", 1)], "wCalc tc(o,SHOT) L2379"],
  SHRAPNEL: [[A("splash_add", "add", LV("shrapnelAdd"), has("splash")), A("blast", "add", LV("shrapnelAdd"), has("blast"))], "wCalc L2432, L2437"],
  SIGNAL: [[A("jam", "add", 1, has("jam")), A("rng", "add", 1, has("jam"))], "wCalc jam branch L2382"],
  STAR: [[A("star_add", "add", 1)], "wCalc st L2372 tc(o,STAR)"],
  STATIC: [[A("jam_dmg", "add", LV("staticDmg"), has("jam"))], "wCalc L2438"],
  SWARMTAC: [[A("shots", "add", { count: "r_auto_ops_near", radius: 2, cap: LV("swarmTacMax") }, tag("AUTO"))], "wCalc swarmtac L2434-2435"],
  TANK: [[A("tank_dmg", "add", 2)], "wCalc tank; dmgOf L2492"],
  SKEET: [[A("skeet_dmg", "add", 2)], "wCalc skeet; dmgOf L2492"],
  VETHANDS: [[A("dmg", "add", { count: "r_star_above_1", mul: LV("vetDmg") })], "wCalc L2436"],
  LEARN: [[RM("r_xp_mul", 2)], "round end XP L2576"],
  TRAINER: [[RM("r_xp_team", LV("trainerXp"))], "round end XP L2576"]
};
const traits = {
  BRAWLER: [[A("near_dmg", "add", 1)], "wCalc brawler; dmgOf L2492"],
  COOLHAND: [[A("cool", "set", 2)], "wCalc cool; shot L2526-2528, dmgOf L2502"],
  CROSSFIRE: [[A("dmg", "add", LV("crossfireDmg"), { c: "r_near_x" })], "wCalc L2437 nearX L2338"],
  DEMO: [[A("wall", "add", 3, has("wall")), A("blast", "add", 1, has("blast")), A("splash_add", "add", 1, has("splash"))], "wCalc demo L2382-2383"],
  GHOST: [[A("nogo_ok", "set", 1), A("sup_order_last", "set", 1)], "spotFree; rangedPhase L2516"],
  INVESTOR: [[RM("r_interest_cap", LV("investorInt"))], "imaxOf L2451 (each in the crew)"],
  LONER: [[A("dmg", "add", LV("lonerDmg"), { c: "r_alone" }), A("reach_bonus", "add", LV("lonerRng"), { c: "r_alone" })], "wCalc L2373, L2437; aloneOp L2337"],
  MASTER: [[A("star_add", "add", LV("masterStars"), { c: "r_solo_weapon" })], "wCalc st L2372"],
  OPPORTUNIST: [[A("vs_held_dmg", "add", LV("oppDmg"))], "wCalc opp L2438; dmgOf L2493"],
  OVERCLOCK: [[A("t1extra", "add", 1)], "wCalc t1extra L2379"],
  POINTMAN: [[A("pointman", "add", 2)], "wCalc pointman; dmgOf L2492"],
  SCAVENGER: [[A("kill_pay", "set", 1)], "kill L2488 (bounty 3 / scrap / scav 1, first match)"],
  SPOTTER: [[AU("ops_other", 1, "reach_bonus", "add", 1)], "opCalc rb L2362 (neighbors within 1)"],
  STEADY: [[A("reach_bonus", "add", 1)], "opCalc rb L2361"],
  STOIC: [[A("armor_sup", "add", LV("stoicArmor"))], "opCalc L2369 stoic"],
  TINKER: [[AU("devices", LV("tinkReach"), "tinker", "set", 1)], "tink L2465"],
  TWOGUN: [[A("slots", "add", 1)], "slots L2232"],
  WIRED: [[A("jam", "add", 1, has("jam")), A("wired_hits", "set", 1)], "wCalc jam L2382, wiredHits L2379 (non-jam weapons only)"]
};
const syn = {
  DEADEYE: [[A("chain", "set", 1), A("chain_max", "set", 3)], "wCalc chain; kill L2536"],
  KNOCKBACK: [[A("knock", "set", 2)], "wCalc knock; kill L2535"],
  DEMOLITION: [[A("splash_mul", "set", 2, has("splash")), A("splash_behind", "set", 1, has("splash")), A("blast", "mul", 2, has("blast")), A("blast_radius", "max", 2, has("blast"))], "wCalc L2381-2383, L2385"],
  "KILL BOX": [[A("wall", "mul", 2, has("wall")), A("spikes", "max", 2, has("wall"))], "wCalc wall L2382"],
  AKIMBO: [[A("akimbo", "set", 1)], "wCalc L2379 shots x2, dmg + akimboDmg"],
  UPLINK: [[AU("all_ops", 0, "reach_bonus", "add", 1)], "opCalc T.uplink L2363"],
  BLACKOUT: [[AU("all_ops", 0, "blackout", "set", 2)], "teamOf T.blackout"],
  "BULLET HOSE": [[A("hose", "set", 1)], "wCalc hose L2379"],
  PHANTOM: [[A("silent_mul", "set", 3, has("silent_mul")), A("nogo_ok", "set", 1)], "wCalc silentX L2373; spotFree"],
  BOUNTY: [[A("kill_pay", "set", 3)], "kill L2488"],
  BREACHER: [[A("breacher", "set", 2)], "wCalc breacher; dmgOf L2503"],
  MORTAR: [[A("rng", "add", 2), A("splash_behind", "set", 1, has("splash")), A("splash_ahead", "set", 1, has("splash"))], "wCalc L2380-2381"],
  VOLLEY: [[A("vol_shots", "add", 1), AU("ops_other", 1, "vol_shots", "add", 1, tag("AUTO"))], "wCalc vol L2379 (self, and a SPOTTER with an AUTO weapon beside)"],
  SCRAPPER: [[A("kill_pay", "set", LV("scrapPay"))], "kill L2488 scrap"]
};

const FIX = {
  talent: { CQB: { 1: "near radius: within 1 cell (dmgOf L2493)" }, OVERSEER: { 1: "TINKER reach 1 cell" }, VETHANDS: { 2: "example: star 3 weapon", 3: "example: star 3 / star 4", 4: "example: star 4 weapon" }, SCOPE: {} },
  trait: { TWOGUN: { 2: "holds 2 weapons: slots 1 + 1" }, TINKER: {}, LONER: {} },
  synergy: { BREACHER: { 1: "near radius: within 1 node (dmgOf L2492)" }, PHANTOM: { 2: "the base SILENT multiplier it replaces" }, BOUNTY: { 1: "the default kill pay it replaces" }, SCRAPPER: { 1: "the default kill pay it replaces" } },
  weapon: { BARRIER: { 3: "damage a Heavy smash takes back (reflect, units row smash 3)" }, PISTOL: { 3: "silent multiplier with the rider (2 + 1)", 4: "silent multiplier with PHANTOM and the rider (3 + 1)" }, CHARGE: { 1: "the default blast radius it replaces" }, GL: { 8: "cells in the square around the target cell" }, MORTAR: { 8: "cells in the square around the target cell" } },
  unit: { F: { 2: "round numbers of the flank entry (first raid round 2, later round 3; L2462-2464)", 3: "round numbers of the flank entry (L2462-2464)", 4: "cells before the Safehouse (flankBack)" } },
  doctrine: { ARMORED: { 2: "the Riot armor 2 (units row)" }, FLANKING: { 2: "from round 2 (L2462-2464)" } },
  chain: { "SUPPORT + REACH": { 2: "covers 2 paths (a condition of supChain, wCalc L2444)" } },
  emplacement: { CACHE: { 1: "round 1" } }
};
const KNOWN = {
  talent: { SCOPE: { 2: "page TALENTS text says +2; lever longShotDmg = 3 (dmgOf L2492). Q designer: page text stale", 4: "page TALENTS text says 4 or more nodes; lever longShotMin = 3. Q designer: page text stale" } },
  trait: { TINKER: { 2: "page TRAITS text says within 2 cells; lever tinkReach = 1 (OVERSEER text says 1). Q designer: page text stale" } }
};
KNOWN.weapon = { COIL: { 3: "page WPN text says reach 3; the row reach is 2 (no reach offset: LANEG / PULSE / MORTAR / CROSS texts match their rows). Q designer: page text stale" }, MARKS: { 4: "page WPN text says reach 4; the row reach is 2 (no reach offset). Q designer: page text stale" } };
const XL = { talent: { OVERSEER: ["devTinkMine", "devTinkShock", "devTinkTar", "devTinkSentry"], RESON: ["resonMax"] }, trait: { TINKER: ["devTinkMine", "devTinkShock", "devTinkTar", "devTinkSentry"], LONER: ["lonerR"] } };
const ex = (kind, id, e) => { const o = {}; if ((FIX[kind] || {})[id] && Object.keys(FIX[kind][id]).length) o.text_fixed = FIX[kind][id]; if ((KNOWN[kind] || {})[id]) o.text_known_stale = { base: KNOWN[kind][id] }; if ((XL[kind] || {})[id]) o.text_levers = XL[kind][id]; return Object.assign(e, o); };
/* ---------- write */
function codeSrc(code, k) { return code.functions[k] || ""; }
function textLevers(code, lever, key) {
  const s = codeSrc(code, key); const out = [];
  for (const m of s.matchAll(/\b(?:lv|l)\.([A-Za-z0-9_]+)/g)) if (m[1] in lever && !out.includes(m[1])) out.push(m[1]);
  return out.sort();
}
const code = JSON.parse(fs.readFileSync(process.argv[2] + "/data/code_only.json", "utf8"));
const lever = {}; for (const r of JSON.parse(fs.readFileSync(process.argv[2] + "/data/levers.json", "utf8")).levers) lever[r.id] = r.default;
const TL = (key) => { const l = textLevers(code, lever, key); return l.length ? { text_levers: l } : {}; };
const out = (f, o) => fs.writeFileSync(OPS + f, JSON.stringify(o, null, 1) + "\n");
const wr = {}; for (const k of Object.keys(weapons)) { const w = weapons[k]; wr[k] = ex("weapon", k, Object.assign({ engine: w.engine, base: w.base, star3: w.star3, star4: w.star4 }, TL("AM.WPN." + k + ".s4.tx"))); }
out("weapons.ops.json", { note: "Weapon ops (slice S1x). base = flags of the weapon the row's numeric fields do not carry; star3 / star4 = the riders, applied when the star is >= 3 / >= 4 (wCalc L2403 / L2411).", weapons: wr });
const mr = {}; for (const k of Object.keys(mods)) mr[k] = Object.assign({ engine: mods[k].engine, ops: mods[k].ops }, TL("AM.MODS." + k + ".tx"));
out("mods.ops.json", { note: "Weapon mod ops (slice S1x).", mods: mr });
const dr = {}; for (const k of Object.keys(devices)) dr[k] = Object.assign({ engine: devices[k].engine, ops: devices[k].ops }, TL("AM.DEV." + k + ".tx"));
out("devices.ops.json", { note: "Device ops (slice S1x): rule_mod rules switch the engine branch, r_aura carries reach / mend numbers.", devices: dr, link_effects: linkfx });
for (const k of Object.keys(units)) ex("unit", k, units[k]);
out("units.ops.json", { note: "Unit ops (slice S1x): engine rules by flag, never by unit id.", units });
for (const k of Object.keys(doctrines)) ex("doctrine", k, doctrines[k]);
out("doctrines.ops.json", { note: "Doctrine wave rewrites (doctrineWave L2031): rules apply per letter in list order, first match wins; r_wave_append after.", doctrines });
const cr = {}; for (const k of Object.keys(chains)) cr[k] = ex("chain", k, Object.assign({ engine: chains[k].engine, ops: chains[k].ops }, TL("AM.CHAINS." + k + ".tx")));
out("chains.ops.json", { note: "Synergy chain ops (slice S1x).", chains: cr });
for (const k of Object.keys(emplacements)) ex("emplacement", k, emplacements[k]);
out("emplacements.ops.json", { note: "Asset / slot kind ops (slice S1x).", emplacements });
const rr = {}; for (const k of ["BLOCK", "BOMBARD", "DAMAGE", "ECON", "MEND", "REDIRECT", "SHRED", "SLOW", "SNIPE", "SUPPORT"]) rr[k] = { engine: ["ROLES L1870, crewRoles L1906"], ops: [], note: roleNote };
out("roles.ops.json", { note: "Role rows carry no behavior (slice S1x).", roles: rr });
const pack = (T, kind) => { const o = {}; for (const k of Object.keys(T)) o[k] = ex(kind, k, { ops: T[k][0], engine: [T[k][1]] }); return o; };
const tal = pack(talents, "talent"); tal.COMBO = { ops: [{ op: "start_mod", field: "chain_energy", n: { lv: "chainTalent" }, per: "holder" }, A("vs_hurt_dmg", "add", LV("comboRaidDmg"))], engine: ["fightCfg0 L793 (chain_energy)", "dmgOf L2492 (combo, vs a unit already hit)"], text_slots: ["netrun", "raid"] };
out("talents.ops.json", { note: "Talents: fight / street (COMBO, its netrun half), raid acts, and the campaign economy rules (slice S1x).", talents: tal });
out("traits.ops.json", { note: "Operative traits and trait x tag synergies (slice S1x): a synergy applies when its trait holder wields a weapon of tag g.", traits: pack(traits, "trait"), synergies: pack(syn, "synergy") });
console.log("ok");
