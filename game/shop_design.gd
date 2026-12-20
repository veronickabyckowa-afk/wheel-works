extends Node3D
## Static additions in workshop coordinates. One draw surface per solid finish.
var batches:={}
var finishes:={}
var unit:=BoxMesh.new()
var round_bar:=CylinderMesh.new()
var windows:StandardMaterial3D
var powered:=true
var last_sky:=-1.
var boards:=0
var prop_groups:Array[String]=[]

func finish(id:String,hex:String,metal:=.12,rough:=.61)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.metallic=metal
	m.roughness=rough
	finishes[id]=m
	return m

func piece(p:Vector3,size:Vector3,id:String,angle:=0.,tube:=false,upright:=false)->void:
	if not batches.has(id):
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(finishes[id])
		batches[id]=tool
	var basis:=Basis(Vector3.UP,angle)
	var mesh:Mesh=unit
	if tube:
		mesh=round_bar
		if not upright:basis=basis*Basis(Vector3.RIGHT,PI*.5)
	var xf:=Transform3D(basis*Basis.from_scale(size),p)
	batches[id].append_from(mesh,0,xf)

func lettering(p:Vector3,angle:float,value:String,height:float,dark:=false)->void:
	var l:=Label3D.new()
	l.text=value
	l.font_size=96
	l.pixel_size=height/96.
	l.outline_size=0
	l.double_sided=false
	l.modulate=Color("202e40") if dark else Color("fff3db")
	l.rotation.y=angle
	l.position=p
	l.visibility_range_end=38.
	l.visibility_range_end_margin=2.
	add_child(l)

func board(p:Vector3,angle:float,number:String,title:String,suspended:=true)->void:
	boards+=1
	var local:=Basis(Vector3.UP,angle)
	piece(p,Vector3(3.12,.69,.08),"ink",angle)
	if suspended:
		var ceiling:=5.32 if p.x>13. else 6.56
		var h:=ceiling-p.y-.33
		for side in [-1,1]:
			piece(p+local*Vector3(1.23*side,.33+h*.5,0),Vector3(.023,h,.023),"steel",angle)
	for face in ([0.,PI] if suspended else [0.]):
		var a:float=angle+face
		var b:=Basis(Vector3.UP,a)
		piece(p+b*Vector3(-1.19,0,.048),Vector3(.72,.685,.018),"wine",a)
		piece(p+b*Vector3(.35,-.24,.046),Vector3(2.15,.019,.016),"gold",a)
		lettering(p+b*Vector3(-1.19,.01,.063),a,number,.43)
		lettering(p+b*Vector3(.35,.036,.059),a,title,minf(.249,3.05/title.length()))

