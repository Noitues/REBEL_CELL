"""Guarded launcher for headless solver runs (any `tools/**/_solver.gd` / `*_solver.gd` script).

On 2026-11-04 parallel proto_slice_solver runs used 57 + 11 + 5 GB, exhausted the 73 GB commit limit and crashed the
PC twice. Every solver run goes through this launcher; raw parallel `godot --headless -s ..._solver.gd` is not allowed
(CLAUDE.md "Solver runs"). What it enforces:

- at most --max-par solver processes at once (default 4, leaving cores free);
- a watchdog: a run whose private memory passes --kill-gb (default 12) is killed, the reason logged, the batch stopped;
- a Windows job object as the backstop between samples: Windows itself refuses a run more than kill-gb + 1 GB and the
  runs together more than --budget-gb, allows at most --max-par live runs, and kills every run if the launcher dies;
- runs start at below-normal priority so the PC stays usable;
- admission: a run starts only while (memory of running solver runs, each counted as at least its expected peak)
  + its own expected peak (--expect-gb, default 4; a job's "expect_gb") <= --budget-gb (default 32) and the system
  keeps >= --min-free-gb (default 16) of physical memory and of commit free after it; under 16 GB free at the start it
  refuses, and if free memory falls under half that mid-batch it kills the largest run and stops;
- it refuses to start while any solver process it did not start is running (another session's batch);
- it refuses to start while a trip marker from an earlier failure, or a RUNNING marker left by a crash or reboot,
  exists in D:/rc_tmp/solver_guard (read the marker, then pass --clear-trip once you have looked at why);
- no retries and no relaunch: a failure stops the batch and exits non-zero with the reason.

Single run:
    python tools/run_solver.py --log D:/rc_tmp/x/run.log --expect-gb 2 -- --path <project> \
        -s res://tools/proto_slice/proto_slice_solver.gd -- --fight=hard --seeds=10 --beam=3 --out=<file.json>
Batch (a JSON list of {"args": [...godot args...], "log": path, "expect_gb": float (optional)}):
    python tools/run_solver.py --jobs D:/rc_tmp/x/jobs.json
From Python: `import run_solver; run_solver.run_batch(jobs, ...)` (tools/ on sys.path); it raises GuardError.

Every run's memory is sampled (--sample-s, default 1 s) into <log>.mem.csv; the batch prints each run's peak and the
batch's total peak. Windows only (ctypes). Written as a file on purpose: never run Python from stdin on this machine.
"""
from __future__ import annotations

import argparse
import ctypes
import ctypes.wintypes as wt
import datetime
import json
import os
import subprocess
import sys
import time

GB = 1024 ** 3
GUARD_DIR = "D:/rc_tmp/solver_guard"
TRIP = os.path.join(GUARD_DIR, "TRIPPED.txt")
RUNNING = os.path.join(GUARD_DIR, "RUNNING.json")
SOLVER_MARK = "_solver.gd"
DEFAULTS = {"max_par": 4, "kill_gb": 12.0, "budget_gb": 32.0, "min_free_gb": 16.0, "expect_gb": 4.0, "sample_s": 1.0}


class GuardError(RuntimeError):
    """A guard refused or stopped the batch (the message says why)."""


# ------------------------------------------------------------------------------------------------ Windows memory
class _MemStatus(ctypes.Structure):
    _fields_ = [("dwLength", wt.DWORD), ("dwMemoryLoad", wt.DWORD), ("ullTotalPhys", ctypes.c_ulonglong),
                ("ullAvailPhys", ctypes.c_ulonglong), ("ullTotalPageFile", ctypes.c_ulonglong),
                ("ullAvailPageFile", ctypes.c_ulonglong), ("ullTotalVirtual", ctypes.c_ulonglong),
                ("ullAvailVirtual", ctypes.c_ulonglong), ("ullAvailExtendedVirtual", ctypes.c_ulonglong)]


