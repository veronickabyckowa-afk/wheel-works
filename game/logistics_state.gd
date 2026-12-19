extends RefCounted
## Arcade parameters, not real vehicle load ratings or operating guidance.
const TYPES=["jack","stacker","forklift"]
const NAMES={"jack":"Рохля","stacker":"Штабелёр","forklift":"Погрузчик"}
const PRICE={"jack":900,"stacker":1800,"forklift":3500}
const CAPACITY={"jack":250,"stacker":500,"forklift":900}
const MAX_LIFT={"jack":.16,"stacker":1.5,"forklift":2.5}
const SPEED={"jack":1.65,"stacker":1.9,"forklift":3.0}
const HOME={"jack":Vector3(39.1,.02,-10.3),"stacker":Vector3(41.1,.02,-10.3),"forklift":Vector3(43.2,.02,-10.3)}
const SOURCE=Vector3(40.0,.02,-13.5)
const DEST=Vector3(42.5,.02,-17.3)
const MASS=[160,420,760]
var hall:=false
var table_form:=0
var table_height:=0.
var table_dock:=0.
var fleet:Dictionary={}
var mass:=160
var cargo:="idle"
var carrier:=""
var cargo_pos:=SOURCE
var offset:=0.
var platform:=0.
var platform_goal:=0.
var delivered:=0
var incidents:=0
var collisions:=0
var injury:=0
func _init()->void:reset()
func reset()->void:
	hall=false;table_form=0;table_height=0.;table_dock=0.;fleet={}
	for id in TYPES:fleet[id]={"bought":false,"pos":HOME[id],"yaw":0.,"lift":0.,"tilt":0.,"fault":false}
	mass=160;cargo="idle";carrier="";cargo_pos=SOURCE;offset=0.;platform=0.;platform_goal=0.;delivered=0;incidents=0;collisions=0;injury=0
func expand(b)->bool:
	if hall or not b.rented or not b.debit("property","Логистический модуль",6000):return false
	hall=true;return true
func buy(b,id:String,shipments:int,sandbox:bool=false)->bool:
	if not hall or not b.rented or not fleet.has(id) or fleet[id].bought:return false
	if id=="stacker" and (not fleet.jack.bought or not sandbox and shipments<1):return false
	if id=="forklift" and (not fleet.stacker.bought or not sandbox and shipments<2):return false
	if not b.debit("purchase",NAMES[id],PRICE[id]):return false
	b.purchases+=PRICE[id];fleet[id].bought=true;return true
func order(n:int)->bool:
	if not hall or cargo not in ["idle","delivered"] or platform>.01 or n<0 or n>=MASS.size():return false
	if not TYPES.any(func(id):return fleet[id].bought and CAPACITY[id]>=MASS[n]):return false
	mass=MASS[n];cargo="source";cargo_pos=SOURCE;carrier="";offset=0.;return true
func aim(id:String)->Vector3:
	var w:Dictionary=fleet[id]
	return w.pos+Basis(Vector3.UP,w.yaw)*Vector3(0,0,-1.02 if id=="forklift" else -.78)
func take(id:String)->bool:
	if not fleet.has(id) or not fleet[id].bought or fleet[id].fault or cargo!="source" or mass>CAPACITY[id] or fleet[id].lift>.04:return false
	if aim(id).distance_to(cargo_pos)>.46:return false
	carrier=id;cargo="carried";offset=clampf((Basis(Vector3.UP,-fleet[id].yaw)*(cargo_pos-fleet[id].pos)).x,-.32,.32);return true
func lift_to(id:String,amount:float)->bool:
	if not fleet.has(id) or not fleet[id].bought or fleet[id].fault:return false
	fleet[id].lift=clampf(fleet[id].lift+amount,0.,MAX_LIFT[id]);return true
func drop(id:String)->bool:
	if cargo!="carried" or carrier!=id or fleet[id].lift>.07:return false
	if aim(id).distance_to(DEST)>.48:return false
	cargo="platform";carrier="";cargo_pos=DEST;return true
