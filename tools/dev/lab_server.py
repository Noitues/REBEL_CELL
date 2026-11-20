"""Lab capture server: ONE quiet windowed Godot per worktree that keeps a lab scene loaded and answers captures.

A cold windowed lab launch costs the engine start, the import check and the scene build every time (the city lab:
tens of seconds). This keeps one Godot (tools/dev/lab_server.tscn) running per worktree; a warm capture costs only
the frames it waits.

    python tools/dev/lab_server.py start  [--idle 600]
    python tools/dev/lab_server.py capture --scene res://tools/city/city_lab.tscn --pose solace:grid \
        [--seed 7] [--size 1280x720] [--frames 40] [--zoom 300] [--at X,Y] [--position X,Y,Z] [--rotation X,Y,Z]
        [--look-at X,Y,Z] [--fov 50] [--camera-json '{...}'] [--out D:/rc_tmp/x.png] [--arg --network=0 ...]
    python tools/dev/lab_server.py perf --scene ... --pose ... [--measure 240] [--budget-ms 16.7]   (-> LAB_PERF)
    python tools/dev/lab_server.py motion --scene ... --pose ... [--every 6] [--count 12] [--out x.png]  (-> LAB_MOTION)
    python tools/dev/lab_server.py status
    python tools/dev/lab_server.py stop

`capture` starts the server when none is live, blocks, and prints `LAB_CAPTURE <png> queue_ms= render_ms= total_ms=`.
Exit codes: 0 ok, 1 request error (the reply's message is printed), 2 refused / bad arguments, 124 timeout.

IPC is a request-file folder (D:/rc_tmp/lab_server/<worktree key>/req): the client writes <id>.req.json via a tmp
file and a rename, the server answers <id>.resp.json the same way. Chosen over localhost TCP because it needs no
port (no clash between worktrees, no firewall prompt), survives either side restarting, can be inspected by hand,
and a rename is atomic on NTFS; polling every 50 ms costs nothing next to a frame wait.

Quiet-window mechanics come from tools/run_windowed.py (override.cfg with no_focus + Dummy audio while Godot starts,
--audio-driver Dummy, REBEL_CELL_QUIET_WINDOW=1) and, like it, the tool refuses the main checkout. The override.cfg is
released as soon as the server answers ready (Godot reads it only at start-up).

Safety: state (pid, process creation time, folders) lives in D:/rc_tmp/lab_server/<key>/state.json. `stop` asks the
server to quit, and only then kills the recorded PID, after checking on the same process handle that it is still a
godot executable created at the recorded time. No other Godot is ever touched. The server quits by itself after
--idle seconds without a request (default 600).

Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import time
import uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import run_windowed  # noqa: E402

SCENE = "res://tools/dev/lab_server.tscn"
IDLE_DEFAULT_S = 600.0
START_TIMEOUT_S = 240.0
CAPTURE_TIMEOUT_S = 300.0
STOP_TIMEOUT_S = 20.0
PING_TIMEOUT_S = 10.0
POLL_S = 0.02

# Mirrors tools/dev/lab_request.gd (both tested).
CMDS = ("capture", "perf", "motion", "ping", "quit")
SCENE_CMDS = ("capture", "perf", "motion")
KEYS = ("id", "cmd", "scene", "seed", "size", "args", "camera", "frames", "out", "sent_ms", "ready_timeout_s",
        "measure", "every", "count")
# name -> (min, max) for the perf / motion integers
RANGES = {"measure": (10, 5000), "every": (1, 600), "count": (2, 64)}
CAMERA_KEYS = ("pose", "at", "zoom", "position", "rotation_deg", "look_at", "fov")
FRAMES_MAX = 10000
SIZE_MIN, SIZE_MAX = 16, 8192
READY_TIMEOUT_MAX = 600.0
ID_RE = re.compile(r"^[A-Za-z0-9_-]{1,64}$")


# ---------------------------------------------------------------- requests (pure, tested)

def _num(v) -> bool:
    return isinstance(v, (int, float)) and not isinstance(v, bool) and v == v and abs(v) != float("inf")


def _int(v) -> bool:
    return _num(v) and float(v) == round(float(v))


def _vec(v, n: int) -> bool:
    return isinstance(v, list) and len(v) == n and all(_num(x) for x in v)


def validate_request(d) -> str:
    """'' when `d` is a valid request, else the error message (the same rules as lab_request.gd)."""
    if not isinstance(d, dict):
        return "request must be a JSON object"
    for k in d:
        if k not in KEYS:
            return "unknown field '%s'" % k
    if not isinstance(d.get("id"), str) or not ID_RE.match(d["id"]):
        return "id must be 1-64 chars of A-Z a-z 0-9 _ -"
    cmd = d.get("cmd", "capture")
    if cmd not in CMDS:
        return "cmd must be one of %s" % list(CMDS)
    if "sent_ms" in d and not _num(d["sent_ms"]):
        return "sent_ms must be a number"
    if cmd not in SCENE_CMDS:
        return ""
    sc = d.get("scene")
    if not isinstance(sc, str) or not sc.startswith("res://") or not sc.endswith((".tscn", ".scn")):
        return "scene must be a res:// path to a .tscn or .scn"
    if "seed" in d and (not _int(d["seed"]) or d["seed"] < 0):
        return "seed must be a non-negative integer"
    if "size" in d:
        s = d["size"]
        if not (isinstance(s, list) and len(s) == 2 and all(_int(x) and SIZE_MIN <= x <= SIZE_MAX for x in s)):
            return "size must be [w, h], integers %d-%d" % (SIZE_MIN, SIZE_MAX)
    if "frames" in d and (not _int(d["frames"]) or not 0 <= d["frames"] <= FRAMES_MAX):
        return "frames must be an integer 0-%d" % FRAMES_MAX
    if "args" in d:
        if not isinstance(d["args"], list):
            return "args must be a list of strings"
        if not all(isinstance(a, str) and a.startswith("--") for a in d["args"]):
            return "args entries must be strings starting with --"
    if "camera" in d:
        c = d["camera"]
        if not isinstance(c, dict):
            return "camera must be an object"
        for k in c:
            if k not in CAMERA_KEYS:
                return "unknown camera field '%s'" % k
        if "pose" in c and not isinstance(c["pose"], str):
            return "camera.pose must be a string"
        for k in ("zoom", "fov"):
            if k in c and (not _num(c[k]) or c[k] <= 0):
                return "camera.%s must be a positive number" % k
        if "at" in c and not _vec(c["at"], 2):
            return "camera.at must be [x, y]"
        for k in ("position", "rotation_deg", "look_at"):
            if k in c and not _vec(c[k], 3):
                return "camera.%s must be [x, y, z]" % k
    if "out" in d:
        o = d["out"]
        if not isinstance(o, str) or not o.endswith(".png") or not os.path.isabs(o) or o.startswith(("res://", "user://")):
            return "out must be an absolute file path ending in .png"
    if "ready_timeout_s" in d and (not _num(d["ready_timeout_s"]) or not 0 < d["ready_timeout_s"] <= READY_TIMEOUT_MAX):
        return "ready_timeout_s must be a number in (0, %d]" % READY_TIMEOUT_MAX
    for k, (lo, hi) in RANGES.items():
        if k in d and (not _int(d[k]) or not lo <= d[k] <= hi):
            return "%s must be an integer %d-%d" % (k, lo, hi)
    return ""


def _floats(text: str, n: int, name: str) -> list[float]:
    parts = [p for p in re.split(r"[,\s]+", text.strip()) if p]
    if len(parts) != n:
        raise ValueError("%s needs %d numbers, got %r" % (name, n, text))
    try:
        return [float(p) for p in parts]
    except ValueError:
        raise ValueError("%s needs numbers, got %r" % (name, text)) from None


def parse_size(text: str) -> list[int]:
    m = re.fullmatch(r"\s*(\d+)\s*[xX,]\s*(\d+)\s*", text or "")
    if not m:
        raise ValueError("size must be WxH, got %r" % text)
    return [int(m.group(1)), int(m.group(2))]


def build_request(a, rid: str | None = None) -> dict:
    """The capture request for parsed CLI args `a` (raises ValueError on a malformed value or request)."""
    req: dict = {"id": rid or new_id(), "cmd": getattr(a, "cmd", "capture") or "capture", "scene": a.scene,
                 "frames": a.frames}
    for k in RANGES:
        if getattr(a, k, None) is not None:
            req[k] = getattr(a, k)
    if a.seed is not None:
        req["seed"] = a.seed
    if a.size:
        req["size"] = parse_size(a.size)
    if a.arg:
        req["args"] = list(a.arg)
    cam: dict = {}
    if a.camera_json:
        try:
            cam = json.loads(a.camera_json)
        except json.JSONDecodeError as e:
            raise ValueError("camera-json: %s" % e) from None
        if not isinstance(cam, dict):
            raise ValueError("camera-json must be an object")
    if a.pose:
        cam["pose"] = a.pose
    if a.zoom is not None:
        cam["zoom"] = a.zoom
    if a.fov is not None:
        cam["fov"] = a.fov
    if a.at:
        cam["at"] = _floats(a.at, 2, "at")
    if a.position:
        cam["position"] = _floats(a.position, 3, "position")
    if a.rotation:
        cam["rotation_deg"] = _floats(a.rotation, 3, "rotation")
    if a.look_at:
        cam["look_at"] = _floats(a.look_at, 3, "look-at")
    if cam:
        req["camera"] = cam
    if getattr(a, "out", None):
        req["out"] = str(Path(a.out).resolve()).replace("\\", "/")
    if a.ready_timeout is not None:
        req["ready_timeout_s"] = a.ready_timeout
    err = validate_request(req)
    if err:
        raise ValueError(err)
    return req


def format_perf(r: dict, budget_ms: float, total_ms: float, start_ms: float) -> str:
    """The LAB_PERF line for a perf reply; verdict OVER when the GPU or frame p95 exceeds the budget."""
    g, f, c = r["gpu_ms"], r["frame_ms"], r["cpu_ms"]
    worst = max(g["p95"], f["p95"])
    return ("LAB_PERF frames=%d size=%dx%d gpu_ms p50=%.2f p95=%.2f max=%.2f | frame_ms p50=%.2f p95=%.2f max=%.2f | "
            "cpu_ms p95=%.2f | draws=%.0f prims=%.0f vram_mb=%.0f | budget=%.1f %s | reused_scene=%s total_ms=%.0f "
            "start_ms=%.0f" % (r["measured"], r["size"][0], r["size"][1], g["p50"], g["p95"], g["max"], f["p50"],
                               f["p95"], f["max"], c["p95"], r["draws"], r["prims"], r["vram_mb"], budget_ms,
                               "OVER" if worst > budget_ms else "OK", r.get("reused"), total_ms, start_ms))


def new_id() -> str:
    # Sortable (the server takes the oldest first), unique across clients.
    return "%013d_%s" % (int(time.time() * 1000), uuid.uuid4().hex[:8])


# ---------------------------------------------------------------- state

def worktree_root(project: str | None) -> Path:
    if project:
        return Path(project).resolve()
    out = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, cwd=os.getcwd())
    if out.returncode != 0:
        sys.exit("lab_server: not inside a git worktree (or pass --project)")
    return Path(out.stdout.strip()).resolve()


def state_base() -> Path:
    base = os.environ.get("RC_LAB_SERVER_DIR")
    if base:
        return Path(base)
    return Path("D:/rc_tmp/lab_server") if Path("D:/rc_tmp").is_dir() else Path(os.environ.get("TEMP", "/tmp")) / "rc_lab_server"


def state_key(project: Path) -> str:
    """Per-worktree key: the folder name plus a hash of the normalized full path."""
    norm = os.path.normcase(os.path.normpath(str(project)))
    name = re.sub(r"[^A-Za-z0-9_.-]", "_", project.name)[:48]
    return "%s_%s" % (name, hashlib.sha1(norm.encode("utf-8")).hexdigest()[:10])


class Paths:
    def __init__(self, project: Path):
        self.project = project
        self.home = state_base() / state_key(project)
        self.state = self.home / "state.json"
        self.req = self.home / "req"
        self.out = self.home / "out"
        self.log = self.home / "godot.log"

    def ready(self) -> Path:
        return self.req / "ready.json"


def read_state(p: Paths) -> dict | None:
    try:
        return json.loads(p.state.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None


def write_state(p: Paths, st: dict) -> None:
    tmp = p.state.with_suffix(".tmp")
    tmp.write_text(json.dumps(st, indent=1), encoding="utf-8")
    os.replace(tmp, p.state)


# ---------------------------------------------------------------- processes (own PID only)

def proc_identity(pid: int) -> tuple[int, str] | None:
    """(creation time as a FILETIME int, executable base name) of a live process, or None."""
    if os.name != "nt":
        return None
    import ctypes
    from ctypes import wintypes
    k32 = ctypes.windll.kernel32
    h = k32.OpenProcess(0x1000, False, pid)  # PROCESS_QUERY_LIMITED_INFORMATION
    if not h:
        return None
    try:
        return _identity_of(h)
    finally:
        k32.CloseHandle(h)


def _identity_of(h) -> tuple[int, str] | None:
    import ctypes
    from ctypes import wintypes
    k32 = ctypes.windll.kernel32
    code = wintypes.DWORD()
    if not k32.GetExitCodeProcess(h, ctypes.byref(code)) or code.value != 259:  # STILL_ACTIVE
        return None
    c, e, kt, ut = (wintypes.FILETIME() for _ in range(4))
    if not k32.GetProcessTimes(h, ctypes.byref(c), ctypes.byref(e), ctypes.byref(kt), ctypes.byref(ut)):
        return None
    created = (c.dwHighDateTime << 32) | c.dwLowDateTime
    buf = ctypes.create_unicode_buffer(1024)
    size = wintypes.DWORD(1024)
    if not k32.QueryFullProcessImageNameW(h, 0, buf, ctypes.byref(size)):
        return None
    return created, Path(buf.value).name


def is_ours(st: dict | None, ident: tuple[int, str] | None) -> bool:
    """Whether a live process identity matches the recorded server: a godot executable created at the recorded time."""
    if not st or not ident:
        return False
    created, exe = ident
    return exe.lower().startswith("godot") and int(st.get("created", -1)) == created


def server_alive(st: dict | None) -> bool:
    return bool(st) and is_ours(st, proc_identity(int(st.get("pid", 0))))


def kill_own(st: dict) -> str:
    """Kills the recorded server only after re-checking its identity on the same handle. Returns what happened."""
    if os.name != "nt":
        return "not windows"
    import ctypes
    k32 = ctypes.windll.kernel32
    pid = int(st["pid"])
    h = k32.OpenProcess(0x1000 | 0x0001, False, pid)  # QUERY_LIMITED_INFORMATION | TERMINATE
    if not h:
        return "gone"
    try:
        ident = _identity_of(h)
        if ident is None:
            return "gone"
        if not is_ours(st, ident):
            return "pid %d is not our server (%s); left alone" % (pid, ident[1])
        if not k32.TerminateProcess(h, 1):
            return "TerminateProcess failed"
        k32.WaitForSingleObject(h, 10000)
        return "killed"
    finally:
        k32.CloseHandle(h)


# ---------------------------------------------------------------- IPC

def send(p: Paths, req: dict, timeout: float) -> dict | None:
    """Writes the request (tmp + rename) and waits for its reply, at most `timeout` seconds. None on timeout."""
    req = dict(req)
    req["sent_ms"] = time.time() * 1000.0
    p.req.mkdir(parents=True, exist_ok=True)
    tmp = p.req / (req["id"] + ".req.tmp")
    tmp.write_text(json.dumps(req), encoding="utf-8")
    os.replace(tmp, p.req / (req["id"] + ".req.json"))
    resp = p.req / (req["id"] + ".resp.json")
    deadline = time.monotonic() + timeout
    st = read_state(p)
    next_check = time.monotonic() + 1.0
    while time.monotonic() < deadline:
        if resp.exists():
            try:
                data = json.loads(resp.read_text(encoding="utf-8"))
            except (OSError, ValueError):
                time.sleep(POLL_S)
                continue
            resp.unlink(missing_ok=True)
            return data
        if time.monotonic() > next_check:  # a dead server never answers: stop waiting
            next_check = time.monotonic() + 1.0
            if not server_alive(st):
                (p.req / (req["id"] + ".req.json")).unlink(missing_ok=True)
                return {"ok": False, "error": "server exited (log %s)" % p.log}
        time.sleep(POLL_S)
    (p.req / (req["id"] + ".req.json")).unlink(missing_ok=True)
    return None


def cleanup_stale(p: Paths) -> None:
    """Drops a dead server's state, its ready marker and stale requests (never touches a process)."""
    p.state.unlink(missing_ok=True)
    p.ready().unlink(missing_ok=True)
    if p.req.is_dir():
        for f in p.req.iterdir():
            if f.suffix in (".json", ".tmp"):
                f.unlink(missing_ok=True)


