extends Node3D
var shift_hud=preload("res://shift_hud.gd").new()
var player: CharacterBody3D
var camera: Camera3D
var yaw := 0.0
var pitch := 0.0
var zone_label: Label
var points: Array = []
var inspected := false
const Session = preload("res://session_state.gd")
const Store = preload("res://save_store.gd")
const Settings = preload("res://game_settings.gd")
const Menu = preload("res://session_menu.gd")
const Practice = preload("res://practice_station.gd")
const Handling = preload("res://handling_station.gd")
const Traffic = preload("res://traffic_markings.gd")
const Lathe = preload("res://lathe_detail.gd")
const Saw=preload("res://saw_station.gd")
const Catalog=preload("res://catalog_state.gd")
const Forms=preload("res://form_station.gd")
const Prep=preload("res://prep_station.gd")
var prep:Node3D
const Production=preload("res://production_station.gd")
var production:Node3D
const Career=preload("res://career_world.gd")
var career:Node3D
const Metal=preload("res://metal_world.gd")
const Probation=preload("res://probation_state.gd")
var metal:Node3D
var probation:=Probation.new()
var campaign:=preload("res://campaign_state.gd").new()
const Art=preload("res://art_world.gd")
var art:Node3D
const Facility=preload("res://facility_world.gd")
var facility:Node3D
var logistics:Node3D
var upgrades:Node3D
var forms:Node3D
var catalog:=Catalog.new()
var saw: Node3D
var lathe_detail: Node3D
var handling: Node3D
var practice: Node3D
var session := Session.new()
var store := Store.new()
var settings := Settings.new()
var menu: Control
var last_window_preset:=-1
var help: Label
var time_label: Label
var subtitles_label:Label
var subtitle_until:=0
var world_env: Environment
var daylight_sun: DirectionalLight3D
var ceiling_lamps:Array[OmniLight3D]=[]
var autosave_deadline := 0
var slot_armed := false
var last_snapshot_ms := 0

