extends SceneTree
func _initialize():call_deferred("run")
func check(v:bool,msg:String)->bool:
	if not v:printerr("FAIL prep "+msg);quit(1)
	return v
func action(s:Node,id:String)->bool:
	var a:Area3D=s.prep.targets[id]
	s.player.position=Vector3(4.15,.015,-10.98);s.player.rotation=Vector3.ZERO;s.camera.rotation=Vector3.ZERO;s.camera.look_at(a.global_position,Vector3.UP)
	await physics_frame
	await physics_frame
	if s.prep.ray()!=id:printerr("Ray prep ",id," != ",s.prep.ray());return false
	return s.prep.input_action("interact")
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	if s.menu.visible:s.menu.close_menu()
	var p=s.prep;var q=p.state
	if not check(await action(s,"door") and q.door_open and absf(p.door.rotation.y)>1.3,"open cabinet by camera ray"):return
	if not check(await action(s,"load") and not q.loaded,"requires turned hub"):return
	s.step=2
	if not check(await action(s,"load") and q.loaded and p.hub.visible and p.raw.visible,"load raw hub"):return
	if not check(await action(s,"start") and not q.running,"open cabinet interlock"):return
	if not check(await action(s,"door") and not q.door_open,"close"):return
	if not check(await action(s,"start") and q.running,"start cycle"):return
	p.tick(1.0)
	if not check(not q.action("door") and q.progress>.2,"blocked door while running"):return
	if not check(await action(s,"stop") and not q.running and q.loaded and not q.ready,"stop aborts"):return
	if not check(await action(s,"start") and q.running,"restart"):return
	p.tick(1.5)
	if not check(s.save_shift("user://prep_test.ww"),"snapshot running preparation"):return
	p.reset()
	if not check(s.load_shift("user://prep_test.ww") and q.running and q.progress>.3,"restore progress"):return
	p.tick(5.)
	if not check(q.ready and p.clean.visible and not p.raw.visible,"prepared geometry"):return
	if not check(await action(s,"door") and await action(s,"unload") and q.total==1 and s.step==3,"unload prepared hub advances order"):return
	var old=s.make_snapshot().slice(0,18);old[0]=7
	if not check(s.store.write("user://prep_v7.ww",old) and s.load_shift("user://prep_v7.ww") and q.total==0,"old migration"):return
	print("PASS prep: ray panel, turned blank gate, door, cycle, abort, raw/clean hub, snapshot and order")
	quit()
