extends RefCounted
const DURATION=4.0
var door_open:=false
var loaded:=false
var running:=false
var ready:=false
var progress:=0.
var total:=0
func reset() -> void:door_open=false;loaded=false;running=false;ready=false;progress=0.;total=0
func action(id:String) -> bool:
	match id:
		"door":
			if running:return false
			door_open=not door_open;return true
		"load":
			if not door_open or loaded or ready or running:return false
			loaded=true;return true
		"start":
			if door_open or not loaded or ready or running:return false
			running=true;progress=0.;return true
		"stop":
			if not running:return false
			running=false;progress=0.;return true
		"unload":
			if not door_open or not ready or running:return false
			ready=false;progress=0.;total+=1;return true
	return false
func tick(dt:float) -> bool:
	if not running:return false
	progress=minf(1.,progress+dt/DURATION)
	if progress<1.:return false
	running=false;loaded=false;ready=true;return true
func snapshot() -> Dictionary:return {"door":door_open,"loaded":loaded,"running":running,"ready":ready,"progress":progress,"total":total}
static func valid(d:Variant) -> bool:
	if not d is Dictionary or not d.has_all(["door","loaded","running","ready","progress","total"]):return false
	for k in ["door","loaded","running","ready"]:
		if typeof(d[k])!=TYPE_BOOL:return false
	if typeof(d.progress)!=TYPE_FLOAT or not is_finite(d.progress) or d.progress<0 or d.progress>1 or typeof(d.total)!=TYPE_INT or d.total<0:return false
	if d.running and (d.door or not d.loaded or d.ready or d.progress>=1):return false
	if d.ready and (d.loaded or d.running or d.progress!=1.):return false
	if not d.running and not d.ready and d.progress!=0.:return false
	return true
func restore(d:Dictionary) -> void:door_open=d.door;loaded=d.loaded;running=d.running;ready=d.ready;progress=d.progress;total=d.total
