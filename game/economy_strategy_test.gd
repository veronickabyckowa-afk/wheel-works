extends SceneTree
const M=preload("res://management_state.gd")
const E=preload("res://expansion_state.gd")
const U=preload("res://upgrade_state.gd")
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("FAIL strategy: "+msg);quit(1)
	return ok
func run():
	var b:=E.new();var m:=M.new()
	m.start(0);m.search(0,500.)
	if not check(m.demand("precision",0)!=m.demand("precision",1),"demand varies"):return
	var j:Dictionary=m.offers[0].duplicate()
	if not check(m.bid(j.id,501.,-5) and m.strategy.wins==1 and m.queue[0].price==roundi(j.price*.95),"discount bid locked"):return
	var bad:int=m.offers[0].id;m.offers[0].price=100000
	if not check(not m.bid(bad,501.,8) and m.strategy.losses==1 and m.offers.size()==1,"competitive loss removes offer"):return
	var plan:=m.plan(b)
	if not check(plan.needs.electrode==2 and plan.direct==210 and plan.receipts==m.queue[0].price,"planned requirements"):return
	b.stock.electrode=0
	if not check(m.plan(b).shortage.electrode==2,"shortage"):return
	var balance:=b.budget
	if not check(b.order_from("electrode",5,510.,"economy") and b.budget==balance-340,"economy price"):return
	b.tick(1.,749.)
	if not check(b.stock.electrode==0,"delivery not early"):return
	b.tick(1.,750.)
	if not check(b.stock.electrode==5 and b.unit_cost("electrode")==68 and b.deliveries.is_empty(),"weighted receipt"):return
	if not check(b.order("electrode",5,750.,true),"express purchase"):return
	b.tick(1.,780.)
	if not check(b.stock.electrode==10 and b.unit_cost("electrode")==89,"mixed cost"):return
	if not check(m.begin(b) and b.action("edm","check",true,true) and b.action("edm","load",true,true) and b.contract_cost==89 and m.plan(b).needs.electrode==1,"consumption and loaded forecast"):return
	m.auto_buy=true;m.set_supply_policy("economy",3000,6);b.debit("test","limit",b.budget-3000);b.stock.water=0;m.supply(b,800.)
	if not check(b.deliveries.is_empty() and b.budget==3000,"reserve protected"):return
	var ms:=m.snapshot();var bs:=b.snapshot()
	if not check(M.valid(ms) and E.valid(bs),"save integrity"):return
	var copy_m:=M.new();var copy_b:=E.new();copy_m.restore(ms);copy_b.restore(bs)
	if not check(copy_m.snapshot()==ms and copy_b.snapshot()==bs,"round trip"):return
	ms.erase("strategy");bs.erase("inventory_value");copy_m.restore(ms);copy_b.restore(bs)
	if not check(M.valid(ms) and E.valid(bs) and copy_m.strategy==M.default_strategy() and copy_b.unit_cost("electrode")==80,"legacy migration"):return
	var malformed:=m.snapshot();malformed.strategy.reserve=-999
	if not check(not M.valid(malformed),"invalid reserve rejected"):return
	var upgrades:=U.new();var cash:=E.new()
	if not check(not upgrades.buy(cash,"packing"),"packing prerequisite"):return
	for id in ["auto","oven","press","robot","packing"]:
		if not check(upgrades.buy(cash,id),"module "+id):return
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame;g.set_physics_process(false)
	g.upgrades.state.restore(upgrades.snapshot());g.step=8;g.production.state.migrate(8)
	g.production.state.packed=false;g.production.state.labelled=false;g.production.state.shipped=false
	g.production.state.checked_stations.append("dispatch")
	if not check(g.upgrades.next_action()=="dispatch:pack","pack action"):return
	g.helmet=true;g.production.state.gloves=true
	if not check(g.production.operate(g.upgrades.next_action(),true) and g.production.state.packed,"real pack"):return
	if not check(g.upgrades.next_action()=="dispatch:label","label action"):return
	if not check(g.production.operate(g.upgrades.next_action(),true) and g.production.state.labelled,"real label"):return
	if not check(g.upgrades.next_action()=="" and not g.production.state.shipped,"manual dispatch"):return
	g.facility.management.start(0);g.facility.management.search(0,500.)
	g.menu.open_menu("management")
	for page in ["market","queue","finance","enterprise_supply"]:
		g.menu.show_tab(page)
		if not check(g.menu.body.get_child_count()>1,"UI "+page):return
	print("PASS strategy: market, quotes, negotiation, forecast, weighted delivery, reserve, migration, packing and UI");quit()
