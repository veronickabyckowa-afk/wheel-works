import os,bpy,sys
from mathutils import Vector
s=bpy.context.scene
os.chdir(os.path.dirname(os.path.abspath(__file__)))
args=sys.argv[sys.argv.index('--')+1:]
views={'lathe':((-6.2,8,1.12),(1.26,-3.22,.91),25),'detail':((-7.15,7.88,1.54),(1.54,-2.36,.74),61),'press':((4.25,32,1.28),(.4,-2.02,.37),27),'machine':((6.56,22.2,1.28),(-1.55,-3,.82),29),'mill':((-5.3,20,1.37),(1.46,-3,1.0),32),'saw':((-1.65,10.3,1), (3.4,-3.75,1.6),29)}
for ob in s.objects:
 if ob.type=='LIGHT':ob.hide_render=True
 if ob.name.startswith(('Roof','Ceiling light','Light diffuser')):ob.hide_render=True
s.world.node_tree.nodes['Background'].inputs[0].default_value=(.85,.85,.85,1);s.world.node_tree.nodes['Background'].inputs[1].default_value=.56
s.cycles.samples=32;s.cycles.max_bounces=3;s.cycles.sample_clamp_indirect=2
s.render.resolution_x=1152;s.render.resolution_y=720;s.view_settings.exposure=-.25;s.view_settings.look='AgX - Medium High Contrast'
for name in args:
 t,v,l=views[name];t=Vector(t);s.camera.location=t+Vector(v);s.camera.rotation_euler=(-Vector(v)).to_track_quat('-Z','Y').to_euler();s.camera.data.lens=l
 lights=[]
 for delta,en,sz,col in [((-2,-2.6,3.8),440,3.2,(1,.89,.76)),((2,1.9,2.9),650,2,(.8,.89,1)),((3,-2,1.25),110,2,(1,.96,.91))]:
  a=bpy.data.lights.new('Softbox','AREA');a.energy=en;a.size=sz;a.color=col;o=bpy.data.objects.new('Softbox',a);s.collection.objects.link(o);o.location=t+Vector(delta);o.rotation_euler=(-Vector(delta)).to_track_quat('-Z','Y').to_euler();lights.append(o)
 s.render.filepath=os.path.abspath(name+'.png');bpy.ops.render.render(write_still=True)
 for o in lights:o.hide_render=True
