extends SceneTree
# CPU-only benchmark. Does not estimate graphical FPS.
func _initialize():call_deferred("run")
func run():
	var start:=Time.get_ticks_usec()
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame
	var startup:=Time.get_ticks_usec()-start
	g.set_physics_process(false);g.menu.close_menu()
	g.player.position=Vector3(0,.02,-7.)
	var values:Array[float]=[]
	for i in 300:
		await physics_frame
		var t:=Time.get_ticks_usec()
		g._physics_process(1./60.)
		if i>=60:values.append((Time.get_ticks_usec()-t)/1000.)
	values.sort()
	var total:=0.
	for v in values:total+=v
	var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	f.store_string(JSON.stringify({"startup_ms":startup/1000.,"samples":values.size(),"mean_cpu_ms":total/values.size(),"p50_cpu_ms":values[values.size()/2],"p95_cpu_ms":values[int(values.size()*.95)],"p99_cpu_ms":values[int(values.size()*.99)],"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}))
	f.close();quit()
