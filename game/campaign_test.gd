extends SceneTree
const C=preload("res://campaign_state.gd")
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("FAIL campaign: "+msg);quit(1)
	return ok
func claim(s:Node,i:int)->bool:
	return check(s.campaign.stage==i and s.campaign.claim(s) and s.campaign.stage==i+1 and C.valid(s.campaign.snapshot()),"M%02d"%(i+17))
func manual_order(m,b,now:float,worker:int=-1)->bool:
	if not m.begin(b):return false
	if worker>=0 and not m.assign(worker):return false
	for i in 200:
		if worker>=0:m.work(b,1.,true,true)
		elif b.phase<2:
			var id:String=b.next_station();var machine:Dictionary=b.machines[id]
			if machine.ready:b.action(id,"unload",true,true)
			elif not machine.running:
				if machine.wear>=90:b.action(id,"service",true,true)
				elif not machine.checked:b.action(id,"check",true,true)
				elif not machine.loaded:b.action(id,"load",true,true)
				elif machine.program!=b.RECIPE.keys().find(b.contract):b.action(id,"program",true,true)
				elif not machine.secured:b.action(id,"secure",true,true)
				else:b.action(id,"start",true,true)
		b.tick(1.,now+i)
		if b.phase==2:
			if not m.finish_batch(b,now+i):return false
			if m.current.is_empty():return true
	return false
