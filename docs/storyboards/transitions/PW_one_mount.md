# PAUSE, HQ and CREW everywhere but on the title: one mount over the World
Plan of group "panels"; read from the code of the groups' branches on 2026-12-30, nothing here is built yet. Built on the hub after its next push.

## 1. One owner
`WorldPanels` lives beside the `World` for the whole session, not in a scene. It owns the one `PanelLayer`, so the three tabs are the same three tabs everywhere and cannot jump. A place says one line when it takes the screen, and nothing when it goes:

```gdscript
WorldPanels.here(self, &"city")                         # city, run, fight, raid or moving
WorldPanels.here(self, &"raid", hold)                   # hold: func(on: bool), only where the stopped tree is not enough
WorldPanels.facts(self, read)                           # optional: (mode) -> PanelFacts, as the raid has it
```

- **The last place that said it counts.** When it leaves the tree, the one before it counts again: a fight ends, the run is there.
- **Nobody said anything: no tabs, no keys.** So the title and its flight need no line and no exception.
- **`moving` is a flight.** What the pages say is what the place it came from said; the flight changes only that nothing can be chosen.
- **The old screens** (`hq_scene`, `netrun_scene`, `combat_scene`) call `here` in place of `PanelLayer.mount`. `RaidPanels` keeps the raid's facts and loses its own mount.

## 2. How a flight is held
Opening stops the tree and `GameClock`, as today. The World, its `CameraRun`, the rig of the street and every sequence below count `delta`, so they stand and go on from the same moment. A panel's key or tab is never a press that ends a flight; Esc opens PAUSE while something flies. The street goes on being built on its thread meanwhile.

| Place | Says | Held by |
|---|---|---|
| City view | `city` | the tree |
| Going down, coming up (`CityRunWay`, `World.descend`) | `moving` | the tree |
| Street of the run (`WorldRouteView`) | `run` | the tree |
| Way into and out of a room (`RoomPassage`) | `moving` | the tree |
| Room, fight's door (`RoomLock`) | `fight`; `run` in a room without a fight | the tree |
| Raid at hand (`RaidAtHandView`) | `city` | the tree |
| Raid (`RaidBoardView`) | `raid` | the tree **and** its own `hold` |
| Way to the posts, way back (`RaidOver`) | `moving` | the tree, **never** the board's `hold` |
| Run's end (`RunEndStage`) | `run` | the tree |
| Campaign's end (`HqEdge`, case file) | `city` | the tree |

## 3. What is missing
1. **No place lacks a `hold` of its own**: none of them runs on a clock the stopped tree does not reach. This is read, not measured; one test per place will show it.
2. **Every shader's `TIME` runs on** under a panel: smoke, water, cars and lamps would jump when it closes. **Mended:** `rc_time` takes off how long `GameClock` has stood (`clock_stood`, 0 where nobody sets it). No shader of the World, the raid board or the city view reads `TIME` past it.
3. **The raid board's `hold(false)` always switches the board on.** `RaidOver` and the way to the posts have switched it off themselves, so there the owner must not call it. Hence "never" above; nothing to change in the board.
4. **Under a cover** (`Fx.transitioning`) a key waits until the cover is gone, as today. Where an edge has no cover any more it opens at once.
5. **The World goes on being drawn** behind the photo. It could rest (`World.rest(on)`, its viewport not drawn anew). It saves work only; for group "world", not needed for this.

## 4. Proof
- One test: each place, open in the middle, wait, close: same pose, same second, then on to its end. One test: the tabs' place on the screen is the same in all of them, and there are none on the title.
- Film: HQ opened in the middle of the dive into the street, closed, and on.

## 5. Questions, each with my default
1. May the campaign's end open HQ? **Default:** yes, only to look at.
2. Do the tabs show during a flight? **Default:** yes, they stand still while the city moves.