func _ready() -> void:
	get_window().title="Wheel Works"
	settings.read()
	slot_armed=not store.has_files(settings.active_slot)
	reset_autosave_timer()
	world_env=null
	var model = load("res://assets/workshop.glb") as PackedScene
	if model == null:
		push_error("Workshop geometry missing")
		return
	var hall=model.instantiate()
	add_child(hall)
	add_child(spindle)
	lathe_detail=Lathe.new()
	add_child(lathe_detail)
	lathe_detail.setup(hall,spindle)
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://layout.json"))
	if not raw is Dictionary:
		push_error("Layout data missing")
		return
	points = raw["points"]
	for c in raw["colliders"]:
		# Replacement architecture has openings for windows, washroom and annex.
		if (c.p[0]==26 and c.p[2]==-14) or (c.p[0]==-9 and c.p[2]==-18) or (c.p[0]==11.5 and c.p[2]==-11):continue
		collider(Vector3(c["p"][0],c["p"][1],c["p"][2]),Vector3(c["s"][0],c["s"][1],c["s"][2]),float(c["rx"]))
	var markings:=Traffic.new()
	add_child(markings)
	markings.setup()
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9da6b1")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d5dce1")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.97
	env.adjustment_enabled=true
	env.adjustment_contrast=1.035
	env.adjustment_saturation=.86
	env_node.environment = env
	world_env=env
	add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,-66,0)
	sun.light_color = Color("e4e9ef")
	sun.light_energy = 0.75
	add_child(sun)
	daylight_sun=sun
	for z in [-5.,-15.,-25.]:
		var wash:=SpotLight3D.new();add_child(wash)
		wash.position=Vector3(-8.52,4.75,z);wash.look_at(Vector3(-3.2,.35,z-1.6))
		wash.spot_range=9.;wash.spot_angle=42.;wash.spot_angle_attenuation=1.6
		wash.light_color=Color("cadfff");wash.light_specular=.48
		window_lights.append(wash)
	for x in [-5.5,0.,5.5,17.,23.]:
		var end_z := 35 if x<10 else 27
		for y in range(3,end_z,6):
			var lamp := OmniLight3D.new()
			lamp.position=Vector3(x,6.35 if x<10 else 5.1,-y)
			lamp.omni_range=10.
			lamp.omni_attenuation=0.8
			lamp.light_energy=1.53 if x<10. else 1.77
			lamp.light_color=Color("fff0d9") if x<10. else Color("deebff")
			add_child(lamp);ceiling_lamps.append(lamp)
	for x in [-5.5,0.,5.5]:
		var lamp := OmniLight3D.new()
		lamp.position=Vector3(x,6.40,-33.0)
		lamp.omni_range=7.
		lamp.light_energy=1.6
		add_child(lamp);ceiling_lamps.append(lamp)
	player=CharacterBody3D.new()
	player.collision_mask=1|4|8
	player.position=Vector3(0,0,-1.0)
	player.floor_snap_length=.45
	player.floor_max_angle=deg_to_rad(48)
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius=.29
	cap.height=1.65
	shape.shape=cap
	shape.position.y=.825
	player.add_child(shape)
	camera=Camera3D.new()
	camera.position.y=1.65
	camera.fov=75
	camera.current=true
	camera.near=.04
	player.add_child(camera)
	add_child(player)
	var hud := CanvasLayer.new()
	add_child(hud)
	var title := Label.new()
	title.text="WHEEL WORKS     /     ЦЕХ  01"
	title.position=Vector2(26,14)
	title.add_theme_font_size_override("font_size",20)
	title.add_theme_color_override("font_shadow_color",Color.BLACK)
	var badge:=StyleBoxFlat.new()
	badge.bg_color=Color("172638ef")
	badge.border_color=Color("b74a66")
	badge.border_width_left=5
	badge.content_margin_left=15
	badge.content_margin_right=15
	badge.content_margin_top=3
	badge.content_margin_bottom=3
	title.add_theme_stylebox_override("normal",badge)
	title.add_theme_color_override("font_color",Color("fff5df"))
	hud.add_child(title)
	help = Label.new()
	refresh_help()
	help.position=Vector2(26,52)
	help.add_theme_font_size_override("font_size",16)
	help.add_theme_color_override("font_shadow_color",Color.BLACK)
	help.add_theme_constant_override("shadow_outline_size",3)
	hud.add_child(help)
	time_label=Label.new()
	time_label.position=Vector2(26,78)
	time_label.add_theme_font_size_override("font_size",15)
	time_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	time_label.add_theme_constant_override("shadow_outline_size",3)
	hud.add_child(time_label)
	zone_label=Label.new()
	zone_label.position=Vector2(26,103)
	zone_label.add_theme_font_size_override("font_size",19)
	zone_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	zone_label.add_theme_constant_override("shadow_outline_size",4)
	hud.add_child(zone_label)
	order=Label.new()
	order.position=Vector2(26,787)
	order.add_theme_font_size_override("font_size",22)
	var panel=StyleBoxFlat.new()
	panel.bg_color=Color("172638ed")
	panel.border_color=Color("b83e58")
	panel.border_width_left=5
	panel.content_margin_left=10
	panel.content_margin_right=12
	order.add_theme_color_override("font_color",Color("fff5df"))
	panel.content_margin_top=12
	panel.content_margin_bottom=12
	order.add_theme_stylebox_override("normal",panel)
	hud.add_child(order)
	status=Label.new()
	status.position=Vector2(26,158)
	status.add_theme_font_size_override("font_size",19)
	status.add_theme_color_override("font_shadow_color",Color.BLACK)
	status.add_theme_constant_override("shadow_outline_size",4)
	hud.add_child(status)
	notice.position=Vector2(26,202)
	notice.add_theme_constant_override("outline_size",5)
	hud.add_child(notice)
	subtitles_label=Label.new();hud.add_child(subtitles_label)
	subtitles_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	subtitles_label.offset_left=-560;subtitles_label.offset_right=560;subtitles_label.offset_top=-195;subtitles_label.offset_bottom=-112
	subtitles_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;subtitles_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	subtitles_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var caption_style:=StyleBoxFlat.new();caption_style.bg_color=Color("111820e6");caption_style.content_margin_left=12;caption_style.content_margin_right=12
	subtitles_label.add_theme_stylebox_override("normal",caption_style);subtitles_label.hide()
	practice=Practice.new()
	add_child(practice)
	practice.setup(self,hud)
	handling=Handling.new()
	add_child(handling)
	handling.setup(self,hud)
	saw=Saw.new();add_child(saw);saw.setup(self,hall,hud)
	forms=Forms.new();add_child(forms);forms.setup(self,hud)
	prep=Prep.new();add_child(prep);prep.setup(self,hall,hud)
	production=Production.new();add_child(production);production.setup(self,hall,hud)
	career=Career.new();add_child(career);career.setup(self,hud)
	metal=Metal.new();add_child(metal);metal.setup(self,hud)
	facility=Facility.new();add_child(facility);facility.setup(self,hall,hud)
	logistics=preload("res://logistics_world.gd").new();add_child(logistics);logistics.setup(self,hud)
	upgrades=preload("res://upgrade_world.gd").new();add_child(upgrades);upgrades.setup(self)
	art=Art.new();add_child(art);art.setup(self,hall)
	shift_hud.setup(self,hud)
	end_screen=ColorRect.new()
	end_screen.color=Color("191728f5")
	hud.add_child(end_screen)
	end_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var message=Label.new()
	message.text="СМЕНА ПРЕРВАНА\n\nНесчастный случай у токарного станка. Персонаж погиб.\nДождись полной остановки перед осмотром.\n\nR    /    Начать смену заново     ·     F9    /    Загрузить запись"
	message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size",27)
	end_screen.add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_screen.hide()
	menu=Menu.new()
	hud.add_child(menu)
	menu.setup(self)
	apply_display_settings()
	update_daylight()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if DisplayServer.get_name()!="headless":menu.open_menu("home")
	elif not slot_armed:menu.open_menu("load")

