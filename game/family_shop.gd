extends Node3D
const Rig=preload("res://worker_rig.gd")
const Ink="1c2b40"
const Steel="9aa9b7"
const Red="98354b"
const Ivory="e5daca"
const Dark="101926"
var mats={}
var boxes={}
var tubes={}
var stations=[]
var doors=[]
var plate:Label3D
var arm:Node3D
var spindle:Node3D
var nozzle:Node3D
var ram:Node3D
var needle:Node3D
var stream:Node3D
var shavings=[]
var worker
var avatar
var vest
var hand
var item
var tire
var core
var body:RigidBody3D
var face
var dial
var chroma=StandardMaterial3D.new()
func group(p,pos):
	var n=Node3D.new();p.add_child(n);n.position=pos;return n
func mesh(p,pos,shape,color):
	var n=MeshInstance3D.new();p.add_child(n);n.position=pos;n.mesh=shape
	if not mats.has(color):
		var m=StandardMaterial3D.new();m.albedo_color=Color(color);m.roughness=.46
		if color==Steel:m.metallic=.55;m.roughness=.27
		if color=="fff6df":m.emission_enabled=true;m.emission=Color(color)
		mats[color]=m
	n.material_override=mats[color];return n
func box(p,x,y,z,w,h,l,c):
	var key=Vector3(w,h,l)
	if not boxes.has(key):
		var b=BoxMesh.new();b.size=key;boxes[key]=b
	return mesh(p,Vector3(x,y,z),boxes[key],c)
func cyl(p,x,y,z,r,h,c,axis=0):
	var key=Vector2(r,h)
	if not tubes.has(key):
		var b=CylinderMesh.new();b.height=h;b.top_radius=r;b.bottom_radius=r;b.radial_segments=12 if r<.035 else 36;b.rings=1;tubes[key]=b
	var n=mesh(p,Vector3(x,y,z),tubes[key],c)
	if axis==1:n.rotation.z=PI/2
	if axis==2:n.rotation.x=PI/2
	return n
func sign3(p,x,y,z,t,s=.002):
	var l=Label3D.new();p.add_child(l);l.position=Vector3(x,y,z);l.text=t;l.font=preload("res://assets/ui/Manrope-Bold.ttf");l.pixel_size=s;l.font_size=42;l.outline_size=0;return l
func solid(p,pos,size):
	var col=CollisionShape3D.new();p.add_child(col);col.position=pos;col.shape=BoxShape3D.new();col.shape.size=size
