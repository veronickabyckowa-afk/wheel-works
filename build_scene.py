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
# workshop envelope 14 x 18 m
box('Slab',(0,1,-.15),(14,18,.3),floor,.015)
# expansion joints
for x in [-4.6,0,4.6]:box('Expansion joint',(x,1,.002),(.012,18,.005),beam,.0)
for y in [-4,2,8]:box('Expansion joint',(0,y,.003),(14,.012,.005),beam,0)
# bay divider markings, some dashed to avoid decorative stripe excess
for y in [-6,-4.65,-3.3,-1.95,-.6,.75,2.1,3.45,4.8,6.15,7.5]:
 box('Walkway mark',(-1.1,y,.009),(.045,.76,.006),mark,0);box('Walkway mark',(2.25,y,.009),(.045,.76,.006),mark,0)
# back facade windows
for y in [-7.95,9.95]:
 if y<0:continue
 box('Back lower wall',(0,y,1.10),(14,.22,2.2),wall,.01);box('Back top',(0,y,4.88),(14,.22,1.18),wall,.01)
 for x in [-7,-3.5,0,3.5,7]:box('Concrete pier',(x,y,3.3),(.22,.25,2.4),wall)
 for x in [-5.25,-1.75,1.75,5.25]:
  box('Window daylight',(x,y+.065,3.28),(3.25,.08,2.1),sky,.005)
  for z in [2.22,3.28,4.34]:box('Glazing horizontal',(x,y-.08,z),(3.25,.05,.06),beam,.005)
  for xx in [x-1.6,x,x+1.6]:box('Glazing mullion',(xx,y-.08,3.28),(.055,.065,2.12),beam,.005)
# left wall 4 window bays, right doors and wall
for x in [-7,7]:
 box('Wall plinth',(x,1,.88),(.22,18,1.76),wall)
 box('Upper wall',(x,1,4.88),(.22,18,1.18),wall)
 for y in [-8,-3.5,1,5.5,10]:box('Wall pilaster',(x,y,3),(.24,.25,2.9),wall)
 for y in [-5.75,-1.25,3.25,7.75]:
  if x>0:box('Right infill',(x,y,3.04),(.22,4.35,2.52),wall)
  else:
   box('Daylight window',(x-.06,y,3.05),(.07,4.28,2.54),sky,.005)
   for z in [1.81,3.05,4.29]:box('Window horizontal',(x+.085,y,z),(.065,4.28,.06),beam,.005)
   for yy in [y-2.1,y,y+2.1]:box('Window vertical',(x+.08,yy,3.05),(.065,.055,2.51),beam,.005)
# roof and steel structure
box('Roof sheet',(0,1,5.54),(14,18,.15),ceiling,.01)
for y in [-7.5,-3.6,.3,4.2,8.1]:
 for x in [-6.83,6.83]:
  box('I beam web',(x,y,2.72),(.15,.16,5.44),beam);box('I beam flange',(x-.12,y,2.72),(.05,.37,5.44),beam,.008);box('I beam flange',(x+.12,y,2.72),(.05,.37,5.44),beam,.008);box('Column foot',(x,y,.11),(.48,.48,.22),mat_dark)
 box('Roof main beam',(0,y,5.12),(13.7,.17,.32),beam,.01);box('Beam lower flange',(0,y,4.92),(13.7,.32,.06),beam,.005)
 for x in [-4.5,0,4.5]:rod('Bracing',(x-1.25,y,4.96),(x+1.25,y,5.4),.035,beam)
for x in [-4.5,-1.5,1.5,4.5]:box('Roof purlin',(x,1,5.35),(.11,17.8,.12),beam,.008)
# cable tray and air pipes
for x in [-6.55,6.55]:
 rod('Compressed air main',(x,-7.7,3.75),(x,9.5,3.75),.035,metal)
 for y in [-3.6,.3,4.2,8.1]:
  box('Pipe clip',(x,y,3.75),(.16,.12,.12),beam);rod('Distribution drop',(x,y,3.75),(x,y,1.38),.019,metal);box('Distribution fitting',(x,y,1.38),(.12,.12,.13),lightpaint)
# rear service door and signage
box('Loading door',(5.2,9.78,1.48),(2.65,.18,2.95),lightpaint)
for z in [0.18,.61,1.04,1.47,1.90,2.33,2.76]:box('Door section',(5.2,9.66,z),(2.55,.03,.035),beam,.003)
# lighting strips and hanging conduit
for x in [-4.6,0,4.6]:
 for y in [-4.6,0.2,5.0]:
  for dx in [-.76,.76]:rod('Luminaire drop',(x+dx,y,5.25),(x+dx,y,4.55),.012,beam)
  box('Luminaire body',(x,y,4.55),(2.15,.22,.11),mat_dark,.022);box('Light diffuser',(x,y,4.48),(2.05,.17,.047),light,.015)
  area('Neutral overhead',(x,y,4.43),(x,y,0),140,2.0,(.94,.97,1),.18)
