extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=load("res://family.tscn")
	DirAccess.remove_absolute("user://family_01.save")
	var g=scene.instantiate();root.add_child(g);await process_frame
	var desk=g.cam.position
	g.screen="intro";g.refresh();g._process(3.)
	assert(g.cam.position.distance_to(desk)>10.)
	g.begin(1,"Анна");g.d.kit=7;g.order.advance("saw");g.post=1;g.refresh()
	var w=g.walker
	w.enter();assert(w.active and not g.side.visible and w.hint.visible)
	assert(w.external and g.shop.avatar.visible)
	var start=w.position
	for z in [.92,2.4,4.52]:
		for x in [-1.25,0.,6.,12.,18.,24.,25.24]:
			for angle in 16:
				w.position=Vector3(x,0,z);w.yaw=angle*PI/8.
				for p in [-.5,-.15,.22]:
					w.pitch=p;w.view()
					var v=g.cam.position
					assert(v.is_finite() and v.x>=-4.2 and v.x<=25.35 and v.z>.66 and v.z<4.56 and v.y<3.36)
					assert(not g.cam.is_position_behind(w.position+Vector3.UP))
	w.position=start;w.pitch=-.18
	var e=InputEventKey.new();e.physical_keycode=g.settings.bindings.inspect;e.pressed=true
	g._unhandled_input(e);assert(not w.third and not g.shop.avatar.visible)
	g._unhandled_input(e);assert(w.third and g.shop.avatar.visible)
	g._unhandled_input(e);g.update_scene(.016)
	assert(g.fingers.hands[0].visible and g.fingers.hands[1].visible)
	w.use();assert(w.active)
	w.position.z=1.92;w.yaw=-PI/2
	Input.action_press("ww_move_forward")
	for i in 65:await physics_frame
	Input.action_release("ww_move_forward")
	assert(w.position.x>5.5 and w.gap()<2.)
	g.drop_piece();g.refresh()
	for i in 44:await physics_frame
	assert(g.dropped and w.gap()<2.)
	w.use();assert(not g.dropped and w.active)
	w.use();assert(g.post==2 and not w.active and g.side.visible)
	g.main_button.pressed.emit();assert(g.fingers.active())
	g.order.advance("report");g.d.cash=5500;g.d.count=3
	assert(not g.order.buy("contract"))
	g.d.count=4
	for key in g.order.COST:
		assert(g.order.buy(key));assert(not g.order.buy(key))
	assert(g.d.cash==250)
	g.order.start_order();g.order.advance("qc");g.order.inspect_batch()
	assert(g.d.cash==1300)
	g.refresh();g.stats.toggle();g.stats.record("cut");g.stats.last-=70000;g.stats.record("cut")
	g.stats.toggle();assert(g.stats.slow==1 and "cut" in FileAccess.get_file_as_string("user://frames.csv"))
	g.queue_free();await process_frame
	g=scene.instantiate();root.add_child(g);await process_frame
	assert(not g.walker.third)
	assert(g.d.cash==1300 and g.order.own("contract") and g.shop.new_parts[2].visible)
	g.order.advance("heat");g.post=4;g.refresh();g.main_button.pressed.emit();assert(g.total==1.3)
	g._process(2.)
	var until=Time.get_ticks_msec()+250
	while Time.get_ticks_msec()<until:await process_frame
	print("PASS workshop: opening shots, walking, physical pickup, grip, upgrades, contract, persistence, frame report")
	quit()
