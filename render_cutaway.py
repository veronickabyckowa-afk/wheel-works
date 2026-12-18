import bpy, os
from mathutils import Vector
root=os.path.dirname(os.path.abspath(__file__))
s=bpy.context.scene
# This camera-only cutaway makes the workshop layout readable, not a change to the actual game geometry.
for o in bpy.data.objects:
 if o.type!='MESH':continue
 n=o.name
 if n.startswith(('Roof','Beam lower','Bracing','Luminaire','Light diffuser','Window vertical','Window horizontal','Glazing horizontal','Glazing mullion','Daylight window','Window daylight','Back top','Upper wall','Right infill','Wall pilaster','Concrete pier','Casting entrance lintel','Front lintel','Casting entrance identification','Front door jamb','Casting entrance jamb','Compressed air main','Pipe clip','Distribution drop','Distribution fitting','Loading door','Door section','I beam web','I beam flange','Zone location plate')):
  o.hide_render=True
 elif n.startswith(('Wall plinth','Back lower wall','Casting partition / full height','Front wall')):
  o.dimensions.z=.65;o.location.z=.325
for o in bpy.data.objects:
 if o.type=='FONT' and o.name.startswith(('Zone label','Casting room sign')):o.hide_render=True
# independent overhead environment lighting
world=s.world;world.node_tree.nodes['Background'].inputs[0].default_value=(.85,.88,.92,1);world.node_tree.nodes['Background'].inputs[1].default_value=.55
for L in bpy.data.lights:L.energy*=.12
area=bpy.data.lights.new('Cutaway softbox','AREA');area.energy=2300;area.shape='DISK';area.size=13;ob=bpy.data.objects.new('Cutaway softbox',area);bpy.context.collection.objects.link(ob);ob.location=(0,-4,12);ob.rotation_euler=(Vector((0,1,0))-ob.location).to_track_quat('-Z','Y').to_euler()
c=bpy.data.cameras.new('Cutaway');o=bpy.data.objects.new('Cutaway',c);bpy.context.collection.objects.link(o);o.location=(7,-14,31);o.rotation_euler=(Vector((0,1,0))-o.location).to_track_quat('-Z','Y').to_euler();c.type='ORTHO';c.ortho_scale=25;s.camera=o
s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.use_denoising=False;s.cycles.adaptive_threshold=.14;s.cycles.max_bounces=4;s.render.resolution_x=960;s.render.resolution_y=1000;s.render.resolution_percentage=100;s.view_settings.exposure=-.15
s.render.filepath=os.path.join(root,'renders','Workshop_Cutaway_v02.png');bpy.ops.render.render(write_still=True)
