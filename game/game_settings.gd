extends RefCounted
const DEFAULTS := {"move_forward":KEY_W,"move_back":KEY_S,"move_left":KEY_A,"move_right":KEY_D,"sprint":KEY_SHIFT,"helmet":KEY_H,"inspect":KEY_E,"work":KEY_F,"save":KEY_F5,"load":KEY_F9,"inventory":KEY_I,"journal":KEY_J,"pause":KEY_P,"interact":KEY_T,"place":KEY_G,"rotate_item":KEY_Q,"wheel_left":KEY_Z,"wheel_right":KEY_X,"measure":KEY_M,"tool_use":KEY_C,"tool_reverse":KEY_Y,"belt_stow":KEY_B,"belt_1":KEY_1,"belt_2":KEY_2,"drop_item":KEY_V}
const LABELS := {"move_forward":"Вперёд","move_back":"Назад","move_left":"Влево","move_right":"Вправо","sprint":"Бег","helmet":"Каска","inspect":"Осмотр","work":"Выполнить операцию","save":"Сохранить","load":"Загрузить","inventory":"Инвентарь","journal":"Журнал событий","pause":"Пауза","interact":"Взять / взаимодействовать","place":"Положить / закрепить","rotate_item":"Осмотр предмета","wheel_left":"Маховик назад","wheel_right":"Маховик вперёд","measure":"Измерить","tool_use":"Использовать инструмент","tool_reverse":"Реверс инструмента","belt_stow":"Убрать на пояс","belt_1":"Пояс: ячейка 1","belt_2":"Пояс: ячейка 2","drop_item":"Отпустить предмет"}
var bindings := DEFAULTS.duplicate()
var autosave_minutes := 5
var active_slot := 0
var quality:=1 # 0 low / 1 medium / 2 high
var subtitles:=true
var large_subtitles:=false
var reduced_motion:=false
var sensitivity:=100
var volume:=80
var path := "user://settings.cfg"
func apply() -> void:
	for action in bindings:
		var name := StringName("ww_"+action)
		if not InputMap.has_action(name):InputMap.add_action(name)
		InputMap.action_erase_events(name)
		var ev:=InputEventKey.new()
		ev.physical_keycode=bindings[action]
		InputMap.action_add_event(name,ev)
func rebind(action: String, code: int) -> bool:
	if not bindings.has(action) or code in [KEY_NONE,KEY_ESCAPE,KEY_R]:return false
	for other in bindings:
		if other!=action and bindings[other]==code:return false
	bindings[action]=code
	apply()
	return true
func reset_keys() -> void:
	bindings=DEFAULTS.duplicate()
	apply()
func read() -> void:
	var cfg:=ConfigFile.new()
	if cfg.load(path)==OK:
		var interval=cfg.get_value("general","autosave",5)
		if interval in [0,5,10,15]:autosave_minutes=interval
		active_slot=clampi(int(cfg.get_value("general","slot",0)),0,2)
		quality=clampi(int(cfg.get_value("display","quality",1)),0,2)
		subtitles=bool(cfg.get_value("access","subtitles",true))
		large_subtitles=bool(cfg.get_value("access","large_subtitles",false))
		reduced_motion=bool(cfg.get_value("access","reduced_motion",false))
		sensitivity=clampi(int(cfg.get_value("access","sensitivity",100)),50,200)
		volume=clampi(int(cfg.get_value("access","volume",80)),0,100)
		var used: Array=[]
		var candidate: Dictionary={}
		# Preserve explicit existing assignments before filling defaults for new actions.
		for action in DEFAULTS:
			if not cfg.has_section_key("keys",action):continue
			var key:=int(cfg.get_value("keys",action,DEFAULTS[action]))
			if key in [KEY_NONE,KEY_ESCAPE,KEY_R] or key in used:continue
			candidate[action]=key
			used.append(key)
		for action in DEFAULTS:
			if candidate.has(action):continue
			var key: int=DEFAULTS[action]
			if key in used:
				for fallback in range(KEY_0,KEY_9+1):
					if fallback not in used:key=fallback;break
			if key in used:continue
			candidate[action]=key
			used.append(key)
		bindings=candidate if candidate.size()==DEFAULTS.size() else DEFAULTS.duplicate()
	apply()
func save() -> bool:
	var cfg:=ConfigFile.new()
	cfg.set_value("general","autosave",autosave_minutes)
	cfg.set_value("general","slot",active_slot)
	cfg.set_value("display","quality",quality)
	for k in ["subtitles","large_subtitles","reduced_motion","sensitivity","volume"]:cfg.set_value("access",k,get(k))
	for action in bindings:cfg.set_value("keys",action,bindings[action])
	return cfg.save(path)==OK
func key_name(action: String) -> String:return OS.get_keycode_string(bindings[action])
