# STATE city (PCN1 fix round), branch port-b/pcn1

## Update (fix round 2)
- Fix 1 captured: the dive shows the street through lit buildings, those between camera and street hidden (D:/rc_tmp/port_b/pcn1/pcn1_jackin_sheet.png).
- Fix 2: `pcn1_land_hold` (0.7 s) is added before K_ENTRY in BStreetView._on_zoom_landed but does not show: the plate dress (_sync_plate via
  _place()) appears at landing (f70 -> f74), so rooms, pen and stickers arrive at once. Hide plate / rooms / pen until the hold ends; slow entry_mark.
- Fix 4: not done. In the t5_lost csv pitch goes 14 -> 8 -> 40 and ortho 31 -> 108 over f60-204, so the camera exits, but the picture stays the
  frozen street (plate=true until f160). Suspect the picture / plate is not re-rendered during K_EXIT. A won street was not captured.
- Fix 5: sheets labelled by beat with the frame noted: D:/rc_tmp/port_b/pcn1/beats.py.

Done and committed (de0c56c15): fix 1 coded, NOT captured. CityZoomStreet.dive_hide (set by CityZoomToRun for the whole dive): full melt at any focus,
the staged run's fixed classes bypassed, every non-host prism whose centre is within (zr_window_bu + lot_bu) of the eye-to-focus line is hidden
(_hide_corridor). Check on a capture that frames 6-10 no longer fly through dark slabs; if slabs remain they are LOD / unlit far prisms: look at zr_far_dim.

Not done:
- Fix 2 (beats 8-11): on landing the dive cuts to the street plate in 2 frames (capture f68 -> f72) and REVEAL / MARK play in ~0.5 s: no facade-only hold,
  no bits dissolve, pen draws in a blink. Hook: BStreetMotion K_ENTRY (entry_reveal 1.82 s, entry_mark ...) and BStreetView._on_zoom_landed; the
  plate (2D picture) replaces the 3D view at the landing. Needs: hold with rooms and pen hidden (facades + dirt / pipes), then BRoomFx-style bits dissolve
  of the facade, then the pen traces over entry_mark with slower write, then stickers slap, then interaction on.
- Fix 4 (NR14): the exit's street side shows no zoom-out on a lost street (t5_lost: held on the plate, then a cut to the map at f220). Won street not
  captured. Check CityZoomMotion K_EXIT / K_CITY_OUT and BGame._leave_street: bmo.play(K_EXIT) may be ignored from the lost framing.
- Fix 5: sheets labelled with CY5 / NR14 beat numbers and a beat-to-frame legend (D:/rc_tmp/port_b/pcn1/sheet.py draws frame labels only).
- Captures: blocked. Windowed Godot PID 17836 (the first capture, killed by its runner's timeout but the child lives) is still running; the user was asked
  to end it. Capture: tools/b_capture/pcn1_capture.tscn (jack-in, `in/`) and street_flow_capture.tscn --only=t5_lost (jack-out), 1280x720, --fixed-fps 30.
