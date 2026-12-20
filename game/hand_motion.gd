extends Node3D
## Articulated first-person work gloves. Contact gestures are procedural keyframe curves;
## final skinned character animations remain a separate character-art task.
const Model=preload("res://practice_model.gd")
const Materials=preload("res://art_material.gd")
const Real=preload("res://worker_realism.gd")
var hands: Array[Node3D]=[]
var knuckles: Array=[]
var thumbs:Array=[]
var world_contact:=Vector3.ZERO
var use_gloves:=true
var finger_meshes:Array=[]
var player_profile:=-1
var model:=Model.new()
var carry:=Vector3.ZERO
var mode:="idle"
var phase:=0.0
var elapsed:=0.0
var duration:=0.0
var gesture_name:=""
var contact:=Vector3.ZERO
var both:=false
var camera_node: Camera3D
func setup(cam: Camera3D) -> void:
	camera_node=cam
	cam.add_child(self)
	add_child(model);model.setup()
	model.material("bare","b88b73",0.,.68);Materials.apply_to(model.colors.bare,"skin",7.,false)
	Materials.apply_to(model.colors.glove,"cloth",10.,false);Materials.apply_to(model.colors.fabric,"cloth",9.,false)
	for side in [-1,1]:
		var grip:=model.node(self);hands.append(grip)
		model.capsule(grip,Vector3(side*.074,-.105,.13),.047,.25,"fabric",Vector3(PI*.40,0,side*.18),Vector3(1,.95,.92))
		model.capsule(grip,Vector3(side*.026,-.03,.036),.043,.105,"seam",Vector3(PI*.42,0,side*.18),Vector3(.9,.85,.88))
		var palm:=model.capsule(grip,Vector3.ZERO,.033,.095,"glove",Vector3(PI*.46,0,0),Vector3(1,.82,.79));finger_meshes.append(palm)
		var joints: Array=[]
		for i in 4:
			var finger:=model.node(grip,Vector3(-.024+i*.015,.006,-.028))
			var length:float=[.029,.033,.031,.023][i]
			finger_meshes.append(model.capsule(finger,Vector3(0,0,-length*.5),.0095,length+.009,"glove",Vector3(PI/2,0,0)))
			var tip:=model.node(finger,Vector3(0,0,-length))
			finger_meshes.append(model.capsule(tip,Vector3(0,0,-.009),.0085,.023,"glove",Vector3(PI/2,0,0)))
			var distal:=model.node(tip,Vector3(0,0,-.017))
			finger_meshes.append(model.capsule(distal,Vector3(0,0,-.007),.0075,.018,"glove",Vector3(PI/2,0,0)))
			joints.append([finger,tip,distal])
		var thumb:=model.node(grip,Vector3(-side*.031,.007,-.009));thumbs.append(thumb)
		finger_meshes.append(model.capsule(thumb,Vector3(-side*.010,0,-.013),.012,.037,"glove",Vector3(PI/2,0,-side*.30)))
		var tip:=model.node(thumb,Vector3(-side*.02,0,-.023));finger_meshes.append(model.capsule(tip,Vector3(0,0,-.009),.010,.025,"glove",Vector3(PI/2,0,0)))
		knuckles.append(joints)
		grip.hide()
func set_carry(which: String,position_hint: Vector3,immediate: bool=false) -> void:
	mode=which;carry=position_hint
	if immediate:apply_pose(0.0)
func gesture(kind: String,world_target: Vector3,two_hands: bool=false) -> void:
	gesture_name=kind;both=two_hands;elapsed=0.0;world_contact=world_target;duration=.64 if kind in ["lift","place","drawer","cabinet","guard","cart"] else .38
	contact=camera_node.to_local(world_target)
	contact.z=minf(-.35,contact.z)
	if contact.length()>1.05:contact=contact.normalized()*1.05
	apply_pose(0.0)
func profile(index:int)->void:
	index=clampi(index,0,2)
	if player_profile==index:return
	player_profile=index
	model.colors.bare.albedo_color=Color(Real.SKIN[9+index])
	model.colors.fabric.albedo_color=Color(["234a73","71344f","374560"][index])
func equipment(gloves:bool)->void:
	if gloves==use_gloves:return
	use_gloves=gloves
	for mesh in finger_meshes:mesh.material_override=model.colors.glove if gloves else model.colors.bare
func cancel()->void:elapsed=duration;apply_pose(0.)
func active() -> bool:return elapsed<duration
func tick(dt: float,speed: float) -> void:
	phase+=dt*(2.5+speed*2.7)
	elapsed=minf(duration,elapsed+dt)
	apply_pose(speed)
func apply_pose(speed: float) -> void:
	var t:=clampf(elapsed/maxf(.001,duration),0,1)
	var reach:=smoothstep(0.,.38,t)*(1.-smoothstep(.62,1.,t)) if active() else 0.
	if active():
		contact=camera_node.to_local(world_contact)
		# Do not pull fingers through the camera or chase a target behind the player.
		if contact.z>-.20 or contact.length()>1.4:reach=0.
		else:contact=contact.limit_length(1.02)
	var bob:=Vector3(sin(phase)*.006,cos(phase*2.)*.006,0)*minf(1.,speed/2.5)
	for i in hands.size():
		var h:=hands[i];var side: int=-1 if i==0 else 1
		var dual:=mode in ["two","cart"]
		var visible_hand: bool=(mode!="idle" and (dual or side==1)) or (active() and (side==1 or both))
		h.visible=visible_hand
		var rest:=carry+Vector3(side*(.15 if dual else .034),-.06,.04)+bob
		if mode=="idle":rest=Vector3(side*.34,-.53,-.42)
		var target:=contact+Vector3(side*(.12 if both else .018),-.045,.065)
		h.position=rest.lerp(target,reach)
		h.rotation=Vector3(-reach*.30,0,side*-.20+sin(elapsed*TAU*3.)*reach*.12 if gesture_name in ["wheel","manual","impact"] else side*-.20)
		var curl:=.82 if mode!="idle" else .30
		if active():curl=lerpf(curl,.22 if gesture_name in ["button","measure"] else .95,reach)
		for j in knuckles[i].size():
			var joint:Array=knuckles[i][j]
			var flex:=curl
			if active() and gesture_name in ["button","measure"]:
				var index:=0 if side==1 else 3
				flex=lerpf(curl,.03 if j==index else .78,reach)
			joint[0].rotation.x=-flex*.82
			joint[1].rotation.x=-flex*.88
			joint[2].rotation.x=-flex*.53
		thumbs[i].rotation=Vector3(-curl*.45,side*curl*.32,side*.18)