func collider(p:Vector3,s:Vector3,angle:float=0.) -> void:
	var body := StaticBody3D.new()
	body.position=p
	body.rotation.x=angle
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size=s
	node.shape=shape
	body.add_child(node)
	add_child(body)

func refresh_help() -> void:
	if not is_instance_valid(help):return
	help.text="%s%s%s%s — движение  ·  %s — каска  ·  %s — осмотр  ·  %s — инвентарь  ·  %s — сохранить  ·  %s — загрузить  ·  Esc — меню" % [settings.key_name("move_forward"),settings.key_name("move_left"),settings.key_name("move_back"),settings.key_name("move_right"),settings.key_name("helmet"),settings.key_name("inspect"),settings.key_name("inventory"),settings.key_name("save"),settings.key_name("load")]

func _input(event: InputEvent) -> void:
	if not is_instance_valid(menu) or not menu.visible:return
	if event is InputEventKey and event.pressed and not event.echo:
		if menu.receive_key(event.physical_keycode):get_viewport().set_input_as_handled()
		elif event.physical_keycode==KEY_ESCAPE:
			menu.back()
			get_viewport().set_input_as_handled()

func pressed(event: InputEvent, action: String) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==settings.bindings[action]

func _unhandled_input(event:InputEvent) -> void:
	if not is_instance_valid(player) or not is_instance_valid(menu) or menu.visible:return
	if event is InputEventKey and event.physical_keycode==settings.bindings.summary and not event.echo:
		shift_hud.detail=event.pressed
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and not end_screen.visible and logistics.active=="" and not practice.inspecting and career.chat_menu():return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var key:=InputEventKey.new();key.physical_keycode=settings.bindings.interact;key.pressed=true
		var focus:String=handling.ray()
		if focus.begins_with("bolt") and handling.state.held()=="wrench":key.physical_keycode=settings.bindings.tool_use
		elif focus.begins_with("home_") and handling.state.held()!="":key.physical_keycode=settings.bindings.place
		_unhandled_input(key);return
	if pressed(event,"load"):
		menu.open_menu("load")
		return
	if end_screen.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_R: restart()
		return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		if practice.inspecting:
			practice.rotate_inspection(event.relative)
			return
		yaw-=event.screen_relative.x*.0024*settings.sensitivity/100.
		pitch=clamp(pitch-event.screen_relative.y*.0024*settings.sensitivity/100.,-1.35,1.35)
		player.rotation.y=yaw
		camera.rotation.x=pitch
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_ESCAPE or pressed(event,"pause"):menu.open_menu("pause");return
		if pressed(event,"save"):menu.open_menu("save");return
		if pressed(event,"inventory"):menu.open_menu("inventory");return
		if pressed(event,"journal"):menu.open_menu("journal");return
		for action in ["interact","place","rotate_item","measure","belt_stow","belt_1","belt_2","drop_item","tool_use","tool_reverse"]:
			if pressed(event,action):
				if logistics.active!="" and logistics.input_action(action):return
				if career.input_action(action):return
				if facility.input_action(action):return
				if career.state.active and career.state.mission<8:
					if career.state.mission==6 and handling.input_action(action):return
					notify_player("Сначала выполни задание наставника.");return
				if not logistics.input_action(action) and not metal.input_action(action) and not forms.input_action(action) and not production.input_action(action) and not prep.input_action(action) and not saw.input_action(action) and not handling.input_action(action):practice.input_action(action)
				return
		if practice.inspecting or logistics.active!="":return
		if pressed(event,"helmet"):
			helmet=not helmet
			if helmet: penalized=false
		if pressed(event,"inspect"):
			if (busy>0 or metal.state.machines.lathe.running) and available():
				session.emit_event("safety","Смена прервана: несчастный случай")
				end_screen.show()
			else: inspected=not inspected
		if pressed(event,"work"):
			if step<9 and busy<=0 and (not career.state.active or career.state.mission>=8):
				preload("res://workshop_help.gd").use(self)
			else:advance()
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _physics_process(delta:float) -> void:
	if not is_instance_valid(player):return
	shift_hud.visible=not (end_screen.visible or menu.visible)
	if end_screen.visible or menu.visible:
		shift_hud.detail=false
		if is_instance_valid(art):art.mute();art.mixer.menu_tick(delta)
		handling.pause(true)
		return
	handling.pause(false)
	if Time.get_ticks_msec()>until_ms:notice.text=""
	if Time.get_ticks_msec()>subtitle_until:subtitles_label.hide()
	session.tick(delta)
	update_daylight()
	update_shift(delta)
	maybe_autosave()
	practice.tick(delta)
	handling.tick(delta)
	saw.tick(delta)
	forms.tick()
	prep.tick(delta)
	production.tick(delta)
	career.tick(delta)
	metal.tick(delta)
	observe_probation()
	var v:=Vector2.ZERO
	if Input.is_action_pressed("ww_move_forward"):v.y-=1
	if Input.is_action_pressed("ww_move_back"):v.y+=1
	if Input.is_action_pressed("ww_move_left"):v.x-=1
	if Input.is_action_pressed("ww_move_right"):v.x+=1
	var d:=player.transform.basis*Vector3(v.normalized().x,0,v.normalized().y)
	var speed:=4.0 if Input.is_action_pressed("ww_sprint") else 2.5
	if practice.state.heavy():speed=1.5
	if handling.owns_hands():speed=minf(speed,handling.state.carry_speed())
	if forms.state.held!=0:speed=minf(speed,2.1)
	if practice.inspecting:speed=0.0
	if career.state.kit==1:speed=minf(speed,2.0)
	if career.state.active and facility.management.rank<3 and facility.state.energy<20.:speed=minf(speed,1.8)
	var walk:=Vector2(player.velocity.x,player.velocity.z)
	var desired:=Vector2(d.x,d.z)*speed
	walk=walk.move_toward(desired,delta*(30. if v.is_zero_approx() else 20.))
	if speed==0. or logistics.active!="" or handling.carrying_cart:walk=Vector2.ZERO
	player.velocity.x=walk.x
	player.velocity.z=walk.y
	player.velocity.y-=9.8*delta
	if player.is_on_floor():player.velocity.y=0
	if logistics.active!="":logistics.drive(delta,v.normalized())
	elif handling.carrying_cart:handling.drive(delta,v.normalized())
	else:player.move_and_slide()
	practice.rig.profile(career.state.appearance)
	practice.rig.equipment(production.state.gloves)
	practice.rig.tick(delta,0. if settings.reduced_motion else Vector2(player.velocity.x,player.velocity.z).length())
	facility.tick(delta,Vector2(player.velocity.x,player.velocity.z).length())
	logistics.tick(delta);upgrades.tick(delta);campaign.tick(self)
	art.tick(delta)
	show_job()
	if player.position.y < -3 or player.position.z>11:
		player.position=Vector3(0,.1,-1.0)
		player.velocity=Vector3.ZERO
	var nearest:Dictionary={}
	var dist:=3.2
	for p in points:
		var pos:=Vector3(p["p"][0],p["p"][1],p["p"][2])
		var dd:=player.position.distance_to(pos)
		if dd<dist:
			dist=dd
			nearest=p
	if player.position.distance_to(Vector3(-7.3,0,-6.02))<2.1:
		zone_label.text="Учебный пост   ·   "+settings.key_name("interact")+" — взять / взаимодействовать   ·   "+settings.key_name("place")+" — положить"
	elif player.position.distance_to(Vector3(17.5,0,-25.5))<4.2:
		zone_label.text="Участок сборки и перевозки   ·   "+settings.key_name("interact")+" — взять / тележка   ·   "+settings.key_name("tool_use")+" — инструмент"
	elif nearest.is_empty():
		zone_label.text=""
		inspected=false
	else:
		zone_label.text=str(nearest["title"])+( "\n"+str(nearest["desc"]) if inspected else "   ["+settings.key_name("inspect")+"]")

	shift_hud.tick(delta)

