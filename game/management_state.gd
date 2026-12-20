extends RefCounted
## Fictional management simulation. All prices and dates are game balance values.
const E=preload("res://expansion_state.gd")
const RANKS=["Рабочий 2-го разряда","Бригадир","Мастер смены","Директор","Владелец производства"]
const STAFF=[1,2,3,4,5]
const NAMES={1:"Виктор",2:"Илья",3:"Лена",4:"Павел",5:"Роман"}
const CUSTOMERS=["СеверТранс","Маяк Склад","ТехПарк"]
const COMPETITORS=["ПромРолл","Вектор Опора","Механика"]
const TITLES={"precision":"Прецизионная деталь","heavy":"Крупная ступица","plate":"Пластина кронштейна"}
var active:=false
var rank:=0
var staff:Dictionary={}
var learner:=-1
var instructor:=-1
var training_until:=-1.
var trained:=0
var assigned:=-1
var visual_action:=""
var visual_station:=""
var visual_remaining:=0.
var cooldown:=0.
var team_done:=0
var wages:=0
var arrears:=0
var pay_day:=-1
var rating:=50
var brand:=0
var debt:=0
var borrowed:=0
var principal_paid:=0
var interest:=0
var loan_day:=-1
var owned:=false
var recovered:=false
var insolvency:=false
var auto_buy:=false
var market_day:=-1
var next_id:=1
var offers:Array=[]
var queue:Array=[]
var history:Array=[]
var current:Dictionary={}
var completed:=0
var late:=0
var bonuses:=0
var penalties:=0
var returns:=0
var refund_due:=0
var refunds:=0
var notice:=""
var strategy:Dictionary={}
var supply_timer:=0.
static func default_strategy()->Dictionary:
	return {"supplier":"standard","reserve":500,"reorder":2,"wins":0,"losses":0,"expired":0}
func _init()->void:reset()
func reset()->void:
	active=false;rank=0;staff={};strategy=default_strategy();supply_timer=0.
	for i in STAFF:staff[i]={"employed":true,"skill":4 if i in [2,4] else 5,"xp":0,"salary":220,"motivation":80,"fatigue":0.}
	learner=-1;instructor=-1;training_until=-1.;trained=0;assigned=-1;cooldown=0.;visual_action="";visual_station="";visual_remaining=0.;team_done=0;wages=0;arrears=0;pay_day=-1;rating=50;brand=0;debt=0;borrowed=0;principal_paid=0;interest=0;loan_day=-1;owned=false;recovered=false;insolvency=false;auto_buy=false;market_day=-1;next_id=1;offers=[];queue=[];history=[];current={};completed=0;late=0;bonuses=0;penalties=0;returns=0;refund_due=0;refunds=0;notice=""
func start(day:int)->bool:
	if active:return false
	active=true;pay_day=day-1;notice="Начало управленческой карьеры";return true
func role()->String:return RANKS[rank]
func promote()->bool:
	if not active:return false
	if rank==0 and trained>=1:rank=1
	elif rank==1 and team_done>=1:rank=2
	elif rank==2 and completed>=3 and rating>=55:rank=3
	else:return false
	notice="Повышение: "+role();return true
func hire(b,i:int)->bool:
	if not active or not staff.has(i) or staff[i].employed or rank<1 or not b.debit("staff","Найм / "+NAMES[i],180):return false
	staff[i]={"employed":true,"skill":1,"xp":0,"salary":220,"motivation":85,"fatigue":0.};return true
func fire(i:int)->bool:
	if not active or rank<1 or not staff.has(i) or not staff[i].employed or assigned==i or ((learner==i or instructor==i) and training_until>=0.):return false
	staff[i].employed=false
	if learner==i:learner=-1
	return true
func salary(i:int,value:int)->bool:
	if rank<1 or not staff.has(i) or not staff[i].employed or value<150 or value>420:return false
	staff[i].salary=value;return true
func teach(b,i:int,now:float)->bool:
	if not active or not staff.has(i) or not staff[i].employed or assigned==i or training_until>=0. or not b.debit("staff","Обучение / "+NAMES[i],100):return false
	learner=i;instructor=0
	for candidate in STAFF:
		if candidate!=i and candidate!=assigned and staff[candidate].employed and staff[candidate].skill>=4:
			instructor=candidate;break
	training_until=now+30.;notice="Ученик "+NAMES[i]+" на обучении у "+NAMES.get(instructor,"Сергея");return true
