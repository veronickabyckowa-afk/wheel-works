extends SceneTree
const M=preload("res://management_state.gd")
const E=preload("res://expansion_state.gd")
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("FAIL management: "+msg);quit(1)
	return ok
func process_order(m,b,now:float,worker:int)->bool:
	if not m.begin(b):return false
	if not m.assign(worker):return false
	for i in 200:
		m.work(b,1.,true,true);b.tick(1.,now+i)
		if b.phase==2:
			if not m.finish_batch(b,now+i):return false
			if m.current.is_empty():return true
	return false
func run():
	var m:=M.new();var b:=E.new()
	if not check(M.valid(m.snapshot()) and m.start(0) and not m.promote(),"initial gates"):return
	if not check(m.teach(b,2,500.) and not m.teach(b,1,500.),"training starts exactly once"):return
	m.train_tick(529.)
	if not check(m.trained==0,"training time"):return
	m.train_tick(530.)
	if not check(m.staff[2].skill==5 and m.promote() and m.rank==1,"training and brigade promotion"):return
	if not check(m.fire(5) and not m.fire(5) and m.hire(b,5) and m.staff[5].skill==1 and m.salary(5,320),"hire fire and salary"):return
	if not check(m.search(0,540.) and m.offers.size()==3 and not m.search(0,541.),"market daily offers"):return
	if not check(m.enqueue(m.offers[1].id,541.) and m.enqueue(m.offers[0].id,541.) and m.prioritize(1),"queue reorder"):return
	if not check(process_order(m,b,550.,2) and m.completed==1 and m.bonuses>0 and m.team_done==1 and m.promote() and m.rank==2,"assigned real order, bonus and promotion"):return
	if not check(m.cancel(0),"queue cancel"):return
	for day in [1,2]:
		m.search(day,day*1440.+500.)
		for j in m.offers:
			if j.recipe=="precision":m.enqueue(j.id,day*1440.+501.);break
		b.stock.electrode=10
		if not check(process_order(m,b,day*1440.+510.,2),"repeat market production"):return
	if not check(m.completed==3 and m.rating>=55 and m.promote() and m.rank==3,"director gate"):return
	if not check(m.advertise(b) and m.brand==1 and m.finance(b,5000,2) and not m.finance(b,5000,2) and m.repay(b),"brand and loan debt"):return
	if not check(m.buy_property(b,2) and m.owned and m.rank==4 and b.rented,"ownership"):return
	m.auto_buy=true;b.stock.electrode=0;m.supply(b,3500.)
	if not check(b.deliveries.any(func(d):return d.id=="electrode"),"automatic restock"):return
	m.payroll(b,2,1020.)
	if not check(m.wages>0 and m.arrears==0 and m.staff[5].motivation>80,"payroll pay motivation"):return
	var old_wages:=m.wages;m.payroll(b,2,1030.)
	if not check(m.wages==old_wages,"no double payroll"):return
	m.tick(b,1.,3,500.,4820.,false,true)
	if not check(m.interest==50 and m.debt==4000,"credit interest"):return
	# Late and low skill job uses real cycles and results in refund.
	m.search(3,4820.)
	for j in m.offers:
		if j.recipe=="precision":m.enqueue(j.id,4821.);break
	b.stock.electrode=10
	if not check(process_order(m,b,5300.,5) and m.late==1 and m.penalties>0 and m.returns==1 and m.refund_due>0,"late and defective contract"):return
	if not check(m.refund(b) and m.refund_due==0 and m.refunds>0,"refund settlement"):return
	if not check(M.valid(m.snapshot()) and E.valid(b.snapshot()),"validated state and ledger"):return
	var restored:=M.new();restored.restore(m.snapshot())
	if not check(restored.snapshot()==m.snapshot(),"state round trip"):return
	# Cash shortage causes payroll distress; one-time rescue.
	b.debit("test","Расход",b.budget);m.payroll(b,4,1020.)
	if not check(m.insolvency and m.arrears>0 and m.rescue(b,4) and not m.rescue(b,4),"distress and one-time recovery"):return
	# Large contracts require two actual recipe runs and one completed contract.
	var large:=M.new();var lb:=E.new()
	large.start(0);large.rank=3;large.rating=65
	lb.lease(0);lb.buy("dip");lb.buy("cnc_lathe");lb.buy("cnc_mill");lb.buy("laser")
	large.search(0,500.);var big:Dictionary=large.offers[0]
	if not check(big.batches==2 and large.enqueue(big.id,501.) and process_order(large,lb,510.,1) and large.completed==1 and lb.contracts_done==2,"two-batch large contract"):return
	large.search(1,1940.);large.enqueue(large.offers[0].id,1941.);lb.rented=false
	if not check("цех" in large.bottleneck(lb,true) and not large.begin(lb),"rental bottleneck"):return
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame;await physics_frame;s.set_physics_process(false)
	var f=s.facility
	f.management.restore(restored.snapshot());f.business.restore(b.snapshot());s.career.sync()
	f.management.fire(4);s.career.sync()
	if not check(not s.career.workers[4].body.visible and s.career.workers[4].body.collision_layer==0,"fired NPC removed"):return
	var d:Array=s.make_snapshot().slice(0,26);d[0]=13
	if not check(s.store.valid(d) and s.apply_snapshot(d),"v13 save/load"):return
	var legacy:Array=d.slice(0,25);legacy[0]=12
	if not check(s.apply_snapshot(legacy) and not f.management.active,"v12 migration"):return
	f.management.start(0);s.menu.open_menu("management")
	for page in ["market","queue","team","finance"]:
		s.menu.show_tab(page)
		if not check(s.menu.body.get_child_count()>1,"UI "+page):return
	print("PASS management: career, training, hire/fire, quality, orders, deadline, payroll, loan, property, distress, automation, save migration and UI");quit()
