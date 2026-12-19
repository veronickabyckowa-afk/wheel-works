extends SceneTree
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("FAIL art: "+msg);quit(1)
	return ok
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame;await physics_frame;s.set_physics_process(false)
	var a=s.art;var c=s.career
	if not check(c.workers.size()==9 and c.JOBS.size()==9,"staff roster"):return
	if not check(a.cache.size()>8 and a.wear.size()==9 and a.task_lights.size()==11 and a.emitters.size()>=18,"materials, wear, lighting and audio"):return
	for m in a.cache.values():
		if not check(m.albedo_texture!=null and m.normal_enabled,"surface maps"):return
	for i in [0,1,2,3,4,5,7,8]:
		var path:Array[Vector3]=c.staff_path(i,c.BREAK_DEST[i])
		print("Route ",i," len ",path.size())
		if not check(not path.is_empty(),"break route "+str(i)):return
	s.metal.state.machines.weld.running=true;a.tick(.1)
	if not check(a.fx.weld.visible and a.emitters.weld.stream is AudioStreamWAV,"active weld"):return
	s.metal.state.machines.weld.running=false;a.tick(.1)
	if not check(not a.fx.weld.visible,"idle weld"):return
	s.facility.state.power=false;a.tick(.1)
	if not check(a.task_lights[0].light_energy==0.,"light cut"):return
	print("PASS art: roster, routes, surface maps, wear, task lights, spatial audio and effects");quit()
