extends SceneTree
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("FAIL machine visuals: "+msg);quit(1)
	return ok
func run():
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame;g.set_physics_process(false)
	var a=g.art;var m=a.motion
	print("Articulated imported meshes: ",m.members)
	for id in m.members:
		if not check(m.members[id]>0,"missing imported joint "+id):return
	var s=g.metal.state
	for id in ["lathe","mill","drill","grind","weld"]:
		s.machines[id].loaded=true;s.machines[id].running=true;s.machines[id].time=1.1
	g.metal.sync();m.sync(.13)
	for id in ["carriage","mill_table","mill_head","drill"]:
		if not check(m.joints[id].position.distance_to(m.origins[id])>.01,id+" travel"):return
	for id in ["mill_head","drill","grind_left","grind_right"]:
		if not check(m.joints[id].rotation.length()>.1,id+" rotation"):return
	if not check(m.bead[0].visible and not m.bead[-1].visible,"progressive seam"):return
	a.tick(.1)
	for id in ["lathe","mill","drill","grind","weld"]:
		if not check(a.fx[id].visible,id+" particles"):return
	g.settings.reduced_motion=true;a.tick(.1)
	if not check(not a.fx.weld.visible,"reduced motion"):return
	g.settings.reduced_motion=false;g.facility.state.power=false;a.tick(.1)
	if not check(not a.fx.weld.visible and a.task_lights[0].light_energy==0.,"power cut"):return
	g.facility.state.power=true
	var p=g.production.state
	if not check(p.cast_action("prepare","standard",true) and p.cast_action("dose","standard",true),"dose"):return
	p.tick(.20);g.production.sync()
	if not check(g.production.pour_stream.visible and g.production.fill_mesh.visible,"pour and rising fill"):return
	if not check(p.units[0].fill==25,"unchanged dose mechanics"):return
	p.tick(.6);g.production.sync()
	if not check(not g.production.pour_stream.visible,"stream ends"):return
	var snapshot=p.snapshot();p.restore(snapshot)
	if not check(p.pour_remaining==0. and p.mix_remaining==0.,"transient effects not saved"):return
	p.new_batch();p.shipments=1
	if not check(p.cast_action("auto","standard",true),"auto starts"):return
	p.tick(1.2);g.production.sync()
	if not check(g.production.auto_ram.position.y<.20,"auto stroke"):return
	p.press_time=.8;g.production.sync()
	if not check(g.production.ram.position.y<1.35,"press stroke"):return
	g.restart()
	for id in ["carriage","mill_table","mill_head","drill"]:
		if not check(m.joints[id].position.is_equal_approx(m.origins[id]),id+" reset"):return
	if not check(not a.fx.weld.visible and not g.production.pour_stream.visible,"reset effects"):return
	print("PASS machine visuals: geometry joints, trajectories, particles, power, accessibility, dosing, auto, press and reset");quit()
