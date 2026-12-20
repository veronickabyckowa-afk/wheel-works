extends Node3D
const State=preload("res://metal_state.gd")
const Model=preload("res://practice_model.gd")
const POSTS={"lathe":Vector3(-6.2,1.30,-7.16),"mill":Vector3(-5.3,1.40,-19.40),"drill":Vector3(7.4,1.25,-31.25),"weld":Vector3(-5.3,1.40,-31.38),"grind":Vector3(-5.4,1.35,-23.78)}
const VERBS={"check":"Осмотр","load":"Заготовка","secure":"Фиксация","start":"Пуск","stop":"Аварийный стоп","unload":"Забрать","service":"Обслужить"}
var state:=State.new()
var geo:=Model.new()
var targets:Dictionary={}
var displays:Dictionary={}
var parts:Dictionary={}
var game:Node
var focus:Label
var selected:="lathe"
func setup(owner:Node,hud:CanvasLayer)->void:
	game=owner;add_child(geo);geo.setup()
	geo.material("workpiece","a7afba",.8,.4)
	for id in POSTS:
		var panel:=geo.node(self,POSTS[id]);geo.box(panel,Vector3.ZERO,Vector3(.52,.38,.07),"blue")
		geo.box(panel,Vector3(0,.068,.04),Vector3(.46,.13,.01),"dark")
		displays[id]=geo.text_plate(panel,Vector3(0,.068,.049),"ПУЛЬТ",25,.0013)
		geo.text_plate(panel,Vector3(0,-.055,.046),"УПРАВЛЕНИЕ",23,.0012)
		for x in [-.205,.205]:geo.fastener(panel,Vector3(x,-.14,.043))
		geo.cylinder(panel,Vector3(-.14,-.132,.047),.023,.022,"red",Vector3(PI/2,0,0))
		geo.cylinder(panel,Vector3(.14,-.132,.047),.023,.022,"steel",Vector3(PI/2,0,0))
		targets[id]=geo.target(panel,"metal:"+id,Vector3(0,0,.065),Vector3(.56,.41,.035))
		var part:=geo.node(self,POSTS[id]+Vector3(0,-.24,-.22));parts[id]=part
		if id=="lathe":geo.ring(part,Vector3.ZERO,.073,.022,.15,"workpiece",Vector3(0,0,PI/2))
		else:
			geo.box(part,Vector3.ZERO,Vector3(.24,.035,.15),"workpiece")
			geo.box(part,Vector3(-.105,.075,0),Vector3(.035,.12,.15),"workpiece")
			if id in ["weld","grind"]:geo.box(part,Vector3(.105,.075,0),Vector3(.035,.12,.15),"workpiece")
		part.hide()
	focus=Label.new();focus.add_theme_constant_override("outline_size",6);focus.add_theme_font_size_override("font_size",17);focus.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;hud.add_child(focus);focus.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);focus.offset_left=-420;focus.offset_right=420;focus.offset_top=-260;focus.offset_bottom=-220;focus.hide()
func ray()->String:
	var p:Vector3=game.camera.global_position;var q:=PhysicsRayQueryParameters3D.create(p,p-game.camera.global_transform.basis.z*2.35,15,[game.player.get_rid()]);q.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider.has_meta("target"):return ""
	var id:=str(hit.collider.get_meta("target"));return id.trim_prefix("metal:") if id.begins_with("metal:") else ""
func input_action(action:String)->bool:
	if action!="interact":return false
	var id:=ray()
	if id.is_empty():return false
	if game.handling.owns_hands() or not game.practice.state.held().is_empty() or game.forms.state.held!=0:
		game.notify_player("Освободи руки");return true
	selected=id;game.menu.open_menu("metal");return true
func enabled(id:String)->bool:
	if is_instance_valid(game.facility) and (not game.facility.state.power or id in ["weld","grind"] and not game.facility.state.ventilation):return false
	if id=="lathe":return game.step==1 and game.busy==0.
	return not game.career.state.active or (game.career.state.mission==8 and game.probation.qualified())
