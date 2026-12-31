"""Blender smoke script for tools/dev/blender_run.py: build a cube, export it as glb, render a tiny frame.

    python tools/dev/blender_run.py --script tools/dev/blender_probe.py --log D:/rc_tmp/bl/probe.log -- --out D:/rc_tmp/bl
Prints PROBE lines; raises (non-zero exit) if an export or render file is missing.
"""

import sys
from pathlib import Path

import bpy

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
out = Path(args[args.index("--out") + 1]) if "--out" in args else Path(bpy.app.tempdir or ".")
out.mkdir(parents=True, exist_ok=True)
print("PROBE blender", bpy.app.version_string)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.mesh.primitive_cube_add(size=2)
cube = bpy.context.active_object
cube.name = "rc_probe_cube"
glb = out / "probe_cube.glb"
bpy.ops.export_scene.gltf(filepath=str(glb), export_format="GLB", use_selection=True)
cam_data = bpy.data.cameras.new("cam")
cam = bpy.data.objects.new("cam", cam_data)
bpy.context.scene.collection.objects.link(cam)
cam.location = (6, -6, 4)
cam.rotation_euler = (1.1, 0, 0.785)
bpy.context.scene.camera = cam
light = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
bpy.context.scene.collection.objects.link(light)
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 160, 90, 100
png = out / "probe_render.png"
sc.render.filepath = str(png)
bpy.ops.render.render(write_still=True)
for p in (glb, png):
    if not p.exists() or p.stat().st_size == 0:
        raise RuntimeError(f"missing output {p}")
    print("PROBE wrote", p, p.stat().st_size, "bytes")
print("PROBE OK")
