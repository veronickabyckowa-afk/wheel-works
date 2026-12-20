extends RefCounted
## Fictional gameplay quantities and durations, not real manufacturing instructions.
const Catalog=preload("res://catalog_state.gd")
const COUNT=2
const MATERIAL_IDS=["elastic","standard","rigid"]
const BEARINGS=["b12","b15","b20","b25"]
const BUSHINGS=["v12","v15","v20","v25"]
const DEFECTS=["","underfill","flash","misaligned"]
const OVEN_COUNT=4
const OVEN_SECONDS=5.0
const PRESS_SECONDS=1.6
var units:Array=[]
var ovens:Array=[]
var selected_material:="standard"
var selected_bearing:="b15"
var selected_bushing:="v15"
var selected_support:="без кронштейна"
var air:=0.0
var compressor:=false
var prepared:=false
var auto_time:=0.0
var press_time:=0.0
var press_index:=-1
var aligned:=false
var checked_stations:Array=[]
var glasses:=true
var shield:=false
var gloves:=true
var shipments:=0
var pour_remaining:=0.
var mix_remaining:=0.
var scrap_count:=0
var rework_count:=0
var coating_time:=0.0
var coating_requested:=false
var packed:=false
var labelled:=false
var shipped:=false
var stack_lift:=0.0
var stack_dock:=0.0
var stack_load:=false
var stack_delivered:=false

func _init()->void:reset()
func blank()->Dictionary:return {"fill":0,"cast":false,"defect":"","heated":false,"demold":false,"bearings":0,"bush":false,"assembled":false,"checked":false,"coated":false}
func empty_oven()->Dictionary:return {"door":false,"unit":-1,"time":0.0,"running":false}
func reset()->void:
	shipments=0;scrap_count=0;rework_count=0;glasses=true;shield=false;gloves=true
	stack_lift=0.;stack_dock=0.;stack_load=false;stack_delivered=false
	new_batch()
func new_batch()->void:
	pour_remaining=0.;mix_remaining=0.
	units=[blank(),blank()];ovens=[empty_oven(),empty_oven(),empty_oven(),empty_oven()]
	selected_material="standard";selected_bearing="b15";selected_bushing="v15";selected_support="без кронштейна"
	air=0.;compressor=false;prepared=false;auto_time=0.;press_time=0.;press_index=-1;aligned=false
	checked_stations=[];coating_time=0.;coating_requested=false;packed=false;labelled=false;shipped=false
func all_flag(k:String)->bool:
	for u in units:
		if not u[k]:return false
	return true
func all_bearings()->bool:
	for u in units:
		if u.bearings!=2:return false
	return true
func next_index(k:String)->int:
	for i in COUNT:
		if not units[i][k]:return i
	return -1
func press_target()->int:
	for i in COUNT:
		if units[i].bearings<2:return i
	return -1
func auto_unlocked()->bool:return shipments>=1
func coating_unlocked()->bool:return shipments>=2
func cycle_id(cur:String,ids:Array)->String:return ids[(ids.find(cur)+1)%ids.size()]
func check_machine(id:String)->bool:
	if id not in ["manual","auto","oven0","oven1","oven2","oven3","air","press","assembly","dispatch"]:return false
	if id=="auto" and auto_time>0:return false
	if id=="press" and press_time>0:return false
	if id.begins_with("oven") and ovens[int(id.right(1))].running:return false
	if id not in checked_stations:checked_stations.append(id)
	return true
func cast_action(id:String,material:String,mold_ok:bool)->bool:
	var i:=next_index("cast")
	match id:
		"material":
			if prepared or auto_time>0:return false
			selected_material=cycle_id(selected_material,MATERIAL_IDS);return true
		"prepare":
			if not mold_ok or i<0 or selected_material!=material or auto_time>0:return false
			prepared=true;mix_remaining=1.15;return true
		"dose":
			if not prepared or not mold_ok or i<0 or auto_time>0 or selected_material!=material:return false
			if units[i].fill>=125:return false
			units[i].fill+=25;pour_remaining=.55;return true
		"finish":
			if not prepared or i<0 or not mold_ok or units[i].fill==0 or auto_time>0 or selected_material!=material:return false
			units[i].cast=true
			units[i].defect="underfill" if units[i].fill<100 else ("flash" if units[i].fill>100 else "")
			prepared=false;pour_remaining=0.;mix_remaining=0.;return true
		"auto":
			if not auto_unlocked() or i<0 or auto_time>0 or selected_material!=material or prepared or not mold_ok:return false
			auto_time=3.0;return true
	return false
