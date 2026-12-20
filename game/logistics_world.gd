extends Node3D
const State=preload("res://logistics_state.gd")
const Model=preload("res://practice_model.gd")
var state:=State.new()
var geo:=Model.new()
var game:Node
var bodies:Dictionary={}
var shells:Dictionary={}
var forks:Dictionary={}
var cargo_shapes:Dictionary={}
var wheels:Dictionary={}
var targets:Dictionary={}
var gate:StaticBody3D
var gate_mesh:Node3D
var cargo:Node3D
var cargo_body:StaticBody3D
var deck:Node3D
var active:=""
var speed:=0.
var hint:Label
var impact_wait:=0.
var helper:CharacterBody3D
var helper_rig:Node3D
var helper_wait:=0.
var table:CharacterBody3D
var table_deck:Node3D
var table_shape:CollisionShape3D
var table_arms:Array=[]
var table_motion:=0.
var table_goal:=0.
const TABLE_A=Vector3(6.32,.02,-5.05)
const TABLE_B=Vector3(6.32,.02,-3.35)
func setup(owner:Node,hud:CanvasLayer)->void:
	game=owner;add_child(geo);geo.setup()
	geo.material("brick","875664",.15,.62)
	# New gated logistics module: clear driving bay, dedicated goods platform.
	block(Vector3(41,-.13,-14),Vector3(8,.26,12),"paint")
	for z in [-8.,-20.]:block(Vector3(41,2.7,z),Vector3(8,5.4,.15),"paint")
	block(Vector3(45,2.7,-14),Vector3(.15,5.4,12),"paint")
	block(Vector3(41,5.5,-14),Vector3(8,.2,12),"paint")
	gate=geo.body(self,Vector3(37,1.8,-14),Vector3(.15,3.6,3.7))
	gate_mesh=geo.box(self,Vector3(37,1.8,-14),Vector3(.14,3.6,3.7),"blue")
	for x in [39.,41.,43.]:
		for z in [-10.,-14.,-18.]:
			geo.box(self,Vector3(x,5.1,z),Vector3(1.35,.08,.23),"white")
			var l:=OmniLight3D.new();l.position=Vector3(x,4.95,z);l.omni_range=6.;l.light_energy=1.6;add_child(l)
	for p in [State.SOURCE,State.DEST]:
		for side in [-1,1]:
			geo.box(self,p+Vector3(side*.62,-.008,0),Vector3(.04,.009,1.25),"brick")
			geo.box(self,p+Vector3(0,-.008,side*.62),Vector3(1.25,.009,.04),"brick")
	for id in State.TYPES:build_vehicle(id)
	helper=CharacterBody3D.new();add_child(helper);helper.position=Vector3(44.1,.02,-15.1);helper.rotation.y=-PI/2
	var col:=CollisionShape3D.new();var cap:=CapsuleShape3D.new();cap.radius=.24;cap.height=1.72;col.shape=cap;col.position.y=.86;helper.add_child(col)
	helper_rig=preload("res://worker_rig.gd").new();helper.add_child(helper_rig);helper_rig.setup("warehouse",1)
	cargo=geo.node(self,State.SOURCE)
	for x in [-.29,0.,.29]:geo.box(cargo,Vector3(x,.045,0),Vector3(.13,.09,.75),"wood")
	for z in [-.29,0.,.29]:geo.box(cargo,Vector3(0,.115,z),Vector3(.76,.05,.13),"wood")
	geo.box(cargo,Vector3(0,.40,0),Vector3(.72,.52,.70),"wood")
	for x in [-.22,.22]:geo.box(cargo,Vector3(x,.4,.358),Vector3(.045,.52,.014),"dark")
	cargo_body=geo.body(cargo,Vector3(0,.4,0),Vector3(.72,.52,.70))
	deck=geo.node(self,State.DEST);geo.box(deck,Vector3(0,-.02,0),Vector3(1.25,.08,1.2),"steel")
	for x in [-.7,.7]:
		block(State.DEST+Vector3(x,1.92,0),Vector3(.10,3.84,.12),"blue")
		geo.box(self,State.DEST+Vector3(x,3.55,0),Vector3(.15,.16,.95),"steel")
	geo.box(self,State.DEST+Vector3(0,3.78,0),Vector3(1.52,.14,.12),"dark")
	var panel:=geo.node(self,State.DEST+Vector3(1.05,1.24,.62));geo.box(panel,Vector3.ZERO,Vector3(.45,.36,.15),"blue")
	geo.text_plate(panel,Vector3(0,.04,.081),"ГРУЗОВОЙ\nПОДЪЁМНИК",27,.0010)
	targets.platform=geo.target(panel,"fleet:platform",Vector3(0,0,.09),Vector3(.45,.36,.15))
	build_table()
	hint=Label.new();hint.add_theme_constant_override("outline_size",6);hint.add_theme_font_size_override("font_size",18);hud.add_child(hint);hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);hint.offset_left=-560;hint.offset_right=560;hint.offset_top=-335;hint.offset_bottom=-280;hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;hint.hide()
	sync()
