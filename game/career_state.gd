extends RefCounted
## First playable chapter; all rewards and qualification rules are fictional balancing.
const TASKS=[
 ["M01","Пропуск","Подойди к окну КПП и получи пропуск."],
 ["M02","Знакомство","Найди наставника Сергея у входа в цех."],
 ["M03","Спецодежда","Забери комплект в раздевалке."],
 ["M04","Инструктаж","Вернись к Сергею и ответь на три вопроса."],
 ["M05","Экскурсия","Осмотри четыре указателя: металл, заливка, сборка, склад."],
 ["M06","Комплект со склада","Возьми коробку учебных деталей и доставь на учебный стол."],
 ["M07","Первое колесо","Возьми ключ на учебном посту сборки, затяни четыре крепления и попроси наставника принять работу."],
 ["M08","Конец смены","Вернись на КПП, закрой смену и получи расчёт."]]
const SIGNS=["metal","casting","assembly","warehouse"]
const SKILLS=["Безопасность","Ориентация","Логистика","Сборка"]
const QUESTIONS=[
 ["Можно ли начать работу без разрешения наставника?","Нет, сначала допуск","Да, если тороплюсь"],
 ["На пульте появился сигнал неисправности. Что делать?","Продолжать до конца заказа","Сообщить наставнику и остановить учебную операцию"],
 ["Заготовка движется. Можно ли осматривать её вблизи?","Дождаться остановки","Можно"]]
const ANSWERS=[0,1,0]
var active:=false
var name_text:="Стажёр"
var appearance:=0
var mission:=0
var correct:=0
var visited:Array=[]
var kit:=0 # 0 warehouse, 1 held, 2 delivered
var xp:=0
var skills:Array=[0,0,0,0]
var balance:=0
var reputation:=0
var mistakes:=0
var paid:=false
var fine_base:=0
func reset()->void:
	active=false;name_text="Стажёр";appearance=0;mission=0;correct=0;visited=[];kit=0;xp=0;skills=[0,0,0,0];balance=0;reputation=0;mistakes=0;paid=false;fine_base=0
func begin(n:String,a:int)->bool:
	n=n.strip_edges()
	if n.is_empty() or n.length()>24 or "\n" in n or "\r" in n or a<0 or a>2:return false
	reset();active=true;name_text=n;appearance=a;balance=500;return true
func finish()->bool:
	if not active or mission>=8:return false
	xp+=20;reputation+=1
	match mission:
		3:skills[0]+=1
		4:skills[1]+=1
		5:skills[2]+=1
		6:skills[3]+=1
	mission+=1;return true
func answer(i:int)->bool:
	if not active or mission!=3 or i<0 or i>1 or correct>=3:return false
	if i!=ANSWERS[correct]:
		mistakes+=1;reputation-=1;return false
	correct+=1
	if correct==3:finish()
	return true
func sign(id:String)->bool:
	if not active or mission!=4 or id not in SIGNS or id in visited:return false
	visited.append(id)
	if visited.size()==4:finish()
	return true
func take_kit()->bool:
	if not active or mission!=5 or kit!=0:return false
	kit=1;return true
func deliver_kit()->bool:
	if not active or mission!=5 or kit!=1:return false
	kit=2;return finish()
func settle(fines:int)->bool:
	if not active or mission!=7 or paid:return false
	var deduction:=maxi(0,fines-fine_base)
	var premium:=100 if mistakes==0 and deduction==0 else 0
	balance+=maxi(0,1200+premium-deduction);paid=true;return finish()
func snapshot()->Dictionary:
	return {"active":active,"name":name_text,"appearance":appearance,"mission":mission,"correct":correct,"visited":visited.duplicate(),"kit":kit,"xp":xp,"skills":skills.duplicate(),"balance":balance,"reputation":reputation,"mistakes":mistakes,"paid":paid,"fine_base":fine_base}
static func valid(v:Variant)->bool:
	if not v is Dictionary or not v.has_all(["active","name","appearance","mission","correct","visited","kit","xp","skills","balance","reputation","mistakes","paid","fine_base"]):return false
	if not v.active is bool or not v.paid is bool or not v.name is String or v.name.strip_edges().is_empty() or v.name.length()>24 or "\n" in v.name or "\r" in v.name:return false
	for k in ["appearance","mission","correct","kit","xp","balance","reputation","mistakes","fine_base"]:
		if not v[k] is int:return false
	if v.appearance<0 or v.appearance>2 or v.mission<0 or v.mission>8 or v.correct<0 or v.correct>3 or v.kit<0 or v.kit>2 or v.balance<0 or v.mistakes<0 or v.fine_base<0:return false
	if not v.visited is Array or v.visited.size()>4 or not v.skills is Array or v.skills.size()!=4:return false
	var unique: Dictionary={}
	for s in v.visited:
		if s not in SIGNS or unique.has(s):return false
		unique[s]=true
	for s in v.skills:
		if not s is int or s<0 or s>1:return false
	if not v.active and (v.mission!=0 or v.balance!=0 or v.mistakes!=0 or v.kit!=0):return false
	if v.active and (v.balance<500 or v.balance>1800 or (not v.paid and v.balance!=500)):return false
	if v.xp!=v.mission*20 or v.reputation!=v.mission-v.mistakes or v.paid!=(v.mission==8):return false
	if (v.mission>3)!=(v.correct==3) or (v.mission>4)!=(v.visited.size()==4) or (v.mission>5)!=(v.kit==2):return false
	if v.mission<3 and v.correct!=0 or v.mission<4 and not v.visited.is_empty() or v.mission<5 and v.kit!=0:return false
	for i in 4:
		if v.skills[i]!=int(v.mission>i+3):return false
	return true
func restore(v:Dictionary)->void:
	active=v.active;name_text=v.name;appearance=v.appearance;mission=v.mission;correct=v.correct;visited=v.visited.duplicate();kit=v.kit;xp=v.xp;skills=v.skills.duplicate();balance=v.balance;reputation=v.reputation;mistakes=v.mistakes;paid=v.paid;fine_base=v.fine_base
