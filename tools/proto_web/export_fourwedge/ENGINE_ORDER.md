# Four-wedge: the order of a fight, from the code (engine v16, later versions in sections E to L)

Written from the `FW` block of `tools/proto_web/four_wedge.html`. Function names in `code` are the engine's. Where this
text and the engine disagree, the engine is right and the goldens prove it. Slots are 0..11 clockwise; a wedge's
position is `pos = (slot + rot) mod 12`; the needles sit at positions 0, 4 and 8.

## A. Setup (`newFight(enemy, seed, family, deck, {mode, integ})`)
1. `rng = imul(seed, 2654435761) | 0`. Turn 1, rot 0, energy `CFG.energy`, enrage 0.
2. Twelve wedges from the enemy's layout. Yours have `CFG.pHp` health; the corp's the enemy's `hp` (a wall slot: double).
   Every status is 0, no block, no buffs.
3. Integrity mode `core`: your HEAL wedge becomes the core (max `CFG.integrity`, health = the integrity carried in; it
   cannot be healed and never changes sides).
4. Turn 1 boot: every corp wedge gets JAM 1, or JAM 2 under a needle (so nothing of yours loses health on turn 1).
5. Draw pile = the deck shuffled (`shuffle`, Fisher-Yates from the end, one `rnd` per swap). Cards are drawn from the
   END of the pile.
6. The corp's buffs for turn 1 go on (`corpBuffs`, step D5). Draw `CFG.hand` cards.

## B. Planning: playing a card (`canPlay`, `play`)
1. Cost: `costOf` (SURGE X = all your energy, at least 1; the first OVERCLOCK of a turn is free with BELT FEED).
2. Legal target: `data/targets.json`. The card leaves the hand, energy is paid.
3. By kind:
   - WALL MODE on a corp wedge: `sd = true` (acts as a DEFEND this turn), discard. Done.
   - FIELD MEDIC, TURRET MODE, SIGNAL MODE on a corp wedge (v18, v19): `sd = 2 / 3 / 4` (acts as a HEAL / ATTACK /
     STATUS this turn, for its own side), discard. Done.
   - FIELD MEDIC on your wedge (v18): the buff (or the SOLDER type change) as below, THEN one HEAL action now, see F.
   - buff: with SOLDER in play a mode card changes the wedge's type for good (no buff added). OVERDRAW takes
     `CFG.overdraw` health at once. Otherwise the card id is pushed on the wedge's buff list (SURGE: once per energy
     spent). Discard.
   - power: `pw[id] = 1` (HARDWIRE marks the wedge instead; LIFELINE also adds 1 integrity shield). A power is NOT
     discarded: it leaves the deck for the fight.
   - now: its effect happens at once (below), then every wedge of yours loses "just taken" (a wedge you take while
     planning acts in this SEND IT), the card is discarded unless it is an exhaust card, and the outcome is checked.
4. NOW effects: BATTERY +1 energy. BOOTSTRAP draw 2. FORTIFY +`CFG.fortify` block that also stays (`kb`). PAYLOAD: every
   corp wedge with VIRUS loses that much health (the count stays). DETONATE: each of your wedges holding DELAY acts once
   now (a jammed one spends 1 JAM instead). FIRE NOW: the wedge acts once now WITHOUT its buffs (a jammed one spends 1
   JAM). FIRESTORM: every corp wedge loses 1 block, or 1 health if it has none. SPIKE: `CFG.spike` damage, block first.
   SCRAMBLE: the target's JAM is added to its nearest corp neighbor on each side (not an immune one). PAINT: MARK +2.
   BLACKOUT: JAM +1. HAYWIRE: HAYWIRE +1 (+2 under a needle). PUPPET: the haywire wedge acts once now. TRIAGE: heal
   `CFG.triage`. EXECUTE: the wedge goes to 0 and is taken. NUDGE: rot +1 or -1 so the wedge is under a needle. ANCHOR:
   the wheel does not turn this turn. OVERDRIVE: +2 energy, exhausted.
   A wedge taken by a NOW card is queued nowhere: the BREACH queue is cleared after every NOW card.

## C. SEND IT (`resolve`)
The forecast (`preview`) runs this same function on a copy: preview = result.
1. Build the order ONCE: all twelve wedges sorted by their OWN type (not the type they act as): HEAL, DEFEND, STATUS,
   ATTACK; ties by position clockwise from the top needle. Clear the late list. Fix PREDATOR's target (the wedge of
   yours with the most buffs).
2. **Your side, then the corp's side.** At the start of a side, each of its wedges: block = kept block (`kb`), except
   yours keep all block with BULWARK; `kb = 0`; immunities and guard flags (reflect, counter, mirror, drain) clear.
3. Walk the order; each wedge of the acting side acts (`activate`) unless it was just taken or already acted:
   1. Its numbers (`info`) are read ONCE, before its first action: type it acts as, times, value, reach, statuses.
      Targets are looked up again for each action.
   2. TIME BOMB: the buff becomes ARMED, the wedge sits out (next turn its value is doubled). Stop.
   3. `times = 1 + OVERCLOCKs + needle (1; FOCUS: 2 for yours; LOCK-ON counts as a needle) + SALVO (1 per other buff)`.
      For each: if JAM > 0, JAM -1 and the action is skipped; else one action (`doAct`, step C4).
   4. Extra actions, at most `CFG.followMax` in all: FOLLOW-UP +1 (+2 with MOMENTUM) when an original action found its
      condition true (a repeat never repeats again); RAMPAGE +1 per wedge the action took.
   5. If it acted and is still on its side: a DELAY wedge of yours joins the late list (with its numbers); RECYCLE
      remembers its first buff (once a turn, not from a HARDWIRE wedge); its buffs are used up (a HARDWIRE wedge keeps
      all but ARMED). A wedge that only skipped keeps its buffs.
   6. BREACH: each wedge you took during your side is activated at once (queue, in the order taken).
   If a side owns no wedge after the first side, the second side is skipped.
