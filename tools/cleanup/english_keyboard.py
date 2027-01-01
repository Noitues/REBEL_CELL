#!/usr/bin/env python3
"""The game speaks English and is played with mouse and keyboard only (designer): takes translation and gamepad out in one go.

    python3 tools/cleanup/english_keyboard.py            counts, changes nothing
    python3 tools/cleanup/english_keyboard.py --write    does it, and writes what is left for a hand to tools/cleanup/LEFT.md

The English that goes where a call stood is the English column of assets/text/strings.csv (what the player reads now), not the key: the two differ
where a word was renamed later (payload -> sticker). What the script cannot do safely it names, with file and line. See BY_HAND.md."""
import argparse
import csv
import re
import subprocess
from collections import Counter
from pathlib import Path

import edits
from comments import COMMENTS
from gd_text import Code, drop_lines, drop_member, quoted, spans

ROOT = Path(__file__).resolve().parents[2]
CSV = "assets/text/strings.csv"
#: Calls whose one argument is a word to translate.
CALL = re.compile(r"(?<![A-Za-z0-9_.])((?:TranslationServer\.translate|TextDb\.mark|(?:CityMapOverlay\.|ExitDialogs\.)?tr_word|(?:[a-z_]\w*\.)?a?tr)|TextDb\.(?:ui_text|ui|t|voice|signed))\(")
#: One-line statements that only say how a node translates itself.
NODE_LINE = re.compile(r"^\t+(?:[\w.()\[\]$\"/ ]*\.)?(?:tooltip_)?auto_translate_mode = [\w.]+(\s+#.*)?$|^\t+TextDb\.(shown_as_given|translates_itself)\([^#]*\)(\s+#.*)?$")
MARK = re.compile(r"\s*# TR\s*$")
#: Said in passing in a comment: "(already translated)", "(a key, translated where drawn)".
ASIDE = re.compile(r" \((?:(?:a key|both|already|untranslated|which|the caller's),? )*(?:un)?translated(?: (?:here|where drawn|where it is set|where they are set|when drawn|once|when it translates|unless given|once where drawn))?(?:; H24| \(H24\))?\)")
#: What is left after all that and has to be looked at.
REST_WORDS = re.compile(r"TranslationServer|TextDb\b|auto_translate|pseudoloc|strings\.(?:csv|en)|(?<!\w)a?tr\(|\b(?:map|call)\(tr\)|\btr_word\b|\blocale\b")
REST_PAD = re.compile(r"InputEventJoypad|JOY_|[Jj]oypad|[Gg]amepad|pad_active|PadGlyph|PadPrompts|glyph_set(?!_v3)|D-pad|\bLB\b|\bRB\b|\bjoy_|for_input\(|\b_PAD\b|PAD_WORDS|_TIP_PAD|ALL_PAD|[Pp]ad (?:player|button|prompt|press)")


