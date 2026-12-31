#!/usr/bin/env python3
"""Mine Claude Code session logs (~/.claude/projects/*/*.jsonl) for workflow friction.

Streams every line (files can be several GB), so memory stays flat. Writes one JSON
report with per-session and aggregate stats: tokens/cost, tool usage, tool errors,
hook denials, slow tools, biggest tool outputs, Bash command families, MCP usage,
sub-agent usage, user corrections and interrupts, compactions.

Usage:
  python session_miner.py --match rebel-cell --match rc-art --out report.json
  python session_miner.py --project-dir ~/.claude/projects/D--Godot-rebel-cell --since 2026-11-01
"""
from __future__ import annotations

import argparse
import collections
import json
import os
import re
import sys
from datetime import datetime
from pathlib import Path

SKIP_PREFIXES = ('{"type":"file-history', '{"type":"queue-operation', '{"type":"atis')
CORRECTION_RE = re.compile(
    r"\b(no[,.!]|wrong|not what|still (broken|wrong|not|doesn)|again|didn'?t work|"
    r"doesn'?t work|you (forgot|missed|broke)|stop|why did you|revert|undo|that'?s not)\b",
    re.I)
ERR_NORMALIZE = [
    (re.compile(r"[A-Za-z]:[\\/][^\s'\"]+"), "<path>"),
    (re.compile(r"/[\w.\-/]+"), "<path>"),
    (re.compile(r"\b[0-9a-f]{7,40}\b"), "<hex>"),
    (re.compile(r"\d+"), "N"),
]


def norm_err(text: str) -> str:
    t = text.strip().splitlines()[0] if text.strip() else ""
    for rx, rep in ERR_NORMALIZE:
        t = rx.sub(rep, t)
    return t[:160]


def bash_family(cmd: str) -> str:
    c = cmd.strip()
    c = re.sub(r"^(cd\s+\S+\s*(&&|;)\s*)+", "", c)
    c = re.sub(r"^\w+=\S+\s+", "", c)
    toks = c.split()
    if not toks:
        return "<empty>"
    head = os.path.basename(toks[0].strip("\"'")).lower().replace(".exe", "")
    if head in ("python", "python3", "py", "bash", "sh", "node", "powershell", "pwsh") and len(toks) > 1:
        arg = toks[1].strip("\"'")
        if arg.startswith("-") and len(toks) > 2:
            arg = toks[2].strip("\"'")
        return f"{head} {arg.replace(chr(92), '/')}"
    if head.startswith("godot"):
        m = re.search(r"-s\s+(\S+)", c)
        if m:
            return f"godot -s {m.group(1)}"
        if "--import" in c:
            return "godot --import"
        return "godot " + ("--headless" if "--headless" in c else "<windowed>")
    if head == "git" and len(toks) > 1:
        return f"git {toks[1]}"
    return head


def content_text(content) -> str:
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        out = []
        for b in content:
            if isinstance(b, dict):
                if b.get("type") == "text":
                    out.append(b.get("text", ""))
                elif b.get("type") == "tool_result":
                    out.append(content_text(b.get("content")))
        return "\n".join(out)
    return ""


def content_len(content) -> tuple[int, int]:
    """(text chars, image count)"""
    if isinstance(content, str):
        return len(content), 0
    n, imgs = 0, 0
    if isinstance(content, list):
        for b in content:
            if isinstance(b, dict):
                if b.get("type") == "image":
                    imgs += 1
                elif b.get("type") == "text":
                    n += len(b.get("text", ""))
    return n, imgs


def parse_ts(s):
    try:
        return datetime.fromisoformat(s.replace("Z", "+00:00"))
    except Exception:
        return None


class Stats:
    def __init__(self):
        self.tool_calls = collections.Counter()
        self.tool_errors = collections.Counter()
        self.err_kinds = collections.defaultdict(collections.Counter)
        self.tool_secs = collections.defaultdict(float)
        self.tool_out_chars = collections.Counter()
        self.tool_images = collections.Counter()
        self.bash_family = collections.Counter()
        self.bash_family_err = collections.Counter()
        self.bash_family_secs = collections.defaultdict(float)
        self.slow = []  # (secs, tool, detail)
        self.big = []  # (chars, tool, detail)
        self.agent_types = collections.Counter()
        self.agent_desc = collections.Counter()
        self.hook_denials = collections.Counter()
        self.read_files = collections.Counter()
        self.edit_files = collections.Counter()
        self.usage = collections.Counter()
        self.models = collections.Counter()
        self.user_prompts = 0
        self.user_prompt_chars = 0
        self.corrections = []
        self.interrupts = 0
        self.compactions = 0
        self.api_errors = collections.Counter()
        self.assistant_turns = 0
        self.thinking_ms = 0

    def merge(self, o: "Stats"):
        for k, v in vars(o).items():
            cur = getattr(self, k)
            if isinstance(cur, collections.Counter):
                cur.update(v)
            elif isinstance(cur, collections.defaultdict):
                for kk, vv in v.items():
                    if isinstance(vv, collections.Counter):
                        cur[kk].update(vv)
                    else:
                        cur[kk] += vv
            elif isinstance(cur, list):
                cur.extend(v)
            else:
                setattr(self, k, cur + v)


