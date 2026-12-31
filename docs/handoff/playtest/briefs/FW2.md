# FW2: four-wedge look proof, pass 2 (PK2 kit)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: branch port-b/fw-lab @ 0a7d00dcb (FW1, read its report in the commit + tools/fw_lab). Continue on port-b/fw-lab.
Kit: art-pass @ 11b1bc22, D:/rc_art/art-pass/docs/handoff/art_fw1/port/ (README "new in PK2"); refresh tools/fw_lab/kit/ from it.
- Cards: refs/vector/cards/ (65 SVGs + per-role layers, cards_layers.json; "decomposed" flag). Layer SVGs = geometry/reference
  only (Godot's importer drops text + filters); build FORTIFY from the layers + cards_layers.json transforms.
- Wheel: refs/vector/wheel/<still>/ role layers + per-wedge paper / paint / ink; pen strokes refs/wheel/<still>_pen.json,
  drawn with the port's grease-pen kit (find it under scripts/ui/kit; name it in the report).
- Icons: refs/icons/ (SVG + 128/256 PNG): replace the FW1 polygons.
- SEND IT lighting: "sendit_lighting" in each _state.json (no scan ring in the five stills).
- Parity: refs/bands.json + D:/rc_art/art-pass/tools/art_pipeline/port_export/parity_v2.py (ref, test, mask -> JSON verdicts;
  blur sigma 4 + Sobel SSIM, reseed-calibrated bands). Use it as the verdict; keep the FW1 sheet layout (ref | Godot | diff).
- Fonts: Anton, Permanent Marker in repo; Bungee / Big Shoulders Stencil Display / IBM Plex Mono missing (download awaits the
  designer): closest substitutes in the repo, listed in the report.
Owns / Not: as FW1 (tools/fw_lab, its test; no scripts/core, scripts/state, takeover fight, existing combat views).
Done when: `check.py pre --base 0a7d00dcb` green; sheet D:/rc_tmp/captures/fw2/parity_sheet.png + parity_v2 verdicts in
D:/rc_tmp/captures/fw2/parity.json; in/out-of-band count per still; top 3 gaps with crops for what stays out.
Stop when: 2 h or 150k context, or 1 h without the in-band count rising -> commit, HANDOFF with the top 3 gaps.
Report: the RESULT block of common.md, <= 15 lines.
