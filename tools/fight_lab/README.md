# Fight lab data

Read from the browser build of the four-wedge fight. Nothing is rendered; only Node runs.

- `RULES.md`: the fight's rules in words, with file and line.
- `fixtures/crew_facts.json`: `node tools/fight_lab/export_crew_facts.js <browser build folder> tools/fight_lab/fixtures`
  - `buff_cards`: id, name, cost, rarity, `words` (null where the build has none), `words_by_wedge_kind` (the card face, null where the build shows none).
  - `bench_help`: per class what it does, strength at levels 1 to 5, uses, rest, and whether the wedges on each side get it too.
  - `talents`, `implants`: id, name, class, street words, raid words, price.
  - `health_by_class`, `starting_deck`, `signature_card`, `levels`.
  - `time_marks`, `help_strokes`: not in the browser build.
