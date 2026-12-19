extends RefCounted
## Abstract gameplay cycle, not a real machine operating specification.
const LENGTHS=[150,250,350]
const DURATION=4.8
var loaded:=false
var closed:=false
var length_index:=1
var time:=0.
var running:=false
var ready:=false
var total:=0
func reset() -> void:
	loaded=false;closed=false;length_index=1;time=0.;running=false;ready=false;total=0
func action(id: String) -> bool:
	match id:
		"load":
			if loaded or closed or ready or running:return false
			loaded=true;return true
		"length":
			if running or ready or closed:return false
			length_index=(length_index+1)%LENGTHS.size();return true
		"guard":
			if running:return false
			closed=not closed;return true
		"start":
			if not loaded or not closed or running or ready:return false
			time=0.;running=true;return true
		"stop":
			if not running:return false
			running=false;time=0.;return true
		"unload":
			if closed or running or not ready:return false
			ready=false;time=0.;total+=1;return true
	return false
func tick(dt: float) -> bool:
	if not running:return false
	time=minf(DURATION,time+dt)
	if time<DURATION:return false
	running=false;loaded=false;ready=true;return true
func snapshot() -> Dictionary:
	return {"loaded":loaded,"closed":closed,"length":length_index,"time":time,"running":running,"ready":ready,"total":total}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(["loaded","closed","length","time","running","ready","total"]):return false
	for k in ["loaded","closed","running","ready"]:
		if typeof(d[k])!=TYPE_BOOL:return false
	if typeof(d.length)!=TYPE_INT or d.length<0 or d.length>=LENGTHS.size() or typeof(d.total)!=TYPE_INT or d.total<0:return false
	if typeof(d.time)!=TYPE_FLOAT or not is_finite(d.time) or d.time<0 or d.time>DURATION:return false
	if d.running and (not d.loaded or not d.closed or d.ready or d.time>=DURATION):return false
	if d.ready and (d.loaded or d.running or d.time!=DURATION):return false
	if not d.running and not d.ready and d.time!=0.:return false
	return true
func restore(d: Dictionary) -> void:
	loaded=d.loaded;closed=d.closed;length_index=d.length;time=d.time;running=d.running;ready=d.ready;total=d.total
