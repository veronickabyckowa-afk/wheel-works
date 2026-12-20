extends SceneTree
const Rig=preload("res://worker_rig.gd")
const Behavior=preload("res://staff_behavior.gd")
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("FAIL staff life: "+msg);quit(1)
	return ok
func run():
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame;g.set_physics_process(false)
	var c=g.career;var f=g.facility;var b=f.business;var m=f.management
	g.session.minutes=500.
	g.player.position=Vector3(0,.04,8.2)
	m.start(0);m.rank=1;m.search(0,g.session.minutes);m.enqueue(m.offers[0].id,g.session.minutes);m.begin(b);m.assign(1)
	var w:Dictionary=c.workers[1]
	var origin:Vector3=w.body.position
	if not check(not c.assignment_ready(1,"edm"),"remote worker not at machine"):return
	f.tick(.1,0.)
	if not check(not b.machines.edm.checked,"no remote work"):return
	var intent:Dictionary=c.intended(1)
	var path:Array[Vector3]=c.plan_intent(1,intent)
	print("EDM intent: ",intent," path: ",path.size()," endpoint: ",path[-1] if not path.is_empty() else Vector3.INF)
	if not check(not path.is_empty(),"EDM reachable"):return
	for frame in 1100:
		c.scheduled_motion(1,.08)
		if c.assignment_ready(1,"edm"):break
	print("Arrival state: ",w.body.position," blocked ",w.blocked," path ",w.path.size()," station ",w.station)
	if not check(c.assignment_ready(1,"edm") and w.body.position.distance_to(origin)>5.,"physical arrival"):return
	f.tick(.1,0.)
	if not check(b.machines.edm.checked and m.visual_station=="edm","worker starts at post"):return
	var p:Dictionary=c.panel_contact("edm");var d:Vector3=-p.normal
	w.body.rotation.y=atan2(d.x,d.z)
	for i in 45:w.rig.animate(1./60.,0.,"panel",p.target,p.normal)
	print("Contact error: ",w.rig.contact_error," body: ",w.body.position," target: ",p.target)
	if not check(w.rig.contact_error<.055,"bounded wrist contact"):return
	await process_frame
	var actual_wrist:Vector3=w.rig.parts.handR.global_position
	var pose_wrist:Vector3=w.rig.skeleton.to_global(w.rig.skeleton.get_bone_global_pose(w.rig.bones.handR).origin)
	if not check(actual_wrist.distance_to(pose_wrist)<.008,"live attachment follows bone"):return
	# Continue both contract stages through physical routes, not remote operation.
	for frame in 1600:
		c.scheduled_motion(1,.08)
		f.tick(.08,0.)
		if b.phase==2:break
	if not check(b.phase==2 and b.machines.edm.cycles==1 and b.machines.super.cycles==1,"full assigned contract at two posts"):return
	# Confirm every advanced panel can be approached, including rentable annex.
	if not check(b.lease(0) and b.buy("dip") and b.buy("cnc_lathe") and b.buy("cnc_mill") and b.buy("laser"),"annex setup"):return
	f.state.doors.annex=true;f.sync()
	await physics_frame;await physics_frame
	var from_position:Vector3=w.body.position
	for id in f.POSTS:
		var panel:Dictionary=c.panel_contact(id);var target:Vector3=panel.target;var n:Vector3=panel.normal
		var candidate:Vector3=Vector3(target.x,0,target.z)+n*.40+n.cross(Vector3.UP).normalized()*-.15
		var route:Array[Vector3]=c.plan_intent(1,{"station":id,"dest":candidate})
		print("Station ",id," route ",route.size()," endpoint ",route[-1] if not route.is_empty() else Vector3.INF)
		if not check(not route.is_empty(),"approach "+id):return
		w.body.position=route[-1];w.body.rotation.y=atan2(-n.x,-n.z)
		for j in 35:w.rig.animate(1./60.,0.,"panel",target,n)
		print("IK ",id," error ",w.rig.contact_error)
		if not check(w.rig.contact_error<.06,"reachable wrist "+id):return
		w.body.position=from_position
	# Social exchange and reset use a known physically open area.
	g.career.state.active=true;g.career.state.mission=8;g.probation.stage=8
	g.session.minutes=740.;c.ambient_wait=0.
	for i in [3,4]:
		var a:Dictionary=c.workers[i];a.path=[];a.blocked=false;a.talk=0.;a.body.position=Vector3(4.5,0,2.+(i-3)*1.2)
	g.player.position=Vector3(4.5,.04,3.8)
	c.ambient_dialogue(.1)
	if not check(not c.conversation.is_empty(),"paired conversation"):return
	var pair:Dictionary=c.conversation.duplicate()
	c.ambient_dialogue(3.5)
	if not check(c.conversation.turn==1 and c.workers[pair.b].talk>0. and c.workers[pair.a].talk==0.,"turn taking"):return
	c.ambient_dialogue(3.5)
	if not check(c.conversation.is_empty(),"conversation release"):return
	var hand=g.practice.rig
	hand.profile(1);hand.equipment(false)
	if not check(hand.player_profile==1,"individual avatar profile"):return
	if not check(not hand.use_gloves and hand.finger_meshes[0].material_override==hand.model.colors.bare,"bare hand material"):return
	hand.gesture("button",g.camera.to_global(Vector3(.15,-.15,-.6)))
	hand.tick(.19,0.)
	if not check(hand.active() and hand.hands[1].visible and hand.knuckles[1][0][0].rotation.x>hand.knuckles[1][1][0].rotation.x,"index extension"):return
	hand.cancel();if not check(not hand.active(),"gesture reset"):return
	for i in 120:
		w.rig.animate(1./60.,1.4,"idle");w.rig.skeleton.force_update_all_bone_transforms()
		var left:float=w.rig.skeleton.get_bone_global_pose(w.rig.bones.footL).origin.y
		var right:float=w.rig.skeleton.get_bone_global_pose(w.rig.bones.footR).origin.y
		if not check(minf(left,right)<.11 and minf(left,right)>.06,"grounded stance foot"):return
	c.reset()
	if not check(c.conversation.is_empty() and c.workers[1].path.is_empty() and c.workers[1].station=="","transient state reset"):return
	print("PASS staff life: actual route and two-post contract, six approaches, wrist IK, turn taking, hand PPE and index pose")
	quit()