4. **One action** (`doAct`). Targets: HAYWIRE > 0: the nearest `reach` wedges on each side whoever owns them;
   PREDATOR (corp ATTACK under a needle): its fixed target; AIM: every wedge under a needle on the proper side; TARGET
   ALL: every wedge of the proper side (DEFEND and HEAL then include the wedge itself); else the nearest `reach` wedges
   on each side of the proper side (ATTACK, STATUS, a drained HEAL: the other side; DEFEND, HEAL: its own side, never
   itself). Value = `info.val` (+1 in the late step with DEADLINE; HOT: +2, +3, +4 on its 2nd, 3rd, 4th action).
   Targets are handled in slot order; the action stops if the wedge itself was taken.
   - ATTACK, per target (`hit`): MARK > 0: +`CFG.markBonus`, then MARK -1 (KILL LIST: the first marked hit each turn
     keeps the mark). SHORT CIRCUIT: +1 on a jammed target. FEEDBACK: +1 corp on corp. REFLECT on the attacker: + its
     own block. Block soaks first. DRAIN guard: the target heals what was blocked. Reflect guard: the attacker loses
     what was blocked. Counter guard: the attacker gets JAM +1. Each status the attacker carries: +1 on the target
     (`applySt`: an immune target takes none; a mirrored target sends it back; AMPLIFIER +1 for yours). At 0 the
     target is taken (`brk`, step C5). CASCADE: the overkill moves on to the next enemy in the same direction.
   - DEFEND: +value block (CASCADE: a target that already has block passes it to the next ally without). Late-step
     block also stays. DRAIN / REFLECT / COUNTERMEASURE set their guard on the target. Each status it carries: the
     target is cleansed of it and immune to it until its side's next block reset.
   - HEAL: +value health up to max (never the core). CASCADE: a full target passes it on. REFLECT: overheal becomes
     block. Each status it carries: cleansed. STERILE (enemy power): a corp heal also takes 1 off every status.
   - HEAL with DRAIN: value damage to the enemies it reaches; block does not stop it.
   - STATUS: per enemy target and per status it carries: `count = max(1, count * 2) + value` (+1 with AMPLIFIER), cap
     `CFG.stMax`; immune: nothing; mirrored: `1 + value` goes back to the sender. CASCADE: a target that already has
     all of them passes it on. With DRAIN: first every status on the allies it reaches moves onto the enemy targets.
     With REFLECT: the wedge itself becomes mirrored.
   - After the targets: PROBE (draw next turn per wedge hit / reveal the next spin / draw 1); DRAIN on an ATTACK heals
     itself for the damage dealt; HAYWIRE -1 if it was haywire; a wedge that reduced itself to 0 is taken.
5. **A wedge at 0 changes sides** (`brk`). The core never does: at 0 the operative is down. Otherwise: owner flips, max
   health = the new side's, health `CFG.flipHp`, block, buffs, statuses, immunities and guards cleared, it is "just
   taken" (sits out until the next turn). Lost by you in mode `block`: an integrity shield (`ib`) is spent, else
   integrity -1 (0 = down). Taken by you: SPOILS +1 energy next turn; BREACH queues it; CARRIER puts its VIRUS count on
   its nearest corp neighbor each side. BULKHEAD (enemy power): the nearest corp wedge on each side of a wedge you took
   gains `CFG.bulkhead` block that stays.
6. **Late step**: each entry of the late list, in the order the wedges acted: skipped if the wedge is no longer yours,
   was just taken, or the corp owns nothing; JAM > 0: JAM -1; else one action with the numbers saved in step C3.5.
7. **Tick**: slots 0..11 in order, a wedge with VIRUS n loses n health (block does not stop it), then VIRUS -1 (not on
   a corp wedge with INCUBATE); at 0 it is taken.
8. **Outcome** (`settle`): down = lose; no corp wedge = win; no wedge of yours = lose.

## D. The wheel turns (`advance`, only when the fight goes on)
1. `rot += spins[(turn - 1) mod n]` unless ANCHOR was played. Turn +1.
2. Every wedge: "just taken" and the corp WALL MODE end. Yours: block = kept block (unless BULWARK), guards and
   immunities clear.
3. Enrage: `n = turn - enrageFrom + 1`; `enr = clamp(n, 0, CFG.enrMax) + max(0, n - CFG.enrMax - CFG.enrLift)`. A corp
   ATTACK / STATUS wedge has +enr value and +max(0, enr - 1) reach.
4. Statuses do not decay here: VIRUS leaves in the tick, JAM per skipped action, MARK per hit taken, HAYWIRE per action.
5. The corp's buffs for the new turn (`corpBuffs`): the script row for this turn (`opening`, then `loop` cycled), each
   `[target, card]` pushed on the corp wedge in that slot ("N" = every corp wedge now under a needle); a slot you own
   gets nothing. Under a needle a corp wedge also carries the enemy's signature status (in `info`, no buff needed).
6. Your hand is discarded; draw `CFG.hand` + PROBE's bonus (reshuffle the discard pile when the draw pile is empty).
   RECYCLE's card comes back to the hand. Energy = `CFG.energy` + SPOILS + (CAPACITOR: what was left).

## E. Status phase 1 (v17): what changed against v16d

Three statuses join the list (`data/statuses.json`), each with a status card of the usual four readings (ATTACK adds 1
per hit, DEFEND makes the guarded allies immune, HEAL cleanses, STATUS doubles). Cap `CFG.stMax` like the others; a
taken wedge loses them; STERILE and DRAIN on a STATUS treat them like VIRUS, JAM and MARK.

1. **WEAKENED n** (JAM family). When the wedge acts, that action's value is `max(0, value - CFG.weakened)`; the value is
   the full one of step C3.2 (after DEADLINE and HOT). When the action is done, WEAKENED -1 (not if the wedge was taken
   during it). A skipped (jammed) action does not use it up. FIRE NOW, DETONATE, PUPPET and late actions are actions.
2. **TOXIN n** (DRAIN family). A heal that lands on the wedge is damage instead: health -(heal + EXPOSED bonus), block
   does not stop it, TOXIN -1, then the break check. Heals: a HEAL action (the full value, also on a full-health
   wedge), the LEECH guard's heal, DRAIN on an ATTACK healing itself (only when it dealt damage), TRIAGE. Never the core
   (it is not healed at all). A HEAL action now cleanses the statuses it carries BEFORE it heals, so a HEAL holding the
   TOXIN card cleans and then heals. A turned heal: no FOLLOW-UP repeat, no overheal block, no STERILE strip for that
   target; its effect is `{j, d, b:0, tx:1}`. A wedge broken by its own side's heal changes sides like any other; it
   does not count for RAMPAGE.
3. **EXPOSED n** (MARK family). Every damage the wedge takes is +`CFG.exposed`: a hit (added after MARK, SHORT CIRCUIT
   and FEEDBACK, before block), the reflect guard's return, a DRAIN heal's damage, a turned heal, the VIRUS tick,
   PAYLOAD, FIRESTORM (added before block), SPIKE, SIDE EFFECT. Not costs (OVERDRAW) and not EXECUTE. In the tick step,
   after a wedge's VIRUS: EXPOSED -1 (every wedge that holds it, virus or not).
4. **Count, per different status** (`FW.kinds`): how many statuses of the list a wedge holds with a count above 0
   (HAYWIRE counts). **EXPLOIT** (buff, draft): the action's value for each wedge it lands on is +`CFG.exploit` x that
   count, read before the action touches the wedge (all four wedge types; a STATUS adds it to its "+value").
5. **Trigger, when you apply a status.** **SIDE EFFECT** (power, draft): each time a status of yours lands on a corp
   wedge, that wedge loses `CFG.sideEffect` (+ EXPOSED) health, block does not stop it, then the break check. It
   fires once per status and per landing: a hit's statuses (not when a mirror sends them back, not when immune), a
   STATUS action's doubling, DRAIN moving statuses, a COUNTERMEASURE guard's jam, CARRIER's spread, PAINT, BLACKOUT,
   SCRAMBLE (each neighbor), HAYWIRE. A wedge broken this way by a STATUS action counts as broken by that action.
