extends Node3D
const State=preload("res://facility_state.gd")
const Economy=preload("res://expansion_state.gd")
const Model=preload("res://practice_model.gd")
const POSTS={"edm":Vector3(17.2,1.3,-2.30),"super":Vector3(23.,1.3,-2.28),"dip":Vector3(28.6,1.3,-10.65),"cnc_lathe":Vector3(33.1,1.3,-10.65),"cnc_mill":Vector3(28.6,1.3,-17.35),"laser":Vector3(33.1,1.3,-17.35)}
const LABELS={"gate":"Ворота","annex":"Дополнительный цех","wc":"Санузел","electric":"Электрощит","vent":"Вентиляция","cabinet":"Шкаф инструмента","sink":"Раковина","shower":"Душ","vending":"Автомат","cooler":"Кулер","rest":"Отдохнуть","computer":"Компьютер мастера","material":"Склад материала"}
var state:=State.new()
var business:=Economy.new()
var management:=preload("res://management_state.gd").new()
var geo:=Model.new()
var game:Node
var targets:Dictionary={}
var doors:Dictionary={}
var door_mesh:Dictionary={}
var machine_groups:Dictionary={}
var machine_colliders:Dictionary={}
var daylight_lamps:Array=[]
var displays:Dictionary={}
var workpieces:Dictionary={}
var work_lights:Array=[]
var cabinet_door:Node3D
var selected:="edm"
var focus:Label
var needs_hud:Label
func setup(owner:Node,hall:Node3D,hud:CanvasLayer)->void:
	game=owner;add_child(geo);geo.setup();geo.material("plaster","d8cbb8",0.,.92);geo.material("concrete","8f8980",0.,.88);geo.material("glass","a4c4d2",0.,.12)
	var glass:StandardMaterial3D=geo.colors.glass;glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.albedo_color.a=.30
	architecture(hall);build_services();build_rooms();build_advanced()
	for id in machine_groups:machine_colliders[id]=machine_groups[id].find_children("*","StaticBody3D",true,false)
	daylight_lamps=get_tree().get_nodes_in_group("window_daylight")
	focus=Label.new();focus.add_theme_constant_override("outline_size",6);focus.add_theme_font_size_override("font_size",17);focus.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;hud.add_child(focus);focus.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);focus.offset_left=-420;focus.offset_right=420;focus.offset_top=-290;focus.offset_bottom=-250;focus.hide()
	needs_hud=Label.new();needs_hud.position=Vector2(26,365);needs_hud.add_theme_font_size_override("font_size",16);needs_hud.add_theme_constant_override("outline_size",5);hud.add_child(needs_hud)
	sync()
func block(p:Vector3,s:Vector3,mat:String="plaster")->void:geo.box(self,p,s,mat);geo.body(self,p,s)
func interact_target(id:String,p:Vector3,rot:float=0.)->void:
	var n:=geo.node(self,p);n.rotation.y=rot;geo.box(n,Vector3.ZERO,Vector3(.32,.23,.055),"blue")
	var key:="computer" if id=="computer_floor" else id.trim_suffix("_back")
	var caption:String=LABELS.get(key,Economy.NAMES.get(key,key))
	if id=="computer_floor":
		geo.box(n,Vector3(0,-.685,-.042),Vector3(.072,1.37,.071),"dark")
		geo.box(n,Vector3(0,-1.34,-.042),Vector3(.26,.06,.23),"steel")
		geo.box(n,Vector3(0,0,.03),Vector3(.29,.194,.006),"dark")
		geo.box(n,Vector3(0,.068,.035),Vector3(.26,.009,.004),"red")
		geo.text_plate(n,Vector3(0,.012,.04),"МАСТЕР",32,.0012)
		geo.text_plate(n,Vector3(0,-.046,.04),"УПРАВЛЕНИЕ ЦЕХОМ",15,.001)
	else:
		geo.text_plate(n,Vector3(0,0,.034),caption,19,minf(.0012,.021/caption.length()))
	targets[id]=geo.target(n,"facility:"+id,Vector3(0,0,.055),Vector3(.36,.26,.055))
func sliding(id:String,p:Vector3,size:Vector3)->void:
	var n:=geo.node(self,p);door_mesh[id]=geo.box(n,Vector3.ZERO,size,"blue");doors[id]=geo.body(n,Vector3.ZERO,size)