func setup(hall:Node3D)->void:
	unit.size=Vector3.ONE
	round_bar.height=1.;round_bar.top_radius=.5;round_bar.bottom_radius=.5;round_bar.radial_segments=16
	finish("ink","19283a")
	finish("wine","652b40")
	finish("gold","bca884",.48,.46)
	finish("enamel","e2d8c6")
	finish("steel","778594",.67,.41)
	finish("shadow","4d4a49")
	finish("slate","34485e")
	windows=finish("sky","b5ccde",0.,.26)
	windows.emission_enabled=true
	var light:=finish("strip","fff4da",0.,.32)
	light.emission_enabled=true;light.emission=Color("ffefd8");light.emission_energy_multiplier=1.28
	for n in hall.get_children():
		if not n is MeshInstance3D:continue
		var label:=str(n.name)
		if label.begins_with("Aisle") or label.begins_with("High window mullion"):n.hide()
		if absf(n.position.z+18.)<.08 and n.position.x< -4. and n.position.y>3.:
			if label.begins_with("Wayfinding") or label.begins_with("Type ТОКАРНЫЙ") or label.begins_with("Link."):n.hide()
		if label.begins_with("Wooden crate") and n.visible:
			var bounds:AABB=n.transform*n.get_aabb()
			var c:=bounds.get_center()
			var front:=Vector3(c.x,c.y,bounds.end.z+.006)
			piece(front,Vector3(.34,.18,.009),"enamel")
			piece(front+Vector3(-.14,0,.007),Vector3(.045,.18,.008),"wine")
			lettering(front+Vector3(.024,.012,.014),0.,"WW %02d"%int(absf(c.z)),.061,true)
			for side in [-1,1]:
				piece(Vector3(c.x+side*bounds.size.x*.25,c.y,bounds.end.z+.011),Vector3(.028,bounds.size.y,.012),"ink")
	# Upper glazing, reveals, supply risers and a continuous return pipe.
	for z in [-3.,-8.,-13.,-18.,-23.,-28.,-33.]:
		piece(Vector3(-9.077,4.7,z),Vector3(.02,1.39,3.19),"sky")
		for off in [-1.6,-.8,0.,.8,1.6]:
			piece(Vector3(-8.88,4.7,z+off),Vector3(.1,1.45,.038),"ink")
		for y in [4.,4.89,5.4]:
			piece(Vector3(-8.87,y,z),Vector3(.11,.045,3.3),"ink")
		piece(Vector3(-8.8,3.97,z),Vector3(.32,.08,3.35),"steel")
	for row in [[-8.51,3.57,.108,"wine"],[-8.51,3.34,.064,"steel"],[8.51,5.65,.17,"slate"],[25.51,4.57,.12,"wine"]]:
		var length:=27.6 if row[0]>20 else 35.6
		var diameter:float=row[2]
		piece(Vector3(row[0],row[1],-length/2.-.2),Vector3(diameter,length,diameter),row[3],0.,true)
		for j in range(2,int(length),3):
			piece(Vector3(row[0],row[1],-j),Vector3(diameter+.036,.074,diameter+.036),"steel",0.,true)
	for z in [-5.5,-9.6,-13.6,-17.6,-21.7,-26.3]:
		piece(Vector3(-8.79,1.69,z),Vector3(.09,3.33,.08),"steel")
		piece(Vector3(-8.74,1.61,z),Vector3(.22,.38,.26),"ink")
		piece(Vector3(-8.62,1.67,z),Vector3(.035,.12,.17),"wine")
	# Keep physical routes unchanged. Each row hangs above a single work area.
	board(Vector3(-5.84,4.14,-5.7),0.,"01","ТОКАРНЫЙ УЧАСТОК")
	board(Vector3(2.39,2.52,-1.72),-PI/2,"02","РУЧНАЯ ЗАЛИВКА",false)
	board(Vector3(-5.45,3.67,-18.48),0.,"03","ФРЕЗЕРОВКА")
	board(Vector3(7.06,3.86,-14.96),-PI/2,"04","СКЛАД")
	board(Vector3(2.48,2.54,-20.4),-PI/2,"05","ЗАЛИВКА",false)
	board(Vector3(5.32,3.05,-27.45),0.,"06","СЛЕСАРНЫЙ ПОСТ")
	board(Vector3(20.8,3.68,-6.14),0.,"04","СКЛАД")
	board(Vector3(20.8,3.65,-19.7),0.,"07","РЕМОНТ ТАРЫ")
	for i in 3:
		var z:float=-8.-4.*i
		for off in [-.84,.84]:
			piece(Vector3(-8.72,2.48,z+off),Vector3(.42,.055,.052),"steel")
		piece(Vector3(-8.49,2.54,z),Vector3(.055,.77,2.32),"slate")
		piece(Vector3(-8.44,2.54,z+.81),Vector3(.065,.77,.68),"wine")
		lettering(Vector3(-8.39,2.54,z+.81),PI/2,"%02d"%(i+1),.39)
		lettering(Vector3(-8.44,2.55,z-.35),PI/2,"16К20",.24)
		for off in [-.284,.284]:
			piece(Vector3(-8.44,2.54+off,z-.35),Vector3(.018,.016,1.30),"gold")
	# Casting room and warehouse wall bands.
	for i in 3:
		var z:float=-1.6-2.*i
		for off in [-.52,.52]:piece(Vector3(8.71,2.57,z+off),Vector3(.38,.09,.07),"ink")
		piece(Vector3(8.52,2.57,z),Vector3(.068,.58,1.76),"wine")
		lettering(Vector3(8.47,2.57,z),-PI/2,"ПЕЧЬ   %02d"%(i+1),.205)
	for z in [-7.4,-10.5,-13.6,-16.7,-19.8]:
		for off in [-.9,.9]:piece(Vector3(25.71,3.07,z+off),Vector3(.38,.09,.07),"ink")
		piece(Vector3(25.52,3.07,z),Vector3(.05,.81,3.04),"slate")
		lettering(Vector3(25.47,3.07,z),-PI/2,"РЯД  %02d"%int(round((absf(z)-7.4)/3.1)+1),.32)
	# Panel runs stop at the two entrances to the casting rooms.
	for run in [[2.55,-1.7,3.36],[2.55,-6.8,2.92],[2.65,-20.3,2.52],[2.65,-25.,3.3]]:
		var x:float=run[0]-.115
		var z:float=run[1]
		var span:float=run[2]
		piece(Vector3(x,.66,z),Vector3(.025,1.31,span),"slate")
		piece(Vector3(x-.016,1.34,z),Vector3(.03,.053,span),"gold")
		piece(Vector3(x,3.06,z),Vector3(.04,.085,span),"wine")
		for side in [-1,1]:
			piece(Vector3(x-.024,1.53,z+side*(span*.5-.035)),Vector3(.05,3.06,.075),"ink")
	# Ribbed ceiling conduit trays and hangers.
	for x in [-3.16,3.16,20.]:
		var y:=6.02 if x<10. else 4.82
		var length:=35. if x<10. else 27.
		for dx in [-.20,.2]:
			piece(Vector3(x+dx,y,-length/2.-.4),Vector3(.045,.11,length),"ink")
		for i in range(1,int(length)):
			piece(Vector3(x,y-.04,-i),Vector3(.38,.022,.035),"steel")
			if i%6==3:piece(Vector3(x,y+.31,-i),Vector3(.024,.66,.024),"steel")
	for x in [-5.5,0.,5.5,17.,23.]:
		for z in range(3,36 if x<10. else 28,6):
			piece(Vector3(x,6.32 if x<10. else 5.012,-z),Vector3(1.71,.03,.18),"strip")
	# Entrance fascia and fluted cladding, clear of the moving gate.
	piece(Vector3(0,5.46,.24),Vector3(17.92,1.48,.18),"ink")
	piece(Vector3(0,4.77,.35),Vector3(17.92,.055,.05),"gold")
	lettering(Vector3(-3.42,5.48,.35),0.,"WHEEL WORKS",.94)
	lettering(Vector3(6.7,5.48,.35),0.,"ЦЕХ   01",.58)
	for x in [-1.79,1.79]:
		piece(Vector3(x,2.11,.255),Vector3(.036,4.12,.029),"strip")
	roof_and_entry()
	var props=preload("res://shop_props.gd").new()
	props.setup(self)
	prop_groups=props.groups.duplicate()
	for id in batches:
		var part:=MeshInstance3D.new()
		part.name="Finish_"+id
		part.mesh=batches[id].commit()
		add_child(part)
	batches.clear()
	daytime(1.)

