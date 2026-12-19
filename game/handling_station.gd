extends Node3D
const State=preload("res://handling_state.gd")
const Model=preload("res://practice_model.gd")
const START:=Vector3(15.15,0,-25.58)
const SOURCE:=Vector3(18.25,.48,-26.55)
const RECEIVE:=Vector3(23.,.48,-26.55)
const CART_OFFSET:=Vector3(0,0,1.08)
var game: Node
var state:=State.new()
var model:=Model.new()
var station: Node3D
var bodies: Dictionary={}
var targets: Dictionary={}
var homes: Dictionary={}
var item_areas: Dictionary={}
var socket: Node3D
var nuts: Array[Node3D]=[]
var gauge: Label3D
var cart: CharacterBody3D
var cart_shape: CollisionShape3D
var cart_wheels: Array[Node3D]=[]
var cart_label: Label3D
var carrying_cart:=false
var paused:=false
var pause_vel: Dictionary={}
var held_anchor: Node3D
var hint: Label
var belt: Label
var focus:=""
var impact_active:=false
var use_cooldown:=0.0
var stroke:=0.0
var tool_contact:=Vector3.ZERO
var impact_angle:=0.0
var previous_complete:=false
var wheel_angle:=0.0
var rig: Node3D

func setup(owner: Node,hud: CanvasLayer) -> void:
	game=owner
	add_child(model);model.setup()
	model.material("cardboard","ae865b",0.,.94)
	model.material("tape","d2bc9e",0.,.8)
	model.material("paper","e7e2d9",0.,.9)
	station=model.node(self,START);station.rotation.y=PI/2
	build_bench()
	build_transfer_stands()
	build_cart()
	build_items()
	held_anchor=model.node(game.camera,Vector3(.28,-.35,-.65))
	rig=game.practice.rig
	hint=Label.new();hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;hint.add_theme_font_size_override("font_size",17);hint.add_theme_color_override("font_color",Color("f1eee8"))
	var frame:=StyleBoxFlat.new();frame.bg_color=Color("1c2433e8");frame.set_corner_radius_all(4);frame.content_margin_left=15;frame.content_margin_right=15;frame.content_margin_top=8;frame.content_margin_bottom=8;hint.add_theme_stylebox_override("normal",frame)
	hud.add_child(hint);hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);hint.offset_left=-470;hint.offset_right=470;hint.offset_top=-184;hint.offset_bottom=-112;hint.mouse_filter=Control.MOUSE_FILTER_IGNORE;hint.hide()
	belt=Label.new();belt.add_theme_font_size_override("font_size",15);belt.add_theme_color_override("font_color",Color("f1eee8"));belt.add_theme_stylebox_override("normal",frame);belt.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;hud.add_child(belt);belt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);belt.offset_left=-390;belt.offset_right=-24;belt.offset_top=-68;belt.offset_bottom=-20;belt.mouse_filter=Control.MOUSE_FILTER_IGNORE;belt.hide()
	sync(true)

func mark(id: String,parent: Node3D,p: Vector3,size: Vector3) -> Area3D:
	var ar:=model.target(parent,"haul:"+id,p,size);targets[id]=ar;return ar
func base(id: String,parent: Node3D,p: Vector3) -> Node3D:
	var n:=model.node(parent,p);homes[id]=n;return n