func architecture(hall:Node3D)->void:
	# Existing warehouse edge wall is split into sections around the annex portal.
	for n in hall.get_children():
		if str(n.name) in ["Warehouse right wall","Main left wall","Connector outside wall"] or str(n.name).begins_with("High window panel"):n.hide()
	block(Vector3(26,2.75,-6),Vector3(.2,5.5,12));block(Vector3(26,2.75,-22),Vector3(.2,5.5,12));block(Vector3(26,4.35,-14),Vector3(.2,2.3,4))
	# Annex footprint, separated from storage routes. A lease is required for entry.
	block(Vector3(31.5,-.13,-14),Vector3(11,.26,12),"concrete")
	block(Vector3(37,2.75,-10.05),Vector3(.2,5.5,4.1));block(Vector3(37,2.75,-17.95),Vector3(.2,5.5,4.1));block(Vector3(37,4.55,-14),Vector3(.2,1.9,3.8));block(Vector3(31.5,2.75,-8),Vector3(11,5.5,.2));block(Vector3(31.5,2.75,-20),Vector3(11,5.5,.2));block(Vector3(31.5,5.6,-14),Vector3(11,.2,12),"concrete")
	for x in [28.,32.,36.]:
		geo.box(self,Vector3(x,5.25,-14),Vector3(.14,.28,12),"dark")
		for z in [-10.,-14.,-18.]:
			geo.box(self,Vector3(x,5.05,z),Vector3(1.4,.09,.19),"white");var l:=OmniLight3D.new();l.position=Vector3(x,4.92,z);l.omni_range=7.;l.light_energy=2.;add_child(l);work_lights.append(l)
	sliding("annex",Vector3(26,1.62,-14),Vector3(.15,3.24,3.85));interact_target("annex",Vector3(25.70,1.30,-12.1),-PI/2);interact_target("annex_back",Vector3(26.3,1.3,-12.1),PI/2)
	sliding("gate",Vector3(0,2.06,.02),Vector3(3.2,4.1,.12));interact_target("gate",Vector3(1.72,1.3,.16));interact_target("gate_back",Vector3(1.72,1.3,-.17),PI)
	# Actual openings in left wall, with translucent glass and daylight sources.
	block(Vector3(-9,2.0,-18),Vector3(.18,4,36));block(Vector3(-9,6.1,-18),Vector3(.18,1.4,36))
	var start:=0.
	for z in [-3.,-8.,-13.,-18.,-23.,-28.,-33.]:
		var end:float=z+1.6;var length:float=start-end
		if length>0:block(Vector3(-9,4.7,(start+end)*.5),Vector3(.18,1.4,length))
		geo.box(self,Vector3(-8.99,4.70,z),Vector3(.055,1.4,3.2),"glass")
		var l:=OmniLight3D.new();l.position=Vector3(-8.6,4.7,z);l.omni_range=9.;l.light_color=Color("d4e4ff");add_child(l);l.add_to_group("window_daylight")
		start=z-1.6
	block(Vector3(-9,4.7,(start-36.)*.5),Vector3(.18,1.4,start+36.))
	# Restroom extension north of break room; no obstruction of main transfer aisle.
	block(Vector3(9.18,1.6,-11),Vector3(.35,3.2,.15));block(Vector3(12.13,1.6,-11),Vector3(3.74,3.2,.15));block(Vector3(9.83,2.75,-11),Vector3(.95,.9,.15))
	block(Vector3(11.5,-.13,-9.25),Vector3(5,.26,3.5),"concrete");block(Vector3(11.5,1.65,-7.5),Vector3(5,3.3,.15));block(Vector3(11.5,3.4,-9.25),Vector3(5,.2,3.5),"concrete")
	sliding("wc",Vector3(9.83,1.15,-11),Vector3(.95,2.3,.11));interact_target("wc",Vector3(10.24,1.2,-11.18),PI);interact_target("wc_back",Vector3(10.24,1.2,-10.82))
