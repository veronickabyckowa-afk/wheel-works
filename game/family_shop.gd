extends Node3D
const Rig=preload("res://worker_rig.gd")
const Ink="303337"
const Steel="9aa9b7"
const Red="793346"
const Ivory="e5daca"
const Dark="1a1b20"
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
	brick_wall()
	box(self,12,4.87,2,36,.12,8,"554c47").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in posts.size():
		var p=group(self,Vector3(i*3,0,0));stations.append(p)
		var enamel=["706054","796251","524d50","40637a","675667","6f8591","514765","46464a","80654f"][i]
		var trim=["9b8374","b1946c","877e73","7e99a5","91818b","afbbb9","83798c","706969","bead8e"][i]
		box(p,-1.47,2.4,-.66,.14,4.8,.22,Ink)
		box(p,0,2.43,-.69,2.27,.34,.06,Dark)
		box(p,-.939,2.43,-.65,.37,.335,.027,enamel)
		sign3(p,-.94,2.43,-.63,"%02d"%(i+1),.0032)
		sign3(p,.18,2.43,-.65,posts[i].to_upper(),.00264)
		box(p,0,.4,-.76,2.86,.8,.08,enamel)
		box(p,0,.006,1.1,2.16,.009,.038,Ivory)
		if i==0:continue
		solid(floorbody,p.position+Vector3(0,.43,0),Vector3(2.2,.86,1.1))
		box(p,0,.8,0,2.2,.12,1.1,("44516a" if i in [3,6,7] else ("987558" if i in [1,8] else "899394")))
		box(p,0,.71,0,2.17,.06,1.04,Dark)
		for x in [-.76,.76]:
			if i in [1,6,8] and x>0:
				for z in [-.42,.42]:box(p,x,.35,z,.085,.7,.085,Ink)
				box(p,x,.17,0,.083,.086,.89,Steel)
				continue
			box(p,x,.35,0,.59,.7,.92,enamel)
			if i in [4,5,7]:
				box(p,x,.353,.47,.54,.64,.04,trim)
				for k in 6:box(p,x,.18+k*.025,.496,.32,.01,.01,Dark)
				box(p,x+.18,.53,.51,.025,.115,.045,Steel)
				continue
			for j in 3:
				box(p,x,.18+j*.2,.47,.54,.18,.04,trim)
				box(p,x,.22+j*.2,.5,.21,.023,.04,Steel)
		for x in [-.97,.97]:cyl(p,x,.866,.45,.019,.012,Dark)
	for j in 3:
		var p=group(stations[0],Vector3((j-1)*.7,0,0))
		box(p,0,1,-.44,.68,2,.1,Dark)
		for edge in [-.33,.33]:box(p,edge,1,-.19,.016,2,.42,Ink)
		var door=group(p,Vector3(-.34,0,.01));doors.append(door)
		box(door,.34,1,0,.66,1.98,.04,["736856","87465a","54697a"][j])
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
	box(lathe,-.7,1.14,0,.51,.56,.63,"40637a")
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
	box(oven,0,1.34,-.24,1.52,1.02,.51,"93858a")
	box(oven,0,1.32,.024,1.27,.74,.04,Dark)
	for side in [-1,1]:box(oven,.59*side,1.32,.08,.026,.62,.06,"ff8092")
	box(oven,0,1,.19,1.31,.048,.67,Steel)
	face=sign3(oven,0,1.766,.022,"105 °C",.0026)
	var pour=stations[5]
	for i in 3:
		var x=-.77+i*.3
		cyl(pour,x,1.16,-.32,.13,.6,["e9e2cd","576f84","823552"][i])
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
	box(press,0,1.82,0,1.15,.18,.42,"635872")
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
	box(self,11,.59,5.25,31,1.18,.18,"938679").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-4.54,25.94]:box(self,x,2.4,2.1,.16,4.8,6.35,"6e7685")
	for i in 9:
		var x=i*3.
		box(self,x,.6,5.12,3,1.2,.12,"807269")
		box(self,x,1.2,5.04,3,.08,.23,"b8a489")
		box(self,x,.008,3.7,2.35,.012,.034,Ivory)
		if i<2 or i==8:continue
		for j in 4:
			cyl(stations[i],-.98,1.9+j*.085,-.58,.028,.7,Steel,1)
			cyl(stations[i],-1.19,1.27,-.55+j*.065,.024,1.3,Ink)
		var bezel=group(stations[i],Vector3(.88,1.12,.43));bezel.rotation.x=-.24
		box(bezel,0,0,0,.32,.4,.09,Dark)
		box(bezel,0,.067,.053,.27,.15,.016,Ink)
		sign3(bezel,0,.067,.063,"WW  /  0"+str(i+1),.001)
		for j in 3:cyl(bezel,-.085+j*.085,-.092,.069,.032,.05,[Red,Steel,Ivory][j],2)
	for y in [3.83,4.02]:cyl(self,12,y,-.47,.046,27,"947253",1)
	for j in 2:
		var shelf=group(self,Vector3(5+11*j,0,4.96))
		for s in [-1,1]:box(shelf,s*1.35,1,0,.08,2,.43,Steel)
		for k in 3:
			box(shelf,0,.24+.63*k,0,2.7,.05,.43,Steel)
			for m in 4:
				box(shelf,-1+m*.65,.47+.63*k,0,.57,.4,.39,["a98762","726157","b99f7b","84634c","736e67"][(m+2*k+j)%5])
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
		box(self,12,.011,z,27,.012,.045,"504640")
		box(self,12,.019,z,27,.006,.024,"ddc9a2")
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
		bay(i,quality)
	yard()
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
		for x in [1.5,7.5,13.5,19.5,25.]:
			var light=OmniLight3D.new();add_child(light);light.position=Vector3(x,2.89,1.66)
			light.omni_range=5.1;light.light_energy=.64;light.light_color=Color("ffdbad");light.omni_attenuation=1.25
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
	if quality:material.apply_to(mats["987558"],"wood",1.3)
	mats["fff6df"].emission_energy_multiplier=.8
	mats[Steel].metallic=.42;mats[Steel].roughness=.34
	mats["44516a"].albedo_color=Color("676769")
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
	box(lathe,.764,1.144,-.02,.18,.213,.21,"40637a")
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

