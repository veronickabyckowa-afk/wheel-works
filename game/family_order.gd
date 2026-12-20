extends RefCounted
# Simulation constants only. Orders unlock in sequence.
const METALS=["Сталь","Чугун","Алюминий"]
const TYPES=["ТС-840 · твёрдый","ТФ-228 · эластичный"]
const COLORS=["Вишня","Кобальт","Графит"]
const FIT=["Подшипник","Втулка со шпонпазом","Под расточку клиента"]
const POSTS=["Раздевалка","Прокат","Ленточная пила","Токарный","Печь","Ручная заливка","Пресс","Сварка","ОТК"]
const ROUTE={"locker":0,"kit":0,"bar":1,"saw":2,"cut":2,"blank":2,"lathe":3,"turn":3,"hub":3,"oven":4,"heat":4,"hot":4,"table":5,"mix":5,"pour":5,"filled":5,"return":4,"cure":4,"wheel":4,"press":6,"seat":6,"loose":6,"broken":6,"weld":7,"fixed":7,"ready":6,"qc":8,"report":8,"dead":3,"lost":3}
const CARRY=["saw","lathe","oven","table","return","press","weld","qc"]
var d:Dictionary
func _init():
	d={"step":"locker","name":"Анна","look":1,"kit":0,"count":0,"cash":0,"scrap":0,"chips":0,"upgrade":false,"fine":0,"failures":0,"note":"","metal":0,"fit":0,"type":0,"color":0,"diam":110,"length":240,"temp":105,"rpm":800,"center":false,"clamp":false,"pressure":0.0,"a":1000,"b":300,"paint":6.5,"material":70,"defect":"","distance":0.0}
func post()->int:return ROUTE[d.step]
func carrying()->bool:return d.step in CARRY
func target()->int:return d.count%3
func recipe()->int:return d.count%2
func range_min()->int:return 65 if d.type==0 else 50
func rpm()->int:return 800 if d.diam==110 else 600
func pigment()->float:return d.paint/maxf(1,d.a+d.b+d.paint)*100
func reset_mix():
	d.a=1000;d.b=300;d.paint=6.5;d.color=target();d.type=recipe();d.material=range_min()+5;d.defect=""
func advance(step:String,note:String=""):
	d.step=step;d.note=note
func reject(reason:String):
	d.failures+=1;reset_mix();advance("oven",reason+"  •  Ступица сохранена. Повторите прогрев.")
func mix():
	if d.material>range_min()+15:
		reset_mix();d.note="Перегрев. Порция списана, на столе новая.";return
	if d.material<range_min():d.note="Слишком густо. Повысьте температуру материала.";return
	if d.b>d.a*.32:d.note="Смесь схватилась в чаше. Уменьшите долю Б и замешайте заново.";return
	if d.a+d.b<1200:d.note="Мало смеси для формы. Увеличьте порцию.";return
	advance("pour")
func transfer():
	if d.b<d.a*.28:reject("Смесь вытекла при переносе. Мало Б.");return
	if d.temp<80 or d.temp>130:reject("Нарушена адгезия. Проверьте нагрев формы и ступицы.");return
	advance("cure")
func seat():
	if d.pressure<1:
		d.defect="Неполная посадка";advance("loose","Есть люфт. Можно дожать или сдать с дефектом.")
	elif d.pressure>2:
		d.defect="";d.failures+=1
		if d.metal==2:advance("bar","Алюминий треснул. Ступица списана. Возьмите новый пруток.")
		else:advance("broken","Ступица треснула. Нужны сварка, повторная проточка и заливка.")
	else:d.defect="";advance("ready","Посадка проверена")
func inspect_batch():
	if d.step!="qc":return
	var faults=[]
	if d.defect!="":faults.append(d.defect)
	if d.type!=recipe():faults.append("Другой состав")
	if d.color!=target() or absf(pigment()-.5)>.08:faults.append("Оттенок вне допуска")
	if d.metal!=target():faults.append("Другой металл")
	if d.fit!=target():faults.append("Комплектация")
	d.fine=faults.size()*120;var revenue=1050 if own("contract") else 700;d.cash+=revenue-d.fine;d.count+=1
	advance("report",("Принято без замечаний" if faults.is_empty() else ", ".join(faults))+"\nНачислено %d ₽   •   Штраф %d ₽"%[revenue,d.fine])
func clean():
	var amount=mini(6-d.scrap,d.chips)
	d.scrap+=amount;d.chips-=amount
	d.note="Контейнер %d / 6"%d.scrap
func truck():
	if d.scrap==6:d.scrap=0;d.cash+=300;d.note="Машина забрала металл. +300 ₽"
func turn():
	d.chips+=2 if d.diam==110 else 3
	advance("hub","Ступица Ø100 готова. Стружка в лотке %d / 6"%d.chips)
func start_order():
	d.metal=target();d.fit=target();reset_mix();advance("bar")
const COST={"feed":900,"oven":1100,"dose":1450,"contract":1800}
const TITLES={"feed":"Быстрая подача","oven":"Вторая камера","dose":"Дозатор","contract":"Договор с депо"}
func own(key):return d.upgrade if key=="feed" else d.get(key,false)
func buy(key):
	if not COST.has(key) or own(key) or d.cash<COST[key] or d.step!="report":return false
	if key=="contract" and d.count<4:return false
	d.cash-=COST[key]
	if key=="feed":d.upgrade=true
	else:d[key]=true
	return true
