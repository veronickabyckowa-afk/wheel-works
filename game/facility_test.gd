extends SceneTree
const Business=preload("res://expansion_state.gd")
const Needs=preload("res://facility_state.gd")
const Production=preload("res://production_state.gd")
func _initialize():call_deferred("run")
func check(ok:bool,message:String)->bool:
	if not ok:printerr("FAIL facility: "+message);quit(1)
	return ok
func clear(s:Node,p:Vector2)->bool:
	var shape:=BoxShape3D.new();shape.size=Vector3(.59,1.66,.59)
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,.86,p.y));q.collision_mask=1|4|8;q.exclude=[s.player.get_rid()]
	return s.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func accessible(s:Node,a:Vector2,b:Vector2,lo:Vector2,hi:Vector2)->bool:
	var start:=Vector2i((a*4).round());var goal:=Vector2i((b*4).round());var todo:Array[Vector2i]=[start];var visited:Dictionary={start:true};var i:=0
	while i<todo.size():
		var c:=todo[i];i+=1
		if c==goal:return true
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n:Vector2i=c+delta;var p:=Vector2(n)*.25
			if visited.has(n) or p.x<lo.x or p.x>hi.x or p.y<lo.y or p.y>hi.y:continue
			visited[n]=true
			if clear(s,p):todo.append(n)
	return false
func ray(s:Node,id:String,p:Vector3,post:bool=false)->bool:
	s.player.position=p;s.player.rotation=Vector3.ZERO;s.camera.rotation=Vector3.ZERO
	var t:Node3D=s.production.targets[id] if post else s.facility.targets[id]
	s.camera.look_at(t.global_position)
	await physics_frame
	await physics_frame
	var got:String=s.production.ray() if post else s.facility.ray()
	if got!=id:printerr("RAY ",id," != ",got," at ",p);return false
	return true
func contract(b:RefCounted,id:String)->bool:
	if not b.accept(id):return false
	for m in b.RECIPE[id]:
		if not b.action(m,"check",true,true) or not b.action(m,"load",true,true):return false
		if b.action(m,"start",true,true):return false
		for i in 3:
			if b.machines[m].program==b.RECIPE.keys().find(id):break
			b.action(m,"program",true,true)
		if not b.action(m,"secure",true,true) or not b.action(m,"start",true,true):return false
		b.tick(10.,0.)
		if not b.action(m,"unload",true,true):return false
	return b.ship()
