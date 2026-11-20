"""Tests for tools/dev, tools/git/merge_drivers.py and the hooks in tools/hooks (standard library + numpy/PIL).

    python tools/dev/test_dev_tools.py
No Godot needed. Every case runs in a temporary folder.
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEV = ROOT / "tools" / "dev"
HOOKS = ROOT / "tools" / "hooks"
PY = sys.executable


def run(args, stdin=None, cwd=None):
    return subprocess.run([PY, *map(str, args)], input=stdin, capture_output=True, text=True, cwd=cwd or ROOT)


def hook(name: str, tool: str, inp: dict, extra: dict | None = None) -> bool:
    data = {"tool_name": tool, "tool_input": inp, **(extra or {})}
    r = run([HOOKS / f"{name}.py"], stdin=json.dumps(data))
    assert r.returncode == 0, r.stderr
    return '"deny"' in r.stdout


class WaitFor(unittest.TestCase):
    def test_met_and_timeout(self):
        with tempfile.TemporaryDirectory() as d:
            log = Path(d) / "a.log"
            log.write_text("seed 1\nseed 2\ntests=0\n", encoding="utf-8")
            r = run([DEV / "wait_for.py", "--grep", "tests=", "--in", log, "--timeout", "5"])
            self.assertEqual(r.returncode, 0, r.stdout)
            self.assertIn("MET", r.stdout)
            r = run([DEV / "wait_for.py", "--count", "^seed ", "--at-least", "3", "--in", log, "--timeout", "2", "--poll", "0.5"])
            self.assertEqual(r.returncode, 124)
            t0 = time.monotonic()
            r = run([DEV / "wait_for.py", "--quiet-for", "1", "--in", log, "--timeout", "10", "--poll", "0.3"])
            self.assertEqual(r.returncode, 0)
            self.assertLess(time.monotonic() - t0, 8)


class LogSum(unittest.TestCase):
    def test_failure_and_ok(self):
        with tempfile.TemporaryDirectory() as d:
            bad = Path(d) / "pc.log"
            bad.write_text("parse=0\nrules=0\nrun_tests: 80 tests, 1 failing, 0 pending, wall 16s\n"
                           "  FAIL test_x :: test_y\n       expected 3 got 4\n"
                           "SCRIPT ERROR: Invalid call. Nonexistent function 'foo'.\n   at: bar (res://a.gd:12)\n"
                           "run_tests: FAILED\ntests=1\n", encoding="utf-8")
            r = run([DEV / "logsum.py", bad])
            self.assertEqual(r.returncode, 1)
            for want in ("verdict: FAIL", "tests=1", "FAIL test_x", "expected 3 got 4", "res://a.gd:12"):
                self.assertIn(want, r.stdout)
            ok = Path(d) / "ok.log"
            ok.write_text("parse=0\ntests=0\nrun_tests: 10 tests, 0 failing, 0 pending, wall 3s\nrun_tests: PASSED\n", encoding="utf-8")
            self.assertEqual(run([DEV / "logsum.py", ok]).returncode, 0)


class MergeDrivers(unittest.TestCase):
    def test_csv_and_manifest(self):
        md = ROOT / "tools" / "git" / "merge_drivers.py"
        with tempfile.TemporaryDirectory() as d:
            p = Path(d)
            (p / "b.csv").write_text("keys,en\na,A\nb,B\nc,C\n", encoding="utf-8")
            (p / "o.csv").write_text("keys,en\na,A1\nb,B\nc,C\nd,D\n", encoding="utf-8")
            (p / "t.csv").write_text("keys,en\na,A\nc,C2\ne,E\n", encoding="utf-8")
            r = run([md, "csvkeys", p / "b.csv", p / "o.csv", p / "t.csv", p / "x.csv"])
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertEqual((p / "o.csv").read_text(encoding="utf-8"), "keys,en\na,A1\nc,C2\nd,D\ne,E\n")
            (p / "t2.csv").write_text("keys,en\na,A9\nb,B\nc,C\n", encoding="utf-8")
            (p / "o2.csv").write_text("keys,en\na,A1\nb,B\nc,C\n", encoding="utf-8")
            r = run([md, "csvkeys", p / "b.csv", p / "o2.csv", p / "t2.csv", str(p / "y.csv")])
            self.assertEqual(r.returncode, 1)  # same key edited on both sides
            base = {"about": "x", "scripts": {"s1": {"seconds": 3, "tier": "fast"}, "s2": {"seconds": 1, "tier": "fast"}}}
            ours = {"about": "x", "scripts": {"s1": {"seconds": 4, "tier": "fast"}, "s2": {"seconds": 1, "tier": "fast"},
                                              "s3": {"seconds": 2, "tier": "fast"}}}
            theirs = {"about": "x", "scripts": {"s1": {"seconds": 3, "tier": "full"}, "s4": {"seconds": 9, "tier": "full"}}}
            for n, v in (("b", base), ("o", ours), ("t", theirs)):
                (p / f"{n}.json").write_text(json.dumps(v), encoding="utf-8")
            r = run([md, "manifest", p / "b.json", p / "o.json", p / "t.json", "m.json"])
            self.assertEqual(r.returncode, 0, r.stderr)
            got = json.loads((p / "o.json").read_text(encoding="utf-8"))["scripts"]
            self.assertEqual(got, {"s1": {"seconds": 4, "tier": "full"}, "s3": {"seconds": 2, "tier": "fast"},
                                   "s4": {"seconds": 9, "tier": "full"}})

    def test_real_files_round_trip(self):
        md = ROOT / "tools" / "git" / "merge_drivers.py"
        for sub, rel in (("csvkeys", "assets/text/strings.csv"), ("manifest", "tests/test_manifest.json")):
            src = ROOT / rel
            with tempfile.TemporaryDirectory() as d:
                copies = []
                for n in "bot":
                    c = Path(d) / f"{n}{src.suffix}"
                    c.write_bytes(src.read_bytes())
                    copies.append(c)
                r = run([md, sub, *copies, rel])
                self.assertEqual(r.returncode, 0, r.stderr)
                self.assertEqual(copies[1].read_bytes(), src.read_bytes(), f"{rel} changed on a no-op merge")


class Hooks(unittest.TestCase):
    CASES = [
        ("guard_reads", "Bash", {"command": "cat D:/rc_tmp/v1a/pre.log"}, True),
        ("guard_reads", "Bash", {"command": "cat >> docs/DECISIONS.md <<'EOF'\n## x\nsee t.log\nEOF"}, False),
        ("guard_reads", "Bash", {"command": "cat > tests/unit/t.gd <<'EOF'\nvar p = 'a.log'\nEOF\necho ok"}, False),
        ("guard_reads", "Bash", {"command": "grep -n FAIL D:/rc_tmp/x/pc.log"}, False),
        ("guard_reads", "Read", {"file_path": "D:/Godot/rebel_cell/docs/DECISIONS.md"}, True),
        ("guard_shell", "Bash", {"command": "sleep 240; tail -5 D:/x/t.log"}, True),
        ("guard_shell", "Bash", {"command": "sleep 2"}, False),
        ("guard_shell", "Bash", {"command": "timeout 595 bash -c 'sleep 590'; grep -c x a.log"}, True),
        ("guard_shell", "Bash", {"command": "QUICK=1 bash tools/precommit.sh --base main > \"$TEMP/w5/pre.log\" 2>&1"}, True),
        ("guard_shell", "Bash", {"command": "bash tools/precommit.sh --base main"}, False),
        ("guard_shell", "Bash", {"command": "godot --headless --path . --import > \"$TEMP/t/import.log\" 2>&1"}, True),
        ("guard_shell", "Bash", {"command": "python - <<'EOF'\nprint(1)\nEOF"}, True),
        ("guard_shell", "Bash", {"command": "python tools/dev/wait_for.py --file a"}, False),
        ("guard_shell", "Monitor", {"query": "until grep -q x a.log; do sleep 5; done", "max_results": "1"}, True),
        ("guard_shell", "Monitor", {"description": "wait", "command": "until x; do sleep 2; done"}, False),
        ("guard_agents", "Agent", {"subagent_type": "general-purpose", "description": "Blind judge HQ A2", "prompt": "x"}, True),
        ("guard_agents", "Agent", {"subagent_type": "fix-visual", "description": "v8 critic: raid", "prompt": "x"}, True),
        ("guard_agents", "Agent", {"subagent_type": "judge", "description": "Blind judge HQ A2", "prompt": "x"}, False),
        ("guard_agents", "Agent", {"subagent_type": "fix-visual", "description": "W2 city fix", "prompt": "x"}, False),
        ("guard_agents", "Agent", {"subagent_type": "fix-rules", "model": "opus", "description": "rules",
                                   "prompt": "OPUS-BECAUSE: keep it lean\nx"}, True),
        ("guard_agents", "Agent", {"subagent_type": "fix-rules", "model": "opus", "description": "rules",
                                   "prompt": "OPUS-BECAUSE: damage order across save/rewind needs the deeper reasoning\nx"}, False),
    ]

    def test_cases(self):
        for name, tool, inp, want in self.CASES:
            with self.subTest(hook=name, inp=str(inp)[:60]):
                self.assertEqual(hook(name, tool, inp), want)

    def test_no_nested_agents(self):
        self.assertTrue(hook("guard_agents", "Agent", {"subagent_type": "fix-visual", "description": "W2", "prompt": "x"},
                             {"agent_id": "a1"}))
        self.assertFalse(hook("guard_agents", "Agent", {"subagent_type": "Explore", "description": "find", "prompt": "x"},
                              {"agent_id": "a1"}))

    def test_session_start(self):
        r = run([HOOKS / "session_start.py"], stdin=json.dumps({"source": "compact"}))
        self.assertEqual(r.returncode, 0)
        ctx = json.loads(r.stdout)["hookSpecificOutput"]["additionalContext"]
        for want in ("STANDING RULES", "Solace only", "Design pillars", "SESSIONS.md", "just compacted"):
            self.assertIn(want, ctx)
        self.assertLess(len(ctx), 8000, "keep the injected context short")


class RunHook(unittest.TestCase):
    TMP = Path("D:/rc_tmp/tmp")

    def setUp(self):
        self.TMP.mkdir(parents=True, exist_ok=True)
        self._td = tempfile.TemporaryDirectory(dir=self.TMP)
        self.tmp = Path(self._td.name)

    def tearDown(self):
        self._td.cleanup()

    def _load(self):
        sys.path.insert(0, str(HOOKS))
        try:
            import run_hook
        finally:
            sys.path.pop(0)
        return run_hook

    def test_find_hook(self):
        rh = self._load()
        here, env = self.tmp / "a", self.tmp / "b"
        (here).mkdir()
        (env / "tools" / "hooks").mkdir(parents=True)
        (env / "tools" / "hooks" / "guard_x.py").write_text("", encoding="utf-8")
        self.assertEqual(rh.find_hook("guard_x", here, str(env)), env / "tools" / "hooks" / "guard_x.py")
        (here / "guard_x.py").write_text("", encoding="utf-8")
        self.assertEqual(rh.find_hook("guard_x", here, str(env)), here / "guard_x.py")
        for bad in ("../x", "Guard", "run_hook", "", "1a", "a.b"):
            self.assertIsNone(rh.find_hook(bad, here, str(env)), bad)
        self.assertIsNone(rh.find_hook("guard_y", here, str(env)))
        self.assertIsNone(rh.find_hook("guard_x", self.tmp / "none", str(self.tmp / "none2")))

    def _cmd(self):
        s = json.loads((ROOT / ".claude" / "settings.json").read_text(encoding="utf-8"))
        for g in s["hooks"]["PreToolUse"]:
            for h in g["hooks"]:
                if h["command"].rstrip().endswith("guard_shell"):
                    return h["command"]
        self.fail("guard_shell entry missing")

    def _run(self, command: str, cwd, env_dir: str):
        import os
        env = {**os.environ, "CLAUDE_PROJECT_DIR": env_dir}
        data = json.dumps({"tool_name": "Bash", "tool_input": {"command": command}})
        return subprocess.run(self._cmd(), shell=True, input=data, capture_output=True, text=True, cwd=cwd, env=env)

    def test_stale_env_inside_repo(self):
        stale = str(self.tmp / "gone")
        r = self._run("echo hi", ROOT, stale)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertNotIn('"deny"', r.stdout)
        r = self._run("sleep 99", ROOT, stale)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn('"deny"', r.stdout)

    def test_outside_repo_uses_env_then_fails_open(self):
        out = self.tmp / "out"
        out.mkdir()
        r = self._run("sleep 99", out, str(ROOT))
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn('"deny"', r.stdout)
        r = self._run("sleep 99", out, str(self.tmp / "gone"))
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertNotIn('"deny"', r.stdout)


class ParitySheet(unittest.TestCase):
    def test_pass_and_fail(self):
        from PIL import Image
        with tempfile.TemporaryDirectory() as d:
            p = Path(d)
            a = Image.new("RGB", (90, 60), (100, 120, 140))
            a.save(p / "ref.png")
            a.save(p / "same.png")
            b = a.copy()
            b.paste((20, 20, 20), (0, 0, 30, 20))
            b.save(p / "bad.png")
            self.assertEqual(run([DEV / "parity_sheet.py", "--ref", p / "ref.png", "--test", p / "same.png", "--out", p / "o1"]).returncode, 0)
            r = run([DEV / "parity_sheet.py", "--ref", p / "ref.png", "--test", p / "bad.png", "--out", p / "o2"])
            self.assertEqual(r.returncode, 1, r.stdout)
            j = json.loads((p / "o2" / "parity.json").read_text(encoding="utf-8"))
            failing = [x["region"] for x in j["regions"] if not x["pass"]]
            self.assertEqual(failing, ["top-left"])
            self.assertTrue((p / "o2" / "sheet.png").exists())


if __name__ == "__main__":
    unittest.main(verbosity=1)
