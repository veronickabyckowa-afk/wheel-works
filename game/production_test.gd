extends SceneTree
const State=preload("res://production_state.gd")
func _initialize():call_deferred("run")
func cast(q:RefCounted,doses:int)->void:
	assert(q.cast_action("prepare","standard",true))
	for j in doses:assert(q.cast_action("dose","standard",true))
	assert(q.cast_action("finish","standard",true))
func oven(q:RefCounted,n:int)->void:
	for id in ["door","load","door","start"]:assert(q.oven_action(n,id))
func finish_oven(q:RefCounted,n:int)->void:
	for id in ["door","unload","door"]:assert(q.oven_action(n,id))
func process_batch(q:RefCounted,doses:int,aligned:bool=true)->void:
	cast(q,doses);cast(q,4)
	oven(q,0);oven(q,1)
	assert(not q.oven_action(0,"door"))
	q.tick(2.);assert(q.oven_action(0,"stop"));assert(q.oven_action(0,"start"))
	q.tick(5.);finish_oven(q,0);finish_oven(q,1)
	assert(not q.press_action("start","b15"))
	q.air_action("on");q.tick(3.)
	for n in 4:
		if aligned or n!=0:assert(q.press_action("align","b15"))
		assert(not q.press_action("start","b20"))
		assert(q.press_action("start","b15"));q.tick(2.)
	for n in 2:assert(q.assembly_action("bush","v15","без кронштейна"))
	for n in 2:assert(q.assembly_action("assemble","v15","без кронштейна"))
	assert(not q.dispatch_action("pack"))
	for n in 2:assert(q.assembly_action("measure","v15","без кронштейна"))
func ray_action(s:Node,id:String,p:Vector3)->bool:
	s.player.position=p;s.player.rotation=Vector3.ZERO;s.camera.rotation=Vector3.ZERO
	s.camera.look_at(s.production.targets[id].global_position)
	await physics_frame
	await physics_frame
	if s.production.ray()!=id:
		printerr("RAY ",id," != ",s.production.ray()," from ",p)
		return false
	return s.production.input_action("interact")
