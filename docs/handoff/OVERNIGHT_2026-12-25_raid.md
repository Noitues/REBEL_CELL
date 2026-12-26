# Morning report, 2026-12-26

**Open this:** https://claude.ai/artifact/L9S74BbP2xTHd25q6wZCfD (build J2.5; the TEST buttons jump to "After raid 2" and "Corp HQ")

## Done / not done
- Balance: done on the first count (26 of 100). After the fixes, new seeds gave **36 of 100**: a little too easy, both together 31%. Left alone, because the next rules change needs a new balance.
- Critics: done. Fun 7 / 6.5 / 5.5. Raids 8 to 8.5, growth 4.5. `docs/design/raid_breach/CRITICS_J2.md`
- Fix round: done, 31 points, no rules changed.
- Hand play: key moments only (map, raid posts, street, one fight lost on purpose, end screen). No whole campaign.
- Late: an app restart stopped the critics for about 5 hours.

## Questions, with my default
1. **Making a crew worth more than one runner.** Whoever takes a site stays locked there until after the next raid; pull-out early for extra Heat; helpers in fights grow with their level. Default: build all three together.
2. **The corp HQ needs the team:** a different runner for each stage. Default: yes, but as its own step after 1.
3. **Each boss puts its own card in your hand**, as TRIAGE does, so its rule is played and not only read. Default: yes, together with lower boss health.
4. **Credits have nothing to buy** while the HQ is whole and the crew full. Default: let credits buy an implant or remove a card at the HQ.
5. **Talents hardly change a raid.** Default: wait and see what 1 does, since the lock puts leveled people at the raided sites.

## Next
Question 1 first. It is the cause of most of the rest: one overloaded runner is why bosses need ten times the health.

---

# Overnight 2026-12-25, raid design session (confirmed by the designer: "Yes add them")

Goal: the joined campaign (netruns, raids, growth, five bosses) balanced, played by hand once, criticized, cleaned up.
Deliverable in the morning: the updated artifact link and the morning report at the top of this file.
In scope: J2.4 balance, browser play-through and bug fixes, artifact, fresh critics, ONE fix round (bugs, unclear text, confusing screens), recheck of the 25%, report.
Out of scope: version 13 (waits for the designer's playtest), new content, rule changes, Godot, merging or pushing port-campaign-b.
Order: balance -> browser play-through -> artifact -> critics -> fix round -> recheck, artifact -> report. If one blocks, skip to the next.
Stop rules: balance cannot reach 25% without changing a designer's rule -> stop tuning, write the choice up, go on. A step stalled 2 h -> report it. Any critic point that changes a rule or adds content -> a question, not a change.
Resources: at most 4 node processes, one building agent at a time, D: only.
Decisions: default taken, logged as "OVERNIGHT default, designer to confirm" in DECISIONS; at most 7 questions in the morning.

## Log
- Evening: J2.1 to J2.3 merged (30d976645), balance running.
- About midnight: J2.4 merged (26 of 100), played by hand at the key moments, end screen bug fixed, link updated, three critics playing.
- 05:35: app restarted, critics had stopped at 00:09; resumed.
- 07:57: three critics done (fun 7 / 6.5 / 5.5), CRITICS_J2.md written; fix round part A done, critics' bugs and texts plus the recheck running.
- 11:40: fix round merged (c32e830ca), recheck 36 of 100, played in the browser, link updated, report written.
