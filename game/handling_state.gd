extends RefCounted
## Tunable game values only; not rated industrial equipment or manual lifting guidance.
const NAMES := {"impact":"Гайковёрт", "wrench":"Ручной ключ", "light":"Коробка с втулками", "bulky":"Габаритная коробка", "dense":"Ящик с металлическими деталями"}
const MASS := {"impact":2.1,"wrench":.45,"light":8.,"bulky":14.,"dense":26.}
const SIZE := {"impact":Vector3(.28,.25,.085),"wrench":Vector3(.27,.055,.065),"light":Vector3(.39,.28,.32),"bulky":Vector3(.78,.36,.48),"dense":Vector3(.49,.34,.39)}
const TOOLS := ["impact","wrench"]
const CART_LIMIT := 32.0
const CART_SIZE := Vector2(.66,.94)
const HOME_CART := Vector3(19.8,0.015,-25.15)
var locations: Dictionary={}
var fasteners: Array=[]
var reverse := false
var deliveries := 0
var world: Dictionary={}
var cart_position := HOME_CART
var cart_yaw := 0.0

func _init() -> void:reset()
func reset() -> void:
	locations={"impact":"home_impact","wrench":"home_wrench","light":"home_light","bulky":"home_bulky","dense":"home_dense"}
	fasteners=[0.0,0.0,0.0,0.0]
	reverse=false
	deliveries=0
	world={}
	cart_position=HOME_CART
	cart_yaw=0.
func at(place: String) -> String:
	for id in locations:
		if locations[id]==place:return id
	return ""
func held() -> String:return at("held")
func load_id() -> String:return at("cart")
static func heavy(id: String) -> bool:return MASS.has(id) and (MASS[id]>=10 or SIZE[id].x>.45)
func carry_speed() -> float:
	var id:=held()
	if id.is_empty():return 4.0
	if id in TOOLS:return 4.0
	return clampf(2.6-MASS[id]*.065-SIZE[id].x*.24,1.05,2.4)
func can_take(id: String) -> bool:
	return locations.has(id) and held().is_empty() and locations[id] not in ["held","belt1","belt2"] and MASS[id]<=20.0
func take(id: String) -> bool:
	if not can_take(id):return false
	locations[id]="held"
	world.erase(id)
	return true
func fits_cart(id: String) -> bool:
	if not MASS.has(id) or id in TOOLS:return false
	var s: Vector3=SIZE[id]
	return MASS[id]<=CART_LIMIT and s.x<=CART_SIZE.x and s.z<=CART_SIZE.y and load_id().is_empty()
func load_held() -> bool:
	var id:=held()
	if not fits_cart(id):return false
	locations[id]="cart"
	return true
func transfer_dense() -> bool:
	if not held().is_empty() or locations.dense!="home_dense" or not fits_cart("dense"):return false
	locations.dense="cart"
	return true
func unload_dense() -> bool:
	if load_id()!="dense" or not held().is_empty() or not at("receiver").is_empty():return false
	locations.dense="receiver"
	deliveries+=1
	return true
func return_held() -> bool:
	var id:=held()
	if id.is_empty() or not at("home_"+id).is_empty():return false
	locations[id]="home_"+id
	return true
func stow() -> bool:
	var id:=held()
	if id not in TOOLS:return false
	for p in ["belt1","belt2"]:
		if at(p).is_empty():locations[id]=p;return true
	return false
func select(slot: int) -> bool:
	if slot not in [1,2]:return false
	var p:="belt%d" % slot
	var id:=at(p)
	var old:=held()
	if not old.is_empty() and old not in TOOLS:return false
	if id.is_empty() and old.is_empty():return false
	if not old.is_empty():locations[old]=p
	if not id.is_empty():locations[id]="held"
	return true
func drop(transform: Transform3D,velocity: Vector3) -> String:
	var id:=held()
	if id.is_empty():return ""
	locations[id]="world"
	world[id]={"transform":transform,"velocity":velocity,"angular":Vector3.ZERO}
	return id
func fasten(index: int,amount: float) -> bool:
	if held() not in TOOLS or index<0 or index>=fasteners.size() or amount<=0:return false
	var before: float=fasteners[index]
	fasteners[index]=clampf(before+amount*(-1 if reverse else 1),0.,1.24)
	return not is_equal_approx(before,fasteners[index])
func complete() -> bool:
	for v in fasteners:
		if v<.95 or v>1.08:return false
	return true
func snapshot() -> Dictionary:
	return {"locations":locations.duplicate(),"fasteners":fasteners.duplicate(),"reverse":reverse,"deliveries":deliveries,"world":world.duplicate(true),"cart_position":cart_position,"cart_yaw":cart_yaw}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(["locations","fasteners","reverse","deliveries","world","cart_position","cart_yaw"]):return false
	if not d.locations is Dictionary or d.locations.size()!=NAMES.size() or not d.world is Dictionary:return false
	var occupied: Array=[]
	for id in NAMES:
		if not d.locations.has(id) or not d.locations[id] is String:return false
		var loc: String=d.locations[id]
		var allowed: Array=["home_"+id,"world"]
		if id in TOOLS:allowed.append_array(["held","belt1","belt2"])
		elif id=="dense":allowed.append_array(["cart","receiver"])
		else:allowed.append_array(["held","cart"])
		if loc not in allowed:return false
		if loc!="world":
			if loc in occupied:return false
			occupied.append(loc)
			if d.world.has(id):return false
		elif not d.world.has(id):return false
	if d.locations.bulky=="cart":return false
	for id in d.world:
		if not NAMES.has(id) or d.locations[id]!="world":return false
		var e=d.world[id]
		if not e is Dictionary or not e.has_all(["transform","velocity","angular"]):return false
		if typeof(e.transform)!=TYPE_TRANSFORM3D or not e.transform.is_finite() or absf(e.transform.basis.determinant()-1.)>.1:return false
		if e.transform.origin.length()>120 or typeof(e.velocity)!=TYPE_VECTOR3 or not e.velocity.is_finite() or e.velocity.length()>100:return false
		if typeof(e.angular)!=TYPE_VECTOR3 or not e.angular.is_finite() or e.angular.length()>100:return false
	if not d.fasteners is Array or d.fasteners.size()!=4:return false
	for v in d.fasteners:
		if typeof(v)!=TYPE_FLOAT or not is_finite(v) or v<0 or v>1.24:return false
	if typeof(d.reverse)!=TYPE_BOOL or typeof(d.deliveries)!=TYPE_INT or d.deliveries<0:return false
	if typeof(d.cart_position)!=TYPE_VECTOR3 or not d.cart_position.is_finite() or d.cart_position.length()>100 or typeof(d.cart_yaw)!=TYPE_FLOAT or not is_finite(d.cart_yaw):return false
	return true
func restore(d: Dictionary) -> void:
	locations=d.locations.duplicate();fasteners=d.fasteners.duplicate();reverse=d.reverse;deliveries=d.deliveries;world=d.world.duplicate(true);cart_position=d.cart_position;cart_yaw=d.cart_yaw
