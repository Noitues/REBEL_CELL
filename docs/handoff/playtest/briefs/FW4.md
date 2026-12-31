# FW4: four-wedge look proof, pass 4 (art-pass answers on FW3)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-b/fw-lab @ 1bdf3016c (FW3; read docs/handoff/STATE_screens.md + its commit). Continue on port-b/fw-lab.
Kit: tools/fw_lab/kit (art-pass 9d594493; refresh if art-pass has a newer port/ commit). Score on bands v3.
Art-pass rulings on FW3: the CPU paint bake is fine for the lab (the shader move is B3), on ONE condition: the bake runs only
when a wedge changes, never per frame (UNREACHABLE item 8). Add a test for that.
Items:
1. Circled wedge numbers: they still read as a slashed "0"; render the state's number cleanly (glyph + ring as in the ref).
2. Big white wedge values ("2", "1" in idle / spin_end) sit off the reference: check the anchor + baseline against
   cards_layout / _state.json.
3. Card FORTIFY: the 3's ink rim, the title's paper rim, halftone as a texture sampled in sticker UV (UNREACHABLE item 3);
   the title is narrower and less tilted than the ref: check the tag11 transform in cards_layers.json.
4. SEND IT: stamp glyph cut-outs, rect shapes and hit arcs (from placements / outlines_sendit.json).
5. The bake-on-change rule + its test.
Owns / Not: as FW1-FW3.
Done when: `check.py pre --base 1bdf3016c` green; sheet D:/rc_tmp/captures/fw4/parity_sheet.png + parity.json; in-band
count per still vs FW3; top 3 gaps with crops.
Stop when: 2 h or 150k context, or 1 h without the in-band count rising -> commit, HANDOFF with the top 3 gaps.
Report: the RESULT block of common.md, <= 15 lines.
