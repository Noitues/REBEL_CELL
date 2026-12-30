# G5: MARKET, REPAIR, RECRUIT, 0.5 s
Sheet: `G5_market.jpg`.

## 1. Idea
The market is what the hand holds when it does not hold people. The player never leaves the city, and sees each purchase arrive where it counts: at the HQ, in the hand, on a face.

## 2. From and to
- **From:** city view at REST or PICKED, crew in the hand.
- **To:** goods in the hand, money beside the tab. Click a good to buy, Tab to go back.
- **Carries across:** the city, untouched, and the three places of the hand.

## 3. Today
`_build_hq_page` rebuilds the page: the card hand swaps for one recruit photo and a row of next-run boosts, with a column of unlocks beside it (`screen_hq_black_market.jpg`, older capture). Repair is under DEFENCE. Buying changes a number at the top; nothing arrives anywhere.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.10 | Photos drop out of the bottom, 0.02 s apart | still, all through | Hand | none | none | Pink line slides to MARKET | City |
| 2 | 0.08-0.25 | Goods come up in the same places; money appears | still | Goods, then money | City -10 % | none | Money, lime | City, Heat |
| 3 | hover | Good lifts 22 px; pencil rings what it would change: HQ, one of the crew, the hand | still | Card, then the ring | none | none | Yellow loop, drawn in 0.15 s | Rest |
| 4 | 0.00-0.30 | Bought: the card flies there | still | Card | none | none | Loop peels as it lands | Other goods |
| 5 | 0.30-0.50 | It arrives. **Repair:** one bar lights. **Recruit:** the card turns over, a face; hand goes back to SEND, new photo last. **Implant:** the photo flashes | still | Place of arrival | HQ glows one beat | One ring, 0.2 s | Money ticks down | City |

**Too little money:** the price has a red slash, the card does not lift.

## 5. Repeats and skips
After most runs, so up to 24 times a campaign; often two or three purchases. Repair can be pressed again at once: each press counts, the flights overlap. Nothing asks "are you sure?"; a purchase that makes nothing worse needs no guard. Reduce motion: goods, bar and money in place on the next frame.
A picked site and a sent photo stay picked while shopping.
**Panels** (Esc, H, C): what was bought is bought, the flight ends at once; closing gives the same hand back.

## 6. Build list
**UI AND MARKS**
- MUST 1. One hand with two contents, SEND (people) and MARKET; same places, same size, same keys (1 to 5, Tab).
- MUST 2. Goods as cards with sign, word and price; the target ring on hover.
- MUST 3. Arrival at the thing changed, driven by the result the rules return, not by the click.

**DATA**
- MUST 4. Repair moves here from DEFENCE; boosts and unlocks leave this screen (see 7).
- NICE: more than five goods: the hand shifts by one place per wheel tick.

Reused: hand, pencil, HQ bars, `RaidSticker`.

## 7. Open rule questions
1. What is sold? *Default: repair, recruit, implant and what the browser build sells; the profile's unlocks go to the title.*
2. Prices and how much one repair mends. *Default: today's config; the $50, $80, $60 and one bar on the sheet are placeholders.*
3. Is the recruit seen before it is paid for? *Default: yes on hover, as today.*
4. Do repair and recruit belong here, now that HQ and CREW are panels? *Default: yes. The panels inform in every mode; money is spent only here.*
5. Can one shop just before a raid? *Default: only between runs, never in "raid at hand".*

## 8. Checks for a stranger
1. After Tab: what can I buy and what do I have?
2. Hovering repair: what will it change?
3. After buying: what changed, without looking at the money?
4. Three repairs pressed in one second all count.

## 9. Test entry
`city_view_lab.tscn -- --shots=mix,g5_market,g5_use,g5_done,g5_recruit,g5_poor`: as B1, HQ at 70 %, $200 ($40 for the last).
