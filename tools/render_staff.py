"""Offline look inspection of actual posed character geometry, not game screenshot."""
import bpy,sys
from mathutils import Vector
src,dst=sys.argv[sys.argv.index('--')+1:]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=src)
s=bpy.context.scene
s.world.color=(.22,.25,.30)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
def lamp(p,energy,size,color):
 bpy.ops.object.light_add(type='AREA',location=p);o=bpy.context.object;o.data.energy=energy;o.data.shape='DISK';o.data.size=size;o.data.color=color;aim(o,(0,0,.9))
lamp((-3,-4,4),620,4,(1,.91,.83));lamp((3,-2,3),350,3.8,(.82,.9,1));lamp((0,2,4),500,3,(1,.92,.84))
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.005))
floor=bpy.context.object;mat=bpy.data.materials.new('Studio');mat.diffuse_color=(.17,.19,.23,1);floor.data.materials.append(mat)
bpy.ops.object.camera_add(location=(3.1,-8.5,2.45));cam=bpy.context.object;aim(cam,(0,0,.97));cam.data.type='ORTHO';cam.data.ortho_scale=5.1;s.camera=cam
s.render.engine='CYCLES';s.cycles.samples=32;s.cycles.use_denoising=False;s.cycles.max_bounces=4
s.render.resolution_x=1600;s.render.resolution_y=810;s.render.resolution_percentage=100
s.view_settings.look='AgX - Medium High Contrast';s.view_settings.exposure=-.25
s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=95;s.render.filepath=dst
bpy.ops.render.render(write_still=True)
