# Fight lab data

Read from the browser build of the four-wedge fight. Nothing is rendered; only Node runs.

- `RULES.md`: the fight's rules in words, with file and line.
- `fixtures/crew_facts.json`: `node tools/fight_lab/export_crew_facts.js <browser build folder> tools/fight_lab/fixtures`
  - `buff_cards`: id, name, cost, rarity, `words` (null where the build has none), `words_by_wedge_kind` (the card face, null where the build shows none).
  - `bench_help`: per class what it does, strength at levels 1 to 5, uses, rest, and whether the wedges on each side get it too.
  - `talents`, `implants`: id, name, class, street words, raid words, price.
  - `health_by_class`, `starting_deck`, `signature_card`, `levels`.
  - `time_marks`, `help_strokes`: not in the browser build.

## Fight recordings (`fixtures/solace_*.json`)

`node tools/fight_lab/export_fights.js <browser build folder> tools/fight_lab/fixtures`

Whole fights of real netruns: `router`, `elite`, `server_rack` (won), `lost`, `boss` (AUTOCLAVE, lost). The build has no
player of its own here, so the recorder plays: free draw and energy cards first, then the card or help whose preview
is best, until none is better; then SEND IT. The exporter replays each log in a fresh copy of the build and both
digests (`fight_digest`, `game_digest`) must be the same.

File: `seed`, `jump`, `log` (the moves to replay), `enemy`, `enemy_name`, `tier`, `node`, `rule` (in words),
`signature_status`, `power`, `end` (result, turns, you, sides), `turns`.

A turn:
- `turn`, `turned_by` (places the wheel has turned), `enrage`, `energy`, `hand`, `draw_pile`, `discard_pile`
- `you`: `health` (the fight's 0 to 15) and `shields`
- `ring`: 12 wedges. `id` (0 to 11, stays with the wedge), `position` (place on the wheel), `side`, `kind`, `acts_as`,
  `health`, `max`, `block`, `statuses`, `buffs`, `acts` (how often this turn), `amount`, `adds_statuses`,
  `under_needle`, `sleeping`, `just_taken`, `reach` (wedge ids)
- `needles` (the wedges under them), `threats` (corp wedges under a needle), `reach_lines` (from, to)
- `helpers`: `who`, `cls`, `amount`, `uses_left`, `rests` (fights still resting)
- `preview_before_cards` and `preview` (after the cards): `health`, `shields`, `outcome`, `sides`, `yours`, `corp`,
  `wedge_health`
- `cards`: in order, `card` or `helper`, `on` (wedge id or null), `cost`
- `energy_left`, `send_it` (events in order), `health_after_send`
- `wheel`: `steps` the wheel then turned, `health_lost` while turning, `sides_after`. Absent on the last turn.
  A turn that the cards alone ended has no `send_it`.

An event of `send_it`: `type` (`act`; `skip` = jammed or arming; `tick` = virus; `perk` with `id`; `rule` = the enemy's
rule; `late` = a boss fight gone too long), `from` (wedge id or null), `side`, `late`, `health_lost`, `targets`,
`changes`.
- A target: `to`, `what` (damage, block, heal, status, virus, heal_turned_to_damage), `amount`, `blocked`, `killed`
  (the wedge was brought to 0), `flipped` (the side it went to, or null); where it happens `statuses`, `past_target`,
  `hurts_attacker`, `healed_by_block`.
- `changes`: what really differs after the event, per wedge: `side`, `health` [before, after], `block`, `statuses`.
