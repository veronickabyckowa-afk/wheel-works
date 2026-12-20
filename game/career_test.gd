extends SceneTree
const Career=preload("res://career_state.gd")
func _initialize():call_deferred("run")
func check(v:bool,msg:String)->bool:
	if not v:printerr("FAIL career: "+msg);quit(1)
	return v
func action(s:Node,id:String,p:Vector3)->bool:
	s.player.position=p;s.player.rotation=Vector3.ZERO;s.camera.rotation=Vector3.ZERO
	s.camera.look_at(s.career.targets[id].global_position)
	await physics_frame
	await physics_frame
	if s.career.ray()!=id:
		printerr("RAY ",id," != ",s.career.ray()," from ",p);return false
	return s.career.input_action("interact")
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	if s.menu.visible:s.menu.close_menu()
	var c=s.career;var q=c.state
	s.menu.open_menu("home");assert(s.menu.title_label.text=="WHEEL WORKS")
	s.menu.show_tab("profile");assert(s.menu.preview_rig.skeleton.get_bone_count()>=15)
	var mesh_count:=0
	for child in s.menu.preview_rig.get_children():
		if child is MeshInstance3D and child.skin!=null:
			assert(child.skin.get_bind_count()==s.menu.preview_rig.skeleton.get_bone_count())
			mesh_count+=1
	# Jacket, separate hip/waist bridge, two sleeves, two trousers.
	assert(mesh_count==6)
	s.menu.show_tab("intro");assert(s.menu.title_label.text=="21 декабря / 07:45")
	s.menu.close_menu()
	assert(not q.begin("",0) and not q.begin("Аня",5))
	assert(c.start("Аня",2) and q.balance==500 and s.player.position.z>2 and not s.helmet)
	assert(not c.operate("locker"))
	if not check(await action(s,"gate",Vector3(-.9,.015,5.1)) and q.mission==1,"actual gate"):return
	if not check(await action(s,"mentor",Vector3(-2.0,.015,-5.28)) and q.mission==2,"mentor dialogue"):return
	if not check(await action(s,"locker",Vector3(13.15,.015,-17.05)) and q.mission==3 and s.helmet and s.production.state.shield,"locker PPE"):return
	if not check(await action(s,"mentor",Vector3(-2.0,.015,-5.28)) and s.menu.tab=="briefing","briefing interaction"):return
	assert(not c.respond(1) and q.mistakes==1 and q.reputation==2)
	assert(c.respond(0) and c.respond(1) and c.respond(0) and q.mission==4 and q.skills[0]==1)
	s.menu.close_menu()
	for pair in [["metal",Vector3(-2.0,.015,-6.0)],["casting",Vector3(1.42,.015,-4.40)],["assembly",Vector3(2.0,.015,-27.5)],["warehouse",Vector3(14.8,.015,-15.0)]]:
		if not check(await action(s,pair[0],pair[1]),"actual sign "+pair[0]):return
	assert(q.mission==5)
	if not check(await action(s,"kit",Vector3(21.75,.015,-17.4)) and q.kit==1 and c.kit_held.visible,"actual pickup"):return
	assert(s.save_shift("user://career_test.ww"))
	q.reset();assert(s.load_shift("user://career_test.ww") and q.name_text=="Аня" and q.kit==1 and q.appearance==2)
	if not check(await action(s,"receive",Vector3(17.25,.015,-25.5)) and q.mission==6 and q.kit==2,"actual delivery"):return
	assert(c.operate("mentor") and q.mission==6)
	# Real ray pickup, tool-use and return through the main input handler.
	var h=s.handling
	await aim(s,h.item_areas.wrench,Vector3(16.55,.015,-25.40))
	assert(h.ray()=="item:wrench")
	press(s,s.settings.bindings.interact);assert(h.state.held()=="wrench")
	for i in 4:
		var id:="bolt%d"%i
		await aim(s,h.targets[id],Vector3(16.50,.015,h.targets[id].global_position.z))
		assert(h.ray()==id)
		for j in 7:
			press(s,s.settings.bindings.tool_use);h.tick(.25)
	assert(h.state.complete())
	await aim(s,h.targets["home_wrench"],Vector3(16.55,.015,-25.40))
	assert(h.ray()=="home_wrench")
	press(s,s.settings.bindings.place);assert(h.state.held().is_empty())
	if not check(await action(s,"mentor",Vector3(-2.0,.015,-5.28)) and q.mission==7 and q.skills[3]==1,"work accepted"):return
	s.fines=100
	if not check(await action(s,"gate",Vector3(-.9,.015,5.1)) and q.mission==8 and q.paid and q.balance==1600 and q.xp==160,"settlement"):return
	assert(c.operate("gate") and q.balance==1600)
	var clean=Career.new();assert(clean.begin("Тест",0))
	for i in 3:assert(clean.finish())
	for i in [0,1,0]:assert(clean.answer(i))
	for id in Career.SIGNS:assert(clean.sign(id))
	assert(clean.take_kit() and clean.deliver_kit() and clean.finish() and clean.settle(0) and clean.balance==1800)
	# Patrols use real movement, including a wait at the local work post.
	var initial:Vector3=c.workers[4].body.position
	for i in 420:
		await physics_frame
		c.tick(1./60)
	assert(c.workers[4].body.position.distance_to(initial)>.15)
	assert(Career.valid(q.snapshot()) and s.save_shift("user://career_test.ww"))
	var bad:Dictionary=q.snapshot();bad.xp=999;assert(not Career.valid(bad))
	s.menu.show_tab("missions");assert(s.menu.title_label.text=="Журнал заданий")
	s.menu.show_tab("skills");assert(s.menu.title_label.text=="Личное дело / навыки")
	var rig:Node3D=c.workers[1].rig
	var before:Quaternion=rig.skeleton.get_bone_pose_rotation(rig.bones.thighL)
	rig.animate(.2,2.7,"idle")
	assert(before!=rig.skeleton.get_bone_pose_rotation(rig.bones.thighL))
	var old=s.make_snapshot().slice(0,20);old[0]=9
	assert(s.store.valid(old) and s.apply_snapshot(old) and not q.active)
	print("PASS career: 8 missions, ray interactions, real assembly check, quiz, PPE, XP, skills, reputation, wallet, save/migrate, skeleton")
	quit()


func aim(s:Node,target:Node3D,p:Vector3)->void:
	s.player.position=p;s.player.rotation=Vector3.ZERO;s.camera.rotation=Vector3.ZERO;s.camera.look_at(target.global_position)
	await physics_frame
	await physics_frame
func press(s:Node,key:int)->void:
	var event:=InputEventKey.new();event.pressed=true;event.physical_keycode=key;s._unhandled_input(event)