const route = [13,1,10,8,7,27,16,14,0]
const jobs = ["Отрезать заготовку","Выточить ступицу","Подготовить поверхность","Залить колесо","Выдержать и извлечь отливки","Подать воздух","Запрессовать подшипники","Собрать и проверить партию","Упаковать и отгрузить"]
var step := 0
var order: Label

func job_point()->Dictionary:
	if step==4 and catalog.product().diameter>125:
		if catalog.product().diameter>160:return {"p":[7.46,0.,-8.6],"title":"Большая печь"}
		return {"p":[6.76,0.,-5.4],"title":"Средняя печь"}
	return points[route[step]]
func available() -> bool:
	if step>=route.size():return false
	var a=job_point().p
	var dest=Vector3(a[0],a[1]+1.0,a[2])
	if player.position.distance_to(dest)>2.48:return false
	var ray=PhysicsRayQueryParameters3D.create(camera.global_position,dest,1,[player.get_rid()])
	var hit=get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.collider.position.distance_to(dest)<1.9

func advance():
	if end_screen.visible or busy>0:return
	if career.state.active and career.state.mission<8:
		notify_player("Сначала закончи обучение.");return
	if step==route.size():
		step=0
		production.new_batch()
		saw.state.length_index=catalog.product().length_index
		saw.sync()
		session.emit_event("order","Начат новый заказ")
	elif available():
		if step==0:
			notify_player("Распил выполняется на пульте станка: "+settings.key_name("interact"))
			return
		if step==2:
			notify_player("Подготовь ступицу в камере: "+settings.key_name("interact"))
			return
		if step==3 and not forms.matches_order():
			notify_player("Установи форму Ø%d мм по заказу"%catalog.product().diameter)
			return
		if step>=3:
			notify_player("Выполни этап на пульте участка: "+settings.key_name("interact"))
			return
		check_helmet()
		if step==1:
			if not facility.state.power:notify_player("Нет питания");return
			if career.state.active or metal.state.machines.lathe.loaded or metal.state.machines.lathe.ready:
				notify_player("Работай через пульт токарного станка (T).")
				return
			busy=4.0
		else:complete_step()

