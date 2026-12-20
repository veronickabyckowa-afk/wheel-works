extends Node3D
const Rig=preload("res://worker_rig.gd")
const Ink="1c2b40"
const Steel="9aa9b7"
const Red="98354b"
const Ivory="e5daca"
const Dark="101926"
var mats={}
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
	var b=BoxMesh.new();b.size=Vector3(w,h,l);return mesh(p,Vector3(x,y,z),b,c)
func cyl(p,x,y,z,r,h,c,axis=0):
	var b=CylinderMesh.new();b.height=h;b.top_radius=r;b.bottom_radius=r;b.radial_segments=40;b.rings=1
	var n=mesh(p,Vector3(x,y,z),b,c)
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
	box(self,12,3.8,1,36,.1,8,Ink)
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
		box(p,0,.8,0,2.2,.12,1.1,Steel)
		box(p,0,.71,0,2.17,.06,1.04,Dark)
		for x in [-.76,.76]:
			box(p,x,.35,0,.59,.7,.92,Ink)
			for j in 3:
				box(p,x,.18+j*.2,.47,.54,.18,.04,"344861")
				box(p,x,.22+j*.2,.5,.21,.023,.04,Steel)
		for x in [-.97,.97]:cyl(p,x,.866,.45,.019,.012,Dark)
	for j in 3:
		var p=group(stations[0],Vector3((j-1)*.7,0,0))
		box(p,0,1,-.28,.68,2,.48,Dark)
		var door=group(p,Vector3(-.34,0,.01));doors.append(door)
		box(door,.34,1,0,.66,1.98,.04,Ink if j!=1 else Red)
		var l=sign3(door,.34,1.48,.027,["Павел","Анна","Сергей"][j],.003)
		if j==1:plate=l
		box(door,.57,1,.05,.034,.22,.07,Steel)
		for k in 4:box(door,.34,1.8-k*.047,.018,.36,.017,.024,Dark)
		box(p,0,1.24,.0,.61,.04,.37,Steel)
		cyl(p,0,1.34,.0,.14,.15,Ivory)
		box(p,0,.83,.0,.38,.55,.09,Red)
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
	nozzle=group(pour,Vector3(.15,1.63,.12))
	cyl(nozzle,0,0,0,.164,.25,Ivory);cyl(nozzle,0,-.165,0,.042,.08,Dark)
	box(nozzle,.21,.03,0,.2,.05,.055,Ink)
	stream=cyl(nozzle,0,-.39,0,.018,.4,Red);stream.material_override=chroma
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
	for x in [-.112,.112]:
		box(vest,x,0,.115,.196,.48,.052,Red)
		for y in [-.105,-.035]:box(vest,x,y,.144,.196,.028,.01,Ivory)
	hand=group(cam,Vector3(-.13,-.31,-.74))
	for s in [-1,1]:
		cyl(hand,.23*s,-.105,.24,.064,.49,Ink,2)
		cyl(hand,.175*s,-.058,0,.071,.15,"9c7260",2)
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
