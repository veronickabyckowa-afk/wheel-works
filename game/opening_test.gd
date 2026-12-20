extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame
	var menu=g.menu;var o=menu.opening
	menu.open_menu("home")
	var before=g.session.minutes
	o.play(true)
	assert(o.cam.current and not menu.center.visible and not menu.title_screen.visible)
	o.toggle();o.advance(9.);assert(o.shot==0 and o.elapsed==0.)
	o.toggle()
	for i in 5:
		assert(o.shot==i and not o.line.text.is_empty())
		o.advance(.21);o.advance(6.)
	assert(not o.visible and g.camera.current and menu.tab=="home" and not g.career.state.active)
	assert(g.session.minutes==before)
	g.career.start("Анна",1);menu.show_tab("intro");o.play(false)
	menu.back();assert(not menu.visible and g.camera.current)
	g.set_physics_process(false)
	g.player.position+=-g.player.transform.basis.z*1.93
	await physics_frame;await physics_frame
	assert(g.career.ray()=="gate")
	var click:=InputEventKey.new();click.physical_keycode=g.settings.bindings.interact;click.pressed=true
	g._unhandled_input(click);assert(g.career.state.mission==1)
	print("PASS opening: five shots, paused, replay, skip, camera restored, gate reached from spawn.")
	quit()