func build_services()->void:
	# Overhead extraction and cable containment clear of head height and stairs.
	for z in [-6.,-12.,-18.,-24.,-30.]:
		geo.box(self,Vector3(-7.9,5.85,z),Vector3(.42,.42,6),"steel");geo.box(self,Vector3(-7.9,5.55,z),Vector3(.55,.08,.55),"dark")
		geo.box(self,Vector3(-8.65,3.42,z),Vector3(.10,.12,6),"dark")
		for y in [2.4,2.8,3.2]:geo.box(self,Vector3(-8.65,y,z),Vector3(.06,.26,.055),"steel")
	geo.box(self,Vector3(-8.65,1.45,-1.7),Vector3(.17,.65,.52),"blue");interact_target("electric",Vector3(-8.54,1.42,-1.7),PI/2)
	interact_target("vent",Vector3(-8.54,1.40,-2.35),PI/2)
	# Tool cabinet in an unused wall recess at the metal service area.
	var c:=geo.node(self,Vector3(-8.25,0,-18.0));geo.box(c,Vector3(-.20,.84,0),Vector3(.05,1.68,.78),"blue");geo.body(c,Vector3(0,.84,0),Vector3(.45,1.68,.78))
	for y in [.035,1.645]:geo.box(c,Vector3(0,y,0),Vector3(.45,.07,.78),"blue")
	for z in [-.36,.36]:geo.box(c,Vector3(0,.84,z),Vector3(.45,1.54,.06),"blue")
	for y in [.36,.78,1.18]:geo.box(c,Vector3(0,y,0),Vector3(.42,.035,.68),"steel")
	for i in 5:geo.cylinder(c,Vector3(.03,1.31,-.25+i*.12),.018,.26,"steel")
	cabinet_door=geo.node(c,Vector3(.28,.85,-.37));geo.box(cabinet_door,Vector3(0,0,.36),Vector3(.045,1.6,.72),"blue");geo.cylinder(cabinet_door,Vector3(.05,0,.62),.015,.20,"steel")
	interact_target("cabinet",Vector3(-7.93,1.35,-18),PI/2)
	# Existing material racks and office desk retain the underlying geometry.
	for i in 4:
		geo.cylinder(self,Vector3(-.9+i*.30,4.30,-33.95),.11,.22,"paint");geo.cylinder(self,Vector3(-.9+i*.30,4.42,-33.95),.115,.018,"steel")
	interact_target("material",Vector3(-.45,4.8,-33.15))
	interact_target("computer",Vector3(-5.95,4.65,-32.72));interact_target("computer_floor",Vector3(-2.20,1.37,-5.85))
func build_rooms()->void:
	# Compact facilities: sink, shower divider, toilet, floor drainage and coffee point.
	block(Vector3(12.65,.43,-8.05),Vector3(.85,.86,.55),"white");geo.box(self,Vector3(12.65,.88,-8.05),Vector3(.92,.10,.62),"steel")
	geo.cylinder(self,Vector3(12.65,1.04,-8.23),.019,.28,"steel");interact_target("sink",Vector3(12.65,1.3,-8.40),PI)
	geo.box(self,Vector3(13.45,1.12,-9.5),Vector3(.10,2.24,1.2),"glass");geo.cylinder(self,Vector3(13.15,2.15,-9.9),.09,.06,"steel");geo.box(self,Vector3(13.15,.025,-9.6),Vector3(.72,.05,.80),"paint");interact_target("shower",Vector3(13.05,1.3,-9.12))
	geo.box(self,Vector3(11.1,.23,-8),Vector3(.38,.46,.51),"white");geo.ring(self,Vector3(11.1,.48,-7.94),.23,.16,.07,"white");geo.box(self,Vector3(11.1,.77,-7.75),Vector3(.38,.43,.20),"white")
	geo.box(self,Vector3(11.8,.015,-9.55),Vector3(.13,.025,.13),"steel")
	# Vending machines and cooler against wall, not in transfer aisle.
	var n:=geo.node(self,Vector3(13.46,0,-11.75));geo.box(n,Vector3(0,.88,0),Vector3(.6,1.76,.50),"blue");geo.body(n,Vector3(0,.88,0),Vector3(.6,1.76,.50));geo.box(n,Vector3(-.31,1.15,0),Vector3(.018,.73,.40),"dark")
	for y in [.90,1.12,1.35]:
		for z in [-.12,0.,.12]:geo.box(n,Vector3(-.32,y,z),Vector3(.02,.13,.09),"wood")
	interact_target("vending",Vector3(13.10,1.45,-11.75),-PI/2)
	var w:=geo.node(self,Vector3(7.95,0,-16.22));geo.box(w,Vector3(0,.49,0),Vector3(.38,.98,.37),"white");geo.cylinder(w,Vector3(0,1.16,0),.16,.36,"glass");geo.body(w,Vector3(0,.49,0),Vector3(.38,.98,.37));interact_target("cooler",Vector3(7.70,1.18,-16.22),-PI/2)
	interact_target("rest",Vector3(11.5,1.15,-12.78),PI)