func train_tick(now:float)->void:
	if training_until<0. or now<training_until:return
	var w:Dictionary=staff[learner];w.skill=mini(5,w.skill+1);w.xp+=1;w.motivation=mini(100,w.motivation+5)
	trained+=1;training_until=-1.;instructor=-1;notice="Обучение завершено: "+NAMES[learner]
func assign(i:int)->bool:
	if not active or rank<1 or current.is_empty() or not staff.has(i) or not staff[i].employed or ((learner==i or instructor==i) and training_until>=0.):return false
	if assigned!=-1:return false
	assigned=i;cooldown=0.;return true
func stop_assignment()->void:assigned=-1;cooldown=0.;visual_remaining=0.;visual_station="";visual_action=""
func competing_price(recipe:String,index:int,day:int)->int:
	return E.REVENUE[recipe]+((day+index*3)%5-2)*100
func search(day:int,now:float)->bool:
	if not active or market_day==day:return false
	strategy.expired+=offers.size();market_day=day;offers=[]
	for i in 3:
		var recipe:String=E.RECIPE.keys()[(day+i)%3]
		var batches:=2 if rank>=3 and rating>=60 and i==0 else 1
		var price:=market_quote(recipe,i,day)+brand*100+rating-50
		offers.append({"id":next_id,"recipe":recipe,"customer":CUSTOMERS[(day+i)%3],"price":price,"batches":batches,"done":0,"due":now+(180. if i==0 else 420.)*batches,"urgent":i==0,"quality":100,"cost":0})
		next_id+=1
	return true
func demand(recipe:String,day:int)->int:
	return 100+((day*7+E.RECIPE.keys().find(recipe)*11)%5-2)*5
func market_quote(recipe:String,index:int,day:int)->int:
	return roundi(competing_price(recipe,index,day)*demand(recipe,day)/100.)
func rival_quote(j:Dictionary)->int:
	var index:int=posmod(E.RECIPE.keys().find(j.recipe)-market_day,3)
	return market_quote(j.recipe,index,market_day)
func bid(id:int,now:float,percent:int)->bool:
	if percent not in [-5,8] or queue.size()>=6:return false
	for i in offers.size():
		var j:Dictionary=offers[i]
		if j.id!=id or j.due<=now:continue
		var price:=roundi(j.price*(100+percent)/100.)
		# Buyers give a measurable premium for reliability; each has a different tolerance.
		var tolerance:int=[2,5,8][CUSTOMERS.find(j.customer)]
		var ceiling:=roundi(rival_quote(j)*(100+tolerance+maxi(0,rating-50)/5.+brand*2)/100.)
		if price>ceiling:
			strategy.losses+=1;offers.remove_at(i);notice="Тендер проигран: конкурент предложил лучшие условия";return false
		j.price=price;strategy.wins+=1;queue.append(offers.pop_at(i));notice="Тендер выигран";return true
	return false
func set_supply_policy(supplier:String,reserve:int,reorder:int)->bool:
	if not E.SUPPLIERS.has(supplier) or reserve not in [500,1500,3000] or reorder not in [2,4,6]:return false
	strategy.supplier=supplier;strategy.reserve=reserve;strategy.reorder=reorder;return true
func plan(b)->Dictionary:
	var needs:Dictionary={}
	for id in E.SUPPLIES:needs[id]=0
	var missing:Array=[]
	var receipts:=0
	var direct:=0
	var jobs:Array=queue.duplicate()
	if not current.is_empty():jobs.push_front(current)
	for j in jobs:
		var count:int=j.batches-j.done
		receipts+=count*j.price
		for idx in E.RECIPE[j.recipe].size():
			var machine:String=E.RECIPE[j.recipe][idx]
			if machine not in b.installed or (E.PRICE[machine]>0 and not b.rented):
				if machine not in missing:missing.append(machine)
			var n:=count
			var loaded:=false
			if not current.is_empty() and j.id==current.id and b.contract==j.recipe:
				if idx<b.phase:n-=1
				elif idx==b.phase:loaded=b.machines[machine].loaded
			needs[E.MATERIALS[machine]]+=n-(1 if loaded else 0)
			direct+=(n-(1 if loaded else 0))*b.unit_cost(E.MATERIALS[machine])
			direct+=(n-(1 if loaded and (b.machines[machine].running or b.machines[machine].ready) else 0))*E.POWER[machine]
	var shortage:Dictionary={}
	for id in needs:
		var incoming:=0
		for d in b.deliveries:
			if d.id==id:incoming+=d.qty
		shortage[id]=maxi(0,needs[id]-b.stock[id]-incoming)
	return {"needs":needs,"shortage":shortage,"receipts":receipts,"direct":direct,"missing":missing}
