extends RefCounted
## Campaign M17–M64. Objectives read the real simulation; this state never fabricates production.
const CHAPTERS=["Самостоятельная работа","Бригада","Мастерская","Логистика","Новые технологии","Автоматизация","Своё производство","Большой контракт"]
# Title, instruction, objective metric, threshold, enterprise grant.
const TASKS=[
 ["Самостоятельная смена","Начни управленческую карьеру на компьютере мастера.","management",1,500],
 ["Проверенная партия","Доведи общее число отгруженных партий колёс до пяти.","shipments",5,600],
 ["Пополнение запасов","Закажи материалы и дождись поступления минимум двух единиц.","inbound",2,500],
 ["Соседнее помещение","Открой склад, оформи аренду дополнительного помещения.","rented",1,800],
 ["Точная обработка","Выполни первый цикл электроэрозии на специальном заказе.","edm",1,650],
 ["Первый клиент","Заверши контракт из управленческой очереди.","contracts",1,1000],
 ["У наставника","Заверши обучение одного сотрудника.","trained",1,500],
 ["Бригадир","Получи повышение через компьютер мастера.","rank",1,800],
 ["Команда в деле","Назначь сотрудника на спецзаказ и отгрузи результат.","team",1,1000],
 ["Условия труда","Подними зарплату хотя бы одному сотруднику до 280 ₽ за смену.","salary",280,500],
 ["Второй ученик","Заверши обучение ещё одного сотрудника (всего два).","trained",2,650],
 ["Мастер смены","Получи второе повышение.","rank",2,1000],
 ["Точный инструмент","Купи улучшенный гайковёрт.","tool",1,650],
 ["Новая скорость","Модернизируй привод пилы.","saw",1,600],
 ["Чистая ступица","Установи улучшенный привод дробеструя.","prep",1,600],
 ["Токарный участок","Модернизируй токарный привод.","lathe",1,800],
 ["Тяжёлая форма","Купи гидравлический стол для заливочной.","table",1,650],
 ["Плановое ТО","Проведи оплачиваемое обслуживание оборудования через экран ТО или пульт спецстанка.","repairs",1,500],
 ["Площадь для роста","Открой отдельный логистический модуль.","hall",1,1500],
 ["Первая рохля","Приобрети рохлю.","jack",1,700],
 ["До подъёмника","Перевези палету и подними её на грузовой платформе.","delivered",1,850],
 ["Штабелёр","Приобрети штабелёр.","stacker",1,900],
 ["Погрузчик","Приобрети погрузчик.","forklift",1,1200],
 ["Три поставки","Доставь три палеты суммарно через грузовую платформу.","delivered",3,1200],
 ["Большой диаметр","Приобрети токарный ДИП-300.","dip",1,1800],
 ["Токарный ЧПУ","Установи токарный станок с ЧПУ.","cnc_lathe",1,2000],
 ["Крупная ступица","Пройди обработку крупной ступицы на токарном ЧПУ.","heavy",1,1200],
 ["Раскрой металла","Установи лазерный станок.","laser",1,2200],
 ["Новый фрезерный","Установи фрезерный ЧПУ.","cnc_mill",1,2000],
 ["Пластина кронштейна","Заверши цикл пластины на фрезерном ЧПУ.","plate",1,1200],
 ["Автоматическое дозирование","Купи модуль автоматической заливки.","auto",1,1000],
 ["Печи под контролем","Купи блок управления печами.","oven",1,1000],
 ["Автоматизация пресса","Установи модернизированный блок пресса.","press",1,1000],
 ["Робот на сборке","Установи роботизированный модуль.","robot",1,1300],
 ["Первый автопроход","Включи линию, подготовь заготовку и форму; выполни минимум 15 автоматических действий.","line_ops",15,800],
 ["Партия с линии","Отгрузи одну партию при включённой автоматизации.","line_shipments",1,1300],
 ["Доверие клиентов","Достигни рейтинга предприятия 55.","rating",55,700],
 ["Директор","Заверши три контракта с нужным рейтингом и получи повышение.","rank",3,1500],
 ["Имя предприятия","Запусти рекламную кампанию.","brand",1,800],
 ["Вторая смена","Включи вторую смену и дождись её оплаченного запуска в рабочий день после 17:00.","shift_cost",600,1000],
 ["Автозакупки","Включи автоматическое пополнение складских остатков.","auto_buy",1,600],
 ["Собственный цех","Выкупи помещение за 14 000 ₽ через финансовый раздел.","owned",1,2500],
 ["Портфель заказов","Доведи число завершённых управленческих контрактов до пяти.","contracts",5,1800],
 ["Помощь коллегам","Заверши и получи награду за любое побочное поручение.","side_done",1,700],
 ["Не по плану","Разреши хотя бы одно внеплановое событие.","events_done",1,700],
 ["Готовность к приёмке","Погаси задолженность по зарплате, кредиту и рекламациям; держи резерв 1000 ₽.","ready",1,1000],
 ["Главный заказ","Прими финальный контракт и сдай обе партии в срок, без рекламации.","final_won",1,2000],
 ["Дальше — твой завод","Выбери дальнейшую стратегию предприятия и заверши кампанию.","ending",1,0]]