func build_bench() -> void:
	model.box(station,Vector3(0,.935,0),Vector3(1.68,.065,.66),"wood")
	model.body(station,Vector3(0,.935,0),Vector3(1.68,.065,.66))
	model.box(station,Vector3(0,.878,.31),Vector3(1.68,.055,.025),"dark")
	for x in [-.79,.79]:
		for z in [-.275,.275]:
			model.box(station,Vector3(x,.445,z),Vector3(.055,.89,.055),"dark");model.body(station,Vector3(x,.445,z),Vector3(.06,.89,.06));model.box(station,Vector3(x,.03,z),Vector3(.085,.025,.085),"rubber")
		model.box(station,Vector3(x,1.36,-.30),Vector3(.045,.86,.04),"dark")
	model.box(station,Vector3(0,.22,-.27),Vector3(1.56,.04,.045),"dark")
	model.box(station,Vector3(0,1.42,-.295),Vector3(1.64,.72,.05),"paint")
	model.body(station,Vector3(0,1.42,-.295),Vector3(1.64,.72,.05))
	for x in [-.78,.78]:
		for y in [1.12,1.73]:model.fastener(station,Vector3(x,y,-.265))
	model.box(station,Vector3(.30,1.65,-.264),Vector3(.84,.15,.015),"dark")
	model.text_plate(station,Vector3(.30,1.677,-.253),"СБОРКА / УПАКОВКА",32,.0013)
	model.text_plate(station,Vector3(.30,1.62,-.253),"Учебный крепёж",24,.0013)
	model.box(station,Vector3(-.43,1.35,-.19),Vector3(.49,.024,.20),"dark")
	base("impact",station,Vector3(-.50,1.49,-.19))
	base("wrench",station,Vector3(-.18,1.16,-.19))
	mark("home_impact",station,Vector3(-.50,1.49,-.19),Vector3(.31,.28,.10))
	mark("home_wrench",station,Vector3(-.18,1.16,-.19),Vector3(.31,.09,.10))
	# Compact assembly fixture with four separately rotating and axially advancing fasteners.
	model.box(station,Vector3(.38,1.005,-.025),Vector3(.60,.065,.44),"dark")
	model.box(station,Vector3(.38,1.045,-.025),Vector3(.49,.025,.35),"steel")
	model.ring(station,Vector3(.38,1.067,-.025),.067,.035,.02,"dark")
	for i in 4:
		var x:=.38+(-.17 if i%2==0 else .17);var z:=-.025+(-.12 if i<2 else .12)
		var p:=Vector3(x,1.08,z)
		model.cylinder(station,p+Vector3(0,.015,0),.009,.063,"dark",Vector3.ZERO,16)
		var nut:=model.node(station,p+Vector3(0,.065,0));nuts.append(nut)
		model.cylinder(nut,Vector3.ZERO,.024,.022,"steel",Vector3.ZERO,6)
		model.ring(nut,Vector3(0,.013,0),.021,.009,.005,"dark")
		mark("bolt%d" % i,station,p+Vector3(0,.06,0),Vector3(.10,.12,.10))
	gauge=model.text_plate(station,Vector3(.35,1.43,-.255),"0 / 4",35,.0016,true)
	model.text_plate(station,Vector3(.35,1.36,-.255),"Крепёж",22,.0014,true)
	# Two packaging pads near the station, one deliberately wider than the trolley deck.
	for pair in [["light",Vector3(16.40,0,-24.60)],["bulky",Vector3(16.45,0,-26.78)]]:
		var id: String=pair[0];var center: Vector3=pair[1];var s: Vector3=State.SIZE[id]
		model.box(self,center+Vector3(0,.035,0),Vector3(s.x+.12,.07,s.z+.14),"wood")
		model.body(self,center+Vector3(0,.035,0),Vector3(s.x+.12,.07,s.z+.14))
		base(id,self,center+Vector3(0,.07+s.y*.5,0));mark("home_"+id,self,center+Vector3(0,.08,0),Vector3(s.x+.09,.04,s.z+.09))
func build_transfer_stands() -> void:
	for pair in [["dense",SOURCE,"ПОДАЧА"],["receiver",RECEIVE,"ПРИЁМ"]]:
		var p: Vector3=pair[1];var n:=model.node(self,p-Vector3.UP*.48)
		model.box(n,Vector3(0,.45,0),Vector3(.66,.06,.65),"wood");model.body(n,Vector3(0,.45,0),Vector3(.66,.06,.65))
		for x in [-.28,.28]:
			for z in [-.28,.28]:model.box(n,Vector3(x,.21,z),Vector3(.045,.42,.045),"dark")
		model.body(n,Vector3(0,.20,0),Vector3(.61,.40,.61))
		model.box(n,Vector3(0,.36,.33),Vector3(.58,.095,.016),"blue")
		model.text_plate(n,Vector3(0,.36,.342),pair[2],28,.0015)
		base(pair[0],self,p+Vector3(0,State.SIZE.dense.y*.5,0))
		mark("home_"+pair[0],self,p+Vector3(0,.015,0),Vector3(.62,.045,.61))
