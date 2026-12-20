extends Node3D
## Reference envelope: 3795 × 1190 × 1500 mm, selected long-bed variant.
## Existing original art is adapted as a visual approximation, not an engineering model.
const Model=preload("res://practice_model.gd")
const SCALE:=Vector3(3.795/4.1,1.5/2.04,1.19/1.1)
var groups: Array[Node3D]=[]
var model:=Model.new()
var original_spindle:=Vector3(-6.99,1.6,-8)
func setup(hall: Node3D,spindle: Node3D) -> void:
	add_child(model);model.setup()
	model.material("worn_edge","8c9095",.65,.58)
	model.material("oil_dark","413d38",.1,.78)
	var all:=hall.get_children()
	for i in 3:
		var center:=Vector3(-6.2,0,-8-i*4)
		var group:=Node3D.new();group.name="Lathe_16K20_%02d"%(i+1);add_child(group);group.position=center;groups.append(group)
		for obj in all:
			if not obj is Node3D:continue
			var p: Vector3=obj.position
			if p.x< -8.38 or p.x> -4.0 or absf(p.z-center.z)>.75 or p.y<0:continue
			var n:=str(obj.name)
			# Imported label meshes are replaced by new original model/asset plates.
			if n.begins_with("Type ТК") or n.begins_with("Type РМЦ"):
				obj.hide();continue
			obj.reparent(group)
		if i==0:
			spindle.reparent(group)
			spindle.position=original_spindle-center
			for obj in group.get_children():
				if obj==spindle:continue
				if (str(obj.name).begins_with("Chuck") or str(obj.name).begins_with("Spindle") or str(obj.name).begins_with("Workpiece shaft")) and obj.position.distance_to(spindle.position)<.68:obj.reparent(spindle)
		# Plate lettering, oil level window and small lubrication points.
		model.box(group,Vector3(-1.48,1.83,.479),Vector3(.51,.103,.015),"dark")
		model.text_plate(group,Vector3(-1.48,1.834,.488),"16К20  /  %02d"%(i+1),31,.00165)
		model.box(group,Vector3(1.38,.76,.47),Vector3(.30,.105,.018),"paint")
		model.text_plate(group,Vector3(1.38,.76,.481),"ЦЕХ  /  Т-%02d"%(i+1),24,.00145)
		model.box(group,Vector3(-1.75,1.18,.478),Vector3(.080,.13,.025),"dark")
		model.box(group,Vector3(-1.75,1.18,.493),Vector3(.044,.094,.008),"steel")
		model.box(group,Vector3(-1.75,1.158,.500),Vector3(.035,.045,.006),"wood")
		for y in [1.145,1.18,1.215]:model.box(group,Vector3(-1.73,y,.505),Vector3(.025,.003,.003),"dark")
		for x in [-1.76,-.28,1.28]:
			model.cylinder(group,Vector3(x,1.03,.492),.013,.019,"steel",Vector3(PI/2,0,0),12)
			model.cylinder(group,Vector3(x,1.03,.505),.006,.010,"dark",Vector3(PI/2,0,0),12)
		# Cast housings, recessed bolts, mounting feet and lubrication lines stay inside the envelope.
		for x in [-1.76,-1.28,1.30,1.70]:
			for y in [.31,.73]:
				model.cylinder(group,Vector3(x,y,.481),.019,.008,"dark",Vector3(PI/2,0,0),12)
				model.cylinder(group,Vector3(x,y,.491),.013,.009,"steel",Vector3(PI/2,0,0),6)
				model.box(group,Vector3(x,y,.498),Vector3(.013,.003,.003),"dark",Vector3(0,0,PI/7))
		for x in [-1.72,1.69]:
			model.box(group,Vector3(x,.065,.37),Vector3(.24,.055,.20),"dark")
			model.cylinder(group,Vector3(x,.100,.40),.033,.035,"steel",Vector3.ZERO,6)
		for j in 17:
			var x:float=-.65+j*.094
			model.box(group,Vector3(x,.885,.36),Vector3(.033,.003,.012),"steel",Vector3(0,j*.63,0))
		# Small worn polished corners and serial plate, deliberately restrained palette.
		for x in [-1.85,1.82]:
			model.box(group,Vector3(x,.19,.491),Vector3(.063,.012,.003),"steel")
		model.box(group,Vector3(-1.38,1.685,.493),Vector3(.32,.08,.008),"dark")
		model.text_plate(group,Vector3(-1.38,1.685,.500),"СМАЗКА / ТО",19,.0012)
		for j in 3:model.cylinder(group,Vector3(-1.72+j*.048,1.33,.494),.009,.013,"steel",Vector3(PI/2,0,0),16)
		# Each machine has a different maintenance/wear pattern on its stationary housing.
		var rng:=RandomNumberGenerator.new();rng.seed=2219+i*101
		for j in 17:
			var side:float=-1. if j%2==0 else 1.
			var x:=side*(1.72+rng.randf_range(-.045,.055))
			var y:=rng.randf_range(.23,.66)
			model.box(group,Vector3(x,y,.499),Vector3(rng.randf_range(.012,.036),.0035,.0018),"worn_edge",Vector3(0,0,rng.randf_range(-.35,.35)))
		for j in 5:
			var y:=1.116-j*.021
			model.box(group,Vector3(-1.75+rng.randf_range(-.016,.016),y,.503),Vector3(.003+rng.randf()*.003,.025,.0018),"oil_dark")
		group.scale=SCALE
		var light:=SpotLight3D.new();light.position=Vector3(center.x-.65,1.87,center.z-.10);light.rotation_degrees=Vector3(-70,0,0);light.light_color=Color("f7eccf");light.light_energy=1.5;light.spot_range=2.2;light.spot_angle=48.;add_child(light)
