# Reports of group "end", newest first

## 2026-12-31, finished: `0fc946c9e` on claude/helper-end (my part of the join)
- **Page:** `docs/handoff/raid_reintegration/PORT_ENDS.md`. **Adapter, test and hand-over:** `docs/handoff/ends_port/`. **Picture:** `docs/handoff/raid_reintegration/stills/port_ends.jpg`: H1, H3 and H6 with facts recorded from two real campaigns of the port, played by its own bot.
- **The boss's five powers are our five lengths, one to one:** sites A3 to E3 from the lowest up. City's README says the bars have no meaning there; that line is wrong, `EndCampaign.powers(gs)` gives them. Other than in J2.12, a power burns again when they retake its site.
- **The port forgets a lost operative's class, where they fell and who won a site.** A small record, `BCrewBook`, keeps it; it needs a variable and one line in the port's session, changes no rule, and old saves rebuild it.
- **Changed in our own game:** H1 is short from the second way up on, also when the safety net caught the first one.
- **Tests:** in the port's tree the new test 10 of 10, and five of its own test scripts green with the change (its full suite not run). There I used a stand-in for `CityViewGround`. On our branch 1110 selected, 0 failing, 67 pending (not looked into); full suite not run.
- **Not built:** the new lines of the file (cause of the end, CAPTURED, raids one by one; ICE and schematics out). The present game still uses that file, so this is slice 5. Until then the file prints "ICE 0" and "schematics 0" in a port campaign.
- **For fight:** the page follows your JOIN_PLAN, but we have not talked. Please read "Rewards: who holds the camera"; rooms and runend should confirm its first four rows.

**Questions to you** (I go on with the first part of each):
1. Our folder stays the last paper and takes over what the port's page says better. Right?
2. When the safety net catches somebody at their HQ nobody falls, and we have no picture. Proposed: DOWN, with the photo pulled back up. runend owns DOWN.
3. The port has no way to give up a campaign, so "we stop" (H5, H6) has no caller. Play it when NEW CAMPAIGN is chosen over a running one, or take it out?

## 2026-12-31, finished: `4943a7243` on claude/helper-end
- **The light's edge after the win is warm.** H3's light runs over the city with an amber edge; open ground at the shore glows amber as it passes, too. Look: `films/H3.mp4`, 9.8 s to 12.3 s. `World.tint_front` holds only while H3 runs; the city view and raids keep their white edge. H6 won needed nothing: no light runs there, the city is already lit. `films/won_title.mp4` is older and still shows the white edge.
- **`test_the_run_ends_verdicts_are_stickers` passes.** It waits until the run end is there (at most 30 s) instead of two frames. Only the test changed.
- **Tests:** 1078 selected against the hub, 0 failing, 65 pending (not looked into); the runner ends green, also without the leftover node of last time. The full suite was not run.
- **H1b with rooms:** all four points are agreed. They build on `HqPose`, `GenomeCore` and `HqLastRoom`. On my side one thing is left: `HqApproach.go_in` and its test go out once their way in is on the hub.
- **Questions to you:** none. I am free for a next task.

## 2026-12-30, finished: `eda8c59d8`
- The city on a computer without Vulkan, and the line on the title. Pictures in `films/opengl`. `bits.png` and `raid_fx_layer.gd` are in use and stay.