def start(p: Paths, godot: str, idle: float, timeout: float, allow_main: bool) -> tuple[dict, float, bool]:
    """Returns (state, seconds, reused). Exits on refusal or a failed start."""
    if not (p.project / "project.godot").exists():
        sys.exit("lab_server: no project.godot in %s" % p.project)
    if run_windowed.is_main_checkout(p.project) and not allow_main:
        sys.exit("lab_server: %s is the main checkout; run in a git worktree or a copy" % p.project)
    t0 = time.monotonic()
    st = read_state(p)
    if server_alive(st):
        return st, time.monotonic() - t0, True
    if st:
        cleanup_stale(p)
    p.req.mkdir(parents=True, exist_ok=True)
    p.out.mkdir(parents=True, exist_ok=True)
    p.ready().unlink(missing_ok=True)
    lock = run_windowed.acquire(p.project)
    try:
        env = dict(os.environ)
        env[run_windowed.ENV_FLAG] = "1"
        cmd = [godot, "--path", str(p.project), "--audio-driver", "Dummy", SCENE, "--",
               "--dir=" + str(p.req).replace("\\", "/"), "--out_dir=" + str(p.out).replace("\\", "/"), "--idle=%g" % idle]
        flags = 0
        if os.name == "nt":  # outlive this client: own process group, no console, out of the caller's job if allowed
            flags = 0x00000008 | 0x00000200  # DETACHED_PROCESS | CREATE_NEW_PROCESS_GROUP
        log = open(p.log, "w", encoding="utf-8", errors="replace")
        try:
            try:
                proc = subprocess.Popen(cmd, cwd=str(p.project), stdout=log, stderr=subprocess.STDOUT,
                                        stdin=subprocess.DEVNULL, env=env, creationflags=flags | 0x01000000)
            except OSError:  # CREATE_BREAKAWAY_FROM_JOB refused
                proc = subprocess.Popen(cmd, cwd=str(p.project), stdout=log, stderr=subprocess.STDOUT,
                                        stdin=subprocess.DEVNULL, env=env, creationflags=flags)
        finally:
            log.close()
        ident = proc_identity(proc.pid)
        if ident is None:
            sys.exit("lab_server: godot exited at once (log %s)" % p.log)
        st = {"pid": proc.pid, "created": ident[0], "exe": ident[1], "project": str(p.project), "req": str(p.req),
              "out": str(p.out), "log": str(p.log), "started": time.time(), "idle_s": idle}
        write_state(p, st)
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if p.ready().exists():
                return st, time.monotonic() - t0, False
            if proc.poll() is not None:
                p.state.unlink(missing_ok=True)
                sys.exit("lab_server: godot exited with %s before ready (log %s)" % (proc.returncode, p.log))
            time.sleep(0.05)
        print("lab_server: not ready after %.0f s; stopping it (log %s)" % (timeout, p.log))
        print("lab_server: " + kill_own(st))
        p.state.unlink(missing_ok=True)
        sys.exit(124)
    finally:
        run_windowed.release(p.project, lock)  # Godot read override.cfg at start-up; drop it now


