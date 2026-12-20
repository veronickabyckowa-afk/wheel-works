extends SceneTree
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("FAIL optimization: "+msg);quit(1)
	return ok
func run():
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame;g.set_physics_process(false)
	var f=g.facility;var c=g.career
	for id in f.machine_groups:
		if not check(f.machine_colliders[id]==f.machine_groups[id].find_children("*","StaticBody3D",true,false),"collider cache "+id):return
	var b=f.business
	b.lease(0);b.buy("dip");f.sync()
	if not check(f.machine_groups.dip.visible and f.targets.dip.collision_layer==2,"install visibility"):return
	for collider in f.machine_colliders.dip:
		if not check(collider.collision_layer==1,"install collision"):return
	b.machines.dip.program=2;f.sync()
	if not check(f.displays.dip.text=="ПРОГ. 3","display changes"):return
	b.reset();f.sync()
	for collider in f.machine_colliders.dip:
		if not check(collider.collision_layer==0,"reset collision"):return
	g.player.position=c.workers[0].body.position+Vector3(0,0,1)
	c.tick(1./60.);c.tick(1./60.)
	if not check(c.workers[0].anim_dt==0.,"near pose full rate"):return
	g.player.position=Vector3(100,0,100)
	for w in c.workers:w.anim_dt=0.
	c.tick(1./60.)
	if not check(c.workers[0].anim_dt>0.,"far pose deferred"):return
	for i in 3:c.tick(1./60.)
	if not check(c.workers[0].anim_dt==0.,"far pose at 15 Hz"):return
	c.reset()
	if not check(c.workers[0].anim_dt==0.,"animation reset"):return
	print("PASS optimization: cached collisions, install/reset, labels, near/far animation cadence and reset");quit()