class _ProcMem(ctypes.Structure):
    _fields_ = [("cb", wt.DWORD), ("PageFaultCount", wt.DWORD), ("PeakWorkingSetSize", ctypes.c_size_t),
                ("WorkingSetSize", ctypes.c_size_t), ("QuotaPeakPagedPoolUsage", ctypes.c_size_t),
                ("QuotaPagedPoolUsage", ctypes.c_size_t), ("QuotaPeakNonPagedPoolUsage", ctypes.c_size_t),
                ("QuotaNonPagedPoolUsage", ctypes.c_size_t), ("PagefileUsage", ctypes.c_size_t),
                ("PeakPagefileUsage", ctypes.c_size_t), ("PrivateUsage", ctypes.c_size_t)]


_k32 = ctypes.WinDLL("kernel32", use_last_error=True)
_psapi = ctypes.WinDLL("psapi", use_last_error=True)
_k32.OpenProcess.restype = wt.HANDLE
_PROCESS_QUERY = 0x1000 | 0x0010  # QUERY_LIMITED_INFORMATION | VM_READ


def system_free() -> tuple[float, float]:
    """(available physical GB, available commit GB)."""
    st = _MemStatus()
    st.dwLength = ctypes.sizeof(_MemStatus)
    _k32.GlobalMemoryStatusEx(ctypes.byref(st))
    return st.ullAvailPhys / GB, st.ullAvailPageFile / GB


def private_gb(pid: int) -> float:
    """A process's private (committed) memory in GB; 0 when it is gone."""
    h = _k32.OpenProcess(_PROCESS_QUERY, False, pid)
    if not h:
        return 0.0
    try:
        pm = _ProcMem()
        pm.cb = ctypes.sizeof(_ProcMem)
        if not _psapi.GetProcessMemoryInfo(h, ctypes.byref(pm), pm.cb):
            return 0.0
        return pm.PrivateUsage / GB
    finally:
        _k32.CloseHandle(h)


class _BasicLimit(ctypes.Structure):
    _fields_ = [("PerProcessUserTimeLimit", ctypes.c_int64), ("PerJobUserTimeLimit", ctypes.c_int64),
                ("LimitFlags", wt.DWORD), ("MinimumWorkingSetSize", ctypes.c_size_t),
                ("MaximumWorkingSetSize", ctypes.c_size_t), ("ActiveProcessLimit", wt.DWORD),
                ("Affinity", ctypes.c_size_t), ("PriorityClass", wt.DWORD), ("SchedulingClass", wt.DWORD)]


class _IoCounters(ctypes.Structure):
    _fields_ = [(n, ctypes.c_ulonglong) for n in ("r_ops", "w_ops", "o_ops", "r_bytes", "w_bytes", "o_bytes")]


class _ExtLimit(ctypes.Structure):
    _fields_ = [("BasicLimitInformation", _BasicLimit), ("IoInfo", _IoCounters),
                ("ProcessMemoryLimit", ctypes.c_size_t), ("JobMemoryLimit", ctypes.c_size_t),
                ("PeakProcessMemoryUsed", ctypes.c_size_t), ("PeakJobMemoryUsed", ctypes.c_size_t)]


_KILL_ON_JOB_CLOSE = 0x2000
_LIMIT_PROCESS_MEMORY = 0x100
_LIMIT_JOB_MEMORY = 0x200
_LIMIT_ACTIVE_PROCESS = 0x8
_k32.CreateJobObjectW.restype = wt.HANDLE