6. Also changed: SCRAMBLE only spreads to wedges that are still the corp's; TRIAGE on a toxined wedge can break it.

## F. FIELD MEDIC rework (v18): what changed against v17

1. Target: `TG_ANY_WEDGE` like WALL MODE. Yours: any wedge that is not a HEAL. Corp: any wedge that is not a HEAL and
   has no corp mode yet (`sd` falsy).
2. On a corp wedge: `sd = 2`. `info` reads `sd === 2` as type HEAL (before the DEFEND of WALL MODE, which is any
   other truthy `sd`). The wedge heals its own side with its usual reach and count. Cleared with the corp WALL MODE at
   the turn's end (D2). SOLDER does nothing here. The board row's field 14 is 0, 1 (WALL MODE) or 2 (FIELD MEDIC).
3. On your wedge: after the buff is pushed (or, with SOLDER, after the type is set and no buff is pushed), the wedge
   does ONE base HEAL action at once, the same way as FIRE NOW: `info` is read with the buff list replaced by
   `["MEDIC"]` (SOLDER: by `[]`), a wedge holding JAM spends one JAM instead of acting, then the BREACH queue is
   emptied, every wedge of yours loses "just taken", and the outcome is checked. Nothing happens now if the wedge is
   "just taken". The buff stays: the wedge still acts as a HEAL in this SEND IT.
4. v19: TURRET MODE (`sd = 3`, type ATTACK) and SIGNAL MODE (`sd = 4`, type STATUS) follow rule 2 exactly: legal on a
   corp wedge that is not already that type and has no corp mode; `info` reads the type from `sd`
   (true -> DEFEND, 2 -> HEAL, 3 -> ATTACK, 4 -> STATUS); everything else about the wedge is as for a corp wedge of
   that type (an ATTACK gets the enrage bonus and reach, a THREAT ATTACK of a PREDATOR enemy aims as usual; a STATUS
   sends the enemy's signature status only when it is under a needle, otherwise it is idle). Nothing happens at once.
   All four mode cards now have target `TG_ANY_WEDGE`.

## G. Talents and implants (v20): the perk hooks

Data: `data/talents.json`, `data/implants.json`, `data/uniques.json`. A fight is started with
`newFight(enemy, seed, family, deck, {mode, perks, holster, enBonus})`. Only ids whose state is FIGHT are held (`s.pk`).
`pn(id)` below = the row's `n` if the fight holds the perk, else 0; `n2` is the row's second number.

New state (all in the digest, see README): `pk` held ids; `tk` this turn's counters, emptied when the wheel turns (end of
`advance`); `fk` this fight's counters; `cred` credits earned; `disc` cards that cost 1 less this turn.
Counters that are ALWAYS kept, perk or not: `tk.plays`, `tk.spent` (energy paid this turn), `tk.takes`, `fk.takes`
(wedges you took). The others exist only once their perk sets them: `tk.edge`, `tk.h<slot>`, `tk.acid`, `tk.lens`,
`tk.anti`, `tk.clus`, `fk.dos`, `fk.hair`, `fk.thorn`, `fk.cortex`, `fk.cap`, `fk.primed`, `fk.till`.

The signature's wedge = a wedge of yours holding the family's signature card (`info`: `sg`). EXTRA MAG gives it
`shot = pn(SHOT)`, LONG ARM `lng = pn(REACH)`, the tag minors `xst` (ACID VIRUS, TRACER MARK, SPIKE WEAKENED, STAR POWER
EXPOSED).

1. **Fight start** (`newFight`, after the layout and the core wedge, before the boot jam): SLEEPER CELL turns the first
   corp slot (lowest index) into yours at full health. RIG + IRON HIDE: every wedge of yours gets that much block AND
   kept block. After the corp's turn-1 buffs: SECOND HOLSTER moves one copy of `holster` from the draw pile to the hand;
   then draw up to `hand + pn(NEURAL) - IRON HIDE.n2 + pn(RELAY)`. Energy += TRIGGER + HAIR TRIGGER + OVERVOLT +
   `enBonus`. Then DOSSIER CHIP (below).
2. **Needles**: GHOST POINTER makes position 2 a needle for your wedges only (`pointed`). PILOT LIGHT: your STATUS
   wedges count as under a needle for the number of actions (like LOCK-ON). DOSSIER CHIP: at the fight's start and each
   time the wheel has turned, if not yet done this fight: the first corp wedge under a needle (lowest position) gets
   MARK +1 (not if immune) and `fk.dos` is set.
3. **info** (the forecast numbers): bonus to the action value: OVERVOLT +1 / HEATSINK -1 on a corp ATTACK under a
   needle (value never below 0); AUTOLOADER +1 on a wedge of yours holding any buff and not under a real or ghost
   needle; `shot` when the signature is AIM, DRAIN or TURRET. Reach + `lng` unless the signature is HOT, AIM or
   HAYWIRE. AIM with LONG ARM also targets wedges within `lng` steps of a needle. BACKDOOR: one of your wedges acting
   as an ATTACK also targets every corp wedge with VIRUS (list kept sorted by slot). BLAST's cap + `shot` when the
   signature is BLAST. SHAPED CHARGES +1 when a damaging action of yours has 3 or more targets (added where BLAST's
   bonus is added; not on a STATUS).
4. **A hit** (`hit`, your wedge on a corp wedge), added before EXPOSED: TANK BUSTER (target holds block), SKEET (target
   type ATTACK), HOLLOW POINT (target health <= n2), MARKSMAN CHIP (target was MARKED), HOLLOW POINTS (`tk.h<slot>`
   set), EDGE (`tk.edge` not set). Then `tk.edge` and `tk.h<slot>` are set (only when the perk is held). AP ROUNDS:
   block stops nothing. THORN COAT (corp hit on your wedge, fully blocked, `fk.thorn` < n2): the attacker loses 1 (+
   EXPOSED). A reflecting guard of yours returns + `pn(SHOT)` when the signature is REFLECT. A COUNTERMEASURE guard of
   yours jams + SIGNAL BOOST. After the damage: EXECUTIONER sets a corp wedge left at `n` or less (n + n2 in a
   FOLLOW-UP family fight) to 0. Statuses: the signature's own status is `1 + shot`; then each `xst` status +1 on a
   corp target. After the break check (and CASCADE): OVERPENETRATION, for a first-level hit of an ATTACK that is not
   haywire: the next corp wedge past the target in the same direction takes 1 (+ EXPOSED), block stops it (AP ROUNDS:
   not), no statuses, no mark used; it can break.
5. **Other actions**: your DEFEND gives + PATCH + BLAST DOORS. A STATUS action of yours: the signature's status gets
   `+ shot`, JAM gets + SIGNAL BOOST, then `xst` +1 each; an idle STATUS wedge with `xst` is not idle. Action value:
   + FUSE on a late action, + `shot` on a late action (signature DELAY), on each HOT action after the first (HOT), on a
   repeated action (FOLLOW-UP; `rpt` = action index >= `times`). CLUSTER PACK: your first action each turn with 3 or
   more targets sets `tk.clus`; when the action is done, the corp wedges among its targets get MARK +1.
