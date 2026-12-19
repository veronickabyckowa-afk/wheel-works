extends RefCounted
## Finite-state model of the training fixture, not a real machine control system.
const NAMES := {"hub":"Ступица Ø180", "large":"Тяжёлая заготовка Ø320", "tool_a":"Державка A", "tool_b":"Державка B", "caliper":"Штангенциркуль"}
const HOMES := {"hub":"home_hub", "large":"home_large", "tool_a":"home_tool_a", "tool_b":"home_tool_b", "caliper":"home_caliper"}
const DIAMETERS := {"hub":180.0,"large":320.0}
const ALLOWED := {"hub":["home_hub","pad_a","pad_b","fixture","held"],"large":["home_large","pad_b","held"],"tool_a":["home_tool_a","pad_a","pad_b","holder","held"],"tool_b":["home_tool_b","pad_a","pad_b","holder","held"],"caliper":["home_caliper","pad_a","pad_b","held"]}
var locations: Dictionary = HOMES.duplicate()
var drawer_open := false
var cabinet_open := false
var clamped := false
var guard_closed := false
var feed := 0.0
var cycle := 0.0
var completed := 0
var measurement := 0.0

func reset() -> void:
	locations=HOMES.duplicate()
	drawer_open=false
	cabinet_open=false
	clamped=false
	guard_closed=false
	feed=0.0
	cycle=0.0
	completed=0
	measurement=0.0
func at(place: String) -> String:
	for id in locations:
		if locations[id]==place:return id
	return ""
func held() -> String:return at("held")
func heavy() -> bool:return held()=="large"
func can_take(id: String) -> bool:
	if not locations.has(id) or not held().is_empty():return false
	var loc: String=locations[id]
	if loc=="home_tool_b" and not drawer_open:return false
	if loc=="home_large" and not cabinet_open:return false
	if loc=="fixture" and (clamped or guard_closed or cycle>0):return false
	if loc=="holder" and (guard_closed or cycle>0):return false
	return loc!="held"
func take(id: String) -> bool:
	if not can_take(id):return false
	locations[id]="held"
	return true
func place(p: String) -> bool:
	var id:=held()
	if id.is_empty() or p=="held" or not ALLOWED[id].has(p) or not at(p).is_empty():return false
	if p=="home_tool_b" and not drawer_open:return false
	if p=="home_large" and not cabinet_open:return false
	if p=="fixture" and (clamped or guard_closed or cycle>0):return false
	if p=="holder" and (guard_closed or cycle>0):return false
	locations[id]=p
	return true
func toggle_clamp() -> bool:
	if cycle>0 or guard_closed or at("fixture")!="hub" or not held().is_empty():return false
	clamped=not clamped
	return true
func toggle_guard() -> bool:
	if cycle>0 or not held().is_empty():return false
	guard_closed=not guard_closed
	return true
func start(helmet: bool) -> bool:
	if cycle>0 or not helmet or not clamped or not guard_closed or at("fixture")!="hub" or at("holder").is_empty() or not held().is_empty():return false
	cycle=3.0
	return true
func stop() -> bool:
	if cycle<=0:return false
	cycle=0.0
	return true
func turn(amount: float) -> bool:
	if cycle>0 or not held().is_empty():return false
	var before:=feed
	feed=clampf(feed+amount,0,1)
	return not is_equal_approx(before,feed)
func measure(id: String) -> bool:
	if held()!="caliper" or not DIAMETERS.has(id) or cycle>0:return false
	if locations[id]=="fixture" and guard_closed:return false
	if locations[id]=="home_large" and not cabinet_open:return false
	measurement=DIAMETERS[id]
	return true
func tick(dt: float) -> bool:
	if cycle<=0:return false
	cycle=maxf(0,cycle-maxf(0,dt))
	if cycle==0:
		completed+=1
		return true
	return false
func snapshot() -> Dictionary:
	return {"locations":locations.duplicate(),"drawer":drawer_open,"cabinet":cabinet_open,"clamped":clamped,"guard":guard_closed,"feed":feed,"cycle":cycle,"completed":completed,"measurement":measurement}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(["locations","drawer","cabinet","clamped","guard","feed","cycle","completed","measurement"]):return false
	if not d.locations is Dictionary or d.locations.size()!=HOMES.size():return false
	var occupied: Array=[]
	for id in HOMES:
		if not d.locations.has(id) or not d.locations[id] is String or not ALLOWED[id].has(d.locations[id]) or d.locations[id] in occupied:return false
		occupied.append(d.locations[id])
	for key in ["drawer","cabinet","clamped","guard"]:
		if typeof(d[key])!=TYPE_BOOL:return false
	for key in ["feed","cycle","measurement"]:
		if typeof(d[key])!=TYPE_FLOAT or not is_finite(d[key]):return false
	if d.feed<0 or d.feed>1 or d.cycle<0 or d.cycle>3 or d.measurement not in [0.0,180.0,320.0]:return false
	if typeof(d.completed)!=TYPE_INT or d.completed<0:return false
	if d.clamped and d.locations.hub!="fixture":return false
	if d.cycle>0 and (not d.guard or not d.clamped or d.locations.hub!="fixture" or "holder" not in occupied or "held" in occupied):return false
	return true
func restore(d: Dictionary) -> void:
	locations=d.locations.duplicate()
	drawer_open=d.drawer
	cabinet_open=d.cabinet
	clamped=d.clamped
	guard_closed=d.guard
	feed=d.feed
	cycle=d.cycle
	completed=d.completed
	measurement=d.measurement