func oven_action(n:int,id:String)->bool:
	if n<0 or n>=OVEN_COUNT:return false
	var o:Dictionary=ovens[n]
	match id:
		"door":
			if o.running:return false
			o.door=not o.door;return true
		"load":
			if not o.door or o.unit!=-1:return false
			for i in COUNT:
				if units[i].cast and not units[i].heated and not ovens.any(func(v):return v.unit==i):
					o.unit=i;o.time=0.;return true
		"start":
			if o.door or o.unit<0 or o.running or units[o.unit].heated:return false
			o.running=true;o.time=OVEN_SECONDS+float(maxi(0,n-1));return true
		"stop":
			if not o.running:return false
			o.running=false;o.time=0.;return true
		"unload":
			if not o.door or o.unit<0 or not units[o.unit].heated or o.running:return false
			units[o.unit].demold=true;o.unit=-1;o.time=0.;return true
	return false
func air_action(id:String)->bool:
	if id=="on":compressor=not compressor;return true
	if id=="vent" and press_time==0.:air=0.;return true
	return false
func press_action(id:String,bearing:String)->bool:
	match id:
		"bearing":
			if press_time>0:return false
			selected_bearing=cycle_id(selected_bearing,BEARINGS);return true
		"align":
			if press_time>0 or press_target()<0:return false
			aligned=true;return true
		"start":
			var i:=press_target()
			if i<0 or not units[i].demold or press_time>0 or air<30. or selected_bearing!=bearing:return false
			air-=30.;press_index=i;press_time=PRESS_SECONDS;return true
		"stop":
			if press_time<=0:return false
			press_time=0.;press_index=-1;aligned=false;return true
	return false
func assembly_action(id:String,bushing:String,support:String)->bool:
	match id:
		"support":selected_support=cycle_id(selected_support,["без кронштейна","неповоротный","поворотный","поворотный с тормозом"]);return true
		"bushing_type":selected_bushing=cycle_id(selected_bushing,BUSHINGS);return true
		"bush":
			var i:=next_index("bush")
			if i<0 or units[i].bearings!=2 or selected_bushing!=bushing:return false
			units[i].bush=true;return true
		"coat":
			if not coating_unlocked() or support=="без кронштейна" or not all_flag("bush") or coating_time>0 or all_flag("coated") or next_index("assembled")!=0:return false
			coating_requested=true;coating_time=4.;return true
		"assemble":
			var i:=next_index("assembled")
			if i<0 or not units[i].bush or coating_time>0 or selected_support!=support:return false
			units[i].assembled=true;return true
		"measure":
			var i:=next_index("checked")
			if i<0 or not units[i].assembled:return false
			units[i].checked=true;return true
		"rework":
			for u in units:
				if u.checked and u.defect in ["flash","misaligned"]:
					u.defect="";u.checked=false;rework_count+=1;return true
		"scrap":
			for u in units:
				if u.checked and u.defect=="underfill":
					# Entire two-piece batch returns to casting; rejected quantity recorded.
					scrap_count+=COUNT;new_batch();return true
	return false
func quality_ok()->bool:
	if not all_flag("checked"):return false
	for u in units:
		if u.defect!="":return false
	return true
func dispatch_action(id:String)->bool:
	if not quality_ok():return false
	match id:
		"pack":
			if packed:return false
			packed=true;return true
		"label":
			if not packed or labelled:return false
			labelled=true;return true
		"ship":
			if not labelled or shipped:return false
			shipped=true;shipments+=1;return true
	return false
func tick(dt:float,auto_speed:float=1.,oven_speed:float=1.,press_speed:float=1.)->void:
	pour_remaining=maxf(0.,pour_remaining-dt);mix_remaining=maxf(0.,mix_remaining-dt)
	if compressor:air=minf(100.,air+dt*35.)
	if auto_time>0:
		auto_time=maxf(0.,auto_time-dt*auto_speed)
		if auto_time==0.:
			var i:=next_index("cast")
			if i>=0:units[i].fill=100;units[i].cast=true
	for o in ovens:
		if o.running:
			o.time=maxf(0.,o.time-dt*oven_speed)
			if o.time==0.:o.running=false;units[o.unit].heated=true
	if press_time>0:
		press_time=maxf(0.,press_time-dt*press_speed)
		if press_time==0.:
			var u:Dictionary=units[press_index];u.bearings+=1
			if not aligned and u.defect=="":u.defect="misaligned"
			press_index=-1;aligned=false
	if coating_time>0.:
		coating_time=maxf(0.,coating_time-dt)
		if coating_time==0.:
			for u in units:u.coated=true
func migrate(step:int)->void:
	# Earlier versions treated these stages as a single F action. Preserve completed stages.
	new_batch()
	for u in units:
		if step>=4:u.fill=100;u.cast=true
		if step>=5:u.heated=true;u.demold=true
		if step>=7:u.bearings=2
		if step>=8:u.bush=true;u.assembled=true;u.checked=true
	if step>=6:air=100.
	if step>=9:packed=true;labelled=true;shipped=true;shipments=maxi(1,shipments)