func build_advanced()->void:
	for id in POSTS:
		var p:Vector3=POSTS[id];var pivot:=geo.node(self,p);machine_groups[id]=pivot
		var rot:float=PI if id in ["cnc_mill","laser"] else 0.
		pivot.rotation.y=rot
		if id not in ["edm","super"]:
			var body:=geo.node(pivot,Vector3(0,-.70,-.83));var dims:=Vector3(3.45,1.15,1.30) if id=="dip" else Vector3(3.30,2.15,1.35)
			geo.box(body,Vector3(0,dims.y*.5-.6,0),dims,"blue");geo.body(body,Vector3(0,dims.y*.5-.6,0),dims)
			if id=="dip":
				geo.box(body,Vector3(0,.38,0),Vector3(3.12,.16,1.12),"steel");geo.box(body,Vector3(-1.16,.70,0),Vector3(.65,.75,1.),"blue");geo.cylinder(body,Vector3(-.75,.65,0),.20,.24,"steel",Vector3(0,0,PI/2));geo.box(body,Vector3(.85,.65,0),Vector3(.5,.46,.56),"paint")
			else:
				geo.box(body,Vector3(-.25,.78,.70),Vector3(2.05,1.16,.06),"dark");geo.box(body,Vector3(-.25,.78,.75),Vector3(1.83,.96,.04),"glass");geo.box(body,Vector3(1.12,.68,.72),Vector3(.4,.65,.11),"paint")
				match id:
					"cnc_lathe":
						geo.cylinder(body,Vector3(-.72,.73,.60),.25,.13,"steel",Vector3(0,0,PI/2))
						geo.box(body,Vector3(.33,.56,.58),Vector3(.40,.27,.12),"steel")
					"cnc_mill":
						geo.box(body,Vector3(-.18,1.04,.59),Vector3(.45,.48,.12),"steel")
						geo.cylinder(body,Vector3(-.18,.74,.60),.06,.22,"steel")
						geo.box(body,Vector3(-.24,.37,.60),Vector3(1.40,.11,.14),"steel")
					"laser":
						for j in 9:geo.box(body,Vector3(-1.05+j*.20,.39,.61),Vector3(.045,.10,.14),"steel")
						geo.box(body,Vector3(-.20,.85,.58),Vector3(1.60,.14,.12),"steel")
						geo.box(body,Vector3(.12,.71,.60),Vector3(.17,.18,.12),"bronze" if geo.colors.has("bronze") else "steel")

			for x in [-1.25,1.25]:geo.box(body,Vector3(x,-.56,0),Vector3(.26,.16,1.2),"dark")
		geo.box(pivot,Vector3.ZERO,Vector3(.60,.42,.09),"blue");geo.box(pivot,Vector3(0,.09,.055),Vector3(.54,.13,.012),"dark")
		displays[id]=geo.text_plate(pivot,Vector3(0,.09,.065),"ПУЛЬТ",24,.0014);geo.text_plate(pivot,Vector3(0,-.06,.065),Economy.NAMES[id],20,.0012)
		targets[id]=geo.target(pivot,"facility:"+id,Vector3(0,0,.075),Vector3(.61,.44,.055))
		for x in [-.20,.20]:geo.cylinder(pivot,Vector3(x,-.133,.06),.022,.025,"red" if x<0 else "steel",Vector3(PI/2,0,0))
		var part:=geo.node(pivot,Vector3(0,-.25,-.28));geo.ring(part,Vector3.ZERO,.14,.065,.09,"steel");workpieces[id]=part
func ray()->String:
	var p:Vector3=game.camera.global_position;var q:=PhysicsRayQueryParameters3D.create(p,p-game.camera.global_transform.basis.z*2.35,15,[game.player.get_rid()]);q.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider.has_meta("target"):return ""
	var id:=str(hit.collider.get_meta("target"));return id.trim_prefix("facility:") if id.begins_with("facility:") else ""
func unlocked()->bool:return not game.career.state.active or (game.career.state.mission==8 and game.probation.qualified())
func personal()->int:return game.career.state.balance+game.probation.wallet-state.spent
func toggle_door(id:String)->bool:
	if not state.doors.has(id) or (id=="annex" and not business.rented and game.player.position.x<26):return false
	var p:Vector3=game.player.position;var d:Vector3=doors[id].global_position
	if state.doors[id] and Vector2(p.x-d.x,p.z-d.z).length()<(2.1 if id in ["gate","annex"] else 1.1):return false
	state.doors[id]=not state.doors[id];sync();return true