func command_platform(up:bool)->bool:
	if cargo!="platform" and cargo!="delivered":return false
	if up and cargo!="platform":return false
	platform_goal=3.45 if up else 0.;return true
func tick_platform(dt:float,b)->bool:
	platform=move_toward(platform,platform_goal,dt*.7)
	if cargo=="platform" and platform>=3.44:
		cargo="delivered";delivered+=1;b.change_stock("steel",int(mass/80));return true
	return false
func stability(id:String,dt:float,speed:float,turn:float)->bool:
	var w:Dictionary=fleet[id]
	if cargo!="carried" or carrier!=id:
		w.tilt=move_toward(w.tilt,0.,dt);return true
	var risk:float=float(mass)/float(CAPACITY[id])*(w.lift/MAX_LIFT[id])*(absf(turn)*absf(speed)*.85+absf(offset)*2.8)
	w.tilt=move_toward(w.tilt,risk,dt*1.5)
	if w.tilt>=.78:
		w.fault=true;incidents+=1;injury+=1;return false
	return true
func repair(b,id:String)->bool:
	if not fleet.has(id) or not fleet[id].fault or not b.debit("repair","Эвакуация / "+NAMES[id],250):return false
	b.repairs+=250;fleet[id].fault=false;fleet[id].tilt=0.;fleet[id].lift=0.;fleet[id].pos=HOME[id];fleet[id].yaw=0.
	if carrier==id:cargo="source";carrier="";cargo_pos=SOURCE
	return true
func snapshot()->Dictionary:return {"hall":hall,"table_form":table_form,"table_height":table_height,"table_dock":table_dock,"fleet":fleet.duplicate(true),"mass":mass,"cargo":cargo,"carrier":carrier,"cargo_pos":cargo_pos,"offset":offset,"platform":platform,"platform_goal":platform_goal,"delivered":delivered,"incidents":incidents,"collisions":collisions,"injury":injury}
static func valid(d:Variant)->bool:
	if not d is Dictionary or not d.has_all(["hall","table_form","table_height","table_dock","fleet","mass","cargo","carrier","cargo_pos","offset","platform","platform_goal","delivered","incidents","collisions","injury"]):return false
	if not d.table_form is int or d.table_form not in [0,80,100,125,160,200] or not d.table_height is float or not is_finite(d.table_height) or d.table_height<0. or d.table_height>1. or not d.table_dock is float or not is_finite(d.table_dock) or d.table_dock<0. or d.table_dock>1.:return false
	if not d.hall is bool or not d.fleet is Dictionary or d.fleet.size()!=3 or not d.fleet.has_all(TYPES) or d.mass not in MASS or d.cargo not in ["idle","source","carried","platform","delivered"]:return false
	if not d.cargo_pos is Vector3 or not d.cargo_pos.is_finite() or d.cargo_pos.length()>100:return false
	for k in ["offset","platform","platform_goal"]:
		if not d[k] is float or not is_finite(d[k]):return false
	if absf(d.offset)>.33 or d.platform<0 or d.platform>3.45 or d.platform_goal not in [0.,3.45]:return false
	for k in ["delivered","incidents","collisions","injury"]:
		if not d[k] is int or d[k]<0:return false
	for id in TYPES:
		var w=d.fleet[id]
		if not w is Dictionary or not w.has_all(["bought","pos","yaw","lift","tilt","fault"]) or not w.bought is bool or not w.fault is bool or not w.pos is Vector3 or not w.pos.is_finite() or w.pos.length()>100:return false
		for k in ["yaw","lift","tilt"]:
			if not w[k] is float or not is_finite(w[k]):return false
		if w.lift<0 or w.lift>MAX_LIFT[id] or w.tilt<0 or w.tilt>4. or w.bought and not d.hall:return false
	if d.cargo=="carried":
		if d.carrier not in TYPES or not d.fleet[d.carrier].bought or d.mass>CAPACITY[d.carrier]:return false
	elif d.carrier!="":return false
	return true
func restore(d:Dictionary)->void:
	for k in snapshot():set(k,d[k].duplicate(true) if d[k] is Dictionary else d[k])