def detail_of(name: str, inp: dict) -> str:
    if not isinstance(inp, dict):
        return ""
    for k in ("command", "file_path", "pattern", "url", "description", "prompt", "query"):
        if k in inp:
            return str(inp[k])[:200]
    return json.dumps(inp)[:200]


def mine_file(path: Path, since: datetime | None, st: Stats) -> dict:
    pending = {}  # tool_use_id -> (name, ts, detail, family)
    first = last = None
    cost = None
    title = None
    branch = collections.Counter()
    lines = 0
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            if line.startswith(SKIP_PREFIXES):
                continue
            try:
                d = json.loads(line)
            except Exception:
                continue
            lines += 1
            t = d.get("type")
            if t == "cost-state":
                cost = d
                continue
            if t == "custom-title":
                title = d.get("customTitle")
                continue
            ts = parse_ts(d["timestamp"]) if d.get("timestamp") else None
            if since and ts and ts < since:
                continue
            if ts:
                first = first or ts
                last = ts
            if d.get("gitBranch"):
                branch[d["gitBranch"]] += 1
            if t == "system":
                sub = d.get("subtype")
                if sub == "compact_boundary":
                    st.compactions += 1
                elif sub == "api_error":
                    st.api_errors[norm_err(str(d.get("error") or d.get("content") or ""))] += 1
                continue
            msg = d.get("message") or {}
            if t == "assistant":
                st.assistant_turns += 1
                st.thinking_ms += d.get("thinkingDurationMs") or 0
                u = msg.get("usage") or {}
                for k in ("input_tokens", "output_tokens", "cache_read_input_tokens",
                          "cache_creation_input_tokens"):
                    st.usage[k] += u.get(k) or 0
                if msg.get("model"):
                    st.models[msg["model"]] += 1
                for b in msg.get("content") or []:
                    if not isinstance(b, dict) or b.get("type") != "tool_use":
                        continue
                    name = b.get("name", "?")
                    inp = b.get("input") or {}
                    st.tool_calls[name] += 1
                    fam = None
                    if name in ("Bash", "PowerShell"):
                        fam = bash_family(inp.get("command", ""))
                        st.bash_family[fam] += 1
                    elif name in ("Agent", "Task"):
                        st.agent_types[inp.get("subagent_type", "general-purpose")] += 1
                        st.agent_desc[inp.get("description", "")[:60]] += 1
                    elif name == "Read":
                        st.read_files[inp.get("file_path", "")] += 1
                    elif name in ("Edit", "Write", "MultiEdit"):
                        st.edit_files[inp.get("file_path", "")] += 1
                    pending[b.get("id")] = (name, ts, detail_of(name, inp), fam)
            elif t == "user":
                c = msg.get("content")
                if isinstance(c, str) or (isinstance(c, list) and any(
                        isinstance(b, dict) and b.get("type") == "text" for b in c)
                        and not any(isinstance(b, dict) and b.get("type") == "tool_result" for b in c)):
                    txt = content_text(c)
                    if d.get("isMeta") or d.get("isSidechain") or txt.startswith("<"):
                        if "[Request interrupted" in txt:
                            st.interrupts += 1
                        continue
                    if "[Request interrupted" in txt:
                        st.interrupts += 1
                        continue
                    if d.get("isCompactSummary"):
                        continue
                    st.user_prompts += 1
                    st.user_prompt_chars += len(txt)
                    if CORRECTION_RE.search(txt[:400]):
                        st.corrections.append(txt[:300].replace("\n", " "))
                    continue
                if not isinstance(c, list):
                    continue
                for b in c:
                    if not isinstance(b, dict) or b.get("type") != "tool_result":
                        continue
                    p = pending.pop(b.get("tool_use_id"), None)
                    if not p:
                        continue
                    name, t0, det, fam = p
                    secs = (ts - t0).total_seconds() if ts and t0 else 0.0
                    st.tool_secs[name] += secs
                    if fam:
                        st.bash_family_secs[fam] += secs
                    n, imgs = content_len(b.get("content"))
                    st.tool_out_chars[name] += n
                    st.tool_images[name] += imgs
                    if secs > 60:
                        st.slow.append((round(secs), name, det))
                    if n > 20000:
                        st.big.append((n, name, det))
                    if b.get("is_error"):
                        st.tool_errors[name] += 1
                        txt = content_text(b.get("content"))
                        st.err_kinds[name][norm_err(txt)] += 1
                        if fam:
                            st.bash_family_err[fam] += 1
                        low = txt.lower()
                        if "hook" in low and ("block" in low or "denied" in low or "pretooluse" in low):
                            st.hook_denials[norm_err(txt)] += 1
    return {
        "file": str(path), "title": title, "lines": lines,
        "start": first.isoformat() if first else None,
        "end": last.isoformat() if last else None,
        "hours": round((last - first).total_seconds() / 3600, 2) if first and last else 0,
        "mb": round(path.stat().st_size / 1e6, 1),
        "branch": branch.most_common(1)[0][0] if branch else None,
        "cost_usd": cost.get("totalCostUSD") if cost else None,
        "lines_added": cost.get("totalLinesAdded") if cost else None,
        "api_secs": round((cost.get("totalAPIDuration") or 0) / 1000) if cost else None,
        "tool_secs": round((cost.get("totalToolDuration") or 0) / 1000) if cost else None,
    }


