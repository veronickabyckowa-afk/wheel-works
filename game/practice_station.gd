extends Node3D
const State = preload("res://practice_state.gd")
const Model = preload("res://practice_model.gd")
const REACH := 2.2
var state := State.new()
var game: Node
var model := Model.new()
var items: Dictionary = {}
var item_targets: Dictionary = {}
var anchors: Dictionary = {}
var targets: Dictionary = {}
var held_anchor: Node3D
var gloves: Array[Node3D] = []
var drawer: Node3D
var cabinet: Node3D
var guard: Node3D
var fixture: Node3D
var chuck: Node3D
var jaws: Array[Node3D] = []
var carriage: Node3D
var wheel: Node3D
var start_cap: MeshInstance3D
var stop_cap: MeshInstance3D
var clamp_cap: MeshInstance3D
var status_text: Label3D
var caliper_slide: Node3D
var caliper_text: Label3D
var hint: Label
var crosshair: Label
var inspecting := false
var inspect_angles := Vector2.ZERO
var last_focus := ""
var button_flash := {"start":0.0,"stop":0.0,"clamp":0.0}

func setup(owner_game: Node, hud: CanvasLayer) -> void:
	game=owner_game
	position=Vector3(-8.27,0,-6.02)
	rotation.y=PI/2
	add_child(model)
	model.setup()
	build_bench()
	build_fixture()
	build_items()
	build_grips()
	crosshair=Label.new()
	crosshair.text="·"
	crosshair.add_theme_font_size_override("font_size",34)
	crosshair.add_theme_color_override("font_shadow_color",Color.BLACK)
	crosshair.add_theme_constant_override("shadow_outline_size",3)
	crosshair.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	hud.add_child(crosshair)
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hint=Label.new()
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size",18)
	hint.add_theme_color_override("font_color",Color("f1eee8"))
	var panel:=StyleBoxFlat.new();panel.bg_color=Color("1c2433e8");panel.content_margin_left=18;panel.content_margin_right=18;panel.content_margin_top=8;panel.content_margin_bottom=8;panel.set_corner_radius_all(4)
	hint.add_theme_stylebox_override("normal",panel)
	hud.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left=-490;hint.offset_right=490;hint.offset_top=-184;hint.offset_bottom=-112
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hint.hide()
	sync(true)

func anchor(id: String,parent: Node3D,p: Vector3) -> Node3D:
	var n:=model.node(parent,p);anchors[id]=n;return n
func target(id: String,parent: Node3D,p: Vector3,size: Vector3) -> Area3D:
	var a:=model.target(parent,id,p,size);targets[id]=a;return a