func setup(cam,look,posts):
	var floorbody=StaticBody3D.new();add_child(floorbody)
	solid(floorbody,Vector3(12,-.1,1),Vector3(36,.2,9))
	box(self,12,-.06,1,36,.12,10,"615d60")
	box(self,12,2,-.92,36,5,.15,"c2bcb3")
	box(self,12,.73,-.82,36,1.46,.1,"455063")
	box(self,12,1.5,-.82,36,.045,.1,Red)
	box(self,12,3.8,1,36,.1,8,Ink).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in posts.size():
		var p=group(self,Vector3(i*3,0,0));stations.append(p)
		box(p,-1.47,1.9,-.66,.14,3.8,.22,Ink)
		box(p,0,2.38,-.69,2.1,.29,.06,Ink)
		box(p,-.99,2.38,-.65,.12,.29,.02,Red)
		sign3(p,0,2.38,-.65,"%02d    /    %s"%[i+1,posts[i].to_upper()],.0024)
		for j in 4:box(p,-.96+.64*j,3,-.74,.61,.8,.05,"cedae5")
		box(p,0,2.7,-.14,1.6,.07,.19,"fff6df")
		box(p,0,.006,1.1,2.85,.009,.05,Ivory)
		if i==0:continue
		solid(floorbody,p.position+Vector3(0,.43,0),Vector3(2.2,.86,1.1))
		box(p,0,.8,0,2.2,.12,1.1,"44516a")
		box(p,0,.71,0,2.17,.06,1.04,Dark)
		for x in [-.76,.76]:
			box(p,x,.35,0,.59,.7,.92,Ink)
			for j in 3:
				box(p,x,.18+j*.2,.47,.54,.18,.04,"344861")
				box(p,x,.22+j*.2,.5,.21,.023,.04,Steel)
		for x in [-.97,.97]:cyl(p,x,.866,.45,.019,.012,Dark)
	for j in 3:
		var p=group(stations[0],Vector3((j-1)*.7,0,0))
		box(p,0,1,-.44,.68,2,.1,Dark)
		for edge in [-.33,.33]:box(p,edge,1,-.19,.016,2,.42,Ink)
		var door=group(p,Vector3(-.34,0,.01));doors.append(door)
		box(door,.34,1,0,.66,1.98,.04,Ink if j!=1 else Red)
		var l=sign3(door,.34,1.48,.027,["Павел","Анна","Сергей"][j],.003)
		if j==1:plate=l
		box(door,.57,1,.05,.034,.22,.07,Steel)
		for k in 4:box(door,.34,1.8-k*.047,.018,.36,.017,.024,Dark)
		box(p,0,1.24,-.186,.61,.04,.29,Steel)
		cyl(p,0,1.34,-.19,.14,.15,Ivory)
		box(p,0,.83,-.17,.38,.55,.09,Red)
	# Rack
	for j in 3:
		for k in 3-j:cyl(stations[1],0,.96+.19*j,-.34+k*.23+j*.11,.105,1.7-j*.25,Steel,1)
	var saw=stations[2]
	box(saw,0,.91,0,1.65,.1,.79,Ivory)
	arm=group(saw,Vector3(.63,1.02,0))
	box(arm,-.58,.29,0,1.21,.17,.22,"b22e3c")
	for x in [0,-1.16]:
		cyl(arm,x,.18,0,.204,.24,"b22e3c",2)
		cyl(arm,x,.18,.13,.06,.045,Steel,2)
	cyl(arm,0,.19,-.24,.16,.34,Dark,2)
	box(arm,-.58,-.008,0,1.04,.024,.02,Steel)
	box(arm,-1.1,.48,0,.06,.24,.08,Dark)
	box(arm,-1,.61,0,.26,.055,.08,Dark);arm.rotation.z=-.42
	for x in [-.33,.33]:box(saw,x,1.02,.16,.09,.16,.3,Ink)
	var lathe=stations[3]
	box(lathe,-.7,1.14,0,.51,.56,.63,Red)
	spindle=group(lathe,Vector3(-.35,1.21,0))
	cyl(spindle,0,0,0,.218,.2,Steel,1)
	for i in 3:
		var a=group(spindle,Vector3.ZERO);a.rotation.x=i*TAU/3
		box(a,.11,.14,0,.09,.107,.075,Dark)
	for z in [-.27,.27]:cyl(lathe,.25,.93,z,.036,1.35,Steel,1)
	box(lathe,.51,1.04,.24,.34,.22,.3,Ink)
	box(lathe,.34,1.17,.18,.36,.05,.07,Ivory)
	for j in 36:shavings.append(box(lathe,-.27+j*.028,.88,.36+.07*sin(j),.05,.026,.014,Steel))
	var oven=stations[4]
	box(oven,0,1.34,-.24,1.52,1.02,.51,Ink)
	box(oven,0,1.32,.024,1.27,.74,.04,Dark)
	for side in [-1,1]:box(oven,.59*side,1.32,.08,.026,.62,.06,"ff8092")
	box(oven,0,1,.19,1.31,.048,.67,Steel)
	face=sign3(oven,0,1.766,.022,"105 °C",.0026)
	var pour=stations[5]
	for i in 3:
		var x=-.77+i*.3
		cyl(pour,x,1.16,-.32,.13,.6,[Ivory,Steel,Red][i])
		cyl(pour,x,1.48,-.32,.08,.06,Ink)
		cyl(pour,x,1.16,-.32,.133,.16,Ink)
		sign3(pour,x,1.16,-.18,["А","Б","К"][i],.0024)
	cyl(pour,.15,.91,.12,.375,.1,Dark)
	cyl(pour,.15,.97,.12,.33,.06,Steel)
	nozzle=group(pour,Vector3(.325,1.63,.12))
	cyl(nozzle,0,0,0,.117,.25,Steel);cyl(nozzle,0,-.165,0,.042,.08,Dark)
	box(nozzle,.185,.03,0,.19,.05,.055,Ink)
	stream=cyl(nozzle,0,-.39,0,.012,.4,Red);stream.material_override=chroma
	var press=stations[6]
	for x in [-.47,.47]:cyl(press,x,1.34,0,.055,.95,Steel)
	box(press,0,1.82,0,1.15,.18,.42,Red)
	ram=cyl(press,0,1.56,0,.085,.43,Steel)
	cyl(press,.56,1.6,.22,.195,.09,Dark,2);cyl(press,.56,1.6,.27,.174,.02,Ivory,2)
	needle=group(press,Vector3(.56,1.6,.29));box(needle,0,.065,0,.012,.137,.012,Red)
	dial=sign3(press,.56,1.31,.3,"0 бар",.002)
	for i in 13:
		var tick=group(press,Vector3(.56,1.6,.29));tick.rotation.z=(6-i)*.32;box(tick,0,.15,0,.009,.025,.009,Dark)
	for i in [7,8]:
		box(stations[i],-.59,1.06,-.2,.53,.4,.32,Ink)
		sign3(stations[i],-.59,1.06,-.03,"ARC" if i==7 else "ОТК")
		for j in 2:
			box(stations[i],.6,.89,j*.16,.49,.05,.05,Steel)
			cyl(stations[i],.84,.89,j*.16,.065,.05,Steel)
	worker=Rig.new();add_child(worker);worker.setup("mentor",0,0);worker.position=Vector3(1.15,0,.54)
	avatar=Rig.new();add_child(avatar);avatar.setup("trainee",look);avatar.position=Vector3(-3,0,0)
	vest=group(avatar,Vector3(0,1.22,.0))
	hand=group(cam,Vector3(-.13,-.31,-.74))
	body=RigidBody3D.new();add_child(body);body.freeze=true;solid(body,Vector3.ZERO,Vector3(.35,.19,.19))
	item=group(self,Vector3.ZERO)
	core=cyl(item,0,0,0,.153,.144,Steel)
	cyl(item,0,.074,0,.065,.008,Dark)
	cyl(item,0,.08,0,.044,.01,Steel)
	tire=cyl(item,0,0,0,.201,.135,Red);tire.material_override=chroma
