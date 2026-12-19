extends SceneTree
const State=preload("res://handling_state.gd")
func _initialize():call_deferred("run")
func check(v: bool,msg: String) -> bool:
	if not v:printerr("FAIL handling: "+msg);quit(1)
	return v
func aim(s: Node,target: Node3D,p: Vector3) -> void:
	s.player.position=p;s.player.rotation=Vector3.ZERO;s.camera.rotation=Vector3.ZERO
	s.camera.look_at(target.global_position,Vector3.UP)
	await physics_frame
	await physics_frame
func action(s: Node,id: String,p: Vector3,verb: String="interact") -> bool:
	var a: Node3D=s.handling.item_areas[id.trim_prefix("item:")] if id.begins_with("item:") else s.handling.targets[id]
	await aim(s,a,p)
	var got: String=s.handling.ray()
	if got!=id:printerr("Ray ",id," != ",got," from ",p);return false
	return s.handling.input_action(verb)
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	if s.menu.visible:s.menu.close_menu()
	var h=s.handling;var q=h.state;h.pause(false)
	if "read" in OS.get_cmdline_user_args():
		if not check(s.load_shift("user://handling_test.ww"),"v4 restore"):return
		if not check(q.complete() and q.deliveries==1 and q.locations.dense=="receiver" and q.locations.wrench=="belt1" and q.locations.impact=="belt2" and q.locations.light=="world","state after restart"):return
		if not check(h.bodies.light.global_position.distance_to(q.world.light.transform.origin)<.2,"dropped transform restored"):return
		var old=s.make_snapshot().slice(0,14);old[0]=3
		if not check(s.store.write("user://handling_v3.ww",old) and s.load_shift("user://handling_v3.ww") and q.locations.dense=="home_dense","v3 migration"):return
		print("PASS handling save/restart, v3 migration");quit();return
	for destination in [Vector3(1.42,0,-1),Vector3(1.42,0,-15),Vector3(21.1,0,-15),Vector3(21.1,0,-23),Vector3(17.5,0,-23),Vector3(17.5,0,-25.4)]:
		for frame in 600:
			await physics_frame
			var offset: Vector3=destination-s.player.position;offset.y=0
			if offset.length()<.05:break
			s.player.velocity=offset.normalized()*2.5+Vector3.DOWN*.2;s.player.move_and_slide()
			if frame==599:
				printerr("Warehouse route blocked at ",s.player.position);quit(1);return
	var p:=Vector3(16.55,.015,-25.40)
	if not check(await action(s,"item:wrench",p) and q.held()=="wrench","ray wrench pickup"):return
	for i in 4:
		var id:="bolt%d"%i
		var a: Node3D=h.targets[id]
		await aim(s,a,Vector3(16.50,.015,a.global_position.z))
		if not check(h.ray()==id,"bolt ray "+id+" got "+h.ray()):return
		for j in 7:
			if not check(h.manual_use(h.ray()),"manual stroke"):return
			h.tick(.25)
	if not check(q.complete(),"manual four fasteners"):return
	if not check(h.input_action("belt_stow") and q.at("belt1")=="wrench","belt wrench"):return
	if not check(await action(s,"item:impact",p) and q.held()=="impact","ray impact pickup"):return
	var a: Node3D=h.targets.bolt0
	await aim(s,a,Vector3(16.50,.015,a.global_position.z))
	h.input_action("tool_reverse");Input.action_press("ww_tool_use");h.tick(.5);Input.action_release("ww_tool_use")
	if not check(q.fasteners[0]<.5 and not q.complete(),"reverse impact"):return
	h.input_action("tool_reverse");Input.action_press("ww_tool_use");h.tick(.9);Input.action_release("ww_tool_use")
	if not check(q.fasteners[0]>1.08 and not q.complete(),"overtightened"):return
	h.input_action("tool_reverse");Input.action_press("ww_tool_use");h.tick(.20);Input.action_release("ww_tool_use")
	if not check(q.complete(),"correct torque"):return
	h.input_action("belt_stow")
	if not check(q.at("belt2")=="impact" and q.select(1) and q.held()=="wrench" and q.select(1) and q.held()=="","quick access"):return
	if not check(await action(s,"item:bulky",Vector3(17.5,.015,-26.78)) and q.held()=="bulky" and h.rig.hands[0].visible and q.carry_speed()<1.6,"two-handed bulky carrier"):return
	if not check(not q.fits_cart("bulky") and not q.load_held(),"oversize rejected"):return
	if not check(await action(s,"home_bulky",Vector3(17.5,.015,-26.78),"place"),"return bulky"):return
	if not check(await action(s,"item:light",Vector3(17.45,.015,-24.60)) and q.held()=="light","light box pickup"):return
	await aim(s,h.targets.cart_deck,Vector3(19.8,.015,-24.0))
	if not check(h.ray()=="cart_deck","cart deck ray got "+h.ray()):return
	h.input_action("place")
	if not check(q.load_id()=="light","load light"):return
	if not check(await action(s,"item:light",Vector3(20.8,.015,-25.15)) and q.held()=="light","unload light"):return
	s.player.position=Vector3(20.8,.015,-25.1);s.player.rotation=Vector3.ZERO;s.camera.rotation=Vector3.ZERO
	h.sync(true);await physics_frame
	if not check(h.drop_held(),"release rigid body"):return
	for i in 100:
		await physics_frame
		h.tick(1./60.)
	if not check(q.locations.light=="world" and h.bodies.light.global_position.y<.5 and h.bodies.light.global_position.y>.08,"rigid body settles"):return
	h.pause(true)
	if not check(h.bodies.light.freeze,"pause rigid physics"):return
	h.pause(false)
	var handle: Node3D=h.targets.cart_handle
	var behind: Vector3=h.cart.to_global(h.CART_OFFSET)
	if not check(await action(s,"cart_handle",behind) and h.carrying_cart,"attach cart ray"):return
	var before: Vector3=h.cart.global_position
	for i in 32:
		h.drive(1./60.,Vector2(0,-1));await physics_frame
	if not check(h.cart.global_position.distance_to(before)>.45,"cart physically moves"):return
	h.detach_cart()
	# Dense transfer uses a short-range side dock, independent of the existing legacy order markers.
	h.cart.global_position=Vector3(18.25,.015,-25.42);h.cart.rotation.y=0.;h.state.cart_position=h.cart.global_position;h.sync(true)
	await physics_frame
	if not check(await action(s,"item:dense",Vector3(17.45,.015,-26.55)) and q.load_id()=="dense","load dense only on cart"):return
	h.cart.global_position=Vector3(23.,.015,-25.42);h.state.cart_position=h.cart.global_position;h.sync(true)
	await physics_frame
	if not check(await action(s,"home_receiver",Vector3(22.15,.015,-26.55),"place") and q.deliveries==1 and q.locations.dense=="receiver","dense receiver transfer"):return
	var invalid: Dictionary=q.snapshot();invalid.locations.bulky="cart"
	if not check(not State.valid(invalid),"invalid size save rejected"):return
	if not check(State.valid(q.snapshot()) and s.save_shift("user://handling_test.ww"),"v4 save"):return
	print("PASS handling: ray interactions, manual/impact, torque correction, belt, load size, gravity, pause, cart drive and dense transfer")
	quit()
