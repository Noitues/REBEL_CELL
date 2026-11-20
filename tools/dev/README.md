# tools/dev — agent-loop helpers (2026-11-18 workflow review)

Each tool is ONE plain command with literal arguments, so worktree isolation can verify it, the reading-rule hook never
fires, and no shell loop or `$TEMP` arithmetic is needed. They replace the shell shapes that failed most in the session
logs (Sept–Nov 2026, ~355k sub-agent turns):

| Instead of | Use | Failures it removes |
|---|---|---|
| `sleep 240; tail log`, `until grep ...; do sleep 5; done`, `timeout 595 bash -c 'sleep 590'` | `python tools/dev/wait_for.py --grep "tests=" --in <log>` | ~620 blocked sleeps, ~130 Monitor schema errors, ~350 agent-hours of polling |
| `cat <log>`, `tail -40 <log>` | `python tools/dev/logsum.py <log>` | ~320 reading-rule denials; log dumps into context |
| `QUICK=1 bash tools/precommit.sh --base main > "$TEMP/x/pc.log" 2>&1; echo $?; tail ...` | `python tools/dev/check.py pre` | most of the ~3,000 worktree-isolation refusals |
| `git add a b; QUICK=1 git commit -m ...; bash tools/precommit.sh ...` | `python tools/dev/check.py commit --pre -m "<msg>" a b` | compound-git refusals |
| `godot --headless --path . --import > "$TEMP/t/import.log" 2>&1` | `python tools/dev/check.py import` | `$TEMP` refusals |
| `Get-CimInstance Win32_Process ...`, `tasklist`, `Stop-Process` | `python tools/dev/godot_procs.py [--mine] [--kill-mine]` | ~1,000 process hunts; "Interfere With Workloads" denials |
| manual `du`, "running low on storage" | `python tools/dev/disk_doctor.py` (dry run; `--apply <what>`) | stale worktrees blocking the agent cap; 7 GB git garbage |
| hand-written conflict scripts for DECISIONS / manifest / strings | `python tools/git/merge_drivers.py install` (once per clone) | merge-wave conflict hours |
| — | `python tools/dev/session_miner.py --match rebel-cell --out r.json` | the data behind this table; re-run monthly |
| a cold `run_windowed.py` launch per lab capture | `python tools/dev/lab_server.py capture --scene <tscn> --pose <p>` | engine start + scene build on every frame grab |

Logs from `check.py` go to `D:/rc_tmp/checks/<worktree folder>/` (override with `RC_SCRATCH`). On this machine plain
`bash` in PowerShell is WSL's; `check.py` finds Git for Windows' bash next to git.

The project hooks in .claude/settings.json run through tools/hooks/run_hook.py (found from the cwd, then $CLAUDE_PROJECT_DIR): a stale project dir (removed worktree) used to make python exit 2, which blocks the tool call; now it falls back, or fails open.

## Lab capture server (`lab_server.py` + `lab_server.gd`)

One quiet windowed Godot per worktree that keeps a lab scene loaded, so a capture costs frames instead of a cold
launch. Same quiet-window mechanics as `tools/run_windowed.py` (shared code: no focus, Dummy audio, off screen,
override.cfg only while Godot starts) and the same main-checkout refusal.

    python tools/dev/lab_server.py capture --scene res://tools/city/city_lab.tscn --pose solace:grid --size 1280x720 --frames 40
    #  -> LAB_CAPTURE <png> 1280x720 reused_scene=True queue_ms= load_ms= render_ms= total_ms= start_ms=
    python tools/dev/lab_server.py status
    python tools/dev/lab_server.py stop          # always, before hand-back

- `capture` starts the server if none is live (`start` alone is idempotent), blocks (`--timeout`, default 300 s) and
  prints the PNG path and timings. Options: `--seed`, `--size WxH`, `--frames`, `--out <png>`, `--arg=--k=v` (repeat; a
  lab user arg), camera `--pose`, `--zoom`, `--at X,Y`, `--position X,Y,Z`, `--rotation X,Y,Z`, `--look-at X,Y,Z`,
  `--fov`, or `--camera-json '{...}'`. Exit 0 ok, 1 error reply, 2 refused / bad request, 124 timeout.
  PNGs default to `D:/rc_tmp/lab_server/<key>/out/<id>.png`; delete them when done.
- The scene is reused while scene + seed + args stay the same; a camera, size or frames change does not reload it.
- IPC: a request-file folder `D:/rc_tmp/lab_server/<worktree key>/req` (`<id>.req.json` / `<id>.resp.json`, tmp +
  rename). No port to clash between worktrees, no firewall prompt, either side can restart, inspectable by hand.
- State: `D:/rc_tmp/lab_server/<key>/state.json` (pid, process creation time, folders); Godot's log is `godot.log`
  there. `stop` asks the server to quit and only then kills the recorded PID, after checking (on the same process
  handle) that it is still a godot executable with the recorded creation time. No other Godot is touched. The server
  quits by itself after `--idle` seconds without a request (default 600, or `RC_LAB_IDLE_S`).
- A lab opts in with optional methods on its root (see `tools/city/city_lab.gd`): `lab_is_ready() -> bool`,
  `lab_set_camera(cam) -> String` (error or ""), `lab_capture() -> Image`, and reading its args from
  `get_meta("lab_args")` when `has_meta("lab_server")` (and then neither quitting nor walking a state list). Without
  them the root viewport is captured and the camera fields go to the active Camera3D / Camera2D. A lab that calls
  `get_tree().quit()` ends the server (the next capture starts a new one).
- Request rules: `lab_request.gd` and `validate_request` in `lab_server.py`, checked against one shared case table
  (`lab_request_cases.json`) by `test_dev_tools.py` (LabServer) and `tests/unit/test_lab_server_request.gd`.

### Frame cost and motion (same server, same scene and camera options)

    python tools/dev/lab_server.py perf --scene res://tools/city/city_lab.tscn --pose solace:grid --size 1280x720 --measure 240
    #  -> LAB_PERF frames=240 size=1280x720 gpu_ms p50= p95= max= | frame_ms p50= p95= max= | cpu_ms p95= | draws= prims= vram_mb= | budget=16.7 OK|OVER
    python tools/dev/lab_server.py motion --scene res://tools/city/city_lab.tscn --pose solace:raid --every 6 --count 12 --out D:/rc_tmp/m.png
    #  -> LAB_MOTION <png> WxH tiles=12 every=6 cols=4 tile=WxH ...

- `perf` times `--measure` frames after the settle `--frames`, uncapped with vsync off (restored after). GPU / CPU ms are
  RenderingServer's measured render times of the lab's viewport (`lab_viewport()` if the lab has it; city_lab returns its
  CityView3D) plus the root viewport; `frame_ms` is wall time between frames. Verdict OVER when the GPU or frame p95 is
  above `--budget-ms` (16.7). Use it on every look change: it is ~1-2 s warm. The quiet window is unfocused and off
  screen, so treat numbers as relative (before / after on this machine), not as a player's frame rate.
- `motion` grabs `--count` frames `--every` frames apart and tiles them row-major (left to right, top to bottom; at most
  3840 px wide) into one PNG, so animation can be judged from one still. Measured 2026-11-20 on city_lab: 12 tiles
  ~2.9 s warm; perf 1280x720 grid gpu p95 1.8 ms, netrun 1.7 ms, 1920x1080 grid 2.2 ms.
