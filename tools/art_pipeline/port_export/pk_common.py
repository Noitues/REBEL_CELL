"""PK1 exporter shared helpers: build an HTML page from the fw1 / wv1 generator JS (read-only), run headless Edge.
Never writes into the source worktrees (bytecode off)."""
import os, subprocess, sys, shutil, tempfile, json, re
sys.dont_write_bytecode = True
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
FW1 = os.environ.get("PK_FW1", r"D:/rc_art/fw1")
WV1 = os.environ.get("PK_WV1", r"D:/rc_art/wv1")
FW_DIR = os.path.join(FW1, "tools", "art_pipeline", "fourwedge")
WV_DIR = os.path.join(WV1, "tools", "art_pipeline", "wheel")
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "..", "docs", "handoff", "art_fw1", "port"))


def rd(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def fw_files():
    """FW22 file chain + NF1 (the 20 v21 cards added after the lock), read from the fw1 build scripts (build_nf1 -> build_fw22 -> ... -> build_fw9).
    The NF1 files only add cards (ROWS16 / ctx16 append 67..86); the 65 locked faces render unchanged. PK_NO_NF1=1 gives the FW22 chain."""
    sys.path.insert(0, FW_DIR)
    if not os.environ.get("PK_NO_NF8") and not os.environ.get("PK_NO_NF7") and not os.environ.get("PK_NO_NF6") and not os.environ.get("PK_NO_NF4") and not os.environ.get("PK_NO_NF2") and not os.environ.get("PK_NO_NF1") and os.path.exists(os.path.join(FW_DIR, "build_nf8.py")):
        import build_nf8 as bn8  # NF8: CORRODE + THORNS cards, pictos CORRODE / THORNS / CHARGED (nf8_pictos.js, nf8_cards.js); PK_NO_NF8=1 gives the NF7 chain
        return list(bn8.NF8_KIT_FILES)
    if not os.environ.get("PK_NO_NF7") and not os.environ.get("PK_NO_NF6") and not os.environ.get("PK_NO_NF4") and not os.environ.get("PK_NO_NF2") and not os.environ.get("PK_NO_NF1") and os.path.exists(os.path.join(FW_DIR, "build_nf7.py")):
        import build_nf7 as bn7  # NF7: EXPOSED glyph C in the EXPOSED clover + WILDFIRE (nf7_cards.js); PK_NO_NF7=1 gives the NF6 chain
        return list(bn7.NF7_KIT_FILES)
    if not os.environ.get("PK_NO_NF6") and not os.environ.get("PK_NO_NF4") and not os.environ.get("PK_NO_NF2") and not os.environ.get("PK_NO_NF1") and os.path.exists(os.path.join(FW_DIR, "build_nf6.py")):
        import build_nf6 as bn6  # NF6: power rings tinted by family + icons overlapping the ring (nf6_cards.js); PK_NO_NF6=1 gives the NF4 chain
        return list(bn6.NF6_KIT_FILES)
    if not os.environ.get("PK_NO_NF4") and not os.environ.get("PK_NO_NF2") and not os.environ.get("PK_NO_NF1") and os.path.exists(os.path.join(FW_DIR, "build_nf4.py")):
        import build_nf4 as bn4  # NF4: EXPOSED clover + power rings 2B (nf4_cards.js); PK_NO_NF4=1 gives the NF2 chain
        return list(bn4.NF4_FILES)
    if not os.environ.get("PK_NO_NF2") and not os.environ.get("PK_NO_NF1") and os.path.exists(os.path.join(FW_DIR, "build_nf2.py")):
        import build_nf2 as bn2
        return list(bn2.NF2_FILES)
    if not os.environ.get("PK_NO_NF1") and os.path.exists(os.path.join(FW_DIR, "build_nf1.py")):
        import build_nf1 as bn
        return list(bn.NF1_FILES)
    import build_fw22 as b22
    return list(b22.FW22_FILES)


def fw_fonts():
    import build_fw9 as b9
    return b9.FAMS, b9.LOAD


def page(files, extra_js, body_js, dirp=None, bg="#0a0c10"):
    fams, load = fw_fonts()
    dirp = dirp or FW_DIR
    fl = "".join("&family=" + f for f in fams)[1:]
    loads = ",".join("document.fonts.load('900 40px \"%s\"')" % f for f in load)
    return ("<!doctype html><meta charset=utf-8><title>pk</title>"
            '<link rel="stylesheet" href="https://fonts.googleapis.com/css2?' + fl + '&display=swap">'
            "<style>html,body{margin:0;background:%s}svg{display:block}</style><body>" % bg
            + "".join("<script>" + rd(os.path.join(dirp, f)) + "</script>" for f in files if os.path.exists(os.path.join(dirp, f)))
            + "<script>" + extra_js + "</script>"
            + "<script>Promise.all([%s]).finally(()=>{%s});</script>" % (loads, body_js))


def edge(args, html_path, budget=12000):
    prof = tempfile.mkdtemp(prefix="pkedge_")
    try:
        r = subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--user-data-dir=" + prof,
                            "--virtual-time-budget=%d" % budget] + args + ["file:///" + html_path.replace("\\", "/")],
                           timeout=300, capture_output=True)
        return r.stdout.decode("utf-8", "replace")
    finally:
        shutil.rmtree(prof, ignore_errors=True)


def dump_json(html_path, budget=15000):
    dom = edge(["--dump-dom"], html_path, budget)
    m = re.search(r'<pre id="pk_out"[^>]*>(.*?)</pre>', dom, re.S)
    if not m:
        sys.exit("no pk_out in dump; head: " + dom[:300])
    import html
    return json.loads(html.unescape(m.group(1)))


def shot(html_path, png, w, h, transparent=False, budget=12000):
    a = ["--screenshot=" + png, "--window-size=%d,%d" % (w, h)]
    if transparent:
        a.append("--default-background-color=00000000")
    edge(a, html_path, budget)