func build_bench() -> void:
	# Bench against the west wall, outside the tested central and transfer aisles.
	model.box(self,Vector3(0,.965,0),Vector3(1.95,.07,.63),"wood")
	model.box(self,Vector3(0,.921,.31),Vector3(1.95,.055,.025),"dark")
	model.body(self,Vector3(0,.965,0),Vector3(1.95,.07,.63))
	for x in [-.91,.91]:
		for z in [-.27,.27]:
			model.box(self,Vector3(x,.46,z),Vector3(.055,.92,.055),"dark")
			model.body(self,Vector3(x,.46,z),Vector3(.06,.92,.06))
			model.box(self,Vector3(x,.035,z),Vector3(.093,.025,.093),"rubber")
	model.box(self,Vector3(0,.17,-.27),Vector3(1.78,.045,.045),"dark")
	for x in [-.89,.89]:
		model.box(self,Vector3(x,1.424,-.309),Vector3(.048,.94,.045),"dark")
		model.box(self,Vector3(x,1.015,-.245),Vector3(.085,.028,.12),"steel")
		model.cylinder(self,Vector3(x,1.035,-.22),.010,.012,"dark",Vector3.ZERO,6)
	model.box(self,Vector3(0,1.49,-.285),Vector3(1.85,.85,.055),"paint")
	model.body(self,Vector3(0,1.49,-.30),Vector3(1.85,.85,.06))
	for x in [-.87,.87]:
		for y in [1.12,1.83]:model.fastener(self,Vector3(x,y,-.254))
	for x in range(13):
		for y in range(5):model.cylinder(self,Vector3(-.84+x*.069,1.25+y*.09,-.254),.006,.003,"dark",Vector3(PI/2,0,0),12)
	model.box(self,Vector3(.46,1.76,-.246),Vector3(.79,.16,.012),"dark")
	model.text_plate(self,Vector3(.46,1.79,-.236),"УЧЕБНЫЙ ПОСТ",36,.0014)
	model.text_plate(self,Vector3(.46,1.73,-.236),"Оснастка и измерения",24,.0013)
	# Cabinet and sliding drawer: only side/back panels are solid so an open cabinet is reachable.
	for x in [-.90,-.20]:
		model.box(self,Vector3(x,.47,0),Vector3(.035,.87,.56),"paint")
		model.body(self,Vector3(x,.47,0),Vector3(.035,.87,.56))
	model.box(self,Vector3(-.55,.09,0),Vector3(.70,.045,.56),"dark")
	model.box(self,Vector3(-.55,.46,-.27),Vector3(.68,.77,.03),"paint")
	model.body(self,Vector3(-.55,.46,-.27),Vector3(.68,.77,.03))
	model.box(self,Vector3(-.55,.64,0),Vector3(.67,.03,.54),"dark")
	drawer=model.node(self,Vector3(-.55,.77,0))
	model.box(drawer,Vector3(0,-.05,0),Vector3(.63,.024,.52),"steel")
	model.box(drawer,Vector3(0,0,.285),Vector3(.66,.19,.035),"paint")
	for x in [-.305,.305]:model.box(drawer,Vector3(x,.01,0),Vector3(.025,.10,.53),"steel")
	model.box(drawer,Vector3(0,.015,-.25),Vector3(.63,.09,.025),"steel")
	model.box(drawer,Vector3(0,0,.317),Vector3(.22,.025,.025),"dark")
	target("drawer",drawer,Vector3(0,0,.329),Vector3(.31,.10,.045))
	anchor("home_tool_b",drawer,Vector3(0,-.038,.04))
	cabinet=model.node(self,Vector3(-.89,.36,.29))
	model.box(cabinet,Vector3(.335,0,0),Vector3(.66,.49,.032),"paint")
	model.box(cabinet,Vector3(.59,0,.035),Vector3(.026,.12,.028),"dark")
	target("cabinet",cabinet,Vector3(.59,0,.047),Vector3(.11,.18,.065))
	anchor("home_large",self,Vector3(-.55,.113,.05))
	# Foam mat and dedicated parking pads. Pads are separate ray targets beneath an item.
	for def in [["home_hub",Vector3(-.24,1.008,-.15),Vector3(.22,.016,.22)],["pad_a",Vector3(-.25,1.008,.155),Vector3(.28,.016,.24)],["pad_b",Vector3(-.72,1.008,.065),Vector3(.35,.016,.33)]]:
		var id: String=def[0];var p: Vector3=def[1];var s: Vector3=def[2]
		model.box(self,p,s,"rubber" if id.begins_with("home") else "blue")
		for x in [-1,1]:model.box(self,p+Vector3(x*(s.x*.5-.008),.009,0),Vector3(.008,.003,s.z*.85),"white")
		anchor(id,self,p+Vector3(0,.0085,0))
		target(id,self,p+Vector3(0,.015,0),Vector3(s.x,.025,s.z))
	anchor("home_caliper",self,Vector3(-.31,1.65,-.225))
	model.box(self,Vector3(-.31,1.65,-.235),Vector3(.46,.018,.07),"dark")
	target("home_caliper",self,Vector3(-.31,1.69,-.21),Vector3(.44,.07,.07))
	anchor("home_tool_a",self,Vector3(-.73,1.48,-.205))
	for x in [-.81,-.65]:model.box(self,Vector3(x,1.445,-.228),Vector3(.023,.055,.052),"steel")
	target("home_tool_a",self,Vector3(-.73,1.48,-.193),Vector3(.25,.095,.07))
	# Local task light on the back rail.
	model.box(self,Vector3(-.39,1.895,-.235),Vector3(.54,.045,.12),"dark")
	model.box(self,Vector3(-.39,1.868,-.21),Vector3(.48,.012,.075),"white")
	var lamp:=OmniLight3D.new();lamp.position=Vector3(-.39,1.76,-.15);lamp.omni_range=1.6;lamp.light_energy=.65;lamp.light_color=Color("fff0db");add_child(lamp)

