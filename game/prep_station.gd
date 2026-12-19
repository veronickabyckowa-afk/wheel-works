extends Node3D
## An abstract preparation station; no engineering parameters or operating procedure for real equipment.
const State=preload("res://prep_state.gd")
const Model=preload("res://practice_model.gd")
const ACTIONS={"door":"Крышка","load":"Ступица","start":"Пуск","stop":"Стоп","unload":"Забрать"}
var state:=State.new()
var model:=Model.new()
var game:Node
var door:Node3D
var hub:Node3D
var raw:MeshInstance3D
var clean:MeshInstance3D
var targets:Dictionary={}
var display:Label3D
var status_light:MeshInstance3D
var hint:Label
func setup(owner:Node,hall:Node3D,hud:CanvasLayer) -> void:
	game=owner;add_child(model);model.setup()
	model.material("oxidized","77736f",.33,.88)
	door=model.node(self,Vector3(4.67,1.55,-12.10))
	for obj in hall.get_children():
		var n:=str(obj.name);var p:Vector3=obj.position
		if p.distance_to(Vector3(5.45,1.55,-12.14))>1.3:continue
		if n.begins_with("Blast cabinet enclosure"):obj.hide()
		if n.begins_with("Blast cabinet access") or n.begins_with("Blast cabinet viewing window") or n.begins_with("Blast glove port") or n.begins_with("Window grid") or n.begins_with("Hex") and absf(p.z+12.07)<.02:obj.reparent(door)
	model.body(door,Vector3(.78,0,-.04),Vector3(1.50,1.22,.055))
	# Hollow cabinet skin instead of the previous solid placeholder.
	model.box(self,Vector3(5.45,1.43,-13.43),Vector3(1.56,1.28,.07),"paint")
	for x in [4.70,6.20]:model.box(self,Vector3(x,1.43,-12.8),Vector3(.09,1.28,1.25),"paint")
	for y in [.81,2.06]:model.box(self,Vector3(5.45,y,-12.8),Vector3(1.56,.10,1.25),"paint")
	model.box(self,Vector3(5.45,.95,-12.75),Vector3(1.35,.065,1.03),"dark")
	for i in 12:model.box(self,Vector3(4.84+i*.11,.995,-12.75),Vector3(.025,.025,1.01),"steel")
	model.box(self,Vector3(5.45,2.02,-12.8),Vector3(.65,.018,.12),"white")
	var light:=OmniLight3D.new();light.position=Vector3(5.45,1.87,-12.75);light.light_energy=1.35;light.omni_range=1.5;light.light_color=Color("f4ede0");add_child(light)
	hub=model.node(self,Vector3(5.45,1.08,-12.68))
	raw=model.ring(hub,Vector3.ZERO,.10,.036,.10,"oxidized")
	clean=model.ring(hub,Vector3.ZERO,.10,.036,.10,"steel")
	# Controls on the left side, external to the cabinet's collision envelope.
	var panel:=model.node(self,Vector3(4.36,1.43,-12.05))
	model.box(panel,Vector3.ZERO,Vector3(.43,.64,.08),"blue")
	model.box(panel,Vector3(0,.23,.047),Vector3(.38,.12,.012),"dark")
	display=model.text_plate(panel,Vector3(0,.23,.055),"ОЖИДАНИЕ",26,.0014)
	var ids=["door","load","start","stop","unload"]
	for i in ids.size():
		var id:String=ids[i];var p:=Vector3(-.105+(i%2)*.21,.085-floori(i/2.)*.17,.061)
		model.cylinder(panel,p,.030,.023,"red" if id=="stop" else "steel",Vector3(PI/2,0,0))
		model.text_plate(panel,p+Vector3(0,-.055,0),ACTIONS[id],22,.0012)
		targets[id]=model.target(panel,"prep:"+id,p+Vector3(0,0,.03),Vector3(.16,.075,.05))
	status_light=model.cylinder(panel,Vector3(.11,-.255,.063),.023,.022,"dark",Vector3(PI/2,0,0))
	hint=Label.new();hint.add_theme_font_size_override("font_size",17);hint.add_theme_constant_override("outline_size",6);hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;hud.add_child(hint);hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);hint.offset_left=-420;hint.offset_right=420;hint.offset_top=-215;hint.offset_bottom=-160;hint.hide()
	sync()
func ray() -> String:
	var p:Vector3=game.camera.global_position;var q:=PhysicsRayQueryParameters3D.create(p,p-game.camera.global_transform.basis.z*2.35,7,[game.player.get_rid()]);q.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider.has_meta("target"):return ""
	var id:=str(hit.collider.get_meta("target"));return id.trim_prefix("prep:") if id.begins_with("prep:") else ""
func input_action(action:String) -> bool:
	if action!="interact":return false
	var id:=ray()
	if id.is_empty():return false
	if game.handling.owns_hands() or not game.practice.state.held().is_empty():game.notify_player("Освободи руки");return true
	operate(id);return true
func operate(id:String) -> bool:
	if id=="start" and is_instance_valid(game.upgrades) and not game.upgrades.state.can_work("prep"):return false
	if id=="start" and is_instance_valid(game.facility) and not game.facility.state.power:game.notify_player("Нет питания");return false
	if id=="door":
		var p:Vector3=game.player.global_position
		if p.x>4.55 and p.x<6.45 and p.z>-12.35 and p.z< -10.35:
			game.notify_player("Отойди от траектории крышки");return false
	if id=="load" and game.step!=2:game.notify_player("Нужна обработанная ступица по текущему заказу");return false
	if id=="start" and not game.helmet:game.notify_player("Надень каску");return false
	var ok:=state.action(id)
	if ok:
		game.practice.rig.gesture("button",targets[id].global_position)
		game.notify_player(ACTIONS[id])
		if id=="unload":
			game.session.emit_event("production","Поверхность ступицы подготовлена: "+game.catalog.hub().name)
			if game.step==2:game.complete_step()
	else:game.notify_player("Проверь состояние камеры")
	sync();return ok
func tick(dt:float) -> void:
	if state.tick(dt*(game.upgrades.state.speed("prep") if is_instance_valid(game.upgrades) else 1.)):
		if is_instance_valid(game.upgrades):game.upgrades.state.operation("prep")
		game.notify_player("Подготовка завершена. Забери ступицу")
	if state.running:hub.rotation.y+=dt*2.5
	sync()
	var id:=ray();hint.visible=not id.is_empty();hint.text=game.settings.key_name("interact")+"  ·  "+ACTIONS.get(id,"")
func sync() -> void:
	door.rotation.y=-1.44 if state.door_open else 0.
	hub.visible=state.loaded or state.ready
	var h:Dictionary=game.catalog.hub()
	hub.scale=Vector3(h.outer*.005,h.width*.01,h.outer*.005)
	raw.visible=not state.ready;clean.visible=state.ready
	status_light.material_override=model.colors.white if state.running or state.ready else model.colors.dark
	display.text="%.0f%%"%(state.progress*100) if state.running else ("ГОТОВО" if state.ready else ("СТУПИЦА" if state.loaded else "ОЖИДАНИЕ"))
func reset() -> void:state.reset();hub.rotation.y=0.;sync()
func restore(d:Dictionary) -> void:state.restore(d);sync()
