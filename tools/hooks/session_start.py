"""SessionStart hook (startup, resume, clear, compact): put the standing rules back into context.

The 2026-11-18 review found ~110 designer prompts restating rules, scope limits and rulings, clustered right after
resumes, handoffs and compactions. This prints docs/STANDING_RULES.md, the confirmed state of the design pillars, the
session registry pointer and a disk warning, as additionalContext. Kept short on purpose (~1.5k tokens).
Never fails the session: any problem prints nothing and exits 0.
Written as a file on purpose: never run Python from stdin on this machine.
"""

from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent


def main() -> int:
    try:
        data = json.load(sys.stdin)
    except Exception:
        data = {}
    try:
        parts = []
        rules = ROOT / "docs" / "STANDING_RULES.md"
        if rules.exists():
            parts.append(rules.read_text(encoding="utf-8").strip())
        pillars = ROOT / "docs" / "DESIGN_PILLARS.md"
        if pillars.exists():
            head = pillars.read_text(encoding="utf-8").split("\n## Negotiable")[0]
            status = "CONFIRMED" if "Status: **CONFIRMED**" in head else "DRAFT (ask the designer before relying on it)"
            parts.append(f"## Design pillars ({status}) — docs/DESIGN_PILLARS.md\n" +
                         "\n".join(l for l in head.splitlines() if l[:2].strip().rstrip(".").isdigit()))
        parts.append("Session roles and live ids: docs/handoff/SESSIONS.md. Approved look targets: docs/APPROVED_PLATES.md.")
        if data.get("source") == "compact":
            parts.append("You were just compacted: re-read docs/handoff/STATE.md (or your STATE_<area>.md) before acting.")
        for drive in ("C:/", "D:/"):
            try:
                free = shutil.disk_usage(drive).free / 1e9
                if free < 15:
                    parts.append(f"WARNING: {drive} has {free:.0f} GB free. Run `python tools/dev/disk_doctor.py` and tell the designer.")
            except OSError:
                pass
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "SessionStart",
                                                 "additionalContext": "\n\n".join(parts)}}))
    except Exception:
        return 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
