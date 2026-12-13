"""Run inside Blender with factory settings."""
import bpy
import time

scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 32
scene.cycles.use_denoising = False
scene.cycles.use_adaptive_sampling = False
scene.render.resolution_x = 960
scene.render.resolution_y = 540
scene.render.resolution_percentage = 100
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -1))
start = time.perf_counter()
bpy.ops.render.render()
print("RENDER_SEC", time.perf_counter() - start)
