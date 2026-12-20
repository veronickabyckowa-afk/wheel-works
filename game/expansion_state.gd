extends RefCounted
signal stock_changed
## Fictional enterprise balances and precision equipment; not real operating settings.
const NAMES={"dip":"ДИП-300","edm":"Электроэрозия","super":"Супердрель","cnc_lathe":"Токарный ЧПУ","cnc_mill":"Фрезерный ЧПУ","laser":"Лазерная резка"}
const PRICE={"dip":4500,"edm":0,"super":0,"cnc_lathe":6500,"cnc_mill":7000,"laser":8000}
const SECONDS={"dip":5.,"edm":4.,"super":3.,"cnc_lathe":3.,"cnc_mill":3.5,"laser":2.5}
const RECIPE={"precision":["edm","super"],"heavy":["dip","cnc_lathe"],"plate":["laser","cnc_mill"]}
const REVENUE={"precision":2800,"heavy":4200,"plate":3900}
const SUPPLIES={"steel":120,"insert":90,"electrode":80,"blank":250,"water":55}
const MATERIALS={"edm":"electrode","super":"electrode","dip":"blank","cnc_lathe":"insert","cnc_mill":"insert","laser":"steel"}
const POWER={"dip":45,"edm":30,"super":20,"cnc_lathe":35,"cnc_mill":40,"laser":55}
var budget:=30000
var installed:Array=["edm","super"]
var rented:=false
var rent_day:=-1
const SUPPLIERS={"standard":"Стандарт","economy":"Эконом","express":"Экспресс"}
var stock:Dictionary={}
var inventory_value:Dictionary={}
var inventory_qty:Dictionary={}
var deliveries:Array=[]
var machines:Dictionary={}
var contract:=""
var phase:=0
var contract_cost:=0
var last_cost:=0
var last_profit:=0
var last_contract:=""
var contracts_done:=0
var revenue:=0
var expense:=0
var energy:=0
var repairs:=0
var purchases:=0
var rent_cost:=0
var shipment_base:=0
var ledger:Array=[]
func _init()->void:reset()
func blank()->Dictionary:return {"checked":false,"loaded":false,"secured":false,"program":0,"running":false,"ready":false,"left":0.,"wear":0,"cycles":0,"seconds":0.}
func reset()->void:
	budget=30000;installed=["edm","super"];rented=false;rent_day=-1;stock={"steel":8,"insert":6,"electrode":6,"blank":4,"water":4};deliveries=[];machines={}
	for id in NAMES:machines[id]=blank()
	inventory_value={};inventory_qty=stock.duplicate()
	for id in SUPPLIES:inventory_value[id]=stock[id]*SUPPLIES[id]
	contract="";phase=0;contract_cost=0;last_cost=0;last_profit=0;last_contract="";contracts_done=0;revenue=0;expense=0;energy=0;repairs=0;purchases=0;rent_cost=0;shipment_base=0;ledger=[]
func append_ledger(kind:String,name:String,value:int)->void:
	ledger.append({"kind":kind,"name":name,"amount":value})
	if ledger.size()>50:ledger.pop_front()
func debit(kind:String,name:String,cost:int)->bool:
	if cost<0 or cost>budget:return false
	budget-=cost;expense+=cost;append_ledger(kind,name,-cost);return true
func credit(name:String,amount:int)->void:budget+=amount;revenue+=amount;append_ledger("income",name,amount)
func lease(day:int)->bool:
	if day<0 or rented:return false
	if not debit("rent","Аренда дополнительного помещения",1800):return false
	rent_cost+=1800;rented=true;rent_day=day;return true
func rent_tick(day:int)->bool:
	if not rented or day-rent_day<7:return true
	while day-rent_day>=7:
		if not debit("rent","Продление аренды",1800):rented=false;return false
		rent_cost+=1800;rent_day+=7
	return true
func buy(id:String)->bool:
	if not rented or not PRICE.has(id) or id in installed:return false
	if not debit("purchase",NAMES[id],PRICE[id]):return false
	purchases+=PRICE[id];installed.append(id);return true
func reconcile_stock(id:String)->void:
	# Imports and older integrations can adjust stock directly; value the difference at nominal cost.
	var old:int=inventory_qty.get(id,0)
	if old!=stock[id]:
		if stock[id]<old and old>0:inventory_value[id]=roundi(float(inventory_value.get(id,0))*stock[id]/old)
		else:inventory_value[id]=inventory_value.get(id,0)+(stock[id]-old)*SUPPLIES[id]
		if stock[id]==0:inventory_value[id]=0
		inventory_qty[id]=stock[id]
func unit_cost(id:String)->int:
	reconcile_stock(id)
	return roundi(float(inventory_value[id])/stock[id]) if stock[id]>0 else SUPPLIES[id]