func payroll_forecast()->int:
	var amount:=0
	for w in staff.values():
		if w.employed:amount+=w.salary
	return amount
func enqueue(id:int,now:float)->bool:
	if queue.size()>=6:return false
	for i in offers.size():
		if offers[i].id==id and offers[i].due>now:queue.append(offers.pop_at(i));return true
	return false
func prioritize(index:int)->bool:
	if index<1 or index>=queue.size():return false
	var job=queue.pop_at(index);queue.insert(index-1,job);return true
func cancel(index:int)->bool:
	if index<0 or index>=queue.size():return false
	queue.remove_at(index);rating=maxi(0,rating-2);return true
func begin(b)->bool:
	if not active or not b.contract.is_empty():return false
	if not current.is_empty():return b.accept(current.recipe)
	if queue.is_empty():return false
	if not b.accept(queue[0].recipe):return false
	current=queue.pop_front();return true
func bottleneck(b,power:bool)->String:
	if insolvency:return "Задолженность / недостаток средств"
	if not power:return "Нет питания"
	if current.is_empty():
		if queue.is_empty():return "Нет заказа"
		for id in E.RECIPE[queue[0].recipe]:
			if id not in b.installed:return "Не установлен "+E.NAMES[id]
			if E.PRICE[id]>0 and not b.rented:return "Нет доступа в дополнительный цех"
		return "Ожидает запуска"
	if b.contract.is_empty():return "Ожидает доступ к оборудованию"
	if b.phase==2:return "Ожидает отгрузки"
	var id:String=b.next_station();var m:Dictionary=b.machines[id]
	if E.PRICE[id]>0 and not b.rented:return "Нет аренды"
	if m.wear>=90:return "Обслужить "+E.NAMES[id]
	if not m.loaded and b.stock[E.MATERIALS[id]]==0:return "Не хватает "+E.MATERIALS[id]
	if m.running:return "Цикл: "+E.NAMES[id]
	return "Подготовка "+E.NAMES[id]
func work(b,dt:float,working:bool,power:bool)->void:
	if assigned<0 or current.is_empty() or not working or not power or insolvency:return
	var w:Dictionary=staff[assigned]
	if not w.employed:return
	if b.contract.is_empty() or b.phase==2:return
	var id:String=b.next_station();var m:Dictionary=b.machines[id]
	if m.running:return
	if E.PRICE[id]>0 and not b.rented:return
	cooldown=maxf(0.,cooldown-dt)
	if cooldown>0.:return
	var acted:=false
	var verb:=""
	if m.ready:
		verb="unload"
		acted=b.action(id,"unload",true,true)
		if acted:
			w.xp+=1;w.fatigue=minf(100.,w.fatigue+15.)
			if w.xp%8==0:w.skill=mini(5,w.skill+1)
			current.quality=mini(current.quality,clampi(73+w.skill*5+int(w.motivation/20.)-int(w.fatigue/9.),0,100))
	else:
		if m.wear>=90:
			verb="service";acted=b.action(id,verb,true,true)
		elif not m.checked:verb="check";acted=b.action(id,verb,true,true)
		elif not m.loaded:verb="load";acted=b.action(id,verb,true,true)
		elif m.program!=E.RECIPE.keys().find(b.contract):verb="program";acted=b.action(id,verb,true,true)
		elif not m.secured:verb="secure";acted=b.action(id,verb,true,true)
		else:verb="start";acted=b.action(id,verb,true,true)
	if acted:visual_action=verb;visual_station=id;visual_remaining=.60
	cooldown=clampf(2.4-w.skill*.3+(100-w.motivation)*.018+w.fatigue*.02,.6,6.) if acted else 2.
func finish_batch(b,now:float)->bool:
	if current.is_empty() or b.contract!=current.recipe or b.phase!=2:return false
	var last:bool=current.done+1==current.batches
	var on_time:bool=now<=current.due
	var award:=int(current.price*.10) if last and on_time and current.urgent else 0
	var fine:=int(current.price*.15) if last and not on_time else 0
	if not b.ship(current.price+award-fine):return false
	current.cost+=b.last_cost;current.done+=1
	if not last:
		b.accept(current.recipe);return true
	bonuses+=award;penalties+=fine;completed+=1
	if not on_time:late+=1
	var complaint:bool=current.quality<90
	if complaint:
		returns+=1;refund_due+=int(current.price*current.batches*.25);rating=maxi(0,rating-8)
	else:rating=clampi(rating+(3 if on_time else -4),0,100)
	if assigned!=-1:team_done+=1
	current["result"]="Рекламация" if complaint else ("Принято" if on_time else "Просрочка")
	current["payout"]=current.price*current.batches+award-fine
	history.append(current.duplicate(true))
	if history.size()>20:history.pop_front()
	notice="Заказ №%d: %s"%[current.id,current.result];current={};stop_assignment();return true
