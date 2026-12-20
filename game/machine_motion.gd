extends Node3D
## Visual-only articulation of original meshes. The interaction/collision layout is unchanged.
const State=preload("res://metal_state.gd")
var game:Node
var joints:Dictionary={}
var origins:Dictionary={}
var members:Dictionary={}
var shaft:Array[Node3D]=[]
var bead:Array[MeshInstance3D]=[]
var model:=preload("res://practice_model.gd").new()
var phase:=0.
func joint(id:String,parent:Node3D,p:Vector3,source:Node3D,prefix:Array,exact:bool=false)->Node3D:
	var pivot:=Node3D.new();pivot.name=id;parent.add_child(pivot);pivot.global_position=p
	joints[id]=pivot;origins[id]=pivot.position;members[id]=0
	for obj in source.get_children():
		if obj==pivot or not obj is MeshInstance3D:continue
		var matched:=false
		for pre in prefix:
			if (str(obj.name)==pre if exact else str(obj.name).begins_with(pre)):matched=true
		if not matched:continue
		obj.reparent(pivot,true);members[id]+=1
		# Local triplanar textures follow the real moving part.
		for i in obj.mesh.get_surface_count():
			var m:Material=obj.get_active_material(i)
			if m is StandardMaterial3D and m.uv1_world_triplanar:
				var copy:StandardMaterial3D=m.duplicate();copy.uv1_world_triplanar=false;obj.set_surface_override_material(i,copy)
	return pivot
func setup(owner:Node,hall:Node3D)->void:
	game=owner;add_child(model);model.setup()
	for obj in game.spindle.get_children():
		if str(obj.name).begins_with("Workpiece shaft"):shaft.append(obj)
		if obj is MeshInstance3D:
			for i in obj.mesh.get_surface_count():
				var mat:Material=obj.get_active_material(i)
				if mat is StandardMaterial3D and mat.uv1_world_triplanar:
					var copy:StandardMaterial3D=mat.duplicate();copy.uv1_world_triplanar=false;obj.set_surface_override_material(i,copy)
	var lathe:Node3D=game.lathe_detail.groups[0]
	joint("carriage",lathe,lathe.global_position,lathe,["Saddle","Cross slide","Apron","Tool post","Toolpost stud","Cutting insert","Handwheel","Link_060","Link_061"])
	joint("mill_table",self,Vector3(-5.3,1.34,-19.78),hall,["Mill T slot","Vice jaw","Vice screw"])
	joint("mill_head",self,Vector3(-5.3,1.94,-19.72),hall,["Milling spindle","Mill cutter"])
	joint("drill",self,Vector3(7.4,1.71,-31.45),hall,["Drill spindle","Chuck drill","Drill bit"])
	joint("drill_feed",self,Vector3(7.715,1.98,-31.86),hall,["Feed lever","Link_327","Link_328","Link_329"])
	joint("grind_left",self,Vector3(-5.83,1.35,-24.3),hall,["Grinding abrasive wheel"],true)
	joint("grind_right",self,Vector3(-4.97,1.35,-24.3),hall,["Grinding abrasive wheel_001"],true)
	joint("mixer",self,Vector3(4.75,1.545,-3.45),hall,["Mixer shaft"])
	# Original visible workpieces are positioned at the contact surfaces.
	var part:Node3D=game.metal.parts.mill;part.reparent(joints.mill_table,true);part.global_position=Vector3(-5.3,1.455,-19.72)
	game.metal.parts.drill.global_position=Vector3(7.4,1.075,-31.45)
	game.metal.parts.grind.global_position=Vector3(-5.83,1.33,-23.99)
	game.metal.parts.weld.global_position=Vector3(-5.15,1.025,-32.0)
	# Tool-face facets are original visual geometry, not machining specifications.
	model.material("toolgroove","535d67",.72,.54)
	for i in 6:
		var angle:=i*TAU/6.
		model.box(joints.mill_head,Vector3(cos(angle)*.056,-.19,sin(angle)*.056),Vector3(.003,.084,.013),"toolgroove",Vector3(0,-angle,0))
		model.box(joints.mill_head,Vector3(cos(angle)*.041,-.251,sin(angle)*.041),Vector3(.029,.004,.012),"steel",Vector3(0,-angle,0))
	for flute in 2:
		for i in 10:
			var angle:=float(i)*.56+flute*PI
			model.box(joints.drill,Vector3(cos(angle)*.018,-.255+i*.013,sin(angle)*.018),Vector3(.002,.014,.007),"toolgroove",Vector3(.38,-angle,0))
	model.material("bead","777b80",.72,.65)
	for i in 12:
		var b:=model.box(game.metal.parts.weld,Vector3(-.085,.024,-.065+i*.012),Vector3(.013,.010,.014),"bead",Vector3(0,i*.32,0));bead.append(b)
	# Discrete wheel-face witness marks make the rotation readable.
	for id in ["grind_left","grind_right"]:
		for i in 8:
			var a:=i*TAU/8.
			model.box(joints[id],Vector3(.159,cos(a)*.18,sin(a)*.18),Vector3(.003,.019,.008),"steel",Vector3(a,0,0))
	sync(0.)
func progress(id:String)->float:
	var m:Dictionary=game.metal.state.machines[id]
	return clampf(m.time/State.TIMES[id],0.,1.) if m.running else 0.
static func stroke(t:float)->float:
	return smoothstep(0.,.24,t)*(1.-smoothstep(.72,1.,t))
func sync(dt:float)->void:
	var power:bool=game.facility.state.power
	var m:Dictionary=game.metal.state.machines
	var lathe_t:=progress("lathe")
	if game.busy>0.:lathe_t=clampf(1.-game.busy/4.,0.,1.)
	joints.carriage.position=origins.carriage+Vector3(-.23*stroke(lathe_t),0,0)
	game.metal.parts.lathe.hide()
	for obj in shaft:obj.visible=m.lathe.loaded or game.busy>0.
	var mill_t:=progress("mill");var drill_t:=progress("drill")
	joints.mill_table.position=origins.mill_table+Vector3(.13*sin(mill_t*TAU)*stroke(mill_t),0,0)
	joints.mill_head.position=origins.mill_head-Vector3(0,.15*stroke(mill_t),0)
	joints.drill.position=origins.drill-Vector3(0,.25*stroke(drill_t),0)
	joints.drill_feed.rotation.x=-.64*stroke(drill_t)
	game.metal.parts.grind.position.z=-23.99-.055*stroke(progress("grind"))
	for i in bead.size():bead[i].visible=m.weld.ready or (m.weld.running and float(i)/bead.size()<progress("weld"))
	if power:
		if m.mill.running:joints.mill_head.rotate_y(dt*TAU*2.2)
		if m.drill.running:joints.drill.rotate_y(dt*TAU*3.)
		if m.grind.running:
			joints.grind_left.rotate_x(dt*TAU*4.2);joints.grind_right.rotate_x(dt*TAU*4.2)
		if game.production.state.mix_remaining>0.:joints.mixer.rotate_y(dt*TAU*1.4)