func change_stock(id:String,delta:int,receipt_cost:int=-1)->bool:
	if not stock.has(id) or stock[id]+delta<0:return false
	reconcile_stock(id)
	if delta<0:inventory_value[id]-=roundi(float(inventory_value[id])*(-delta)/stock[id])
	else:inventory_value[id]+=receipt_cost if receipt_cost>=0 else delta*SUPPLIES[id]
	stock[id]+=delta;inventory_qty[id]=stock[id]
	stock_changed.emit();return true
func quote(id:String,qty:int,supplier:String)->Dictionary:
	if not SUPPLIES.has(id) or qty<1 or qty>20 or not SUPPLIERS.has(supplier):return {}
	var nominal:int=SUPPLIES[id]*qty
	match supplier:
		"economy":return {"cost":roundi(nominal*.85),"seconds":240.}
		"express":return {"cost":nominal+150,"seconds":30.}
	return {"cost":nominal,"seconds":120.}
func order_from(id:String,qty:int,now:float,supplier:String)->bool:
	var q:=quote(id,qty,supplier)
	if q.is_empty() or deliveries.size()>=12 or not is_finite(now) or now<0:return false
	if not debit("purchase",id+" / "+SUPPLIERS[supplier],q.cost):return false
	purchases+=q.cost;deliveries.append({"id":id,"qty":qty,"due":now+q.seconds,"supplier":supplier,"cost":q.cost});return true
func order(id:String,qty:int,now:float,fast:bool=false)->bool:
	return order_from(id,qty,now,"express" if fast else "standard")
func accept(id:String)->bool:
	if not RECIPE.has(id) or not contract.is_empty():return false
	for m in RECIPE[id]:
		if m not in installed or (PRICE[m]>0 and not rented):return false
	contract=id;phase=0;contract_cost=0;return true
func next_station()->String:return "" if contract.is_empty() or phase>=2 else RECIPE[contract][phase]
func action(id:String,verb:String,permit:bool,ppe:bool)->bool:
	if not NAMES.has(id) or id not in installed:return false
	var m:Dictionary=machines[id]
	if verb=="stop":
		if not m.running:return false
		m.running=false;m.left=0.;m.checked=false;return true
	if not permit or not ppe or (PRICE[id]>0 and not rented):return false
	match verb:
		"service":
			if m.running or m.loaded or m.ready or m.wear==0:return false
			if not debit("repair",NAMES[id],160):return false
			repairs+=160;m.wear=0;m.checked=false;return true
		"check":
			if m.running or m.wear>=90:return false
			m.checked=true;return true
		"load":
			if not m.checked or m.loaded or m.ready or next_station()!=id or stock[MATERIALS[id]]<1:return false
			contract_cost+=unit_cost(MATERIALS[id]);change_stock(MATERIALS[id],-1);m.loaded=true;return true
		"program":
			if m.running or m.ready:return false
			m.program=(m.program+1)%3;return true
		"secure":
			if not m.loaded or m.running or m.ready:return false
			m.secured=not m.secured;return true
		"start":
			if not m.loaded or not m.secured or not m.checked or m.running or m.ready or m.wear>=90 or next_station()!=id or m.program!=RECIPE.keys().find(contract):return false
			if not debit("energy",NAMES[id],POWER[id]):return false
			energy+=POWER[id];contract_cost+=POWER[id];m.running=true;m.left=SECONDS[id];return true
		"unload":
			if not m.ready or next_station()!=id:return false
			m.ready=false;m.loaded=false;m.secured=false;m.checked=false;m.cycles+=1;phase+=1;return true
	return false
func ship(price:int=-1)->bool:
	if contract.is_empty() or phase!=2:return false
	var payout:int=REVENUE[contract] if price<0 else price
	last_contract=contract;last_cost=contract_cost;last_profit=payout-contract_cost
	credit("Спецзаказ / "+contract,payout);contracts_done+=1;contract="";phase=0;contract_cost=0;return true
func tick(dt:float,now:float)->void:
	for i in range(deliveries.size()-1,-1,-1):
		var d:Dictionary=deliveries[i]
		if now>=d.due:change_stock(d.id,d.qty,d.get("cost",d.qty*SUPPLIES[d.id]));deliveries.remove_at(i)
	for id in NAMES:
		var m:Dictionary=machines[id]
		if m.running:
			var work:=minf(m.left,maxf(0.,dt));m.seconds+=work;m.left-=work
			if m.left<=0.:m.left=0.;m.running=false;m.ready=true;m.wear=mini(100,m.wear+15)
func sync_shipments(count:int)->void:
	if count<shipment_base:shipment_base=count;return
	while shipment_base<count:
		shipment_base+=1;credit("Основной заказ #%d"%shipment_base,2000)
		# Cost booked on completion; limited cash remains nonnegative and balance is visible.
		debit("cost","Материалы основной партии",500)
		debit("energy","Энергия основной партии",150);energy+=150
		last_contract="Основная партия";last_cost=650;last_profit=1350