func build_cart() -> void:
	cart=CharacterBody3D.new();cart.name="PlatformTrolley";cart.collision_layer=8;cart.collision_mask=1|4;add_child(cart);cart.position=State.HOME_CART
	cart_shape=CollisionShape3D.new();cart.add_child(cart_shape)
	var sh:=BoxShape3D.new();sh.size=Vector3(.68,.35,.98);cart_shape.shape=sh;cart_shape.position=Vector3(0,.25,0)
	model.box(cart,Vector3(0,.445,0),Vector3(.69,.07,1.01),"blue")
	model.box(cart,Vector3(0,.485,0),Vector3(.64,.014,.94),"rubber")
	for x in [-.31,.31]:
		for z in [-.43,.43]:
			var pivot:=model.node(cart,Vector3(x,.14,z));cart_wheels.append(pivot)
			model.cylinder(pivot,Vector3.ZERO,.115,.062,"rubber",Vector3(0,0,PI/2))
			model.cylinder(pivot,Vector3(x/absf(x)*.032,0,0),.061,.014,"steel",Vector3(0,0,PI/2),24)
			model.box(cart,Vector3(x,.29,z),Vector3(.073,.14,.08),"dark")
			model.cylinder(pivot,Vector3(x/absf(x)*.043,0,0),.019,.008,"dark",Vector3(0,0,PI/2),6)
		model.cylinder(cart,Vector3(x,.80,.43),.022,.70,"steel")
	model.cylinder(cart,Vector3(0,1.14,.43),.025,.65,"steel",Vector3(0,0,PI/2))
	model.cylinder(cart,Vector3(0,1.14,.43),.032,.47,"rubber",Vector3(0,0,PI/2))
	for x in [-.32,.32]:model.box(cart,Vector3(x,.48,0),Vector3(.026,.04,.99),"blue")
	model.box(cart,Vector3(0,.67,.43),Vector3(.36,.14,.025),"dark")
	cart_label=model.text_plate(cart,Vector3(0,.67,.449),"0 / 32 кг",26,.0014)
	mark("cart_handle",cart,Vector3(0,1.14,.46),Vector3(.66,.12,.10))
	mark("cart_deck",cart,Vector3(0,.51,0),Vector3(.59,.045,.90))
	base("cart",cart,Vector3(0,.50,0))
func build_items() -> void:
	for id in State.NAMES:
		var b:=RigidBody3D.new();b.name=id;b.mass=State.MASS[id];b.freeze=true;b.gravity_scale=1.;b.continuous_cd=true;b.contact_monitor=true;b.max_contacts_reported=4;b.collision_layer=4;b.collision_mask=1|4|8;add_child(b);b.set_meta("target","haul:item:"+id);bodies[id]=b
		var sh:=BoxShape3D.new();sh.size=State.SIZE[id];var col:=CollisionShape3D.new();col.shape=sh;b.add_child(col)
		var mat:=PhysicsMaterial.new();mat.friction=.72;mat.bounce=.12 if id in State.TOOLS else .05;b.physics_material_override=mat
		item_areas[id]=model.target(b,"haul:item:"+id,Vector3.ZERO,State.SIZE[id]+Vector3(.025,.025,.025))
		if id=="impact":build_impact(b)
		elif id=="wrench":build_wrench(b)
		else:build_box(b,id)
