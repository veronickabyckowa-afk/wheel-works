extends RefCounted
const State = preload("res://session_state.gd")
const PracticeState = preload("res://practice_state.gd")
const HandlingState = preload("res://handling_state.gd")
const SawState=preload("res://saw_state.gd")
const CatalogState=preload("res://catalog_state.gd")
const FormState=preload("res://form_state.gd")
const PrepState=preload("res://prep_state.gd")
const ProductionState=preload("res://production_state.gd")
const CareerState=preload("res://career_state.gd")
const MetalState=preload("res://metal_state.gd")
const ProbationState=preload("res://probation_state.gd")
const FacilityState=preload("res://facility_state.gd")
const ExpansionState=preload("res://expansion_state.gd")
const ManagementState=preload("res://management_state.gd")
const LogisticsState=preload("res://logistics_state.gd")
const UpgradeState=preload("res://upgrade_state.gd")
const CampaignState=preload("res://campaign_state.gd")
const LEGACY := "user://shift_v1.ww"
const ROOT := "user://slots/"
const SLOT_COUNT := 3
const MAX_BYTES := 262144
var directory := ROOT
func path_for(slot: int, automatic: bool=false) -> String:
	return directory+"slot_%d%s.ww" % [slot+1,"_auto" if automatic else ""]
func valid(d: Variant) -> bool:
	if not d is Array or d.size()<11:return false
	if (d[0]==1 and d.size()!=11) or (d[0]==2 and d.size()!=13) or (d[0]==3 and d.size()!=14) or (d[0]==4 and d.size()!=15) or (d[0]==5 and d.size()!=16) or (d[0]==6 and d.size()!=17) or (d[0]==7 and d.size()!=18) or (d[0]==8 and d.size()!=19) or (d[0]==9 and d.size()!=20) or (d[0]==10 and d.size()!=21) or (d[0]==11 and d.size()!=23) or (d[0]==12 and d.size()!=25) or (d[0]==13 and d.size()!=26) or (d[0]==14 and d.size()!=28) or (d[0]==15 and d.size()!=29) or d[0] not in [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15]:return false
	var types=[TYPE_INT,TYPE_VECTOR3,TYPE_VECTOR3,TYPE_FLOAT,TYPE_FLOAT,TYPE_INT,TYPE_FLOAT,TYPE_BOOL,TYPE_BOOL,TYPE_INT,TYPE_VECTOR3]
	for i in types.size():
		if typeof(d[i])!=types[i]:return false
	if not d[1].is_finite() or not d[2].is_finite() or not d[10].is_finite():return false
	if not is_finite(d[3]) or not is_finite(d[4]) or not is_finite(d[6]) or absf(d[4])>1.36:return false
	if d[5]<0 or d[5]>9 or d[6]<0 or d[6]>4 or (d[6]>0 and d[5]!=1) or d[9]<0:return false
	if d[0]>=2 and (typeof(d[11])!=TYPE_INT or d[11]<0 or not State.new().valid(d[12])):return false
	if d[0]>=3 and not PracticeState.valid(d[13]):return false
	if d[0]>=4:
		if not HandlingState.valid(d[14]):return false
		if "held" in d[13].locations.values() and "held" in d[14].locations.values():return false
	if d[0]>=5 and not SawState.valid(d[15]):return false
	if d[0]>=6 and not CatalogState.valid(d[16]):return false
	if d[0]>=7:
		if not FormState.valid(d[17]):return false
		if d[17].held!=0 and ("held" in d[13].locations.values() or "held" in d[14].locations.values()):return false
	if d[0]>=8 and not PrepState.valid(d[18]):return false
	if d[0]>=9 and not ProductionState.valid(d[19]):return false
	if d[0]>=10 and not CareerState.valid(d[20]):return false
	if d[0]>=11:
		if not MetalState.valid(d[21]) or not ProbationState.valid(d[22]):return false
		if d[22].stage>0 and (not d[20].active or d[20].mission!=8):return false
		if d[6]>0 and d[21].machines.lathe.running:return false
	if d[0]>=12:
		if not FacilityState.valid(d[23]) or not ExpansionState.valid(d[24]):return false
		if d[23].spent>d[20].balance+d[22].wallet:return false
	if d[0]>=13:
		if not ManagementState.valid(d[25]):return false
		if d[25].active and d[20].active and d[22].stage!=8:return false
		if d[25].owned and not d[24].rented:return false
		if not d[25].current.is_empty() and d[24].contract!=d[25].current.recipe and d[24].contract!="":return false
	if d[0]>=14:
		if not LogisticsState.valid(d[26]) or not UpgradeState.valid(d[27]):return false
		if d[26].table_form!=0 and (d[26].table_form in [d[17].held,d[17].mounted] or "table" not in d[27].installed):return false
	if d[0]>=15:
		if not CampaignState.valid(d[28]):return false
		if d[28].stage>0 and (not d[20].active or d[22].stage!=8):return false
		if d[28].final_id>=d[25].next_id:return false
	return true
func read(path: String) -> Array:
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<=32 or file.get_length()>MAX_BYTES:return []
	var digest:=file.get_buffer(32)
	var payload:=file.get_buffer(file.get_length()-32)
	file.close()
	if digest!=sha256(payload):return []
	var d=bytes_to_var(payload)
	return d if valid(d) else []
func sha256(payload: PackedByteArray) -> PackedByteArray:
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(payload)
	return h.finish()
func write(path: String,data: Array, backup: bool=false) -> bool:
	if not valid(data):return false
	var absolute:=ProjectSettings.globalize_path(path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())!=OK:return false
	var payload:=var_to_bytes(data)
	if payload.size()+32>MAX_BYTES:return false
	var out:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not out:return false
	out.store_buffer(sha256(payload))
	out.store_buffer(payload)
	out.flush()
	var ok:=out.get_error()==OK
	out.close()
	if not ok or read(path+".tmp").is_empty():
		DirAccess.remove_absolute(absolute+".tmp");return false
	# Only rotate a verified primary, never replace a good backup with corruption.
	if backup and not read(path).is_empty():
		if DirAccess.copy_absolute(absolute,absolute+".bak.tmp")!=OK:return false
		if DirAccess.rename_absolute(absolute+".bak.tmp",absolute+".bak")!=OK:return false
	return DirAccess.rename_absolute(absolute+".tmp",absolute)==OK
func candidates(slot: int) -> Array:
	var result: Array=[]
	for automatic in [false,true]:
		var base:=path_for(slot,automatic)
		for suffix in ["",".bak"]:
			var p: String=base+suffix
			var d:=read(p)
			if not d.is_empty():
				result.append({"path":p,"data":d,"time":int(d[11]) if d[0]>=2 else FileAccess.get_modified_time(p)*1000,"auto":automatic,"backup":suffix!=""})
	result.sort_custom(func(a,b):return a.time>b.time or (a.time==b.time and not a.backup and b.backup))
	return result
func has_files(slot: int) -> bool:
	for auto in [false,true]:
		for suffix in ["",".bak"]:
			if FileAccess.file_exists(path_for(slot,auto)+suffix):return true
	return false
func erase(slot: int) -> bool:
	var ok:=true
	for auto in [false,true]:
		for suffix in ["",".bak",".tmp",".bak.tmp"]:
			var p: String=path_for(slot,auto)+suffix
			if FileAccess.file_exists(p):ok=DirAccess.remove_absolute(ProjectSettings.globalize_path(p))==OK and ok
	return ok