func build_fixture() -> void:
	fixture=model.node(self,Vector3(.39,1.03,-.07))
	model.box(fixture,Vector3(0,.035,0),Vector3(.57,.07,.37),"dark")
	for x in [-.25,.25]:
		for z in [-.145,.145]:model.cylinder(fixture,Vector3(x,.076,z),.012,.013,"steel",Vector3.ZERO,6)
	chuck=model.node(fixture,Vector3(-.12,.10,-.01))
	model.cylinder(chuck,Vector3.ZERO,.121,.052,"steel")
	model.ring(chuck,Vector3(0,.035,0),.115,.094,.016,"dark")
	for i in 3:
		var jaw:=model.node(chuck);jaw.rotation.y=TAU*i/3.;jaws.append(jaw)
		model.box(jaw,Vector3(.107,.054,0),Vector3(.056,.044,.036),"dark")
		for j in 3:model.box(jaw,Vector3(.087+j*.011,.079,0),Vector3(.003,.004,.033),"steel")
	anchor("fixture",chuck,Vector3(0,.047,0))
	target("fixture",chuck,Vector3(0,.10,0),Vector3(.21,.11,.21))
	carriage=model.node(fixture,Vector3(.12,.085,0))
	model.box(fixture,Vector3(.13,.072,.076),Vector3(.25,.025,.028),"steel")
	model.box(fixture,Vector3(.13,.072,-.075),Vector3(.25,.025,.028),"steel")
	model.box(carriage,Vector3(0,.022,0),Vector3(.18,.044,.16),"paint")
	model.box(carriage,Vector3(0,.055,0),Vector3(.10,.024,.11),"dark")
	anchor("holder",carriage,Vector3(0,.072,0))
	target("holder",carriage,Vector3(0,.09,0),Vector3(.15,.06,.12))
	# Handwheel with spokes, eccentric handle and an actually moving carriage.
	wheel=model.node(fixture,Vector3(.12,.074,.214))
	model.ring(wheel,Vector3.ZERO,.064,.049,.015,"steel",Vector3(PI/2,0,0))
	model.cylinder(wheel,Vector3.ZERO,.018,.024,"steel",Vector3(PI/2,0,0))
	for i in 3:
		var spoke:=model.node(wheel);spoke.rotation.z=TAU*i/3.;model.box(spoke,Vector3(.032,0,0),Vector3(.05,.009,.009),"steel")
	model.cylinder(wheel,Vector3(.053,0,.021),.013,.044,"dark",Vector3(PI/2,0,0))
	target("wheel",wheel,Vector3(0,0,.02),Vector3(.15,.15,.07))
	# Transparent hinged lid with handle; blocking is enforced by state, not real-machine instructions.
	guard=model.node(fixture,Vector3(-.045,.24,-.18))
	var glass:=StandardMaterial3D.new();glass.albedo_color=Color(.73,.85,.91,.20);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.roughness=.15;glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	var pane:=model.box(guard,Vector3(0,0,.186),Vector3(.53,.012,.36),"white");pane.material_override=glass
	for x in [-.265,.265]:model.box(guard,Vector3(x,0,.18),Vector3(.018,.022,.38),"dark")
	for z in [.0,.36]:model.box(guard,Vector3(0,0,z),Vector3(.55,.022,.018),"dark")
	model.box(guard,Vector3(0,.026,.354),Vector3(.13,.035,.038),"blue")
	target("guard",guard,Vector3(0,.036,.354),Vector3(.18,.09,.07))
	# Physical panel, buttons travel into their housings when operated.
	var panel:=model.node(self,Vector3(.79,1.21,.06))
	model.box(panel,Vector3.ZERO,Vector3(.25,.38,.15),"paint")
	for x in [-.107,.107]:
		for y in [-.17,.17]:model.fastener(panel,Vector3(x,y,.079))
	status_text=model.text_plate(panel,Vector3(0,.125,.080),"СТОП",24,.00125,true)
	start_cap=make_button(panel,"start",Vector3(-.059,.0,.084),"blue")
	stop_cap=make_button(panel,"stop",Vector3(.059,.0,.084),"red")
	clamp_cap=make_button(panel,"clamp",Vector3(0,-.11,.084),"dark")
	model.text_plate(panel,Vector3(-.059,.045,.080),"ПУСК",20,.0012,true)
	model.text_plate(panel,Vector3(.059,.045,.080),"СТОП",20,.0012,true)
	model.text_plate(panel,Vector3(0,-.065,.080),"ЗАЖИМ",20,.0012,true)