func tint(order):
	var d=order.d
	var base=Color(["ad274c","254caa","313445"][d.color])
	chroma.albedo_color=Color("dfd6c6").lerp(base,clampf(order.pigment()*2,0,1)).lightened(clampf(order.pigment()-.5,0,.28))
	core.material_override=mats[[Steel,Ink,Ivory][d.metal]]
	for i in shavings.size():shavings[i].visible=i<d.chips*6
	face.text="%d °C"%d.temp;dial.text="%.1f бар"%d.pressure
	needle.rotation.z=1.92-d.pressure*1.28;ram.position.y=1.56-minf(.32,d.pressure*.16)
	avatar.equipment(d.kit&1!=0,d.kit&2!=0,false,false);vest.visible=d.kit&4!=0
	plate.text=d.name
var mold
var bin_fill
var bearing
func details():
	mold=group(item,Vector3.ZERO)
	var rim=TorusMesh.new();rim.inner_radius=.208;rim.outer_radius=.239;rim.rings=48
	mesh(mold,Vector3(0,.067,0),rim,Steel)
	cyl(mold,0,-.076,0,.239,.014,Ink)
	for s in [-1,1]:
		box(mold,s*.264,0,0,.09,.04,.063,Dark)
		cyl(mold,s*.221,0,0,.014,.15,Steel)
	bearing=group(item,Vector3(0,.092,0))
	cyl(bearing,0,0,0,.072,.032,Steel);cyl(bearing,0,.018,0,.039,.005,Dark)
	var bin=group(stations[3],Vector3(-1.21,.025,.59))
	box(bin,0,.22,0,.38,.44,.47,Red)
	sign3(bin,0,.25,.24,"ЛОМ",.002)
	bin_fill=box(bin,0,.44,0,.32,.11,.41,Steel)
	for i in 3:
		var wrench=stations[8] if i==2 else stations[1]
		var x=.4+i*.19
		box(wrench,x,.884,.44,.036,.018,.21,Steel)
		cyl(wrench,x,.884,.34,.045,.02,Steel)
		cyl(wrench,x,.896,.34,.023,.004,Dark)
