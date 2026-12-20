extends Node3D
## Small, bounded visual-only finish pass: no new obstacles, collision or targets.
const Mat=preload("res://art_material.gd")
var batches:Dictionary={}
var materials:Dictionary={}
var groups:Array[String]=[]
var rng:=RandomNumberGenerator.new()
var lamp_nodes:Array[SpotLight3D]=[]
var clock:=0.
func material(id:String,color:String,metal:float,rough:float,kind:String,scale_v:float)->void:
	var m:=StandardMaterial3D.new();m.albedo_color=Color(color);m.metallic=metal;m.roughness=rough
	Mat.apply_to(m,kind,scale_v,false);materials[id]=m
func piece(id:String,mesh:Mesh,p:Vector3,rotation_v:=Vector3.ZERO,scale_v:=Vector3.ONE)->void:
	if not batches.has(id):
		var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES);tool.set_material(materials[id]);batches[id]=tool
	batches[id].append_from(mesh,0,Transform3D(Basis.from_euler(rotation_v).scaled(scale_v),p))
func box(id:String,p:Vector3,size:Vector3,rot:=Vector3.ZERO)->void:
	var m:=BoxMesh.new();m.size=size;piece(id,m,p,rot)
func bolt(p:Vector3,r:=.011)->void:
	var m:=CylinderMesh.new();m.top_radius=r;m.bottom_radius=r;m.height=.007;m.radial_segments=6
	piece("metal",m,p,Vector3(PI/2,0,0))
func setup(game:Node)->void:
	rng.seed=1804
	material("metal","87929b",.73,.46,"steel",7.)
	material("rubber","262b31",.04,.87,"rubber",8.)
	material("oil","403a36",.05,.72,"rubber",6.)
	material("ceramic","cecbc1",.0,.62,"ceramic",6.)
	material("plate","566575",.31,.53,"paint",5.)
	material("brass","aa9265",.65,.48,"steel",7.)
	material("paper","d9d4c6",0.,.89,"paper",4.)
	# Electrical riser termination plates on the back of the lathe row, not on walkways.
	for i in 3:
		var z:float=-8.-4.*i
		for j in 4:
			box("plate",Vector3(-8.40,1.10+j*.115,z-.85),Vector3(.013,.105,.27))
		for y in [1.01,1.51]:
			for dz in [-.115,.115]:
				var b:=CylinderMesh.new();b.top_radius=.012;b.bottom_radius=.012;b.height=.013;b.radial_segments=6;piece("metal",b,Vector3(-8.379,y,z-.85+dz),Vector3(0,0,PI/2))
		for j in 8:box("rubber",Vector3(-8.38,1.19+j*.025,z-.85),Vector3(.016,.008,.20))
	groups.append("electrical_terminations")
	# Low-profile resilient pads at operator stations, only inside existing work bays.
	for p in [Vector3(-6.07,.008,-6.83),Vector3(-6.07,.008,-10.83),Vector3(-6.07,.008,-14.83),Vector3(-5.3,.008,-18.95),Vector3(-5.4,.008,-23.38),Vector3(4.85,.008,-2.62),Vector3(5.1,.008,-28.3)]:
		box("rubber",p,Vector3(.85,.012,.51))
		for j in 10:box("plate",p+Vector3(-.385+j*.085,.009,0),Vector3(.014,.007,.47))
	groups.append("operator_mats")
	# Fasteners and hinges on the new cabinets, attached to static shell surfaces.
	for i in 2:
		var z:float=-1.55-i*1.85
		for y in [.16,1.23]:
			for dz in [-.36,.36]:
				var b:=CylinderMesh.new();b.top_radius=.013;b.bottom_radius=.013;b.height=.009;b.radial_segments=6;piece("metal",b,Vector3(7.385,y,z+dz),Vector3(0,0,PI/2))
		for j in 6:box("rubber",Vector3(8.296,.33+j*.065,z),Vector3(.012,.024,.32))
	groups.append("oven_fasteners")
	# Sealed ceramic insulators, flanges and clamps on the casting feed.
	for p in [Vector3(5.23,1.33,-3.45),Vector3(5.41,1.33,-3.45)]:
		var m:=CylinderMesh.new();m.top_radius=.042;m.bottom_radius=.042;m.height=.028;m.radial_segments=24;piece("brass",m,p,Vector3(0,0,PI/2))
	for dz in [-.24,.24]:
		box("plate",Vector3(5.50,1.031,-3.45+dz),Vector3(.12,.019,.045))
		for dx in [-.035,.035]:
			var b:=CylinderMesh.new();b.top_radius=.011;b.bottom_radius=.011;b.height=.010;b.radial_segments=6;piece("metal",b,Vector3(5.50+dx,1.046,-3.45+dz))
	groups.append("casting_fittings")
	# Workbench labels and thin job tickets lying on the existing desk/station.
	for i in 3:
		var p:=Vector3(-5.9+i*.17,4.489,-33.16)
		box("paper",p,Vector3(.14,.003,.19),Vector3(0,-.08+i*.05,0))
		for j in 5:box("plate",p+Vector3(0,.002,-.05+j*.021),Vector3(.102 if j else .077,.001,.002))
	groups.append("office_job_tickets")
	# Grounded wear tracks; small broken scratches remain out of pedestrian lanes.
	for p in [Vector3(-6.2,.006,-7.2),Vector3(-6.2,.006,-11.2),Vector3(-6.2,.006,-15.2),Vector3(-5.3,.006,-19.05),Vector3(-5.4,.006,-23.55),Vector3(5.2,.006,-3.1),Vector3(7.0,.006,-31.0)]:
		for j in 10:
			var q:Vector3=p+Vector3(rng.randf_range(-.37,.37),0.,rng.randf_range(-.28,.28))
			box("oil",q,Vector3(rng.randf_range(.005,.013),.002,rng.randf_range(.045,.15)),Vector3(0,rng.randf_range(-1.,1.),0))
	groups.append("localized_scratches")
	for id in batches:
		var n:=MeshInstance3D.new();n.name="Surface_"+id;n.mesh=batches[id].commit();n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON;add_child(n)
	batches.clear()
	# Additional dedicated task lighting only on the two critical work faces.
	for spec in [[Vector3(5.50,2.4,-3.45),Color("fff0d9")],[Vector3(-5.30,2.7,-19.72),Color("dce8f8")]]:
		var l:=SpotLight3D.new();add_child(l);l.position=spec[0];l.rotation.x=-PI/2;l.light_color=spec[1];l.light_energy=.78;l.spot_range=2.8;l.spot_angle=40.;l.light_specular=.8;lamp_nodes.append(l)
func sync(power:bool,quality:int)->void:
	for l in lamp_nodes:
		l.visible=power and quality>0