const SIDES=[
 ["Запас на завтра","Поступление трёх единиц материалов","inbound",3,300],
 ["Подменить коллегу","Одна дополнительная отгрузка колёс","shipments",1,400],
 ["Шефство","Одно дополнительное обучение","trained",1,300],
 ["Профилактика","Оплаченное обслуживание на 120 ₽ или больше","repairs",120,300],
 ["Помочь складу","Одна дополнительная доставка палеты","delivered",1,350],
 ["Ответственный заказ","Один дополнительный контракт коллектива","team",1,450]]
const EVENTS=[
 ["Срочный расход","Поставщик предлагает доставку расходников вне графика.","Заплатить 360 ₽ и получить 3 ед. стали","Отложить закупку: без расходов"],
 ["Письмо клиента","Заказчик просит дополнительное подтверждение качества.","Выделить 250 ₽ на проверку: +3 рейтинга","Отказаться: −2 рейтинга"],
 ["Предложение обучения","Наставник предлагает короткий дополнительный инструктаж.","Выделить 200 ₽: +8 мотивации штатным сотрудникам","Перенести: −2 мотивации"],
 ["Счёт за расходники","Поставщик предлагает пополнить запас воды.","Заплатить 165 ₽ и получить 3 ед. воды","Отложить покупку: без расходов"]]
const ACHIEVEMENTS=[
 ["first5","Первые десять колёс","shipments",5],["mentor","Наставник","trained",2],["leader","Мастер смены","rank",2],["cargo","Три палеты","delivered",3],["line","Автоматизация","line_shipments",1],["owner","Свой цех","owned",1],["reliable","Надёжный поставщик","rating",65],["team","Командная работа","team",3],["market","Победа в тендере","tender_wins",1],["final","Главный заказ","final_won",1],["campaign","Карьера пройдена","complete",1],["helper","Помощь коллегам","side_done",3]]
const ENDINGS=["Мастер своего дела","Люди прежде всего","Новый промышленный лидер"]
const END_TEXT=["Ставка на качество, надёжность и развитие технологии. Завод продолжает выполнять заказы.","Ставка на квалификацию, наставничество и стабильную команду. Завод открыт для новых заказов.","Ставка на автоматизацию и расширение производства. Завод открыт для новых заказов."]
var stage:=0
var grants:=0
var side:=-1
var side_base:=0
var side_done:=0
var side_counts:Array=[0,0,0,0,0,0]
var side_days:Array=[-1,-1,-1,-1,-1,-1]
var event_id:=-1
var event_day:=-1
var events_done:=0
var event_choices:Array=[]
var final_id:=-1
var final_won:=false
var ending:=-1
var tender_day:=-1
var tender_wins:=0
var tender_losses:=0
var achievements:Array=[]
func reset()->void:
	stage=0;grants=0;side=-1;side_base=0;side_done=0;side_counts=[0,0,0,0,0,0];side_days=[-1,-1,-1,-1,-1,-1];event_id=-1;event_day=-1;events_done=0;event_choices=[];final_id=-1;final_won=false;ending=-1;tender_day=-1;tender_wins=0;tender_losses=0;achievements=[]
func completed()->bool:return stage==TASKS.size()
func title()->String:return "Свободная игра" if completed() else "M%02d · %s"%[stage+17,TASKS[stage][0]]
func value(g:Node,key:String)->int:
	var m=g.facility.management;var b=g.facility.business;var u=g.upgrades.state;var l=g.logistics.state
	match key:
		"management":return int(m.active)
		"shipments":return g.production.state.shipments
		"inbound":
			var count:=0
			for n in u.inbound.values():count+=n
			return count
		"rented":return int(b.rented or m.owned)
		"edm":return b.machines.edm.cycles
		"contracts":return m.completed
		"trained":return m.trained
		"rank":return m.rank
		"team":return m.team_done
		"salary":
			var highest:=0
			for w in m.staff.values():
				if w.employed:highest=maxi(highest,w.salary)
			return highest
		"repairs":return b.repairs
		"hall":return int(l.hall)
		"delivered":return l.delivered
		"heavy":return b.machines.cnc_lathe.cycles
		"plate":return b.machines.cnc_mill.cycles
		"line_ops":return u.line_ops
		"line_shipments":return u.line_shipments
		"rating":return m.rating
		"brand":return m.brand
		"shift_cost":return u.shift_cost
		"auto_buy":return int(m.auto_buy)
		"owned":return int(m.owned)
		"side_done":return side_done
		"events_done":return events_done
		"ready":return int(m.active and m.owned and m.arrears==0 and m.debt==0 and m.refund_due==0 and not m.insolvency and b.budget>=1000)
		"final_won":return int(final_won)
		"ending":return int(ending>=0)
		"complete":return int(completed())
		"tender_wins":return tender_wins
	if l.fleet.has(key):return int(l.fleet[key].bought)
	if b.PRICE.has(key):return int(key in b.installed)
	return int(key in u.installed)
