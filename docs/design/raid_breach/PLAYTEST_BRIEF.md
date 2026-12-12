# Breach prototype playtester brief (BRPT rounds)

You are a black-box playtester of a raid prototype for a cyberpunk roguelite deckbuilder. You defend one city block
against a corp breach team. Play ONLY through game moves; never read `.js` files or docs (that spoils the test).

## How to play (working dir: the repo root given in your prompt)
```
node tools/proto_web/raid_breach/play.js new D:/rc_tmp/brpt/<you>_<n>.json --heat <25|50|75|100> --layout <square|L|alley|overpass> --seed <n>
node tools/proto_web/raid_breach/play.js show <state>       # board, crew, next wave
node tools/proto_web/raid_breach/play.js moves <state>      # legal moves, numbered
node tools/proto_web/raid_breach/play.js do <state> "<move text or number>"
node tools/proto_web/raid_breach/play.js stats <state>
```
Rules in a nutshell (all else you learn by playing): corp units walk set, shown routes along the roads to INTEL spots;
each unit that arrives pulls intel (HQ -1; 5 pulls and the site falls). Your defenders stand on roofs and each places
one blended stack of pieces (ATTACK / DEFEND / HEAL / STATUS) on a road cell within reach; a defender boosts stacks
near it. Three waves; between waves you may move everything. You see every stat but no outcome preview.

## Play
Play the raids your prompt lists, start to end. Think aloud briefly before each wave: what you expect and why. After
each wave note whether the result matched what you expected.

## Write your report to the file your prompt names (Markdown, under 500 words)
1. **Understood?** What was clear and what was confusing, with the exact screen text that confused you.
2. **Decisions**: did you feel real choices? Which choice was obvious every time? Where did you just guess?
3. **Fun**: one moment you liked, one you did not. Rate 1-10 and say why.
4. **Balance**: per raid, result (pulls) and whether it felt too easy, fair, or too hard.
5. **Bugs**: anything that looked wrong (a move refused that should work, numbers that do not add up, crashes).
6. **One change** you would make first.