func refund(b)->bool:
	if refund_due<=0 or not b.debit("refund","Возврат по рекламации",refund_due):return false
	refunds+=refund_due;refund_due=0;rating=mini(100,rating+2);return true
func finance(b,amount:int,day:int)->bool:
	if not active or amount!=5000 or debt>0:return false
	b.credit("Кредит / основной долг",amount);debt=amount;borrowed+=amount;loan_day=day;return true
func repay(b)->bool:
	if debt<=0:return false
	var amount:=mini(1000,debt)
	if not b.debit("loan","Погашение основного долга",amount):return false
	debt-=amount;principal_paid+=amount;return true
func buy_property(b,day:int)->bool:
	if rank!=3 or owned or not b.debit("property","Выкуп производственного помещения",14000):return false
	owned=true;rank=4;b.rented=true;b.rent_day=day;return true
func advertise(b)->bool:
	if rank<3 or brand>=5 or not b.debit("marketing","Реклама предприятия",600):return false
	brand+=1;rating=mini(100,rating+2);return true
func rescue(b,day:int)->bool:
	if not insolvency or recovered or b.budget>2000:return false
	b.credit("Антикризисная субсидия",5000);recovered=true;insolvency=false;rating=maxi(0,rating-10)
	notice="Антикризисная программа: 5 000 ₽";pay_day=day;return true
func payroll(b,day:int,minute:float)->void:
	if day<pay_day or (day==pay_day and arrears==0):return
	var through:=day if minute>=1020. else day-1
	while pay_day<through:
		pay_day+=1
		if posmod(pay_day,7)>=5:continue
		for i in STAFF:
			var w:Dictionary=staff[i]
			if w.employed:
				arrears+=w.salary
				w.motivation=clampi(w.motivation+(4 if w.salary>=280 else -3),0,100)
	if arrears>0 and b.debit("staff","Фонд оплаты труда",arrears):wages+=arrears;arrears=0
	if arrears>0:
		insolvency=true
func supply(b,now:float)->void:
	if not auto_buy or insolvency:return
	var forecast:=plan(b)
	for id in E.SUPPLIES:
		var target:int=mini(20,maxi(strategy.reorder,forecast.needs[id]+strategy.reorder))
		if b.stock[id]<target and not b.deliveries.any(func(d):return d.id==id):
			var qty:=mini(20,maxi(5,target-b.stock[id]))
			var q:Dictionary=b.quote(id,qty,strategy.supplier)
			if not q.is_empty() and b.budget-q.cost>=strategy.reserve:b.order_from(id,qty,now,strategy.supplier)
func tick(b,dt:float,day:int,minute:float,now:float,working:bool,power:bool,at_station:bool=true)->void:
	visual_remaining=maxf(0.,visual_remaining-dt)
	if not active:return
	if not current.is_empty() and b.contract.is_empty():b.accept(current.recipe)
	payroll(b,day,minute);train_tick(now)
	var interest_blocked:=false
	if debt>0 and day>loan_day:
		var fee:int=mini(1000,50*(day-loan_day))
		if b.debit("interest","Проценты по кредиту",fee):interest+=fee;loan_day=day
		else:interest_blocked=true
	# Do not clear distress merely because cash is >500 while an interest payment is still blocked.
	insolvency=arrears>0 or interest_blocked or (insolvency and b.budget<500)
	for i in STAFF:
		if i!=assigned or not working:staff[i].fatigue=maxf(0.,staff[i].fatigue-dt*.3)
	supply_timer-=dt
	if supply_timer<=0.:
		supply_timer=1.;supply(b,now)
	work(b,dt,working and at_station,power)
func snapshot()->Dictionary:
	var d={}
	for k in ["active","rank","staff","learner","instructor","training_until","trained","assigned","cooldown","team_done","wages","arrears","pay_day","rating","brand","debt","borrowed","principal_paid","interest","loan_day","owned","recovered","insolvency","auto_buy","market_day","next_id","offers","queue","history","current","completed","late","bonuses","penalties","returns","refund_due","refunds","strategy"]:
		var v=get(k);d[k]=v.duplicate(true) if v is Array or v is Dictionary else v
	return d