6. **A status you apply** (`sideFx(s, t, k)`, wherever SIDE EFFECT fires): SNARE (k = JAM): MARK +1 on that wedge. ACID
   TIP (k = VIRUS, `tk.acid` not set): MARK +1. EXPOSURE LENS (`tk.lens` not set, k a reading status): +1 of k on every
   OTHER corp wedge under a needle. These riders skip immune wedges and do not fire `sideFx` again. `applySt`: SIGNAL
   BOOST adds 1 to JAM you apply; ANTIBODY drops the corp's first JAM on a wedge of yours each turn (`tk.anti`), also
   from a STATUS action's doubling and a corp COUNTERMEASURE guard. BLACKOUT + SIGNAL BOOST. HAYWIRE (card) in a
   HAYWIRE family fight: count + `pn(SHOT)`, and the tag minors land on its target.
7. **Activation**: PARALLAX heals your wedge under a needle 1 before its first action (TOXIN applies). A corp wedge
   that spends its LAST JAM on a skip takes OVERRIDE's damage (block does not stop it; also from PUPPET). OVERCLOCKED
   CORTEX: the first activation of yours with 2 or more actions done sets `fk.cortex`, spoils +1.
8. **Taking and losing** (`brk`): losing a wedge in block mode costs a pip; HAIR TRIGGER makes the first loss of the
   fight cost two. SHROUD EMITTER: your wedges at slot +1 and -1 of a wedge the corp takes get block. A wedge you take:
   VIRAL LOAD gives it block = the VIRUS it had; CHAIN REACTOR keeps its buff list; `fk.takes` and `tk.takes` +1;
   HEADHUNTER pays on the first of the fight (`cred`); HOT STREAK on the n2-th of the turn: spoils and next draw +n;
   MOMENTUM CELL on every n2-th of the fight: spoils +1; LIVE WIRE queues the first of the turn to act at once (the
   BREACH queue).
9. **SEND IT** (`resolve`). Start: TRACKER, every MARKED corp wedge takes 1 (+ EXPOSED), block does not stop it, the
   mark stays; one event `["perk", -1, "", 0]` if any. AUTO-DOC: your weakest wedge (lowest health, then lowest slot,
   never the core) among those holding a status loses its first status in list order. The late step is unchanged
   unless: FUSE WIRE runs it right before the first corp wedge of base type ATTACK is activated (once); DEMOLITIONS: a
   JAM on the wedge does not stop a late action and is not spent. Virus tick on a corp wedge: + PLAGUE VECTOR, + PYRE
   when it holds n2 or more. End (before the outcome, only while the corp owns a wedge): OVERCHARGE heals your
   weakest wedge by min(energy left, n); OVERSEER by 1 per power in play; one heal of the sum (TOXIN applies).
   TILL: +1 `cred` when the outcome becomes a win.
10. **The wheel turns** (`advance`): your block becomes max(kept block, FORTIFIER: all of it if the wedge is under a
    needle AFTER the turn, SANDBAG: min(block, 1)), and kept block is set to the same, so it holds through the next
    SEND IT. Enrage counts from one turn later with FAILSAFE. Hand size as in 1 (without RELAY). Energy + OVERVOLT, +
    LEDGER CHIP if you ended at 0. CHAIN RUNNER: `disc` = wedges you took this turn. Then `tk` is emptied and DOSSIER
    CHIP is checked.
11. **Cards**: cost = base cost, then (never for SURGE X, never below 0) - POWER CELL on a power, - ZERO DAY on the
    turn's first card (`tk.plays` = 0), then - 1 more if `disc` > 0 and something is left to pay (that uses one
    `disc`). After the card's effect: `tk.plays` +1, `tk.spent` + cost; draw BUFFERED CACHE on the n2-th card, CAPACITOR
    (implant) the first time `tk.spent` >= n2 in the fight, GYRO STABILIZER on NUDGE, ROOT ACCESS on JAM / BLACKOUT /
    SCRAMBLE, PRIMED on the fight's first NOW card after which you own more wedges. LONG NUDGE: a wedge 2 steps from a
    needle is a legal NUDGE target too (1 step first, clockwise first), and the wheel turns that far.

## H. The 14 uniques and the majors QUICK DRAW, RESONANCE, LONG SHOT (v21)

Data: `data/uniques.json` (line, cost, when the cost applies), `data/cards.json` (the 14 cards + GLITCH, rarity `Q` /
`J`), `data/talents.json` (the three majors are FIGHT rows now). A unique is in play once its card is played (`s.pw`,
like every power). Its "deck" cost is on in every fight whose deck holds the card: `newFight` reads the deck and adds
`UQ_<card>` to the held perks (`s.pk`, so it is in the digest's perk field). `uq(k)` below = that entry exists.
`pm` = 2 while ECHO CHAMBER is in play, else 1. One new state field outside the digest: `s.sn` (null except inside
SEND IT). New turn counters (only set once their rule is on): `tk.r<slot>`, `tk.R<slot>` (RESONANCE), `tk.u<slot>`
(UNBROKEN LINE's cost), `tk.ul0` (UNBROKEN LINE), `tk.twin` (TWIN SOUL).

1. **Fight start** (`newFight`). The deck's uniques give `UQ_<card>`. DEAD AIR's cost: the FIRST id of kind IMPLANT in
   the perks list is not held. Your wedges start at `pHp - echoHp (uq ECHO) - strikeHp (uq FIRSTSTRIKE)` health, max
   unchanged (SLEEPER CELL's wedge too). Corp wedges get `+ corpHp` health and max (uq WILDFIRE; a wall: double, then
   +corpHp). uq BRAND: every wedge of yours starts with WEAKENED `brandWeak`. After SECOND HOLSTER: FIRST STRIKE moves
   from the draw pile to the hand. Last, after DOSSIER CHIP: QUICK DRAW (below).
2. **QUICK DRAW** (`quick`; at the fight's start and at the very end of `advance`): your wedges under a needle (ghost
   needle counts), sorted by position clockwise from the top, the first `n`: each does ONE action with no buffs read
   (as FIRE NOW: a JAM is spent instead), then `q` is emptied, just-taken wedges are freed, the outcome is settled.
3. **info**. Reach: WIDE BAND gives `+pm`. A corp wedge acting as an ATTACK gets `+nexusCost` when uq NEXUS and it is
   the corp's first wedge of base type ATTACK in activation order (inside SEND IT: the one fixed when SEND IT started,
   `s.sn.c`). CROSSFIRE NEXUS in play: a wedge of yours acting as an ATTACK (not haywire) also targets the corp wedges
   that the wedges of yours at slot +1 and -1 reach, if those act as an ATTACK (inside SEND IT: their targets as they
   stood when SEND IT started, `s.sn.t`; `info(s, x, true)` = without this step). `doAct` adds the same list to its
   own fresh target list, leaving out wedges that are no longer the corp's.
4. **A hit** (`hit`). MARK: with SPREADING BRAND your hits do not use the mark up (checked before KILL LIST). SHORT
   CIRCUIT and FEEDBACK `* pm`. Your hit on a corp wedge, right after those: LONG SHOT `+n` when the target is `n2` or
   more steps away (shorter way round); RESONANCE: if `tk.R<slot>` is set, or `tk.r<slot>` is set and is not this
   wedge, `+n` and `tk.R<slot>` is set; else `tk.r<slot>` = this wedge's slot + 1; uq ULINE: `tk.u<slot>` = 1. These
   come before the damage perks of section G4. After THORN COAT: KINETIC WALL, a corp hit on your wedge that block
   stops completely: the attacker loses the full hit (+ its EXPOSED).
5. **An action** (`doAct`). Value: DEADLINE `* pm`; UNBROKEN LINE in play and inside SEND IT: `+ (tk.takes - tk.ul0)`.
   AMPLIFIER `* pm` (both places). After the action's targets, before CLUSTER PACK: WILDFIRE, if the action damaged
   `wildfire` or more different wedges (not itself): each of them that is still the corp's gets EXPOSED 1 and WEAKENED
   1 through `applySt` (so AMPLIFIER and SIDE EFFECT count), then the break check.
6. **Taking and losing** (`brk`). First, a wedge of yours going to the corp with DEAD HAND in play: the wedges at slot
   +1 and -1, if the corp's, lose `deadHand` (+ EXPOSED), block does not stop it, break check. The pip cost is doubled
   once a fight by HAIR TRIGGER or uq TWINSOUL (one counter, `fk.hair`). A corp wedge's max is `enemy hp + corpHp` (uq
   WILDFIRE). A wedge you take comes in at `fragileHp` while uq MASTERKEY and `turn <= fragileTurns`. SPOILS `* pm`.
