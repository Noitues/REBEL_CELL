"""Runs the CityLint sweep headless and writes the markdown report.

    python tools/city_lint_report.py [out_path] [before_totals_json]

The default out_path is art-pass's docs/concepts/tide_raid/city_gen_eval/lint_sweep.md. Sets CITY_LINT_REPORT (and
CITY_LINT_BEFORE) for tests/unit/test_city_lint_sweep.gd, which writes the file. Output goes to a log, never a pipe.
"""
import os
import subprocess
import sys

DEFAULT_OUT = "D:/rc_art/art-pass/docs/concepts/tide_raid/city_gen_eval/lint_sweep.md"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main() -> int:
    out = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_OUT
    env = dict(os.environ, CITY_LINT_REPORT=out)
    if len(sys.argv) > 2:
        env["CITY_LINT_BEFORE"] = sys.argv[2]
    log = os.path.join(os.path.dirname(out), "lint_sweep_run.log") if os.path.isdir(os.path.dirname(out)) else "lint_sweep_run.log"
    with open(log, "w") as fh:
        rc = subprocess.call(["godot", "--headless", "--path", ROOT, "-s", "addons/gut/gut_cmdln.gd", "-gconfig=", "-gexit",
                              "-glog=1", "-gtest=res://tests/unit/test_city_lint_sweep.gd"], stdout=fh, stderr=subprocess.STDOUT, env=env)
    print("godot exit", rc, "log", log)
    return rc


if __name__ == "__main__":
    sys.exit(main())
