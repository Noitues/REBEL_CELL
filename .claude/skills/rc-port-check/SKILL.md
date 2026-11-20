---
name: rc-port-check
description: Bring a look, layout or mechanic made outside Godot (Blender, Python/PIL, HTML/JS prototype) into Godot, or compare a Godot capture against a reference plate. Use before accepting any concept hand-off, plate, kit or prototype for porting, and for any parity / side-by-side / "match the plate" work.
---

# Port check

Read `docs/process/PORT_CONTRACT.md` first. In short: Godot owns geometry and camera; both sides read one parameter
file; procedural output has golden JSON; the reference has region bands; unreachable features are listed and ruled;
the look is proven in Godot before it is locked.

## Accepting a hand-off
Check the hand-off has items 1–6 of the contract. Missing items: reply with the list, do not start porting.

## Comparing a capture
1. Capture from a worktree, same seed, same camera as the plate's `_capture.json`, through the lab capture server
   (one warm quiet Godot; README "Lab capture server"):
   `python tools/dev/lab_server.py capture --scene <lab.tscn> --seed <n> --size WxH --pose <p> [--zoom/--at/--position ...] --out <dir>/capture.png`
   (prints `LAB_CAPTURE <png> ... total_ms=`). Iterate with more captures against the same server; run
   `python tools/dev/lab_server.py stop` when done. Labs without the server hooks (or Movie Maker sequences) still go
   through `python tools/run_windowed.py`.
2. `python tools/dev/parity_sheet.py --ref <plate.png> --test <capture.png> --mask <plate_id.png> --out <dir> --band mean=8,p99=40`
   (bands per region come from the contract; values are 0–255 luminance-weighted RGB differences).
3. Read `<dir>/parity.json` (verdict per region) and look at `<dir>/sheet.png` once. Report regions that fail with
   their numbers; never "looks close".
4. Two hours without a failing region improving: stop, report the top 3 gaps with crops (stall rule).

## Blender
Run Blender headless through `python tools/dev/blender_run.py --script <file.py> --log <log> -- <args>` (no MCP needed;
the Blender MCP was used ~10 times in two months and is often disconnected). Blender output is assets or `mood only` frames.
