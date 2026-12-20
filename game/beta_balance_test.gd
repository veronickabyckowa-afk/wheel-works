extends SceneTree
# Economic longevity and regression cases from the beta review.
const M=preload("res://management_state.gd")
const E=preload("res://expansion_state.gd")
func _initialize():call_deferred("run")
func check(ok:bool,what:String)->bool:
	if not ok:printerr("FAIL beta balance: "+what);quit(1)
	return ok
func order(m,b,recipe:String,day:int,worker:int)->bool:
	var now:=day*1440.+800.
	if not m.search(day,now):return false
	for j in m.offers:
		if j.recipe==recipe:
			if not m.enqueue(j.id,now):return false
			break
	if not m.begin(b):return false
	if worker>=0 and not m.assign(worker):return false
	for i in 180:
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
func run():
	var m:=M.new();var b:=E.new()
	m.start(0)
	# A special tender can consume an ID before a market refresh.
	m.next_id+=1;m.search(0,500.)
	for i in m.offers.size():
		if not check(m.rival_quote(m.offers[i])==m.market_quote(m.offers[i].recipe,i,0),"rival quote after external ID"):return
	# Cash above 500 but below outstanding interest must remain distressed.
	var stressed:=M.new();var sb:=E.new()
	stressed.start(20);stressed.finance(sb,5000,0);sb.debit("test","test reserve",sb.budget-600)
	stressed.tick(sb,1.,20,500.,29300.,false,true)
	if not check(stressed.insolvency and stressed.interest==0 and stressed.loan_day==0,"unpaid interest not cleared"):return
	sb.credit("test receipt",1500);stressed.tick(sb,1.,20,501.,29301.,false,true)
	if not check(not stressed.insolvency and stressed.interest==1000 and stressed.loan_day==20,"interest recovered once"):return
	var wrong:=m.snapshot();wrong.current=wrong.offers.pop_front();wrong.current.id=wrong.next_id
	if not check(not M.valid(wrong),"invalid active ID rejected"):return
	# Thirty consecutive calendar days: only earned receipts, ordinary suppliers, no grants or rescue.
	m.reset();b.reset();m.start(0);m.auto_buy=true;m.set_supply_policy("economy",1500,4)
	if not check(m.teach(b,2,465.),"train worker"):return
	m.train_tick(495.);m.promote()
	for i in m.STAFF:m.salary(i,280)
	var orders:=0
	var min_cash:=b.budget
	for day in 30:
		var now:=day*1440.+465.
		m.tick(b,1.,day,465.,now,false,true);b.tick(0.,now)
		if not check(b.rent_tick(day),"rent "+str(day)):return
		if posmod(day,7)<5:
			# Wait for stock before starting a new order — no direct stock manipulation.
			m.supply(b,now);b.tick(0.,now+241.)
			var recipe:="precision"
			if day>=10 and m.rank>=3 and not b.rented and b.budget>18000:b.lease(day)
			if day>=10 and b.rented and b.budget>14000:
				for id in ["dip","cnc_lathe"]:b.buy(id)
			if day>=20 and b.rented and b.budget>19000:
				for id in ["laser","cnc_mill"]:b.buy(id)
			if day%3==1 and "cnc_lathe" in b.installed:recipe="heavy"
			if day%3==2 and "cnc_mill" in b.installed:recipe="plate"
			if not check(order(m,b,recipe,day,[1,2,4,3,5][orders%5]),"daily order "+str(day)+" recipe "+recipe):return
			orders+=1;m.promote()
			if m.refund_due>0:m.refund(b)
			if m.rank==3 and m.brand==0:m.advertise(b)
			m.tick(b,1.,day,1020.,day*1440.+1020.,false,true)
		m.tick(b,1440.,day,1100.,day*1440.+1100.,false,true);b.tick(0.,day*1440.+1100.)
		min_cash=mini(min_cash,b.budget)
		if not check(M.valid(m.snapshot()) and E.valid(b.snapshot()) and b.budget==30000+b.revenue-b.expense and m.arrears==0,"day "+str(day)+" accounting"):return
		var copy_m:=M.new();var copy_b:=E.new();copy_m.restore(m.snapshot());copy_b.restore(b.snapshot())
		if not check(copy_m.snapshot()==m.snapshot() and copy_b.snapshot()==b.snapshot(),"day "+str(day)+" round trip"):return
	if not check(orders==22 and m.completed==orders and m.rank>=3 and m.rating>=55 and m.wages>0 and b.budget>min_cash,"30-day viability"):return
	# Restore facility and power gate through actual scene controls.
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame;g.set_physics_process(false)
	var q=g.practice.state
	q.take("hub");q.place("fixture");q.take("tool_a");q.place("holder");q.toggle_clamp();q.toggle_guard()
	g.facility.state.power=false
	if not check(not g.practice.operate("start"),"training start rejects power outage"):return
	g.facility.state.power=true
	if not check(g.practice.operate("start") and not g.facility.use("electric"),"power cannot be cut in training cycle"):return
	q.stop();g.production.state.coating_time=2.
	if not check(not g.facility.use("electric"),"power cannot be cut during coating"):return
	g.production.state.coating_time=0.
	if not check(g.facility.use("electric") and not g.facility.state.power,"power isolated when idle"):return
	print("PASS beta balance: 30 calendar days, ",orders," contracts, ",b.contracts_done," batches, cash ",b.budget,", min cash ",min_cash,", rating ",m.rating,", payroll ",m.wages,", inventory and power regressions");quit()