func run():
	var q=State.new()
	assert(not q.cast_action("auto","standard",true))
	assert(not q.cast_action("prepare","rigid",true))
	assert(not q.cast_action("prepare","standard",false))
	process_batch(q,5)
	assert(not q.quality_ok());assert(q.assembly_action("rework","v15","без кронштейна"))
	assert(q.assembly_action("measure","v15","без кронштейна") and q.quality_ok())
	assert(q.dispatch_action("pack") and q.dispatch_action("label") and q.dispatch_action("ship"))
	assert(not q.dispatch_action("ship"))
	q.new_batch();assert(q.auto_unlocked() and not q.coating_unlocked())
	assert(q.cast_action("auto","standard",true))
	q.tick(1.);assert(State.valid(q.snapshot()))
	var restored=State.new();restored.restore(q.snapshot());restored.tick(2.)
	assert(restored.units[0].cast and restored.units[0].fill==100)
	q.new_batch();process_batch(q,2,false)
	assert(q.units[0].defect=="underfill")
	assert(q.assembly_action("scrap","v15","без кронштейна") and q.scrap_count==2 and q.units[0].fill==0)
	process_batch(q,4,false)
	assert(q.units[0].defect=="misaligned")
	assert(q.assembly_action("rework","v15","без кронштейна"))
	assert(q.assembly_action("measure","v15","без кронштейна"))
	assert(q.dispatch_action("pack") and q.dispatch_action("label") and q.dispatch_action("ship"))
	q.new_batch();assert(q.coating_unlocked());q.migrate(7)
	for i in 2:assert(q.assembly_action("bush","v15","поворотный"))
	assert(q.assembly_action("coat","v15","поворотный"))
	assert(not q.assembly_action("assemble","v15","поворотный"))
	q.tick(4.);assert(q.all_flag("coated"))
	assert(q.assembly_action("support","v15","поворотный"));assert(q.assembly_action("support","v15","поворотный"))
	assert(q.assembly_action("assemble","v15","поворотный"))
	var bad=q.snapshot();bad.units[0].bearings=4;assert(not State.valid(bad))
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	var prod=s.production;var st=prod.state
	s.step=3;s.forms.state.mounted=125;s.forms.sync()
	var pos:=Vector3(4.75,.015,-1.7)
	assert(not prod.operate("manual:prepare"))
	st.glasses=false
	assert(not prod.operate("manual:check"))
	st.glasses=true
	assert(await ray_action(s,"manual:check",pos))
	assert(await ray_action(s,"manual:prepare",pos))
	assert(await ray_action(s,"manual:dose",pos))
	assert(s.save_shift("user://production_test.ww"))
	st.reset();assert(s.load_shift("user://production_test.ww") and st.units[0].fill==25 and st.prepared)
	assert(not s.forms.operate("take:125","interact"))
	for id in ["dose","dose","dose","finish","prepare","dose","dose","dose","dose","finish"]:
		assert(prod.operate("manual:"+id))
	assert(s.step==4 and not prod.operate("oven0:check"))
	st.shield=true
	for n in 2:
		var oven_pos:=Vector3(6.0,.015,-1.55-n*1.85)
		assert(await ray_action(s,"oven%d:check"%n,oven_pos))
		for id in ["door","load","door","start"]:assert(prod.operate("oven%d:"%n+id))
	prod.tick(5.)
	for n in 2:
		for id in ["door","unload","door"]:assert(prod.operate("oven%d:"%n+id))
	assert(s.step==5)
	assert(await ray_action(s,"air:check",Vector3(2.35,.015,-32.8)))
	assert(prod.operate("air:on"));prod.tick(3.)
	assert(s.step==6)
	assert(await ray_action(s,"press:check",Vector3(4.2,.015,-30.5)))
	for n in 4:
		assert(prod.operate("press:align"));assert(prod.operate("press:start"));prod.tick(2.)
	assert(s.step==7)
	assert(await ray_action(s,"assembly:check",Vector3(5.1,.015,-27.5)))
	for id in ["bush","bush","assemble","assemble","measure","measure"]:assert(prod.operate("assembly:"+id))
	assert(s.step==8)
	assert(await ray_action(s,"dispatch:check",Vector3(-5.5,.015,-3.6)))
	for id in ["pack","label","ship"]:assert(prod.operate("dispatch:"+id))
	assert(s.step==9 and st.shipments==1 and not s.choose_product("w80"))
	s.advance();assert(s.step==0 and st.auto_unlocked())
	s.step=3
	assert(await ray_action(s,"auto:check",Vector3(4.0,.015,-22.2)))
	assert(prod.operate("auto:auto"));prod.tick(3.)
	assert(st.units[0].cast and st.units[0].fill==100)
	s.menu.show_tab("orders")
	assert(s.menu.title_label.text=="Производственный заказ")
	assert(await ray_action(s,"stack:take",Vector3(23.1,.015,-26.55)))
	assert(st.stack_load)
	assert(prod.operate("stack:raise"))
	s.player.position=Vector3(24.8,.015,-25.45)
	await physics_frame
	await physics_frame
	assert(prod.operate("stack:move"))
	for i in 120:
		await physics_frame
		prod.tick(1./60)
	assert(st.stack_dock<.98 and prod.stack_motion==0.)
	s.player.position=Vector3(23.1,.015,-26.55)
	await physics_frame
	await physics_frame
	assert(prod.operate("stack:move"))
	for i in 120:
		await physics_frame
		prod.tick(1./60)
	assert(st.stack_dock>.98)
	assert(prod.operate("stack:lower"));assert(prod.operate("stack:drop") and st.stack_delivered)
	print("PASS production: full batch, PPE, ray controls, saves, defects, rework, scrap, auto, coating, stacker")
	quit()