7. **SEND IT** (`resolve`). Start: `s.sn` is set when NEXUS is in play or uq NEXUS; UNBROKEN LINE: `tk.ul0 =
   tk.takes`. Late step: with DOUBLE TAP each late action runs twice (the second with action index +1; a JAM stops one
   run and is spent). Virus tick on a corp wedge with PLAGUE HEART (`heart`; PAYLOAD uses it too): `+ markBonus` if
   it is MARKED (the mark is used up unless SPREADING BRAND), `+ sideEffect` if SIDE EFFECT is in play. After the tick,
   while both sides own a wedge, in this order: DEAD AIR, every corp wedge with JAM > 0 loses `deadAir` (+ EXPOSED),
   one event `["perk", -1, "", 0]` if any; SPREADING BRAND, every corp wedge with MARK > 0 gives `brand` MARK to the
   corp wedges at slot +1 and -1 (not immune ones; all counted first, then added); uq ULINE: every corp wedge without
   `tk.u<slot>` heals `harden` (TOXIN applies). Then OVERCHARGE / OVERSEER as before. `s.sn` = null.
8. **The wheel turns** (`advance`). If it turned (no ANCHOR): TARGETING SUITE (`suite`), every corp wedge now under a
   real needle loses `suite` (+ EXPOSED), block does not stop it, break check, outcome settled; NUDGE calls it too.
   Enrage: `+ doubleTapEnr` turns earlier with uq DOUBLETAP. Hand: `- twinHand` while TWIN SOUL is in play. Energy:
   `- firstStrikeCut` while FIRST STRIKE is in play. Last: QUICK DRAW.
9. **Cards** (`play0`). A power: LIFELINE gives `lifeline * pm` shields; ECHO CHAMBER played after LIFELINE gives the
   missing `lifeline` at once; FIRST STRIKE `+ firstStrike` energy; DEAD HAND and TARGETING SUITE: your weakest wedge
   (lowest health, then lowest slot, never the core) loses `uqPay`, never below 1. TWIN SOUL: the first buff card a
   turn that lands on one of your wedges is pushed twice (`tk.twin`); SURGE X twice its energy; OVERDRAW pays once.
   MASTER KEY: target a corp wedge under a needle; its health is set to 0 and it is taken; exhausted. GLITCH: pays its
   cost, nothing else, goes to the discard pile.

## I. Status phase 2 and the tag template v1.3 names (v22): what changed against v21

No old rule changed. A v21 fight that holds none of the two new cards replays the same, except that the board row has
two more fields.

1. **Data.** `FW.STATUSES` gains `CORRODE` (reading 1, family VIRUS) and `THORNS` (reading 0, `helps: 1`, family
   REFLECT); the wedge's status store `w.st` gains both counts, cap `stMax`. Two cards: `CORRODE` (a status card with
   the usual four readings, cost 1, common, a grow card of VIRUS) and `THORNS` (a buff, cost 1, common, a grow card of
   REFLECT, `only_on` DEFEND). One lever: `thorns` (1). State name `CHARGED` (below). The board row is 23 fields:
   `..., WEAKENED, TOXIN, EXPOSED, CORRODE, THORNS`.
2. **`helps`.** A status row with `helps: 1` is a state that helps its wedge. `kinds` (EXPLOIT's count) and AUTO-DOC
   skip it. Everything else that walks the store treats it like any count (cleared when the wedge changes sides).
3. **CORRODE: the wedge gains no block** (`gb(t, n)` = 0 while `t.st.CORRODE > 0`, else n). Block it already holds
   stays. The five places block is gained go through `gb`: a DEFEND action (block and the late kept block), the REFLECT
   overheal of a HEAL, the card FORTIFY (block and kept block), the enemy power BULKHEAD, the implant SHROUD EMITTER.
   Not through `gb`: block at the fight's start (RIG, IRON HIDE) and VIRAL LOAD (a wedge that changes sides has no
   statuses).
4. **A DEFEND action, new order** (`doAct`): the value is read first (so EXPLOIT counts what the target held), then
   the status cards the DEFEND holds cleanse and make immune, then the block lands through `gb`. So a DEFEND holding
   the CORRODE card gives its ally block again. Then, if the DEFEND holds the THORNS card: the target gets
   `+ thorns` THORNS (cap `stMax`), each action.
5. **THORNS: a wedge that hits it takes its THORNS count** (`hit`, right after KINETIC WALL, before the drain and
   reflect guards): `attacker.hp -= target.st.THORNS + EXPOSED of the attacker`, block does not stop it, any hit by
   another wedge (also a haywire corp wedge on a corp wedge). Not on card damage (SPIKE, FIRESTORM, PAYLOAD), not on
   OVERPENETRATION's extra hit. An attacker brought to 0 is taken where every action already checks it (end of
   `doAct`; the target loop stops). The fx row of that hit carries `tn` = the damage returned.
