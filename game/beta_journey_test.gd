extends "res://campaign_test.gd"
# Integration path: invokes real controllers. Movement and input ray coverage live in career/staff/traffic suites.
var checkpoints:=0
var journey_game:Node
func press_button(n:Node,title:String)->bool:
	for child in n.get_children():
		if child is Button and child.text==title and not child.disabled:
			child.pressed.emit();return true
		if press_button(child,title):return true
	return false
func checkpoint(s:Node,title:String)->bool:
	var path:="user://beta_journey.ww"
	var before:Array=s.make_snapshot()
	if not check(s.store.valid(before),"valid "+title):return false
	if not check(s.save_shift(path,true) and s.load_shift(path),"disk checkpoint "+title):return false
	var after:Array=s.make_snapshot()
	# Time stamp is intentionally monotonic; transient player transform may be normalized during restore.
	for i in range(12,before.size()):
		if not check(before[i]==after[i],title+" subsystem "+str(i)):return false
	checkpoints+=1
	return true
func claim(s:Node,i:int)->bool:
	return super.claim(s,i) and checkpoint(s,"M%02d"%(i+17))
func advance_clock(s:Node,now:float)->void:
	var dt:=maxf(0.,now-s.session.minutes)
	s.session.tick(dt)
	var b=s.facility.business;var m=s.facility.management
	b.tick(0.,s.session.minutes)
	if not m.owned:b.rent_tick(s.session.day())
	m.payroll(b,s.session.day(),s.session.minute_of_day())
func market_order(s:Node,recipe:String,worker:int=-1)->bool:
	var day:int=s.session.day()+1
	while posmod(day,7)>=5:day+=1
	advance_clock(s,day*1440.+500.)
	var m=s.facility.management;var b=s.facility.business
	if not m.search(s.session.day(),s.session.minutes):return false
	for j in m.offers:
		if j.recipe==recipe:
			if not m.enqueue(j.id,s.session.minutes):return false
			return manual_order(m,b,s.session.minutes+2.,worker)
	return false