for y in [-4.5,0,4.5,8]:area('Window fill',(-6.6,y,3.45),(2,y,1),440,3.8,(.94,.97,1),2.1)
area('Rear daylight',(0,9.4,4),(0,-2,1.1),680,10,(.91,.95,1),2.8)
# lathe assembly: 4.05m long, independent detailed geometry. local x,y,z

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
lathe(-4.15,-.25)
lathe(-4.15,2.25)
# assembly workbench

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
workbench(0,6.25)
workbench(0,8.35)
# shelving banks, stock of molds, packaging and wheel hubs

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
shelf(-4.75,7.0,2.65,.8,2.85,'stock');shelf(-4.75,8.6,2.65,.8,2.85,'stock');shelf(5.15,-3.65,2.1,.75,2.85,'mold');shelf(4.7,7.0,2.6,.8,2.85,'stock')
# drill press, casting station and compressor
x,y=-5.0,4.65
box('Drill base',(x,y,.09),(.67,.65,.18),mat_dark);cyl('Drill column',(x,y+.12,1.05),.07,1.82,metal)
box('Adjustable drill table',(x,y-.13,.99),(.58,.58,.10),metal)
for xx in [-.17,0,.17]:box('Drill table T slots',(x+xx,y-.13,1.045),(.032,.49,.012),mat_dark,.003)
box('Drill head',(x,y-.07,1.99),(.49,.65,.34),paint,.055);cyl('Drill spindle',(x,y-.25,1.71),.052,.28,bright);cyl('Drill bit',(x,y-.25,1.52),.019,.17,metal)
for a in [0,2*pi/3,4*pi/3]:
 rod('Quill lever',(x+.27,y,1.98),(x+.44,y+.22*cos(a),1.98+.22*sin(a)),.017,bright)
box('Drill controls',(x-.09,y-.413,1.98),(.25,.04,.16),lightpaint);cyl('Drill stop',(x-.09,y-.45,1.98),.035,.045,red,'y')
# Casting oven and mixer (concept geometry)
x,y=5.0,-6.25
box('Oven bottom plinth',(x,y,.14),(1.35,.93,.28),mat_dark)
box('Oven metal enclosure',(x,y,1.14),(1.35,.95,1.84),lightpaint,.038)
box('Oven door',(x-.14,y-.49,1.28),(.93,.09,1.34),paint,.025)
box('Oven viewing window',(x-.14,y-.548,1.31),(.67,.02,.83),mat_dark,.018)
# no see-through fake glow; dark tinted glass
oven_glass=mat('Oven window smoked glass',(.085,.12,.14),.17,.22)
box('Oven window glass',(x-.14,y-.566,1.31),(.58,.014,.74),oven_glass,.018)
rod('Oven door handle',(x+.30,y-.60,.96),(x+.30,y-.60,1.53),.025,bright)
for z in [.83,1.70]:box('Door hinge',(x-.64,y-.55,z),(.08,.09,.13),metal)
box('Oven control panel',(x+.49,y-.51,1.43),(.23,.05,.72),mat_dark,.018)
box('Temperature display',(x+.49,y-.542,1.63),(.15,.012,.085),black,.005);text('Oven model temperature','080',(x+.49,y-.554,1.63),.055,m=white)
for z in [1.42,1.29,1.16]:cyl('Oven controls',(x+.49,y-.558,z),.033,.035,red if z==1.16 else bright,'y')
text('Oven id','THERMAL',(x-.14,y-.547,1.99),.085)
# casting mixer
x,y=-2.9,-5.7
box('Mixer base',(x,y,.12),(1.2,.92,.24),mat_dark)
for dx in [-.48,.48]:box('Mixer upright',(x+dx,y+.25,1.05),(.12,.13,1.9),paint)
box('Motor support',(x,y+.25,2.02),(1.08,.22,.16),paint)
cyl('Mixer motor',(x,y,2.21),.19,.28,mat_dark)
for a in range(12):
 th=2*pi*a/12; box('Motor cooling fin',(x+.196*cos(th),y+.196*sin(th),2.21),(.027,.027,.24),metal,.004)
