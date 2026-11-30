# City raid grids (RGD1)

The port's real raid grids (`RaidGrid`, one per raid stop), exported so the browser prototype can play raids on them
without Godot. Generated, never hand-edited.

## Rerun

```
godot --headless --path . res://tools/raid/rgd1_grid_dump.tscn -- --seeds=1-12 --out=res://tools/proto_web/export/city_grids
```

Headless, one process, about 1 min. Deterministic (sorted keys, no timestamps): two runs give byte-identical files
(verified 2026-11-29, all 13 files `cmp`-equal). Raids are built exactly as `tools/raid/rb1_free_cells.gd` does: a fresh
city-mode campaign per (seed, row 0..4, target column 1..3), that row's sites 1..column claimed, the target's operative
stationed there with one launch, `begin_raid` at the first Heat mark. Every stop `i` is `BCampaignRaid.stop_grid(i)`.

## Files

- `index.json`: `config` (values read from config at export time), `seeds` [{seed, file, raids}], `grids` (total, 433), `order`.
- `seed_NN.json`: `{seed, entry_gap, raids: [{seed, row, col, entry_gap, stops: [{stop, stop_id, grid}]}]}`.
  Raids in order row 0..4 x col 1..3 (15 per seed). `stop` = route stop index (0 = first), `stop_id` = site id or HQ id.
  `entry_gap` = `BCityConfigData.raid_entry_gap` (4).

## Grid fields (RaidGrid -> prototype name from `gridFromLayout`, campaign_auto.html)

| JSON | Prototype | Note |
|---|---|---|
| layout_id | `layout` (L.id) | city layouts are `city_<hash>_<stop>` |
| w, h | `W`, `H` | |
| np | `np` | number of paths |
| hq | `hq` | cell id (`y*W+x`) |
| manhattan | `manhattan` | |
| cells[] | `cells` | `{id,x,y,road,paths,idx,entry,entries,hq,water,spur}`, same names; `idx` keys are path ids (strings in JSON) -> index along that path |
| paths[] | `paths` (PP) | `{id,name,cells,n}`; the prototype's `col` (colour) is drawn by the page, not exported |
| inter, choke | `inter`, `choke` | cell ids |
| spot_cells | `spotCells` | |
| turret_cells | `turretCells` | |
| sites[] | `sites` | `{id,cell,path,idx,claimed,source}` |
| road_all | `roadAll` | road cells that are not the HQ |
| city | (none) | `{origin:[i,j], cell_lots}`: where the grid lies on the city; not used by the page |

The page's `used`, `layoutName`, `cheb` and `near` are not exported (`cheb` / `near` are `RaidGrid.cheb` / `near`; derive
them from x, y).

## Config the grids came from (index.json `config`, read at export, nothing hard-coded)

raid_entry_gap 4, raid_stop_spacing_lots 9, raid_cell_lots_min 1, site_raid_cell_lots 1, route_pass_lots 4,
grid_w 9, grid_h 5 (RaidContent cfg), camp_gap 2, spot_beside 2.

## Sample

`seed_01.json` -> `raids[0]` = row 0, col 1; `stops[0].grid` is a 9x5 grid with `layout_id` `city_1038056430426598533_0.2`
and a `sites` entry such as `{"cell":23,"claimed":true,"id":"A1","idx":6,"path":0,"source":false}`.
