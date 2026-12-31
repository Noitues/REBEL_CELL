"""Launcher for the project hooks: `python run_hook.py <name>` runs `<name>.py` from this folder.

A stale $CLAUDE_PROJECT_DIR (a removed worktree, another checkout) made `python "$CLAUDE_PROJECT_DIR/..."` exit 2,
which Claude Code reads as "block this tool call". This launcher looks for the hook next to itself first, then under
$CLAUDE_PROJECT_DIR/tools/hooks, sets CLAUDE_PROJECT_DIR to the root it used, and runs the hook in-process (stdin and
the exit code pass through). No hook found: exit 0 with a note on stderr (fail open, never exit 2).
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import os
import re
import runpy
import sys
from pathlib import Path

NAME_OK = re.compile(r"^[a-z][a-z0-9_]*$")


def candidates(name: str, here: Path | None = None, env_dir: str | None = None) -> list[Path]:
    """Hook paths to try, in order: beside the launcher, then under the project dir. Empty for a bad name."""
    if not NAME_OK.match(name or "") or name == "run_hook":
        return []
    here = here or Path(__file__).resolve().parent
    out = [here / f"{name}.py"]
    env = os.environ.get("CLAUDE_PROJECT_DIR", "") if env_dir is None else env_dir
    if env:
        out.append(Path(env) / "tools" / "hooks" / f"{name}.py")
    return out


def find_hook(name: str, here: Path | None = None, env_dir: str | None = None) -> Path | None:
    """First existing candidate, or None."""
    for p in candidates(name, here, env_dir):
        if p.is_file():
            return p
    return None


def main(argv: list[str]) -> int:
    name = argv[1] if len(argv) > 1 else ""
    p = find_hook(name)
    if p is None:
        print(f"run_hook: no hook '{name}' found; allowing", file=sys.stderr)
        return 0
    os.environ["CLAUDE_PROJECT_DIR"] = str(p.parent.parent.parent)
    sys.argv = [str(p)]
    runpy.run_path(str(p), run_name="__main__")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