func build_impact(b: Node3D) -> void:
	# Pneumatic-looking simulated tool; power/torque is gameplay only.
	model.box(b,Vector3(-.035,.065,0),Vector3(.18,.084,.078),"blue")
	model.cylinder(b,Vector3(.087,.065,0),.042,.085,"dark",Vector3(0,0,PI/2))
	model.cylinder(b,Vector3(-.12,.065,0),.034,.035,"steel",Vector3(0,0,PI/2))
	model.box(b,Vector3(-.06,-.035,0),Vector3(.055,.135,.066),"rubber",Vector3(0,0,-.17))
	model.box(b,Vector3(-.05,-.10,0),Vector3(.086,.045,.08),"dark")
	model.box(b,Vector3(-.022,.004,.046),Vector3(.023,.031,.012),"red")
	for i in 5:model.box(b,Vector3(-.10+i*.019,.071,.04),Vector3(.006,.043,.004),"dark")
	socket=model.node(b,Vector3(.133,.065,0));model.cylinder(socket,Vector3.ZERO,.023,.052,"steel",Vector3(0,0,PI/2),6);model.ring(socket,Vector3(.028,0,0),.021,.013,.012,"dark",Vector3(0,0,PI/2))
func build_wrench(b: Node3D) -> void:
	model.box(b,Vector3(0,0,0),Vector3(.225,.014,.027),"steel")
	model.ring(b,Vector3(-.12,0,0),.029,.017,.016,"steel")
	# Open jaw constructed as two angled tips and a curved shoulder (simplified).
	for side in [-1,1]:model.box(b,Vector3(.119,0,side*.022),Vector3(.045,.016,.018),"steel",Vector3(0,side*-.24,0))
	model.box(b,Vector3(.104,0,0),Vector3(.034,.016,.046),"steel")
func build_box(b: Node3D,id: String) -> void:
	var s: Vector3=State.SIZE[id]
	model.box(b,Vector3.ZERO,s, "wood" if id=="dense" else "cardboard")
	if id=="dense":
		for x in [-1,1]:
			for z in [-1,1]:model.box(b,Vector3(x*(s.x*.5-.026),0,z*(s.z*.5-.025)),Vector3(.048,s.y+.004,.047),"dark")
		for j in [-1,1]:model.box(b,Vector3(0,j*(s.y*.5-.025),s.z*.5+.002),Vector3(s.x,.035,.008),"dark")
	else:
		model.box(b,Vector3(0,s.y*.5+.001,0),Vector3(.047,.003,s.z),"tape")
		model.box(b,Vector3(0,0,s.z*.5+.002),Vector3(.047,s.y,.003),"tape")
		model.box(b,Vector3(0,s.y*.5+.003,0),Vector3(s.x,.001,.004),"dark")
		for x in [-1,1]:model.box(b,Vector3(x*(s.x*.5+.002),s.y*.18,0),Vector3(.003,.035,.10),"dark")
	model.box(b,Vector3(-s.x*.19,s.y*.13,s.z*.5+.005),Vector3(.13,.085,.005),"paper")
	model.text_plate(b,Vector3(-s.x*.19,s.y*.13+.016,s.z*.5+.009),"%.0f кг"%State.MASS[id],24,.0014,true)
	for i in 11:model.box(b,Vector3(-s.x*.19-.047+i*.008,s.y*.13-.019,s.z*.5+.01),Vector3(.002+(i%3)*.0008,.022,.001),"dark")

func owns_hands() -> bool:return carrying_cart or not state.held().is_empty()
func free_hands() -> bool:return not owns_hands() and game.practice.state.held().is_empty()
func ray() -> String:
	var from: Vector3=game.camera.global_position;var to: Vector3=from-game.camera.global_transform.basis.z*2.35
	var query:=PhysicsRayQueryParameters3D.create(from,to,7,[game.player.get_rid()]);query.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not hit.collider.has_meta("target"):return ""
	var id:=str(hit.collider.get_meta("target"));return id.trim_prefix("haul:") if id.begins_with("haul:") else ""
func set_body_place(id: String,t: Transform3D) -> void:
	var b: RigidBody3D=bodies[id]
	b.freeze=true;b.sleeping=true;b.linear_velocity=Vector3.ZERO;b.angular_velocity=Vector3.ZERO;b.global_transform=t
