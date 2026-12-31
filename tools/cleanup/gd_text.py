"""Reads GDScript just well enough to change calls, statements and members safely: strings and comments are never mistaken for code."""
import re


def spans(src):
    """(start, end, kind) of every string and comment, in order; kind = "str" or "com". A string's span starts at its quote."""
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if c == "#":
            j = src.find("\n", i)
            j = n if j < 0 else j
            out.append((i, j, "com"))
            i = j
        elif c in "\"'":
            q = c * 3 if src.startswith(c * 3, i) else c
            j = i + len(q)
            while j < n and not src.startswith(q, j):
                j += 2 if src[j] == "\\" else 1
            j += len(q)
            out.append((i, j, "str"))
            i = j
        else:
            i += 1
    return out


class Code:
    """`src` with a mask of what is code."""

    def __init__(self, src):
        self.src = src
        self.spans = spans(src)
        m = bytearray(b"\x01" * len(src))
        for a, b, _ in self.spans:
            m[a:b] = b"\x00" * (b - a)
        self.mask = m

    def is_code(self, i):
        return bool(self.mask[i])

    def close(self, i):
        """Where the bracket at `i` closes."""
        depth = 0
        for j in range(i, len(self.src)):
            if self.mask[j]:
                if self.src[j] in "([{":
                    depth += 1
                elif self.src[j] in ")]}":
                    depth -= 1
                    if depth == 0:
                        return j
        return -1

    def args(self, i):
        """The arguments of the call whose bracket opens at `i`."""
        end, out, at, depth = self.close(i), [], i + 1, 0
        for j in range(i + 1, end):
            if self.mask[j]:
                if self.src[j] in "([{":
                    depth += 1
                elif self.src[j] in ")]}":
                    depth -= 1
                elif self.src[j] == "," and depth == 0:
                    out.append(self.src[at:j].strip())
                    at = j + 1
        last = self.src[at:end].strip()
        return out + ([last] if last else [])

    def literal(self, text):
        """The value of `text` when it is one plain string and nothing else, else None."""
        s = spans(text)
        if len(s) == 1 and s[0][0] == 0 and s[0][1] == len(text) and text[0] in "\"'" and not text.startswith(text[0] * 3):
            return unescape(text[1:-1])
        return None


def unescape(body):
    out, i = "", 0
    while i < len(body):
        if body[i] == "\\" and i + 1 < len(body):
            out += {"n": "\n", "t": "\t"}.get(body[i + 1], body[i + 1])
            i += 2
        else:
            out += body[i]
            i += 1
    return out


def quoted(text):
    return '"%s"' % text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t")


def indent(line):
    return len(line) - len(line.lstrip("\t"))


def drop_lines(src, wanted):
    """Takes out every one-line statement for which `wanted(line)` is true; a block that is empty then gets a `pass`. -> (source, how many)."""
    lines, gone = src.split("\n"), 0
    i = 0
    while i < len(lines):
        if not wanted(lines[i]):
            i += 1
            continue
        gone += 1
        depth = indent(lines[i])
        before = next((k for k in range(i - 1, -1, -1) if lines[k].strip() and not lines[k].strip().startswith("#")), -1)
        after = next((k for k in range(i + 1, len(lines)) if lines[k].strip() and not lines[k].strip().startswith("#")), -1)
        opens = before >= 0 and lines[before].split("  #")[0].rstrip().endswith(":") and indent(lines[before]) < depth
        if opens and (after < 0 or indent(lines[after]) < depth):
            lines[i] = "\t" * depth + "pass"
            i += 1
        else:
            del lines[i]
    return "\n".join(lines), gone


def drop_member(src, name):
    """Takes out the top-level const, var, signal or func `name` with the comment above it. -> source, or None when there is none."""
    lines = src.split("\n")
    head = re.compile(r"^(static func|static var|func|const|var|signal|@export var|@onready var) %s\b" % re.escape(name))
    at = next((i for i, l in enumerate(lines) if head.match(l)), -1)
    if at < 0:
        return None
    end = at + 1
    if "func " in lines[at].split("(")[0] or lines[at].rstrip().endswith(":"):
        while end < len(lines) and (not lines[end].strip() or lines[end][0] in "\t)"):
            end += 1
        while end > at + 1 and not lines[end - 1].strip():
            end -= 1
    else:
        code = Code("\n".join(lines[at:]))
        first = next((i for i, c in enumerate(code.src) if c in "([{" and code.is_code(i)), -1)
        eol = code.src.find("\n")
        if 0 <= first < (eol if eol >= 0 else len(code.src)):
            end = at + code.src[: code.close(first)].count("\n") + 1
    start = at
    while start > 0 and lines[start - 1].startswith("##"):
        start -= 1
    while end < len(lines) and not lines[end].strip() and start > 0 and not lines[start - 1].strip():
        end += 1
    return "\n".join(lines[:start] + lines[end:])