# Kiln-fired masonry in world units. The same stagger is used for relief and mortar.
func brick_wall():
	var wall=box(self,12,2.4,-.92,36,4.8,.15,"98665b")
	var surface=ShaderMaterial.new()
	surface.shader=Shader.new()
	surface.shader.code="""
shader_type spatial;
varying vec2 coord;
void vertex(){coord=(MODEL_MATRIX*vec4(VERTEX,1.)).xy;}
float rand2(vec2 a){return fract(sin(dot(mod(a,vec2(98.)),vec2(41.63,79.8)))*4375.3);}
void fragment(){
 vec2 uv=coord*vec2(3.35,9.5);
 uv.x+=.5*mod(floor(uv.y),2.);
 float tooth=rand2(floor(coord*160.));
 vec2 d=(.5-abs(fract(uv)-.5))*vec2(2.84,1.);
 float edge=min(d.x,d.y)+.018*tooth;
 float a=max(.014,fwidth(edge));
 float joint=smoothstep(.04-a,.04+a,edge);
 float k=rand2(floor(uv));
 vec3 clay=mix(vec3(.135,.065,.057),vec3(.46,.22,.145),k);
 ALBEDO=mix(vec3(.36,.302,.255),clay,joint)*(.83+.19*tooth);
 ROUGHNESS=.92;
 NORMAL_MAP=vec3(.5+clamp(vec2(dFdx(joint),dFdy(joint)),-.26,.26),1.);
}
"""
	wall.material_override=surface

# Batch static fittings by material within a bay. Movable tools stay separate.
var batches={}
func part(x,y,z,w,h,d,c,angle=0.):
	if not batches.has(c):batches[c]=[]
	batches[c].append(Transform3D(Basis(Vector3.RIGHT,angle)*Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z)))
func bake(p):
	for c in batches:
		var inst=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new();mm.instance_count=batches[c].size()
		for i in mm.instance_count:mm.set_instance_transform(i,batches[c][i])
		inst.multimesh=mm;p.add_child(inst)
		if not mats.has(c):
			var m=StandardMaterial3D.new();m.albedo_color=Color(c);mats[c]=m
		inst.material_override=mats[c]
	batches.clear()