func sync(immediate: bool=false) -> void:
	var held:=state.held();var box_held:=not held.is_empty() and held not in State.TOOLS;var dual:=State.heavy(held)
	held_anchor.position=Vector3(0,-.39,-.78) if box_held else Vector3(.27,-.32,-.61)
	held_anchor.rotation=Vector3(-.12,0,sin(stroke*PI)*.18*( -1 if state.reverse else 1))
	if held in State.TOOLS and stroke>0.:
		var target:=tool_contact
		if target.length()>1.05:target=target.normalized()*1.05
		held_anchor.position=held_anchor.position.lerp(target+Vector3(-.10,-.04,.05),sin(stroke*PI)*.82)
	if held=="wrench":held_anchor.rotation.z+=sin(stroke*PI)*.30
	for id in bodies:
		var b: RigidBody3D=bodies[id];var loc: String=state.locations[id];var held_or_belt: bool=loc in ["held","belt1","belt2"]
		b.visible=not loc.begins_with("belt")
		b.collision_layer=0 if held_or_belt or loc=="cart" else 4
		b.collision_mask=0 if held_or_belt or loc=="cart" else 1|4|8
		item_areas[id].collision_layer=0 if held_or_belt else 2
		if loc=="world":continue
		if loc=="held":set_body_place(id,held_anchor.global_transform)
		elif loc=="cart":
			var d: Vector3=State.SIZE[id];var t: Transform3D=homes.cart.global_transform;t.origin+=Vector3.UP*d.y*.5;set_body_place(id,t)
		elif loc=="receiver":set_body_place(id,homes.receiver.global_transform)
		elif loc.begins_with("belt"):set_body_place(id,game.player.global_transform)
		else:set_body_place(id,homes[id].global_transform)
	for id in State.NAMES:
		if targets.has("home_"+id):targets["home_"+id].collision_layer=2 if state.locations[id]!="home_"+id else 0
	var load_id:=state.load_id();targets.cart_deck.collision_layer=2 if load_id.is_empty() else 0
	cart_label.text="%.0f / %.0f кг"%[0. if load_id.is_empty() else State.MASS[load_id],State.CART_LIMIT]
	var height: float=.43 if load_id.is_empty() else .50+State.SIZE[load_id].y
	var size: Vector3=cart_shape.shape.size;size.y=height;cart_shape.shape.size=size;cart_shape.position.y=height*.5+.07
	for i in nuts.size():
		var value: float=state.fasteners[i];nuts[i].rotation.y=value*TAU*1.6;nuts[i].position.y=1.145-.048*minf(1.,value)
		var mesh: MeshInstance3D=nuts[i].get_child(0);mesh.material_override=model.colors.red if value>1.08 else model.colors.steel
	var count:=0
	for value in state.fasteners:
		if value>=.95 and value<=1.08:count+=1
	gauge.text="%d / 4" % count
	socket.rotation.x=impact_angle
	if owns_hands():
		if carrying_cart:rig.set_carry("cart",Vector3(0,-.24,-.58),immediate)
		else:rig.set_carry("two" if dual else "one",held_anchor.position,immediate)
	elif game.practice.state.held().is_empty():rig.set_carry("idle",Vector3.ZERO,immediate)
	update_hints()
func notify(text: String,kind: String="") -> void:
	game.notify_player(text)
	if not kind.is_empty():game.session.emit_event(kind,text)
func input_action(action: String) -> bool:
	if action in ["belt_stow","belt_1","belt_2","drop_item","tool_use","tool_reverse"]:
		if not game.practice.state.held().is_empty() or carrying_cart:return true
		match action:
			"belt_stow":
				if state.stow():notify("Инструмент на поясе")
				else:notify("На пояс помещаются только инструменты")
			"belt_1","belt_2":state.select(1 if action=="belt_1" else 2)
			"drop_item":drop_held()
			"tool_reverse":state.reverse=not state.reverse;notify("Реверс: "+("открутить" if state.reverse else "затянуть"))
			"tool_use":
				if state.held()=="wrench":manual_use(ray())
		sync(true);return true
	if game.practice.inspecting:return false
	if action=="interact" and carrying_cart:detach_cart();return true
	if action not in ["interact","place"]:return false
	var id:=ray()
	if id.is_empty():return false
	if not game.practice.state.held().is_empty():notify("Сначала освободи руки");return true
	operate(id,action);return true