def make_job(per_process_gb: float, total_gb: float, max_procs: int) -> int:
    """A Windows job object the runs are put in: Windows itself refuses a run more than `per_process_gb` of commit and
    the runs together more than `total_gb` (a run that hits it fails its allocation and dies), allows at most
    `max_procs` live processes, and kills every run when the launcher exits for any reason (no orphans after a kill)."""
    job = _k32.CreateJobObjectW(None, None)
    if not job:
        raise GuardError("CreateJobObject failed (%d)" % ctypes.get_last_error())
    info = _ExtLimit()
    info.BasicLimitInformation.LimitFlags = (_KILL_ON_JOB_CLOSE | _LIMIT_PROCESS_MEMORY | _LIMIT_JOB_MEMORY
                                             | _LIMIT_ACTIVE_PROCESS)
    info.BasicLimitInformation.ActiveProcessLimit = max_procs
    info.ProcessMemoryLimit = int(per_process_gb * GB)
    info.JobMemoryLimit = int(total_gb * GB)
    if not _k32.SetInformationJobObject(job, 9, ctypes.byref(info), ctypes.sizeof(info)):
        raise GuardError("SetInformationJobObject failed (%d)" % ctypes.get_last_error())
    return job


def _assign(job: int, pid: int) -> None:
    h = _k32.OpenProcess(0x0001 | 0x0100, False, pid)  # PROCESS_TERMINATE | PROCESS_SET_QUOTA
    try:
        if not h or not _k32.AssignProcessToJobObject(job, h):
            raise GuardError("could not put pid %d in the guard job (%d)" % (pid, ctypes.get_last_error()))
    finally:
        if h:
            _k32.CloseHandle(h)


def solver_processes() -> list[tuple[int, str]]:
    """Every running process whose command line names a solver script: [(pid, command line)]."""
    ps = ("Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*%s*' -and $_.Name -like 'godot*' } | "
          "ForEach-Object { \"$($_.ProcessId)`t$($_.CommandLine)\" }" % SOLVER_MARK)
    out = subprocess.run(["powershell", "-NoProfile", "-NonInteractive", "-Command", ps], capture_output=True,
                         text=True, timeout=120).stdout
    found = []
    for line in out.splitlines():
        if "\t" in line:
            pid, cmd = line.split("\t", 1)
            found.append((int(pid), cmd))
    return found


# ------------------------------------------------------------------------------------------------ markers
def _now() -> str:
    return datetime.datetime.now().isoformat(timespec="seconds")


def _trip(reason: str) -> None:
    os.makedirs(GUARD_DIR, exist_ok=True)
    with open(TRIP, "a", encoding="utf-8") as f:
        f.write("%s %s\n" % (_now(), reason))


def _check_markers(clear: bool) -> None:
    if clear:
        for p in (TRIP, RUNNING):
            if os.path.exists(p):
                os.remove(p)
        return
    if os.path.exists(TRIP):
        raise GuardError("an earlier solver batch tripped a guard (%s):\n%s\nFind out why before running again; then "
                         "pass --clear-trip." % (TRIP, open(TRIP, encoding="utf-8").read().strip()))
    if os.path.exists(RUNNING):
        raise GuardError("%s exists: a batch was running when its launcher died (a crash, a reboot or a kill):\n%s\n"
                         "Nothing is relaunched automatically. Check the machine, then pass --clear-trip."
                         % (RUNNING, open(RUNNING, encoding="utf-8").read().strip()))