func run():
	var b:=Business.new();var n:=Needs.new()
	if not check(not b.buy("dip") and not b.accept("heavy"),"lease restriction"):return
	if not check(b.lease(0) and b.buy("dip") and b.buy("cnc_lathe") and b.buy("cnc_mill") and b.buy("laser"),"purchase by budget"):return
	if not check(b.order("electrode",5,0.,true) and b.order("steel",2,0.,false),"supply orders"):return
	b.tick(0.,29.);if not check(b.stock.electrode==6 and b.stock.steel==8,"not early"):return
	b.tick(0.,30.);if not check(b.stock.electrode==11 and b.stock.steel==8,"express arrival"):return
	b.tick(0.,120.);if not check(b.stock.steel==10 and b.deliveries.is_empty(),"normal arrival"):return
	for id in ["precision","heavy","plate"]:
		if not check(contract(b,id),"whole contract "+id):return
	if not check(b.contracts_done==3 and b.last_cost==305 and b.last_profit==3595,"margin and direct costs"):return
	if not check(b.action("edm","service",true,true) and b.repairs==160 and b.machines.edm.wear==0,"wear service"):return
	b.sync_shipments(1);b.sync_shipments(1)
	if not check(b.shipment_base==1 and b.last_profit==1350 and Business.valid(b.snapshot()),"ledger balance"):return
	if not check(b.rent_tick(7) and b.rent_day==7,"lease renewal"):return
	n.food=40.;n.water=30.;n.energy=40.
	if not check(not n.vending("snack",49) and n.vending("snack",50) and n.food==75. and n.drink() and n.water==70.,"needs and personal spend"):return
	n.water_servings=0;var water:int=b.stock.water
	if not check(n.refill(b) and b.stock.water==water-1 and n.water_servings==10,"company supplied water"):return
	n.resting=true;n.tick(10.,0.,false,true)
	if not check(n.energy>40. and Needs.valid(n.snapshot()),"rest and validation"):return
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame;await physics_frame;s.set_physics_process(false)
	var f=s.facility
	f.state.power=false
	if not check(not s.saw.operate("start") and not s.prep.operate("start"),"power interlock"):return
	f.state.power=true
	if not check(not f.toggle_door("annex"),"physical annex locked"):return
	f.business.restore(b.snapshot());f.sync()
	if not check(f.toggle_door("annex"),"lease unlocks door"):return
	await physics_frame;await physics_frame
	if not check(accessible(s,Vector2(24.75,-14),Vector2(31,-14),Vector2(24,-19),Vector2(36.5,-8.5)),"annex reachable"):return
	for id in f.POSTS:
		var p:Vector3=f.POSTS[id];p.y=.015;p.z+=-1.10 if id in ["cnc_mill","laser"] else 1.10
		if not check(clear(s,Vector2(p.x,p.z)) and await ray(s,id,p),"machine approach "+id):return
		if not check(f.input_action("interact") and s.menu.tab=="advanced","machine menu "+id):return
		s.menu.close_menu()
	for pair in [["cooler",Vector3(6.7,.015,-16.22)],["vending",Vector3(12.85,.015,-12.1)],["sink",Vector3(12.65,.015,-9.5)],["shower",Vector3(12.8,.015,-10.0)]]:
		if not check(await ray(s,pair[0],pair[1]),"facility ray "+pair[0]):return
	if not check(accessible(s,Vector2(9.75,-13.75),Vector2(11.75,-9.5),Vector2(9.35,-14),Vector2(13.7,-8)),"restroom reachable"):return
	var q=s.production.state;s.step=4;q.migrate(4);q.shield=true;s.catalog.select_product("f200")
	for i in [0,2]:
		if not check(s.production.operate("oven%d:check"%i) and s.production.operate("oven%d:door"%i) and not s.production.operate("oven%d:load"%i) and s.production.operate("oven%d:door"%i),"oven size gate"):return
	if not check(await ray(s,"oven2:check",Vector3(6.76,.015,-5.4),true),"medium ray"):return
	if not check(await ray(s,"oven3:check",Vector3(7.46,.015,-8.6),true),"large ray"):return
	if not check(s.production.operate("oven3:check"),"large check"):return
	for i in 2:
		for verb in ["door","load","door","start"]:
			if not check(s.production.operate("oven3:"+verb),"large oven "+verb):return
		s.production.tick(7.)
		for verb in ["door","unload","door"]:
			if not check(s.production.operate("oven3:"+verb),"large oven "+verb):return
	if not check(s.step==5,"two large wheels"):return
	s.step=4;q.migrate(4);q.shield=true;s.catalog.select_product("f160")
	if not check(s.job_point().title=="Средняя печь","medium waypoint"):return
	if not check(s.production.operate("oven0:check") and s.production.operate("oven0:door") and not s.production.operate("oven0:load") and s.production.operate("oven0:door"),"medium size gate"):return
	if not check(s.production.operate("oven2:check"),"medium check"):return
	for verb in ["door","load","door","start"]:
		if not check(s.production.operate("oven2:"+verb),"medium "+verb):return
	if not check(s.production.operate("oven3:check"),"large check parallel"):return
	for verb in ["door","load","door","start"]:
		if not check(s.production.operate("oven3:"+verb),"parallel "+verb):return
	s.production.tick(6.)
	if not check(not q.ovens[2].running and q.ovens[3].running,"independent durations"):return
	for verb in ["door","unload","door"]:
		if not check(s.production.operate("oven2:"+verb),"medium unload "+verb):return
	s.production.tick(1.)
	for verb in ["door","unload","door"]:
		if not check(s.production.operate("oven3:"+verb),"parallel unload "+verb):return
	if not check(s.step==5,"parallel batch"):return
	var legacy=q.snapshot();legacy.ovens=legacy.ovens.slice(0,2)
	if not check(Production.valid(legacy),"old ovens snapshot"):return
	q.restore(legacy)
	if not check(q.ovens.size()==4,"oven migration"):return
	s.career.state.begin("Тест",0)
	f.state.restore(n.snapshot())
	if not check(s.save_shift("user://facility_test.ww"),"save facility"):return
	f.reset()
	if not check(s.load_shift("user://facility_test.ww") and f.business.contracts_done==3 and f.state.spent==50 and f.business.rented,"restore facility"):return
	print("PASS facility: six machines, three contracts, stock, costs, rent, doors, needs, ovens, rays and persistence")
	quit()
