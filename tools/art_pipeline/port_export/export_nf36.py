"""NF36: workshop weapon cards kit, gate / lure as one connected sticker + a connected-silhouette rule for all 22 kinds. Wraps export_nf35 (kit, compositor, check).
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf36.py merge [--kit D:/rc_tmp/critic/nf36/kit]   copy the baked kit to refs/workshop/ and rewrite golden/ (19 cards + frame)
    python tools/art_pipeline/port_export/export_nf36.py compose --card ID [--state rest|hover|selected|poor] --out f.png
    python tools/art_pipeline/port_export/export_nf36.py check     goldens recomposed (+-1), layout rules on all 44 cards, and the connected rule on all 22 kinds
Connected rule (per kind, from kinds/png2x/KIND_mask.png + KIND_rim.png): (1) the sticker silhouette (body mask + die-cut rim) is ONE connected component;
(2) the body mask grown by 1 game px (the ink key line) is ONE component, so no part floats free inside the rim (stricter: what the eye reads as 'one piece').
Baked by fw1 tools/art_pipeline/workshop/nf36_bake.py (nf36_kinds on top of nf35_kinds)."""
import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import export_nf35 as X35
import export_nf34 as E

E.KIT_DEFAULT = "D:/rc_tmp/critic/nf36/kit"

def components(kit_root, kn):
    """-> (n components of mask|rim, n components of mask grown 1 game px)"""
    m = np.asarray(Image.open(f"{kit_root}/kinds/png2x/{kn}_mask.png"))[..., 3] > 127
    r = np.asarray(Image.open(f"{kit_root}/kinds/png2x/{kn}_rim.png"))[..., 3] > 127
    return ndi.label(m | r)[1], ndi.label(ndi.binary_dilation(m, iterations=E.S))[1]

def connected_errors(kit):
    errs, rep = [], {}
    for kn in kit.kinds:
        a, b = components(kit.root, kn); rep[kn] = dict(sticker=a, body_1px=b)
        if a != 1: errs.append(f"kind {kn}: sticker silhouette has {a} pieces")
        if b != 1: errs.append(f"kind {kn}: body has {b} pieces at 1 px")
    return errs, rep

_run = E.run_check
def run_check(kit, quiet=False):
    errs, rep = _run(kit, quiet); ce, cr = connected_errors(kit); rep["connected"] = cr; return errs + ce, rep
E.run_check = run_check

if __name__ == "__main__": E.main()
