"""Render actual Godot character meshes with controlled studio lighting."""
import bpy,sys
from mathutils import Vector
src,dst,*mode=sys.argv[sys.argv.index("--")+1:]
faces="faces" in mode
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=src)
scene=bpy.context.scene
floor=bpy.data.materials.new("Studio floor");floor.diffuse_color=(.17,.18,.20,1)
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.018));bpy.context.object.data.materials.append(floor)
target=Vector((0,0,1.57 if faces else .91))
def area(pos,power,size,color):
 bpy.ops.object.light_add(type="AREA",location=pos);o=bpy.context.object;o.data.energy=power;o.data.shape="DISK";o.data.size=size;o.data.color=color;o.rotation_euler=(target-o.location).to_track_quat("-Z","Y").to_euler()
area((1,-3,3.8),440 if faces else 780,3,(1,.94,.87))
area((-3,-1,2.4),320 if faces else 560,3,(.88,.94,1))
area((0,3,3.0),420 if faces else 700,2.3,(1,.98,.92))
bpy.ops.object.camera_add(location=(0,-6,1.63 if faces else 1.65))
cam=bpy.context.object;cam.rotation_euler=(target-cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.type="ORTHO";cam.data.ortho_scale=1.48 if faces else 3.65;scene.camera=cam
scene.world.color=(.065,.065,.065)
scene.render.engine="CYCLES";scene.cycles.samples=64;scene.cycles.use_denoising=False
scene.render.resolution_x=2000;scene.render.resolution_y=820 if faces else 1220;scene.render.resolution_percentage=100
scene.view_settings.view_transform="AgX";scene.view_settings.look="AgX - Medium High Contrast";scene.view_settings.exposure=-.45;scene.render.image_settings.file_format="JPEG";scene.render.image_settings.quality=96
scene.render.filepath=dst;bpy.ops.render.render(write_still=True)