var phone
var new_parts=[]
var control
var tooling
var desk
func architecture():
	# Closed workshop, clerestory, conduits and storage racks.
	box(self,11,1.9,5.25,31,.15+3.7,.18,"a49c97").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-4.54,25.94]:box(self,x,1.9,2.1,.16,3.8,6.35,"6e7685")
	for i in 9:
		var x=i*3.
		box(self,x,1,5.12,3,2,.12,Ink)
		box(self,x,1.94,5.04,3,.07,.07,Red)
		box(self,x,3.55,2,.11,.21,6,Ink)
		for j in 3:
			box(self,x-.83+.83*j,2.71,5.12,.78,1.16,.09,"adc4d6").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		box(self,x,.008,3.7,2.85,.012,.05,Ivory)
		for z in [1.1,3.8]:box(self,x,3.4,z,1.6,.035,.15,"fff6df")
		if i<2 or i==8:continue
		for j in 4:
			cyl(stations[i],-.98,1.9+j*.085,-.58,.028,.7,Steel,1)
			cyl(stations[i],-1.19,1.27,-.55+j*.065,.024,1.3,Ink)
		var bezel=group(stations[i],Vector3(.88,1.12,.43));bezel.rotation.x=-.24
		box(bezel,0,0,0,.32,.4,.09,Dark)
		box(bezel,0,.067,.053,.27,.15,.016,Ink)
		sign3(bezel,0,.067,.063,"WW  /  0"+str(i+1),.001)
		for j in 3:cyl(bezel,-.085+j*.085,-.092,.069,.032,.05,[Red,Steel,Ivory][j],2)
	for y in [3.36,3.52]:cyl(self,12,y,-.47,.038,27,Red,1)
	for j in 2:
		var shelf=group(self,Vector3(5+11*j,0,4.96))
		for s in [-1,1]:box(shelf,s*1.35,1,0,.08,2,.43,Steel)
		for k in 3:
			box(shelf,0,.24+.63*k,0,2.7,.05,.43,Steel)
			for m in 4:
				box(shelf,-1+m*.65,.47+.63*k,0,.57,.4,.39,[Red,Ink,"867267"][(m+k)%3])
				box(shelf,-1+m*.65,.5+.63*k,-.20,.22,.07,.012,Ivory)
	tooling=group(stations[3],Vector3(.52,1.04,.24))
	box(tooling,0,0,0,.37,.24,.31,Red)
	for i in [3,4,5]:
		var kit=group(stations[i],Vector3(.68,1.58,-.32));new_parts.append(kit)
		box(kit,0,0,0,.42,.3,.22,Dark)
		box(kit,0,0,.12,.38,.25,.02,Red)
		sign3(kit,0,0,.137,["PRO","ТЕРМО","ДОЗА"][i-3],.00145)
	# Student desk for the opening, outside the playable room.
	desk=group(self,Vector3(-10,0,0))
	box(desk,0,.73,0,4,.09,2.8,"644842")
	box(desk,0,1.61,-1.16,4,2,.08,Ink)
	for j in 4:
		box(desk,-.52,.807+j*.067,-.12,.51,.063,.39,[Ivory,Ink,Red,Steel][j])
		box(desk,-.52,.807+j*.067,.08,.42,.032,.017,Ivory)
	cyl(desk,.57,.91,-.22,.114,.27,Ivory)
	cyl(desk,.57,1.048,-.22,.1,.005,"402830")
	for i in 2:
		box(desk,-.36+i*.42,.784,.47,.41,.012,.48,"ede6d7")
		for j in 13:box(desk,-.36+i*.42,.792,.29+j*.028,.32,.002,.0015,Steel)
	phone=group(desk,Vector3(.22,.815,.24));phone.rotation.y=-.22
	box(phone,0,0,0,.236,.028,.456,Dark);box(phone,0,.017,0,.217,.009,.428,"263c5c")
	var caller=sign3(phone,0,.023,-.08,"Павел",.001);caller.rotation.x=-PI/2
	cyl(phone,0,.024,.104,.038,.004,Red)
	var lamp=OmniLight3D.new();desk.add_child(lamp);lamp.position=Vector3(-.72,1.53,.39);lamp.light_color=Color("ffead9");lamp.omni_range=2.1;lamp.light_energy=.78