func manual_order(m,b,now:float,worker:int=-1)->bool:
	var s:=journey_game
	advance_clock(s,now)
	if not m.begin(b):return false
	if worker>=0 and not m.assign(worker):return false
	for i in 200:
		if worker>=0:m.work(b,1.,true,true) # Physical navigation covered separately by staff_life.
		elif b.phase<2:
			var id:String=b.next_station();var machine:Dictionary=b.machines[id]
			if machine.ready:s.facility.operate(id,"unload")
			elif not machine.running:
				if machine.wear>=90:s.facility.operate(id,"service")
				elif not machine.checked:s.facility.operate(id,"check")
				elif not machine.loaded:s.facility.operate(id,"load")
				elif machine.program!=b.RECIPE.keys().find(b.contract):s.facility.operate(id,"program")
				elif not machine.secured:s.facility.operate(id,"secure")
				else:s.facility.operate(id,"start")
		s.session.tick(1.);b.tick(1.,s.session.minutes)
		if b.phase==2:
			if not m.finish_batch(b,s.session.minutes):return false
			if m.current.is_empty():
				m.payroll(b,s.session.day(),s.session.minute_of_day())
				return true
	return false
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s);journey_game=s
	await physics_frame;await physics_frame;s.set_physics_process(false)
	var c=s.campaign;var m=s.facility.management;var b=s.facility.business;var u=s.upgrades.state;var l=s.logistics.state
	if not check(C.TASKS.size()==48 and not c.claim(s) and not c.accept_side(s,0),"campaign gates"):return
	# Start through the actual profile button, not a pre-completed mission fixture.
	s.menu.open_menu("home");s.menu.show_tab("profile")
	s.menu.draft_name="Бета Анна";s.menu.draft_appearance=2
	s.menu.refresh()
	if not check(press_button(s.menu.body,"Начать первый день") and s.career.state.active,"profile submit"):return
	s.menu.close_menu()
	var q=s.career.state;var p=s.probation
	if not check(q.name_text=="Бета Анна" and q.appearance==2 and not s.facility.unlocked(),"profile and locked facility"):return
	if not check(checkpoint(s,"M01 new profile"),"new career persisted"):return
	for id in ["gate","mentor","locker","mentor"]:
		if not check(s.career.operate(id),"first day "+id):return
	s.player.position=s.career.mentor.position+Vector3(0,0,1.8)
	for i in [0,1,0]:
		if not check(s.career.respond(i),"briefing answer"):return
	s.menu.close_menu()
	for id in q.SIGNS:
		if not check(s.career.operate(id),"orientation "+id):return
	if not check(s.career.operate("kit") and checkpoint(s,"M06 kit in hands") and s.career.operate("receive"),"kit persistence and delivery"):return
	var h=s.handling.state
	if not check(h.take("wrench"),"take tool"):return
	for i in 4:
		if not check(h.fasten(i,1.),"tighten"):return
	if not check(h.return_held() and s.career.operate("mentor") and q.mission==7,"mentor accepts actual fasteners"):return
	if not check(s.career.operate("gate") and q.mission==8 and q.paid and checkpoint(s,"M08 first-day pay"),"first-day completion"):return
	s.menu.close_menu()
	if not check(s.next_shift(),"second day"):return
	if not check(s.career.operate("mentor") and p.choose(true) and s.career.operate("worker4"),"M09/10 questions and delivery"):return
	s.menu.close_menu()
	for id in ["load","guard","start"]:
		if not check(s.saw.operate(id),"saw "+id):return
	s.saw.tick(5.);assert(s.saw.operate("guard") and s.saw.operate("unload"));s.observe_probation()
	for verb in ["check","load","secure","start"]:assert(s.metal.operate("lathe",verb))
	s.metal.tick(4.);assert(s.metal.operate("lathe","unload"));s.observe_probation()
	if not check(p.stage==4 and checkpoint(s,"M12 saw and lathe"),"first hub prepared"):return
	for k in 3:
		if k>0:begin_batch(s)
		finish_batch(s);s.observe_probation()
		if not check(checkpoint(s,"M13 batch "+str(k+1)),"physical batch"):return
	if not check(p.stage==5 and p.choose(true) and p.begin_urgent(s.session.minutes,s.production.state.shipments),"M14/15 urgent"):return
	begin_batch(s);finish_batch(s);s.observe_probation()
	for i in [0,1,0]:
		if not check(p.answer(i),"qualification answer"):return
	if not check(p.qualified() and s.facility.unlocked() and checkpoint(s,"M16 qualification"),"qualification"):return
	# Fifth real batch unlocks the second objective; no artificial shipment counter.
	begin_batch(s);finish_batch(s)
	if not check(s.production.state.shipments==5 and b.shipment_base==5 and checkpoint(s,"five real batches"),"five actual shipments"):return
	if not check(s.facility.use("computer"),"management computer"):return
	s.menu.show_tab("management")
	if not check(press_button(s.menu.body,"Начать управленческую карьеру") and m.active and claim(s,0),"M17 management"):return
	# Claim M18 now, from the five batches completed above.
	s.menu.close_menu()

	if not claim(s,1):return
	if not check(c.accept_side(s,0) and not c.claim_side(s) and b.order("steel",3,s.session.minutes,true),"side quest and purchase"):return
	advance_clock(s,s.session.minutes+31.)
	if not check(c.claim_side(s) and not c.claim_side(s) and not c.accept_side(s,0) and claim(s,2),"stock delivery and side claim once"):return
	if not check(b.lease(s.session.day()) and claim(s,3),"lease"):return
	if not check(market_order(s,"precision") and claim(s,4) and claim(s,5),"manual precision order"):return
	if not check(m.teach(b,2,s.session.minutes) and not c.ready(s),"training gate"):return
	advance_clock(s,s.session.minutes+30.);m.train_tick(s.session.minutes)
	if not check(claim(s,6) and m.promote() and claim(s,7),"brigade"):return
	if not check(market_order(s,"precision",2) and claim(s,8) and m.salary(2,280) and claim(s,9),"delegated job"):return
	if not check(m.teach(b,4,s.session.minutes),"second learner"):return
	advance_clock(s,s.session.minutes+30.);m.train_tick(s.session.minutes)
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
	begin_batch(s)
	for id in ["door","load","door","start"]:assert(s.prep.operate(id))
	s.prep.tick(5.);assert(s.prep.operate("door") and s.prep.operate("unload"));assert(s.prep.operate("door"))
	if not s.forms.matches_order():assert(s.forms.operate("take:125","interact") and s.forms.operate("mount","place"))
	s.upgrades.set_enabled(true)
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
	advance_clock(s,s.session.day()*1440.+1040.)
	if not check(u.extra_shift(b,s.session.day(),s.session.minute_of_day()) and claim(s,39),"second shift"):return
	m.auto_buy=true
	if not check(claim(s,40) and m.buy_property(b,s.session.day()) and claim(s,41),"owner"):return
	if not check(c.tender(s,10) and c.tender_wins==1 and not c.tender(s,10),"competitive tender"):return
	if not check(manual_order(m,b,s.session.minutes+1.) and claim(s,42) and claim(s,43),"portfolio + previously earned side"):return
	c.tick(s)
	if c.event_id<0:advance_clock(s,(s.session.day()+7)*1440.+500.);c.tick(s)
	if not check(c.event_id>=0 and c.handle_event(s,true) and not c.handle_event(s,true) and claim(s,44),"event response once"):return
	if not check(claim(s,45) and c.final_offer(s) and not c.final_offer(s),"final contract start"):return
	# Reject a cancelled contract, then retry with two actual batches.
	if not check(m.cancel(0),"cancel final contract"):return
	c.tick(s)
	if not check(c.final_id==-1 and c.final_offer(s),"retry final"):return
	if not check(b.order("blank",5,s.session.minutes,true),"reserve for final retries"):return
	advance_clock(s,s.session.minutes+31.)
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
		if not check(checkpoint(s,"M64 ending "+str(id)),"ending save validation"):return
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
	var earned_grants:int=c.grants;var final_cash:int=b.budget
	var old:Array=save.slice(0,28);old[0]=14
	if not check(s.apply_snapshot(old) and c.stage==0 and m.owned,"v14 migration preserves business"):return
	var invalid:Dictionary=save[28].duplicate(true);invalid.grants+=1
	if not check(not C.valid(invalid),"corrupt grant rejection"):return
	print("PASS beta journey: fresh profile, 64 missions, five actual wheel batches, all three endings, ",checkpoints," disk checkpoints; cash ",final_cash,"; grants ",earned_grants);quit()


