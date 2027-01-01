# STATE rules prs1 (in progress)

Branch port-b/prs1 from e84a9b36b. Brief docs/handoff/playtest/briefs/PRS1.md.
- Done: items 1-3 rules (BStartConfigData + content/config/b_start_config.tres; BCampaignSession.paired / roll_start_pairs / roll_netrun_reward / _nr_move; BCampaignRaid.bot_records), DECISIONS "PRS1", tests test_prs1_start_reward_bots + test_prs1_screens, screens BStartPairs (start), BNetrunRewardView (nreward), HQ without RECRUIT door, jump / flow drivers skip the page.
- Gate: city mode only (`paired()`); golden / non-city campaigns keep the page's start.
- Left: capture sheet D:/rc_tmp/port_b/prs1/prs1_sheet.png (tools/b_capture/b_prs1_capture.tscn), final checks list from the brief.
