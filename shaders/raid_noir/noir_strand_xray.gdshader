// A-196 int14: the TARGET leg's x-ray copy (noir_strand without the depth test), drawn at RaidNoirStageLook
// leg_xray_k so the gold leg reads through the towers it runs behind.
// A-196 raid noir stage: street light strands and raid leg braids on ribbon meshes (RaidNoirStage). UV.x = the
// length along the ribbon (BU), UV.y = across it (BU, 0 on its centre line). COLOR.rgb = the leg's ink (legs),
// COLOR.a = the leg's strength (legs) or the street chain's hash (streets). Additive, unlit, drawn on the wet
// ground. Streets: three soft strands with a warm core, a blue mid and a wide blue halo, each weaving as a sine,
// faded with the distance from the plan's focus and dimmed next to the route. Legs: three woven strands, a whitened
// core and a halo in the leg's ink. Every number comes from RaidNoirStageLook (the stage sets these uniforms).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;

#include "res://shaders/lib/rc_common.gdshaderinc"
#include "res://shaders/raid_noir/noir_strand_body.gdshaderinc"