func make_button(parent: Node3D,id: String,p: Vector3,mat: String) -> MeshInstance3D:
	model.cylinder(parent,p,.036,.015,"dark",Vector3(PI/2,0,0))
	var cap:=model.cylinder(parent,p+Vector3(0,0,.014),.028,.018,mat,Vector3(PI/2,0,0))
	target(id,parent,p+Vector3(0,0,.018),Vector3(.081,.081,.055));return cap

func build_items() -> void:
	for id in State.HOMES:
		var item:=model.node(self);item.name=id;items[id]=item
		match id:
			"hub","large":
				var r: float=State.DIAMETERS[id]/2000.
				var h:=.074 if id=="hub" else .14
				model.ring(item,Vector3(0,h*.5,0),r,r*.41,h,"steel")
				model.ring(item,Vector3(0,h*.73,0),r*.83,r*.65,.014,"dark")
				for i in 6:
					var t:=TAU*i/6.;model.cylinder(item,Vector3(cos(t)*r*.68,h+.001,sin(t)*r*.68),.009 if id=="hub" else .013,.003,"dark",Vector3.ZERO,18)
				item_targets[id]=model.target(item,"item:"+id,Vector3(0,h*.5,0),Vector3(r*2,h+.03,r*2))
			"tool_a","tool_b":
				model.box(item,Vector3(0,.017,0),Vector3(.165,.034,.039),"dark" if id=="tool_a" else "blue")
				model.box(item,Vector3(-.078,.027,0),Vector3(.032,.014,.032),"steel",Vector3(0,PI/4,0))
				model.cylinder(item,Vector3(-.078,.036,0),.006,.004,"dark",Vector3.ZERO,6)
				item_targets[id]=model.target(item,"item:"+id,Vector3(0,.02,0),Vector3(.20,.07,.075))
			"caliper":
				model.box(item,Vector3(0,.016,0),Vector3(.42,.012,.022),"steel")
				for i in 40:
					model.box(item,Vector3(-.19+i*.01,.023,.005),Vector3(.001,.001,.012 if i%5==0 else .006),"dark")
				model.box(item,Vector3(-.196,.021,.036),Vector3(.025,.018,.074),"steel")
				caliper_slide=model.node(item,Vector3(-.17,0,0))
				model.box(caliper_slide,Vector3(0,.024,0),Vector3(.063,.022,.047),"dark")
				model.box(caliper_slide,Vector3(0,.02,.036),Vector3(.024,.018,.074),"steel")
				model.box(caliper_slide,Vector3(0,.036,0),Vector3(.045,.004,.025),"white")
				caliper_text=model.text_plate(caliper_slide,Vector3(0,.039,0),"0.0",28,.00055,true);caliper_text.rotation.x=-PI/2
				item_targets[id]=model.target(item,"item:"+id,Vector3(0,.025,.012),Vector3(.43,.06,.10))

func build_grips() -> void:
	held_anchor=model.node(game.camera,Vector3(.25,-.36,-.70))
	anchors["held"]=held_anchor
	for side in [-1,1]:
		var grip:=model.node(game.camera);gloves.append(grip)
		# Matte fabric sleeves and separate curved fingers; temporary first-person grip geometry.
		model.capsule(grip,Vector3(side*.07,-.10,.12),.048,.25,"fabric",Vector3(PI*.40,0,side*.18),Vector3(1,.95,.92))
		model.capsule(grip,Vector3(side*.024,-.027,.034),.043,.105,"seam",Vector3(PI*.42,0,side*.18),Vector3(.90,.85,.88))
		model.capsule(grip,Vector3(0,0,0),.034,.095,"glove",Vector3(PI*.46,0,0),Vector3(1,.94,.79))
		for i in 4:
			var x:=(-.024+i*.015)
			model.capsule(grip,Vector3(x,.014,-.044),.0105,.048-i*.003,"glove",Vector3(PI*.34,0,0),Vector3(.91,1,.92))
			model.capsule(grip,Vector3(x,.033,-.057),.0095,.028,"glove",Vector3(PI*.75,0,0))
		model.capsule(grip,Vector3(-side*.037,.010,-.014),.013,.048,"glove",Vector3(PI*.3,0,-side*.65))
		grip.hide()