rod('Mixer shaft',(x,y,2.07),(x,y,1.01),.025,bright)
cyl('Mixing vessel body',(x,y,.99),.37,.64,bright);tube('Mixing vessel lip',(x,y,1.33),.40,.33,.052,bright)
cyl('Vessel inside',(x,y,1.319),.32,.014,mat_dark)
for a in [0,pi]:rod('Tank grip',(x+.40*cos(a),y-.15,1.17),(x+.40*cos(a),y+.15,1.17),.025,metal)
box('Mixer controller',(x+.48,y-.29,1.63),(.25,.20,.31),lightpaint);cyl('Mixer emergency switch',(x+.48,y-.41,1.63),.038,.052,red,'y')
# compressor station near rear wall
x,y=5.0,8.65
cyl('Air receiver',(x,y,.50),.40,1.42,paint,'x',56)
for dx in [-.52,.52]:box('Compressor feet',(x+dx,y,.14),(.19,.63,.24),mat_dark)
box('Compressor mounted frame',(x,y,.92),(1.08,.64,.14),beam)
cyl('Air compressor motor',(x-.27,y,1.16),.24,.38,mat_dark,'x')
for i in range(7):box('Cooling fin',(x+.23,y,1.05+i*.055),(.45,.44,.025),metal,.004)
ring('Air hose coil',(x+.77,y,.63),.24,.025,blue,'x')
# small tool trolley
x,y=-2.5,4.15
box('Tool trolley body',(x,y,.55),(.72,.49,.91),mat_dark,.04)
for z in [.31,.45,.59,.73,.87]:
 box('Tool drawer front',(x,y-.255,z),(.66,.04,.113),lightpaint,.01);box('Drawer handle',(x,y-.285,z),(.35,.03,.023),bright,.005)
box('Tool trolley top',(x,y,1.02),(.78,.55,.06),black)
for xx in [-.25,.25]:
 for yy in [-.18,.18]:cyl('Trolley caster',(x+xx,y+yy,.075),.07,.055,black,'x')
# Two welding posts on the right
def weld_booth(x,y):
 box('Welding workstation',(x,y,.93),(2.05,.84,.10),metal)
 for dx in [-.9,.9]:
  for dy in [-.34,.34]:box('Welding table leg',(x+dx,y+dy,.45),(.07,.07,.9),beam)
 for dx in [-1.1,1.1]:box('Weld booth side frame',(x+dx,y,1.31),(.06,.9,2.55),beam);box('Weld booth screen',(x+dx,y+.03,1.53),(.045,.82,1.75),mat_dark)
 box('Weld booth rear',(x,y+.46,1.53),(2.24,.07,1.75),mat_dark)

weld_booth(4.45,.1)
weld_booth(4.45,3.35)
# pallet and labeled workshop zone boards (functional)
for x,y in [(3.3,8.6),(-2.0,8.9)]:
 for i in range(5):box('Pallet deck',(x-.48+i*.24,y,.12),(.20,.97,.055),wood,.01)
 for dy in [-.34,0,.34]: box('Pallet bearer',(x,y+dy,.055),(1.2,.12,.09),wood)
for x,y,body in [(-4.75,6.53,'STOCK'),(4.7,6.54,'COMPONENTS'),(5.15,-4.08,'MOULDS')]:
 box('Zone location plate',(x,y,2.83),(1.10,.025,.16),mat_dark,.013);text('Zone label',body,(x,y-.02,2.83),.075)
# Fully separated casting room at the front. Main circulation/portal remains in the center.
for xx in [-4.16,4.16]:
 box('Casting partition / full height',(xx,-2.35,2.71),(5.68,.22,5.42),wall,.012)
 box('Casting partition lower skirting',(xx,-2.22,.13),(5.68,.06,.24),mat_dark,.008)
 box('Casting partition lower skirting',(xx,-2.48,.13),(5.68,.06,.24),mat_dark,.008)
box('Casting entrance lintel',(0,-2.35,4.17),(2.64,.25,2.5),wall,.012)
for xx in [-1.34,1.34]:box('Casting entrance jamb',(xx,-2.35,1.45),(.12,.28,2.9),beam,.01)
box('Casting entrance identification',(0,-2.5,3.14),(2.14,.045,.30),mat_dark,.012)
text('Casting room sign','CASTING  /  POURING',(0,-2.531,3.14),.12,m=white)
# Front facade with access opening; internal partition has an open sliding-door portal.
for xx in [-4.22,4.22]:box('Front wall',(xx,-7.95,2.71),(5.55,.22,5.42),wall,.01)
box('Front lintel',(0,-7.95,4.18),(2.9,.22,2.48),wall,.012)
for xx in [-1.44,1.44]:box('Front door jamb',(xx,-7.95,1.46),(.12,.26,2.92),beam,.01)
# Large dosing/mixing station, concept placeholder based on a general two-tank configuration.
X,Y=-5.3,-5.7
box('Large station skid',(X,Y,.13),(1.86,1.15,.26),mat_dark,.025)
for dx in [-.47,.47]:
 cyl('Dosing reservoir',(X+dx,Y+.12,1.13),.365,1.55,bright,vertices=48)
 cyl('Dosing reservoir lid',(X+dx,Y+.12,1.93),.39,.08,metal,vertices=48)
 cyl('Metering pump motor',(X+dx,Y-.34,.52),.17,.29,mat_dark,'x')
 cyl('Tank level port',(X+dx,Y-.22,1.57),.048,.06,blue,'y')
 rod('Transfer piping',(X+dx,Y+.12,1.97),(X+dx,Y+.12,2.2),.027,bright)
 rod('Transfer piping',(X+dx,Y+.12,2.2),(X,Y-.23,2.2),.027,bright)