func finish_parts():
	for i in 8:
		var theta=i*PI/4
		cyl(bearing,.056*cos(theta),.018,.056*sin(theta),.009,.008,Dark)
		cyl(bearing,.056*cos(theta),.022,.056*sin(theta),.006,.005,Ivory)
	for x in [-1.16,0]:
		for i in 6:cyl(arm,x+.15*cos(i*PI/3),.18+.15*sin(i*PI/3),.123,.013,.024,Steel,2)
	for i in 8:box(arm,-1.03+.046*i,.31,.12,.021,.088,.012,Dark)
	for j in 3:
		var ring=TorusMesh.new();ring.inner_radius=.114+j*.023;ring.outer_radius=ring.inner_radius+.004
		var disc=mesh(spindle,Vector3(.101,0,0),ring,Dark);disc.rotation.z=PI/2
	for x in [-.48,.48]:
		cyl(stations[6],x,.89,0,.112,.07,Dark)
		cyl(stations[6],x,1.92,0,.074,.035,Steel)
	for j in 3:
		for k in 6:box(stations[5],-.8+j*.3,1.28+.022*k,-.186,.035 if k%2==0 else .019,.004,.006,Ink)
var badge
var back
var endwheel
var sun_patches=[]
func dress():
	back=group(avatar,Vector3(0,1.22,0))
	var tailor=preload("res://worker_anatomy.gd")
	mesh(vest,Vector3.ZERO,tailor.loft([[-.234,.163,.133,0],[-.206,.174,.14,0],[-.10,.161,.135,0],[.056,.193,.151,0],[.14,.20,.14,0],[.181,.175,.119,0],[.205,.108,.088,0]]),Red)
	for y in [-.13,-.083]:
		mesh(vest,Vector3.ZERO,tailor.loft([[y,.175,.144,0],[y+.021,.176,.146,0]]),Ivory)
	box(vest,0,-.01,.15,.008,.38,.01,Dark)
	badge=sign3(back,0,.04,-.156,"WW",.0011);badge.rotation.y=PI
