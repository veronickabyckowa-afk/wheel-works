extends SceneTree
const P=preload("res://probation_state.gd")
func _initialize():call_deferred("run")
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame;await physics_frame;s.set_physics_process(false)
	if s.menu.visible:s.menu.close_menu()
	var c=s.career;var q=c.state;var p=s.probation
	assert(c.start("Мария",1))
	for i in 3:assert(q.finish())
	for i in [0,1,0]:assert(q.answer(i))
	for id in q.SIGNS:assert(q.sign(id))
	assert(q.take_kit() and q.deliver_kit() and q.finish() and q.settle(0))
	s.helmet=true;s.production.state.glasses=true;s.production.state.gloves=true;s.production.state.shield=true
	assert(c.operate("mentor") and s.menu.tab=="probation")
	assert(not p.choose(false) and p.errors==1 and p.choose(true) and p.stage==1)
	s.menu.close_menu();assert(c.operate("worker4") and p.stage==2)
	assert(s.session.items.any(func(i):return i!=null and i.id=="bearing" and i.count==4))
	for id in ["load","guard","start"]:assert(s.saw.operate(id))
	s.saw.tick(5.);assert(s.saw.operate("guard") and s.saw.operate("unload"));s.observe_probation();assert(p.stage==3 and s.step==1)
	assert(not s.metal.enabled("mill"))
	for verb in ["check","load","secure","start"]:assert(s.metal.operate("lathe",verb))
	s.metal.tick(4.);assert(s.metal.operate("lathe","unload"));s.observe_probation();assert(p.stage==4)
	for k in 3:
		if k>0:begin_batch(s)
		finish_batch(s);s.observe_probation()
	assert(p.stage==5 and p.choose(true) and p.stage==6)
	assert(p.begin_urgent(s.session.minutes,s.production.state.shipments))
	s.session.minutes+=481.;s.observe_probation();assert(p.late==1 and p.urgent_deadline<0)
	assert(p.begin_urgent(s.session.minutes,s.production.state.shipments))
	begin_batch(s);finish_batch(s);s.observe_probation()
	assert(p.stage==7 and p.wallet==300)
	assert(not p.answer(1) and p.correct==0)
	for i in [0,1,0]:assert(p.answer(i))
	assert(p.qualified() and p.xp==280 and s.metal.enabled("mill") and P.valid(p.snapshot()))
	assert(p.daily(1,4) and not p.claim_daily(1,4) and p.claim_daily(1,5) and not p.claim_daily(1,5))
	assert(p.settle(1,959.,0)==-1 and p.settle(1,960.,100)==1600 and p.settle(1,1000.,100)==-1)
	s.advance();assert(s.choose_product("f125"))
	begin_batch(s,false);finish_batch(s,true);assert(s.metal.state.brackets==0 and s.production.state.shipments==5)
	s.session.minutes=1440.+970.;assert(s.next_shift() and s.session.day()==2 and s.session.time_text()=="07:45")
	assert(s.save_shift("user://probation_test.ww"));p.reset();assert(s.load_shift("user://probation_test.ww") and p.qualified() and p.wallet==2100)
	var bad:Dictionary=p.snapshot();bad.xp=1;assert(not P.valid(bad))
	print("PASS probation: M09–M16, actual saw/lathe and dispatch actions, exam, promotion, urgent/daily, payroll, new day, persistence")
	quit()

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
