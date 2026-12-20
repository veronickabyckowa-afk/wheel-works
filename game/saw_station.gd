extends Node3D
const State=preload("res://saw_state.gd")
const Model=preload("res://practice_model.gd")
const ACTIONS={"load":"Подать заготовку","length":"Выбрать длину","guard":"Защита","start":"Пуск","stop":"Стоп","unload":"Забрать отрезок"}
var state:=State.new()
var model:=Model.new()
var game: Node
var head: Node3D
var stock: MeshInstance3D
var offcut: MeshInstance3D
var gate: Node3D
var teeth: Array[Node3D]=[]
var clamps: Array[Node3D]=[]
var targets: Dictionary={}
var buttons: Dictionary={}
var display: Label3D
var hint: Label
var angle:=0.
func setup(owner: Node,hall: Node3D,hud: CanvasLayer) -> void:
	game=owner;add_child(model);model.setup()
	for obj in hall.get_children():
		var n:=str(obj.name)
		if n.begins_with("Saw blade placeholder") or n.begins_with("Metal blank") or n.begins_with("Clamp") and obj.position.distance_to(Vector3(-1.65,1.05,-10.3))<1.:obj.hide()
	# Moving guide carriage with band geometry, stock and independently visible end piece.
	head=model.node(self,Vector3(-1.65,1.48,-10.30))
	model.box(head,Vector3(0,.12,0),Vector3(1.13,.14,.18),"blue")
	model.box(head,Vector3(0,0,0),Vector3(1.05,.075,.016),"steel")
	for i in 32:
		var t:=model.box(head,Vector3(-.5+i*.032,-.041,0),Vector3(.013,.019,.016),"dark");teeth.append(t)
	for x in [-.48,.48]:
		model.box(head,Vector3(x,.025,0),Vector3(.11,.18,.16),"dark")
		model.cylinder(head,Vector3(x,.1,.09),.041,.014,"steel",Vector3(PI/2,0,0),12)
	for x in [-.28,.28]:
		var clamp:=model.node(self,Vector3(-1.65+x,1.16,-10.06));clamps.append(clamp)
		model.box(clamp,Vector3(0,.04,0),Vector3(.16,.18,.15),"dark")
		model.box(clamp,Vector3(0,-.045,0),Vector3(.20,.04,.16),"steel")
	stock=model.cylinder(self,Vector3(-1.65,1.09,-9.6),.065,1.45,"steel",Vector3(PI/2,0,0))
	offcut=model.cylinder(self,Vector3(-1.65,1.09,-10.55),.065,.25,"steel",Vector3(PI/2,0,0))
	gate=model.node(self,Vector3(-1.65,1.27,-10.54))
	model.box(gate,Vector3(0,.08,0),Vector3(1.08,.04,.025),"blue")
	for x in [-.54,.54]:model.box(gate,Vector3(x,-.06,0),Vector3(.035,.31,.035),"blue")
	for i in 10:model.box(gate,Vector3(-.45+i*.1,-.07,0),Vector3(.016,.27,.016),"steel")
	model.box(gate,Vector3(0,-.21,0),Vector3(1.08,.032,.025),"blue")
	# Controls face the east service side and are separate ray targets.
	var panel:=model.node(self,Vector3(-.76,1.30,-10.3));panel.rotation.y=PI/2
	model.box(panel,Vector3.ZERO,Vector3(.72,.49,.09),"blue")
	model.box(panel,Vector3(0,.154,.052),Vector3(.64,.13,.012),"dark")
	display=model.text_plate(panel,Vector3(0,.151,.060),"",28,.0015)
	var keys=["load","length","guard","start","stop","unload"]
	for i in keys.size():
		var id: String=keys[i]
		var p:=Vector3(-.23+(i%3)*.23,.035-floori(i/3.0)*.16,.065)
		var b:=model.node(panel,p);buttons[id]=b
		model.cylinder(b,Vector3.ZERO,.033,.026,"dark",Vector3(PI/2,0,0))
		model.cylinder(b,Vector3(0,0,.017),.026,.018,"red" if id=="stop" else ("white" if id=="start" else "steel"),Vector3(PI/2,0,0))
		model.text_plate(panel,p+Vector3(0,-.055,-.004),ACTIONS[id],20,.0012)
		targets[id]=model.target(panel,"saw:"+id,p+Vector3(0,0,.035),Vector3(.16,.075,.06))
	hint=Label.new();hint.add_theme_font_size_override("font_size",17);hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;hint.add_theme_constant_override("outline_size",6);hud.add_child(hint);hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);hint.offset_left=-420;hint.offset_right=420;hint.offset_top=-215;hint.offset_bottom=-170;hint.hide()
	sync()