6. **The tick** (`resolve`): after EXPOSED fades, CORRODE fades by 1 and THORNS fades by 1, on every wedge.
7. **CHARGED** is TIME BOMB's state with a name, on both sides: a wedge holding `BOMB` sits out and holds `ARMED`
   instead; `FW.states` lists `CHARGED` while a wedge holds `ARMED`; its next action counts double and uses it up. The
   rule was already side-blind: a corp wedge given `BOMB` by a script charges the same way. No enemy script uses it
   yet (designer 2026-12-08: at the enemy pass).
8. **Names (tag template v1.3), no rule.** A card's `family` is one of the twelve family names, `ENERGY` or `DRAW`
   (the two pool families: BATTERY, SURGE X, CAPACITOR, OVERDRIVE, FIRST STRIKE / BOOTSTRAP, PROBE, RECYCLE, DEEP
   SCAN, TWIN SOUL) or `BASIC` (the four basics, AMPLIFIER, HARDWIRE, DEAD HAND, MASTER KEY, GLITCH). `POOL`, `CLASS`
   and `JUNK` are gone as family values; `JUNK` is a tag on GLITCH. New tags: `SPREAD` (CARRIER, SCRAMBLE, SPREADING
   BRAND), `INNATE` (FIRST STRIKE). The list `pool` in families.json (what a reward may offer to every class) is
   unchanged. Perk hook words: `CAPTURE` is `TAKE`, `CLEAR` is `CLEANSE`, `MOVE_CARD` is `MOVE`, `ON_ENEMY_ACTS` is
   `ON_ACT`. Two words the template does not have yet stay as they are: `PREVENT`, `ON_FIGHT_END`.
9. **Two fight inputs for a harder fight (an elite), v22b.** `newFight(..., {corpHpBonus, enrageShift})`, both 0 by
   default, stored as `s.chb` and `s.ens` (outside the digest: they never change in a fight). `corpHpBonus`: a corp
   wedge starts with `enemy hp (a wall: x2) + corpHp (uq WILDFIRE) + chb` health and max; a wedge the corp takes has
   max `enemy hp + corpHp + chb` (`cHp`). `enrageShift`: the enrage count in `advance` is
   `turn - enrageFrom + 1 - FAILSAFE + doubleTapEnr + ens`.
10. **v23.** One rule: a DEFEND action gives its target `thorns x (the number of THORNS cards the DEFEND holds)` (`info().thorns`
    is that count, was a flag). Data: five more enemies of tier ELITE (`contra`, `scar`, `crash`, `sedate`, `lifesup`) and the
    list `FW.ELITES` (enemies.json `elites`); `runEnemies(family, elite)` puts the elite asked for as a run's third fight
    (default `warden`). Their scripts use the cards TOXIN, THORNS, CORRODE, WEAKENED and BOMB on corp wedges and the
    signature statuses TOXIN, CORRODE, WEAKENED: all through the rules above, nothing enemy-specific.

## J. The coverage lines (v24): what changed against v23

No old rule changed. A v23 fight that holds none of the new perk ids replays the same, except that the board row has one
more field (`sr`, always 0 without FIELD REFIT). All new rules are perks (`perks.json`, state FIGHT); 105 perks are
fight rules now, only REGULATOR stays dropped. `healOn(s, t, n)` now takes the fight.

1. **Heals (`healOn`), in this order.** TOXIN first, as before; then LEECH LINE (`I_LEECH`): the turned heal was on a
   corp wedge, so your weakest wedge heals 1 (through `healOn`). NECROSIS (`NECRO`): a corp wedge holding VIRUS is
   healed 0 (a HEAL that cleanses VIRUS does so before the heal, so it still heals). DEEP CUT (`DEEP`): +1 on a wedge
   of yours with `hp * 2 <= max`. TRANSFUSION (`TRANSF`): the part of a heal a wedge of yours could not take is dealt
   to the nearest corp wedge (distance 1 clockwise, 1 counter, 2 clockwise, ...; EXPOSED adds; block does not stop
   it; `brk` follows).
2. **`brk`.** FRESH RECRUIT (`FRESH`): a wedge you take has +1 health. HANDOFF: the MARK the taken corp wedge still
   held (read before the store is cleared) is added to the next corp wedge clockwise (by slot, immunity respected, no
   "applied" riders). RECLAIM (`I_RECLAIM`, block integrity): a slot the corp took is noted (`fk.L<slot>`); taking
   that slot back gives +1 shield pip (`s.ib`), once a fight (`fk.recl`). LAST LINE (`I_LASTLINE`): when a lost pip
   brings `s.ib` to 0, every wedge of yours gains 2 block and 2 kept block (`gb` applies). BALLAST (`I_BALLAST`):
   `s.ib` +1 in `newFight`.
3. **`doAct`, value of an action of yours.** WARM BARREL (`WARM`): a HOT wedge's first action (n = 0) is +1. RED
   LINE (`REDLINE`): action number 3 and later (n >= 2, a late action counts on) is +1. STEADY: the first action
   (n = 0, not late) of a wedge that counts as under a needle (`info().pt`) is +1. RETOOL: +1 in `info().amp` for a
   wedge of yours whose type was changed by a mode card this turn (`tk.rt<slot>`, set in `play0` only when RETOOL or
   SPARE PARTS is held; SOLDER counts).
4. **`hit`.** FAR EDGE (`FAR`): +1 on the farthest corp wedge the action reaches (fixed when the action starts;
   same distance: the one clockwise), depth 0 only. AFTERSHOCK (`AFTER`): a late hit of yours takes 0 block.
   SHORT FUSE (`SHORTF`): a corp hit on a corp wedge counts the block as 1 less. STRAY VOLTAGE (`I_STRAY`): the
   first corp hit each turn that damages a corp wedge adds 1 EXPOSED to it (`tk.stray`). DEAD MAN'S SWITCH
   (`I_DEADMAN`): the first hit of a corp wedge each turn that takes a wedge of yours adds 2 MARK to the hitting
   wedge (`tk.dm`; a wedge lost to VIRUS or THORNS leaves none).
5. **End of `doAct`, after WILDFIRE, before CLUSTER PACK.** CHAIN BLAST (`CHAINB`): the action reached 3 or more
   wedges and took one of them: every wedge it reached that is still the corp's takes 1 (+EXPOSED, no block), fx
   field `cb`.
6. **`activate`.** SPARE PARTS (`I_SPAREPARTS`): after PARALLAX, a wedge of yours with `tk.rt<slot>` heals 1.
7. **Cards.** FIELD REFIT (`REFIT`): a mode card on a corp wedge sets `w.sr = 1`; `advance` lowers `sr` instead of
   clearing the mode while it is above 0. BAD WIRING (`BADW`): the first HAYWIRE card each turn (`tk.bw`) also adds
   HAYWIRE (1, under a needle 2) to the next corp wedge clockwise. ETCHING ACID (`I_ETCHING`): in `sideFx`, VIRUS on
   a corp wedge that holds block at that moment adds 1 CORRODE. BLOOD BANK (`I_BLOODBANK`): OVERDRAW takes 1 health
   (its action still gains 2); playable above 1 health. SNAP NUDGE (`I_SNAPNUDGE`): the first NUDGE each turn costs
   0 (`perkCut`, `tk.snap`). After a play (`play`): QUICK-CHANGE RIG (`I_QUICKCHANGE`) draws 1 on the first mode
   card each turn (`tk.qc`); REMOTE (`I_REMOTE`) draws 1 on HAYWIRE and PUPPET; PLATED CHASSIS (`I_PLATED`): the
   first buff or own-wedge card each turn (`tk.plate`) gives that wedge 1 block and 1 kept block.
