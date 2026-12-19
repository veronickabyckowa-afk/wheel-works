extends SceneTree
func _initialize():call_deferred("run")
func check(v: bool,msg: String) -> bool:
	if not v:printerr("FAIL saw "+msg);quit(1)
	return v
func action(s: Node,id: String) -> bool:
	var a: Area3D=s.saw.targets[id]
	s.player.position=Vector3(.32,.015,a.global_position.z)
	s.player.rotation=Vector3.ZERO;s.camera.rotation=Vector3.ZERO
	s.camera.look_at(a.global_position,Vector3.UP)
	await physics_frame
	await physics_frame
	if s.saw.ray()!=id:printerr("Ray ",id," got ",s.saw.ray());return false
	return s.saw.input_action("interact")
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	if s.menu.visible:s.menu.close_menu()
	var saw=s.saw;var q=saw.state
	if "read" in OS.get_cmdline_user_args():
		if not check(s.load_shift("user://saw_test.ww") and q.running and q.time>0 and q.loaded and q.closed,"mid-cycle save restores"):return
		saw.tick(5.)
		if not check(q.ready and not q.running and saw.offcut.visible,"resume finishes"):return
		if not check(await action(s,"guard") and await action(s,"unload") and s.step==1 and q.total==1,"ray output advances actual order"):return
		var old=s.make_snapshot().slice(0,15);old[0]=4
		if not check(s.store.write("user://saw_v4.ww",old) and s.load_shift("user://saw_v4.ww") and q.total==0,"v4 migration"):return
		print("PASS saw: saved running cycle, resumed, unloaded; old version migrates");quit();return
	if not check(s.lathe_detail.groups.size()==3 and s.spindle.get_parent()==s.lathe_detail.groups[0] and s.spindle.get_child_count()>10,"three scaled 16K20 models retain spindle"):return
	for group in s.lathe_detail.groups:
		if not check(group.get_child_count()>250,"detailed model"):return
	if not check(s.choose_product("f200"),"choose matching order"):return
	q.length_index=1;saw.sync()
	if not check(await action(s,"start") and not q.running,"empty start rejects"):return
	if not check(await action(s,"load") and q.loaded and saw.stock.visible,"physical feed"):return
	if not check(await action(s,"length") and q.length_index==2,"length choice"):return
	if not check(await action(s,"start") and not q.running,"open guard blocks"):return
	if not check(await action(s,"guard") and q.closed,"guard closed"):return
	s.helmet=false
	if not check(await action(s,"start") and not q.running,"helmet gate"):return
	s.helmet=true
	if not check(await action(s,"start") and q.running,"start cycle"):return
	saw.tick(1.2)
	if not check(saw.head.position.y<1.3 and not q.action("guard") and not q.action("length"),"moving head and cycle interlocks"):return
	if not check(await action(s,"stop") and not q.running and not q.ready and q.loaded,"stop with no output"):return
	if not check(await action(s,"start") and q.running,"restart"):return
	saw.tick(2.)
	if not check(s.save_shift("user://saw_test.ww"),"save running state"):return
	print("PASS saw physical panel, stock, length, guard, helmet, head, stop, restart");quit()