func build_table()->void:
	table=CharacterBody3D.new();add_child(table);table.position=TABLE_A;table.collision_layer=0;table.collision_mask=1|4|8
	table_shape=box_shape(table,Vector3(0,.35,0),Vector3(.58,.65,.76))
	geo.box(table,Vector3(0,.15,0),Vector3(.58,.13,.76),"blue")
	for x in [-.25,.25]:
		for z in [-.31,.31]:geo.cylinder(table,Vector3(x,.08,z),.07,.06,"rubber",Vector3(0,0,PI/2))
	for x in [-.22,.22]:
		for sign_v in [-1,1]:
			var n:=geo.node(table,Vector3(x,.35,0));geo.box(n,Vector3.ZERO,Vector3(.055,.055,.70),"steel");table_arms.append([n,sign_v])
	table_deck=geo.node(table,Vector3(0,.52,0));geo.box(table_deck,Vector3.ZERO,Vector3(.60,.065,.80),"steel")
	geo.box(table,Vector3(0,.70,.41),Vector3(.50,.07,.07),"blue")
	targets.table=geo.target(table,"fleet:table",Vector3(0,.70,.43),Vector3(.50,.24,.14))
func table_enabled()->bool:return is_instance_valid(game.upgrades) and "table" in game.upgrades.state.installed
func table_action(action:String)->bool:
	if not table_enabled() or table_motion>0. or not game.helmet or not game.production.state.gloves:return false
	match action:
		"place":
			if state.table_form!=0 or game.forms.state.held==0:return false
			state.table_form=game.forms.state.held;game.forms.state.held=0
		"interact":
			if state.table_form==0 or game.forms.state.held!=0 or game.handling.owns_hands() or not game.practice.state.held().is_empty():return false
			game.forms.state.held=state.table_form;state.table_form=0
		"rotate_item":state.table_height=clampf(state.table_height+.25,0.,1.)
		"measure":state.table_height=clampf(state.table_height-.25,0.,1.)
		"tool_use":
			if state.table_height>.25:return false
			table_goal=1. if state.table_dock<.5 else 0.;table_motion=1.
		_:return false
	sync();game.forms.sync();return true
func block(p:Vector3,s:Vector3,mat:String)->void:geo.box(self,p,s,mat);geo.body(self,p,s)
func box_shape(parent:Node3D,p:Vector3,s:Vector3)->CollisionShape3D:
	var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=s;c.shape=sh;c.position=p;parent.add_child(c);return c