def stop(p: Paths, timeout: float) -> str:
    st = read_state(p)
    if not st:
        return "no server recorded"
    if not server_alive(st):
        cleanup_stale(p)
        return "server pid %s already gone; state cleared" % st.get("pid")
    send(p, {"id": new_id(), "cmd": "quit"}, timeout=min(timeout, PING_TIMEOUT_S))
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline and server_alive(st):
        time.sleep(0.1)
    how = "quit" if not server_alive(st) else kill_own(st)
    cleanup_stale(p)
    return "server pid %s stopped (%s)" % (st["pid"], how)


# ---------------------------------------------------------------- CLI

def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--project", help="worktree folder (default: this git worktree)")
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--allow-main-checkout", action="store_true", help=argparse.SUPPRESS)
    sub = ap.add_subparsers(dest="cmd", required=True)
    for name in ("start",) + SCENE_CMDS:
        sp = sub.add_parser(name)
        sp.add_argument("--idle", type=float, default=float(os.environ.get("RC_LAB_IDLE_S", IDLE_DEFAULT_S)),
                        help="seconds without a request before the server quits (a new start only)")
        sp.add_argument("--start-timeout", type=float, default=START_TIMEOUT_S)
    for name in SCENE_CMDS:
        c = sub.choices[name]
        c.add_argument("--scene", required=True)
        c.add_argument("--seed", type=int)
        c.add_argument("--size", help="WxH")
        c.add_argument("--frames", type=int, default=30, help="settle frames before the capture / timing / first tile")
        c.add_argument("--pose")
        c.add_argument("--zoom", type=float)
        c.add_argument("--fov", type=float)
        c.add_argument("--at", help="X,Y (a lab's 2D point, e.g. the city lab's lot)")
        c.add_argument("--position", help="X,Y,Z")
        c.add_argument("--rotation", help="X,Y,Z degrees")
        c.add_argument("--look-at", help="X,Y,Z")
        c.add_argument("--camera-json")
        c.add_argument("--arg", action="append", help="an extra lab user arg (--k=v); repeat", default=[])
        c.add_argument("--ready-timeout", type=float)
        c.add_argument("--timeout", type=float, default=CAPTURE_TIMEOUT_S)
        if name != "perf":
            c.add_argument("--out", help="PNG path (default: the server's out folder)")
    sub.choices["perf"].add_argument("--measure", type=int, help="frames timed (default 240)")
    sub.choices["perf"].add_argument("--budget-ms", type=float, default=16.7, help="frame budget the p95 is compared to")
    sub.choices["motion"].add_argument("--every", type=int, help="frames between tiles (default 6)")
    sub.choices["motion"].add_argument("--count", type=int, help="tiles (default 12)")
    s = sub.add_parser("stop")
    s.add_argument("--timeout", type=float, default=STOP_TIMEOUT_S)
    sub.add_parser("status")
    # "--arg --network=0": let argparse take a value that starts with "--"
    raw = list(sys.argv[1:] if argv is None else argv)
    raw = [("--arg=" + raw[i + 1]) if t == "--arg" and i + 1 < len(raw) else t for i, t in enumerate(raw)
           if not (i > 0 and raw[i - 1] == "--arg")]
    a = ap.parse_args(raw)
    p = Paths(worktree_root(a.project))

    if a.cmd == "status":
        st = read_state(p)
        if not st:
            print("lab_server: none for %s" % p.project)
            return 1
        if not server_alive(st):
            print("lab_server: recorded pid %s is gone (stale state; start or stop clears it)" % st.get("pid"))
            return 1
        r = send(p, {"id": new_id(), "cmd": "ping"}, PING_TIMEOUT_S)
        up = time.time() - float(st.get("started", time.time()))
        print("lab_server: pid %s up %.0f s idle_s %s scene=%s answering=%s log=%s" % (
            st["pid"], up, st.get("idle_s"), (r or {}).get("scene_key", "?"), bool(r and r.get("ok")), st.get("log")))
        return 0 if r and r.get("ok") else 124
    if a.cmd == "stop":
        print("lab_server: " + stop(p, a.timeout))
        return 0
    if a.cmd in SCENE_CMDS:
        try:
            req = build_request(a)
        except ValueError as e:
            print("lab_server: bad request: %s" % e)
            return 2
    st, secs, reused = start(p, a.godot, a.idle, a.start_timeout, a.allow_main_checkout)
    print("lab_server: %s pid %s (%.1f s) log=%s" % ("reused" if reused else "started", st["pid"], secs, p.log))
    if a.cmd == "start":
        return 0
    t0 = time.monotonic()
    r = send(p, req, a.timeout)
    total = (time.monotonic() - t0) * 1000.0
    if r is None:
        print("lab_server: no reply after %.0f s (server pid %s, log %s)" % (a.timeout, st["pid"], p.log))
        return 124
    if not r.get("ok"):
        print("lab_server: error: %s" % r.get("error"))
        return 1
    start_ms = 0.0 if reused else secs * 1000.0
    if a.cmd == "perf":
        print(format_perf(r, a.budget_ms, total, start_ms))
        return 0
    if a.cmd == "motion":
        print("LAB_MOTION %s %dx%d tiles=%d every=%d cols=%d tile=%dx%d reused_scene=%s load_ms=%.0f render_ms=%.0f "
              "total_ms=%.0f start_ms=%.0f" % (r["png"], r["width"], r["height"], r["count"], r["every"], r["cols"],
                                              r["tile"][0], r["tile"][1], r.get("reused"), r.get("load_ms", -1),
                                              r.get("render_ms", -1), total, start_ms))
        return 0
    print("LAB_CAPTURE %s %dx%d reused_scene=%s queue_ms=%.0f load_ms=%.0f render_ms=%.0f total_ms=%.0f start_ms=%.0f" % (
        r["png"], r["width"], r["height"], r.get("reused"), r.get("queue_ms", -1), r.get("load_ms", -1),
        r.get("render_ms", -1), total, 0.0 if reused else secs * 1000.0))
    return 0


if __name__ == "__main__":
    sys.exit(main())
