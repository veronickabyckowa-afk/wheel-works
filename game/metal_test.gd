extends SceneTree
const State=preload("res://metal_state.gd")
func _initialize():call_deferred("run")
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame;await physics_frame;s.set_physics_process(false)
	if s.menu.visible:s.menu.close_menu()
	var w=s.metal;var st=w.state
	# Inspect real 3D control targets from reachable operator positions.
	for pair in [["lathe",Vector3(-6.2,.015,-6.1)],["mill",Vector3(-5.3,.015,-18.3)],["drill",Vector3(7.4,.015,-30.1)],["weld",Vector3(-5.3,.015,-30.35)],["grind",Vector3(-5.4,.015,-22.65)]]:
		s.player.position=pair[1];s.player.rotation=Vector3.ZERO;s.camera.rotation=Vector3.ZERO;s.camera.look_at(w.targets[pair[0]].global_position)
		await physics_frame;await physics_frame
		if w.ray()!=pair[0]:printerr("metal ray ",pair[0]," found ",w.ray());quit(1);return
		assert(w.input_action("interact") and s.menu.tab=="metal")
		s.menu.close_menu()
	s.step=1
	assert(w.operate("lathe","check") and w.operate("lathe","load"))
	assert(not w.operate("lathe","start") and st.machines.lathe.fault and s.fines==250)
	assert(not st.review(0,0) and st.review(0,1) and not st.review(0,1) and w.operate("lathe","service"))
	assert(w.operate("lathe","check") and w.operate("lathe","load") and w.operate("lathe","secure"))
	s.helmet=false;assert(not w.operate("lathe","start") and s.fines==300);s.helmet=true
	assert(w.operate("lathe","start"));w.tick(1.0);assert(w.operate("lathe","stop") and not st.machines.lathe.running)
	assert(w.operate("lathe","check") and w.operate("lathe","start"));w.tick(1.0)
	assert(s.save_shift("user://metal_test.ww"));w.reset();assert(s.load_shift("user://metal_test.ww") and st.machines.lathe.running)
	w.tick(4.0);assert(w.operate("lathe","unload") and s.step==2)
	assert(not w.operate("drill","load"));s.production.state.shield=true
	for i in 2:
		for id in ["mill","drill","weld","grind"]:
			for verb in ["check","load","secure","start"]:assert(w.operate(id,verb))
			w.tick(5.);assert(w.operate(id,"unload"))
	assert(st.brackets==2 and st.consume_brackets("неповоротный") and st.brackets==0)
	assert(st.change_bracket("поворотный с тормозом"))
	assert(State.valid(st.snapshot()))
	var d:Dictionary=st.snapshot();d.machines.mill.wear=101;assert(not State.valid(d))
	st.difficult=true;st.machines.mill.wear=72
	for verb in ["check","load","secure","start"]:assert(w.operate("mill",verb))
	w.tick(5.);assert(w.operate("mill","unload") and st.machines.mill.wear==96)
	assert(w.operate("mill","service") and st.machines.mill.wear==0)
	st.machines.drill.wear=85
	for verb in ["check","load","secure"]:assert(w.operate("drill",verb))
	assert(not w.operate("drill","start") and st.machines.drill.fault and st.incidents[-1].severity=="incident")
	assert(st.review(st.incidents.size()-1,2) and w.operate("drill","service"))
	# Old save format migration resets only new systems.
	var old=s.make_snapshot().slice(0,21);old[0]=10;assert(s.store.valid(old) and s.apply_snapshot(old) and st.brackets==0)
	print("PASS metal: 5 ray panels, actual cycles, bracket route, PPE, faults, repair, stop, incident review, save/migrate")
	quit()