func begin_batch(s:Node,restart:bool=true)->void:
	if restart:s.advance()
	assert(s.step==0)
	for id in ["load","guard","start"]:assert(s.saw.operate(id))
	s.saw.tick(5.);assert(s.saw.operate("guard") and s.saw.operate("unload"))
	for verb in ["check","load","secure","start"]:assert(s.metal.operate("lathe",verb))
	s.metal.tick(4.);assert(s.metal.operate("lathe","unload") and s.step==2)
func finish_batch(s:Node,bracket:bool=false)->void:
	var prod=s.production;var st=prod.state
	for id in ["door","load","door","start"]:assert(s.prep.operate(id))
	s.prep.tick(5.);assert(s.prep.operate("door") and s.prep.operate("unload"));assert(s.prep.operate("door"))
	if not s.forms.matches_order():assert(s.forms.operate("take:125","interact") and s.forms.operate("mount","place"))
	for id in ["check","prepare","dose","dose","dose","dose","finish","prepare","dose","dose","dose","dose","finish"]:assert(prod.operate("manual:"+id))
	for n in 2:
		for id in ["check","door","load","door","start"]:assert(prod.operate("oven%d:"%n+id))
	prod.tick(6.)
	for n in 2:
		for id in ["door","unload","door"]:assert(prod.operate("oven%d:"%n+id))
	for id in ["check","on"]:assert(prod.operate("air:"+id))
	prod.tick(3.)
	assert(prod.operate("press:check"))
	for n in 4:
		assert(prod.operate("press:align") and prod.operate("press:start"));prod.tick(2.)
	for id in ["check","bush","bush"]:assert(prod.operate("assembly:"+id))
	if bracket:
		assert(prod.operate("assembly:support"))
		assert(not prod.operate("assembly:assemble"))
		for k in 2:
			for id in ["mill","drill","weld","grind"]:
				for verb in ["check","load","secure","start"]:assert(s.metal.operate(id,verb))
				s.metal.tick(5.);assert(s.metal.operate(id,"unload"))
	for id in ["assemble","assemble","measure","measure"]:assert(prod.operate("assembly:"+id))
	for id in ["check","pack","label","ship"]:assert(prod.operate("dispatch:"+id))
	assert(s.step==9 and st.quality_ok())
