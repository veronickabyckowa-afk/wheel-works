extends SceneTree
const State = preload("res://practice_state.gd")
func _initialize():call_deferred("run")
func require(condition: bool,message: String) -> bool:
	if not condition:printerr("FAIL: "+message);quit(1)
	return condition
func aim(s: Node,target: Area3D, x: float=-6.85) -> void:
	var p:=target.global_position
	s.player.position=Vector3(x,.015,p.z)
	s.player.rotation=Vector3.ZERO
	s.camera.rotation=Vector3.ZERO
	s.camera.look_at(p,Vector3.UP)
	await physics_frame
	await physics_frame
func action(s: Node,area: Area3D,verb: String="interact") -> bool:
	await aim(s,area)
	var expected:=str(area.get_meta("target"))
	var got: String=s.practice.ray_target()
	if got!=expected:
		printerr("Ray mismatch ",expected," got ",got," at ",area.global_position)
		return false
	var result: bool=s.practice.input_action(verb)
	# settle moving cabinets/guards, collider transforms and sync item parents
	for i in 12:s.practice.sync(false,.1)
	await physics_frame
	await physics_frame
	return result
func run():
	var s=load("res://Main.tscn").instantiate()
	root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	if s.menu.visible:s.menu.close_menu()
	var b=s.practice
	var q=b.state
	if "read" in OS.get_cmdline_user_args():
		if not require(s.load_shift("user://practice_test.ww"),"v3 snapshot loads after restart"):return
		if not require(q.held()=="caliper" and q.clamped and q.at("fixture")=="hub" and q.at("holder")=="tool_b" and is_equal_approx(q.measurement,180.) and q.completed==1 and q.drawer_open,"practice state preserved"):return
		if not require(b.items.caliper.get_parent()==b.held_anchor and b.gloves[1].visible,"held mesh restored"):return
		b.reset()
		if not require(q.held()=="" and q.at("home_hub")=="hub" and not q.clamped and q.completed==0,"restart clears practice"):return
		var old=s.make_snapshot().slice(0,13);old[0]=2
		if not require(s.store.write("user://practice_v2.ww",old),"v2 fixture"):return
		q.take("hub")
		if not require(s.load_shift("user://practice_v2.ww") and q.held()=="" and q.at("home_hub")=="hub","0.6 snapshot migrates without losing old state"):return
		print("PASS practice v3 restart/restore and v2 migration")
		quit();return
	# Verify a collision-aware route from the entrance through the existing aisle, not just teleporting.
	for destination in [Vector3(0,0,-6.02),Vector3(-6.85,0,-6.02)]:
		for frame in 400:
			await physics_frame
			var offset: Vector3=destination-s.player.position;offset.y=0
			if offset.length()<.05:break
			s.player.velocity=offset.normalized()*2.5+Vector3.DOWN*.2
			s.player.move_and_slide()
			if frame==399:
				printerr("FAIL: route to practice bench blocked at ",s.player.position);quit(1);return
	# 04.01: approach from aisle and aim through real camera rays, pickup and park on surface.
	await aim(s,b.item_targets.hub)
	if not require(b.ray_target()=="item:hub","ray selects hub"):return
	var ev:=InputEventKey.new();ev.pressed=true;ev.physical_keycode=s.settings.bindings.interact
	s._unhandled_input(ev)
	if not require(q.held()=="hub","live key dispatch picks hub"):return
	if not require(q.held()=="hub" and b.items.hub.get_parent()==b.held_anchor and b.item_targets.hub.collision_layer==0,"held mesh parent and collision"):return
	if not require(await action(s,b.targets.pad_a,"place") and q.at("pad_a")=="hub","ray place on free pad"):return
	if not require(b.items.hub.get_parent()==b.anchors.pad_a,"world placement mesh"):return
	# 04.03: rotate held object, exit view and later return to home.
	if not require(await action(s,b.item_targets.hub),"pick hub again"):return
	if not require(b.input_action("rotate_item") and b.inspecting,"inspect mode"):return
	b.rotate_inspection(Vector2(70,25))
	if not require(absf(b.held_anchor.rotation.y)>.2 and absf(b.held_anchor.rotation.x)>.1,"two-axis physical rotation"):return
	if not require(b.input_action("rotate_item") and not b.inspecting,"exit inspection"):return
	if not require(await action(s,b.targets.home_hub,"place"),"return hub"):return
	# 04.04/04.02: closed storage denies access, open cabinet moves door and enables heavy carry.
	if not require(not q.take("large") and not q.take("tool_b"),"closed storage denies pickup"):return
	if not require(await action(s,b.targets.cabinet) and q.cabinet_open and absf(b.cabinet.rotation.y)>1.3,"cabinet door rotates"):return
	if not require(await action(s,b.item_targets.large) and q.heavy() and b.gloves[0].visible and b.gloves[1].visible,"two-handed large part"):return
	if not require(not q.take("hub") and not q.place("pad_a") and not b.operate("drawer"),"two hands occupied and incompatible pad rejects"):return
	Input.action_press("ww_move_forward")
	Input.action_press("ww_sprint")
	s._physics_process(.016)
	Input.action_release("ww_move_forward")
	Input.action_release("ww_sprint")
	if not require(Vector2(s.player.velocity.x,s.player.velocity.z).length()<=1.51,"heavy load prevents sprint"):return
	if not require(await action(s,b.targets.pad_b,"place") and q.at("pad_b")=="large","large part parking"):return
	if not require(await action(s,b.targets.drawer) and q.drawer_open and b.drawer.position.z>.27,"drawer slides"):return
	# 04.05/07: take first holder from wall, install, release, replace from drawer.
	if not require(await action(s,b.item_targets.tool_a),"tool from wall stand"):return
	if not require(await action(s,b.targets.holder,"place") and q.at("holder")=="tool_a","install tooling A"):return
	if not require(await action(s,b.item_targets.tool_a) and await action(s,b.targets.home_tool_a,"place"),"remove and return tooling A"):return
	if not require(await action(s,b.item_targets.tool_b) and await action(s,b.targets.holder,"place") and q.at("holder")=="tool_b","install tooling B from drawer"):return
	# 04.06/08: loose part is not clamped; start rejects, clamp presses and secures, guard closes.
	if not require(await action(s,b.item_targets.hub) and await action(s,b.targets.fixture,"place"),"install workpiece"):return
	if not require(not b.operate("start") and q.cycle==0,"start interlock"):return
	if not require(await action(s,b.targets.clamp) and q.clamped and not q.can_take("hub"),"clamp holds workpiece"):return
	# 04.09: real handwheel rotates two turns over feed range and moves the carriage.
	await aim(s,b.targets.wheel)
	if not require(b.ray_target()=="wheel","handwheel is accessible"):return
	var previous=b.carriage.position.x
	Input.action_press("ww_wheel_right")
	for i in 15:b.tick(.1)
	Input.action_release("ww_wheel_right")
	if not require(q.feed>.5 and b.carriage.position.x<previous-.04 and absf(b.wheel.rotation.z)>5,"wheel drives carriage geometry"):return
	if not require(await action(s,b.targets.guard) and q.guard_closed,"close guard"):return
	if not require(await action(s,b.targets.start) and q.cycle>0,"physical start button"):return
	var previous_angle=b.chuck.rotation.y
	b.tick(.15)
	if not require(not is_equal_approx(previous_angle,b.chuck.rotation.y) and not q.turn(.1) and not q.toggle_guard(),"spindle moves, interlocks active"):return
	if not require(await action(s,b.targets.stop) and q.cycle==0 and q.completed==0,"physical stop interrupts"):return
	if not require(await action(s,b.targets.start),"restart cycle"):return
	b.tick(3.1)
	if not require(q.completed==1 and q.cycle==0,"cycle completed"):return
	if not require(await action(s,b.targets.guard) and not q.guard_closed,"guard opens after stop"):return
	# 04.10: instrument, jaw motion and measurement from dimension metadata.
	if not require(await action(s,b.item_targets.caliper),"pickup caliper"):return
	if not require(await action(s,b.item_targets.large,"measure") and is_equal_approx(q.measurement,320.) and b.caliper_slide.position.x>.12,"measure large diameter"):return
	if not require(await action(s,b.item_targets.hub,"measure") and is_equal_approx(q.measurement,180.) and b.caliper_slide.position.x<.01,"measure small diameter"):return
	# Occlusion and reach: no interaction through the hall or from an arbitrary distance.
	s.player.position=Vector3(0,.02,-1)
	s.camera.look_at(b.item_targets.hub.global_position,Vector3.UP)
	await physics_frame
	if not require(b.ray_target()=="" and not b.input_action("interact"),"distance gate"):return
	if not require(State.valid(q.snapshot()) and s.save_shift("user://practice_test.ww"),"save training state"):return
	var invalid=q.snapshot();invalid.locations.large="fixture"
	if not require(not State.valid(invalid),"invalid duplicate/ incompatible mount rejected"):return
	print("PASS 04.01-04.10: camera ray pickup, placement, two grips, inspection, storage, stand, clamp, tooling, buttons, handwheel, measurement and reach")
	quit()
