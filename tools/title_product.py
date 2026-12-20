import bpy as b,math as m,sys,random
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene;random.seed(32)
s.world=b.data.worlds.new("dusk");s.world.color=(.055,.075,.11)
def mat(n,c,met,rough):
 a=b.data.materials.new(n);a.use_nodes=True;t=a.node_tree;p=t.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*c,1);p.inputs['Metallic'].default_value=met;p.inputs['Roughness'].default_value=rough
 noise=t.nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=95;noise.inputs['Detail'].default_value=3
 bump=t.nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.16;bump.inputs['Distance'].default_value=.009;t.links.new(noise.outputs[0],bump.inputs['Height']);t.links.new(bump.outputs[0],p.inputs['Normal'])
 return a
steel=mat('machined',(.49,.54,.59),.91,.26)
black=mat('seal',(.012,.017,.024),.1,.41)
red=mat('cast polyurethane',(.18,.012,.032),.1,.32)
blue=mat('hub',(.035,.06,.095),.61,.3)
floor=mat('slate',(.024,.037,.057),.65,.51)
def ring(r,hole,h,a,w=.01,x=0,z=1.003):
 N=128;vs=[];fs=[]
 for R,Y in [(r,-h/2),(r,h/2),(hole,h/2),(hole,-h/2)]:
  for i in range(N):vs.append((x+R*m.cos(i*m.tau/N),Y,z+R*m.sin(i*m.tau/N)))
 for j in range(4):
  for i in range(N):
   u=j*N;v=(j+1)%4*N;k=(i+1)%N;fs.append((u+i,v+i,v+k,u+k))
 mesh=b.data.meshes.new("turned");mesh.from_pydata(vs,[],fs);mesh.update()
 o=b.data.objects.new("turned",mesh);s.collection.objects.link(o);o.data.materials.append(a)
 for f in mesh.polygons:f.use_smooth=f.index//N in [0,2]
 mod=o.modifiers.new('rolled','BEVEL');mod.width=w;mod.segments=5;mod.harden_normals=True
 o.modifiers.new('normals','WEIGHTED_NORMAL');return o
ring(1,.738,.69,red,.064);ring(.747,.29,.62,blue,.032)
for r in [.772,.936,.955]:ring(r,r-.006,.694,red,.002)
ring(.7,.674,.635,steel,.006);ring(.41,.186,.79,steel,.019);ring(.355,.315,.798,black,.003);ring(.316,.305,.8,steel,.002);ring(.304,.227,.796,black,.003);ring(.23,.18,.836,steel,.012)
for i in range(8):
 t=i*m.tau/8;x=.538*m.cos(t);z=1.003+.538*m.sin(t)
 ring(.081,.068,.645,steel,.004,x,z);ring(.069,.001,.625,black,.002,x,z)
b.ops.mesh.primitive_cube_add(location=(0,0,-.12),scale=(35,35,.12));b.context.object.data.materials.append(floor)
for i in range(15):
 x=random.uniform(-4,4);y=random.uniform(2.4,6);h=random.uniform(.12,.48)
 if i>=12:x,y,h=1.41,.4,.074
 o=ring(.38 if i<12 else .22,.118,h,steel,.008,0,0);o.location=(x,y,h/2+max(0,i-12)*h);o.rotation_euler.x=m.pi/2
def light(pos,c,e,size,sy):
 b.ops.object.light_add(type='AREA',location=pos);o=b.context.object;o.data.color=c;o.data.energy=e;o.data.shape='RECTANGLE';o.data.size=size;o.data.size_y=sy;o.rotation_euler=(Vector((0,0,1))-o.location).to_track_quat('-Z','Y').to_euler()
light((-3,-3,4),(.77,.85,1),390,1.3,4);light((2,2,4),(1,.84,.68),610,3,.6);light((2,-4,1.7),(.94,.96,1),115,.35,3);light((-3,3,2),(.4,.6,1),280,.6,4)
b.ops.object.camera_add(location=(3.1,-5.7,2.55));cam=b.context.object;s.camera=cam;cam.rotation_euler=(Vector((-.9,-.45,1.02))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=48;cam.data.dof.use_dof=True;cam.data.dof.focus_distance=6.28;cam.data.dof.aperture_fstop=.46
w,n,d=sys.argv[-3:];s.render.engine='CYCLES';s.cycles.samples=int(n);s.cycles.max_bounces=4;s.cycles.use_denoising=False;s.render.resolution_x=int(w);s.render.resolution_y=int(w)*9//16;s.render.resolution_percentage=100;s.view_settings.look='AgX - Medium High Contrast';s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=89;s.render.filepath=d;b.ops.render.render(write_still=True)