func available(g:Node)->bool:return g.career.state.active and g.probation.qualified()
func ready(g:Node)->bool:
	return available(g) and not completed() and value(g,TASKS[stage][2])>=TASKS[stage][3]
func claim(g:Node)->bool:
	if not ready(g):return false
	var t:Array=TASKS[stage];var message:=title()+" — выполнено"
	if t[4]>0:g.facility.business.credit("Целевой грант / M%02d"%(stage+17),t[4]);grants+=t[4]
	stage+=1;g.session.emit_event("mission",message);tick(g);return true
func accept_side(g:Node,id:int)->bool:
	if not available(g) or side>=0 or id<0 or id>=SIDES.size() or side_days[id]>=g.session.day():return false
	side=id;side_base=value(g,SIDES[id][2]);g.session.emit_event("mission","Поручение: "+SIDES[id][0]);return true
func claim_side(g:Node)->bool:
	if not available(g) or side<0 or value(g,SIDES[side][2])-side_base<SIDES[side][3]:return false
	g.facility.business.credit("Поручение / "+SIDES[side][0],SIDES[side][4]);side_done+=1;side_counts[side]+=1;side_days[side]=g.session.day();side=-1;side_base=0;tick(g);return true
func cancel_side()->void:side=-1;side_base=0
func handle_event(g:Node,pay:bool)->bool:
	if not available(g) or event_id<0:return false
	var b=g.facility.business;var m=g.facility.management
	if pay:
		var cost:int=[360,250,200,165][event_id]
		if not b.debit("event",EVENTS[event_id][0],cost):return false
		match event_id:
			0:b.change_stock("steel",3)
			1:m.rating=mini(100,m.rating+3)
			2:
				for w in m.staff.values():
					if w.employed:w.motivation=mini(100,w.motivation+8)
			3:b.change_stock("water",3)
	else:
		if event_id==1:m.rating=maxi(0,m.rating-2)
		if event_id==2:
			for w in m.staff.values():
				if w.employed:w.motivation=maxi(0,w.motivation-2)
	event_choices.append({"day":event_day,"event":event_id,"paid":pay})
	if event_choices.size()>24:event_choices.pop_front()
	g.session.emit_event("event",EVENTS[event_id][0]+": "+EVENTS[event_id][2 if pay else 3])
	event_id=-1;event_day=maxi(event_day,g.session.day());events_done+=1;tick(g);return true
func tender(g:Node,discount:int)->bool:
	if not available(g) or discount not in [0,5,10]:return false
	var m=g.facility.management;var b=g.facility.business;var day:int=g.session.day()
	if not m.active or m.rank<1 or tender_day==day or m.queue.size()>=6:return false
	var rival:int=m.competing_price("precision",day%3,day)
	var bid:=roundi(float(b.REVENUE.precision)*(1.-discount/100.))
	tender_day=day
	if bid-(m.rating-50)*15-m.brand*50>rival:
		tender_losses+=1;g.session.emit_event("market","Тендер проигран: победил "+m.COMPETITORS[day%3]);return true
	m.queue.append({"id":m.next_id,"recipe":"precision","customer":"ТехПарк","price":bid,"batches":1,"done":0,"due":g.session.minutes+480.,"urgent":false,"quality":100,"cost":0})
	m.next_id+=1;tender_wins+=1;g.session.emit_event("market","Тендер выигран: заказ в очереди");tick(g);return true
func final_offer(g:Node)->bool:
	if not available(g) or stage!=46 or final_won or final_id>=0 or value(g,"ready")==0:return false
	var m=g.facility.management;var b=g.facility.business
	if not m.current.is_empty() or not b.contract.is_empty() or m.queue.size()>=6:return false
	final_id=m.next_id;m.next_id+=1
	m.queue.push_front({"id":final_id,"recipe":"heavy","customer":"СеверТранс","price":6000,"batches":2,"done":0,"due":g.session.minutes+720.,"urgent":true,"quality":100,"cost":0})
	g.session.emit_event("mission","Главный контракт №%d: две партии крупных ступиц"%final_id);return true