func operate(id: String,action: String="interact") -> bool:
	if not game.practice.state.held().is_empty() or carrying_cart:return false
	var ok:=false;var target: Vector3=game.camera.global_position;var gesture: String="lift";var heavy:=false
	if id.begins_with("item:") and action=="interact":
		var item:=id.trim_prefix("item:")
		if not bodies.has(item):return false
		target=bodies[item].global_position;heavy=State.heavy(item)
		if item=="dense" and state.locations.dense=="home_dense":
			if near_transfer(SOURCE) and state.transfer_dense():ok=true;notify("Тяжёлый ящик перемещён на тележку","transport")
			else:notify("Вручную не поднять. Подкати пустую тележку к площадке подачи")
		else:
			ok=state.take(item)
			if ok:notify("Взято: "+State.NAMES[item])
			else:notify("Руки заняты или груз слишком тяжёлый")
	elif id=="cart_handle" and action=="interact":return attach_cart()
	elif id=="cart_deck" and action=="place":
		var item:=state.held();heavy=State.heavy(item);target=homes.cart.global_position;gesture="place"
		ok=state.load_held();notify("Груз установлен на тележку" if ok else "Груз не подходит по массе, габаритам или место занято")
	elif id=="home_receiver" and action in ["interact","place"]:
		target=homes.receiver.global_position;heavy=true;gesture="place"
		ok=near_transfer(RECEIVE) and state.unload_dense();notify("Ящик передан на площадку приёма" if ok else "Подкати тележку с ящиком к площадке приёма", "transport" if ok else "")
	elif id.begins_with("home_") and action=="place":
		var item:=state.held();heavy=State.heavy(item);gesture="place"
		if not item.is_empty() and id=="home_"+item:
			target=homes[item].global_position;ok=state.return_held()
		notify("Предмет возвращён" if ok else "Не то место для предмета")
	if ok:rig.gesture(gesture,target,heavy)
	sync(true);return ok
func near_transfer(p: Vector3) -> bool:
	var d:=cart.global_position-p;d.y=0
	return d.length()<=1.35 and d.length()>=.55 and absf(cart.global_position.y)<.2
func is_clear(sh: Shape3D,t: Transform3D,exclude: Array[RID]) -> bool:
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=sh;q.transform=t;q.collision_mask=1|4|8;q.exclude=exclude;q.collide_with_areas=false;q.margin=.008
	return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func drop_held() -> bool:
	var id:=state.held()
	if id.is_empty():return false
	var b: RigidBody3D=bodies[id];var t: Transform3D=held_anchor.global_transform;var sh: Shape3D=b.get_child(0).shape
	if not is_clear(sh,t,[b.get_rid(),game.player.get_rid()]):notify("Недостаточно места для отпускания груза");return false
	var velocity: Vector3=game.player.velocity.limit_length(2.5)
	state.drop(t,velocity);b.global_transform=t;b.collision_layer=4;b.collision_mask=1|4|8;b.freeze=false;b.sleeping=false;b.linear_velocity=velocity;b.angular_velocity=Vector3(.2,.35,.12);state.world[id].angular=b.angular_velocity;notify("Предмет отпущен")
	rig_release(id)
	return true
func rig_release(id: String) -> void:
	rig.gesture("place",held_anchor.global_position,State.heavy(id));sync(true)
func manual_use(id: String) -> bool:
	if state.held()!="wrench" or use_cooldown>0 or not id.begins_with("bolt"):return false
	var i:=int(id.trim_prefix("bolt"))
	if i<0 or i>=4:return false
	var ok:=state.fasten(i,.14)
	if ok:use_cooldown=.24;stroke=1.;tool_contact=game.camera.to_local(targets[id].global_position);rig.gesture("manual",targets[id].global_position);report_fastener(i)
	sync(true);return ok
func impact_use(id: String,dt: float) -> bool:
	if state.held()!="impact" or not id.begins_with("bolt"):return false
	var i:=int(id.trim_prefix("bolt"))
	if i<0 or i>=4:return false
	var ok:=state.fasten(i,dt*(1.55 if is_instance_valid(game.upgrades) and "tool" in game.upgrades.state.installed else 1.1))
	if ok:
		impact_angle+=dt*TAU*10.*(-1 if state.reverse else 1);stroke=.7;tool_contact=game.camera.to_local(targets[id].global_position)
		if not impact_active or not rig.active():rig.gesture("impact",targets[id].global_position)
		report_fastener(i)
	return ok
