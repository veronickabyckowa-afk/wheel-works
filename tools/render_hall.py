"""Offline look development. Godot +Z maps to Blender -Y."""
import bpy,sys
from mathutils import Vector
src,dst,w,samples,*views=sys.argv[sys.argv.index('--')+1:]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=src)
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
 'assembly':((4.3,26.8,1.65),(5.15,29.3,.98),24),
 'repair':((22.2,21.8,1.64),(23.3,24.0,1.06),24),
 'break':((11.45,14.2,1.57),(11.5,12.3,.88),24),
 'office':((-5.1,31.4,5.25),(-6.9,34.3,4.65),24),
})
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
