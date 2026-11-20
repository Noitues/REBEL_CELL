# SESSIONS — who owns what (the orchestrator keeps this current)

The 2026-11-18 review counted ~81 designer prompts spent relaying between sessions or asking which one was live
("Stop sending things to the old art-pass", "find the latest currently active session", two sessions both titled
"Resume per HANDOFF.md"). Rules:
- **One live session per role.** Before a role moves to a new session, the old one is marked RETIRED here and archived.
- **Address sessions by `local_` id only**, never by title (titles collide).
- **The designer talks to each session only about its own charter.** Cross-session traffic goes through the
  orchestrator: it writes the mailbox entry and sends a one-line ping ("B-092 in MAILBOX_TO_ART @ <sha>").
- A session that finds work outside its charter writes it as `NEXT:` for the orchestrator; it does not do it.
- Design labs and critic loops output a **decision document**, not code on a shared branch.

| Role | Session id (`local_…`) | Title | Checkout / branch | Owns | Must not touch | Status |
|---|---|---|---|---|---|---|
| Orchestrator (build) | local_2eb561a3-eb47-468b-9682-e5586ec173d0 (interim, tooling rollout) | Rebel Cell development analysis and optimization | D:/Godot/rebel_cell, main | merges, gates, DECISIONS, this file, cross-session mail | art direction | live 2026-11-20 |
| Port (Campaign B) | local_675ea8e1-d5ac-4cb6-9cf5-5c7e3f1632fd | REBEL_CELL Campaign B port | .claude/worktrees/port-campaign-b, port-b/* | the GDScript port of game-v2 rules | game-v2 prototype | live; main merged at 356dc673a |
| Prototype (rules) | local_67f81938-029b-4fb8-89ac-f37befffb9d1 | Rebel Cell Vertical Slice (title is stale: it is the browser-prototype PM) | .claude/worktrees/rebel-cell-combat-critic-91c106, game-v2 | tools/proto_web, balance | Godot views | live; main merged at e1a0e8944; tools/dev Python allowed (designer 2026-11-20) |
| Art pass | local_ee8b6ba4-2583-40e2-8d93-eb4e1d12879b (its docs say local_4dfa2e73…, stale) | HANDOFF_ARTPASS resume | D:/rc_art/art-pass (separate clone), art-pass | concepts, plates, look briefs, docs/concepts | game rules | live; tooling copied at 6d0a7fca (no full merge: 2,248 commits apart) |
| Look toolbox | | | D:/rc_art/godot_look | addons/rc_look modules + labs | screens, rules | |
| Design lab (when open) | | | throwaway branch | a decision doc | main, shared branches | |

The art-pass clone (D:/rc_art/art-pass -> D:/From_C_drive/rebel_cell/.git) has no `.claude/settings.json` or agents, so
none of this repo's hooks ran there (it produced ~280 of the unguarded Opus spawns). Copy `.claude/settings.json`,
`.claude/agents/` and `tools/hooks/` into that clone, or merge main into art-pass.
