import bpy, math, random, os, sys
from mathutils import Vector
from math import sin,cos,pi
random.seed(32)
ROOT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials): bpy.data.materials.remove(m)
# Base colors are scene-specific, not brand colors. Surfaces are procedural shader nodes, never images.
def mat(n,c,rough=.52,metal=0,texture=0,scale=12):
 m=bpy.data.materials.new(n); m.diffuse_color=(*c,1); m.use_nodes=True
 nd=m.node_tree.nodes; l=m.node_tree.links; p=nd.get('Principled BSDF'); p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 if texture:
  noise=nd.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=scale;noise.inputs['Detail'].default_value=3.0;noise.inputs['Roughness'].default_value=.65
  ramp=nd.new('ShaderNodeValToRGB'); ramp.color_ramp.elements[0].position=.16; ramp.color_ramp.elements[0].color=(*[max(0,k*(1-texture)) for k in c],1);ramp.color_ramp.elements[1].position=.85;ramp.color_ramp.elements[1].color=(*[min(1,k*(1+texture)) for k in c],1)
  l.new(noise.outputs['Fac'],ramp.inputs[0]);l.new(ramp.outputs[0],p.inputs['Base Color']); bump=nd.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.16;bump.inputs['Distance'].default_value=.022;l.new(noise.outputs['Fac'],bump.inputs['Height']);l.new(bump.outputs[0],p.inputs['Normal'])
 return m
floor=mat('Concrete / sealed workshop slab',(.215,.219,.225),.77,0,.32,28)
wall=mat('Wall / cool ivory masonry',(.54,.55,.55),.83,0,.095,36)
ceiling=mat('Roof / galvanized gray',(.29,.32,.34),.68,.22,.07,24)
beam=mat('Structural steel / charcoal',(.105,.12,.14),.56,.36,.10,18)
black=mat('Rubber charcoal',(.023,.026,.031),.8,0,.15,36)
paint=mat('Machine cast iron / slate blue-gray',(.19,.27,.34),.45,.26,.12,22)
lightpaint=mat('Machine sheet / pale slate',(.36,.43,.48),.49,.18,.07,28)
metal=mat('Machined steel',(.37,.40,.43),.25,.78,.06,57)
bright=mat('Brushed stainless',(.63,.65,.66),.29,.83,.03,45)
wood=mat('Workbench laminated birch',(.34,.235,.145),.73,0,.23,18)
card=mat('Packaging kraft',(.34,.27,.18),.86,0,.12,22)
tire=mat('Wheel polyurethane / muted burgundy',(.23,.047,.061),.4,.02,.08,34)
white=mat('Offwhite industrial enamel',(.71,.71,.67),.53,0,.04,24)
red=mat('Safety switch red',(.48,.025,.038),.33,0)
blue=mat('Air hose / muted blue',(.065,.17,.27),.53,0)
mark=mat('Floor markings / chalk white',(.66,.67,.67),.75,0,.15,32)
mat_dark=mat('Tool cabinet / graphite',(.075,.085,.10),.58,.22,.08,32)
light=mat('Linear light diffuser',(.84,.87,.91),.22,0); p=light.node_tree.nodes.get('Principled BSDF'); p.inputs['Emission Color'].default_value=(.85,.92,1,1);p.inputs['Emission Strength'].default_value=1.6
sky=mat('Window daylight backing',(.44,.55,.66),.65);p=sky.node_tree.nodes.get('Principled BSDF');p.inputs['Emission Color'].default_value=(.52,.68,.85,1);p.inputs['Emission Strength'].default_value=.20
# mesh routines

def box(n,loc,dim,m,bev=.025):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=n;o.dimensions=dim;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(m)
 if bev>0:
  f=o.modifiers.new('Manufactured edge','BEVEL');f.width=min(bev,min(dim)*.28);f.segments=2
  f=o.modifiers.new('Face normals','WEIGHTED_NORMAL')
 return o

def cyl(n,loc,r,depth,m,axis='z',vertices=32,bev=.012):
 rot={'z':(0,0,0),'x':(0,pi/2,0),'y':(pi/2,0,0)}[axis];bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=r,depth=depth,location=loc,rotation=rot);o=bpy.context.object;o.name=n;o.data.materials.append(m)
 if bev:
  f=o.modifiers.new('Edge break','BEVEL'); f.width=min(bev,r*.24,depth*.24);f.segments=2
  f=o.modifiers.new('Normal balance','WEIGHTED_NORMAL')
 for poly in o.data.polygons:poly.use_smooth=True
 return o

def rod(n,a,b,r,m,vertices=16):
 a,b=Vector(a),Vector(b);d=b-a;o=cyl(n,(a+b)/2,r,d.length,m,vertices=vertices,bev=.004);o.rotation_euler=d.to_track_quat('Z','Y').to_euler();return o

def ring(n,loc,major,minor,m,axis='z',seg=48):
 rot={'z':(0,0,0),'x':(0,pi/2,0),'y':(pi/2,0,0)}[axis];bpy.ops.mesh.primitive_torus_add(major_segments=seg,minor_segments=12,location=loc,rotation=rot,major_radius=major,minor_radius=minor);o=bpy.context.object;o.name=n;o.data.materials.append(m)
 for p in o.data.polygons:p.use_smooth=True
 return o

def tube(n,loc,r_out,r_in,depth,m,axis='z',N=48):
 v=[];f=[]
 for z,r in [(-depth/2,r_out),(depth/2,r_out),(-depth/2,r_in),(depth/2,r_in)]:
  for i in range(N): a=2*pi*i/N;v.append((r*cos(a),r*sin(a),z))
 for i in range(N):j=(i+1)%N;f.extend([(i,j,N+j,N+i),(2*N+i,3*N+i,3*N+j,2*N+j),(N+i,N+j,3*N+j,3*N+i),(i,2*N+i,2*N+j,j)])
 mesh=bpy.data.meshes.new(n);mesh.from_pydata(v,[],f);mesh.update();o=bpy.data.objects.new(n,mesh);bpy.context.collection.objects.link(o);o.location=loc;o.rotation_euler={'z':(0,0,0),'x':(0,pi/2,0),'y':(pi/2,0,0)}[axis];o.data.materials.append(m);f=o.modifiers.new('Edge round','BEVEL');f.width=.009;f.segments=2;f=o.modifiers.new('Normals','WEIGHTED_NORMAL');return o

