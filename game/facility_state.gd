extends RefCounted
## Fictional player needs and building switches. Never used as physical safety instructions.
const DOORS=["gate","annex","wc"]
const COST={"snack":50,"coffee":40,"energy":85}
var doors={"gate":true,"annex":false,"wc":true}
var ventilation:=true
var power:=true
var cabinet:=false
var hygiene:=100.
var health:=100.
var food:=100.
var water:=100.
var energy:=100.
var spent:=0
var water_servings:=10
var resting:=false
var supplies_used:=0
func reset()->void:
	doors={"gate":true,"annex":false,"wc":true};ventilation=true;power=true;cabinet=false;hygiene=100.;health=100.;food=100.;water=100.;energy=100.;spent=0;water_servings=10;resting=false;supplies_used=0
func tick(dt:float,moving:float,heavy:bool,active:bool)->void:
	if not active:return
	var t:=maxf(0.,dt)
	food=maxf(0.,food-t*.10);water=maxf(0.,water-t*(.12+moving*.025));hygiene=maxf(0.,hygiene-t*.04)
	if resting and moving<.05:energy=minf(100.,energy+t*1.6)
	else:energy=maxf(0.,energy-t*(.035+maxf(0.,moving-2.)*.13+(.12 if heavy else 0.)))
	if minf(food,minf(water,energy))<=0.:health=maxf(0.,health-t*.7)
	elif minf(food,minf(water,energy))>50.:health=minf(100.,health+t*.035)
func vending(id:String,available:int)->bool:
	if not COST.has(id) or available<COST[id]:return false
	spent+=COST[id]
	match id:
		"snack":food=minf(100.,food+35.)
		"coffee":energy=minf(100.,energy+20.)
		"energy":energy=minf(100.,energy+35.)
	return true
func drink()->bool:
	if water_servings<=0:return false
	water_servings-=1;water=minf(100.,water+40.);return true
func refill(business:RefCounted)->bool:
	if water_servings>5 or business.stock.water<=0:return false
	business.change_stock("water",-1);water_servings+=10;supplies_used+=1;return true
func snapshot()->Dictionary:return {"doors":doors.duplicate(),"ventilation":ventilation,"power":power,"cabinet":cabinet,"hygiene":hygiene,"health":health,"food":food,"water":water,"energy":energy,"spent":spent,"water_servings":water_servings,"resting":resting,"supplies_used":supplies_used}
static func valid(d:Variant)->bool:
	if not d is Dictionary or not d.has_all(["doors","ventilation","power","cabinet","hygiene","health","food","water","energy","spent","water_servings","resting","supplies_used"]):return false
	if not d.doors is Dictionary or not d.doors.has_all(DOORS):return false
	for k in DOORS:
		if not d.doors[k] is bool:return false
	for k in ["ventilation","power","cabinet","resting"]:
		if not d[k] is bool:return false
	for k in ["hygiene","health","food","water","energy"]:
		if not d[k] is float or not is_finite(d[k]) or d[k]<0. or d[k]>100.:return false
	for k in ["spent","water_servings","supplies_used"]:
		if not d[k] is int or d[k]<0:return false
	return d.water_servings<=15
func restore(d:Dictionary)->void:
	for k in snapshot():set(k,d[k].duplicate() if d[k] is Dictionary else d[k])
