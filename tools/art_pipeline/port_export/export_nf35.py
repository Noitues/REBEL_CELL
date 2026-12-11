"""NF35: workshop weapon cards kit, gun poses + device identity (22 kinds). Same compositor + check as NF34 (export_nf34), pointed at the NF35 kit.
Run from art-pass:
    python tools/art_pipeline/port_export/export_nf35.py merge [--kit D:/rc_tmp/critic/nf35/kit]   copy the baked kit to refs/workshop/ and rewrite golden/ (17 cards + frame)
    python tools/art_pipeline/port_export/export_nf35.py compose --card ID [--state rest|hover|selected|poor] --out f.png
    python tools/art_pipeline/port_export/export_nf35.py check     goldens recomposed (+-1) and layout rules on all 44 cards
Baked by fw1 tools/art_pipeline/workshop/nf35_bake.py (nf35_kinds on top of nf34_*)."""
import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import export_nf34 as E

E.KIT_DEFAULT = "D:/rc_tmp/critic/nf35/kit"
E.GOLDEN8 = [("tesla", "rest"), ("shotgun", "rest"), ("laneg", "rest"), ("mine", "rest"), ("barricade", "rest"), ("pistol", "rest"), ("mortar", "rest"), ("cryo", "rest"),
             ("rail", "rest"), ("long", "rest"), ("gauss", "rest"), ("therm", "rest"), ("decoy", "rest"), ("beacon", "rest"), ("drone", "rest"), ("gate", "rest"), ("lure", "rest"), ("sentry", "rest"), ("tar", "rest")]

if __name__ == "__main__": E.main()
