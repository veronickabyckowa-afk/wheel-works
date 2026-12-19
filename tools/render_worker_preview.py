"""Render actual posed Godot meshes, no generated images or external assets."""
import bpy,sys
from mathutils import Vector
src,dst=sys.argv[sys.argv.index("--")+1:]
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=src)
scene=bpy.context.scene
floor=bpy.data.materials.new("Concrete");floor.diffuse_color=(.21,.23,.26,1)
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.018));bpy.context.object.data.materials.append(floor)
target=Vector((0,0,.92))
def area(pos,power,size,color):
 bpy.ops.object.light_add(type="AREA",location=pos);o=bpy.context.object;o.data.energy=power;o.data.shape="DISK";o.data.size=size;o.data.color=color;o.rotation_euler=(target-o.location).to_track_quat("-Z","Y").to_euler()
area((1,-4,4),950,4,(1,.91,.80));area((-4,-1,3),650,3,(.82,.91,1));area((0,4,3.8),800,3,(1,.97,.9))
bpy.ops.object.camera_add(location=(1.15,-7,2.1));cam=bpy.context.object;cam.rotation_euler=(target-cam.location).to_track_quat("-Z","Y").to_euler();cam.data.type="ORTHO";cam.data.ortho_scale=3.4;scene.camera=cam
scene.world.color=(.20,.20,.20)
scene.render.engine="CYCLES";scene.cycles.samples=72;scene.cycles.use_denoising=False
scene.render.resolution_x=1440;scene.render.resolution_y=1000;scene.render.resolution_percentage=100
scene.view_settings.view_transform="AgX";scene.render.image_settings.file_format="JPEG";scene.render.image_settings.quality=93;scene.render.filepath=dst;bpy.ops.render.render(write_still=True)
