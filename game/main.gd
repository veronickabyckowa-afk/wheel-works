extends Node3D

var player: CharacterBody3D
var camera: Camera3D
var yaw := 0.45
var pitch := 0.0
var zone_label: Label
var velocity_y := 0.0
var points: Array = [
	[Vector3(-4.25, 0, -0.4), "Токарный участок · 16К20", "Станина, шпиндель, патрон и суппорт."],
	[Vector3(-0.03, 0, -1.85), "Сборочный участок", "Колёса, втулки, крепёж и кронштейны."],
	[Vector3(4.5, 0, -2.5), "Заливочный участок", "Печь, смеситель и формы. Концептуальные модели."],
	[Vector3(-4.65, 0, -5.0), "Склад", "Стеллажи, коробки и комплектующие."],
	[Vector3(-4.9, 0, -3.18), "Сверлильный участок", "Вертикальный сверлильный станок."],
	[Vector3(-2.8, 0, -7.1), "Сварочный участок", "Рабочий стол и защитные экраны."],
	[Vector3(-4.4, 0, -8.45), "Компрессорная зона", "Ресивер, компрессор и распределение воздуха."]
]
var inspected := false

func _ready() -> void:
	var model = load("res://assets/workshop.glb") as PackedScene
	if model == null:
		push_error("Workshop geometry missing")
		return
	add_child(model.instantiate())
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9da6b1")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d5dce1")
	env.ambient_light_energy = 0.40
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -66, 0)
	sun.light_color = Color("e4e9ef")
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	add_child(sun)
	for x in [-4.6, 0., 4.6]:
		for z in [4.6, -0.2, -5.0]:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x, 4.37, z)
			lamp.omni_range = 9.0
			lamp.omni_attenuation = 0.8
			lamp.light_energy = 2.45
			lamp.light_color = Color("f2f4f7")
			lamp.shadow_enabled = false
			add_child(lamp)
	# Collision geometry matches the principal walls and machine footprints.
	collider(Vector3(0,-0.15,-1), Vector3(14,0.3,18))
	collider(Vector3(-7,2.7,-1),Vector3(.3,5.4,18))
	collider(Vector3(7,2.7,-1),Vector3(.3,5.4,18))
	collider(Vector3(0,2.7,-9.95),Vector3(14,5.4,.3))
	collider(Vector3(0,2.7,8),Vector3(14,5.4,.25))
	collider(Vector3(-4.25,1,-.4),Vector3(4.1,2.0,1.1))
	collider(Vector3(-.03,.75,-1.85),Vector3(2.65,1.5,1.0))
	collider(Vector3(4.45,1.05,-1.65),Vector3(1.35,2.1,1.0))
	collider(Vector3(4.5,1.15,-3.43),Vector3(1.2,2.3,.92))
	for p in [[-4.65,-5.,2.7],[-4.65,-6.25,2.7],[5.35,-5.4,2.1],[0.,-7.9,2.8]]:
		collider(Vector3(p[0],1.45,p[1]),Vector3(p[2],2.9,.85))
	collider(Vector3(-4.9,1.1,-3.18),Vector3(.7,2.2,.7))
	collider(Vector3(-2.6,.5,1.85),Vector3(.8,1,.6))
	collider(Vector3(-2.8,1.3,-7.1),Vector3(2.3,2.6,.92))
	collider(Vector3(-4.4,.65,-8.45),Vector3(1.55,1.3,.83))
	player = CharacterBody3D.new()
	player.position = Vector3(3.7,.0,5.65)
	player.floor_snap_length = .25
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = .29
	cap.height = 1.65
	shape.shape = cap
	shape.position.y = .825
	player.add_child(shape)
	camera = Camera3D.new()
	camera.position.y = 1.65
	camera.fov = 75
	camera.current = true
	camera.near = .04
	player.add_child(camera)
	add_child(player)
	player.rotation.y = yaw
	var hud := CanvasLayer.new()
	add_child(hud)
	var title := Label.new()
	title.text = "WHEEL WORKS     /     Визуальный прототип"
	title.position = Vector2(26,22)
	title.add_theme_font_size_override("font_size",20)
	title.add_theme_color_override("font_shadow_color",Color.BLACK)
	title.add_theme_constant_override("shadow_outline_size",3)
	hud.add_child(title)
	var help := Label.new()
	help.text = "WASD — движение  ·  мышь — обзор  ·  E — осмотр  ·  Esc — курсор"
	help.position = Vector2(26,52)
	help.add_theme_font_size_override("font_size",16)
	help.add_theme_color_override("font_shadow_color",Color.BLACK)
	help.add_theme_constant_override("shadow_outline_size",3)
	hud.add_child(help)
	zone_label = Label.new()
	zone_label.position = Vector2(26,103)
	zone_label.add_theme_font_size_override("font_size",19)
	zone_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	zone_label.add_theme_constant_override("shadow_outline_size",4)
	hud.add_child(zone_label)
	var dot := Label.new()
	dot.text = "·"
	dot.add_theme_font_size_override("font_size",30)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	hud.add_child(dot)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func collider(p:Vector3,s:Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = p
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = s
	node.shape = shape
	body.add_child(node)
	add_child(body)

func _unhandled_input(event:InputEvent) -> void:
	if not is_instance_valid(player): return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * .0024
		pitch = clamp(pitch - event.relative.y * .0024,-1.35,1.35)
		player.rotation.y = yaw
		camera.rotation.x = pitch
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		if event.physical_keycode == KEY_E: inspected = not inspected
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta:float) -> void:
	if not is_instance_valid(player):return
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W): v.y -= 1
	if Input.is_physical_key_pressed(KEY_S): v.y += 1
	if Input.is_physical_key_pressed(KEY_A): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D): v.x += 1
	var d := player.transform.basis * Vector3(v.normalized().x,0,v.normalized().y)
	var speed := 4.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.5
	player.velocity.x = d.x * speed
	player.velocity.z = d.z * speed
	player.velocity.y -= 9.8 * delta
	if player.is_on_floor(): player.velocity.y = 0
	player.move_and_slide()
	var nearest: Array = []
	var dist := 2.7
	for p in points:
		var dd:float = player.position.distance_to(p[0])
		if dd < dist:
			dist = dd
			nearest = p
	if nearest.is_empty():
		zone_label.text = ""
		inspected = false
	else:
		zone_label.text = nearest[1] + ("\n" + nearest[2] if inspected else "   [E]")