func snapshot()->Dictionary:
	for id in SUPPLIES:reconcile_stock(id)
	return {"inventory_value":inventory_value.duplicate(),"contract_cost":contract_cost,"last_cost":last_cost,"last_profit":last_profit,"last_contract":last_contract,"budget":budget,"installed":installed.duplicate(),"rented":rented,"rent_day":rent_day,"stock":stock.duplicate(),"deliveries":deliveries.duplicate(true),"machines":machines.duplicate(true),"contract":contract,"phase":phase,"contracts_done":contracts_done,"revenue":revenue,"expense":expense,"energy":energy,"repairs":repairs,"purchases":purchases,"rent_cost":rent_cost,"shipment_base":shipment_base,"ledger":ledger.duplicate(true)}
static func valid(d:Variant)->bool:
	if not d is Dictionary or not d.has_all(["contract_cost","last_cost","last_profit","last_contract","budget","installed","rented","rent_day","stock","deliveries","machines","contract","phase","contracts_done","revenue","expense","energy","repairs","purchases","rent_cost","shipment_base","ledger"]):return false
	if not d.last_contract is String or not d.last_profit is int:return false
	for k in ["contract_cost","last_cost","budget","rent_day","phase","contracts_done","revenue","expense","energy","repairs","purchases","rent_cost","shipment_base"]:
		if not d[k] is int or d[k]<(-1 if k=="rent_day" else 0):return false
	if d.budget!=30000+d.revenue-d.expense or d.energy+d.repairs+d.purchases+d.rent_cost>d.expense or not d.rented is bool or d.rented and d.rent_day<0:return false
	if not d.installed is Array or d.installed.size()>6 or not "edm" in d.installed or not "super" in d.installed:return false
	var seen:Array=[]
	for id in d.installed:
		if not NAMES.has(id) or id in seen:return false
		seen.append(id)
	if not d.stock is Dictionary or d.stock.size()!=SUPPLIES.size() or not d.stock.has_all(SUPPLIES.keys()) or not d.deliveries is Array or d.deliveries.size()>12:return false
	for id in SUPPLIES:
		if not d.stock[id] is int or d.stock[id]<0:return false
	for a in d.deliveries:
		if not a is Dictionary or not a.has_all(["id","qty","due"]) or not SUPPLIES.has(a.id) or not a.qty is int or a.qty<1 or a.qty>20 or not a.due is float or not is_finite(a.due) or a.due<0:return false
	if d.has("inventory_value"):
		if not d.inventory_value is Dictionary or d.inventory_value.size()!=SUPPLIES.size() or not d.inventory_value.has_all(SUPPLIES.keys()):return false
		for id in SUPPLIES:
			if not d.inventory_value[id] is int or d.inventory_value[id]<0 or (d.stock[id]==0 and d.inventory_value[id]!=0):return false
	for a in d.deliveries:
		if a.has("supplier")!=a.has("cost"):return false
		if a.has("supplier") and (not SUPPLIERS.has(a.supplier) or not a.cost is int or a.cost<=0):return false
	if not d.contract is String or (d.contract!="" and not RECIPE.has(d.contract)) or d.phase>2 or (d.contract=="" and d.phase!=0):return false
	if not d.machines is Dictionary or d.machines.size()!=NAMES.size() or not d.machines.has_all(NAMES.keys()) or not d.ledger is Array or d.ledger.size()>50:return false
	for a in d.ledger:
		if not a is Dictionary or not a.has_all(["kind","name","amount"]) or not a.kind is String or not a.name is String or not a.amount is int:return false
	for id in NAMES:
		var m=d.machines[id]
		if not m is Dictionary or not m.has_all(["checked","loaded","secured","program","running","ready","left","wear","cycles","seconds"]):return false
		for k in ["checked","loaded","secured","running","ready"]:
			if not m[k] is bool:return false
		if not m.program is int or m.program<0 or m.program>2 or not m.wear is int or m.wear<0 or m.wear>100 or not m.cycles is int or m.cycles<0 or not m.seconds is float or not is_finite(m.seconds) or m.seconds<0 or not m.left is float or not is_finite(m.left) or m.left<0 or m.left>SECONDS[id]:return false
		if (m.running or m.ready) and (not m.loaded or not m.secured or not m.checked) or m.running and (m.ready or m.left<=0) or not m.running and m.left!=0.:return false
	return true
func restore(d:Dictionary)->void:
	for k in snapshot():
		if d.has(k):set(k,d[k].duplicate(true) if d[k] is Array or d[k] is Dictionary else d[k])
	inventory_qty=stock.duplicate()
	if not d.has("inventory_value"):
		inventory_value={}
		for id in SUPPLIES:inventory_value[id]=stock[id]*SUPPLIES[id]
