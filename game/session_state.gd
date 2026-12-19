extends RefCounted
## Fictional factory calendar, minutes since Monday 21 December 2026 07:45 MSK.
signal event_emitted(kind: String, message: String)
const START_MINUTE := 465.0
const MINUTES_PER_REAL_SECOND := 1.0
const CAPACITY := 12
const ITEM_NAMES := {"notebook":"Блокнот", "wrench":"Ключ 17 мм", "glasses":"Защитные очки", "marker":"Маркер", "bolt":"Болт", "bearing":"Подшипник"}
const STACK_LIMIT := {"notebook":1,"wrench":1,"glasses":1,"marker":1,"bolt":20,"bearing":10}
var minutes := START_MINUTE
var items: Array = []
var journal: Array = []
var last_period := ""

func _init() -> void:
	reset()

func reset() -> void:
	minutes=START_MINUTE
	items.resize(CAPACITY)
	items.fill(null)
	items[0]={"id":"notebook","count":1}
	items[1]={"id":"wrench","count":1}
	items[2]={"id":"glasses","count":1}
	items[3]={"id":"marker","count":1}
	journal=[]
	last_period=period()
	emit_event("shift", "Подготовка к первой смене")

func day() -> int: return floori(minutes/1440.0)
func minute_of_day() -> float: return fposmod(minutes,1440.0)
func date_dict() -> Dictionary:
	var start := Time.get_unix_time_from_datetime_dict({"year":2026,"month":12,"day":21,"hour":0,"minute":0,"second":0})
	return Time.get_datetime_dict_from_unix_time(int(start)+day()*86400)
func date_text() -> String:
	var d := date_dict()
	return "%02d.%02d.%04d" % [d.day,d.month,d.year]
func time_text() -> String:
	var m := int(minute_of_day())
	return "%02d:%02d" % [m/60,m%60]
func weekday() -> int: return posmod(day(),7)
func period() -> String:
	if weekday()>=5:return "Выходной"
	var m := minute_of_day()
	if m<450 or m>=1020:return "Вне смены"
	if m<480:return "Подготовка / собрание"
	if (m>=600 and m<615) or (m>=900 and m<915):return "Перерыв"
	if m>=720 and m<780:return "Обед"
	return "Рабочая смена"
func tick(dt: float) -> void:
	var old_day := day()
	minutes+=maxf(0,dt)*MINUTES_PER_REAL_SECOND
	if day()!=old_day:emit_event("calendar", "Новый день: "+date_text())
	var p := period()
	if p!=last_period:
		last_period=p
		emit_event("shift",p)
func daylight() -> float:
	var h := minute_of_day()/60.0
	return smoothstep(5.5,8.0,h)*(1.0-smoothstep(17.0,20.0,h))
func emit_event(kind: String, message: String) -> void:
	journal.append({"kind":kind,"message":message,"time":date_text()+" "+time_text()})
	if journal.size()>50:journal.pop_front()
	event_emitted.emit(kind,message)
func add_item(id: String, count: int=1) -> int:
	if not STACK_LIMIT.has(id) or count<=0:return count
	var remaining := count
	for i in CAPACITY:
		var slot=items[i]
		if slot!=null and slot.id==id:
			var amount := mini(remaining,STACK_LIMIT[id]-int(slot.count))
			slot.count+=amount
			remaining-=amount
			if remaining==0:return 0
	for i in CAPACITY:
		if items[i]==null:
			var amount := mini(remaining,STACK_LIMIT[id])
			items[i]={"id":id,"count":amount}
			remaining-=amount
			if remaining==0:return 0
	return remaining
func remove_item(index: int, count: int=1) -> bool:
	if index<0 or index>=CAPACITY or count<=0 or items[index]==null or items[index].count<count:return false
	items[index].count-=count
	if items[index].count==0:items[index]=null
	return true
func move_item(from: int,to: int) -> bool:
	if from<0 or to<0 or from>=CAPACITY or to>=CAPACITY or from==to or items[from]==null:return false
	var a=items[from]
	var b=items[to]
	if b!=null and a.id==b.id:
		var amount := mini(int(a.count),STACK_LIMIT[a.id]-int(b.count))
		b.count+=amount
		a.count-=amount
		if a.count==0:items[from]=null
		return amount>0
	items[from]=b
	items[to]=a
	return true
func snapshot() -> Dictionary:
	return {"minutes":minutes,"items":items.duplicate(true),"journal":journal.duplicate(true)}
func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(["minutes","items","journal"]):return false
	if typeof(d.minutes)!=TYPE_FLOAT or not is_finite(d.minutes) or d.minutes<0 or d.minutes>52560000:return false
	if not d.items is Array or d.items.size()!=CAPACITY or not d.journal is Array or d.journal.size()>50:return false
	for entry in d.items:
		if entry==null:continue
		if not entry is Dictionary or not entry.has_all(["id","count"]) or not entry.id is String or not STACK_LIMIT.has(entry.id) or typeof(entry.count)!=TYPE_INT or entry.count<1 or entry.count>STACK_LIMIT[entry.id]:return false
	for row in d.journal:
		if not row is Dictionary or not row.has_all(["kind","message","time"]):return false
		if not row.kind is String or not row.message is String or not row.time is String:return false
	return true
func restore(d: Dictionary) -> void:
	minutes=d.minutes
	items=d.items.duplicate(true)
	journal=d.journal.duplicate(true)
	last_period=period()
