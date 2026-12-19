extends SceneTree
func _initialize():call_deferred("run")
func check(v:bool,msg:String)->bool:
	if not v:printerr("FAIL forms "+msg);quit(1)
	return v
func action(s:Node,id:String,p:Vector3,verb:String)->bool:
	var a:Area3D=s.forms.targets[id]
	s.player.position=p;s.player.rotation=Vector3.ZERO;s.camera.rotation=Vector3.ZERO;s.camera.look_at(a.global_position,Vector3.UP)
	await physics_frame
	await physics_frame
	if s.forms.ray()!=id:printerr("Form ray ",id," != ",s.forms.ray()," from ",p);return false
	return s.forms.input_action(verb)
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	if s.menu.visible:s.menu.close_menu()
	var f=s.forms;var q=f.state
	if not check(s.choose_product("w125"),"select order"):return
	var p:=Vector3(5.3,.015,-5.7)
	if not check(await action(s,"take:100",p,"interact") and q.held==100 and f.game.practice.rig.hands[0].visible,"take actual mold by ray"):return
	if not check(await action(s,"mount",Vector3(6.5,.015,-3.45),"place") and q.mounted==100 and not f.matches_order(),"wrong form mounts but fails order"):return
	s.step=3;s.advance()
	if not check(s.step==3,"wrong diameter prevents pouring"):return
	if not check(await action(s,"take:100",Vector3(6.5,.015,-3.45),"interact") and q.held==100 and q.mounted==0,"remove mismatched mold"):return
	if not check(await action(s,"home:100",p,"place") and q.held==0,"return mold to original shelf"):return
	if not check(await action(s,"take:125",p,"interact") and q.held==125,"correct mold by ray"):return
	if not check(s.save_shift("user://form_test.ww"),"save carried mold"):return
	q.reset()
	if not check(s.load_shift("user://form_test.ww") and q.held==125,"restore carried mold"):return
	if not check(await action(s,"mount",Vector3(6.5,.015,-3.45),"place") and q.mounted==125 and f.matches_order(),"mount compatible diameter"):return
	s.advance()
	if not check(s.step==3,"F cannot skip production"):return
	for id in ["check","prepare","dose","dose","dose","dose","finish","prepare","dose","dose","dose","dose","finish"]:
		if not check(s.production.operate("manual:"+id),"manual "+id):return
	if not check(s.step==4,"finished casting advances stage"):return
	var old=s.make_snapshot().slice(0,17);old[0]=6
	if not check(s.store.write("user://form_v6.ww",old) and s.load_shift("user://form_v6.ww") and q.mounted==0,"v6 migration"):return
	print("PASS forms: ray shelf selection, carried geometry, mount, mismatch rejection, return and save")
	quit()