func can_change_product() -> bool:
	return (step==0 and not saw.state.loaded and not saw.state.running and not saw.state.ready)
func choose_product(id: String) -> bool:
	if not can_change_product() or not catalog.select_product(id):return false
	saw.state.length_index=catalog.product().length_index;saw.sync()
	session.emit_event("order","Выбрано изделие: "+catalog.product().name)
	return true
func choose_material(id: String) -> bool:
	if not can_change_product() or not catalog.select_material(id):return false
	session.emit_event("order","Материал: "+catalog.material().name)
	return true
func complete_step() -> void:
	if step>=route.size():return
	session.emit_event("order",jobs[step]+" — выполнено")
	step+=1
	if step==route.size():
		session.emit_event("order","Заказ отгружен")
		if is_instance_valid(facility):facility.business.sync_shipments(production.state.shipments)

func show_exhaustion()->void:
	if end_screen.visible:return
	end_screen.get_child(0).text="СМЕНА ПРЕРВАНА\n\nЗдоровье персонажа исчерпано.\n\nR — начать заново · F9 — загрузить запись"
	end_screen.show();session.emit_event("health","Смена прервана: здоровье исчерпано")

func next_shift()->bool:
	if not career.state.active or career.state.mission!=8 or probation.last_pay_day!=session.day() or busy>0 or career.state.kit==1:return false
	if saw.state.running or prep.state.running or production.state.auto_time>0 or production.state.press_time>0 or production.state.coating_time>0 or production.stack_motion>0:return false
	if handling.owns_hands() or logistics.active!="" or logistics.table_motion>0. or not is_equal_approx(logistics.state.platform,logistics.state.platform_goal) or not practice.state.held().is_empty() or forms.state.held!=0:return false
	for o in production.state.ovens:
		if o.running:return false
	for m in metal.state.machines.values():
		if m.running:return false
	for m in facility.business.machines.values():
		if m.running:return false
	var day:=session.day()+1
	while posmod(day,7)>=5:day+=1
	session.minutes=day*1440.+465.;session.last_period=session.period();session.emit_event("calendar","Новая смена")
	facility.state.energy=100.;facility.state.resting=false;facility.state.food=maxf(facility.state.food,65.);facility.state.water=maxf(facility.state.water,65.)
	player.position=Vector3(0,.04,8.2);player.velocity=Vector3.ZERO;update_daylight();return true