# ------------------------------------------------------------------------------------------------ batch
def run_batch(jobs: list[dict], max_par: int = DEFAULTS["max_par"], kill_gb: float = DEFAULTS["kill_gb"],
              budget_gb: float = DEFAULTS["budget_gb"], min_free_gb: float = DEFAULTS["min_free_gb"],
              expect_gb: float = DEFAULTS["expect_gb"], sample_s: float = DEFAULTS["sample_s"],
              clear_trip: bool = False, godot: str = "godot") -> dict:
    """Runs `jobs` ({"args", "log", "expect_gb"?}) under the guards. Returns {"runs": [...], "total_peak_gb"}.
    Raises GuardError (after killing what it started) when a guard refuses or stops the batch."""
    if max_par < 1:
        raise GuardError("--max-par must be at least 1")
    _check_markers(clear_trip)
    foreign = solver_processes()
    if foreign:
        raise GuardError("solver processes already running (not started by this launcher); refusing to add more:\n"
                         + "\n".join("  pid %d %.1f GB  %s" % (p, private_gb(p), c[:200]) for p, c in foreign))
    phys, commit = system_free()
    if min(phys, commit) < min_free_gb:
        raise GuardError("system free memory %.1f GB physical / %.1f GB commit is under %.0f GB; not starting"
                         % (phys, commit, min_free_gb))
    for j in jobs:
        e = float(j.get("expect_gb", expect_gb))
        if e > budget_gb or e > kill_gb:
            raise GuardError("a job expects %.1f GB, over the %.0f GB budget or the %.0f GB kill limit: %s"
                             % (e, budget_gb, kill_gb, j.get("log")))
    job = make_job(kill_gb + 1.0, budget_gb, max_par)
    os.makedirs(GUARD_DIR, exist_ok=True)
    with open(RUNNING, "w", encoding="utf-8") as f:
        json.dump({"pid": os.getpid(), "started": _now(), "jobs": len(jobs)}, f)
    pending = list(jobs)
    running: list[dict] = []
    done: list[dict] = []
    total_peak = 0.0
    failure = ""
    env = dict(os.environ, TEMP="D:/rc_tmp/tmp", TMP="D:/rc_tmp/tmp")
    try:
        while pending or running:
            # Admission.
            while pending and len(running) < max_par and not failure:
                j = pending[0]
                e = float(j.get("expect_gb", expect_gb))
                held = sum(max(r["now_gb"], r["expect_gb"]) for r in running)
                phys, commit = system_free()
                if held + e > budget_gb or min(phys, commit) - e < min_free_gb:
                    if not running:
                        failure = ("cannot start %s: needs %.1f GB, free %.1f GB physical / %.1f GB commit, floor "
                                   "%.0f GB" % (j.get("log"), e, phys, commit, min_free_gb))
                    break
                pending.pop(0)
                log_path = j["log"]
                os.makedirs(os.path.dirname(log_path) or ".", exist_ok=True)
                log = open(log_path, "w", encoding="utf-8")
                # Below-normal priority keeps the PC usable while runs go.
                proc = subprocess.Popen([godot, "--headless"] + list(j["args"]), stdout=log, stderr=subprocess.STDOUT,
                                        env=env, creationflags=0x4000)
                try:
                    _assign(job, proc.pid)
                except GuardError:
                    proc.kill()
                    raise
                mem = open(log_path + ".mem.csv", "w", encoding="utf-8")
                mem.write("t_s,private_gb\n")
                running.append({"job": j, "proc": proc, "log": log, "mem": mem, "t0": time.time(), "now_gb": 0.0,
                                "peak_gb": 0.0, "expect_gb": e})
                print("[run_solver] start pid %d (expect %.1f GB): %s" % (proc.pid, e, log_path), flush=True)
            if failure and not running:
                break
            time.sleep(sample_s)
            # Sampling and the watchdog.
            total = 0.0
            for r in list(running):
                gbs = private_gb(r["proc"].pid)
                r["now_gb"] = gbs
                r["peak_gb"] = max(r["peak_gb"], gbs)
                r["mem"].write("%.1f,%.3f\n" % (time.time() - r["t0"], gbs))
                total += gbs
                if gbs > kill_gb and not r.get("killed"):
                    r["proc"].kill()
                    r["killed"] = True
                    failure = failure or ("watchdog: pid %d reached %.1f GB (limit %.0f GB) after %.0f s; killed: %s"
                                          % (r["proc"].pid, gbs, kill_gb, time.time() - r["t0"], r["job"]["log"]))
                    print("[run_solver] " + failure, flush=True)
            total_peak = max(total_peak, total)
            phys, commit = system_free()
            if min(phys, commit) < min_free_gb / 2 and running and not failure:
                big = max(running, key=lambda r: r["now_gb"])
                big["proc"].kill()
                big["killed"] = True
                failure = ("system free memory fell to %.1f GB physical / %.1f GB commit; killed the largest run pid "
                           "%d (%.1f GB): %s" % (phys, commit, big["proc"].pid, big["now_gb"], big["job"]["log"]))
                print("[run_solver] " + failure, flush=True)
            if failure:
                for r in running:
                    if r["proc"].poll() is None:
                        r["proc"].kill()
                        r["killed"] = True
            for r in list(running):
                code = r["proc"].poll()
                if code is None:
                    continue
                r["log"].close()
                r["mem"].close()
                running.remove(r)
                res = {"log": r["job"]["log"], "exit": code, "peak_gb": round(r["peak_gb"], 2),
                       "seconds": round(time.time() - r["t0"], 1), "killed": bool(r.get("killed"))}
                done.append(res)
                print("[run_solver] end pid %d exit %d peak %.2f GB %.0f s%s" % (r["proc"].pid, code, r["peak_gb"],
                      res["seconds"], " (killed)" if res["killed"] else ""), flush=True)
                if code != 0 and not failure:
                    near = r["peak_gb"] >= kill_gb * 0.9
                    failure = "run exited %d%s (see its log): %s" % (
                        code, ", near the memory limit: Windows refused it more memory (job limit %.0f GB)"
                        % (kill_gb + 1.0) if near else "", r["job"]["log"])
                    print("[run_solver] " + failure, flush=True)
    except BaseException:
        for r in running:
            if r["proc"].poll() is None:
                r["proc"].kill()
        _trip("launcher interrupted with %d runs live" % len(running))
        raise
    finally:
        _k32.CloseHandle(job)
        if os.path.exists(RUNNING):
            os.remove(RUNNING)
    summary = {"runs": done, "total_peak_gb": round(total_peak, 2), "not_started": len(pending)}
    print("[run_solver] batch: %d runs, total peak %.2f GB, max run peak %.2f GB" % (
        len(done), total_peak, max([d["peak_gb"] for d in done] or [0.0])), flush=True)
    if failure:
        _trip(failure)
        raise GuardError(failure + "\nThe batch stopped (%d jobs not started). No retry: find the cause first."
                         % len(pending))
    return summary


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--jobs", help="JSON list of jobs")
    ap.add_argument("--log", help="log for a single run (godot args after --)")
    ap.add_argument("--max-par", type=int, default=DEFAULTS["max_par"])
    ap.add_argument("--kill-gb", type=float, default=DEFAULTS["kill_gb"])
    ap.add_argument("--budget-gb", type=float, default=DEFAULTS["budget_gb"])
    ap.add_argument("--min-free-gb", type=float, default=DEFAULTS["min_free_gb"])
    ap.add_argument("--expect-gb", type=float, default=DEFAULTS["expect_gb"],
                    help="expected peak per run when a job does not say (proto_slice after the 2026-11-04 fix: <= 2 GB)")
    ap.add_argument("--sample-s", type=float, default=DEFAULTS["sample_s"])
    ap.add_argument("--clear-trip", action="store_true", help="remove a trip / RUNNING marker after checking it")
    ap.add_argument("godot_args", nargs=argparse.REMAINDER)
    a = ap.parse_args()
    gargs = a.godot_args[1:] if a.godot_args[:1] == ["--"] else a.godot_args
    if a.jobs:
        jobs = json.load(open(a.jobs, encoding="utf-8"))
    elif a.log and gargs:
        jobs = [{"args": gargs, "log": a.log}]
    else:
        ap.error("give --jobs FILE, or --log FILE -- <godot args>")
    try:
        s = run_batch(jobs, a.max_par, a.kill_gb, a.budget_gb, a.min_free_gb, a.expect_gb, a.sample_s, a.clear_trip)
    except GuardError as e:
        print("[run_solver] REFUSED / STOPPED: %s" % e, file=sys.stderr, flush=True)
        return 3
    print(json.dumps(s, indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