8. **`drawN`.** TRASH FILTER (`I_FILTER`): the first junk card drawn each fight (`fk.filt`) leaves the deck and one
   more card is drawn.

## K. The guided first fight (v25): what changed against v24

Designer 2026-12-10 ("all defaults" on `docs/design/v2/FOUR_WEDGE_BOSS_GUIDED_DRAFT.md`: strict for two turns, a
training wheel, the first fight of every new campaign with a skip). Data: `data/guide.json`.

1. **The enemy.** `training` (TRAINING WHEEL, tier `GUIDED`, `guide: true`): corp wedges at 4 health, ATTACK and
   DEFEND only, no cards (empty opening and loop), enrage from turn 99, the wheel turns 1 a turn. It is not in `RUN`
   and not in `ELITES`.
2. **`newFight` on a guide enemy** (unless `opt.guide === false`): `gd = 1`, `gi = 0`. The deck given is replaced by
   `GUIDE.deck` plus the family's signature card; `perks`, `holster` and `enBonus` are ignored. The draw pile is that
   deck reversed (cards are drawn from the end), NOT shuffled: turn 1's hand is its first five cards. The seed still
   sets `rng` (used by the first reshuffle).
3. **A forced step** (`guideStep(s)` = `GUIDE.steps[gi]` while `gd` and `gi < 4`). `canPlay` is false for everything
   but the step's card on the step's wedge (a `send` step: no card is legal). `play` adds 1 to `gi` after `canPlay`.
   `endTurn` returns `null` and changes nothing while the step is a card; on a `send` step it adds 1 to `gi`, then runs
   as ever. `preview` is not restricted. The steps: AMP on slot 3, SEND IT, AMP on slot 3 (now under a needle), SEND IT
   (takes slots 2 and 4). After them every move is free.
4. **Digest.** `gi` is a new field before the board (0 in every other fight).
5. **Lines.** `pre` (read before a step), the step's own `line`, and `after` (turn 3, then one line until the end) are
   data for the screen; the engine does not track which were read. `at` names what the arrow points at.
6. **Page rule, not engine:** the guided fight gives no reward and its integrity is not carried on; SKIP starts the
   run's first real fight.

## L. The HQ boss AUTOCLAVE and bench assists (v26): what changed against v25

Designer 2026-12-10 ("all defaults": 2A the boss starts 4 yours / 8 corp, phases by corp wedges left; 3A bench assists
built with it). Design of record: `docs/design/campaign_b/HQ_BOSSES.md` on the port branch, rulings of 2026-12-01.
Data: `data/boss.json`. Every number is a placeholder.

1. **The enemy.** `autoclave` (tier `BOSS`, `boss: "autoclave"`): 4 yours (ATTACK, STATUS, DEFEND, HEAL) and 8 corp
   wedges at 9 health, an opening and a loop like every enemy, enrage from turn 10. Not in `RUN`, not in `ELITES`.
   `newFight(..., {held})`: each tier 3 site id (`A3`..`E3`, or an ability id) switches one ability OFF (`bz.off`);
   with none held all five are ON.
2. **State.** `s.bz = {ph, p3, cur, out, off}` (phase, the turn phase 3 began, the quarantine cursor, the outlined
   slots, abilities off); `null` in every other fight. Wedge fields `sl` (turns sealed, 0 = not) and `ch` (a SAPPER
   charge). Digest: two fields after the guided counter, `assists left` (`class:count` pairs) and the boss state
   (`ph/p3/cur/out joined by "."/off joined by "."`, `""` outside a boss fight). Board row: `sl`, `ch` appended (26).
3. **Barriers** (`bars(s)`): boundaries fixed on the screen, given as needle positions: 3 (between the 2 and the 3
   o'clock wedge) always; 9 when SECOND BARRIER is on or from phase 3; 0 (12 o'clock) from `late` (3) turns into
   phase 3.
4. **Cleanse** (`cleanse(s, k)`, called just BEFORE `rot` changes by `k`: the wheel's own turn in `advance`, and
   NUDGE). A wedge at position `p` crosses barrier `b` when, for some `j` in 1..|k|, `p + j = b` (k > 0) or
   `p - j + 1 = b` (k < 0), mod 12. A crossed wedge that is not sealed: every status to 0, block and kept block to 0,
   immunities and the guard flags cleared. DEFUSING BARRIER on: its BOMB, ARMED and DELAY buffs and its charge are
   removed. REGROWTH on and the wedge is the corp's: health + floor(max / 2), capped at max. Other buffs, powers and
   HARDWIRE stay. ANCHOR: no turn, no cleanse.
5. **Quarantine.** `bz.out` = the slots outlined this turn (shown all turn). In `advance`, after the wheel turned and
   the per-wedge resets (`bossTurn`): (a) every seal counts down 1; (b) each outlined slot not sealed gets
   `sl = life[phase] (+1 with LONG SEALS)`, except a wedge of yours when it is your last unsealed one; (c) the phase
   is read: 3 at `ph3` (3) corp wedges or fewer, 2 at `ph2` (6) or fewer, never lower than it was; entering phase 3
   sets `p3 = this turn`; (d) from phase 2 every sealed corp wedge heals `mend` (x2 with FAST MENDING) up to its max;
   (e) the next outline (`outline`): walk `QORD` (0 5 10 3 8 1 6 11 4 9 2 7, slots) from the cursor, skip a sealed
   slot, skip a wedge of yours if it would leave you no unsealed wedge, until `quar[phase]` are found (2 / 2 / 4, and
   6 from `late` turns into phase 3) or twelve slots were tried; the cursor moves past every slot looked at.
   `bossPlan(s, k)` = this outline and the next k-1 as the wheel stands (display only: phase 2 and 3 show three).
6. **SEALED** (`sl > 0`). It does not act (`activate` returns; JAM and buffs are not spent). No card and no assist
   can target it (`canPlay`, `canAssist`). `reachOf`, `targets`, `hayTargets`, BACKDOOR, PREDATOR's target and
   "your weakest wedge" skip it: an action reaches the next wedge past it. It never breaks (`brk` returns). Under all
   of that sits a net: `play`, `resolve` and `advance` save every sealed wedge at their start (`freeze`) and put it
   back at their end (`thaw`), so nothing changes on it: no tick, no decay, no new buff from the corp's script. The
   cleanse skips it.