func build_vehicle(id:String)->void:
	var b:=CharacterBody3D.new();add_child(b);b.collision_layer=0;b.collision_mask=1|4|8;b.position=State.HOME[id];bodies[id]=b
	var v:=geo.node(b);shells[id]=v;wheels[id]=[]
	var fork:=id=="forklift";var motor:=id=="stacker";var width:=.98 if fork else .64;var depth:=1.52 if fork else .65
	box_shape(b,Vector3(0,.62 if fork else .52,.12 if fork else .18),Vector3(width,1.18 if fork else .98,depth))
	geo.box(v,Vector3(0,.30,.15),Vector3(width,.46,depth),"blue")
	for x in [-width*.47,width*.47]:
		for z in [-depth*.35,depth*.42]:
			var w:=geo.node(v,Vector3(x,.18 if fork else .10,z+.15));wheels[id].append(w)
			geo.cylinder(w,Vector3.ZERO,.21 if fork else .10,.17 if fork else .08,"rubber",Vector3(0,0,PI/2))
			geo.cylinder(w,Vector3(signf(x)*.088,0,0),.10 if fork else .06,.02,"steel",Vector3(0,0,PI/2))
	if fork or motor:
		for x in [-.26,.26]:geo.box(v,Vector3(x,1.35,-.35),Vector3(.09,2.35,.11),"steel")
		geo.box(v,Vector3(0,2.46,-.35),Vector3(.62,.10,.13),"dark")
		if fork:
			for x in [-.43,.43]:
				for z in [-.30,.72]:geo.box(v,Vector3(x,1.55,z),Vector3(.065,1.75,.065),"dark")
			geo.box(v,Vector3(0,2.42,.22),Vector3(.99,.10,1.2),"blue")
			geo.box(v,Vector3(0,.92,.44),Vector3(.46,.13,.43),"rubber")
			geo.box(v,Vector3(0,1.14,.65),Vector3(.46,.42,.09),"rubber")
			geo.cylinder(v,Vector3(0,1.23,-.03),.17,.03,"dark",Vector3(.55,0,0))
		else:geo.box(v,Vector3(0,.85,.39),Vector3(.48,.75,.22),"blue")
	else:geo.box(v,Vector3(0,.56,.45),Vector3(.055,.90,.055),"steel",Vector3(.24,0,0))
	if not fork:geo.box(v,Vector3(0,1.02,.58),Vector3(.35,.07,.08),"dark")
	var f:=geo.node(v,Vector3(0,.07,-.37));forks[id]=f
	for x in [-.21,.21]:geo.box(f,Vector3(x,0,-.39),Vector3(.095,.06,.80),"steel")
	geo.box(f,Vector3(0,.04,.02),Vector3(.56,.13,.08),"dark")
	cargo_shapes[id]=box_shape(b,Vector3(0,.42,-.9 if fork else -.72),Vector3(.76,.70,.78));cargo_shapes[id].disabled=true
	targets[id]=geo.target(v,"fleet:"+id,Vector3(0,1.05,1.0 if fork else .60),Vector3(.50,.28,.18))
func clear(shape:Shape3D,t:Transform3D,ex:Array[RID])->bool:
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=t;q.collision_mask=1|4|8;q.exclude=ex
	return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func rear(id:String)->float:return 1.28 if id=="forklift" else .90
func usable(id:String)->bool:return state.hall and game.facility.business.rented and state.fleet.has(id) and state.fleet[id].bought and not state.fleet[id].fault
func attach(id:String)->bool:
	if active!="" or not usable(id) or not game.helmet or not game.production.state.gloves or game.handling.owns_hands() or not game.practice.state.held().is_empty() or game.forms.state.held!=0 or game.career.state.kit==1:return false
	var b:CharacterBody3D=bodies[id];var p:Vector3=b.to_global(Vector3(0,0,rear(id)))
	if game.player.position.distance_to(p)>1.25:return false
	var sh:Shape3D=game.player.get_child(0).shape
	if not clear(sh,Transform3D(Basis.IDENTITY,p+Vector3.UP*.825),[b.get_rid(),game.player.get_rid()]):return false
	active=id;speed=0.;b.add_collision_exception_with(game.player);game.player.add_collision_exception_with(b);game.player.position=p;game.yaw=b.rotation.y;game.player.rotation.y=game.yaw;game.player.velocity=Vector3.ZERO;return true
func detach()->bool:
	if active=="":return false
	var b:CharacterBody3D=bodies[active];var p:Vector3=b.to_global(Vector3(0,0,rear(active)+.20))
	var sh:Shape3D=game.player.get_child(0).shape
	if not clear(sh,Transform3D(Basis.IDENTITY,p+Vector3.UP*.825),[game.player.get_rid()]):return false
	game.player.position=p;b.remove_collision_exception_with(game.player);game.player.remove_collision_exception_with(b);active="";speed=0.;return true
func force_detach()->void:
	if active!="":
		var b:CharacterBody3D=bodies[active];b.remove_collision_exception_with(game.player);game.player.remove_collision_exception_with(b)
	active="";speed=0.
func ray()->String:
	var p:Vector3=game.camera.global_position;var q:=PhysicsRayQueryParameters3D.create(p,p-game.camera.global_transform.basis.z*2.35,15,[game.player.get_rid()]);q.collide_with_areas=true
	var h:=get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or not h.collider.has_meta("target"):return ""
	var id:=str(h.collider.get_meta("target"));return id.trim_prefix("fleet:") if id.begins_with("fleet:") else ""
