import bpy,sys,math
from mathutils import Vector
mode,source,target=sys.argv[sys.argv.index("--")+1:]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=source)
scene=bpy.context.scene
meshes=[o for o in scene.objects if o.type=='MESH']
pts=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
lo=Vector([min(p[i] for p in pts) for i in range(3)]);hi=Vector([max(p[i] for p in pts) for i in range(3)])
print("Bounds",lo,hi)
center=(lo+hi)*.5
mat=bpy.data.materials.new('warm concrete');mat.diffuse_color=(.25,.23,.21,1);mat.use_nodes=True
mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(.24,.22,.20,1)
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.015));bpy.context.object.data.materials.append(mat)
def area(name,pos,energy,size,color):
 bpy.ops.object.light_add(type='AREA',location=center+Vector(pos));o=bpy.context.object;o.name=name;o.data.energy=energy;o.data.shape='DISK';o.data.size=size;o.data.color=color;o.rotation_euler=(center-o.location).to_track_quat('-Z','Y').to_euler()
area('Key',(-2,-4,5),1100,4,(1,.91,.8));area('Fill',(5,-1,4),700,4,(.85,.92,1));area('Rim',(0,4,4),800,3,(1,.96,.89))
scene.world.color=(.2,.2,.2)
direction=Vector((2.5,-5,2.4) if mode=='lathe' else (4,-5,4.2))
bpy.ops.object.camera_add(location=center+direction);cam=bpy.context.object
cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=5.1 if mode=='lathe' else max(hi.x-lo.x,hi.y-lo.y)*1.25;scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=96;scene.cycles.use_denoising=False
scene.render.resolution_x=1440;scene.render.resolution_y=1000;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=93;scene.render.filepath=target;bpy.ops.render.render(write_still=True)