7. **Order inside `advance` in a boss fight:** save sealed wedges, cleanse, turn the wheel, turn + 1, the per-wedge
   resets, put the sealed wedges back, `bossTurn` (step 5), save the wedges sealed now, TARGETING SUITE, enrage, the
   corp's buffs, the new hand, energy, DOSSIER CHIP, QUICK DRAW, put the sealed wedges back.
8. **Bench assists, any fight** (`newFight(..., {bench: [class, ...]})`, one use per entry; ignored in the guided
   fight). `canAssist(s, class, slot)`, `assist(s, class, slot)`, `assists(s)`. Free, not a card (no perk reads it, no
   turn counter moves). GUNNER: `asGun` (4) damage to a corp wedge, block first, EXPOSED counts, the wedge may break.
   SAPPER: the corp wedge holds a charge (`ch = asCharge` 6; one per wedge); in `resolve`, after the virus tick and
   the end-of-SEND-IT uniques and before OVERCHARGE, every charged corp wedge that is not sealed loses that much health
   (+EXPOSED; block does not stop it; event `perk` with id `AS_SAPPER`) and the charge is gone; a taken wedge loses
   its charge. HACKER: JAM +`asJam` (2) on a corp wedge not immune to JAM. FIXER: `asBlock` (4) block and kept block
   on a wedge of yours (0 under CORRODE). After an assist the BREACH queue is cleared, "just taken" is cleared on your
   wedges, and the outcome is checked, as after a NOW card. A golden step `{"assist":[class, slot], "digest": ...}`.
9. **Not in the engine (port side):** the Heat 100 retry raid after a lost boss fight, reading which sites are held,
   the map stickers, buying a used assist back at a shop.

## M. The street-end racks (v27): what changed against v26

Designer 2026-12-10 ("1: All, 2A": all five candidates, a seeded pick at campaign start). Data: `data/rack.json`,
`data/enemies.json` (tier `RACK`). Every number is a placeholder. **No new rule, no new card, no new state:** the digest
and the board row are unchanged, and a rack fight runs through sections A to J like any enemy.

1. **The enemies** (tier `RACK`, 10 health per corp wedge, enrage from turn 6, 6 yours / 6 corp; not in `RUN`, not in
   `ELITES`; `FW.RACKS` lists them in this order):
   - `isolation` ISOLATION UNIT: signature JAM (every corp wedge under a needle adds it), walls at slots 3 and 9
     (DEFEND, double health), 3 ATTACK, 1 HEAL.
   - `surgical` SURGICAL SUITE: signature MARK, power PREDATOR, 4 ATTACK, 1 DEFEND, 1 STATUS (holds MARK cards).
   - `dialysis` DIALYSIS LOOP: signature TOXIN, 3 ATTACK, 2 HEAL, 1 STATUS (holds TOXIN and VIRUS cards in turn).
   - `defib` DEFIB BANK: signature VIRUS; a TIME BOMB on its ATTACK wedges at slots 1, 5, 9 in turn; every third turn
     the wedge charged the turn before (slot 9) also holds TARGET ALL.
   - `sterile` STERILE FIELD: signature CORRODE, power STERILE, one THORNS card on each DEFEND (slots 1, 7) every turn.
2. **Which rack a street gets** (`rackOrder(seed)`, `rackOf(seed, street)`). At campaign start the set is shuffled once
   by the campaign seed: `r = {rng: imul(max(1, floor(seed)), 69069) | 0}`; `a = RACKS`; for `i` from 4 down to 1:
   `j = floor(rnd(r) * (i + 1))`, swap `a[i]` and `a[j]` (`rnd` is the engine's, section A). Street `n` (0-based, in the
   port's own street order) ends in `a[n % 5]`. `data/rack.json` carries the order for seeds 1 to 20 as a check.
3. **The prototype's run.** `runEnemies(family, elite, rack)` has a fourth fight when `rack` is a rack id;
   `runFight` reads `run.rack`. Without it nothing changed (three fights).
4. **Not in the engine (port side):** what a street is and its number, the rack's reward, anything the rack screen shows.

## N. The corp changes a wedge of yours: NULL and a forced HEAL (v28): what changed against v27

Designer 2026-12-10 (make SURGICAL SUITE and STERILE FIELD harder; DIALYSIS LOOP rotates TOXIN > one of your wedges
becomes a HEAL > a corp drain; STERILE FIELD makes one of your wedges a NULL wedge for a turn: a disabled type, not a
status, nothing cleanses it, the only counter is to change the wedge's type again). Every number is a placeholder.
**The digest and the board row are unchanged** (the wedge field `sd` now also takes the value 5 and is used on your
wedges).

1. **A script entry on one of YOUR slots.** `[slot, mode]` with `mode` = `MEDIC` (HEAL), `WALLMODE`, `TURRET`,
   `SIGMODE` or `NULL`. In `corpBuffs` (section D, "the corp's buffs", after the per-wedge resets of `advance`): if the
   slot is yours and not sealed, `sd = SDV[mode]` (`MEDIC` 2, `TURRET` 3, `SIGMODE` 4, `NULL` 5, `WALLMODE` true) and
   `sr = 0`. If the corp owns that slot the entry is skipped (a mode is never pushed onto a corp wedge by the script).
   An `"N"` entry never carries a mode. Entries with a card on a slot that is yours are still skipped, as before.
2. **What it does.** `info` reads `sd` before anything else, on either side: the wedge ACTS as that type this turn, for
   its own side (a forced HEAL heals your wedges; TOXIN turns that into damage as always). Its own type `t` is kept; the
   state `CONVERTED` is reported. It ends in the next `advance` (the reset `sr > 0 ? sr-- : sd = false`), so it lasts
   your planning and one SEND IT.
3. **NULL** (`sd = 5`, `info.t = "NULL"`): `info.acts = 0`; `activate` returns right after marking the wedge done: no
   action, no event, JAM and buffs on it are not spent. It can still be hit, blocked for, healed and taken. It is not a
   status (`st` is untouched): HEAL, STERILE, the boss's cleanse and immunities do nothing to it.
4. **The counter.** `canPlay`: a mode card may be played on a wedge of yours that the corp changed even when it is the
   card of the wedge's own type (TURRET MODE on a NULL ATTACK wedge). `play0`, buff branch, first thing: a mode card
   on a wedge of yours with `sd` set clears `sd`; the card then does what it always does (the wedge acts as the card's
   type; SOLDER makes it permanent when the type differs). No other card ends it.
5. **The racks that use it** (`data/enemies.json`):
   - `dialysis`: 11 health; loop of six: TOXIN on its STATUS / your slot 6 a HEAL + VIRUS on its STATUS / its HEAL at
     slot 3 holds DRAIN + AMP / TOXIN / your slot 0 a HEAL + VIRUS / its HEAL at slot 9 holds DRAIN + AMP.
   - `sterile`: 13 health; from turn 3 one of your ATTACK slots is NULL every turn (0, 6, 0, then again), one more AMP
     a turn.
   - `surgical`: 13 health, one more AMP a turn (no new mechanic).