func input_action(action:String)->bool:
	if active!="":
		var ok:=false
		match action:
			"interact":ok=detach()
			"place":ok=state.drop(active) if state.carrier==active else state.take(active)
			"rotate_item":ok=state.lift_to(active,.20)
			"measure":ok=state.lift_to(active,-.20)
			_:return true
		if not ok:game.notify_player("Проверь положение, груз и высоту вил")
		sync();return true
	var id:=ray()
	if id=="table":
		if not table_action(action):game.notify_player("Стол: проверь форму, высоту и остановку")
		return true
	if action!="interact":return false
	if id=="":return false
	if id=="platform":
		if not game.helmet or not game.production.state.gloves or not game.facility.state.power:game.notify_player("Подъёмник: нужны питание, каска и перчатки")
		else:state.command_platform(state.platform_goal<1.)
	else:
		if not attach(id):game.notify_player("Подойди к ручке сзади; нужны свободные руки и СИЗ")
	sync();return true
func drive(dt:float,input:Vector2)->void:
	if active=="":return
	var id:=active;var b:CharacterBody3D=bodies[id];var w:Dictionary=state.fleet[id]
	if not game.facility.state.power and id!="jack" or w.fault:speed=0.;return
	var factor:float=1. if state.carrier!=id else 1./(1.+float(state.mass)/State.CAPACITY[id]*.45)
	var desired:float=input.y*State.SPEED[id]*factor
	speed=move_toward(speed,desired,dt*(3.2 if id=="forklift" else 4.5))
	var turn:=input.x*(1.15 if id=="forklift" else 1.65)
	var yaw:=wrapf(b.rotation.y-turn*dt,-PI,PI);var basis:=Basis(Vector3.UP,yaw)
	var motion:=basis*Vector3(0,0,speed*dt)
	var proposed:Vector3=b.position+motion;var player_dest:Vector3=proposed+basis*Vector3(0,0,rear(id))
	var ex:Array[RID]=[b.get_rid(),game.player.get_rid()]
	var sh:Shape3D=game.player.get_child(0).shape
	var near_helper:=false
	var can_move:=proposed.x>37.45 and proposed.x<44.55 and proposed.z> -19.55 and proposed.z< -8.45
	for c in b.get_children():
		if c is CollisionShape3D and not c.disabled:
			if not clear(c.shape,Transform3D(basis,proposed+basis*c.position),ex):
				can_move=false
				var q:=PhysicsShapeQueryParameters3D.new();q.shape=c.shape;q.transform=Transform3D(basis,proposed+basis*c.position);q.collision_mask=1|4|8;q.exclude=ex
				for hit in get_world_3d().direct_space_state.intersect_shape(q,8):
					if hit.collider==helper:near_helper=true
	if not clear(sh,Transform3D(Basis.IDENTITY,player_dest+Vector3.UP*.825),ex):can_move=false
	if can_move:
		b.rotation.y=yaw;b.move_and_collide(motion);w.pos=b.position;w.yaw=b.rotation.y
		for wh in wheels[id]:wh.rotate_x(speed*dt*4.)
		game.player.position=b.to_global(Vector3(0,0,rear(id)));game.player.velocity=Vector3.ZERO;game.yaw=yaw;game.player.rotation.y=yaw
		if not state.stability(id,dt,speed,turn):
			speed=0.;game.fines+=250;game.facility.state.health=maxf(0.,game.facility.state.health-25.);game.session.emit_event("safety","Опрокидывание грузовой техники; смена прервана до ремонта");game.notify_player("Потеря устойчивости. Нужна эвакуация.")
			detach()
	elif absf(speed)>.5 and impact_wait<=0.:
		state.collisions+=1;game.fines+=50;impact_wait=2.
		if near_helper:
			state.injury+=1;game.fines+=200;game.session.emit_event("safety","Контакт с сотрудником; пост остановлен")
			if absf(speed)>1.65:
				state.incidents+=1;w.fault=true
				game.end_screen.get_child(0).text="СМЕНА ПРЕРВАНА\n\nТяжёлое происшествие с сотрудником.\nРасследование, отстранение от работы.\nR — новая игра · F9 — загрузка"
				game.end_screen.show()
			else:game.notify_player("Сотрудник пострадал. Штраф, сообщи мастеру.")
		else:game.session.emit_event("safety","Контакт техники с препятствием")
		speed=0.
	else:speed=0.
	sync()
