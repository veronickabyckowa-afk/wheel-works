import bpy, os
from mathutils import Vector
root=os.path.dirname(os.path.abspath(__file__))
s=bpy.context.scene
# Cutaway of ground floor, walls shortened for visibility; source/game keep complete walls.
for o in bpy.data.objects:
 if o.type not in {'MESH','FONT'}:continue
 n=o.name
 if n.startswith(('Roof','Ceiling light','Light diffuser','High window','Column','Main door lintel','Warehouse lintel','Upper floor slab','Upper guard','Upstairs office','Office ','Material can','Hub stock')):
  o.hide_render=True;continue
 if n.startswith(('Main outer wall','Main rear wall','Main left wall','Main right wall','Warehouse outer wall','Warehouse rear wall','Warehouse right wall','Warehouse left wall','Connector outside wall','Connector end wall','Staff room partition','Manual casting wall','Large casting room wall')) and o.type=='MESH':
  o.dimensions.z=.7;o.location.z=.35;continue
 if o.location.z>=3.65 and not n.startswith(('Stair','Grinding extraction','Blast duct')):o.hide_render=True
for L in bpy.data.lights:L.energy*=.12
s.world.node_tree.nodes['Background'].inputs[1].default_value=.6
area=bpy.data.lights.new('Cutaway softbox','AREA');area.energy=3600;area.shape='DISK';area.size=35;ob=bpy.data.objects.new('Cutaway softbox',area);bpy.context.collection.objects.link(ob);ob.location=(5,4,27);ob.rotation_euler=(Vector((6,18,0))-ob.location).to_track_quat('-Z','Y').to_euler()
c=bpy.data.cameras.new('Cutaway');o=bpy.data.objects.new('Cutaway',c);bpy.context.collection.objects.link(o);o.location=(20,-14,64);o.rotation_euler=(Vector((8.5,17,0))-o.location).to_track_quat('-Z','Y').to_euler();c.type='ORTHO';c.ortho_scale=51;s.camera=o
s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.use_denoising=False;s.cycles.adaptive_threshold=.14;s.cycles.max_bounces=4;s.render.resolution_x=1500;s.render.resolution_y=1400;s.render.resolution_percentage=100;s.view_settings.exposure=-.08
s.render.filepath=os.path.join(root,'renders','Workshop_Complex_v03.png');bpy.ops.render.render(write_still=True)
