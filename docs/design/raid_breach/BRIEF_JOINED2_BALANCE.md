# Build brief: joined campaign J2.4 (balance)

**One sentence:** a strong netrun bot with a strong raid bot wins about one long campaign in four, and where it loses is spread over the whole campaign.

Works on J2.3 in `tools/proto_web/joined2/`. Designer, 2026-12-25: "balance it so strong netrun bot + strong raid bot wins a campaign about 25% of the time", "I want the campaign long." Plan: `CAMPAIGN_GROWTH_PLAN.md` section 7.

## Where it stands
Strong pair 100%, about 8 netruns, straight to the corp HQ at Heat 57. Simple bot: difficulty runs backwards (tier 1 the hardest). About 320 of 345 credits unspent. Twelve repairs undid three lost raids.

## Step 1: a bot that plans the campaign well
A win rate only means something if the bot chooses well when to go to the corp HQ, who runs, whom to spare for the raid, and what to buy. Give `camp_bot.js` a few plain policies (go to the HQ after 1, 2, 3, 4 or 5 tier 3 wins; spread levels or stack them; repair early or late; keep the best runner home or not) and use the best one at the numbers you end with. After every larger change of numbers check again that no other policy wins clearly more. A policy that wins by going early is a balance fault, not a bot fault.

## Step 2: numbers
| what | target |
| --- | --- |
| campaigns won, best policy, strong pair | 25%, accepted 20 to 30, on 100 or more fresh seeds not used for tuning |
| netruns a campaign, won ones | 10 to 14 on average, none under 8 |
| best moment for the corp HQ | after 3 or more tier 3 wins; going after 0 or 1 wins clearly less |
| raids seen in a won campaign | 3 or 4 on average |
| netruns lost, strong bot | rising by tier: some in tier 1 (about 2 to 5%), more in tier 2, most in tier 3; each about 1 to 2 people a campaign in all |
| simple bot | also rising by tier, tier 1 the easiest |
| where campaigns end | no single cause over half of the losses: crew gone, HQ gone at Heat 75, at 100, in raids after a failed HQ try |
| bosses | all five within about 15 points of each other in campaigns, not only with reference decks |
| classes | every class runs won campaigns; none wins its netruns 15 points less than the rest at the same tier |
| credits | at least two thirds of what is earned gets spent, and what to buy is a question: a whole lost raid cannot be repaired in one go |
| fights | the strong bot loses health in most streets of tier 2 and 3; no enemy wins more than a third of its fights against it |

If two targets fight each other, the order of the table decides.

## Levers, in this order
1. Enemy side: `STREET` by tier (health, damage, faster, elite), `BOSS` and a factor for each boss, `WAVE` by raid, evidence of a raid. Single enemies far off their neighbors.
2. Prices: `PRICE`, `REPAIR`, `RECRUITING`.
3. Health at the start of a street and healing on the way.

**Not to be changed** (designer's rules): one level a complete netrun, Heat 7/8/10/12, raids at 25/50/75/100, what opens tier 2, tier 3 and the HQ, one boss ability off for each tier 3 win, 10% for staying behind, HQ loss 10/30/60/100% at full evidence, a lost runner is lost with everything, no extra boss strength after a failed try, player cards, implants, talents, stickers and raid upgrades. No enemy ever looks at the player's build. If the first two rows of the table cannot be met without one of these, stop, say which, with the numbers: the designer decides.

## Also fix
- With a long netrun list the "Click one" line covers the corp HQ entry (`D:/rc_tmp/j23/s/autoclave_map.png`). The corp HQ stands first in the list once it is open.
- Every number shown to the player (hover, prices, forecast) follows the levers.

## Done when
1. The table above filled in: before, after, and the seeds. Tuning seeds and test seeds are apart; the test seeds are played once.
2. The same campaigns with the simple netrun bot and the quick raid bot, 40 or more, for the picture of a weaker player.
3. Per tier, raid, class, boss, enemy: the tables of the README made new. The sensitivity of the win rate to the strongest two levers.
4. `check.js` passes in about two minutes; golden fights that change because of a lever are listed, not silently recorded again. Neutral levers still give the old goldens.
5. README: every number changed, from what to what, and why.
6. Three won and three lost campaigns told in a few lines each, move by move at the level of the map, so a person can judge whether they read like a story worth playing.

Out of scope: new content, new rules, raid rules, Godot.