func tick(dt:float)->void:
	impact_wait=maxf(0.,impact_wait-dt)
	if table_motion>0.:
		var dest:=TABLE_A.lerp(TABLE_B,table_goal)
		var motion:Vector3=(dest-table.position).limit_length(dt*.65)
		if table.move_and_collide(motion)!=null:table_motion=0.;game.notify_player("Стол: проход занят")
		state.table_dock=clampf((table.position.z-TABLE_A.z)/(TABLE_B.z-TABLE_A.z),0.,1.)
		if table.position.distance_to(dest)<.01:state.table_dock=table_goal;table_motion=0.
	helper_wait=maxf(0.,helper_wait-dt)
	if state.hall and game.facility.business.rented:
		helper_rig.animate(dt,0.,"idle")
		if active!="" and helper.position.distance_to(game.player.position)<3.0 and helper_wait==0.:
			helper_wait=12.;game.notify_player("Кладовщик: оставь проход свободным, не поднимай вилы на ходу.")
	if game.facility.state.power and state.tick_platform(dt,game.facility.business):game.session.emit_event("logistics","Груз принят; металл зачислен на склад")
	sync()
	var id:=ray() if active=="" else active
	hint.visible=id!=""
	hint.text=("W/S — ход · A/D — поворот · %s — груз · %s/%s — вилы · %s — выйти\n%d кг · высота %.2f м · устойчивость %.0f%%"%[game.settings.key_name("place"),game.settings.key_name("rotate_item"),game.settings.key_name("measure"),game.settings.key_name("interact"),state.mass,state.fleet[active].lift,100.*(1.-minf(1.,state.fleet[active].tilt))]) if active!="" else game.settings.key_name("interact")+" · "+("Грузовой подъёмник" if id=="platform" else ("Гидростол: G — форма, T — взять, Q/M — высота, C — переместить" if id=="table" else State.NAMES.get(id,"")))
func sync()->void:
	var te:=table_enabled()
	table.visible=te;table.collision_layer=8 if te else 0;targets.table.collision_layer=2 if te else 0
	if table_motion==0.:table.position=TABLE_A.lerp(TABLE_B,state.table_dock)
	table_deck.position.y=.48+state.table_height*.55
	var height:float=.55+state.table_height*.55
	if not is_equal_approx(table_shape.shape.size.y,height):table_shape.shape.size.y=height;table_shape.position.y=height*.5+.03
	for pair in table_arms:
		pair[0].position.y=.26+state.table_height*.275;pair[0].rotation.x=pair[1]*(.3+state.table_height*.55)
	var opened:bool=state.hall and game.facility.business.rented
	helper.visible=opened;helper.collision_layer=1 if opened else 0
	var gate_open:bool=opened or game.player.position.x>37.1
	gate.collision_layer=0 if gate_open else 1;gate_mesh.position.y=5.1 if gate_open else 1.8
	for id in State.TYPES:
		var w:Dictionary=state.fleet[id];var b:CharacterBody3D=bodies[id];b.visible=w.bought;b.collision_layer=8 if w.bought else 0;targets[id].collision_layer=2 if w.bought else 0
		b.position=w.pos;b.rotation.y=w.yaw;shells[id].rotation.z=.85 if w.fault else clampf(w.tilt*.15,-.15,.15)
		forks[id].position.y=.07+w.lift
		var disabled:bool=state.carrier!=id
		if cargo_shapes[id].disabled!=disabled:cargo_shapes[id].disabled=disabled
		cargo_shapes[id].position.y=.40+w.lift
	cargo.visible=state.cargo!="idle";cargo_body.collision_layer=1 if state.cargo=="source" else 0
	deck.position.y=State.DEST.y+state.platform
	if state.cargo=="carried":
		var w:Dictionary=state.fleet[state.carrier];cargo.position=state.aim(state.carrier)+Vector3.UP*w.lift;cargo.rotation.y=w.yaw
	else:cargo.position=state.cargo_pos+Vector3.UP*(state.platform if state.cargo in ["platform","delivered"] else 0.);cargo.rotation.y=0.
func reset()->void:force_detach();table_motion=0.;state.reset();sync()
func restore(d:Dictionary)->void:force_detach();table_motion=0.;state.restore(d);sync()