func ending_available(g:Node,id:int)->bool:
	if stage!=47 or not final_won or ending>=0:return false
	var m=g.facility.management
	match id:
		0:return m.rating>=55
		1:return m.trained>=2 and value(g,"salary")>=280
		2:return value(g,"line_shipments")>=1 and value(g,"owned")==1
	return false
func select_ending(g:Node,id:int)->bool:
	if not ending_available(g,id):return false
	ending=id
	var m=g.facility.management
	match id:
		0:m.rating=mini(100,m.rating+5)
		1:
			for w in m.staff.values():
				if w.employed:w.motivation=mini(100,w.motivation+15)
		2:g.facility.business.credit("Инвестиция / стратегия расширения",1000)
	return claim(g)
func tick(g:Node)->void:
	if not available(g):return
	var m=g.facility.management
	if final_id>=0 and not final_won:
		for job in m.history:
			if job.id==final_id:
				if job.result=="Принято":final_won=true;g.session.emit_event("mission","Главный заказ принят без рекламации")
				else:g.session.emit_event("mission","Главный заказ не принят. Исправь причины и возьми повторный контракт.");final_id=-1
				break
		if not final_won and final_id>=0 and m.current.get("id",-1)!=final_id and not m.queue.any(func(j):return j.id==final_id):final_id=-1
	if m.active and event_id<0 and event_day<g.session.day() and g.session.weekday()<5 and g.session.minute_of_day()>=480. and g.session.minute_of_day()<1020.:
		event_day=g.session.day()
		# Deterministic per playthrough day, varies by player profile.
		event_id=posmod(hash(g.career.state.name_text+str(event_day)),EVENTS.size())
		g.session.emit_event("event","Новое внеплановое событие: "+EVENTS[event_id][0])
	for a in ACHIEVEMENTS:
		if a[0] not in achievements and value(g,a[2])>=a[3]:
			achievements.append(a[0]);g.session.emit_event("achievement","Достижение: "+a[1])
func snapshot()->Dictionary:
	var d={}
	for k in ["stage","grants","side","side_base","side_done","side_counts","side_days","event_id","event_day","events_done","event_choices","final_id","final_won","ending","tender_day","tender_wins","tender_losses","achievements"]:
		var x=get(k);d[k]=x.duplicate(true) if x is Array else x
	return d
static func valid(d:Variant)->bool:
	if not d is Dictionary or not d.has_all(["stage","grants","side","side_base","side_done","side_counts","side_days","event_id","event_day","events_done","event_choices","final_id","final_won","ending","tender_day","tender_wins","tender_losses","achievements"]):return false
	for k in ["stage","grants","side","side_base","side_done","event_id","event_day","events_done","final_id","ending","tender_day","tender_wins","tender_losses"]:
		if not d[k] is int or d[k]<(-1 if k in ["side","event_id","event_day","final_id","ending","tender_day"] else 0):return false
	if d.stage>TASKS.size() or d.side>=SIDES.size() or d.event_id>=EVENTS.size() or d.ending>=ENDINGS.size() or d.final_id==0 or not d.final_won is bool:return false
	var sum_grant:=0
	for i in d.stage:sum_grant+=TASKS[i][4]
	if sum_grant!=d.grants or (d.stage==48)!=(d.ending>=0) or d.stage>=47 and not d.final_won or d.final_won and d.final_id<1 or d.stage<46 and d.final_id!=-1:return false
	if not d.side_counts is Array or d.side_counts.size()!=SIDES.size():return false
	if not d.side_days is Array or d.side_days.size()!=SIDES.size():return false
	for i in d.side_days.size():
		if not d.side_days[i] is int or d.side_days[i]<-1 or (d.side_days[i]<0)!=(d.side_counts[i]==0):return false
	var total:=0
	for n in d.side_counts:
		if not n is int or n<0:return false
		total+=n
	if total!=d.side_done or (d.side==-1 and d.side_base!=0):return false
	if not d.event_choices is Array or d.event_choices.size()!=mini(d.events_done,24):return false
	var previous:=-1
	for e in d.event_choices:
		if not e is Dictionary or not e.has_all(["day","event","paid"]) or not e.day is int or e.day<=previous or e.day>d.event_day or not e.event is int or e.event<0 or e.event>=EVENTS.size() or not e.paid is bool:return false
		previous=e.day
	if d.event_id>=0 and d.event_day<=previous:return false
	if not d.achievements is Array or d.achievements.size()>ACHIEVEMENTS.size():return false
	var seen:Array=[]
	for id in d.achievements:
		if id in seen or not ACHIEVEMENTS.any(func(a):return a[0]==id):return false
		seen.append(id)
	return true
func restore(d:Dictionary)->void:
	for k in snapshot():set(k,d[k].duplicate(true) if d[k] is Array else d[k])