func daylight(quality):
	dress()
	# Ribbed enamel station bays and continuous aisle inlay.
	for z in [1.32,3.54]:
		box(self,12,.011,z,27,.012,.072,Dark)
		box(self,12,.019,z,27,.006,.026,"eed6aa")
	for i in 9:
		var x=i*3.
		for j in 3:
			box(self,x-1+j,.003,2.4,.009,.006,5.6,"39363c")
		for z in [1.16,2.44,3.66]:box(self,x,.003,z,2.999,.006,.007,"3f3d42")
		for z in [1.5,3.34]:
			box(self,x,.013,z,.07,.008,.18,Ivory)
		for j in 5:box(self,x-1.25+j*.055,.015,1.54,.022,.006,.18,Ivory).rotation.y=-.35
		var mark=sign3(self,x,.019,1.52,"%02d"%(i+1),.005)
		mark.rotation.x=-PI/2;mark.modulate=Color("f7dfb4")
		for j in 3:
			box(self,x-.83+.83*j,2.75,5.034,.036,1.2,.055,Ink)
		box(self,x,2.79,5.034,2.6,.044,.055,Ink)
		for side_x in [-1,1]:
			box(self,x+side_x*1.41,1.85,4.99,.084,3.7,.095,Ink)
			box(self,x+side_x*.99,3.28,4.7,.088,1.21,.097,Ink).rotation.x=.94
		for z in [-.32,4.65]:
			box(self,x,3.68,z,3,.18,.18,Ink)
	# End wall. A large cast wheel is the silhouette of the family shop.
	endwheel=group(self,Vector3(25.71,1.87,2.49));endwheel.rotation.z=PI/2
	for r in [1.28,1.06,.38,.20]:
		var ring=TorusMesh.new();ring.inner_radius=r;ring.outer_radius=r+.086;ring.rings=80
		mesh(endwheel,Vector3.ZERO,ring,Steel if r<1.2 else Red)
	for i in 12:
		var armature=group(endwheel,Vector3.ZERO);armature.rotation.y=i*TAU/12
		box(armature,.74,0,0,.69,.07,.082,Ink)
		cyl(armature,1.18,.03,0,.045,.086,"fff6df")
	var nameplate=sign3(self,25.55,.29,2.49,"W H E E L    W O R K S",.004)
	nameplate.rotation.y=-PI/2
	if quality>0:
		var art=preload("res://art_material.gd")
		art.apply_to(mats["615d60"],"concrete",.42)
		art.apply_to(mats[Steel],"steel",1.24)
		art.apply_to(mats[Red],"cast",1.6)
		art.apply_to(mats[Ink],"cast",1.4)
		mats["615d60"].albedo_color=Color("7c746e")
		for x in [2,8,14,20,25]:
			var light=OmniLight3D.new();add_child(light);light.position=Vector3(x,2.8,3.98)
			light.omni_range=5.1;light.light_energy=.45;light.light_color=Color("ffe2b7");light.omni_attenuation=1.25
	# Soft bands of daylight broken by the mullions. A single shared material.
	var pool=StandardMaterial3D.new();pool.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pool.blend_mode=BaseMaterial3D.BLEND_MODE_ADD;pool.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	pool.albedo_color=Color(1.,.79,.52,.055)
	var lightmask=GradientTexture2D.new();lightmask.width=128;lightmask.height=128
	var ramp=Gradient.new();ramp.offsets=PackedFloat32Array([0.,.08,.88,1.]);ramp.colors=PackedColorArray([Color.TRANSPARENT,Color.WHITE,Color.WHITE,Color.TRANSPARENT])
	lightmask.gradient=ramp;pool.albedo_texture=lightmask
	for i in 9:
		var frame=group(self,Vector3(i*3.-.38,.026,2.36));frame.rotation.y=.29
		for j in [-1,0,1]:
			for k in [-1,1]:
				var window=PlaneMesh.new();window.size=Vector2(.74,1.36)
				var patch=mesh(frame,Vector3(j*.82,0,k*.73),window,Ivory);patch.material_override=pool
				patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var key_light
var left_sleeve
var right_sleeve
var fade
func sleeve(cam,grip_node,index):
	var node=left_sleeve if index==0 else right_sleeve
	var side=-1 if index==0 else 1
	var a=grip_node.global_position+grip_node.global_basis*Vector3(.028*side,-.046,.058)
	var b=cam.to_global(Vector3(grip_node.position.x+.24*side,-.64,-.21))
	var axis=b-a
	if axis.length()<.05:return
	node.visible=true;node.global_position=(a+b)*.5
	node.global_basis=Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(1,axis.length(),1))
func follow_light(cam,walking,screen,post):
	key_light.visible=not walking and screen!="phone"
	if not key_light.visible:return
	key_light.position=cam.position+Vector3(-.94,.5,-.51)
	key_light.light_energy=1.05 if post in [3,5] else .82