def text(n,body,loc,size=.08,rot=(pi/2,0,0),m=white):
 cu=bpy.data.curves.new(n,'FONT');cu.body=body;cu.align_x='CENTER';cu.align_y='CENTER';cu.size=size;cu.extrude=.0003;o=bpy.data.objects.new(n,cu);bpy.context.collection.objects.link(o);o.location=loc;o.rotation_euler=rot;cu.materials.append(m);return o

def point_light(n,loc,energy,color=(1,1,1),size=.4):
 d=bpy.data.lights.new(n,'POINT');d.energy=energy;d.color=color;d.shadow_soft_size=size;o=bpy.data.objects.new(n,d);bpy.context.collection.objects.link(o);o.location=loc;return o

def area(n,loc,target,energy,size,color=(1,1,1),size_y=None):
 d=bpy.data.lights.new(n,'AREA');d.energy=energy;d.color=color;d.shape='RECTANGLE';d.size=size;d.size_y=size_y or size;o=bpy.data.objects.new(n,d);bpy.context.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();return o

def lathe(x,y):
 def B(n,p,d,m,b=.025):return box(n,(x+p[0],y+p[1],p[2]),d,m,b)
 def C(n,p,r,h,m,a='z',V=32):return cyl(n,(x+p[0],y+p[1],p[2]),r,h,m,a,V)
 # plinth, cabinets, bed
 B('Lathe base', (0,0,.14),(3.95,.9,.28),mat_dark)
 for px,w in [(-1.45,.92),(1.38,.86)]:
  B('Lathe cast pedestal',(px,0,.55),(w,.79,.78),paint)
  B('Lathe cabinet cover',(px,-.41,.57),(w-.15,.05,.61),lightpaint)
  for z in [.37,.44,.51,.58]:B('Vent louvre',(px,-.446,z),(w-.3,.026,.025),beam,.004)
  for dx in [-w*.42,w*.42]:C('Pedestal bolt',(px+dx,-.34,.16),.035,.035,metal,V=6)
 B('Chip pan',(0,0,.94),(4.03,1.00,.14),mat_dark)
 for yy in [-.48,.48]:B('Pan rim',(0,yy,1.01),(4,.05,.10),paint,.008)
 B('Lathe bed',(0,0,1.10),(3.94,.67,.23),paint)
 for side in [-.24,.24]:B('Bed hardened slideway',(0,side,1.245),(3.69,.105,.07),bright,.008)
 for zz in [1.02,1.13]:C('Feed shaft',(0,-.39,zz),.027,3.63,metal,'x')
 # headstock
 B('Headstock',(-1.48,0,1.55),(.96,.80,.83),paint,.065)
 B('Headstock top cover',(-1.48,0,1.97),(1.00,.82,.08),lightpaint,.023)
 B('Control face',(-1.48,-.424,1.54),(.78,.065,.69),lightpaint,.028)
 for i in range(3):
  for j in range(2):C('Headstock selector',(-1.70+i*.22,-.47,1.38+j*.25),.049,.07,black if i else metal,'y',24)
 B('Control plate',(-1.48,-.467,1.83),(.62,.016,.105),mat_dark,.006);text('Lathe identification','16K20  /  TURNING',(x-1.48,y-.481,1.83),.065)
 C('Emergency stop',(-1.14,-.50,1.28),.058,.09,red,'y')
 C('Spindle',(-.93,0,1.60),.177,.21,metal,'x')
 C('Chuck',(-.79,0,1.60),.245,.19,metal,'x',56);C('Chuck face',(-.68,0,1.60),.224,.035,bright,'x',56)
 for a in [0,2*pi/3,4*pi/3]:
  o=B('Chuck jaw',(-.645,.155*cos(a),1.60+.155*sin(a)),(.14,.11,.14),mat_dark,.006);o.rotation_euler.x=a
 C('Workpiece shaft',(-.40,0,1.60),.075,.57,bright,'x')
 # carriage and tool post
 B('Saddle',(.04,0,1.30),(.70,.65,.15),lightpaint);B('Cross slide',(.04,0,1.435),(.48,.48,.16),metal)
 B('Apron',(.04,-.43,1.13),(.67,.17,.42),paint)
 B('Tool post',(.04,0,1.57),(.22,.22,.19),mat_dark);C('Toolpost stud',(.04,0,1.70),.047,.07,bright,V=6); B('Cutting insert holder',(-.14,-.01,1.59),(.31,.075,.075),metal,.004)
 for px,pz,r in [(-.16,1.16,.145),(.25,1.13,.09)]:
  C('Handwheel hub',(px,-.565,pz),.048,.09,bright,'y');ring('Handwheel',(x+px,y-.62,pz),r,.019,metal,'y')
  for a in [0,2*pi/3,4*pi/3]:rod('Handwheel spoke',(x+px,y-.62,pz),(x+px+r*cos(a),y-.62,pz+r*sin(a)),.013,metal)
  C('Handwheel grip',(px+r,-.67,pz),.025,.11,black,'y')
 # tail stock
 B('Tailstock foot',(1.25,0,1.31),(.63,.55,.13),paint);B('Tailstock casting',(1.25,0,1.51),(.61,.50,.29),lightpaint,.075)
 C('Quill',(.91,0,1.60),.078,.28,bright,'x');C('Tailstock screw',(1.61,0,1.60),.045,.22,metal,'x');ring('Tail wheel',(x+1.78,y,1.60),.126,.018,metal,'x')
 for a in [0,2*pi/3,4*pi/3]:rod('Tail wheel spoke',(x+1.78,y,1.6),(x+1.78,y+.126*cos(a),1.60+.126*sin(a)),.012,metal)
 # task lamp
 rod('Task lamp arm',(x-1.5,y+.35,1.93),(x-1.3,y+.43,2.35),.026,beam);rod('Task lamp arm',(x-1.3,y+.43,2.35),(x-.8,y+.07,2.32),.025,beam)
 B('Task light',(-.8,.07,2.30),(.33,.21,.10),mat_dark)
 area('Lathe task light',(x-.8,y+.03,2.23),(x-.1,y,1.45),34,.26,(1,.98,.93),.16)