box('Dosing support frame',(X,Y+.47,1.76),(1.8,.10,2.65),beam,.018)
box('Dosing cross member',(X,Y,2.3),(1.8,.12,.12),beam,.014)
box('Dosing cabinet',(X+.93,Y-.1,1.08),(.44,.55,1.45),lightpaint,.035)
box('Dosing controller panel',(X+.93,Y-.397,1.5),(.34,.035,.43),mat_dark,.015)
box('Dosing screen',(X+.93,Y-.425,1.62),(.25,.02,.15),black,.007)
for z in [1.32,1.42]:cyl('Dosing button',(X+.93,Y-.447,z),.036,.05,red if z==1.32 else bright,'y')
rod('Dispense head',(X,Y-.23,2.2),(X,Y-.23,1.49),.04,bright)
box('Mould loading table',(X,Y-.76,.81),(1.32,.62,.09),metal,.02)
for xx in [-.57,.57]:
 for yy in [-1.02,-.52]:box('Loading table leg',(X+xx,Y+yy,.4),(.065,.065,.80),beam,.008)
# casting mould station with worktop and cup (no invented technical workflow).
box('Manual station bench',(1.8,-5.45,.95),(1.5,.75,.07),wood,.025)
for dx in [-.66,.66]:
 for dy in [-.28,.28]:box('Manual station leg',(1.8+dx,-5.45+dy,.46),(.07,.07,.92),beam,.008)
for dx in [-.36,.15]:tube('Prepared mould',(1.8+dx,-5.4,1.10),.23,.15,.23,metal)
# camera and render
scene=bpy.context.scene
world=bpy.data.worlds.new('Overcast high windows');world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.65,.76,.9,1);world.node_tree.nodes['Background'].inputs[1].default_value=.32;scene.world=world
for L in bpy.data.lights:
 if L.type=='AREA': L.energy*=.62
# open-sided foreground wall intentionally excluded, virtual workshop camera

def cam(n,p,t,lens):
 d=bpy.data.cameras.new(n);o=bpy.data.objects.new(n,d);bpy.context.collection.objects.link(o);o.location=p;o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler();d.lens=lens;d.clip_end=90;return o
main=cam('01 Main hall from entrance',(0,-1.65,1.72),(0,6.4,1.45),24)
close=cam('02 Casting room',(2.3,-7.4,1.68),(-3.9,-5.2,1.46),28)
scene.camera=main
scene.render.engine='CYCLES';scene.cycles.samples=36;scene.cycles.use_denoising=False;scene.cycles.max_bounces=5
scene.render.resolution_x=1440;scene.render.resolution_y=900;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast';scene.view_settings.exposure=-.25
scene.render.image_settings.file_format='PNG';scene.render.filepath=os.path.join(ROOT,'renders','workshop_view.png')
# save scene and render target
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT,'Workshop_3D.blend'))
# Rendering separated to keep reusable source and preview independent.
# export existing 3D geometry with PBR base values to glTF. Lights/cameras are recreated in game.
for o in bpy.context.selected_objects:o.select_set(False)
for o in bpy.context.scene.objects:
 if o.type in {'MESH','FONT'}:o.select_set(True)
# Convert fonts to mesh (for glTF), leaving saved blend untouched
bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
bpy.ops.object.convert(target='MESH')
# Convert procedural color graph to explicit material base color for portable preview.
for m in bpy.data.materials:
 if m.use_nodes:
  p=m.node_tree.nodes.get('Principled BSDF');
  if p:
   for key in ['Base Color','Normal']:
    for link in list(p.inputs[key].links):m.node_tree.links.remove(link)
   p.inputs['Base Color'].default_value=m.diffuse_color
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT,'game','assets','workshop.glb'),export_format='GLB',use_selection=True,export_apply=True,export_lights=False,export_cameras=False)
print('DONE RENDER AND GLB',len(bpy.context.scene.objects))