func contact(parent,x,y,z,w,h):
	var m=PlaneMesh.new();m.size=Vector2(w,h)
	var shadow=mesh(parent,Vector3(x,y,z),m,Ink)
	shadow.material_override=fade;shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func studio(quality):
	var material=preload("res://art_material.gd")
	if quality:
		material.apply_to(mats["44516a"],"steel",.74)
		material.apply_to(mats["644842"],"wood",.98)
	mats["adc4d6"].emission_enabled=true;mats["adc4d6"].emission=Color("91a6ba");mats["adc4d6"].emission_energy_multiplier=.58
	mats["fff6df"].emission_energy_multiplier=.8
	mats[Steel].metallic=.42;mats[Steel].roughness=.34
	mats["c2bcb3"].albedo_color=Color("98989e")
	key_light=OmniLight3D.new();add_child(key_light)
	key_light.omni_range=3.9;key_light.light_color=Color("ffe5cc")
	key_light.shadow_enabled=quality==2
	left_sleeve=cyl(self,0,0,0,.057,1,Ink);right_sleeve=cyl(self,0,0,0,.057,1,Ink)
	var gradient=GradientTexture2D.new();gradient.fill=GradientTexture2D.FILL_RADIAL
	gradient.fill_from=Vector2(.5,.5);gradient.fill_to=Vector2(1.,.5)
	var mask=Gradient.new();mask.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)]);gradient.gradient=mask
	fade=StandardMaterial3D.new();fade.albedo_texture=gradient;fade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	fade.albedo_color=Color(0,0,0,.76);fade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for p in stations:contact(p,0,.018,0,3.4,2.3)
	for j in 3:contact(stations[5],-.77+j*.3,.862,-.32,.52,.48)
	contact(stations[5],.15,.864,.12,1.15,1.04)
	contact(desk,.57,.782,-.22,.54,.49)
	contact(desk,.22,.79,.24,.49,.79)
	contact(avatar,0,.031,0,.85,.66)
	contact(worker,0,.031,0,.82,.6)
	for i in 3:
		var x=-.77+i*.3
		for h in [.89,1.427,1.483]:cyl(stations[5],x,h,-.32,.135 if h<1.46 else .084,.015,Steel)
		sign3(stations[5],x,1.001,-.184,["BASE","CURE","TINT"][i],.00093)
	for h in [-.124,.07,.128]:cyl(nozzle,0,h,0,.121,.016,Dark)
	cyl(nozzle,0,.118,0,.108,.023,Red)
	cyl(nozzle,0,.14,0,.036,.035,Steel)
	for j in 4:
		cyl(nozzle,0,-.15-.012*j,0,.044,.005,Steel)
	cyl(nozzle,0,-.017,0,.121,.099,Ink)
	sign3(nozzle,0,-.016,.123,"WW  /  06",.00081)
	for i in 6:
		var ang=i*TAU/6
		cyl(item,.108*cos(ang),.075,.108*sin(ang),.012,.008,Dark)
		cyl(item,.108*cos(ang),.08,.108*sin(ang),.007,.003,Steel)
	for r in [.275,.32]:
		var circ=TorusMesh.new();circ.inner_radius=r;circ.outer_radius=r+.006
		mesh(stations[5],Vector3(.15,1.001,.12),circ,Dark)
	for j in 8:
		cyl(stations[5],.15+.292*cos(j*PI/4),1.003,.12+.292*sin(j*PI/4),.011,.008,Ink)
	for x in [-.84,-.63]:
		cyl(stations[3],x,1.18,.34,.075,.069,Dark,2)
		cyl(stations[3],x,1.18,.383,.059,.03,Steel,2)
		box(stations[3],x,1.206,.401,.009,.052,.009,Dark)
	box(stations[3],-.71,1.322,.326,.385,.088,.021,Ink)
	sign3(stations[3],-.71,1.322,.339,"16К20    /    01",.0012)
	for j in 9:box(stations[3],-.89+j*.043,.985,.32,.022,.1,.011,Dark)
	for j in 14:cyl(stations[3],.29+j*.037,.96,.29,.052,.013,Dark,1)