func report_fastener(i: int) -> void:
	if state.fasteners[i]>1.08:notify("Крепёж перетянут — используй реверс")
	var complete:=state.complete()
	if complete and not previous_complete:notify("Учебная сборка: четыре крепления затянуты","assembly")
	previous_complete=complete
func attach_cart() -> bool:
	if not free_hands():notify("Освободи руки");return false
	var dest: Vector3=cart.to_global(CART_OFFSET)
	if game.player.global_position.distance_to(dest)>.84:notify("Подойди к ручке сзади");return false
	var player_shape: Shape3D=game.player.get_child(0).shape
	var player_basis:=Basis(Vector3.UP,cart.rotation.y)
	if not is_clear(player_shape,Transform3D(player_basis,dest+Vector3.UP*.825),[cart.get_rid(),game.player.get_rid()]):notify("За ручкой нет места");return false
	carrying_cart=true;game.player.add_collision_exception_with(cart);cart.add_collision_exception_with(game.player)
	game.player.global_position=dest;game.player.velocity=Vector3.ZERO;game.yaw=cart.rotation.y;game.player.rotation.y=game.yaw
	game.pitch=-.10;game.camera.rotation.x=game.pitch
	rig.gesture("cart",targets.cart_handle.global_position,true);notify("Тележка: W/S — ход, A/D — поворот; T — отпустить");sync(true);return true
func detach_cart() -> void:
	if carrying_cart:
		carrying_cart=false;game.player.remove_collision_exception_with(cart);cart.remove_collision_exception_with(game.player);rig.set_carry("idle",Vector3.ZERO,true);notify("Тележка припаркована")
func drive(dt: float,input: Vector2) -> void:
	if not carrying_cart:return
	var kg: float=0. if state.load_id().is_empty() else State.MASS[state.load_id()]
	var speed:=1.55/(1.+kg*.035)
	var next_yaw:=wrapf(cart.rotation.y-input.x*dt*1.35,-PI,PI)
	var basis:=Basis(Vector3.UP,next_yaw)
	var move: Vector3=basis*Vector3(0,0,input.y*speed*dt)
	var proposed: Vector3=cart.global_position+move
	# Reject poses overlapping workshop bodies or the user's capsule. A single move is small at fixed FPS.
	var ex: Array[RID]=[cart.get_rid(),game.player.get_rid()]
	var player_dest: Vector3=proposed+basis*CART_OFFSET
	var sh: Shape3D=game.player.get_child(0).shape
	if is_clear(cart_shape.shape,Transform3D(basis,proposed+basis*cart_shape.position),ex) and is_clear(sh,Transform3D(basis,player_dest+Vector3.UP*.825),ex):
		cart.rotation.y=next_yaw
		var before: Vector3=cart.global_position
		cart.move_and_collide(move)
		var distance: float=(cart.global_position-before).length()
		wheel_angle+=distance/.115*signf(input.y)
		for w in cart_wheels:w.rotation.x=wheel_angle
		game.player.global_position=cart.to_global(CART_OFFSET)
		game.player.velocity=Vector3.ZERO;game.yaw=cart.rotation.y;game.player.rotation.y=game.yaw
	state.cart_position=cart.global_position;state.cart_yaw=cart.rotation.y
	sync(false)
func pause(value: bool) -> void:
	if value==paused:return
	paused=value
	for id in state.world:
		var b: RigidBody3D=bodies[id]
		if value:pause_vel[id]=[b.linear_velocity,b.angular_velocity];b.freeze=true
		else:
			b.freeze=false
			if pause_vel.has(id):b.linear_velocity=pause_vel[id][0];b.angular_velocity=pause_vel[id][1]
	if not value:pause_vel.clear()
