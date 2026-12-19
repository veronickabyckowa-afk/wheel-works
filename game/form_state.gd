extends RefCounted
const DIAMETERS=[80,100,125,160,200]
var held:=0
var mounted:=0
func available(d:int) -> bool:return d in DIAMETERS and d!=held and d!=mounted
func take(d:int) -> bool:
	if held!=0 or not available(d):return false
	held=d;return true
func remove() -> bool:
	if held!=0 or mounted==0:return false
	held=mounted;mounted=0;return true
func install() -> bool:
	if held==0 or mounted!=0:return false
	mounted=held;held=0;return true
func park(d:int) -> bool:
	if held!=d:return false
	held=0;return true
func reset() -> void:held=0;mounted=0
func snapshot() -> Dictionary:return {"held":held,"mounted":mounted}
static func valid(d:Variant) -> bool:
	return d is Dictionary and d.has_all(["held","mounted"]) and typeof(d.held)==TYPE_INT and typeof(d.mounted)==TYPE_INT and d.held in [0,80,100,125,160,200] and d.mounted in [0,80,100,125,160,200] and (d.held==0 or d.held!=d.mounted)
func restore(d:Dictionary) -> void:held=d.held;mounted=d.mounted
