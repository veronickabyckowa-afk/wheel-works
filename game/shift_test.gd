extends SceneTree
func _initialize():call_deferred("run")
func key(s,k):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.physical_keycode=k
	s._unhandled_input(ev)
func run():
	var s=load("res://Main.tscn").instantiate()
	root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	print(s.people.size()," crew, spindle parts ",s.spindle.get_child_count())
	assert(s.people.size()==9 and s.spindle.get_child_count()>=18)
	s.player.position=Vector3(-6.2,.02,-6.6)
	key(s,KEY_H)
	for tick in 200:s.update_shift(.02)
	assert(s.fines==100)
	key(s,KEY_H)
	s.step=1
	key(s,KEY_F)
	assert(s.menu.visible and s.menu.tab=="metal" and not s.menu.nav.visible)
	for step in ["check","load","secure","start"]:
		assert(s.metal.next_action("lathe")==step)
		s.menu.body.get_child(3).pressed.emit()
	s.metal.tick(.1)
	assert(s.metal.state.machines.lathe.running and s.spindle.rotation.x!=0)
	key(s,KEY_E)
	assert(s.end_screen.visible)
	key(s,KEY_R)
	assert(s.step==0 and s.helmet and s.fines==0 and not s.end_screen.visible and s.busy==0)
	print("PASS")
	quit()