func ray() -> String:
	var p: Vector3=game.camera.global_position;var q:=PhysicsRayQueryParameters3D.create(p,p-game.camera.global_transform.basis.z*2.35,7,[game.player.get_rid()]);q.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider.has_meta("target"):return ""
	var id:=str(hit.collider.get_meta("target"));return id.trim_prefix("saw:") if id.begins_with("saw:") else ""
func input_action(action: String) -> bool:
	if action!="interact":return false
	var id:=ray()
	if id.is_empty():return false
	if game.handling.owns_hands() or not game.practice.state.held().is_empty():game.notify_player("Освободи руки");return true
	operate(id);return true
func operate(id: String) -> bool:
	if id=="start" and is_instance_valid(game.upgrades) and not game.upgrades.state.can_work("saw"):return false
	if id=="start" and is_instance_valid(game.facility) and not game.facility.state.power:game.notify_player("Нет питания");return false
	if id=="start" and not game.helmet:game.notify_player("Надень каску перед пуском");return false
	var ok:=state.action(id)
	if ok:
		game.practice.rig.gesture("button",targets[id].global_position)
		game.notify_player(ACTIONS[id])
		if id=="unload":
			game.session.emit_event("production","Распил: отрезок %d мм"%State.LENGTHS[state.length_index])
			if game.step==0:
				if state.length_index==game.catalog.product().length_index:game.complete_step()
				else:game.notify_player("Размер не соответствует заказу. Нужен %d мм"%State.LENGTHS[game.catalog.product().length_index])
	else:game.notify_player("Операция недоступна: проверь состояние поста")
	sync();return ok
func tick(dt: float) -> void:
	if state.tick(dt*(game.upgrades.state.speed("saw") if is_instance_valid(game.upgrades) else 1.)):
		if is_instance_valid(game.upgrades):game.upgrades.state.operation("saw")
		game.notify_player("Распил завершён. Забери отрезок после открытия защиты")
	angle+=dt*4. if state.running else 0.
	sync()
	var id:=ray()
	hint.visible=not id.is_empty();hint.text=game.settings.key_name("interact")+"  ·  "+ACTIONS.get(id,"")
func sync() -> void:
	var progress:=clampf(state.time/State.DURATION,0.,1.)
	var travel:=smoothstep(0.,.32,progress)*(1.-smoothstep(.73,1.,progress)) if state.running else 0.
	head.position.y=1.48-.46*travel
	for i in teeth.size():teeth[i].position.x=-.5+fposmod(i*.032+angle,1.024)
	for i in clamps.size():clamps[i].position.x=-1.65+(-1 if i==0 else 1)*(.13 if state.running else .28)
	gate.position.y=1.27 if state.closed else 1.74
	stock.visible=state.loaded
	stock.position.z=-9.56-.30*minf(1.,progress*5)
	offcut.visible=state.ready
	offcut.mesh.height=State.LENGTHS[state.length_index]*.001
	offcut.position.z=-10.30-offcut.mesh.height*.5
	display.text="%d мм  ·  %s"%[State.LENGTHS[state.length_index],"%.0f%%"%(progress*100) if state.running else ("ГОТОВО" if state.ready else ("ЗАГРУЖЕН" if state.loaded else "ОЖИДАНИЕ"))]
func reset() -> void:state.reset();sync()
func restore(data: Dictionary) -> void:state.restore(data);sync()