func snapshot()->Dictionary:
	return {"units":units.duplicate(true),"ovens":ovens.duplicate(true),"selected_material":selected_material,"selected_bearing":selected_bearing,"selected_bushing":selected_bushing,"selected_support":selected_support,"air":air,"compressor":compressor,"prepared":prepared,"auto_time":auto_time,"press_time":press_time,"press_index":press_index,"aligned":aligned,"checked_stations":checked_stations.duplicate(),"glasses":glasses,"shield":shield,"gloves":gloves,"shipments":shipments,"scrap_count":scrap_count,"rework_count":rework_count,"coating_time":coating_time,"coating_requested":coating_requested,"packed":packed,"labelled":labelled,"shipped":shipped,"stack_lift":stack_lift,"stack_dock":stack_dock,"stack_load":stack_load,"stack_delivered":stack_delivered}
static func valid(d:Variant)->bool:
	if not d is Dictionary or not d.has_all(["units","ovens","selected_material","selected_bearing","selected_bushing","selected_support","air","compressor","prepared","auto_time","press_time","press_index","aligned","checked_stations","glasses","shield","gloves","shipments","scrap_count","rework_count","coating_time","coating_requested","packed","labelled","shipped","stack_lift","stack_dock","stack_load","stack_delivered"]):return false
	if d.selected_support not in ["без кронштейна","неповоротный","поворотный","поворотный с тормозом"]:return false
	if d.selected_material not in MATERIAL_IDS or d.selected_bearing not in BEARINGS or d.selected_bushing not in BUSHINGS:return false
	for k in ["air","auto_time","press_time","coating_time","stack_lift","stack_dock"]:
		if typeof(d[k])!=TYPE_FLOAT or not is_finite(d[k]) or d[k]<0. or d[k]>100.:return false
	if d.auto_time>3. or d.press_time>PRESS_SECONDS or d.coating_time>4. or d.stack_lift>1. or d.stack_dock>1.:return false
	for k in ["compressor","prepared","aligned","glasses","shield","gloves","coating_requested","packed","labelled","shipped","stack_load","stack_delivered"]:
		if typeof(d[k])!=TYPE_BOOL:return false
	for k in ["shipments","scrap_count","rework_count"]:
		if typeof(d[k])!=TYPE_INT or d[k]<0:return false
	if typeof(d.press_index)!=TYPE_INT or d.press_index< -1 or d.press_index>=COUNT or (d.press_time>0)!=(d.press_index>=0):return false
	if not d.checked_stations is Array or d.checked_stations.size()>10:return false
	var seen:Array=[]
	for k in d.checked_stations:
		if k not in ["manual","auto","oven0","oven1","oven2","oven3","air","press","assembly","dispatch"] or k in seen:return false
		seen.append(k)
	if not d.units is Array or d.units.size()!=COUNT or not d.ovens is Array or d.ovens.size() not in [2,OVEN_COUNT]:return false
	for u in d.units:
		if not u is Dictionary or not u.has_all(["fill","cast","defect","heated","demold","bearings","bush","assembled","checked","coated"]):return false
		if typeof(u.fill)!=TYPE_INT or u.fill<0 or u.fill>125 or u.fill%25!=0 or u.defect not in DEFECTS or typeof(u.bearings)!=TYPE_INT or u.bearings<0 or u.bearings>2:return false
		for k in ["cast","heated","demold","bush","assembled","checked","coated"]:
			if typeof(u[k])!=TYPE_BOOL:return false
		if (u.cast and u.fill==0) or (u.heated and not u.cast) or (u.demold and not u.heated) or (u.bearings>0 and not u.demold) or (u.bush and u.bearings!=2) or (u.assembled and not u.bush) or (u.checked and not u.assembled) or (u.coated and not u.bush):return false
	seen=[]
	for o in d.ovens:
		if not o is Dictionary or not o.has_all(["door","unit","time","running"]):return false
		if typeof(o.door)!=TYPE_BOOL or typeof(o.running)!=TYPE_BOOL or typeof(o.unit)!=TYPE_INT or o.unit< -1 or o.unit>=COUNT or typeof(o.time)!=TYPE_FLOAT or not is_finite(o.time) or o.time<0. or o.time>OVEN_SECONDS+2.:return false
		if o.running and (o.door or o.unit<0 or o.time<=0.):return false
		if o.unit>=0:
			if o.unit in seen or not d.units[o.unit].cast or d.units[o.unit].demold:return false
			seen.append(o.unit)
	if d.press_index>=0 and (not d.units[d.press_index].demold or d.units[d.press_index].bearings>=2):return false
	if d.labelled and not d.packed:return false
	if d.shipped and (not d.labelled or d.shipments<1):return false
	if d.packed:
		for u in d.units:
			if not u.checked or u.defect!="":return false
	return true
func restore(d:Dictionary)->void:
	pour_remaining=0.;mix_remaining=0.
	for k in d:set(k,d[k].duplicate(true) if d[k] is Array or d[k] is Dictionary else d[k])
	while ovens.size()<OVEN_COUNT:ovens.append(empty_oven())
