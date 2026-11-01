# Playtest findings — <batch> · build <sha> · <date>

> Synthesised from <n> Claude playtest reports, their screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- <3–6 bullets: what most testers felt, where they got stuck, how far they got, the trend vs the previous batch>

| Metric | This batch | Previous (<batch or "none">) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | | |
| Furthest progress | | |
| Avg enjoyment (1–10) | | |
| Avg RNG fairness (1 fair – 5 cheated) | | |
| Bugs reported (deduplicated) | | |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|

Area = combat | city | screens | rules (docs/process/agent_rules). Confidence: confirmed (2+ testers
or clean steps) · single (one tester, plausible). GA1 (designer 2026-11-01): testers play through game
moves, never clicks or keys, so there is no input class: a listed move that did nothing (NOTHING CHANGED)
or was refused right after it was listed is a gameplay bug; its repro is the session's moves log
(`actions.log`: the `act` lines up to it). Clicks, keys and hit areas are checked by our own tools.

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|

## 6. What worked (keep)

- <things several testers liked, with who>

## 7. Proposed actions

1. Slice items (bugs P1 first, then clarity by tester count): <IDs>
2. Checkpoint items for the designer: <IDs, each phrased as a question with options>
3. Next batch: <mix, focus or persona changes to confirm fixes or probe gaps>
