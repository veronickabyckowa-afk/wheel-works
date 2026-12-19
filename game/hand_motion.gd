extends Node3D
## Articulated first-person work gloves. Contact gestures are procedural keyframe curves;
## final skinned character animations remain a separate character-art task.
const Model=preload("res://practice_model.gd")
var hands: Array[Node3D]=[]
var knuckles: Array=[]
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
	for side in [-1,1]:
		var grip:=model.node(self);hands.append(grip)
		model.capsule(grip,Vector3(side*.074,-.105,.13),.047,.25,"fabric",Vector3(PI*.40,0,side*.18),Vector3(1,.95,.92))
		model.capsule(grip,Vector3(side*.026,-.03,.036),.043,.105,"seam",Vector3(PI*.42,0,side*.18),Vector3(.9,.85,.88))
		model.capsule(grip,Vector3.ZERO,.033,.095,"glove",Vector3(PI*.46,0,0),Vector3(1,.94,.79))
		var joints: Array=[]
		for i in 4:
			var finger:=model.node(grip,Vector3(-.024+i*.015,.006,-.028))
			var length:=.025-i*.0015
			model.capsule(finger,Vector3(0,0,-length*.5),.010,length+.012,"glove",Vector3(PI/2,0,0))
			var tip:=model.node(finger,Vector3(0,0,-length))
			model.capsule(tip,Vector3(0,0,-.010),.0085,.027,"glove",Vector3(PI/2,0,0))
			joints.append([finger,tip])
		model.capsule(grip,Vector3(-side*.037,.010,-.014),.013,.048,"glove",Vector3(PI*.3,0,-side*.65))
		knuckles.append(joints)
		grip.hide()
func set_carry(which: String,position_hint: Vector3,immediate: bool=false) -> void:
	mode=which;carry=position_hint
	if immediate:apply_pose(0.0)
func gesture(kind: String,world_target: Vector3,two_hands: bool=false) -> void:
	gesture_name=kind;both=two_hands;elapsed=0.0;duration=.48 if kind in ["lift","place","drawer","cabinet","guard","cart"] else .32
	contact=camera_node.to_local(world_target)
	contact.z=minf(-.35,contact.z)
	if contact.length()>1.05:contact=contact.normalized()*1.05
	apply_pose(0.0)
func active() -> bool:return elapsed<duration
func tick(dt: float,speed: float) -> void:
	phase+=dt*(2.5+speed*2.7)
	elapsed=minf(duration,elapsed+dt)
	apply_pose(speed)
func apply_pose(speed: float) -> void:
	var reach:=sin(clampf(elapsed/maxf(.001,duration),0,1)*PI) if active() else 0.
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
		for joint in knuckles[i]:
			joint[0].rotation.x=-curl*.85
			joint[1].rotation.x=-curl*.65
