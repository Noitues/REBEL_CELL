# FW8: red SEND IT stamp from stamp_d (designer "A, crisp and bold", 2026-12-07) - then art-pass lock check

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-b/fw-lab @ e0601cd2c (FW7). Continue on port-b/fw-lab.
Kit: refresh tools/fw_lab/kit from D:/rc_art/art-pass @ a852e7c4, docs/handoff/art_fw1/port (BIO2 9b538e3b: refs/wheel, vectors,
placements, bands v3 re-exported; BIO3 a852e7c4: PAYLOAD card refs). Score on the refreshed bands v3.
Item:
1. The red SEND IT stamp draws from port/refs/icons/biohazard_stamp.svg + biohazard.json: stamp_d (one path, no filter),
   stamp_grow 1.12 px, stamp_scale 0.5719, stamp_ring_ratio = 75% of the ring's inner diameter (ring r38, stroke 5).
   Crisp at final raster scale; only the ring keeps its torn edge. Every stamp site in the stills. Nothing else changes.
2. PAYLOAD card (BIO3): art is now BIO_D (body_d) at 1.85x, centre y -4, as shadow / paper / ink strokes + the purple
   halftone print, no masks, no inner ink lines. Draw it from the refreshed vector svg + layers and capture PAYLOAD again
   (ref | godot crop, in-band vs FW7).
Owns / Not: as FW1-FW7. Not: anything but the stamp and the PAYLOAD art (halo, captions, cards, paint, outline stay as FW7).
Done when: `check.py pre --base e0601cd2c` green; sheet D:/rc_tmp/captures/fw8/parity_sheet.png + parity.json; in-band
per still vs FW7 (say which counts moved because of the refreshed refs); stamp crop pair ref | godot at 4x.
Stop when: 60 min or 100k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 12 lines.
