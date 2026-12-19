"""Render three rows of four from cast_preview.gd, in roster order."""
import bpy,sys,math
from mathutils import Vector
src,dst,samples,width=sys.argv[sys.argv.index("--")+1:]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=src)
s=bpy.context.scene
s.world.color=(.105,.125,.165)
actors=[]
for ob in list(s.objects):
 if ob.type!='MESH': continue
 matrix=ob.matrix_world.copy()
 x=matrix.translation.x
 i=round(x/.8+5.5)
 ob.parent=None
 matrix.translation.x+=(i%4-1.5)*.352-(i-5.5)*.8
 ob.matrix_world=matrix
 actors.append((ob,i//4))
target=Vector((0,0,1.574))
def aim(o):o.rotation_euler=(target-o.location).to_track_quat('-Z','Y').to_euler()
def area(pos,power,size,color):
 bpy.ops.object.light_add(type="AREA",location=pos)
 o=bpy.context.object
 o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.data.color=color;aim(o)
area((-1.65,-2.1,3.15),265,2.4,(1,.86,.75))
area((2,-1.7,1.95),102,2.3,(.76,.86,1))
area((.55,1.2,2.85),285,1.9,(1,.89,.76))
area((0,-2.3,1.73),24,.55,(1,1,1))
bpy.ops.object.camera_add(location=(0,-6,1.574))
s.camera=bpy.context.object;aim(s.camera)
s.camera.data.type='ORTHO';s.camera.data.ortho_scale=1.408
s.render.engine='CYCLES';s.cycles.samples=int(samples);s.cycles.use_denoising=False;s.cycles.max_bounces=4
s.render.resolution_x=int(width);s.render.resolution_y=int(width)*5//16;s.render.resolution_percentage=100
s.view_settings.look='AgX - Medium High Contrast'
s.view_settings.exposure=-.52
s.render.image_settings.file_format='PNG'
for row in range(3):
 for ob,idx in actors:ob.hide_render=idx!=row
 s.render.filepath=dst+str(row)+'.png'
 bpy.ops.render.render(write_still=True)
