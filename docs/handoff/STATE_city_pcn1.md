# STATE city (PCN1), branch port-b/pcn1

## Round pcn1b (Opus): CY5 beats 8-12 and NR14 done, captured
Cause found: the netrun "plate" is the N3D stage's picture (`BStreetView._stage_tex`, NetrunN3dStage) drawn over the 3D city as soon as
the dive ends (`stage_on()` is false only while zooming). It replaced the 3D view in one frame at landing (pen and stickers AUTO-written in
~0.4 s), hid K_ENTRY's 3D REVEAL, and covered the moving 3D camera through K_EXIT (the "frozen frame").

- BStreetCine (scripts/ui/b/b_street_cine.gd): the swap as beats. ARRIVE: hold 3D facades (pcn1_land_hold), bits dissolve to the plate
  (shaders/netrun3d/n3d_bits_dissolve + BRoomFx.front per room, pcn1_land_dissolve), pen trace start -> end (pcn1_pen_trace; NetrunN3dMarks
  set_reveal / trace_progress), stickers slap one by one (pcn1_sticker_stagger), then K_ENTRY lands at once. DEPART (BStreetView.depart,
  awaited in BGame._leave_street before K_EXIT): pen wipe + sticker peel, walls rise with bits, plate dissolves to 3D; `_plate_off` keeps the
  3D city shown through K_EXIT.
- K_EXIT dive back = the jack-in path reversed in full (zr_mo_exit_rise_k 1.0, linear share), dive_hide on during it; from WIDE it starts
  at the dive (the cine already sealed). BJackRun.jack_out fades the street's last frame over the map (pcn1_end_fade), its tweens on the
  game clock (fixed-fps captures now show true pace). One press: zoom skip lands the arrival; depart skip lands K_EXIT + map at once.
- Sheets: D:/rc_tmp/port_b/pcn1/pcn1_jackin_sheet.png, pcn1_end_sheet.png (beats.py; captures cap11 won, cap12 --lost=1).

## Left / notes
- The reversed dive ends at CityZoomTo.city_pose (lower than the map's camera): the fade bridges it, but the two framings differ (the
  jack-in has the same jump map -> street city pose).
- Lost street: K_T4_LOST's lost-room wall rises on the 3D rooms under the plate, so it does not show (PCN2 territory: room <-> combat).
- GO / STAY slap needs an advance offer; the capture's fake exit has none (BMapView.jack_slap untouched).
- D (dark slabs in the dive): not done.