func use(id:String)->bool:
	id=id.trim_suffix("_back")
	if id=="computer_floor":id="computer"
	if id in state.DOORS:return toggle_door(id)
	if (id in Economy.NAMES or id in ["computer","material"]) and not unlocked():return false
	if id in Economy.NAMES:
		selected=id;game.menu.open_menu("advanced");return true
	match id:
		"electric":
			if business.machines.values().any(func(m):return m.running) or game.metal.state.machines.values().any(func(m):return m.running) or game.production.state.ovens.any(func(m):return m.running) or game.saw.state.running or game.prep.state.running or game.production.state.auto_time>0. or game.production.state.press_time>0. or game.production.state.coating_time>0. or game.practice.state.cycle>0. or game.busy>0.:return false
			state.power=not state.power
		"vent":state.ventilation=not state.ventilation
		"cabinet":state.cabinet=not state.cabinet
		"sink":state.hygiene=minf(100.,state.hygiene+25.)
		"shower":state.hygiene=100.;state.energy=minf(100.,state.energy+10.)
		"vending","cooler":game.menu.open_menu(id)
		"rest":state.resting=not state.resting
		"computer","material":game.menu.open_menu("enterprise")
		_:return false
	sync();return true
func input_action(action:String)->bool:
	if action!="interact":return false
	var id:=ray()
	if id.is_empty():return false
	if game.handling.owns_hands() or not game.practice.state.held().is_empty() or game.forms.state.held!=0:return true
	if not use(id):game.notify_player("Проверь доступ и свободный проход.")
	return true
func operate(id:String,verb:String)->bool:
	if management.assigned!=-1 and verb!="stop":return false
	var ok:=business.action(id,verb,unlocked() and state.power,game.helmet and game.production.state.glasses)
	if ok and verb=="stop" and management.assigned!=-1:management.stop_assignment()
	if ok:game.practice.rig.gesture("button",targets[id].global_position)
	if ok and verb=="start":game.menu.close_menu()
	if ok:game.session.emit_event("enterprise",Economy.NAMES[id]+" / "+verb)
	sync();return ok
func tick(dt:float,speed:float)->void:
	if speed>.1:state.resting=false
	business.tick(dt,game.session.minutes);business.sync_shipments(game.production.state.shipments)
	if not management.owned:business.rent_tick(game.session.day())
	var additional:bool=is_instance_valid(game.upgrades) and management.rank>=2 and game.upgrades.state.extra_shift(business,game.session.day(),game.session.minute_of_day())
	var at_station:bool=management.assigned<0 or business.contract.is_empty() or business.phase==2 or game.career.assignment_ready(management.assigned,business.next_station())
	management.tick(business,dt,game.session.day(),game.session.minute_of_day(),game.session.minutes,game.session.period()=="Рабочая смена" or additional,state.power,at_station)
	if not business.rented and game.player.position.x<25.5:state.doors.annex=false
	state.tick(dt*(1.35 if is_instance_valid(game.upgrades) and game.upgrades.state.hard else 1.),speed,game.practice.state.heavy() or game.handling.owns_hands(),game.career.state.active and management.rank<3)
	if state.health<=0. and game.career.state.active and management.rank<3:game.show_exhaustion()
	sync();var id:=ray();focus.visible=not id.is_empty();focus.text=game.settings.key_name("interact")+"  ·  "+LABELS.get(id,Economy.NAMES.get(id,id))
func sync()->void:
	for id in doors:
		var open:bool=state.doors[id] and (id!="annex" or business.rented or game.player.position.x>=25.5)
		doors[id].collision_layer=0 if open else 1
		door_mesh[id].position.y=(4.3 if id=="gate" else 3.5 if id=="annex" else 2.4) if open else 0.
	for l in work_lights:l.light_energy=2. if state.power else 0.
	var light:float=game.session.daylight()*1.25
	for l in daylight_lamps:
		if not is_equal_approx(l.light_energy,light):l.light_energy=light
	cabinet_door.rotation.y=-1.3 if state.cabinet else 0.
	for id in machine_groups:
		var installed:bool=id in business.installed;machine_groups[id].visible=installed;targets[id].collision_layer=2 if installed else 0
		for b in machine_colliders[id]:
			var layer:=1 if installed else 0
			if b.collision_layer!=layer:b.collision_layer=layer
		var m:Dictionary=business.machines[id];workpieces[id].visible=m.loaded
		if m.running:workpieces[id].rotation.y+=.05
		var caption:="ГОТОВО" if m.ready else ("%.1f с"%m.left if m.running else "ПРОГ. %d"%(m.program+1))
		if displays[id].text!=caption:displays[id].text=caption
	needs_hud.visible=game.career.state.active and management.rank<3;needs_hud.text="Здоровье %d · Еда %d · Вода %d · Энергия %d · Кошелёк %d ₽"%[state.health,state.food,state.water,state.energy,personal()]
func reset()->void:state.reset();business.reset();management.reset();sync()
func restore(d:Dictionary,b:Dictionary)->void:state.restore(d);business.restore(b);sync()
