extends RefCounted
## Purchased modules, shop-wide uptime and wear. Game balance only.
const POSTS=["saw","prep","manual","auto","oven0","oven1","oven2","oven3","air","press","assembly","dispatch","lathe","mill","drill","weld","grind","dip","edm","super","cnc_lathe","cnc_mill","laser"]
const EXTRA=["saw","prep","manual","auto","oven0","oven1","oven2","oven3","air","press","assembly","dispatch"]
const PRICES={"table":800,"tool":650,"saw":1000,"prep":900,"lathe":1400,"auto":1600,"oven":1600,"press":1400,"robot":2500,"packing":1800}
const TITLES={"table":"Гидравлический стол","tool":"Точный гайковёрт","saw":"Привод пилы","prep":"Привод дробеструя","lathe":"Привод токарного","auto":"Автодозатор","oven":"Блок управления печами","press":"Цикл пресса","robot":"Роботизированная сборка","packing":"Пост упаковки и маркировки"}
var installed:Array=[]
var enabled:=false
var wear:Dictionary={}
var seconds:Dictionary={}
var cycles:Dictionary={}
var inventory:Dictionary={}
var inbound:Dictionary={}
var outbound:Dictionary={}
var base:Dictionary={}
var ledger:Array=[]
var hard:=false
var line_wait:=0.
var line_ops:=0
var line_shipments:=0
var line_base:=-1
var second_shift:=false
var shift_day:=-1
var shift_cost:=0
func _init()->void:reset()
func reset()->void:
	installed=[];enabled=false;wear={};seconds={};cycles={}
	for id in POSTS:wear[id]=0;seconds[id]=0.;cycles[id]=0
	inventory={};inbound={};outbound={};base={};ledger=[];hard=false;line_wait=0.;line_ops=0;line_shipments=0;line_base=-1;second_shift=false;shift_day=-1;shift_cost=0
func buy(b,id:String)->bool:
	if not PRICES.has(id) or id in installed:return false
	if id=="robot" and not ["auto","oven","press"].all(func(k):return k in installed):return false
	if id=="packing" and "robot" not in installed:return false
	if not b.debit("purchase",TITLES[id],PRICES[id]):return false
	b.purchases+=PRICES[id];installed.append(id);return true
func speed(id:String)->float:return 1.45 if id in installed else 1.
func can_work(id:String)->bool:return not wear.has(id) or id not in EXTRA or wear[id]<100
func operation(id:String)->void:
	if not wear.has(id):return
	cycles[id]+=1
	if id in EXTRA:wear[id]=mini(100,wear[id]+(4 if hard else 2))
func service(b,id:String,busy:bool)->bool:
	if id not in EXTRA or busy or wear[id]==0 or not b.debit("repair","ТО / "+id,120):return false
	b.repairs+=120;wear[id]=0;return true
func usage(id:String,dt:float)->void:
	if seconds.has(id):seconds[id]+=maxf(0.,dt)
func reconcile(stock:Dictionary,now:float)->void:
	for id in stock:
		if not inventory.has(id):base[id]=stock[id];inventory[id]=stock[id];inbound[id]=0;outbound[id]=0
		var delta:int=stock[id]-inventory[id]
		if delta==0:continue
		if delta>0:inbound[id]+=delta
		else:outbound[id]-=delta
		inventory[id]=stock[id];ledger.append({"id":id,"delta":delta,"time":now})
		if ledger.size()>40:ledger.pop_front()
func extra_shift(b,day:int,minute:float)->bool:
	if not second_shift or posmod(day,7)>=5 or minute<1020. or minute>=1380.:return false
	if shift_day==day:return true
	if not b.debit("staff","Вторая смена",600):return false
	shift_day=day;shift_cost+=600;return true
func snapshot()->Dictionary:
	var d={}
	for k in ["installed","enabled","wear","seconds","cycles","inventory","inbound","outbound","base","ledger","hard","line_wait","line_ops","line_shipments","line_base","second_shift","shift_day","shift_cost"]:
		var v=get(k);d[k]=v.duplicate(true) if v is Dictionary or v is Array else v
	return d
static func valid(d:Variant)->bool:
	if not d is Dictionary or not d.has_all(["installed","enabled","wear","seconds","cycles","inventory","inbound","outbound","base","ledger","hard","line_wait","line_ops","line_shipments","line_base","second_shift","shift_day","shift_cost"]):return false
	if not d.installed is Array or d.installed.size()>PRICES.size():return false
	var seen:Array=[]
	for id in d.installed:
		if not PRICES.has(id) or id in seen:return false
		seen.append(id)
	for k in ["enabled","hard","second_shift"]:
		if not d[k] is bool:return false
	for k in ["line_ops","line_shipments","line_base","shift_day","shift_cost"]:
		if not d[k] is int or d[k]<(-1 if k in ["line_base","shift_day"] else 0):return false
	if not d.line_wait is float or not is_finite(d.line_wait) or d.line_wait<0:return false
	for k in ["wear","seconds","cycles"]:
		if not d[k] is Dictionary or d[k].size()!=POSTS.size() or not d[k].has_all(POSTS):return false
	for id in POSTS:
		if not d.wear[id] is int or d.wear[id]<0 or d.wear[id]>100 or not d.cycles[id] is int or d.cycles[id]<0 or not d.seconds[id] is float or not is_finite(d.seconds[id]) or d.seconds[id]<0:return false
	for k in ["inventory","inbound","outbound","base"]:
		if not d[k] is Dictionary or d[k].size()!=d.inventory.size() or not d[k].has_all(d.inventory.keys()):return false
	for id in d.inventory:
		if id not in ["steel","insert","electrode","blank","water"]:return false
		for k in ["inventory","inbound","outbound","base"]:
			if not d[k][id] is int or d[k][id]<0:return false
		if d.inventory[id]!=d.base[id]+d.inbound[id]-d.outbound[id]:return false
	if not d.ledger is Array or d.ledger.size()>40:return false
	for e in d.ledger:
		if not e is Dictionary or not e.has_all(["id","delta","time"]) or not d.inventory.has(e.id) or not e.delta is int or not e.time is float or not is_finite(e.time):return false
	return true
func restore(d:Dictionary)->void:
	for k in snapshot():set(k,d[k].duplicate(true) if d[k] is Array or d[k] is Dictionary else d[k])
