extends SceneTree
const L=preload("res://logistics_state.gd")
const U=preload("res://upgrade_state.gd")
const E=preload("res://expansion_state.gd")
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("FAIL logistics: "+msg);quit(1)
	return ok
func run():
	var b:=E.new();var l:=L.new();var u:=U.new()
	if not check(not l.expand(b) and b.lease(0) and l.expand(b),"rental and expansion"):return
	if not check(not l.buy(b,"forklift",0) and l.buy(b,"jack",0) and not l.buy(b,"stacker",0) and l.buy(b,"stacker",1) and l.buy(b,"forklift",2),"vehicle purchase gates"):return
	if not check(l.order(2),"heavy work order"):return
	l.fleet.jack.pos=L.SOURCE+Vector3(0,0,.78);l.fleet.forklift.pos=L.SOURCE+Vector3(0,0,1.02)
	if not check(not l.take("jack") and l.take("forklift"),"load limits and fork alignment"):return
	l.lift_to("forklift",2.5)
	for i in 12:
		if not l.stability("forklift",.1,3.,1.):break
	if not check(l.fleet.forklift.fault and l.incidents==1 and l.injury==1,"overturn"):return
	if not check(l.repair(b,"forklift") and l.cargo=="source" and L.valid(l.snapshot()),"recovery"):return
	if not check(u.buy(b,"tool") and u.buy(b,"lathe") and u.speed("lathe")>1. and not u.buy(b,"robot"),"real upgrades and dependencies"):return
	u.reconcile(b.stock,10.);b.stock.steel+=4;u.reconcile(b.stock,11.);b.stock.steel-=2;u.reconcile(b.stock,12.)
	if not check(u.inbound.steel==4 and u.outbound.steel==2 and U.valid(u.snapshot()),"stock movement audit"):return
	u.wear.saw=100
	if not check(not u.can_work("saw") and not u.service(b,"saw",true) and u.service(b,"saw",false),"wear and stop for service"):return
	u.second_shift=true;var budget:=b.budget
	if not check(u.extra_shift(b,1,1040.) and u.extra_shift(b,1,1050.) and b.budget==budget-600 and not u.extra_shift(b,1,1390.),"second shift paid once"):return
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame;await physics_frame;s.set_physics_process(false)
	var w=s.logistics;var f=s.facility;var st=w.state;var up=s.upgrades
	var initial_in:int=up.state.inbound.steel;var initial_out:int=up.state.outbound.steel
	f.business.change_stock("steel",3);f.business.change_stock("steel",-3)
	if not check(up.state.inbound.steel==initial_in+3 and up.state.outbound.steel==initial_out+3,"same-frame stock audit"):return
	if not check(f.business.lease(0) and st.expand(f.business) and st.buy(f.business,"jack",0,true),"world module purchase"):return
	w.sync();await physics_frame
	if not check(w.gate.collision_layer==0 and w.helper.visible,"gate open and helper"):return
	if not check(st.order(0),"physical order"):return
	st.fleet.jack.pos=L.SOURCE+Vector3(0,0,.78);w.sync()
	s.player.position=st.fleet.jack.pos+Vector3(0,0,.90)
	await physics_frame;await physics_frame
	if not check(w.attach("jack") and st.take("jack"),"mount and take real pallet"):return
	st.lift_to("jack",.16);w.sync()
	await physics_frame;await physics_frame
	var start:Vector3=w.bodies.jack.position
	# rotate on spot, then drive across the bay with actual collision bodies.
	for i in 24:
		w.drive(1./60.,Vector2(1.,0.));await physics_frame
	for i in 180:
		w.drive(1./60.,Vector2(0.,-1.));await physics_frame
	var finish:Vector3=w.bodies.jack.position
	print("VEHICLE ",start," -> ",finish)
	if not check(start.distance_to(finish)>2.0 and finish.x>start.x,"physical driving and turn"):return
	# Position at destination as an isolated fixture to verify unloading, delivery and lift.
	for i in 25:
		w.drive(1./60.,Vector2.ZERO);await physics_frame
	for i in 24:
		w.drive(1./60.,Vector2(-1.,0.));await physics_frame
	for i in 47:
		w.drive(1./60.,Vector2(0.,-1.));await physics_frame
	for i in 25:
		w.drive(1./60.,Vector2.ZERO);await physics_frame
	print("DOCK ",st.aim("jack")," target ",L.DEST)
	st.lift_to("jack",-.16);w.sync()
	if not check(st.drop("jack") and st.command_platform(true),"unload into cargo platform"):return
	var stock:int=f.business.stock.steel
	w.tick(6.)
	if not check(st.delivered==1 and st.cargo=="delivered" and f.business.stock.steel==stock+2,"actual lift and receipt"):return
	if not check(st.command_platform(false),"lower lift"):return
	w.tick(6.);w.force_detach()
	# Controlled collision against the south wall: no passage through the wall.
	st.fleet.jack.pos=Vector3(39.2,.02,-19.05);st.fleet.jack.yaw=0.;w.sync()
	s.player.position=st.fleet.jack.pos+Vector3(0,0,.90)
	await physics_frame;await physics_frame
	if not check(w.attach("jack"),"reattach for collision test"):return
	for i in 45:
		w.drive(1./60.,Vector2(0.,-1.));await physics_frame
	if not check(st.collisions>0 and w.bodies.jack.position.z> -19.55,"wall collision and fine"):return
	w.force_detach()
	if not check(up.state.buy(f.business,"table"),"hydraulic table purchase"):return
	w.sync();s.forms.state.held=200;s.forms.sync()
	if not check(w.table_action("place") and st.table_form==200 and s.forms.state.held==0,"load mold on table"):return
	var mid:Array=s.make_snapshot()
	if not check(s.store.valid(mid) and s.apply_snapshot(mid) and w.state.table_form==200 and s.forms.state.held==0,"table mold persistence"):return
	if not check(w.table_action("rotate_item") and st.table_height>.0 and w.table_action("measure") and w.table_action("tool_use"),"lift, lower, move table"):return
	for i in 185:
		w.tick(1./60.);await physics_frame
	if not check(st.table_dock>.98 and w.table_action("interact") and s.forms.state.held==200 and st.table_form==0,"real table transfer and take"):return
	s.forms.state.park(200);s.forms.sync()
	for id in ["auto","oven","press","robot"]:
		if not check(up.state.buy(f.business,id),"line component "+id):return
	s.production.state.shipments=1;s.step=3;s.production.state.shield=true;s.forms.state.mounted=125;s.forms.sync();up.set_enabled(true)
	for i in 180:
		s.production.tick(1.);up.tick(1.)
		if s.step==8:break
	if not check(s.step==8 and s.production.state.quality_ok() and up.state.line_ops>15 and up.robot.visible,"automated good batch through existing cycles"):return
	if not check(up.state.seconds.oven0>0. and up.state.cycles.press==4,"usage and cycles"):return
	if not check(s.production.operate("dispatch:check") and s.production.operate("dispatch:pack") and s.production.operate("dispatch:label") and s.production.operate("dispatch:ship"),"automated batch dispatch"):return
	up.tick(.1)
	var snap:Array=s.make_snapshot()
	if not check(s.store.valid(snap) and s.apply_snapshot(snap) and w.state.delivered==1 and up.state.line_shipments==1,"v14 saved equipment/line"):return
	var old:Array=snap.slice(0,26);old[0]=13
	if not check(s.apply_snapshot(old) and not w.state.hall and up.state.installed.is_empty(),"v13 migration"):return
	print("PASS logistics: expansion, vehicles, stability, collisions, cargo platform, upgrades, audited stock, shift, automated line and v14 migration");quit()