func observe_probation()->void:
	if not career.state.active or career.state.mission!=8:return
	var message:=probation.observe(step,production.state.shipments,session.minutes)
	if not message.is_empty():
		session.emit_event("mission",message);notify_player(message)

func show_job():
	if career.state.active and career.state.mission<8:
		order.text="  ПЕРВЫЙ РАБОЧИЙ ДЕНЬ   ·   "+career.state.TASKS[career.state.mission][1];return
	if busy>0:
		order.text="  ТОКАРНЫЙ  /  Вращение   %.1f с    ·    Дождись остановки. Осмотр во время вращения смертельно опасен.  " % busy
		return
	if step==route.size():
		order.text="  01    /    Партия отгружена     ·     %s    Повторить заказ  " % settings.key_name("work")
		return
	var a=job_point().p
	var local=player.to_local(Vector3(a[0],0,a[2]))
	var arrow=["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(local.x,-local.z)*4/PI),8)]
	var hint=(settings.key_name("interact")+"    Пульт распила" if step==0 else (settings.key_name("interact")+"    Пульт подготовки" if step==2 else ("Форма Ø%d мм"%catalog.product().diameter if step==3 and not forms.matches_order() else settings.key_name("interact")+"    "+jobs[step]))) if available() else "%s    %.1f м" % [arrow,local.length()]
	order.text="  %s    /    %02d из 09      %s       ·       %s  " % [catalog.product().name,step+1,job_point().title,hint]

var helmet=true
var penalized=false
var fines=0
var people=[]
var angles=[]
var busy=0.0
var status:Label
var end_screen:ColorRect
var spindle=Node3D.new()

func check_helmet():
	if not helmet and not penalized:
		fines+=100
		penalized=true
		session.emit_event("safety","Штраф за отсутствие каски: 100 ₽")

func update_shift(dt):
	if player.position.y<2 and -player.position.z>5 and player.position.x<9 and not (career.state.active and career.state.mission<3):check_helmet()
	status.text=("КАСКА НАДЕТА" if helmet else "БЕЗ КАСКИ    /    "+settings.key_name("helmet")+"   Надеть")+"     ·     Штрафы за смену   "+str(fines)+" ₽"
	status.modulate=Color.WHITE if helmet else Color("ff969a")
	if busy>0:
		spindle.rotate_x(minf(dt,busy)*TAU*1.5)
		busy=maxf(0,busy-dt)
		if busy==0:complete_step()

func restart():
	priority_until=0;subtitle_until=0;subtitles_label.hide();art.mixer.voice.stop();shift_hud.path.clear();shift_hud.retry=0.
	session.reset()
	practice.reset()
	handling.reset()
	saw.reset()
	catalog.reset()
	forms.reset()
	prep.reset()
	production.reset()
	career.reset()
	metal.reset();probation.reset();facility.reset();logistics.reset();upgrades.reset();campaign.reset()
	slot_armed=false
	if is_instance_valid(subtitles_label):subtitles_label.hide()
	reset_autosave_timer()
	step=0
	busy=0.0
	spindle.rotation=Vector3.ZERO
	fines=0
	helmet=true
	penalized=false
	inspected=false
	player.position=Vector3(0,.04,-1)
	player.velocity=Vector3.ZERO
	yaw=0
	pitch=0
	player.rotation=Vector3.ZERO
	camera.rotation=Vector3.ZERO
	end_screen.get_child(0).text="СМЕНА ПРЕРВАНА\n\nНесчастный случай на производстве.\n\nR — начать заново · F9 — загрузить запись"
	end_screen.hide()
	if is_instance_valid(art):art.motion.sync(0.);art.mute()
	practice.rig.cancel()
	production.sync()

var notice=Label.new()
var until_ms=0
var save_path="user://shift_v1.ww" # direct API compatibility for version 0.5.1 and tests

func notify_player(message: String) -> void:
	notice.text=message
	until_ms=Time.get_ticks_msec()+2700

var priority_until:=0
func speak(message:String,essential:bool=true)->void:
	if is_instance_valid(art):
		if not essential and ((art.mixer.voice.essential_playing and art.mixer.voice.active()) or (Time.get_ticks_msec()<priority_until)):return
		if essential:priority_until=Time.get_ticks_msec()+maxi(3000,message.length()*50)
		art.mixer.voice.speak(message,essential)
	if settings.subtitles:
		subtitles_label.text=message;subtitles_label.show()
		subtitle_until=Time.get_ticks_msec()+maxi(4500,message.length()*55)
	elif essential:notify_player(message)

func apply_display_settings()->void:
	Engine.max_fps=settings.frame_limit
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
		var mode:=DisplayServer.WINDOW_MODE_FULLSCREEN if settings.window_mode==1 else DisplayServer.WINDOW_MODE_WINDOWED
		var changed:bool=DisplayServer.window_get_mode()!=mode
		if changed:DisplayServer.window_set_mode(mode)
		if mode==DisplayServer.WINDOW_MODE_WINDOWED and (changed or last_window_preset!=settings.window_preset):
			var available:=DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size
			var requested:Vector2i=settings.WINDOW_SIZES[settings.window_preset]
			var factor:=minf(1.,minf(float(available.x)/requested.x,float(available.y-45)/requested.y))
			DisplayServer.window_set_size(Vector2i(Vector2(requested)*maxf(.3,factor)))
			last_window_preset=settings.window_preset
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_DISABLED,Viewport.MSAA_4X][settings.quality]
	daylight_sun.shadow_enabled=settings.quality>0
	for lamp in art.task_lights:lamp.shadow_enabled=settings.quality==2
	for probe in art.probes:probe.visible=settings.quality==2
	get_viewport().scaling_3d_scale=[.75,.9,1.][settings.quality]
	subtitles_label.add_theme_font_size_override("font_size",26 if settings.large_subtitles else 19)
	if not settings.subtitles:subtitles_label.hide()
	AudioServer.set_bus_mute(0,settings.volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,settings.volume/100.)))
	art.mixer.apply()