func ppe(id:String)->bool:
	if not game.helmet:return false
	for k in State.REQUIRED[id]:
		if not game.production.state.get(k):return false
	return true
func operate(id:String,verb:String)->bool:
	if verb=="service" and is_instance_valid(game.facility) and game.facility.business.budget<160:return false
	var old:=state.penalty
	var ok:=state.action(id,verb,ppe(id),enabled(id))
	if state.penalty>old:
		game.fines+=state.penalty-old;game.session.emit_event("safety",state.incidents[-1].reason)
	if ok:
		game.practice.rig.gesture("button",targets[id].global_position)
		if verb=="service" and is_instance_valid(game.facility):
			game.facility.business.debit("repair",State.NAMES[id],160);game.facility.business.repairs+=160
		game.session.emit_event("metal",State.NAMES[id]+" / "+VERBS[verb])
		if verb=="unload" and id=="lathe" and game.step==1:game.complete_step()
		if verb=="start":game.menu.close_menu()
		game.notify_player(State.NAMES[id]+": "+VERBS[verb])
	else:game.notify_player("Проверь допуск, состояние детали, СИЗ и осмотр поста.")
	sync();return ok
func status(id:String)->String:
	var m:Dictionary=state.machines[id]
	if m.fault:return "ОТКАЗ"
	if m.running:return "%.0f%%"%(m.time/State.TIMES[id]*100.)
	if m.ready:return "ГОТОВО"
	if m.loaded:return "ФИКС." if m.secured else "ДЕТАЛЬ"
	return "ОСМОТРЕН" if m.checked else "ОЖИДАНИЕ"
func sync()->void:
	for id in State.NAMES:
		var m:Dictionary=state.machines[id];displays[id].text=status(id);parts[id].visible=m.loaded
func tick(dt:float)->void:
	for id in state.tick(dt,game.upgrades.state.speed("lathe") if is_instance_valid(game.upgrades) else 1.):game.notify_player(State.NAMES[id]+": цикл закончен")
	for id in State.NAMES:
		var m:Dictionary=state.machines[id]
		if m.running:
			if id=="lathe":game.spindle.rotate_x(dt*TAU*1.5)

	sync();var id:=ray();focus.visible=not id.is_empty();focus.text=game.settings.key_name("interact")+"  ·  Открыть пульт   "+State.NAMES.get(id,"")
func reset()->void:state.reset();sync()
func restore(d:Dictionary)->void:state.restore(d);sync()

func next_action(id:String)->String:
	var m:Dictionary=state.machines[id]
	if m.running:return "stop"
	if m.ready:return "unload"
	if m.fault or (m.wear>=80 and not m.loaded):return "service"
	if not m.checked:return "check"
	if not m.loaded:return "load"
	if not m.secured:return "secure"
	return "start"

func blocker(id:String)->String:
	var step:=next_action(id)
	if step=="stop":return ""
	if step=="service":return "Для ремонта нужно 160 ₽ на счёте предприятия." if game.facility.business.budget<160 else ""
	if not ppe(id):return "Надень недостающую защиту кнопками ниже."
	if step=="unload":return ""
	if not game.facility.state.power:return "На участке нет питания. Проверь электрощит."
	if id in ["weld","grind"] and not game.facility.state.ventilation:return "Включи вентиляцию в цехе."
	if not enabled(id):return "Сначала выполни распил заготовки." if id=="lathe" and game.step==0 else ("Токарная обработка доступна на втором этапе заказа." if id=="lathe" else "Сначала сдай экзамен у наставника.")
	if id!="lathe":
		if state.brackets>=2:return "Оба кронштейна готовы. Перейди на сборку."
		if state.next_bracket()!=id:return "Сейчас нужен другой пост — "+State.NAMES[state.next_bracket()]
	return ""