class Job:
    def __init__(self, write):
        self.write = write
        self.count = Counter()
        self.files = set()
        self.left = []
        rows = csv.DictReader((ROOT / CSV).open(encoding="utf-8", newline=""))
        self.english = {r["keys"]: r["en"] or r["keys"] for r in rows}

    def word(self, key):
        return self.english.get(key, key)

    def by_hand(self, path, src, at, why):
        line = src.count("\n", 0, at) + 1
        self.left.append((why, "%s:%d" % (path, line), src.splitlines()[line - 1].strip()[:150]))

    def save(self, path, old, new):
        if new == old:
            return
        self.files.add(path)
        if self.write:
            (ROOT / path).write_text(new, encoding="utf-8", newline="")

    def first(self, path, src):
        """The exact edits of edits.py."""
        for rx, to, times in edits.FIRST.get(path, []):
            new, n = re.subn(rx, to, src)
            if times and n != times:
                self.left.append(("edits.py: this stands there another number of times than it says (found %d, said %d)" % (n, times), path, rx[:150]))
            else:
                src = new
                self.count["exact edits"] += n
        return src

    def calls(self, path, src):
        """Every call that translates becomes what it gives."""
        at = 0
        skipped = set()
        while True:
            code = Code(src)
            hit = next((m for m in CALL.finditer(src, at) if code.is_code(m.start())), None)
            if hit is None:
                return src
            name, opens = hit[1], hit.end() - 1
            before = src[max(0, hit.start() - 12):hit.start()]
            args, end = code.args(opens), code.close(opens)
            new = None
            short = name.split(".")[-1]
            if before.rstrip(" ").endswith("func"):
                pass  # the function itself: edits.py takes it out
            elif name in ("TextDb.t", "TextDb.voice", "TextDb.signed", "TextDb.ui_text"):
                new = "ContentText.%s%s" % (short, src[opens:end + 1])
            elif name == "TextDb.ui":
                key = code.literal(args[0]) if args else None
                if key is not None and key in self.english:
                    new = quoted(self.english[key])
                elif len(args) == 2 and args[0] == args[1]:
                    new = args[0]
            elif len(args) == 1:
                value = code.literal(args[0])
                if value is not None:
                    new = quoted(self.word(value))
                    self.count["words put where the call stood"] += 1
                    if self.word(value) != value:
                        self.count["  of them another word than the key (payload -> sticker ...)"] += 1
                elif args[0].startswith("String(") and code.close(src.index(args[0], opens) + 6) == src.index(args[0], opens) + len(args[0]) - 1:
                    new = args[0]
                elif short == "mark":
                    new = args[0]
                else:
                    new = "String(%s)" % args[0]
                    self.count["calls on a variable, now String(...)"] += 1
            if new is None:
                if hit.start() not in skipped and not before.rstrip(" ").endswith("func"):
                    self.by_hand(path, src, hit.start(), "a call the script cannot read")
                at = hit.end()
                continue
            self.count["calls: " + (name if name.startswith("TextDb") else short)] += 1
            src = src[:hit.start()] + new + src[end + 1:]
            at = hit.start()  # there may be another in its arguments

    def marked(self, src):
        """Lines that end in `# TR`: every string on them is a word."""
        out = []
        for line in src.split("\n"):
            if MARK.search(line) and not line.strip().startswith("#"):
                self.count["lines marked # TR"] += 1
                line = MARK.sub("", line)
                code = Code(line)
                for a, b, kind in reversed(spans(line)):
                    value = code.literal(line[a:b]) if kind == "str" and (a == 0 or line[a - 1] not in "&^$") else None
                    if value is not None and self.word(value) != value:
                        line = line[:a] + quoted(self.word(value)) + line[b:]
            out.append(line)
        return "\n".join(out)

    def plain(self, path, src):
        """Words that Godot itself translated because they stand in a Label: only those that read otherwise than their key matter."""
        for a, b, kind in spans(src):
            value = Code(src[a:b]).literal(src[a:b]) if kind == "str" else None
            if value and self.word(value) != value and not value.startswith("B_") and not re.match(r"^\w+\.\w+\.", value):
                self.by_hand(path, src, a, "a word whose English is another: is it shown as it stands? then write \"%s\"" % self.word(value).replace("\n", "\\n"))

    def gd(self, path):
        old = (ROOT / path).read_text(encoding="utf-8")
        src = self.marked(self.first(path, old))
        src = self.calls(path, src)
        src = re.sub(r"(?<![\w.])String\((\"(?:[^\"\\\n]|\\.)*\")\)", r"\1", src)
        src, gone = drop_lines(src, lambda l: bool(NODE_LINE.match(l)))
        self.count["lines about how a node translates itself"] += gone
        if path.startswith("scripts/"):
            src, gone = drop_lines(src, lambda l: bool(re.match(r"^\t+\w+(?:\.\w+)*\.set_meta\(UiFocus\.META_NO_SCALE, true\)$", l)))
            self.count["pad: marks of a focus look that is gone"] += gone
        for name in edits.MEMBERS.get(path, []):
            new = drop_member(src, name)
            if new is None:
                self.left.append(("edits.py names a member that is not there any more", path, name))
            else:
                src = new
                self.count["members taken out"] += 1
        for was, says in COMMENTS.get(path, []):
            if src.count(was) != 1:
                self.left.append(("comments.py: this stands there %d times" % src.count(was), path, was[:150].replace("\n", " / ")))
            else:
                src = src.replace(was, says)
                self.count["comments put right"] += 1
        src, gone = ASIDE.subn("", src)
        self.count["comments: a word in passing"] += gone
        self.save(path, old, src)
        if not path.startswith("tests/"):
            self.plain(path, src)
        named = {(w, src.count("\n", 0, m.start())): m.start() for w, rx in (("translation", REST_WORDS), ("pad", REST_PAD)) for m in rx.finditer(src)}
        for (kind, _), a in named.items():
            in_comment = any(s <= a < e and k == "com" for s, e, k in spans(src))
            self.by_hand(path, src, a, "%s, still named in %s" % (kind, "a comment" if in_comment else "the code"))

    def other(self, path):
        """Scenes and project.godot."""
        old = (ROOT / path).read_text(encoding="utf-8")
        new = re.sub(r"^(?:tooltip_)?auto_translate(?:_mode)? = .*\n", "", self.first(path, old), flags=re.M)

        def put(m):
            value = Code(m[2]).literal(m[2])
            if value is None or self.word(value) == value:
                return m[0]
            self.count["words in scenes"] += 1
            return m[1] + quoted(self.word(value))

        new = re.sub(r"^((?:text|tooltip_text|placeholder_text|title) = )(\"(?:[^\"\\]|\\.)*\")", put, new, flags=re.M)
        self.save(path, old, new)

    def run(self):
        names = subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\n")
        dead = [n for n in names if any(n == d or n == d + ".uid" or (d.endswith("/") and n.startswith(d)) for d in edits.FILES)]
        for name in edits.FILES:
            if name not in names:
                self.left.append(("edits.py names a file that is not there any more", name, ""))
        for path in names:
            if path in dead or path in edits.NEW or path.startswith(("addons/", "tools/cleanup/", "docs/")):
                continue
            if path.endswith(".gd"):
                self.gd(path)
            elif path.endswith(".tscn") or path in edits.FIRST:
                self.other(path)
        self.count["files taken out"] = len(dead)
        if self.write:
            subprocess.run(["git", "rm", "-q", "-f", "--", *dead], cwd=ROOT, check=bool(dead))
            for path, text in edits.NEW.items():
                (ROOT / path).write_text(text, encoding="utf-8", newline="")
        self.count["files changed"] = len(self.files)

    def report(self):
        for key in sorted(self.count):
            print("%6d  %s" % (self.count[key], key))
        whys = Counter(re.sub(r'then write ".*"', "then write ...", w, flags=re.S) for w, _, _ in self.left)
        print("\nLeft for a hand: %d places" % len(self.left))
        for why, n in whys.most_common():
            print("%6d  %s" % (n, why))
        if self.write:
            rows = ["# Left for a hand", "", "Written by `english_keyboard.py --write`. Not to be committed.", ""]
            for why in sorted({w for w, _, _ in self.left}):
                rows += ["## " + why, *("- `%s` %s" % (p, "`%s`" % t if t else "") for w, p, t in self.left if w == why), ""]
            (ROOT / "tools/cleanup/LEFT.md").write_text("\n".join(rows), encoding="utf-8")


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--write", action="store_true")
    job = Job(ap.parse_args().write)
    job.run()
    job.report()