var window_lights:Array[SpotLight3D]=[]
func update_daylight() -> void:
	if not is_instance_valid(daylight_sun):return
	var factor:=session.daylight()
	for lamp in window_lights:lamp.light_energy=1.9*factor if settings.quality>0 else 0.
	daylight_sun.light_energy=lerpf(.025,.80,factor)
	world_env.ambient_light_energy=lerpf(.23,.49,factor)
	world_env.ambient_light_color=Color("9babcb").lerp(Color("e5e8ef"),factor)
	daylight_sun.light_color=Color("f2d3bb").lerp(Color("fff3db"),factor)
	if is_instance_valid(art):art.design.daytime(factor)
	world_env.background_color=Color("19283d").lerp(Color("9da6b1"),factor)
	daylight_sun.rotation_degrees.x=lerpf(-12,-63,sin(clampf((session.minute_of_day()/60.0-6)/12.0,0,1)*PI))
	time_label.text="%s  ·  %s МСК  ·  %s  ·  Слот %d" % [session.date_text(),session.time_text(),session.period(),settings.active_slot+1]
	if campaign.available(self):time_label.text+="  ·  "+campaign.title()

func make_snapshot() -> Array:
	last_snapshot_ms=maxi(last_snapshot_ms+1,int(Time.get_unix_time_from_system()*1000.0))
	return [15,player.position,player.velocity,yaw,pitch,step,busy,helmet,penalized,fines,spindle.rotation,last_snapshot_ms,session.snapshot(),practice.state.snapshot(),handling.snapshot(),saw.state.snapshot(),catalog.snapshot(),forms.state.snapshot(),prep.state.snapshot(),production.state.snapshot(),career.state.snapshot(),metal.state.snapshot(),probation.snapshot(),facility.state.snapshot(),facility.business.snapshot(),facility.management.snapshot(),logistics.state.snapshot(),upgrades.state.snapshot(),campaign.snapshot()]