func sync(immediate: bool=false,dt: float=0.0) -> void:
	var alpha:=1.0 if immediate else minf(1,dt*10.)
	drawer.position.z=lerpf(drawer.position.z,.28 if state.drawer_open else 0.,alpha)
	cabinet.rotation.y=lerp_angle(cabinet.rotation.y,-1.47 if state.cabinet_open else 0.,alpha)
	guard.rotation.x=lerpf(guard.rotation.x,0.0 if state.guard_closed else -1.47,alpha)
	carriage.position.x=lerpf(carriage.position.x,.14-state.feed*.09,alpha)
	wheel.rotation.z=-state.feed*TAU*2.
	for j in jaws:
		var shift: Vector3=j.basis.x*(-.026 if state.clamped else 0.)
		j.position=j.position.lerp(shift,alpha)
	for id in items:
		var item: Node3D=items[id]
		var loc: String=state.locations[id]
		var dest: Node3D=anchors[loc]
		if item.get_parent()!=dest:
			item.reparent(dest,false)
			item.transform=Transform3D.IDENTITY
		var visible_loc:=not (loc=="home_large" and not state.cabinet_open) and not (loc=="home_tool_b" and not state.drawer_open)
		item.visible=visible_loc
		item_targets[id].collision_layer=2 if visible_loc and loc!="held" else 0
	# Occupied pads are represented by their item, not an overlapping target under it.
	for p in anchors:
		if targets.has(p):targets[p].collision_layer=2 if state.at(p).is_empty() else 0
	if state.held().is_empty():inspecting=false
	var heavy:=state.heavy()
	var carry_pos:=Vector3(0,-.30,-.76) if heavy else Vector3(.28,-.36,-.65)
	if inspecting:carry_pos=Vector3(0,-.13,-.82)
	held_anchor.position=carry_pos
	held_anchor.rotation=Vector3(inspect_angles.y,inspect_angles.x,0) if inspecting else Vector3(-.12,0,0)
	for i in gloves.size():
		var grip:=gloves[i];var side: int=-1 if i==0 else 1
		grip.visible=not state.held().is_empty() and not inspecting and (heavy or side==1)
		grip.position=carry_pos+Vector3(side*(.15 if heavy else .034),-.06,.04)
		grip.rotation.z=side*-.20
	caliper_slide.position.x=-.188+state.measurement/1000.
	caliper_text.text="%.1f" % state.measurement
	status_text.text="ХОД" if state.cycle>0 else ("ГОТОВ" if state.clamped and state.guard_closed and not state.at("holder").is_empty() else "СТОП")
	for pair in [["start",start_cap],["stop",stop_cap],["clamp",clamp_cap]]:
		var id: String=pair[0];var cap: MeshInstance3D=pair[1];button_flash[id]=maxf(0.,button_flash[id]-dt)
		cap.position.z=.087 if button_flash[id]>0 else .098

func ray_target() -> String:
	var origin: Vector3=game.camera.global_position
	var target_pos: Vector3=origin-game.camera.global_transform.basis.z*REACH
	var query:=PhysicsRayQueryParameters3D.create(origin,target_pos,3,[game.player.get_rid()])
	query.collide_with_areas=true
	query.collide_with_bodies=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not hit.collider.has_meta("target"):return ""
	return str(hit.collider.get_meta("target"))
func tick(dt: float) -> void:
	if state.cycle>0:chuck.rotate_y(minf(state.cycle,dt)*TAU*.8)
	if state.tick(dt):game.session.emit_event("practice","Учебный цикл завершён")
	if not inspecting:
		last_focus=ray_target()
		if last_focus=="wheel":
			var amount: float=(float(Input.is_action_pressed("ww_wheel_right"))-float(Input.is_action_pressed("ww_wheel_left")))*dt*.48
			if not is_zero_approx(amount):state.turn(amount)
	sync(false,dt)
	update_hint()