func yard():
	# Sky and distant roof silhouettes beyond the glazing.
	part(12,-.1,11,65,.2,12,"9d958b")
	for j in 17:
		var tall=4.2+1.25*sin(j*2.35)
		part(-13+j*3.4,tall*.5,17.1,3.54,tall,1.8,"939aa2")
		part(-13+j*3.4,tall,17.1,3.62,.08,1.83,"787e87")
	for j in 3:
		part(12,.62+j*.121,7.3,51,.091,.115,"5b5e66")
	for i in 16:
		var x=i*3.-10.
		var h=2.3+1.12*sin(i*1.77)
		part(x,h*.5,12,3,h,1.3,"77818c")
		part(x,h,12,3.04,.11,1.42,"525b64")
		if i%3==0:
			part(x,h+.44,12,1.,.88,.97,"626c77")
			cyl(self,x,h+1.27,12,.122,1.92,"69717d")
		for j in 4:part(x-1.+.65*j,h-.55,11.31,.45,.54,.093,"adb6be")
	bake(self)
	for x in [-3.,27.]:
		box(self,x,2.9,5.17,3.02,3.42,.15,Ink)
	for z in [1.32,3.43]:
		box(self,12,4.01,z,28,.15,.13,Ink)
		box(self,12,3.92,z,28,.036,.23,"766450")
	for x in [5.1,18.86]:
		var hook=group(self,Vector3(x,3.81,2.18))
		box(hook,0,0,.2,.24,.21,2.35,"9f7d50")
		cyl(hook,0,-.17,0,.135,.58,Dark,2)
		for z in [-.12,.12]:cyl(hook,0,-.52,z,.012,.63,Ink)
		cyl(hook,0,-.85,0,.133,.13,"ba9a66",1)
		var arc=TorusMesh.new();arc.inner_radius=.068;arc.outer_radius=.101
		mesh(hook,Vector3(0,-1.035,0),arc,Dark).rotation.z=PI/2