func market_order(s:Node,recipe:String,worker:int=-1)->bool:
	var m=s.facility.management;var b=s.facility.business
	s.session.minutes=(s.session.day()+1)*1440.+500.
	m.search(s.session.day(),s.session.minutes)
	for j in m.offers:
		if j.recipe==recipe:
			if not m.enqueue(j.id,s.session.minutes):return false
			return manual_order(m,b,s.session.minutes+2.,worker)
	return false
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame;await physics_frame;s.set_physics_process(false)
	var c=s.campaign;var m=s.facility.management;var b=s.facility.business;var u=s.upgrades.state;var l=s.logistics.state
	if not check(C.TASKS.size()==48 and not c.claim(s) and not c.accept_side(s,0),"campaign gates"):return
	# Fixture at the end of the already regression-tested first 16 missions.
	var q=s.career.state;var p=s.probation
	s.career.start("Мария",1)
	for i in 3:q.finish()
	for i in [0,1,0]:q.answer(i)
	for id in q.SIGNS:q.sign(id)
	q.take_kit();q.deliver_kit();q.finish();q.settle(0)
	p.choose(true);p.finish();p.observe(1,0,500.);p.observe(2,0,500.);p.observe(9,3,510.);p.choose(true);p.begin_urgent(520.,3);p.observe(9,4,530.)
	for i in [0,1,0]:p.answer(i)
	if not check(p.qualified() and q.mission==8 and not c.ready(s),"qualified fixture"):return
	if not check(m.start(0) and claim(s,0) and not c.claim(s),"M17 and next objective gate"):return
	s.production.state.shipments=5;b.sync_shipments(5)
	if not claim(s,1):return
	if not check(c.accept_side(s,0) and not c.claim_side(s) and b.order("steel",3,500.,true),"side quest and purchase"):return
	b.tick(0.,531.)
	if not check(c.claim_side(s) and not c.claim_side(s) and not c.accept_side(s,0) and claim(s,2),"stock delivery and side claim once"):return
	if not check(b.lease(0) and claim(s,3),"lease"):return
	if not check(market_order(s,"precision") and claim(s,4) and claim(s,5),"manual precision order"):return
	if not check(m.teach(b,2,500.) and not c.ready(s),"training gate"):return
	m.train_tick(530.)
	if not check(claim(s,6) and m.promote() and claim(s,7),"brigade"):return
	if not check(market_order(s,"precision",2) and claim(s,8) and m.salary(2,280) and claim(s,9),"delegated job"):return
	if not check(m.teach(b,4,540.),"second learner"):return
	m.train_tick(570.)
	if not check(claim(s,10) and m.promote() and claim(s,11),"master"):return
	for id in ["tool","saw","prep","lathe","table"]:
		if not check(u.buy(b,id) and claim(s,c.stage),"upgrade "+id):return
	u.operation("saw")
	if not check(u.service(b,"saw",false) and claim(s,17),"maintenance"):return
	if not check(l.expand(b) and claim(s,18) and l.buy(b,"jack",5) and claim(s,19),"logistics expansion"):return
	for i in 3:
		if i==1:
			if not check(l.buy(b,"stacker",5) and claim(s,21) and l.buy(b,"forklift",5) and claim(s,22),"fleet"):return
		if not check(l.order(0),"order pallet"):return
		l.fleet.jack.pos=l.SOURCE+Vector3(0,0,.78)
		if not check(l.take("jack"),"take"):return
		l.fleet.jack.pos=l.DEST+Vector3(0,0,.78)
		if not check(l.drop("jack") and l.command_platform(true),"dock"):return
		l.tick_platform(6.,b);l.command_platform(false);l.tick_platform(6.,b)
		if i==0 and not claim(s,20):return
	if not claim(s,23):return
	for id in ["dip","cnc_lathe"]:
		if not check(b.buy(id) and claim(s,c.stage),"machine "+id):return
	if not check(market_order(s,"heavy",2) and claim(s,26),"heavy order"):return
	for id in ["laser","cnc_mill"]:
		if not check(b.buy(id) and claim(s,c.stage),"machine "+id):return
	if not check(market_order(s,"plate") and claim(s,29),"plate order"):return
	for id in ["auto","oven","press","robot"]:
		if not check(u.buy(b,id) and claim(s,c.stage),"automation "+id):return
	# Start at prepared hub fixture, then play the automatic physical production cycle.
	s.helmet=true;s.step=3;s.production.state.shield=true;s.production.state.glasses=true;s.production.state.gloves=true;s.forms.state.mounted=125;s.forms.sync();s.upgrades.set_enabled(true)
	for i in 180:
		s.production.tick(1.);s.upgrades.tick(1.)
		if s.step==8:break
	if not check(s.step==8 and claim(s,34),"automatic production"):return
	for verb in ["check","pack","label","ship"]:
		if not check(s.production.operate("dispatch:"+verb),"dispatch "+verb):return
	s.upgrades.tick(.1);b.sync_shipments(s.production.state.shipments)
	if not check(claim(s,35) and claim(s,36) and m.promote() and claim(s,37),"director"):return
	if not check(m.advertise(b) and claim(s,38),"brand"):return
	u.second_shift=true
	if not check(u.extra_shift(b,4,1040.) and claim(s,39),"second shift"):return
	m.auto_buy=true
	if not check(claim(s,40) and m.buy_property(b,s.session.day()) and claim(s,41),"owner"):return
	if not check(c.tender(s,10) and c.tender_wins==1 and not c.tender(s,10),"competitive tender"):return
	if not check(manual_order(m,b,s.session.minutes+1.) and claim(s,42) and claim(s,43),"portfolio + previously earned side"):return
	c.tick(s)
	if c.event_id<0:s.session.minutes=7*1440.+500.;c.tick(s)
	if not check(c.event_id>=0 and c.handle_event(s,true) and not c.handle_event(s,true) and claim(s,44),"event response once"):return
	if not check(claim(s,45) and c.final_offer(s) and not c.final_offer(s),"final contract start"):return
	# Reject a cancelled contract, then retry with two actual batches.
	if not check(m.cancel(0),"cancel final contract"):return
	c.tick(s)
	if not check(c.final_id==-1 and c.final_offer(s),"retry final"):return
	if not check(b.order("blank",5,s.session.minutes,true),"reserve for final retries"):return
	b.tick(0.,s.session.minutes+31.)
	if not check(manual_order(m,b,s.session.minutes+800.) and m.history.back().result=="Просрочка","late final rejection"):return
	c.tick(s)
	if not check(not c.final_won and c.final_id==-1 and c.final_offer(s),"late final retry"):return
	if not check(manual_order(m,b,s.session.minutes+1.) and m.history.back().batches==2,"two actual final batches"):return
	c.tick(s)
	if not check(c.final_won and claim(s,46),"accepted final"):return
	var before:Array=s.make_snapshot()
	if not check(s.store.valid(before) and s.apply_snapshot(before),"v15 before ending"):return
	for id in 3:
		if not check(c.select_ending(s,id) and c.completed() and not c.select_ending(s,id) and not c.claim(s),"ending "+str(id)):return
		if not check(s.store.valid(s.make_snapshot()),"ending save validation"):return
		if id<2:s.apply_snapshot(before)
	if not check(c.completed() and m.search(s.session.day()+1,s.session.minutes+1440.),"post-campaign market still works"):return
	s.menu.open_menu("missions")
	for page in ["campaign","side","events","achievements","tender","display"]:
		s.menu.show_tab(page)
		if not check(s.menu.body.get_child_count()>1,"UI "+page):return
	var st=s.settings
	st.quality=0;st.large_subtitles=true;st.reduced_motion=true;st.sensitivity=150;st.volume=0
	s.apply_display_settings();s.speak("Проверка субтитров")
	if not check(not s.daylight_sun.shadow_enabled and s.subtitles_label.visible and s.subtitles_label.get_theme_font_size("font_size")==26 and AudioServer.is_bus_mute(0),"accessibility and low settings"):return
	st.subtitles=false;s.apply_display_settings();s.speak("Важная подсказка")
	if not check(not s.subtitles_label.visible and s.notice.text=="Важная подсказка","essential hint preserved"):return
	st.quality=2;s.apply_display_settings()
	if not check(s.daylight_sun.shadow_enabled and s.art.task_lights[0].shadow_enabled and s.get_viewport().msaa_3d==Viewport.MSAA_4X,"high settings"):return
	st.path="user://campaign_settings.cfg";st.save()
	var restored=preload("res://game_settings.gd").new();restored.path=st.path;restored.read()
	if not check(restored.quality==2 and not restored.subtitles and restored.large_subtitles and restored.reduced_motion and restored.sensitivity==150 and restored.volume==0,"settings persistence"):return
	var save:Array=s.make_snapshot()
	if not check(s.store.write("user://campaign.ww",save) and s.store.read("user://campaign.ww")==save,"save round trip"):return
	var old:Array=save.slice(0,28);old[0]=14
	if not check(s.apply_snapshot(old) and c.stage==0 and m.owned,"v14 migration preserves business"):return
	var invalid:Dictionary=save[28].duplicate(true);invalid.grants+=1
	if not check(not C.valid(invalid),"corrupt grant rejection"):return
	print("PASS campaign: all 48 objective claims, real special cycles, logistics, side/event, tender, final retry, three endings, continuation, UI and migration");quit()