func update_hint() -> void:
	var keys=game.settings
	var held:=state.held()
	var lines: Array[String]=[]
	if inspecting:lines.append("Осмотр: мышь — поворот · %s — завершить" % keys.key_name("rotate_item"))
	elif not last_focus.is_empty():
		var id:=last_focus
		var prompt: String=keys.key_name("interact")+"  •  "
		if id.begins_with("item:"):
			var item_id:=id.trim_prefix("item:")
			if held=="caliper" and State.DIAMETERS.has(item_id):lines.append(keys.key_name("measure")+"  •  Измерить  "+State.NAMES[item_id])
			elif held.is_empty():lines.append(prompt+"Взять  "+State.NAMES[item_id])
			else:lines.append(State.NAMES[item_id]+"  /  место занято")
		elif id=="wheel":lines.append("%s / %s  •  Маховик  ·  Подача %d%%" % [keys.key_name("wheel_left"),keys.key_name("wheel_right"),roundi(state.feed*100)])
		elif id in ["drawer","cabinet","guard","clamp","start","stop"]:
			var desc={"drawer":"Ящик","cabinet":"Шкаф","guard":"Защитная крышка","clamp":"Зажим","start":"Пуск учебного цикла","stop":"Стоп"}
			lines.append(prompt+desc[id])
		elif anchors.has(id):lines.append(keys.key_name("place")+"  •  "+("Установить заготовку" if id=="fixture" else ("Установить оснастку" if id=="holder" else "Положить предмет")))
	if not held.is_empty() and not inspecting:lines.append("В руках: "+State.NAMES[held]+(" · две руки / без бега" if state.heavy() else "")+"  ·  "+keys.key_name("rotate_item")+" — осмотр")
	if held=="caliper" and state.measurement>0:lines.append("Последний замер: %.1f мм" % state.measurement)
	hint.text="\n".join(lines);hint.visible=not lines.is_empty()
	crosshair.modulate=Color("f3eee7") if last_focus.is_empty() else Color("eac2cd")
func input_action(action: String) -> bool:
	if action=="rotate_item":
		if state.held().is_empty():return false
		inspecting=not inspecting;inspect_angles=Vector2.ZERO;sync(true);update_hint();return true
	if inspecting:return false
	var id:=ray_target()
	if id.is_empty():return false
	return operate(id,action)
func rotate_inspection(relative: Vector2) -> void:
	if not inspecting:return
	inspect_angles.x=wrapf(inspect_angles.x+relative.x*.012,-PI,PI)
	inspect_angles.y=wrapf(inspect_angles.y+relative.y*.012,-PI,PI)
	sync(true)
func operate(id: String,action: String="interact") -> bool:
	# All live input passes the reach/occlusion ray above. This pure dispatch is also used by tests.
	var ok:=false
	var message: String=""
	if action=="measure" and id.begins_with("item:"):
		ok=state.measure(id.trim_prefix("item:"));message="Измерено: %.1f мм" % state.measurement if ok else "Измерение недоступно"
	elif id.begins_with("item:") and action=="interact":
		var item_id:=id.trim_prefix("item:");ok=state.take(item_id);message="Взято: "+State.NAMES.get(item_id,"") if ok else "Предмет занят, закрыт или закреплён"
	elif anchors.has(id) and action in ["interact","place"]:
		ok=state.place(id);message="Предмет установлен" if ok else "Это место не подходит или занято"
	elif action=="interact":
		match id:
			"drawer":
				if not state.heavy():state.drawer_open=not state.drawer_open;ok=true;message="Ящик открыт" if state.drawer_open else "Ящик закрыт"
				else:message="Обе руки заняты"
			"cabinet":
				if not state.heavy():state.cabinet_open=not state.cabinet_open;ok=true;message="Шкаф открыт" if state.cabinet_open else "Шкаф закрыт"
				else:message="Обе руки заняты"
			"guard":ok=state.toggle_guard();message="Защита изменена" if ok else "Сначала останови цикл и освободи руки"
			"clamp":ok=state.toggle_clamp();message="Заготовка закреплена" if ok and state.clamped else ("Зажим снят" if ok else "Зажим недоступен");button_flash.clamp=.18
			"start":ok=state.start(game.helmet);message="Учебный цикл начат" if ok else "Пуск заблокирован: проверь зажим, оснастку, защиту и каску";button_flash.start=.18
			"stop":ok=state.stop();message="Учебный цикл остановлен" if ok else "Цикл уже остановлен";button_flash.stop=.18
			"wheel":message="Используй клавиши маховика"
	if not message.is_empty():game.notify_player(message)
	if ok and id not in ["drawer","cabinet"]:game.session.emit_event("practice",message)
	sync(false,0.016);update_hint();return ok
func restore_state(data: Dictionary) -> void:
	state.restore(data);inspecting=false;inspect_angles=Vector2.ZERO;chuck.rotation.y=0.;sync(true)
func reset() -> void:
	state.reset();inspecting=false;inspect_angles=Vector2.ZERO;chuck.rotation.y=0.;sync(true)
