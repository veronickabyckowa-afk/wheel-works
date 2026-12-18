extends Node3D
var player: CharacterBody3D
var camera: Camera3D
var yaw := 0.0
var pitch := 0.0
var zone_label: Label
var points: Array = []
var inspected := false

func _ready() -> void:
	var model = load("res://assets/workshop.glb") as PackedScene
	if model == null:
		push_error("Workshop geometry missing")
		return
	add_child(model.instantiate())
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://layout.json"))
	if not raw is Dictionary:
		push_error("Layout data missing")
		return
	points = raw["points"]
	for c in raw["colliders"]:
		collider(Vector3(c["p"][0],c["p"][1],c["p"][2]),Vector3(c["s"][0],c["s"][1],c["s"][2]),float(c["rx"]))
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9da6b1")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d5dce1")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,-66,0)
	sun.light_color = Color("e4e9ef")
	sun.light_energy = 0.75
	add_child(sun)
	for x in [-5.5,0.,5.5,17.,23.]:
		var end_z := 35 if x<10 else 27
		for y in range(3,end_z,6):
			var lamp := OmniLight3D.new()
			lamp.position=Vector3(x,6.35 if x<10 else 5.1,-y)
			lamp.omni_range=10.
			lamp.omni_attenuation=0.8
			lamp.light_energy=2.3
			lamp.light_color=Color("f2f4f7")
			add_child(lamp)
	for x in [-5.5,0.,5.5]:
		var lamp := OmniLight3D.new()
		lamp.position=Vector3(x,6.40,-33.0)
		lamp.omni_range=7.
		lamp.light_energy=1.6
		add_child(lamp)
	player=CharacterBody3D.new()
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
	title.text="WHEEL WORKS     /     Прототип планировки 0.4"
	title.position=Vector2(26,22)
	title.add_theme_font_size_override("font_size",20)
	title.add_theme_color_override("font_shadow_color",Color.BLACK)
	title.add_theme_constant_override("shadow_outline_size",3)
	hud.add_child(title)
	var help := Label.new()
	help.text="WASD — движение  ·  мышь — обзор  ·  E — осмотр  ·  Esc — курсор"
	help.position=Vector2(26,52)
	help.add_theme_font_size_override("font_size",16)
	help.add_theme_color_override("font_shadow_color",Color.BLACK)
	help.add_theme_constant_override("shadow_outline_size",3)
	hud.add_child(help)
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
	panel.bg_color=Color("202638")
	panel.border_color=Color("b83e58")
	panel.border_width_left=7
	panel.content_margin_top=12
	panel.content_margin_bottom=12
	order.add_theme_stylebox_override("normal",panel)
	hud.add_child(order)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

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

func _unhandled_input(event:InputEvent) -> void:
	if not is_instance_valid(player): return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*.0024
		pitch=clamp(pitch-event.relative.y*.0024,-1.35,1.35)
		player.rotation.y=yaw
		camera.rotation.x=pitch
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_ESCAPE:
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		if event.physical_keycode==KEY_E: inspected=not inspected
		if event.physical_keycode==KEY_F: advance()
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _physics_process(delta:float) -> void:
	if not is_instance_valid(player):return
	var v:=Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):v.y-=1
	if Input.is_physical_key_pressed(KEY_S):v.y+=1
	if Input.is_physical_key_pressed(KEY_A):v.x-=1
	if Input.is_physical_key_pressed(KEY_D):v.x+=1
	var d:=player.transform.basis*Vector3(v.normalized().x,0,v.normalized().y)
	var speed:=4.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.5
	player.velocity.x=d.x*speed
	player.velocity.z=d.z*speed
	player.velocity.y-=9.8*delta
	if player.is_on_floor():player.velocity.y=0
	player.move_and_slide()
	show_job()
	if player.position.y < -3 or player.position.z>2:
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
	if nearest.is_empty():
		zone_label.text=""
		inspected=false
	else:
		zone_label.text=str(nearest["title"])+( "\n"+str(nearest["desc"]) if inspected else "   [E]")

const route = [13,1,10,8,7,27,16,14,0]
const jobs = ["Отрезать заготовку","Выточить ступицу","Подготовить поверхность","Залить колесо","Выдержать форму","Подать воздух","Запрессовать подшипники","Собрать колесо","Передать на отгрузку"]
var step := 0
var order: Label

func available() -> bool:
	if step>=route.size():return false
	var a=points[route[step]].p
	var dest=Vector3(a[0],a[1]+1.0,a[2])
	if player.position.distance_to(dest)>2.48:return false
	var ray=PhysicsRayQueryParameters3D.create(camera.global_position,dest,1,[player.get_rid()])
	var hit=get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.collider.position.distance_to(dest)<1.9

func advance():
	if step==route.size():step=0
	elif available():step+=1

func show_job():
	if step==route.size():
		order.text="  01    /    Колесо отгружено     ·     F    Повторить заказ  "
		return
	var a=points[route[step]].p
	var local=player.to_local(Vector3(a[0],0,a[2]))
	var arrow=["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(local.x,-local.z)*4/PI),8)]
	var hint="F    "+jobs[step] if available() else "%s    %.1f м" % [arrow,local.length()]
	order.text="  КОЛЕСО    /    %02d из 09      %s       ·       %s  " % [step+1,points[route[step]].title,hint]