var toolslide
func precision():
	# Tailstock, slide, depth scale and handwheel.
	var lathe=stations[3]
	box(lathe,.14,.884,0,1.53,.042,.76,Dark)
	for z in [-.27,.27]:
		box(lathe,.856,.963,z,.12,.19,.12,Ink)
		box(lathe,-.385,.957,z,.125,.18,.12,Ink)
	box(lathe,.764,1.036,-.02,.244,.08,.38,Steel)
	box(lathe,.764,1.144,-.02,.18,.213,.21,Red)
	cyl(lathe,.759,1.21,-.02,.104,.265,Red,1)
	cyl(lathe,.546,1.21,-.02,.06,.22,Steel,1)
	cyl(lathe,.458,1.21,-.02,.07,.041,Dark,1)
	var wheel=TorusMesh.new();wheel.inner_radius=.097;wheel.outer_radius=.119
	mesh(lathe,Vector3(.951,1.21,-.02),wheel,Steel).rotation.z=PI/2
	for a in 3:
		var frame=group(lathe,Vector3(.951,1.21,-.02));frame.rotation.x=a*TAU/3
		box(frame,0,.053,0,.019,.106,.017,Steel)
	cyl(lathe,.986,1.31,-.02,.016,.105,Ink,1)
	box(lathe,.075,.919,.4,1.09,.075,.034,Steel)
	for i in 41:box(lathe,-.407+i*.024,.934,.419,.003,.038 if i%5==0 else .019,.003,Dark)
	toolslide=group(lathe,Vector3(.42,1.16,.19))
	box(toolslide,0,.043,0,.227,.048,.19,Steel)
	box(toolslide,0,.081,0,.198,.033,.178,Dark)
	box(toolslide,-.235,.035,-.028,.33,.041,.067,Dark)
	box(toolslide,-.404,.034,-.03,.026,.046,.069,"d7b68a")
	for x in [-.072,.072]:
		for z in [-.051,.051]:cyl(toolslide,x,.113,z,.021,.036,Steel)
	cyl(toolslide,0,.123,0,.042,.067,Steel)
	cyl(toolslide,.091,.149,0,.013,.21,Dark,1)
	cyl(toolslide,.192,.15,0,.023,.079,Red,1)
	# Work lights cast across the carriage and the pouring mould.
	for p in [lathe,stations[5]]:
		cyl(p,.6,1.338,-.45,.026,.955,Ink)
		cyl(p,.6,1.822,-.45,.058,.081,Steel,2)
		cyl(p,.327,1.822,-.45,.024,.57,Dark,1)
		cyl(p,.056,1.805,-.45,.073,.098,Red)
		cyl(p,.056,1.741,-.45,.145,.05,Ink)
		cyl(p,.056,1.712,-.45,.122,.01,"fff6df")
	# Ceramic mug, steel pencil, annotated sketch on the study desk.
	var loop=TorusMesh.new();loop.inner_radius=.062;loop.outer_radius=.082
	mesh(desk,Vector3(.688,.921,-.22),loop,Ivory).rotation.x=PI/2
	var lip=TorusMesh.new();lip.inner_radius=.103;lip.outer_radius=.116
	mesh(desk,Vector3(.57,1.045,-.22),lip,Ivory)
	var pen=group(desk,Vector3(-.25,.809,.41));pen.rotation.y=.35
	cyl(pen,0,0,0,.011,.34,Ink,2);cyl(pen,0,0,.138,.012,.023,Steel,2)
	cyl(pen,0,0,.176,.005,.041,Steel,2);box(pen,0,.011,-.103,.006,.007,.123,Steel)
	for r in [.033,.062,.105,.11]:
		var line=TorusMesh.new();line.inner_radius=r;line.outer_radius=r+.0018
		mesh(desk,Vector3(-.012,.794,.437),line,Ink)
	for a in 6:
		cyl(desk,-.012+.087*cos(a*PI/3),.794,.437+.087*sin(a*PI/3),.007,.002,Ink)
	var text=sign3(desk,.001,.795,.599,"WW    /    125   —   01",.00044);text.modulate=Color(Ink);text.rotation.x=-PI/2
	box(phone,0,.024,-.191,.062,.006,.011,Dark)
	cyl(phone,.054,.024,-.191,.007,.006,Dark)
	var caption=sign3(phone,0,.025,-.031,"МАСТЕРСКАЯ",.00023);caption.rotation.x=-PI/2
	box(phone,0,.024,.19,.074,.002,.003,Ivory)
	for x in [-.117,.117]:box(phone,x,.001,-.07,.008,.01,.063,Steel)
	var call=sign3(phone,0,.028,.102,"•••",.00055);call.rotation.x=-PI/2
	for i in 4:
		sign3(desk,-.52,.807+i*.067,.098,["МАТЕРИАЛЫ","СОПРОМАТ","ДЕТАЛИ МАШИН","МЕХАНИКА"][i],.00056).modulate=Color(Ink)