def top(counter, n=40):
    return counter.most_common(n)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=str(Path.home() / ".claude" / "projects"))
    ap.add_argument("--match", action="append", default=[], help="substring of project dir name")
    ap.add_argument("--project-dir", action="append", default=[])
    ap.add_argument("--since", help="YYYY-MM-DD")
    ap.add_argument("--out", default="session_report.json")
    a = ap.parse_args()
    since = datetime.fromisoformat(a.since + "T00:00:00+00:00") if a.since else None
    dirs = [Path(p).expanduser() for p in a.project_dir]
    root = Path(a.root).expanduser()
    if a.match:
        dirs += [p for p in root.iterdir() if p.is_dir() and any(m in p.name for m in a.match)]
    total = Stats()
    sub_total = Stats()
    sessions = []
    for d in sorted(set(dirs)):
        for f in sorted(d.rglob("*.jsonl")):
            is_sub = "subagents" in f.parts
            st = Stats()
            try:
                info = mine_file(f, since, st)
            except Exception as e:  # keep going on a bad file
                print(f"!! {f}: {e}", file=sys.stderr)
                continue
            info["project"] = d.name
            info["subagent"] = is_sub
            info["user_prompts"] = st.user_prompts
            info["tool_calls"] = sum(st.tool_calls.values())
            info["tool_errors"] = sum(st.tool_errors.values())
            info["compactions"] = st.compactions
            info["out_tokens"] = st.usage["output_tokens"]
            info["cache_read"] = st.usage["cache_read_input_tokens"]
            if not is_sub or info["tool_calls"] > 200:
                sessions.append(info)
            (sub_total if is_sub else total).merge(st)
            if not is_sub:
                print(f"{info['mb']:>8} MB  {info['tool_calls']:>6} calls  {f.name}", file=sys.stderr)

    def dump(st: Stats):
        return {
            "user_prompts": st.user_prompts, "avg_prompt_chars": round(st.user_prompt_chars / max(1, st.user_prompts)),
            "assistant_turns": st.assistant_turns, "interrupts": st.interrupts, "compactions": st.compactions,
            "thinking_hours": round(st.thinking_ms / 3.6e6, 1),
            "usage": dict(st.usage), "models": top(st.models),
            "tool_calls": top(st.tool_calls, 60), "tool_errors": top(st.tool_errors, 40),
            "error_rate": {k: round(st.tool_errors[k] / v, 3) for k, v in st.tool_calls.items() if v >= 20},
            "err_kinds": {k: v.most_common(15) for k, v in st.err_kinds.items()},
            "tool_hours": {k: round(v / 3600, 2) for k, v in sorted(st.tool_secs.items(), key=lambda x: -x[1])[:30]},
            "tool_out_mchars": {k: round(v / 1e6, 2) for k, v in st.tool_out_chars.most_common(30)},
            "tool_images": top(st.tool_images, 20),
            "bash_family": top(st.bash_family, 80),
            "bash_family_err": top(st.bash_family_err, 40),
            "bash_family_hours": {k: round(v / 3600, 2) for k, v in sorted(st.bash_family_secs.items(), key=lambda x: -x[1])[:40]},
            "slow_calls": sorted(st.slow, reverse=True)[:60],
            "big_outputs": sorted(st.big, reverse=True)[:40],
            "agent_types": top(st.agent_types), "agent_desc": top(st.agent_desc, 60),
            "hook_denials": top(st.hook_denials, 30),
            "most_read": top(st.read_files, 50), "most_edited": top(st.edit_files, 50),
            "corrections_sample": st.corrections[:150], "corrections_n": len(st.corrections),
            "api_errors": top(st.api_errors, 20),
        }

    rep = {"generated": datetime.now().isoformat(), "since": a.since,
           "sessions": sorted(sessions, key=lambda s: s["start"] or ""),
           "main": dump(total), "subagents": dump(sub_total)}
    Path(a.out).write_text(json.dumps(rep, indent=1, default=str), encoding="utf-8")
    print(f"wrote {a.out}: {len(sessions)} sessions", file=sys.stderr)


if __name__ == "__main__":
    main()