func bay(i,q):
	var p=stations[i]
	var brass="b6996e"
	var bone="d9c9ae"
	var iron="444143"
	# Riveted lattice truss, flanged stanchions and steel framed windows.
	for h in [4.13,4.68]:part(-1.45,h,2.17,.109,.106,6.12,Ink)
	for n in 10:part(-1.45,4.405,-.53+n*.6,.063,.805,.067,iron,.83 if n%2 else -.83)
	part(-1.44,2.36,4.98,.14,4.74,.184,Ink)
	for z in [4.87,5.08]:part(-1.44,2.35,z,.216,4.7,.045,iron)
	part(-1.44,3.59,4.45,.12,1.41,.11,Ink,-.79)
	for j in 4:part(-1.47+.75*j,2.96,5.114,.044,3.52,.092,Ink)
	for h in [1.33,2.39,3.51,4.62]:part(0,h,5.11,3,.051,.097,Ink)
	part(0,4.71,5.11,3,.16,.11,Ink)
	if i%2==0:
		for z in [.74,3.99]:
			cyl(p,.43,4.01,z,.015,1.63,Ink)
			cyl(p,.43,3.27,z,.104,.21,iron)
			var cone=CylinderMesh.new();cone.top_radius=.108;cone.bottom_radius=.33;cone.height=.196
			mesh(p,Vector3(.43,3.095,z),cone,Ink)
			cyl(p,.43,2.989,z,.337,.025,brass)
			cyl(p,.43,2.97,z,.302,.017,"fff6df")
	if i in [1,4,7]:
		var tag=group(p,Vector3(-.84,3.16,1.32));tag.rotation.y=-PI/2
		for a in [-.5,.5]:cyl(tag,a,.5,0,.012,.84,Ink)
		box(tag,0,0,0,1.72,.432,.057,Dark)
		box(tag,0,-.202,0,1.73,.024,.062,brass)
		sign3(tag,0,.006,.035,{1:"01   МЕТАЛЛ",4:"02   ЗАЛИВКА",7:"03   СБОРКА"}[i],.0037)
	# Fittings on the opposite wall stop short of the walking lane.
	if i in [3,7]:
		for y in [.24,.92]:part(0,y,4.84,2.16,.075,.19,"756458")
		for j in 22:part(-1+j*.095,.57,4.82,.064,.66,.165,"b1a99b")
		for x in [-1.12,1.12]:cyl(p,x,.47,4.83,.031,.89,Steel)
	if i in [2,3,6,7]:
		# Shadow board with a graduated set of spanners.
		part(.05,1.55,-.67,1.98,1.16,.137,"735947" if i<4 else "545862")
		for h in [1.02,1.97]:part(.05,h,-.573,2,.045,.055,brass)
		for j in 7:
			var x=-.74+j*.159
			var h=.46-.036*j
			part(x,1.851-h*.5,-.553,.029,h,.045,Steel)
			for y in [1.85,1.85-h]:
				cyl(p,x,y,-.55,.055-j*.002,.047,Steel,2)
				cyl(p,x,y,-.522,.028-j*.001,.013,Dark,2)
		for j in 4:
			part(.48+j*.123,1.54,-.54,.014,.426,.014,Steel)
			part(.48+j*.123,1.41,-.54,.059,.19,.055,Dark)
		part(.66,1.563,-.498,.57,.047,.05,brass)
	if i in [4,5]:
		for j in 11:part(-1.24+j*.248,1.49,-.674,.241,1.42,.083,"a4a8a6")
		for j in 5:part(0,.92+j*.26,-.629,2.7,.008,.01,"605d63")
		for x in [-1.16,1.17]:
			cyl(p,x,1.56,-.49,.045,1.33,Steel)
			for y in [1.12,1.91]:cyl(p,x,y,-.49,.068,.084,iron)
	if i==5:
		for j in 3:
			var x=-.77+j*.3
			cyl(p,x,1.726,-.32,.014,.419,Dark)
			cyl(p,x,1.92,-.32,.037,.075,brass)
		cyl(p,-.31,1.99,-.32,.044,1.18,Steel,1)
		for j in 16:part(.15,.866,-.18+j*.044,.97,.009,.014,iron)
	if i==4:
		for j in 11:part(0,1.082+j*.049,.048,1.1,.017,.024,"955055")
		for x in [-.727,.727]:
			for j in 8:part(x,1.15+j*.061,.024,.043,.027,.02,Dark)
	if i in [1,8]:
		# Cork board, pinned job sheets and a wall clock.
		part(.42,1.776,-.663,1.61,.801,.08,"82634c")
		for j in 4:
			var x=-.135+j*.363
			part(x,1.795,-.608,.311,.464,.018,bone if j%2 else "ede7dd")
			for k in 6:part(x,1.908-k*.04,-.595,.189 if k%3 else .238,.012,.012,iron)
			part(x,2.,-.581,.033,.03,.021,Red)
		cyl(p,-.863,1.838,-.63,.304,.13,Ink,2)
		cyl(p,-.863,1.838,-.556,.271,.026,bone,2)
		for j in 12:
			var handmark=group(p,Vector3(-.863,1.838,-.535));handmark.rotation.z=j*PI/6
			box(handmark,0,.225,0,.016,.047,.01,Ink)
			if j==4:box(handmark,0,.075,0,.021,.167,.016,Dark)
		var pointer=group(p,Vector3(-.863,1.838,-.515));minute_hands.append(pointer)
		box(pointer,0,.091,0,.012,.192,.013,Red)
	if i==8:
		for j in 3:
			for k in 2+j:
				cyl(p,.094+j*.29,.908+k*.092,-.302,.137,.089,Red if j==0 else Ink)
				cyl(p,.094+j*.29,.956+k*.092,-.302,.071,.009,Steel)
	if i==1:
		for x in [-.61,.62]:
			part(x,.901,-.062,.07,.07,.81,iron)
			for z in [-.49,.271]:part(x,1.074,z,.06,.42,.056,brass)
	if q>0:
		for j in 5:
			part(-1.45,.09+j*.043,4.846,.244,.017,.014,Steel)
		for y in [2.78,2.94,3.1]:part(0,y,-.71,3,.052,.061,iron)
		for x in [-1.13,.77]:part(x,2.943,-.673,.047,.46,.046,Steel)
	bake(p)

