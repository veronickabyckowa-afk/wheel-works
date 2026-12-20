"""Offline look development. Godot +Z maps to Blender -Y."""
import bpy,sys,json,os
from mathutils import Vector
src,dst,w,samples,*views=sys.argv[sys.argv.index('--')+1:]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=src)
# Preview uses the game's own exported albedo/roughness maps. Bump is an offline approximation.
map_dir=os.path.splitext(src)[0]+"-maps"
manifest=os.path.join(map_dir,"materials.json")
if os.path.exists(manifest):
 finishes=json.load(open(manifest))
 for mat in bpy.data.materials:
  spec=finishes.get(mat.name)
  if not spec or not mat.use_nodes:continue
  nt=mat.node_tree;p=next((x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'),None)
  if p is None:continue
  coords=nt.nodes.new('ShaderNodeTexCoord');mapping=nt.nodes.new('ShaderNodeVectorMath');mapping.operation='SCALE';mapping.inputs[3].default_value=spec['scale'];nt.links.new(coords.outputs['Object'],mapping.inputs[0])
  maps={}
  for name in ('albedo','rough'):
   tex=nt.nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(os.path.join(map_dir,spec['kind']+'-'+name+'.png'),check_existing=True);tex.projection='BOX';tex.projection_blend=.18;nt.links.new(mapping.outputs[0],tex.inputs['Vector']);maps[name]=tex
   if name=='rough':tex.image.colorspace_settings.name='Non-Color'
  mix=nt.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1.;mix.inputs[1].default_value=p.inputs['Base Color'].default_value;nt.links.new(maps['albedo'].outputs['Color'],mix.inputs[2]);nt.links.new(mix.outputs[0],p.inputs['Base Color'])
  rough=nt.nodes.new('ShaderNodeMath');rough.operation='MULTIPLY';rough.inputs[1].default_value=spec['roughness'];nt.links.new(maps['rough'].outputs['Color'],rough.inputs[0]);nt.links.new(rough.outputs[0],p.inputs['Roughness'])
  bump=nt.nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=spec['strength']*.55;bump.inputs['Distance'].default_value=.013;nt.links.new(maps['albedo'].outputs['Color'],bump.inputs['Height']);nt.links.new(bump.outputs[0],p.inputs['Normal'])
if "shift" in views:bpy.ops.import_scene.gltf(filepath=src+".crew.glb")
s=bpy.context.scene
s.world.color=(.46,.57,.73)
def lamp(p,energy,size,color,target=None):
 bpy.ops.object.light_add(type='AREA',location=p)
 o=bpy.context.object;o.data.energy=energy;o.data.shape='DISK';o.data.size=size;o.data.color=color
 if target:o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
for y in range(3,36,6):
 for x in [-5.5,0,5.5]:lamp((x,y,6.12),405,3.8,(1,.91,.8))
for y in range(3,28,6):
 for x in [17,23]:lamp((x,y,4.92),455,3.5,(.83,.9,1))
for y in range(3,35,5):lamp((-8.6,y,4.7),580,3,(.72,.84,1),(-3,y+1,1))
for y in [8,12,16,20,24]:lamp((-6.15,y-.16,2.38),62,.8,(1,.9,.76))
lamp((5,3.4,2.62),120,1.3,(1,.89,.83))
lamp((11.5,12.4,2.92),145,1.2,(1,.94,.88))
lamp((-6.3,33.1,6.1),90,1.1,(1,.94,.88))
lamp((0,-5,9),2200,7,(1,.94,.87),(0,0,1))
bpy.ops.object.light_add(type='SUN',location=(-15,-5,14))
o=bpy.context.object;o.data.energy=2.7;o.data.angle=.11;o.rotation_euler=Vector((1,.35,-.65)).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add();cam=bpy.context.object;s.camera=cam
s.render.engine='CYCLES';s.cycles.samples=int(samples);s.cycles.use_denoising=False;s.cycles.max_bounces=2;s.cycles.use_fast_gi=True;s.cycles.ao_bounces=1;s.world.light_settings.ao_factor=.68;s.world.light_settings.distance=1.5;s.cycles.sample_clamp_indirect=3
s.render.resolution_x=int(w);s.render.resolution_y=int(w)*9//16;s.render.resolution_percentage=100
s.view_settings.look='AgX - Medium High Contrast';s.view_settings.exposure=-.24
s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=95
shots={'hall':((-2.84,5.16,1.71),(-5.04,12.8,2.36),18),'lathe':((-3.05,5.58,1.68),(-6.4,8.35,1.64),25),'cast':((3.3,1.15,1.62),(6.3,4,1.75),20),'store':((19.98,3.8,1.68),(21.2,15,2.45),22),'gate':((2.3,-9.6,1.84),(.4,0,3.2),17),'line':((-2.99,17.9,1.7),(-6,11.4,1.8),25)}
shots.update({
 'shift':((-1.3,3.6,1.65),(-3.1,6.8,1.52),14.66),
 'mill':((-3.83,18.75,1.66),(-5.3,19.77,1.43),44),
 'drill':((5.95,30.95,1.66),(7.4,31.45,1.43),44),
 'lathe_close':((-5.1,6.6,1.65),(-6.48,8,1.13),36),
 'cast_close':((6.65,2.05,1.66),(5.38,3.45,1.25),38),
 'assembly':((4.3,26.8,1.65),(5.15,29.3,.98),24),
 'repair':((22.2,21.8,1.64),(23.3,24.0,1.06),24),
 'break':((11.45,14.2,1.57),(11.5,12.3,.88),24),
 'office':((-5.1,31.4,5.25),(-6.9,34.3,4.65),24),
})
if 'shift' in views:
 s.render.resolution_y=int(w)*5//8
 lamp((-1.5,3.2,2.1),42,2.2,(.9,.94,1),(-3.13,5.28,1.5))
# Filter lighting within areas of similar diffuse colour and surface normal.
s.view_layers[0].use_pass_diffuse_color=True
s.view_layers[0].use_pass_normal=True
s.use_nodes=True
tree=s.node_tree
tree.nodes.clear()
rl=tree.nodes.new('CompositorNodeRLayers')
guide=tree.nodes.new('CompositorNodeMixRGB')
guide.blend_type='ADD'
guide.inputs[0].default_value=.31
tree.links.new(rl.outputs['DiffCol'],guide.inputs[1])
tree.links.new(rl.outputs['Normal'],guide.inputs[2])
filt=tree.nodes.new('CompositorNodeBilateralblur')
filt.iterations=2
filt.sigma_color=.075
filt.sigma_space=2.3
tree.links.new(rl.outputs['Image'],filt.inputs[0])
tree.links.new(guide.outputs[0],filt.inputs[1])
out=tree.nodes.new('CompositorNodeComposite')
tree.links.new(filt.outputs[0],out.inputs[0])

for view in views:
 p,t,l=shots[view];cam.location=p;cam.data.lens=l;cam.rotation_euler=(Vector(t)-Vector(p)).to_track_quat('-Z','Y').to_euler()
 s.render.filepath=dst+view+'.jpg';bpy.ops.render.render(write_still=True)