func save_shift(path: String="", backup: bool=false) -> bool:
	if end_screen.visible or player.position.y < -.1:return false
	return store.write(save_path if path=="" else path,make_snapshot(),backup)

func load_shift(path: String="") -> bool:
	var d:=store.read(save_path if path=="" else path)
	if d.is_empty():return false
	return apply_snapshot(d)

func apply_snapshot(d: Array) -> bool:
	if not store.valid(d):return false
	player.position=d[1]
	player.velocity=d[2]
	yaw=d[3]
	pitch=d[4]
	player.rotation.y=yaw
	camera.rotation.x=pitch
	step=d[5]
	busy=d[6]
	helmet=d[7]
	penalized=d[8]
	fines=d[9]
	spindle.rotation=d[10]
	if d[0]>=2:
		session.restore(d[12])
		last_snapshot_ms=maxi(last_snapshot_ms,d[11])
	else:session.reset()
	if d[0]>=3:practice.restore_state(d[13])
	else:practice.reset()
	if d[0]>=4:handling.restore_state(d[14])
	else:handling.reset()
	if d[0]>=5:saw.restore(d[15])
	else:saw.reset()
	if d[0]>=6:catalog.restore(d[16])
	else:catalog.reset()
	if d[0]>=7:forms.restore(d[17])
	else:forms.reset()
	if d[0]>=8:prep.restore(d[18])
	else:prep.reset()
	if d[0]>=9:production.restore(d[19])
	else:
		production.state.reset();production.state.migrate(step);production.sync()
	if d[0]>=10:career.restore(d[20])
	else:career.reset()
	if d[0]>=11:
		metal.restore(d[21]);probation.restore(d[22])
	else:
		metal.reset();probation.reset()
	if d[0]>=12:facility.restore(d[23],d[24])
	else:
		facility.reset();facility.business.shipment_base=production.state.shipments
	if d[0]>=13:facility.management.restore(d[25])
	else:facility.management.reset()
	if d[0]>=14:logistics.restore(d[26]);upgrades.restore(d[27])
	else:logistics.reset();upgrades.reset()
	if d[0]>=15:campaign.restore(d[28])
	else:campaign.reset()
	facility.sync();logistics.sync();forms.sync();career.sync();production.sync();art.motion.sync(0.);art.mute();practice.rig.cancel()
	inspected=false
	end_screen.get_child(0).text="СМЕНА ПРЕРВАНА\n\nНесчастный случай на производстве.\n\nR — начать заново · F9 — загрузить запись"
	end_screen.hide()
	update_daylight()
	reset_autosave_timer()
	return true

func save_to_slot(slot: int) -> bool:
	if slot<0 or slot>=store.SLOT_COUNT:return false
	if not save_shift(store.path_for(slot),true):return false
	settings.active_slot=slot
	settings.save()
	slot_armed=true
	reset_autosave_timer()
	return true

func load_slot(slot: int, manual: bool=false) -> bool:
	if slot<0 or slot>=store.SLOT_COUNT:return false
	var candidates:=store.candidates(slot)
	for entry in candidates:
		if manual and entry.auto:continue
		if apply_snapshot(entry.data):
			settings.active_slot=slot
			settings.save()
			slot_armed=true
			if entry.backup:session.emit_event("save","Восстановлена резервная запись")
			return true
	return false

func reset_autosave_timer() -> void:
	autosave_deadline=Time.get_ticks_msec()+settings.autosave_minutes*60000

func maybe_autosave(now: int=-1) -> bool:
	if now<0:now=Time.get_ticks_msec()
	if settings.autosave_minutes==0 or not slot_armed or end_screen.visible or menu.visible or now<autosave_deadline:return false
	if not save_shift(store.path_for(settings.active_slot,true),true):return false
	reset_autosave_timer()
	notify_player("Автосохранение")
	return true