def wheel(n,p,r,w,axis='z',color=tire):
 x,y,z=p
 tube(n+' tread',p,r,r*.73,w,color,axis)
 tube(n+' hub',p,r*.73,r*.27,w*.86,metal,axis)
 tube(n+' bearing',p,r*.27,r*.12,w*.90,bright,axis,32)

def workbench(x,y):
 B=lambda n,p,d,m,b=.015:box(n,(x+p[0],y+p[1],p[2]),d,m,b)
 B('Birch tabletop',(0,0,.99),(2.64,1.0,.085),wood,.035)
 for xx in [-1.17,1.17]:
  for yy in [-.41,.41]:B('Bench steel legs',(xx,yy,.48),(.075,.075,.94),beam)
 for xx in [-1.17,1.17]:B('Bench bracing',(xx,0,.23),(.07,.88,.08),beam)
 for yy in [-.4,.4]:B('Bench length beam',(0,yy,.24),(2.34,.065,.065),beam)
 B('Lower shelf',(0,0,.32),(2.34,.83,.05),mat_dark)
 for xx in [-.90,-.27,.36]:
  B('Parts crate',(xx,.07,.45),(.55,.65,.24),lightpaint,.025);B('Crate lid',(xx,.07,.58),(.56,.66,.025),mat_dark)
 # vice
 B('Vice turn base',(1.02,.16,1.075),(.32,.33,.09),metal);B('Vice body',(1.02,.16,1.18),(.30,.27,.17),paint,.035)
 B('Fixed vice jaw',(1.02,.25,1.29),(.28,.11,.13),metal);B('Moving vice jaw',(1.02,.04,1.29),(.28,.11,.13),metal)
 rod('Vice handle',(x+.80,y-.05,1.16),(x+1.25,y-.05,1.16),.018,bright)
 # wheels two loose and upright on table, castors on bracket
 wheel('Loose wheel 125',(x-.94,y+.05,1.11),.175,.15)
 wheel('Loose wheel 100',(x-.55,y-.21,1.105),.125,.125,color=black)
 wheel('Wheel in bracket',(x+.28,y+.13,1.27),.20,.12,'x')
 for xx in [.18,.38]:
  B('Castor fork',(xx,.13,1.39),(.037,.26,.25),metal,.03)
  cyl('Axle screw',(x+xx,y+.13,1.27),.03,.026,bright,'x',6)
 B('Castor top plate',(.28,.13,1.54),(.30,.31,.05),metal)
 for xx in [.17,.39]:
  for yy in [.03,.23]:cyl('Plate bolt',(x+xx,y+yy,1.577),.027,.023,bright,vertices=6)
 for i in range(5):
  tube('Loose washers',(x-.26+i*.10,y-.35,1.045),.039,.02,.012,bright,'z',24)
 # spanner, screwdriver, caliper, fastener tray
 for i in range(2):
  o=B('Spanner handle',(-.59+i*.13,.29,1.052),(.047,.23,.016),bright,.006);o.rotation_euler.z=.28
  ring('Spanner ring',(x-.59+i*.13,y+.40,1.053),.043,.010,bright)
 B('Parts tray',(.55,-.26,1.06),(.40,.27,.045),mat_dark)
 for i in range(6):cyl('Socket head screw',(x+.42+(i%3)*.10,y-.32+(i//3)*.10,1.10),.028,.04,metal,vertices=6)

def shelf(x,y,w=2.4,d=.68,h=2.85,kind='stock'):
 for dx in [-w/2,w/2]:
  for dy in [-d/2,d/2]:
   box('Shelf uprights',(x+dx,y+dy,h/2),(.065,.065,h),beam,.008)
   for zz in [.24,1.05,1.86,2.67]:box('Rack hole cap',(x+dx,y+dy-.04,zz),(.075,.016,.10),metal,.003)
 for i,z in enumerate([.17,1.0,1.82,2.64]):
  box('Shelf deck',(x,y,z),(w,d,.055),lightpaint,.006)
  for dy in [-d/2,d/2]:box('Shelf front beam',(x,y+dy,z-.04),(w,.075,.12),beam,.005)
  if i==3:continue
  for j in range(3):
   xx=x-w*.33+j*w*.33
   if kind=='mold':
    r=.18+.035*((i+j)%3); hh=.17+.04*(i%2);tube('Steel ring mold',(xx,y,z+.055+hh/2),r,r*.70,hh,metal)
    cyl('Mold flange',(xx,y,z+.05),r*1.10,.055,mat_dark);cyl('Mold top lid',(xx,y,z+.065+hh),r*1.04,.034,bright)
    if i==0: wheel('Stored polyurethane wheel',(xx,y-.04,z+.30),.155,.10,'y',black)
   else:
    ww=w*.29;hh=.28+.09*((i+j)%3);dd=d*.79
    box('Carton',(xx,y,z+.03+hh/2),(ww,dd,hh),card,.017)
    box('Carton closure tape',(xx,y,z+.034+hh),(.055,dd,.008),white,.002)
    box('Storage label',(xx,y-dd/2-.006,z+.03+hh*.55),(.13,.006,.07),white,.002)
    text('Bin label',f'{i+1:02d}-{j+1:02d}',(xx,y-dd/2-.013,z+.03+hh*.55),.035,m=beam)

def weld_booth(x,y):
 box('Welding workstation',(x,y,.93),(2.05,.84,.10),metal)
 for dx in [-.9,.9]:
  for dy in [-.34,.34]:box('Welding table leg',(x+dx,y+dy,.45),(.07,.07,.9),beam)
 for dx in [-1.1,1.1]:box('Weld booth side frame',(x+dx,y,1.31),(.06,.9,2.55),beam);box('Weld booth screen',(x+dx,y+.03,1.53),(.045,.82,1.75),mat_dark)
 box('Weld booth rear',(x,y+.46,1.53),(2.24,.07,1.75),mat_dark)


import json
# Coordinate convention: X across the workshop, Y from entrance, Z elevation.
# All dimensions are provisional, not copied from real building drawings.
coll=[];points=[]
def collision(x,y,z,w,d,h,angle=0):coll.append({'p':[x,z,-y],'s':[w,h,d],'rx':angle})
def zone(x,y,z,title,description):points.append({'p':[x,z,-y],'title':title,'desc':description})
def slab(n,x,y,w,d,z=0):
 box(n,(x,y,z-.13),(w,d,.26),floor,.008);collision(x,y,z-.13,w,d,.26)
def wall_x(n,x,y,w,h=6.8,z=0):
 box(n,(x,y,z+h/2),(w,.20,h),wall,.006);collision(x,y,z+h/2,w,.20,h)
def wall_y(n,x,y,d,h=6.8,z=0):
 box(n,(x,y,z+h/2),(.20,d,h),wall,.006);collision(x,y,z+h/2,.20,d,h)
def partition_h(n,x,y,w,h=3.1,z=0):wall_x(n,x,y,w,h,z)
def partition_v(n,x,y,d,h=3.1,z=0):wall_y(n,x,y,d,h,z)
def label(n,body,x,y,z=2.8,w=1.6):
 box(n,(x,y,z),(w,.028,.20),mat_dark,.008);text(n+' lettering',body,(x,y-.021,z),.082,m=white)
def floor_line(x,y,w,d):box('Floor marking',(x,y,.011),(w,d,.008),mark,0)
# Building envelope. Entrances at Y=0, connector at Y=15.
slab('Main ground slab',0,18,18,36);slab('Warehouse slab',20,14,12,28);slab('Staff connector slab',11.5,15,5,8)
# main front and rear walls
for x,w in [(-5.4,7.2),(5.4,7.2)]:wall_x('Main outer wall',x,.0,w)
wall_x('Main rear wall',0,36,18);wall_y('Main left wall',-9,18,36)
wall_y('Main right wall',9,7,14);wall_y('Main right wall',9,26.5,19)
box('Main door lintel',(0,0,5.25),(3.6,.2,3.1),wall,.008)
# warehouse facade, independent entrance
for x,w in [(15.9,3.8),(24.1,3.8)]:wall_x('Warehouse outer wall',x,0,w,5.5)
wall_x('Warehouse rear wall',20,28,12,5.5);wall_y('Warehouse right wall',26,14,28,5.5)
wall_y('Warehouse left wall',14,7,14,5.5);wall_y('Warehouse left wall',14,22,12,5.5)
box('Warehouse lintel',(20,0,4.35),(4.4,.20,2.3),wall,.008)
# connector, neutral hallway between two enclosed staff rooms
wall_x('Connector outside wall',11.5,11,5,3.25);wall_x('Connector outside wall',11.5,19,5,3.25)
wall_y('Connector end wall',9,12.5,3,3.25);wall_y('Connector end wall',9,17.5,3,3.25)
wall_y('Connector end wall',14,12.5,3,3.25);wall_y('Connector end wall',14,17.5,3,3.25)
for yy in [14,16]:
 partition_h('Staff room partition',10,yy,2,3.25);partition_h('Staff room partition',13,yy,2,3.25)
# modular roof framework (cutaway renderer hides them)
for name,x,y,w,d,z in [('Main',0,18,18,36,6.9),('Warehouse',20,14,12,28,5.6),('Connector',11.5,15,5,8,3.35)]:
 box('Roof '+name,(x,y,z),(w,d,.18),ceiling,.01)
 for yy in range(int(y-d/2)+3,int(y+d/2),6):
  box('Roof beam '+name,(x,yy,z-.22),(w-.15,.17,.27),beam,.01)
  for xx in [x-w/2+.24,x+w/2-.24]:box('Column '+name,(xx,yy,(z-.23)/2),(.23,.23,z-.23),beam,.01)
# daylight strips in left outer wall use mounted bright panels; geometry simplified at layout stage
for yy in range(3,34,5):
 box('High window panel',(-8.88,yy,4.78),(.025,3.0,1.42),sky,.005)
 for zz in [4.08,4.78,5.48]:box('High window mullion',(-8.84,yy,zz),(.045,3.02,.04),beam,.004)
# aisle marking with saw buffers and no artificial highlight color
for yy in range(1,35,2):
 if 13<=yy<=19:continue
 for xx in [-1.6,1.6]:floor_line(xx,yy,.045,.85)
for xx in [-1.95,1.95]:floor_line(xx,16,.04,5.0)
# lights
for xx in [-5.5,0,5.5,17,23]:
 ymax=35 if xx<10 else 27
 z=6.45 if xx<10 else 5.2
 for yy in range(3,ymax,6):
  box('Ceiling light fixture',(xx,yy,z),(2.3,.19,.09),mat_dark,.016)
  box('Light diffuser',(xx,yy,z-.06),(2.2,.15,.035),light,.01)
  area('Neutral overhead',(xx,yy,z-.1),(xx,yy,0),160,2.2,(.94,.97,1),.18)
# LEFT: dispatch racks, three lathes, old milling, grinding, welding in exact order.
for yy in [2,4.2]:shelf(-5.5,yy,3.8,.85,2.85,'stock');collision(-5.5,yy,1.425,3.85,.88,2.85)
zone(-5.5,3,0,'Готовая продукция','Стеллажи для продукции на отправку.')
label('Dispatch label','DISPATCH',-5.5,3.75,2.97)
for i,yy in enumerate([8,12,16]):
 lathe(-5.25,yy);collision(-5.25,yy,1.02,4.10,1.10,2.04);zone(-5.25,yy,0,'Токарный станок '+str(i+1),'Концептуальная модель станка. Типы и марки уточняются.')
# milling machine, distinct column, knee, table, ram
x,y=-5.3,20.2
box('Mill cast pedestal',(x,y,.16),(1.54,1.2,.32),mat_dark,.04)
box('Mill column',(x,y+.35,1.37),(.82,.77,2.3),paint,.055)
box('Mill knee',(x,y-.23,.88),(.85,.96,.46),paint,.035)
box('Mill cross slide',(x,y-.35,1.17),(1.05,.82,.16),metal)
box('Mill T slot table',(x,y-.42,1.34),(1.78,.65,.16),bright,.02)
for j in range(5):box('Mill T slot',(x,y-.67+j*.12,1.425),(1.6,.025,.01),mat_dark,.004)
box('Mill head',(x,y-.17,2.26),(.60,.74,.50),lightpaint,.05);cyl('Milling spindle',(x,y-.48,1.94),.085,.30,metal);cyl('Mill cutter',(x,y-.48,1.75),.057,.12,bright)
for xx,zz in [(x-.52,1.15),(x+.54,1.03)]:ring('Mill handwheel',(xx,y-.75,zz),.11,.018,metal,'y')
collision(x,y,1.4,1.9,1.45,2.8);zone(x,y,0,'Старый фрезерный станок','Фрезерный станок; предварительная геометрия.')
# grinding bench with twin enclosed wheel housings and dust hood
x,y=-5.4,24.3
box('Grinding bench',(x,y,.94),(2.52,.85,.10),metal)
for dx in [-1.15,1.15]:
 for dy in [-.33,.33]:box('Grinding bench leg',(x+dx,y+dy,.45),(.085,.085,.90),beam,.01)
cyl('Bench grinder motor',(x,y,1.35),.20,.49,paint,'x')
for dx in [-.43,.43]:
 cyl('Grinding wheel housing',(x+dx,y,1.35),.31,.27,beam,'x');cyl('Grinding abrasive wheel',(x+dx,y,1.35),.26,.15,metal,'x')
box('Grinding guard panel',(x,y+.43,1.72),(2.45,.08,1.42),mat_dark)
box('Dust extraction hood',(x,y+.12,2.48),(2.40,.73,.20),lightpaint)
rod('Grinding extraction duct',(x,y+.32,2.6),(x,y+.32,3.8),.13,metal)
collision(x,y,1.35,2.6,.9,2.7);zone(x,y,0,'Шлифовка металла','Удаление ржавчины и окалины после сварки.')
weld_booth(-5.3,32.0);collision(-5.3,32,1.3,2.3,1.1,2.6);zone(-5.3,32,0,'Сварочный пост','Сварочные работы; концептуальный рабочий пост.')
# RIGHT: separate manual casting room + 3 ovens at entry; left side of room opens to aisle via door at Y=4.5
partition_v('Manual casting wall',2.55,1.7,3.4);partition_v('Manual casting wall',2.55,6.8,3.0);partition_h('Manual casting wall',5.78,8.3,6.45)
label('Manual casting signage','MANUAL CASTING',5.7,8.19,2.8,2.2)
# generic thermal oven; 3 units in separate room, fourth on right after room
def oven(x,y,w=1.15,d=.98,h=1.55):
 box('Thermal oven body',(x,y,h/2),(w,d,h),lightpaint,.035)
 box('Thermal oven door',(x-.09*w,y-d/2-.036,h*.54),(w*.71,.075,h*.73),paint,.025)
 box('Thermal oven window',(x-.09*w,y-d/2-.082,h*.57),(w*.51,.02,h*.43),black,.015)
 rod('Oven handle',(x+w*.21,y-d/2-.12,h*.31),(x+w*.21,y-d/2-.12,h*.68),.018,bright)
 box('Oven control',(x+w*.39,y-d/2-.052,h*.67),(w*.15,.038,.37),mat_dark,.01)
 for zz in [h*.53,h*.61]:cyl('Oven control knob',(x+w*.39,y-d/2-.08,zz),.025,.035,red if zz<h*.6 else bright,'y')
 collision(x,y,h/2,w,d,h)
oven(7.5,1.25,1.0,.90,1.30);oven(7.5,3.10,1.0,.90,1.30);oven(7.4,5.10,1.40,1.15,1.8)
zone(7.2,3.2,0,'Три печи в комнате заливки','Две маленькие и одна средняя печь.')
# manual mixer
x,y=4.75,3.45
box('Manual station base',(x,y,.13),(1.2,.92,.26),mat_dark)
for dx in [-.49,.49]:box('Mixer upright',(x+dx,y+.25,1.1),(.12,.13,2.0),paint)
box('Mixer motor support',(x,y+.25,2.06),(1.08,.22,.16),paint);cyl('Mixer motor',(x,y,2.25),.19,.28,mat_dark);rod('Mixer shaft',(x,y,2.08),(x,y,1.01),.025,bright);cyl('Mixing vessel',(x,y,.98),.37,.64,bright);tube('Vessel lip',(x,y,1.33),.40,.33,.052,bright);cyl('Liquid placeholder',(x,y,1.31),.31,.017,black);box('Manual mixer controls',(x+.49,y-.29,1.62),(.25,.20,.31),lightpaint);cyl('Mixer button',(x+.49,y-.41,1.62),.037,.05,red,'y')
collision(x,y,1.2,1.25,1.0,2.4);zone(x,y,0,'Ручная заливочная станция','Ручная заливка колёс; точная модель по видео пока отсутствует.')
shelf(5.3,7.2,2.0,.68,2.2,'mold');collision(5.3,7.2,1.25,2.1,.72,2.5)
oven(6.7,10.5,2.35,1.65,2.65);zone(6.7,10.5,0,'Большая печь','Печь для крупных заготовок; после комнаты ручной заливки.')
# shot blasting cabinet
x,y=6.8,13.8
box('Blast cabinet base',(x,y,.30),(1.98,1.28,.6),mat_dark);box('Blast cabinet enclosure',(x,y,1.43),(2.0,1.29,1.66),paint,.055);box('Blast cabinet access',(x,y-.66,1.55),(1.55,.09,1.25),lightpaint,.03);box('Blast cabinet viewing window',(x,y-.72,1.81),(1.13,.027,.47),black,.018)
for dx in [-.37,.37]:tube('Blast glove port',(x+dx,y-.74,1.37),.18,.13,.06,metal,'y');cyl('Blast port blank',(x+dx,y-.76,1.37),.115,.025,black,'y')
box('Blast extraction unit',(x+.99,y+.13,1.87),(.39,.75,.98),mat_dark);rod('Blast duct',(x+.99,y+.13,2.35),(x+.99,y+.13,3.15),.13,metal)
collision(x+.1,y,1.2,2.45,1.35,2.4);zone(x,y,0,'Дробеструй','Подготовка ступиц перед заливкой.')
# handwash sink in sequence
x,y=7.6,17.0
box('Sink cabinet',(x,y,.44),(1.15,.62,.88),lightpaint,.018);box('Sink rim',(x,y,.91),(1.18,.67,.06),bright);box('Sink bowl recess',(x,y,.949),(.66,.36,.025),mat_dark,.045);rod('Tap riser',(x,y+.22,.95),(x,y+.22,1.17),.018,bright);rod('Tap spout',(x,y+.22,1.17),(x,y-.03,1.17),.018,bright);box('Hand soap dispenser',(x+.45,y+.20,1.03),(.13,.12,.17),white)
collision(x,y,.5,1.2,.72,1.0);zone(x,y,0,'Раковина','Место для мытья рук.')
# big casting station ROOM farther down right; doors to aisle at y=23
partition_v('Large casting room wall',2.65,20.3,2.6);partition_v('Large casting room wall',2.65,25.0,3.4);partition_h('Large casting room wall',5.83,19.0,6.35);partition_h('Large casting room wall',5.83,26.7,6.35)
label('Large casting name','DOSING / CASTING',5.9,19.12,2.9,2.4)
X,Y=6.55,22.3
box('Dosing skid',(X,Y,.13),(2.5,1.66,.26),mat_dark,.025)
for dx in [-.58,.58]:
 cyl('Reservoir',(X+dx,Y+.12,1.16),.43,1.60,bright,vertices=48);cyl('Reservoir lid',(X+dx,Y+.12,1.99),.46,.08,metal);cyl('Metering motor',(X+dx,Y-.45,.55),.20,.35,mat_dark,'x');rod('Reservoir piping',(X+dx,Y+.12,2.02),(X+dx,Y+.12,2.35),.03,bright);rod('Reservoir piping',(X+dx,Y+.12,2.35),(X,Y-.24,2.35),.028,bright)
box('Dosing upright frame',(X,Y+.65,1.63),(2.4,.10,2.72),beam);box('Dosing crossmember',(X,Y,2.43),(2.4,.12,.14),beam)
box('Dosing controller',(X+1.25,Y-.16,1.15),(.47,.62,1.6),lightpaint);box('Dosing HMI',(X+1.25,Y-.5,1.66),(.34,.04,.32),black);cyl('Dosing stop',(X+1.25,Y-.53,1.30),.04,.05,red,'y')
rod('Casting head',(X,Y-.24,2.35),(X,Y-.24,1.38),.045,bright)
box('Casting work surface',(X,Y-.94,.9),(1.8,.76,.08),metal)
for dx in [-.78,.78]:
 for dy in [-1.24,-.64]:box('Station bench leg',(X+dx,Y+dy,.43),(.069,.069,.86),beam)
collision(X+.15,Y-.15,1.4,3.0,2.15,2.8);zone(X,Y,0,'Большая заливочная станция','Отдельная комната, в которой размещается большая станция. Модель условная.')
# center metal saw with a footprint / safe walk around both sides. Long roller support spans Y.
x,y=0,16.0
box('Metal saw pedestal',(x,y,.37),(1.25,1.38,.74),paint);box('Saw cutting table',(x,y,.90),(1.55,1.59,.18),metal)
box('Saw head left',(x-.57,y,1.36),(.44,1.1,.88),paint,.055);box('Saw head right',(x+.57,y,1.36),(.44,1.1,.88),paint,.055);box('Saw upper beam',(x,y,1.78),(1.58,1.1,.20),paint,.03)
box('Saw blade placeholder',(x,y,1.15),(1.0,.030,.095),bright,.003)
for yy in [13.5,14.4,17.6,18.5]:
 box('Saw roller frame',(x,yy,.83),(1.37,.40,.15),beam)
 cyl('Roller',(x,yy,.98),.075,1.29,bright,'x')
 for dx in [-.54,.54]:box('Roller stand',(x+dx,yy,.40),(.08,.09,.8),beam)
rod('Metal blank',(x,y-2.7,1.05),(x,y+2.7,1.05),.07,metal)
collision(x,y,.90,1.65,5.65,1.8);zone(x,y,0,'Пила по металлу','Распил заготовок в центральной зоне; вокруг предусмотрены проходы.')
# rear-right fitter group: tool shelf, bench, drill press, pneumatic press
workbench(5.1,29.3);collision(5.1,29.3,.78,2.7,1.1,1.56);zone(5.1,29.3,0,'Слесарная группа','Стол для сборки; инструменты, сверление и запрессовка.')
shelf(6.2,34.2,3.5,.75,2.85,'stock');collision(6.2,34.2,1.425,3.55,.8,2.85)
# add visible tools to a small tool board near the bench
box('Tool pegboard',(7.4,29.4,1.45),(.06,1.75,1.0),mat_dark)
for yy in [28.85,29.15,29.45,29.75]:rod('Hung spanner',(7.35,yy,1.14),(7.35,yy,1.69),.014,bright);ring('Spanner eye',(7.35,yy,1.69),.045,.009,bright,'x')
x,y=7.4,31.7
box('Drill base',(x,y,.09),(.67,.65,.18),mat_dark);cyl('Drill column',(x,y+.12,1.05),.07,1.82,metal);box('Drill table',(x,y-.13,.99),(.58,.58,.10),metal);box('Drill head',(x,y-.07,1.99),(.49,.65,.34),paint,.055);cyl('Drill spindle',(x,y-.25,1.71),.052,.28,bright);cyl('Drill bit',(x,y-.25,1.52),.019,.17,metal);collision(x,y,1.1,.75,.8,2.2);zone(x,y,0,'Сверлильный станок','Слесарный участок.')
x,y=4.2,32.1
box('Press base',(x,y,.12),(1.0,.82,.24),mat_dark)
for dx in [-.43,.43]:box('Press upright',(x+dx,y,1.13),(.13,.18,2.25),paint)
box('Press upper beam',(x,y,2.25),(1.08,.29,.19),paint);box('Press table',(x,y,1.02),(.94,.70,.14),bright);cyl('Pneumatic cylinder',(x,y,1.94),.17,.43,metal);rod('Press ram',(x,y,1.72),(x,y,1.25),.045,bright);tube('Hub on press',(x,y,1.14),.15,.07,.10,metal);ring('Air hose loop',(x+.53,y+.12,1.7),.20,.017,blue,'x')
collision(x,y,1.18,1.15,.85,2.36);zone(x,y,0,'Пневматический пресс','Запрессовка подшипников в ступицы.')
# staff connector: break room south and locker room north, both accessible from through aisle
x,y=11.5,12.35
box('Break table',(x,y,.78),(1.4,.75,.07),wood,.025)
for dx in [-.62,.62]:
 for dy in [-.29,.29]:box('Break table leg',(x+dx,y+dy,.36),(.065,.065,.72),beam)
for dx in [-1.0,1.0]:box('Break bench',(x+dx,y,.44),(.38,.85,.08),wood,.018);box('Break bench support',(x+dx,y,.23),(.25,.55,.42),beam,.01)
box('Break kitchenette',(11.5,11.38,.45),(2.4,.60,.9),lightpaint);box('Kettle',(11.5,11.37,1.02),(.17,.18,.23),bright,.05)
collision(x,y,.4,2.4,.9,.80);collision(11.5,11.38,.45,2.4,.62,.9);zone(x,y,0,'Комната отдыха','Зона перерывов между основным цехом и складом.')
for i in range(6):
 xx=9.5+i*.80;box('Locker cabinet',(xx,18.55,1.0),(.68,.62,2.0),lightpaint,.015);box('Locker vent',(xx,18.22,1.64),(.40,.025,.08),mat_dark,.005);rod('Locker handle',(xx+.2,18.20,1.05),(xx+.2,18.20,1.15),.012,metal)
collision(11.5,18.55,1.0,4.8,.65,2.0);box('Locker bench',(11.5,17.15,.45),(2.3,.48,.08),wood);collision(11.5,17.15,.26,2.3,.48,.52);zone(11.5,17.8,0,'Раздевалка','Шкафчики и скамья.')
# WAREHOUSE: entrance machines first, then boxed stock and a crate-repair table.
def edm(x,y,kind):
 box(kind+' base',(x,y,.25),(1.62,1.35,.5),mat_dark);box(kind+' column',(x,y+.4,1.5),(.74,.67,2.4),lightpaint,.04);box(kind+' precision table',(x,y-.23,1.00),(1.55,1.0,.17),metal)
 box(kind+' work enclosure',(x,y-.23,1.36),(1.25,.84,.42),paint,.03);box(kind+' ram',(x,y-.28,2.17),(.35,.34,.61),paint,.03);rod(kind+' electrode',(x,y-.28,1.87),(x,y-.28,1.49),.022,bright)
 box(kind+' control panel',(x+.93,y-.12,1.75),(.39,.40,.69),mat_dark,.03);box(kind+' screen',(x+.93,y-.335,1.89),(.30,.02,.22),black,.005)
 collision(x+.15,y,1.40,2.0,1.4,2.8)
edm(17.2,3.1,'EDM');zone(17.2,3.1,0,'Эрозионный станок','Марка неизвестна. Концептуальная модель.')
edm(23.0,3.1,'Superdrill');zone(23,3.1,0,'Супердрель','На входе соседнего склада. Концептуальная модель.')
def crate(x,y,w,d,h,stack=0):
 z=stack+h/2;box('Wooden crate',(x,y,z),(w,d,h),wood,.012)
 for dx in [-w*.40,w*.40]:box('Crate batten',(x+dx,y-d/2-.018,z),(.095,.045,h),card,.006)
 for dy in [-d*.37,d*.37]:box('Crate lid slat',(x,y+dy,stack+h+.025),(w,.11,.05),card,.006)
 for dx in [-w/2+.04,w/2-.04]:box('Crate repair angle',(x+dx,y-d/2-.035,z+h*.27),(.07,.045,.22),bright,.005)
for i,yy in enumerate([7.4,10.5,14.2,17.4,20.7]):
 for j,xx in enumerate([16.65,19.0,23.5]):
  if xx==16.65 and yy==14.2:continue
  w=1.25+.13*((i+j)%3);d=1.25+.10*((i+j)%2);h=.72+.16*((i+j)%3);crate(xx,yy,w,d,h)
  top=0
  if (i+j)%3==0:crate(xx,yy,w*.8,d*.85,.48,h+.05);top=.53
  collision(xx,yy,(h+top)/2,w+.06,d+.06,h+top)
zone(19,10.5,0,'Склад пересчёта','Коробки и ящики, учёт готовой продукции перед отгрузкой.')
# repair bench plus clipped wood and corner brackets
x,y=23.25,24.0
box('Crate repair worktop',(x,y,.94),(3.0,.85,.10),wood)
for dx in [-1.35,1.35]:
 for dy in [-.34,.34]:box('Repair bench leg',(x+dx,y+dy,.44),(.08,.08,.88),beam)
for i in range(3):box('Repair boards',(x-.72+i*.27,y+.15,1.02),(.20,.64,.06),wood)
for dx in [-.4,-.17,.08]:box('Metal corner bracket',(x+dx,y-.25,1.01),(.12,.13,.025),bright);box('Metal corner flange',(x+dx,y-.2,1.065),(.12,.025,.11),bright)
rod('Repair saw handle',(x+.58,y-.15,1.04),(x+1.05,y-.15,1.04),.035,black);box('Repair saw blade',(x+.3,y-.15,1.04),(.43,.11,.014),metal)
collision(x,y,.5,3.05,.85,1.0);zone(x,y,0,'Ремонт ящиков','Крепление уголков, ремонт и подгонка древесины для штабелёра.')
# clear reserve areas for the planned CNC and laser rather than installing fictional machines
for xx,yy,w,d,txt in [(16.7,24.5,2.6,2.4,'CNC TURN'),(19.9,24.5,2.6,2.4,'CNC MILL'),(20.0,26.8,7.3,1.5,'LASER / FUTURE')]:
 for dx in [-w/2,w/2]:floor_line(xx+dx,yy,.04,d)
 for dy in [-d/2,d/2]:floor_line(xx,yy+dy,w,.04)
 text('Future floor reserve',txt,(xx,yy,.017),.24,(0,0,0),m=mark)
zone(18.5,25.2,0,'Резерв под будущее оборудование','Планируются токарный и фрезерный станки с ЧПУ, лазерная резка. Пока оборудование не установлено.')
# SECOND FLOOR: assumed rear mezzanine, one office, material shelves, hubs / parts boxes.
UP=3.65
slab('Upper floor slab',0,32.2,18,7.6,UP)
# stair flight ends at y=28.4, elevation rises 3.65 over 6.6 m
start=21.8;run=6.6;rise=UP;steps=22;stairx=-.25
for i in range(steps):
 yy=start+(i+.5)*run/steps;z=(i+1)*rise/steps
 box('Stair tread',(stairx,yy,z-.08),(1.52,run/steps+.015,.16),metal,.008)
for dx in [-.78,.78]:
 rod('Stair side stringer',(stairx+dx,start,.0),(stairx+dx,start+run,UP),.075,beam)
 rod('Stair handrail',(stairx+dx,start,1.03),(stairx+dx,start+run,UP+1.03),.029,beam)
 for i in range(0,steps+1,4):
  yy=start+i*run/steps;zz=i*rise/steps;rod('Stair baluster',(stairx+dx,yy,zz),(stairx+dx,yy,zz+1.03),.022,beam)
# ramp in Godot has its long local z-axis sloping up toward negative z
length=math.hypot(run,rise);angle=math.atan2(rise,run);collision(stairx,start+run/2,rise/2-.08,1.53,length,.15,angle)
for xx,w in [(-5.0,7.7),(4.9,7.5)]:
 rod('Upper guard rail',(xx-w/2,28.42,UP+1.0),(xx+w/2,28.42,UP+1.0),.035,beam)
 for j in range(4):rod('Upper guard rail post',(xx-w/2+j*w/3,28.42,UP),(xx-w/2+j*w/3,28.42,UP+1.0),.026,beam)
 collision(xx,28.42,UP+.51,w,.10,1.02)
# office enclosure, doorway towards landing and side wall towards material shelving
partition_v('Upstairs office wall',-3.0,30.05,3.3,2.7,UP);partition_v('Upstairs office wall',-3.0,34.3,3.4,2.7,UP)
partition_h('Upstairs office front',-6.0,28.65,6,2.7,UP)
# office desk, chair and documentation
box('Office desk',(-6.1,33.2,UP+.76),(2.1,.85,.07),wood)
for dx in [-.94,.94]:
 for dy in [-.32,.32]:box('Office desk leg',(-6.1+dx,33.2+dy,UP+.36),(.055,.055,.72),beam)
box('Office desk monitor',(-6.1,33.42,UP+1.04),(.55,.055,.32),mat_dark);box('Monitor foot',(-6.1,33.42,UP+.84),(.28,.18,.035),mat_dark)
box('Office chair seat',(-6.1,31.95,UP+.49),(.51,.52,.09),black);box('Office chair back',(-6.1,31.72,UP+.85),(.5,.10,.55),black);cyl('Office chair column',(-6.1,31.95,UP+.24),.038,.48,metal)
collision(-6.1,33.2,UP+.4,2.1,.9,.8);zone(-6.1,32,UP,'Кабинет','Кабинет второго этажа.')
# shelves raised as independent geometry, same documented material storage
def raised_shelf(x,y,w,kind):
 before=set(bpy.data.objects);shelf(x,y,w,.73,2.85,kind)
 for obj in set(bpy.data.objects)-before:obj.location.z+=UP
 collision(x,y,UP+1.43,w+.05,.78,2.85)
raised_shelf(-.7,34.8,3.0,'stock');raised_shelf(2.5,34.8,2.5,'stock')
# visible metal cans and drums for casting materials (no physical chemistry parameters)
for xx in [-1.85,-1.2,-.55]:
 cyl('Material can',(xx,34.48,UP+1.23),.19,.31,metal);cyl('Material can lid',(xx,34.48,UP+1.395),.20,.035,bright)
zone(-.5,33.8,UP,'Материалы для заливки','Стеллажи за стенкой кабинета, банки и материалы.')
for xx,yy in [(4.8,30.8),(6.9,30.8),(4.8,33.2),(6.9,33.2)]:
 crate(xx,yy,1.35,1.12,.77,UP);collision(xx,yy,UP+.40,1.4,1.17,.8)
 for dx in [-.37,.0,.37]:tube('Hub stock',(xx+dx,yy,UP+.86),.14,.065,.10,metal)
zone(5.7,32.5,UP,'Ступицы и запчасти','Ящики со ступицами и деталями для станков и станции.')
# upper ceiling area lighting
for xx in [-5.5,0,5.5]:area('Upper floor light',(xx,33,6.55),(xx,33,UP),110,1.6,(.95,.97,1),.45)
# Scene. Render cameras are layout/preproduction targets.
s=bpy.context.scene
world=bpy.data.worlds.new('Neutral day');world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.85,.88,.92,1);world.node_tree.nodes['Background'].inputs[1].default_value=.22;s.world=world
for L in bpy.data.lights:
 if L.type=='AREA':L.energy*=.8

def cam(n,p,t,lens):
 d=bpy.data.cameras.new(n);o=bpy.data.objects.new(n,d);bpy.context.collection.objects.link(o);o.location=p;o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler();d.lens=lens;d.clip_end=160;return o
s.camera=cam('Main hall view',(0,5.8,1.73),(0,23,1.45),25)
cam('Warehouse view',(20,1.2,1.73),(20,19,1.45),25)
s.render.engine='CYCLES';s.cycles.samples=48;s.cycles.use_denoising=False;s.cycles.max_bounces=5;s.render.resolution_x=1440;s.render.resolution_y=900;s.view_settings.view_transform='AgX';s.view_settings.exposure=-.25
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT,'Workshop_3D.blend'))
with open(os.path.join(ROOT,'game','layout.json'),'w',encoding='utf-8') as fp:json.dump({'colliders':coll,'points':points},fp,ensure_ascii=False,indent=2)
# glTF model, portable simplified PBR material map. Scene source retains procedural texture nodes.
for obj in bpy.context.selected_objects:obj.select_set(False)
for obj in s.objects:
 if obj.type in {'MESH','FONT'}:obj.select_set(True)
bpy.context.view_layer.objects.active=next(obj for obj in bpy.context.selected_objects if obj.type=='MESH')
bpy.ops.object.convert(target='MESH')
for m in bpy.data.materials:
 if m.use_nodes:
  pp=m.node_tree.nodes.get('Principled BSDF')
  if pp:
   for k in ['Base Color','Normal']:
    for link in list(pp.inputs[k].links):m.node_tree.links.remove(link)
   pp.inputs['Base Color'].default_value=m.diffuse_color
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT,'game','assets','workshop.glb'),export_format='GLB',use_selection=True,export_apply=True,export_lights=False,export_cameras=False)
print('DONE',len(s.objects),len(coll),len(points))