var keepsakes=[]
var sample_paint=[]
var cat
var tail
var minute_hands=[]
func history():
	# Pavel kept the first wheel of each series on the oak ledge by the door.
	var p=stations[0]
	box(p,0,2.104,-.22,2.23,.055,.47,"987558")
	for j in 3:
		var wheel=group(p,Vector3((j-1)*.59,2.252,-.117))
		keepsakes.append(wheel)
		var rubber=cyl(wheel,0,0,0,.122,.098,[Red,"405880","363740"][j],2)
		rubber.material_override=rubber.material_override.duplicate()
		sample_paint.append(rubber.material_override)
		cyl(wheel,0,0,.053,.085,.014,Steel,2)
		cyl(wheel,0,0,.063,.043,.012,Dark,2)
		cyl(wheel,0,0,.071,.024,.012,Steel,2)
	for j in 3:
		var door=doors[j]
		box(door,.34,1.48,.021,.52,.139,.009,Dark)
		for y in [.18,1.65]:box(door,.039,y,.033,.036,.16,.037,Steel)
		cyl(door,.57,.829,.038,.033,.039,Dark,2)
		box(door,.34,.22,.036,.181,.076,.017,"d4caba")
		sign3(door,.34,.22,.047,"№  0"+str(j+1),.00103).modulate=Color(Ink)
	# Grey tuxedo cat curled on a folded jacket on the window bench.
	var seat=group(self,Vector3(1.47,0,4.83))
	box(seat,0,.733,0,1.72,.079,.53,"987558")
	for x in [-.71,.71]:
		for z in [-.18,.18]:box(seat,x,.349,z,.049,.696,.05,Ink)
	oval(seat,Vector3(0,.82,0),Vector3(.51,.076,.247),"66364a")
	cat=group(seat,Vector3(0,.88,0))
	oval(cat,Vector3(.03,.092,0),Vector3(.332,.176,.208),"403c41")
	oval(cat,Vector3(-.14,.051,-.13),Vector3(.114,.077,.089),Ivory)
	var head=group(cat,Vector3(-.224,.164,-.094));head.rotation.z=.19
	oval(head,Vector3.ZERO,Vector3(.137,.122,.116),"48444a")
	for s in [-1,1]:
		var ear=CylinderMesh.new();ear.top_radius=.006;ear.bottom_radius=.058;ear.height=.13;ear.radial_segments=5
		mesh(head,Vector3(s*.088,.117,0),ear,"403c41").rotation.z=-s*.22
		oval(head,Vector3(s*.029,-.045,-.104),Vector3(.043,.031,.023),Ivory)
		oval(head,Vector3(s*.056,.001,-.105),Vector3(.026,.006,.008),"16131b")
		oval(cat,Vector3(s*.076,.024,-.174),Vector3(.067,.041,.045),Ivory)
	oval(head,Vector3(0,-.031,-.132),Vector3(.015,.01,.009),"ba8488")
	tail=group(cat,Vector3(.311,.109,-.066))
	for j in 19:oval(tail,Vector3(.043*sin(j*.235),-.014*j,-.0135*j),Vector3(.048,.05,.048),Ivory if j>15 else "403c41")
	for s in [-1,1]:
		for i in 3:
			var whisker=cyl(head,s*.107,-.048+i*.011,-.128,.0011,.138,"c4bbac",1)
			whisker.rotation.z+=s*.13*(i-1)
		var pin=box(seat,.347*s,.837,-.147,.052,.016,.03,"b69c81")
		pin.rotation.x=.64
	for c in ["403c41","48444a","66364a"]:
		mats[c].roughness=.97;mats[c].metallic_specular=.14
	box(seat,.606,.806,.02,.22,.07,.29,"80614d")
	box(seat,.606,.806,-.002,.218,.048,.252,Ivory)
	cyl(seat,.606,.952,.02,.093,.216,"637587")
	cyl(seat,.606,1.064,.02,.083,.01,"342835")
	var handle=TorusMesh.new();handle.inner_radius=.045;handle.outer_radius=.063
	mesh(seat,Vector3(.7,.961,.02),handle,"637587").rotation.x=PI/2
	contact(seat,0,.778,0,1.3,.51)
	contact(self,1.47,.023,4.76,2.1,1.)
	# Worn brass key with fibre tag beside the notebook.
	var key=group(desk,Vector3(-.182,.789,.173));key.rotation.y=-.63
	var hole=TorusMesh.new();hole.inner_radius=.025;hole.outer_radius=.034
	mesh(key,Vector3.ZERO,hole,"b99862")
	box(key,.082,0,0,.112,.01,.015,"b99862")
	for x in [.109,.131]:box(key,x,0,.012,.014,.01,.024,"b99862")
	box(key,-.094,0,0,.119,.012,.063,Red)
	sign3(key,-.094,.008,0,"ЦЕХ",.00048).rotation.x=-PI/2
func oval(p,pos,r,c):
	var ball=SphereMesh.new();ball.radial_segments=16;ball.rings=8
	var m=mesh(p,pos,ball,c);m.scale=r*2
func breathe(seconds):
	cat.scale.y=1.+.037*sin(seconds*2.7)
	tail.rotation.z=.25*sin(seconds*2.)*pow(.5+.5*cos(seconds*.92),4.)
	for h in minute_hands:h.rotation.z=-fmod(seconds/60.,1.)*TAU
