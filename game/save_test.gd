extends SceneTree
func _initialize():call_deferred("run")
func run():
	var s=load("res://Main.tscn").instantiate()
	root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	s.save_path="user://test_0106.ww"
	if "write" in OS.get_cmdline_user_args():
		s.player.position=Vector3(-6.2,.02,-6.6)
		s.step=1
		s.helmet=false
		s.advance()
		s.yaw=1.2
		assert(s.save_shift())
		s.update_shift(1.25)
		assert(s.save_shift())
		print("PASS WRITE")
	else:
		assert(s.load_shift())
		assert(s.step==1 and s.busy==2.75 and not s.helmet and s.fines==100 and s.penalized)
		assert(s.player.position.distance_to(Vector3(-6.2,.02,-6.6))<.001 and is_equal_approx(s.player.rotation.y,1.2))
		s.update_shift(3)
		assert(s.step==2 and s.fines==100)
		var bad=FileAccess.open(s.save_path,FileAccess.WRITE)
		bad.store_string("broken".repeat(12))
		bad.close()
		assert(not s.load_shift() and s.step==2)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(s.save_path))
		assert(not s.load_shift())
		print("PASS READ")
	quit()