func daytime(amount:float)->void:
	if absf(amount-last_sky)<.005:return
	last_sky=amount
	windows.emission=Color("162039").lerp(Color("b4d7fa"),amount)
	windows.emission_energy_multiplier=lerpf(.18,1.42,amount)


func switch_lights(on:bool)->void:
	if powered==on:return
	powered=on
	finishes.strip.emission_energy_multiplier=1.65 if on else 0.

# Flanged columns, knee braces and truss webs share the existing static batches.
func beam(a:Vector3,b:Vector3,w:float,d:float,id:String)->void:
	var axis:Vector3=(b-a).normalized()
	var face:=Vector3.BACK
	var basis:=Basis(axis,face.cross(axis),face)
	batches[id].append_from(unit,0,Transform3D(basis*Basis.from_scale(Vector3(a.distance_to(b),w,d)),(a+b)*.5))
func roof_and_entry()->void:
	for z in [-1.4,-6.4,-11.4,-16.4,-21.4,-26.4,-31.4]:
		for side in [-1.,1.]:
			var x:float=8.68*side
			piece(Vector3(x,4.76,z),Vector3(.18,3.8,.12),"slate")
			for off in [-.09,.09]:piece(Vector3(x+off,4.76,z),Vector3(.033,3.8,.32),"ink")
			piece(Vector3(x,5.69,z),Vector3(.47,.055,.47),"steel")
			beam(Vector3(x,4.62,z),Vector3(x-side*1.41,5.92,z),.114,.105,"slate")
		for y in [5.92,6.57]:
			piece(Vector3(0,y,z),Vector3(17.25,.126,.112),"slate")
			for off in [-.068,.068]:piece(Vector3(0,y+off,z),Vector3(17.25,.021,.23),"ink")
		for j in 16:
			var start:float=-8.48+1.06*j
			beam(Vector3(start,5.98 if j%2==0 else 6.51,z),Vector3(start+1.06,6.51 if j%2==0 else 5.98,z),.066,.07,"steel")
			if j%2==1:piece(Vector3(start,6.51,z+.08),Vector3(.18,.16,.017),"slate")
		for x in [-7.2,7.2]:
			piece(Vector3(x,5.77,z),Vector3(.24,.18,.3),"wine")
	for x in [-7.2,7.2]:
		piece(Vector3(x,5.62,-17.9),Vector3(.12,.21,35.6),"ink")
		piece(Vector3(x,5.5,-17.9),Vector3(.25,.035,35.6),"steel")
	# Entry canopy, edge flashing, ribs and insulated light fixtures.
	piece(Vector3(0,4.29,1.02),Vector3(4.74,.12,1.65),"slate")
	piece(Vector3(0,4.24,1.85),Vector3(4.8,.21,.068),"wine")
	for x in [-2.18,-1.09,0.,1.09,2.18]:
		piece(Vector3(x,4.18,1.04),Vector3(.08,.14,1.62),"ink")
	for x in [-1.58,1.58]:
		piece(Vector3(x,4.18,1.13),Vector3(.16,.06,1.07),"strip")
	for i in 36:
		var x:float=-8.74+.5*i
		if absf(x)>2.5:piece(Vector3(x,2.31,.16),Vector3(.047,4.56,.058),"slate")
