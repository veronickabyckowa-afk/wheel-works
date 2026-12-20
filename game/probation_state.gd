extends RefCounted
## Campaign continuation. The first-day state remains compatible with version 0.11.
const TASKS=[
 ["M09","Маркировка деталей","У мастера определи подшипник по карте изделия."],
 ["M10","Поставка","Прими четыре учебных подшипника у кладовщика Павла."],
 ["M11","Заготовка","Выполни распил по текущей карте заказа."],
 ["M12","Токарный пост","Обработай заготовку на новом пульте токарного станка."],
 ["M13","Партия колёс","Отгрузи не менее пяти колёс (три партии по два)."],
 ["M14","Причина брака","Разбери с наставником учебный случай недолива."],
 ["M15","Срочное поручение","Прими поручение у мастера и отгрузи ещё одну партию до срока."],
 ["M16","Экзамен","Ответь на три квалификационных вопроса у наставника."]]
const QUESTIONS=[[
 "Что проверяется перед игровым пуском?","Комплект СИЗ, осмотр, фиксация","Только количество готовых деталей"],["Что делать при дефекте?","Скрыть его в коробке","Передать на контроль и исправление"],["Если обнаружена неисправность?","Остановить игровой цикл и сообщить мастеру","Продолжить заказ"]]
const ANSWERS=[0,1,0]
var stage:=0
var xp:=0
var errors:=0
var attempts:=0
var correct:=0
var shipment_base:=-1
var urgent_deadline:=-1.
var urgent_base:=-1
var urgent_bonus:=0
var late:=0
var wallet:=0
var last_pay_day:=0
var pay_count:=0
var last_fines:=0
var daily_day:=-1
var daily_base:=0
var daily_done:=false
func reset()->void:
	stage=0;xp=0;errors=0;attempts=0;correct=0;shipment_base=-1;urgent_deadline=-1.;urgent_base=-1;urgent_bonus=0;late=0;wallet=0;last_pay_day=0;pay_count=0;last_fines=0;daily_day=-1;daily_base=0;daily_done=false
func qualified()->bool:return stage==8
func rank()->String:return "Рабочий 2-го разряда" if qualified() else "Стажёр · испытательный срок"
func finish()->bool:
	if stage>=8:return false
	stage+=1;xp+=35;return true
func answer(i:int)->bool:
	if stage!=7 or i<0 or i>1 or correct>=3:return false
	if i!=ANSWERS[correct]:errors+=1;attempts+=1;correct=0;return false
	correct+=1
	if correct==3:finish()
	return true
func choose(expected:bool)->bool:
	if stage not in [0,5]:return false
	if not expected:errors+=1;return false
	return finish()
func begin_urgent(now:float,shipments:int)->bool:
	if stage!=6 or urgent_deadline>=0:return false
	urgent_deadline=now+480.;urgent_base=shipments;return true
func observe(step:int,shipments:int,now:float)->String:
	if stage==2 and step==1:finish();return "Распил принят"
	if stage==3 and step==2:shipment_base=shipments;finish();return "Токарная обработка принята"
	if stage==4 and shipment_base>=0 and shipments-shipment_base>=3:finish();return "Партия принята: не менее пяти колёс"
	if stage==6 and urgent_deadline>=0:
		if now>urgent_deadline:
			urgent_deadline=-1.;urgent_base=-1;late+=1;errors+=1;return "Срок поручения истёк. Получи новое у мастера."
		if shipments>urgent_base:
			urgent_bonus+=300;wallet+=300;urgent_deadline=-1.;urgent_base=-1;finish();return "Срочное поручение принято, +300 ₽"
	return ""
func settle(day:int,minute:float,fines:int)->int:
	if day<=last_pay_day or posmod(day,7)>=5 or minute<960.:return -1
	var payment:=maxi(0,(1700 if qualified() else 1200)-maxi(0,fines-last_fines))
	last_pay_day=day;last_fines=fines;pay_count+=1;wallet+=payment;return payment
func daily(day:int,shipments:int)->bool:
	if not qualified() or daily_day>=day:return false
	daily_day=day;daily_base=shipments;daily_done=false;return true
func claim_daily(day:int,shipments:int)->bool:
	if daily_day!=day or daily_done or shipments<=daily_base:return false
	daily_done=true;wallet+=200;return true
func snapshot()->Dictionary:return {"stage":stage,"xp":xp,"errors":errors,"attempts":attempts,"correct":correct,"shipment_base":shipment_base,"urgent_deadline":urgent_deadline,"urgent_base":urgent_base,"urgent_bonus":urgent_bonus,"late":late,"wallet":wallet,"last_pay_day":last_pay_day,"pay_count":pay_count,"last_fines":last_fines,"daily_day":daily_day,"daily_base":daily_base,"daily_done":daily_done}
static func valid(d:Variant)->bool:
	if not d is Dictionary or not d.has_all(["stage","xp","errors","attempts","correct","shipment_base","urgent_deadline","urgent_base","urgent_bonus","late","wallet","last_pay_day","pay_count","last_fines","daily_day","daily_base","daily_done"]):return false
	for k in ["stage","xp","errors","attempts","correct","shipment_base","urgent_base","urgent_bonus","late","wallet","last_pay_day","pay_count","last_fines","daily_day","daily_base"]:
		if not d[k] is int or d[k] < (-1 if k in ["shipment_base","urgent_base","daily_day"] else 0):return false
	if d.stage>8 or d.correct>3 or d.xp!=d.stage*35 or (d.stage==8)!=(d.correct==3) or d.stage<7 and d.correct!=0 or d.attempts>d.errors or d.late>d.errors or not d.daily_done is bool:return false
	if not d.urgent_deadline is float or not is_finite(d.urgent_deadline) or d.urgent_deadline< -1. or (d.urgent_deadline>=0)!=(d.urgent_base>=0):return false
	if d.stage>=4 and d.shipment_base<0 or d.stage<4 and d.shipment_base!=-1 or d.stage<6 and d.urgent_deadline!=-1. or d.stage>=7 and d.urgent_bonus!=300:return false
	if d.stage<7 and d.urgent_bonus!=0 or d.wallet<d.urgent_bonus or d.daily_done and d.daily_day<0:return false
	return true
func restore(d:Dictionary)->void:
	for k in snapshot():set(k,d[k])
