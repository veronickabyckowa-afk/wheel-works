extends SceneTree
func _initialize():call_deferred("run")
func run():
	root.size=Vector2i(1440,900)
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame;g.set_physics_process(false);g.menu.close_menu()
	var c=g.career;var h=g.shift_hud;var st=c.state
	c.start("Алексей",0);g.update_daylight();g.show_job();g.update_shift(.02)
	await physics_frame
	for i in 9:
		var w=c.workers[i];var sizes:=[]
		for dest in c.STOPS[i]:sizes.append(c.staff_path(i,dest).size())
		print("ROUNDS ",i," ",sizes)
	for id in ["gate","mentor","locker","mentor","metal","casting","assembly","warehouse","kit","receive","bench","mentor","gate"]:
		h.tick(.1);await process_frame;h.tick(.1)
		assert(h.goal==id and (h.near or not h.path.is_empty()))
		assert(not h.task.get_global_rect().intersects(h.navigation.get_global_rect()))
		assert(not g.help.is_visible_in_tree() and not g.production.hud_summary.is_visible_in_tree())
		if id=="metal":
			assert(st.visited.is_empty() and h.task.text.contains("0 / 4"))
			assert(c.targets.metal.get_parent().get_node("ReadMarker").visible)
		print("GOAL ",id," ",h.goal," ",h.path.size()," ",h.route_text," ",h.task.get_global_rect()," ",h.navigation.get_global_rect())
		var at:Vector2=h.STANDS[id];g.player.position=Vector3(at.x,.015,at.y)
		await physics_frame
		if id=="gate" and st.mission==7:break
		if id=="mentor" and st.mission==1:
			g.update_shift(.02);assert(g.fines==0)
		if id=="bench":
			for j in 4:g.handling.state.fasteners[j]=1.
		elif st.mission==3:
			for a in [0,1,0]:c.respond(a)
		else:c.operate(id)
		await physics_frame
	g.session.minutes=500.
	var moved:={}
	for frame in 240:
		c.tick(.05)
		for i in range(1,9):
			if c.workers[i].body.position.distance_to(c.HOME[i])>.5:moved[i]=true
		if frame%40==39:
			var ds:=[]
			for w in c.workers:ds.append(snappedf(w.body.position.distance_to(w.home),.01))
			print("DIST ",frame," ",ds)
	assert(moved.size()==8)
	var mouse:=InputEventMouseButton.new()
	mouse.pressed=true;mouse.button_index=MOUSE_BUTTON_RIGHT
	g.player.position=c.workers[1].body.position+Vector3(0,0,1.3)
	g.camera.look_at(c.targets.worker1.global_position)
	await physics_frame;await physics_frame
	assert(c.ray()=="worker1")
	g._unhandled_input(mouse)
	assert(g.menu.visible and g.menu.tab=="crew_chat")
	g.menu.body.get_child(0).pressed.emit()
	assert(not g.menu.visible and g.subtitles_label.text.contains(c.Lines.CHAT[1][0]))
	var key:=InputEventKey.new();key.physical_keycode=g.settings.bindings.summary;key.pressed=true
	g._unhandled_input(key);assert(h.detail)
	key.pressed=false;g._unhandled_input(key);assert(not h.detail)
	var shell=c.workers[1].rig.helmet.get_child(0).mesh.surface_get_arrays(0)
	assert(shell[Mesh.ARRAY_NORMAL][0].z>0.)

	for i in 9:
		var seen:={}
		for j in 6:
			c.chat(i,0)
			assert(not seen.has(g.subtitles_label.text));seen[g.subtitles_label.text]=true
	g.settings.large_subtitles=true
	g.notify_player("Доставь комплект на сборку")
	g.speak("Сергей: "+c.Lines.CHAT[0][0]);c.focus_hud.visible=true;c.focus_hud.text="ЛКМ   Поговорить"
	for size in [Vector2i(1280,720),Vector2i(1440,900),Vector2i(1920,1080)]:
		root.size=size
		await process_frame
		h.tick(.1);await process_frame;h.tick(.1)
		for a in [h.speech,h.hint,h.toast,h.task,h.navigation,h.clock]:
			if not a.visible:continue
			assert(Rect2(Vector2.ZERO,h.size).encloses(a.get_global_rect()))
			for b in [h.speech,h.hint,h.toast,h.task,h.navigation,h.clock]:
				if a!=b and b.visible:assert(not a.get_global_rect().intersects(b.get_global_rect()))
		h.detail=true;h.tick(.1);await process_frame
		assert(h.info.visible and h.info.get_global_rect().end.y<750 and not h.task.visible)
		h.detail=false
	print("PASS shift review: 13 goals, 8 mobile workers, 54 lines, 3 display sizes.")
	quit()
