extends RefCounted
const DEFAULTS := {"move_forward":KEY_W,"move_back":KEY_S,"move_left":KEY_A,"move_right":KEY_D,"sprint":KEY_SHIFT,"helmet":KEY_H,"inspect":KEY_E,"work":KEY_F,"save":KEY_F5,"load":KEY_F9,"inventory":KEY_I,"journal":KEY_J,"pause":KEY_P}
const LABELS := {"move_forward":"Вперёд","move_back":"Назад","move_left":"Влево","move_right":"Вправо","sprint":"Бег","helmet":"Каска","inspect":"Осмотр","work":"Выполнить операцию","save":"Сохранить","load":"Загрузить","inventory":"Инвентарь","journal":"Журнал событий","pause":"Пауза"}
var bindings := DEFAULTS.duplicate()
var autosave_minutes := 5
var active_slot := 0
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
		var used: Array=[]
		var candidate:=DEFAULTS.duplicate()
		for action in DEFAULTS:
			candidate[action]=int(cfg.get_value("keys",action,DEFAULTS[action]))
			if candidate[action] in [KEY_NONE,KEY_ESCAPE,KEY_R] or candidate[action] in used:
				candidate=DEFAULTS.duplicate()
				break
			used.append(candidate[action])
		bindings=candidate
	apply()
func save() -> bool:
	var cfg:=ConfigFile.new()
	cfg.set_value("general","autosave",autosave_minutes)
	cfg.set_value("general","slot",active_slot)
	for action in bindings:cfg.set_value("keys",action,bindings[action])
	return cfg.save(path)==OK
func key_name(action: String) -> String:return OS.get_keycode_string(bindings[action])
