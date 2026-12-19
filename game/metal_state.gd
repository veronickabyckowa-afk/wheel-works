extends RefCounted
## Original arcade production rules; no real machine settings or instructions.
const NAMES={"lathe":"Токарный 16К20","mill":"Фрезерный","drill":"Сверлильный","weld":"Сварочный пост","grind":"Шлифовка"}
const TIMES={"lathe":4.,"mill":3.5,"drill":2.7,"weld":3.2,"grind":2.5}
const REQUIRED={"lathe":["glasses"],"mill":["glasses"],"drill":["glasses"],"weld":["shield","gloves"],"grind":["shield","gloves"]}
const BRACKETS={"неповоротный":{"name":"Рама F","steps":["mill","drill","weld","grind"]},"поворотный":{"name":"Рама S","steps":["mill","drill","weld","grind"]},"поворотный с тормозом":{"name":"Рама SB","steps":["mill","drill","weld","grind"]}}
var machines:Dictionary={}
var brackets:=0
var bracket_type:="неповоротный"
var bracket_stage:=0
var incidents:Array=[]
var penalty:=0
var reputation:=0
var difficult:=false
func _init()->void:reset()
func blank()->Dictionary:return {"checked":false,"loaded":false,"secured":false,"running":false,"ready":false,"time":0.,"wear":0,"fault":false,"total":0}
func reset()->void:
	machines={}
	for id in NAMES:machines[id]=blank()
	brackets=0;bracket_type="неповоротный";bracket_stage=0;incidents=[];penalty=0;reputation=0;difficult=false
func next_bracket()->String:return BRACKETS[bracket_type].steps[bracket_stage]
func change_bracket(id:String)->bool:
	if not BRACKETS.has(id) or bracket_stage!=0 or brackets>0:return false
	for k in NAMES:
		if k!="lathe" and (machines[k].loaded or machines[k].ready):return false
	bracket_type=id;return true
func record(id:String,severity:String,why:String)->void:
	var amount:int={"minor":50,"major":250,"incident":400}[severity]
	penalty+=amount;reputation-=1 if severity=="minor" else 2
	incidents.append({"station":id,"severity":severity,"reason":why,"reviewed":false,"fine":amount})
	if incidents.size()>50:incidents.pop_front()
const CAUSES=["СИЗ или осмотр","Фиксация детали","Износ узла"]
func review(i:int,cause:int)->bool:
	if i<0 or i>=incidents.size() or incidents[i].reviewed:return false
	if cause!={"minor":0,"major":1,"incident":2}[incidents[i].severity]:return false
	incidents[i].reviewed=true;return true
func action(id:String,verb:String,ppe:bool=true,enabled:bool=true)->bool:
	if not machines.has(id):return false
	var m:Dictionary=machines[id]
	match verb:
		"stop":
			if not m.running:return false
			m.running=false;m.time=0.;m.checked=false;return true
		"service":
			if m.running or m.loaded or m.ready:return false
			if m.wear==0 and not m.fault:return false
			m.wear=0;m.fault=false;m.checked=false;return true
		"check":
			if m.running or m.fault or not enabled or not ppe:return false
			m.checked=true;return true
		"load":
			if not enabled or not m.checked or m.loaded or m.ready or m.fault or not ppe:return false
			if id!="lathe" and (id!=next_bracket() or brackets>=2):return false
			m.loaded=true;return true
		"secure":
			if m.running or not m.loaded or not ppe:return false
			m.secured=not m.secured;return true
		"start":
			if m.running or m.ready or not m.loaded or not enabled or m.fault:return false
			if not ppe or not m.checked:
				record(id,"minor","Пропуск СИЗ или осмотра");return false
			if not m.secured:
				m.fault=true;m.checked=false;m.loaded=false;m.secured=false;m.time=0.;m.wear=mini(100,m.wear+20)
				record(id,"major","Незакреплённая учебная деталь: блокировка, нужен ремонт");return false
			if m.wear>=80:
				m.fault=true;m.loaded=false;m.secured=false;m.checked=false;record(id,"incident","Отказ изношенного игрового узла");return false
			m.running=true;m.time=0.;return true
		"unload":
			if not m.ready or m.running or not ppe:return false
			m.ready=false;m.loaded=false;m.secured=false;m.checked=false;m.time=0.;m.total+=1
			if id!="lathe":
				bracket_stage+=1
				if bracket_stage==4:brackets+=1;bracket_stage=0
			return true
	return false
func tick(dt:float,lathe_speed:float=1.)->Array:
	var done:Array=[]
	for id in NAMES:
		var m:Dictionary=machines[id]
		if not m.running:continue
		m.time=minf(TIMES[id],m.time+maxf(0.,dt)*(lathe_speed if id=="lathe" else 1.))
		if m.time>=TIMES[id]:
			m.running=false;m.ready=true;m.wear=mini(100,m.wear+(24 if difficult else 12));done.append(id)
	return done
func consume_brackets(id:String)->bool:
	if brackets!=2 or bracket_type!=id:return false
	brackets=0;return true
func snapshot()->Dictionary:return {"machines":machines.duplicate(true),"brackets":brackets,"type":bracket_type,"stage":bracket_stage,"incidents":incidents.duplicate(true),"penalty":penalty,"reputation":reputation,"difficult":difficult}
static func valid(d:Variant)->bool:
	if not d is Dictionary or not d.has_all(["machines","brackets","type","stage","incidents","penalty","reputation","difficult"]):return false
	if not d.machines is Dictionary or d.machines.size()!=NAMES.size() or not d.machines.has_all(NAMES.keys()) or not BRACKETS.has(d.type):return false
	if not d.brackets is int or d.brackets<0 or d.brackets>2 or not d.stage is int or d.stage<0 or d.stage>3 or d.brackets==2 and d.stage!=0:return false
	if not d.penalty is int or d.penalty<0 or not d.reputation is int or d.reputation>0 or not d.difficult is bool or not d.incidents is Array or d.incidents.size()>50:return false
	for id in NAMES:
		var m=d.machines[id]
		if not m is Dictionary or not m.has_all(["checked","loaded","secured","running","ready","time","wear","fault","total"]):return false
		for k in ["checked","loaded","secured","running","ready","fault"]:
			if not m[k] is bool:return false
		if not m.time is float or not is_finite(m.time) or m.time<0 or m.time>TIMES[id] or not m.wear is int or m.wear<0 or m.wear>100 or not m.total is int or m.total<0:return false
		if (m.running or m.ready) and (not m.loaded or not m.secured or not m.checked or m.fault) or m.running and (m.ready or m.time>=TIMES[id]) or m.ready and m.time!=TIMES[id] or not m.ready and not m.running and m.time!=0.:return false
		if m.secured and not m.loaded or m.fault and (m.loaded or m.checked):return false
	for row in d.incidents:
		if not row is Dictionary or not row.has_all(["station","severity","reason","reviewed","fine"]) or not NAMES.has(row.station) or row.severity not in ["minor","major","incident"] or not row.reason is String or not row.reviewed is bool or row.fine!={"minor":50,"major":250,"incident":400}[row.severity]:return false
	return true
func restore(d:Dictionary)->void:
	machines=d.machines.duplicate(true);brackets=d.brackets;bracket_type=d.type;bracket_stage=d.stage;incidents=d.incidents.duplicate(true);penalty=d.penalty;reputation=d.reputation;difficult=d.difficult