func tick(dt: float) -> void:
	use_cooldown=maxf(0.,use_cooldown-dt);stroke=maxf(0.,stroke-dt*3.)
	focus=ray()
	var running: bool=Input.is_action_pressed("ww_tool_use") and state.held()=="impact" and not carrying_cart
	if running:impact_use(focus,dt)
	impact_active=running
	for id in state.world.keys():
		var b: RigidBody3D=bodies[id]
		if b.global_position.y < -4 or b.global_position.length()>100:
			# Recover escaped item without duplicating it.
			state.locations[id]="home_"+id;state.world.erase(id);notify("Предмет возвращён на исходное место")
		else:state.world[id]={"transform":b.global_transform,"velocity":b.linear_velocity.limit_length(100),"angular":b.angular_velocity.limit_length(100)}
	sync(false)
func snapshot() -> Dictionary:
	for id in state.world:
		var b: RigidBody3D=bodies[id]
		var velocity: Vector3=pause_vel[id][0] if paused and pause_vel.has(id) else b.linear_velocity
		var angular: Vector3=pause_vel[id][1] if paused and pause_vel.has(id) else b.angular_velocity
		state.world[id]={"transform":b.global_transform,"velocity":velocity.limit_length(100),"angular":angular.limit_length(100)}
	state.cart_position=cart.global_position;state.cart_yaw=cart.rotation.y
	return state.snapshot()
func update_hints() -> void:
	var held:=state.held();var keys=game.settings;var lines: Array[String]=[]
	if carrying_cart:lines.append("Тележка  ·  %s/%s ход  ·  %s/%s поворот  ·  %s отпустить"%[keys.key_name("move_forward"),keys.key_name("move_back"),keys.key_name("move_left"),keys.key_name("move_right"),keys.key_name("interact")])
	elif not focus.is_empty():
		if focus.begins_with("item:"):
			var id:=focus.trim_prefix("item:");lines.append("%s  ·  %s  ·  %.1f кг  ·  %.0f×%.0f×%.0f см"%[keys.key_name("interact"),State.NAMES[id],State.MASS[id],State.SIZE[id].x*100,State.SIZE[id].y*100,State.SIZE[id].z*100])
		elif focus.begins_with("bolt"):
			var i:=int(focus.trim_prefix("bolt"));lines.append("Крепёж %d  ·  %.0f%%  ·  %s %s  ·  %s реверс"%[i+1,state.fasteners[i]*100,keys.key_name("tool_use"),"держать" if held=="impact" else "нажимать",keys.key_name("tool_reverse")])
		elif focus=="cart_handle":lines.append(keys.key_name("interact")+"  ·  Взяться за тележку")
		elif focus=="home_receiver":lines.append(keys.key_name("place")+"  ·  Передать ящик с тележки")
		else:lines.append(keys.key_name("place")+"  ·  Положить груз")
	if not held.is_empty():lines.append("В руках: %s  ·  %.1f кг  ·  %s отпустить%s"%[State.NAMES[held],State.MASS[held],keys.key_name("drop_item"),"  ·  "+keys.key_name("belt_stow")+" на пояс" if held in State.TOOLS else ""])
	hint.text="\n".join(lines);hint.visible=not lines.is_empty()
	if hint.visible:game.practice.hint.hide()
	var first:=state.at("belt1");var second:=state.at("belt2")
	belt.text="%s  %s   ·   %s  %s"%[keys.key_name("belt_1"),State.NAMES.get(first,"—"),keys.key_name("belt_2"),State.NAMES.get(second,"—")]
	belt.visible=not first.is_empty() or not second.is_empty() or held in State.TOOLS
func restore_state(data: Dictionary) -> void:
	detach_cart();paused=false;pause_vel.clear();state.restore(data);cart.global_position=state.cart_position;cart.rotation.y=state.cart_yaw
	for id in bodies:
		var b: RigidBody3D=bodies[id]
		if state.locations[id]=="world":
			var e=state.world[id];b.global_transform=e.transform;b.freeze=false;b.sleeping=false;b.linear_velocity=e.velocity;b.angular_velocity=e.angular
	previous_complete=state.complete();sync(true)
func reset() -> void:
	var fresh:=State.new();restore_state(fresh.snapshot())