static func valid_job(j:Variant,done:bool=false)->bool:
	if not j is Dictionary or not j.has_all(["id","recipe","customer","price","batches","done","due","urgent","quality","cost"]):return false
	if not E.RECIPE.has(j.recipe) or j.customer not in CUSTOMERS or not j.urgent is bool or not j.due is float or not is_finite(j.due) or j.due<0:return false
	for k in ["id","price","batches","done","quality","cost"]:
		if not j[k] is int or j[k]<0:return false
	if done and (not j.has_all(["result","payout"]) or j.result not in ["Рекламация","Принято","Просрочка"] or not j.payout is int or j.payout<0):return false
	return j.id>0 and j.price>0 and j.batches in [1,2] and j.done<=j.batches and j.quality<=100 and (j.done==j.batches if done else j.done<j.batches)
static func valid(d:Variant)->bool:
	if not d is Dictionary or not d.has_all(["active","rank","staff","learner","instructor","training_until","trained","assigned","cooldown","team_done","wages","arrears","pay_day","rating","brand","debt","borrowed","principal_paid","interest","loan_day","owned","recovered","insolvency","auto_buy","market_day","next_id","offers","queue","history","current","completed","late","bonuses","penalties","returns","refund_due","refunds"]):return false
	for k in ["active","owned","recovered","insolvency","auto_buy"]:
		if not d[k] is bool:return false
	for k in ["rank","learner","instructor","trained","assigned","team_done","wages","arrears","pay_day","rating","brand","debt","borrowed","principal_paid","interest","loan_day","market_day","next_id","completed","late","bonuses","penalties","returns","refund_due","refunds"]:
		if not d[k] is int or d[k]<(-1 if k in ["learner","instructor","assigned","pay_day","loan_day","market_day"] else 0):return false
	if d.rank>4 or d.owned!=(d.rank==4) or d.rating>100 or d.brand>5 or d.next_id<1 or d.debt!=d.borrowed-d.principal_paid or d.late>d.completed or d.returns>d.completed or d.team_done>d.completed:return false
	if not d.training_until is float or not is_finite(d.training_until) or d.training_until< -1. or not d.cooldown is float or not is_finite(d.cooldown) or d.cooldown<0:return false
	if not d.staff is Dictionary or d.staff.size()!=STAFF.size() or not d.staff.has_all(STAFF):return false
	for i in STAFF:
		var w=d.staff[i]
		if not w is Dictionary or not w.has_all(["employed","skill","xp","salary","motivation","fatigue"]) or not w.employed is bool:return false
		for k in ["skill","xp","salary","motivation"]:
			if not w[k] is int:return false
		if w.skill<1 or w.skill>5 or w.xp<0 or w.salary<150 or w.salary>420 or w.motivation<0 or w.motivation>100 or not w.fatigue is float or not is_finite(w.fatigue) or w.fatigue<0 or w.fatigue>100:return false
	if d.learner!=-1 and (not d.staff.has(d.learner) or not d.staff[d.learner].employed):return false
	if d.training_until>=0. and (d.learner==-1 or d.instructor<0 or d.instructor==d.learner or (d.instructor!=0 and (not d.staff.has(d.instructor) or not d.staff[d.instructor].employed))):return false
	if d.training_until<0. and d.instructor!=-1:return false
	if not d.current is Dictionary or (not d.current.is_empty() and not valid_job(d.current)):return false
	if d.assigned!=-1 and (not d.staff.has(d.assigned) or not d.staff[d.assigned].employed or d.current.is_empty()):return false
	if d.has("strategy"):
		var st=d.strategy
		if not st is Dictionary or not st.has_all(default_strategy().keys()) or not E.SUPPLIERS.has(st.supplier) or st.reserve not in [500,1500,3000] or st.reorder not in [2,4,6]:return false
		for k in ["wins","losses","expired"]:
			if not st[k] is int or st[k]<0:return false
	var ids:Array=[]
	if not d.current.is_empty():
		if d.current.id>=d.next_id:return false
		ids.append(d.current.id)
	for k in ["offers","queue","history"]:
		if not d[k] is Array or d[k].size()>{ "offers":3,"queue":6,"history":20}[k]:return false
		for j in d[k]:
			if not valid_job(j,k=="history") or j.id in ids or j.id>=d.next_id:return false
			ids.append(j.id)
	return true
func restore(d:Dictionary)->void:
	visual_action="";visual_station="";visual_remaining=0.
	strategy=default_strategy();supply_timer=0.
	for k in snapshot():
		if d.has(k):set(k,d[k].duplicate(true) if d[k] is Array or d[k] is Dictionary else d[k])
