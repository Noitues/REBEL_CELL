# VP1P notes: panel pictograms

Kit: `scripts/ui/kit/hq_stickers/panel_pictograms.gd` (`PanelPictograms`, keys prefixed `pnl_`, same draw signature as TalentPictograms).
Test: `tests/unit/test_vp1p_panel_pictograms.gd` (fast). Capture: `tools/b_capture/vp1p/vp1p_sheet.tscn`. Sheet: `D:/rc_tmp/critic/vp1p/vp1p_sheet.png`.

## Keys
- Bench assist: `pnl_sapper`, `pnl_hacker`, `pnl_gunner`, `pnl_fixer` (`PanelPictograms.class_key(cls)` maps SAPPER/HACKER/GUNNER/FIXER, "" otherwise).
- Autoclave boss panel: `pnl_held` (wedge fan + hold bar), `pnl_barrier` (brick wall), `pnl_quarantine` (dashed box, outline only),
  `pnl_sealed` (padlock), `pnl_wiped` (wedge with cleanse arc), `pnl_endturn` (arrow into stop bar).

## Seam the port wires (not done here)
1. `scripts/ui/kit/hq_stickers/talent_sticker_kit.gd:277` (`TalentStickerKit.icon`, the one place BIconRow's `_IconDraw` draws through):
   `if PanelPictograms.has_key(key): PanelPictograms.draw(ci, key, r, icon_ink(field), field, 1.0, px_scale); return` before the TalentPictograms call.
2. `scripts/ui/b/b_fight_assist_panel.gd:61-69` (`class_key`): return `PanelPictograms.class_key(cls)` (replaces BOMBARD/SLOW/DAMAGE/BLOCK).
3. `scripts/ui/b/boss1_panel.gd` rows(): lines 122 and 125 KIT -> `"pnl_held"`; 127 BLOCK -> `"pnl_barrier"`; 138 SLOW -> `"pnl_quarantine"`;
   144 BLOCK -> `"pnl_sealed"`; 148 SHRED -> `"pnl_wiped"`; 151 NEUTRAL -> `"pnl_endturn"`.

Row icon is 12 px inside the 20 px sticker; MIN_PX 3 makes knock-outs 0.25 of the icon there, so shapes are blocky by design. Greyscale reads (sheet).
No red, no people. The sheet's "row (port)" column imitates BIconRow by hand (the kit is not wired yet).

READY
