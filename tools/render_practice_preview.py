import bpy, math, sys
args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
if len(args)!=2: raise SystemExit("Usage: blender -b -P tools/render_practice_preview.py -- input.glb output.jpg")
from mathutils import Vector
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=args[0])
scene=bpy.context.scene
# The exported Godot node uses a real metre-scale local coordinate frame.
meshes=[o for o in scene.objects if o.type=='MESH']
pts=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
print('Bounds',[(min(p[i] for p in pts),max(p[i] for p in pts)) for i in range(3)])
mat=bpy.data.materials.new('warm concrete');mat.diffuse_color=(.22,.20,.18,1);mat.use_nodes=True;mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(.24,.22,.20,1);mat.node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=.82
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.015));bpy.context.object.data.materials.append(mat)
# Soft practical white light, neutral industrial background, no neon palette.
def area(name,pos,energy,size,color):
 bpy.ops.object.light_add(type='AREA',location=pos);o=bpy.context.object;o.name=name;o.data.energy=energy;o.data.shape='DISK';o.data.size=size;o.data.color=color;o.rotation_euler=(Vector((0,0,1.0))-o.location).to_track_quat('-Z','Y').to_euler()
area('Key',(-2,-3,4),460,3,(1,.91,.8));area('Fill',(3,-1,3.0),260,2.4,(.85,.92,1));area('Rim',(0,2,3.5),300,2,(1,.96,.89))
scene.world.color=(.12,.12,.12)
bpy.ops.object.camera_add(location=(2.65,-4.7,2.8));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,.98))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=3.25;scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=96;scene.cycles.use_denoising=False
scene.render.resolution_x=1440;scene.render.resolution_y=1080;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=94;scene.render.filepath=args[1];bpy.ops.render.render(write_still=True)
