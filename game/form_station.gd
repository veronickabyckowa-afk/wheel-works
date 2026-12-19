extends Node3D
const State=preload("res://form_state.gd")
const Model=preload("res://practice_model.gd")
var state:=State.new()
var model:=Model.new()
var game: Node
var molds: Dictionary={}
var targets: Dictionary={}
var homes: Dictionary={}
var mounted_anchor: Node3D
var held_anchor: Node3D
var hint: Label
func setup(owner: Node,hud: CanvasLayer) -> void:
	game=owner;add_child(model);model.setup()
	# Narrow shelf extension faces the clear front of the existing forms rack.
	model.box(self,Vector3(5.3,1.08,-6.69),Vector3(2.08,.055,.32),"dark")
	model.body(self,Vector3(5.3,1.08,-6.69),Vector3(2.08,.055,.32))
	for i in State.DIAMETERS.size():
		var d: int=State.DIAMETERS[i];var r:=d*.0005+.035
		var p:=Vector3(4.49+i*.405,1.146,-6.68)
		homes[d]=model.node(self,p)
		var mold:=model.node(self,p);molds[d]=mold
		model.ring(mold,Vector3.ZERO,r,d*.0005,.076,"steel")
		model.ring(mold,Vector3(0,-.041,0),r+.012,d*.0005-.007,.018,"dark")
		for n in 4:
			var a:=n*PI*.5;model.cylinder(mold,Vector3(cos(a)*(r-.017),.04,sin(a)*(r-.017)),.011,.010,"dark",Vector3.ZERO,6)
		var area:=model.target(mold,"form:take:%d"%d,Vector3.ZERO,Vector3(r*2+.02,.11,r*2+.02))
		targets["take:%d"%d]=area
		targets["home:%d"%d]=model.target(self,"form:home:%d"%d,p-Vector3.UP*.034,Vector3(r*2+.03,.045,r*2+.03))
		model.box(self,p+Vector3(0,-.054,.155),Vector3(.23,.05,.009),"blue")
		model.text_plate(self,p+Vector3(0,-.054,.161),"Ø %d"%d,28,.0014)
	# Mounting fixture sits to the east of the manual casting station.
	var p:=Vector3(5.50,.97,-3.45)
	model.box(self,p,Vector3(.34,.055,.45),"dark")
	model.box(self,p+Vector3(0,.039,0),Vector3(.30,.025,.40),"steel")
	model.body(self,p,Vector3(.34,.055,.45))
	mounted_anchor=model.node(self,p+Vector3(0,.10,0))
	targets.mount=model.target(self,"form:mount",mounted_anchor.position,Vector3(.34,.16,.45))
	held_anchor=model.node(game.camera,Vector3(0,-.37,-.70))
	hint=Label.new();hint.add_theme_font_size_override("font_size",17);hint.add_theme_constant_override("outline_size",6);hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;hud.add_child(hint);hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);hint.offset_left=-430;hint.offset_right=430;hint.offset_top=-215;hint.offset_bottom=-160;hint.hide()
	sync(true)
func ray() -> String:
	var p:Vector3=game.camera.global_position;var q:=PhysicsRayQueryParameters3D.create(p,p-game.camera.global_transform.basis.z*2.35,7,[game.player.get_rid()]);q.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider.has_meta("target"):return ""
	var id:=str(hit.collider.get_meta("target"));return id.trim_prefix("form:") if id.begins_with("form:") else ""
func input_action(action:String) -> bool:
	if action not in ["interact","place"]:return state.held!=0
	var id:=ray()
	if id.is_empty():return state.held!=0
	if not game.practice.state.held().is_empty() or game.handling.owns_hands():game.notify_player("Освободи руки");return true
	operate(id,action);return true
func operate(id:String,action:String) -> bool:
	var ok:=false;var target:Vector3=targets[id].global_position
	if id.begins_with("take:") and action=="interact":
		var d:=int(id.trim_prefix("take:"))
		if is_instance_valid(game.logistics) and game.logistics.state.table_form==d:return false
		if d==state.mounted and game.step==3 and (game.production.state.prepared or game.production.state.auto_time>0):
			game.notify_player("Заверши текущую заливку");return false
		ok=state.remove() if d==state.mounted else state.take(d)
	elif id=="mount" and action=="place":ok=state.install()
	elif id.begins_with("home:") and action=="place":ok=state.park(int(id.trim_prefix("home:")))
	if ok:
		game.practice.rig.gesture("lift" if action=="interact" else "place",target,true)
		if state.mounted!=0:
			game.notify_player("Форма Ø%d мм: %s"%[state.mounted,"подходит заказу" if matches_order() else "не подходит заказу"])
	else:game.notify_player("Форма не может быть перемещена сюда")
	sync(true);return ok
func matches_order() -> bool:return state.mounted==game.catalog.product().diameter
func sync(immediate:bool=false) -> void:
	for d in State.DIAMETERS:
		var mold:Node3D=molds[d]
		mold.global_transform=(held_anchor.global_transform if d==state.held else (mounted_anchor.global_transform if d==state.mounted else homes[d].global_transform))
		var on_table:bool=is_instance_valid(game.logistics) and game.logistics.state.table_form==d
		if on_table:mold.global_position=game.logistics.table_deck.global_position+Vector3.UP*.09
		targets["take:%d"%d].collision_layer=0 if d==state.held or on_table else 2
		targets["home:%d"%d].collision_layer=2 if d==state.held else 0
	targets.mount.collision_layer=2 if state.mounted==0 else 0
	if state.held!=0:game.practice.rig.set_carry("two",held_anchor.position,immediate)
func tick() -> void:
	sync()
	var id:=ray()
	hint.visible=not id.is_empty() or state.held!=0
	var text: String=""
	if id.begins_with("take:"):text="%s  ·  Форма Ø%d мм"%( [game.settings.key_name("interact"),int(id.trim_prefix("take:"))])
	elif id=="mount":text=game.settings.key_name("place")+"  ·  Установить форму"
	elif id.begins_with("home:"):text=game.settings.key_name("place")+"  ·  Вернуть форму на стеллаж"
	if state.held!=0:text+="   /   В руках Ø%d мм"%state.held
	hint.text=text
func reset() -> void:state.reset();sync(true)
func restore(d:Dictionary) -> void:state.restore(d);sync(true)
