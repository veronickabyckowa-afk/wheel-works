extends Node3D
## Interactive, fictional production equipment. Controls express game states, not real settings.
const State=preload("res://production_state.gd")
const Model=preload("res://practice_model.gd")
const LABELS={"check":"Осмотр","material":"Материал","prepare":"Подготовить","dose":"Доза +25","finish":"Залить","auto":"Автоцикл","door":"Дверь","load":"Загрузить","start":"Пуск","stop":"Стоп","unload":"Извлечь","on":"Воздух","vent":"Сброс","bearing":"Подшипник","align":"Центровать","bushing_type":"Втулка тип","bush":"Вставить","support":"Кронштейн","coat":"Гальваника","assemble":"Собрать","measure":"Измерить","rework":"Исправить","scrap":"Списать","pack":"Упаковать","label":"Этикетка","ship":"Отгрузить","take":"Захват","raise":"Поднять","lower":"Опустить","move":"Перевезти","drop":"Передать"}
const STAGES={"manual":3,"auto":3,"oven0":4,"oven1":4,"oven2":4,"oven3":4,"air":5,"press":6,"assembly":7,"dispatch":8}
const MATERIAL_SHORT={"elastic":"эласт.","standard":"универс.","rigid":"жёстк."}
const SUPPORT_SHORT={"без кронштейна":"без опоры","неповоротный":"фикс.","поворотный":"повор.","поворотный с тормозом":"с тормозом"}
const REQUIRED={"manual":["glasses","gloves"],"auto":["glasses","gloves"],"oven0":["gloves","shield"],"oven1":["gloves","shield"],"oven2":["gloves","shield"],"oven3":["gloves","shield"],"air":["glasses"],"press":["glasses"],"assembly":["glasses"],"dispatch":["gloves"]}
var state:=State.new()
var model:=Model.new()
var game:Node
var targets:Dictionary={}
var screens:Dictionary={}
var oven_door:Array[Node3D]=[]
var oven_piece:Array[Node3D]=[]
var oven_light:Array[OmniLight3D]=[]
var fill_mesh:MeshInstance3D
var auto_piece:Node3D
var auto_ram:Node3D
var pour_stream:MeshInstance3D
var pour_ripple:MeshInstance3D
var ram:Node3D
var press_piece:Node3D
var press_bearings:Array[MeshInstance3D]=[]
var assembly_pieces:Array[Node3D]=[]
var assembly_bushes:Array[MeshInstance3D]=[]
var brackets:Array[Node3D]=[]
var pivots:Array[Node3D]=[]
var brakes:Array[Node3D]=[]
var caliper_jaw:Node3D
var label_plate:Label3D
var cartons:Array[Node3D]=[]
var carton_labels:Array[Label3D]=[]
var stacker:CharacterBody3D
var forks:Node3D
var cargo_collision:CollisionShape3D
var pallet:Node3D
var stack_source:Vector3=Vector3(24.8,0,-26.4)
var stack_dest:Vector3=Vector3(24.8,0,-25.15)
var stack_motion:=0.0
var stack_goal:=0.0
var hint:Label
var focus:=""
var last_message:=""
var hud_summary:Label

func setup(owner:Node,hall:Node3D,hud:CanvasLayer)->void:
	game=owner
	add_child(model);model.setup()
	model.material("poly","d0a97c",.03,.68)
	model.material("bronze","a98656",.55,.47)
	model.material("paper","e8e4d7",0.,.9)
	model.material("cardboard","ac8863",0.,.86)
	model.material("warm","bc7048",.12,.8)
	build_manual(hall)
	build_auto()
	for i in 2:build_oven(hall,i)
	build_extra_oven(hall,2,Vector3(7.84,0,-5.4),Vector3(1.15,1.8,1.4),-PI/2)
	build_extra_oven(hall,3,Vector3(6.7,0,-10.5),Vector3(2.1,2.65,1.6),0.)
	build_air()
	build_press(hall)
	build_assembly()
	build_dispatch()
	build_stacker()
	hint=Label.new();hint.add_theme_font_size_override("font_size",17);hint.add_theme_constant_override("outline_size",6);hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;hint.mouse_filter=Control.MOUSE_FILTER_IGNORE;hud.add_child(hint);hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);hint.offset_left=-560;hint.offset_right=560;hint.offset_top=-215;hint.offset_bottom=-160;hint.hide()
	hud_summary=Label.new();hud_summary.position=Vector2(26,242);hud_summary.add_theme_font_size_override("font_size",15);hud_summary.add_theme_constant_override("outline_size",5);hud.add_child(hud_summary)
	sync()
func panel(zone:String,p:Vector3,rotation:float,heading:String,ids:Array,cols:int=3)->Node3D:
	var plate:=model.node(self,p);plate.rotation.y=rotation
	var width:=cols*.225+.06
	var rows:=ceili(float(ids.size())/cols)
	var height:=.26+rows*.142
	model.box(plate,Vector3.ZERO,Vector3(width,height,.075),"blue")
	model.box(plate,Vector3(0,height*.5-.07,.043),Vector3(width-.035,.115,.012),"dark")
	model.text_plate(plate,Vector3(0,height*.5-.039,.053),heading,24,.0013)
	screens[zone]=model.text_plate(plate,Vector3(0,height*.5-.092,.053),"",22,.0012)
	for j in ids.size():
		var id:String=ids[j];var at:=Vector3((j%cols-(cols-1)*.5)*.225,height*.5-.20-floori(float(j)/cols)*.142,.052)
		model.cylinder(plate,at,.026,.027,"red" if id in ["stop","scrap"] else "steel",Vector3(PI/2,0,0),24)
		model.text_plate(plate,at+Vector3(0,-.045,.012),LABELS[id],20,.00115)
		targets[zone+":"+id]=model.target(plate,"prod:"+zone+":"+id,at+Vector3(0,0,.026),Vector3(.19,.084,.055))
	return plate
func build_manual(hall:Node3D)->void:
	# Existing vessel and supporting frame; add sight glass and nozzle above form.
	for obj in hall.get_children():
		if str(obj.name).begins_with("Liquid placeholder"):obj.hide()
	model.cylinder(self,Vector3(4.75,1.30,-3.45),.23,.015,"poly")
	model.box(self,Vector3(5.15,1.4,-3.45),Vector3(.06,.48,.06),"steel")
	model.cylinder(self,Vector3(5.42,1.33,-3.45),.024,.33,"steel",Vector3(0,0,PI/2))
	model.cylinder(self,Vector3(5.53,1.26,-3.45),.025,.18,"steel")
	fill_mesh=model.ring(self,Vector3(5.50,1.082,-3.45),.0625,.045,.02,"poly")
	pour_stream=model.cylinder(self,Vector3(5.53,1.13,-3.45),.006,.082,"poly")
	pour_ripple=model.ring(self,Vector3(5.53,1.095,-3.45),.014,.011,.002,"poly")
	panel("manual",Vector3(4.75,1.64,-2.88),0.,"РУЧНАЯ ЗАЛИВКА",["check","material","prepare","dose","finish"],3)
func build_auto()->void:
	panel("auto",Vector3(5.12,1.48,-22.2),-PI/2,"АВТОМАТИЧЕСКАЯ",["check","material","auto"],2)
	auto_piece=model.node(self,Vector3(5.18,1.08,-22.2))
	model.ring(auto_piece,Vector3.ZERO,.10,.045,.07,"steel",Vector3(0,0,PI/2))
	auto_ram=model.node(auto_piece,Vector3(0,.27,0));model.cylinder(auto_ram,Vector3.ZERO,.035,.25,"steel")
	model.cylinder(auto_ram,Vector3(0,-.13,0),.065,.025,"steel")
func build_oven(hall:Node3D,i:int)->void:
	var z:float=-1.55-i*1.85
	# Hollow cabinet with new west-facing door. Existing outer collider remains.
	var suffix="" if i==0 else ".001"
	for obj in hall.get_children():
		if str(obj.name) in ["Thermal oven body"+suffix,"Thermal oven door"+suffix,"Thermal oven window"+suffix,"Oven handle"+suffix]:obj.hide()
	for y in [.12,1.23]:model.box(self,Vector3(7.84,y,z),Vector3(.90,.20,1.0),"paint")
	for dz in [-.45,.45]:model.box(self,Vector3(7.84,.68,z+dz),Vector3(.90,.98,.10),"paint")
	model.box(self,Vector3(8.24,.68,z),Vector3(.10,.98,.9),"paint")
	for y in [.35,.58,.81]:model.box(self,Vector3(7.84,y,z),Vector3(.72,.035,.80),"steel")
	var d:=model.node(self,Vector3(7.42,.69,z-.44))
	model.box(d,Vector3(0,0,.42),Vector3(.09,.91,.84),"blue")
	model.box(d,Vector3(-.052,0,.42),Vector3(.02,.57,.45),"dark")
	model.cylinder(d,Vector3(-.12,0,.72),.025,.32,"steel")
	model.body(d,Vector3(0,0,.42),Vector3(.09,.91,.84))
	oven_door.append(d)
	var w:=model.node(self,Vector3(7.75,.65,z))
	model.ring(w,Vector3.ZERO,.12,.065,.09,"steel")
	model.ring(w,Vector3(0,.01,0),.082,.04,.05,"poly")
	oven_piece.append(w)
	var light:=OmniLight3D.new();light.position=Vector3(7.75,1.01,z);light.omni_range=.8;light.light_color=Color("f4d0a5");light.light_energy=0.;add_child(light);oven_light.append(light)
	panel("oven%d"%i,Vector3(7.32,1.55,z),-PI/2,"ПЕЧЬ 0%d"%(i+1),["check","door","load","start","stop","unload"],3)
func build_extra_oven(hall:Node3D,i:int,p:Vector3,size:Vector3,rot:float)->void:
	var suffix:=".00%d"%i
	for obj in hall.get_children():
		if str(obj.name) in ["Thermal oven body"+suffix,"Thermal oven door"+suffix,"Thermal oven window"+suffix,"Oven handle"+suffix]:obj.hide()
	var shell:=model.node(self,p);shell.rotation.y=rot
	var width:float=size.z if i==2 else size.x
	var depth:float=size.x if i==2 else size.z
	for y in [.10,size.y-.10]:model.box(shell,Vector3(0,y,0),Vector3(width,.20,depth),"paint")
	for x in [-width*.5+.055,width*.5-.055]:model.box(shell,Vector3(x,size.y*.5,0),Vector3(.11,size.y-.2,depth),"paint")
	model.box(shell,Vector3(0,size.y*.5,-depth*.5+.05),Vector3(width-.12,size.y-.2,.10),"paint")
	for h in [.28,.52,.76]:model.box(shell,Vector3(0,size.y*h,0),Vector3(width-.22,.035,depth-.14),"steel")
	var door:=model.node(shell,Vector3(-width*.5+.06,size.y*.50,depth*.5-.055))
	model.box(door,Vector3((width-.12)*.5,0,0),Vector3(width-.12,size.y-.36,.09),"blue")
	model.box(door,Vector3((width-.12)*.5,.1,.052),Vector3(width*.65,size.y*.50,.016),"dark")
	model.cylinder(door,Vector3(width-.22,0,.10),.027,.42,"steel")
	model.body(door,Vector3((width-.12)*.5,0,0),Vector3(width-.12,size.y-.36,.09));oven_door.append(door)
	var work:=model.node(shell,Vector3(0,size.y*.28+.065,0));model.ring(work,Vector3.ZERO,.14,.065,.09,"steel");model.ring(work,Vector3(0,.01,0),.19,.12,.07,"poly");oven_piece.append(work)
	var l:=OmniLight3D.new();l.position=Vector3(0,size.y*.83,0);l.omni_range=1.5;l.light_color=Color("f4d0a5");l.light_energy=0.;shell.add_child(l);oven_light.append(l)
	var panel_pos:Vector3=p+Vector3(0,size.y+.15,depth*.5+.10).rotated(Vector3.UP,rot)
	if i==3:panel_pos=p+Vector3(.76,1.52,depth*.5+.10)
	panel("oven%d"%i,panel_pos,rot,"СРЕДНЯЯ ПЕЧЬ" if i==2 else "БОЛЬШАЯ ПЕЧЬ",["check","door","load","start","stop","unload"],3)
func build_air()->void:
	panel("air",Vector3(2.35,1.35,-33.95),0.,"ВОЗДУШНАЯ СЕТЬ",["check","on","vent"],3)
func build_press(hall:Node3D)->void:
	for obj in hall.get_children():
		if str(obj.name) in ["Press ram","Hub on press"]:obj.hide()
	ram=model.node(self,Vector3(4.2,1.49,-32.1));model.cylinder(ram,Vector3.ZERO,.055,.40,"steel")
	press_piece=model.node(self,Vector3(4.2,1.13,-32.1))
	model.ring(press_piece,Vector3.ZERO,.10,.045,.065,"poly")
	model.ring(press_piece,Vector3.ZERO,.048,.025,.073,"steel")
	for i in 2:press_bearings.append(model.ring(press_piece,Vector3(0,-.028+i*.056,0),.030,.015,.013,"steel"))
	panel("press",Vector3(4.2,1.72,-31.61),0.,"ПНЕВМАТИЧЕСКИЙ ПРЕСС",["check","bearing","align","start","stop"],3)
func build_assembly()->void:
	panel("assembly",Vector3(5.1,1.62,-28.71),0.,"СБОРКА / ОТК",["check","bushing_type","bush","support","coat","assemble","measure","rework","scrap"],3)
	for i in 2:
		var w:=model.node(self,Vector3(4.55+i*.80,.87,-28.95))
		model.ring(w,Vector3.ZERO,.10,.044,.055,"poly")
		model.ring(w,Vector3.ZERO,.044,.016,.06,"steel")
		assembly_bushes.append(model.ring(w,Vector3.ZERO,.016,.009,.075,"bronze"))
		assembly_pieces.append(w)
		var b:=model.node(w,Vector3(0,.075,0))
		model.box(b,Vector3(0,0,0),Vector3(.18,.028,.14),"steel")
		for x in [-.065,.065]:model.box(b,Vector3(x,-.045,0),Vector3(.025,.10,.10),"steel")
		brackets.append(b)
		var pivot:=model.node(b,Vector3(0,.026,0))
		model.cylinder(pivot,Vector3.ZERO,.056,.025,"steel")
		model.box(pivot,Vector3(0,.024,0),Vector3(.16,.018,.12),"steel")
		pivots.append(pivot)
		var brake:=model.node(b,Vector3(.09,-.015,.035))
		model.box(brake,Vector3.ZERO,Vector3(.11,.017,.05),"blue")
		brakes.append(brake)
	# Original caliper geometry, sliding jaw responds to inspection measurement.
	var c:=model.node(self,Vector3(5.38,.88,-29.65))
	model.box(c,Vector3.ZERO,Vector3(.25,.023,.034),"steel")
	model.box(c,Vector3(-.112,0,.045),Vector3(.022,.023,.09),"steel")
	for i in 22:model.box(c,Vector3(-.105+i*.01,.014,0),Vector3(.0015,.003,.013),"dark")
	caliper_jaw=model.node(c,Vector3(.03,0,0))
	model.box(caliper_jaw,Vector3.ZERO,Vector3(.035,.035,.048),"steel")
	model.box(caliper_jaw,Vector3(0,0,.045),Vector3(.022,.023,.09),"steel")
	label_plate=model.text_plate(self,Vector3(5.90,1.04,-28.68),"",24,.0014)
func build_dispatch()->void:
	panel("dispatch",Vector3(-5.5,1.57,-2.50),PI,"ГОТОВАЯ ПРОДУКЦИЯ",["check","pack","label","ship"],2)
	for i in 2:
		var b:=model.node(self,Vector3(-6.48+i*.63,.86,-2.52))
		model.box(b,Vector3.ZERO,Vector3(.53,.32,.38),"cardboard")
		model.box(b,Vector3(0,.163,0),Vector3(.065,.004,.38),"paper")
		model.box(b,Vector3(0,0,-.192),Vector3(.065,.32,.004),"paper")
		var l:=model.text_plate(b,Vector3(.0,0,-.195),"",22,.0012,true);l.rotation.y=PI
		cartons.append(b);carton_labels.append(l)
func build_stacker()->void:
	# Compact powered stacker on a short marked warehouse bay; collision-checked guided transport.
	stacker=CharacterBody3D.new();stacker.collision_layer=8;stacker.collision_mask=1|4|8;add_child(stacker);stacker.position=stack_source
	var col:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(.65,1.9,.65);col.shape=sh;col.position.y=.96;stacker.add_child(col)
	cargo_collision=CollisionShape3D.new();var cargo_shape:=BoxShape3D.new();cargo_shape.size=Vector3(.58,.34,.66);cargo_collision.shape=cargo_shape;cargo_collision.position=Vector3(0,.20,-.55);cargo_collision.disabled=true;stacker.add_child(cargo_collision)
	model.box(stacker,Vector3(0,.20,0),Vector3(.65,.37,.65),"blue")
	for x in [-.24,.24]:
		model.box(stacker,Vector3(x,.99,-.17),Vector3(.09,1.62,.10),"steel")
		model.cylinder(stacker,Vector3(x,.12,.28),.11,.07,"rubber",Vector3(0,0,PI/2))
	model.box(stacker,Vector3(0,1.78,-.17),Vector3(.57,.09,.11),"dark")
	forks=model.node(stacker,Vector3(0,.10,-.18))
	for x in [-.19,.19]:model.box(forks,Vector3(x,0,-.28),Vector3(.085,.055,.68),"steel")
	model.box(forks,Vector3(0,.045,0),Vector3(.49,.16,.08),"dark")
	pallet=model.node(self,stack_source+Vector3(0,.18,-.55))
	for x in [-.22,0.,.22]:model.box(pallet,Vector3(x,-.055,0),Vector3(.15,.08,.54),"wood")
	model.box(pallet,Vector3(0,.10,0),Vector3(.56,.22,.46),"cardboard")
	panel("stack",Vector3(24.05,1.36,-26.55),-PI/2,"ШТАБЕЛЁР / УЧЕБНЫЙ",["take","raise","lower","move","drop"],2)
func ray()->String:
	var p:Vector3=game.camera.global_position;var q:=PhysicsRayQueryParameters3D.create(p,p-game.camera.global_transform.basis.z*2.35,15,[game.player.get_rid()]);q.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider.has_meta("target"):return ""
	var id:=str(hit.collider.get_meta("target"));return id.trim_prefix("prod:") if id.begins_with("prod:") else ""
func input_action(action:String)->bool:
	if action!="interact":return false
	var id:=ray()
	if id.is_empty():return false
	if game.handling.owns_hands() or not game.practice.state.held().is_empty() or game.forms.state.held!=0:
		game.notify_player("Освободи руки");return true
	operate(id);return true
func warn(message:String)->bool:
	last_message=message;game.notify_player(message);return false
func ppe(zone:String)->bool:
	if not game.helmet:return warn("Надень каску")
	for k in REQUIRED.get(zone,[]):
		if not state.get(k):return warn("СИЗ: "+{"glasses":"надень очки","gloves":"надень перчатки","shield":"надень лицевой щиток"}[k])
	return true
func operate(id:String,automated:bool=false)->bool:
	if not targets.has(id):return false
	var pair:=id.split(":");var zone:=pair[0];var verb:=pair[1]
	if zone=="stack":return stack_action(verb)
	if is_instance_valid(game.upgrades) and verb in ["start","auto","prepare","assemble","on","pack"] and not game.upgrades.state.can_work(zone) and not (zone=="air" and state.compressor):return warn("Пост требует технического обслуживания")
	if is_instance_valid(game.facility) and not game.facility.state.power and verb in ["start","auto","on"]:return warn("Нет питания")
	if zone in ["oven0","oven1"] and verb=="load" and game.catalog.product().diameter>125:return warn("Крупное изделие: средняя или большая печь")
	if zone=="oven2" and verb=="load" and game.catalog.product().diameter>160:return warn("Нужна большая печь")
	if verb=="check":
		if not ppe(zone):return false
		if not state.check_machine(zone):return warn("Осмотр только после остановки цикла")
		game.session.emit_event("safety","Осмотр поста: "+zone);game.notify_player("Пост осмотрен");return true
	if game.step!=STAGES[zone] and not (zone=="air" and game.step==6) and not (zone.begins_with("oven") and verb=="door" and game.step>=5 and state.ovens[int(zone.right(1))].unit<0):return warn("Этот пост не соответствует этапу текущего заказа")
	if verb!="stop":
		if not ppe(zone):return false
		if zone not in state.checked_stations:return warn("Сначала осмотр поста")
	var ok:=false
	match zone:
		"manual","auto":
			ok=state.cast_action(verb,game.catalog.material_id,game.forms.matches_order())
			if not ok:
				if not game.forms.matches_order():return warn("Установи форму Ø%d мм"%game.catalog.product().diameter)
				if state.selected_material!=game.catalog.material_id:return warn("Нужен материал: "+game.catalog.material().name)
				if verb=="auto" and not state.auto_unlocked():return warn("Автоцикл открывается после первой отгрузки")
				return warn("Проверь подготовку, дозу и состояние цикла")
		"oven0","oven1","oven2","oven3":
			ok=state.oven_action(int(zone.right(1)),verb)
			if not ok:return warn("Проверь дверцу, загрузку и окончание цикла")
		"air":
			ok=state.air_action(verb)
		"press":
			ok=state.press_action(verb,game.catalog.hub().bearing)
			if not ok:return warn("Проверь тип подшипника, воздух, наличие заготовки")
		"assembly":
			var support:String=game.catalog.product().support
			var require_brackets:bool=game.career.state.active and game.probation.qualified() and support!="без кронштейна"
			if verb=="assemble" and require_brackets and (game.metal.state.brackets!=2 or game.metal.state.bracket_type!=support):return warn("Изготовь два кронштейна на металлических постах")
			ok=state.assembly_action(verb,game.catalog.hub().bushing,support)
			if ok and verb=="assemble" and require_brackets and state.all_flag("assembled"):game.metal.state.consume_brackets(support)
			if not ok:
				if verb=="bush" and state.selected_bushing!=game.catalog.hub().bushing:return warn("Нужна втулка "+game.catalog.bushing().name)
				if verb=="assemble" and state.selected_support!=game.catalog.product().support:return warn("Выбери: "+game.catalog.product().support)
				return warn("Проверь комплектующие и результат контроля. Гальваника после двух отгрузок для опор.")
			if verb=="scrap":
				game.step=3;game.session.emit_event("quality","Партия списана, повтор заливки")
			if verb=="rework":game.session.emit_event("quality","Дефект исправлен, нужен повторный контроль")
		"dispatch":
			ok=state.dispatch_action(verb)
			if not ok:return warn("Только годная партия: упаковка, этикетка, затем отгрузка")
			if verb=="ship":game.complete_step()
	if ok:
		if is_instance_valid(game.upgrades) and verb in ["start","auto","finish","assemble","on","ship"]:game.upgrades.state.operation(zone)
		if not automated:game.practice.rig.gesture("button",targets[id].global_position)
		game.notify_player(LABELS[verb])
		game.session.emit_event("production",LABELS[verb]+" / "+zone)
		advance_if_ready();sync()
	return ok
func advance_if_ready()->void:
	match game.step:
		3:
			if state.all_flag("cast"):game.complete_step()
		4:
			if state.all_flag("demold"):game.complete_step()
		5:
			if state.air>=85.:game.complete_step()
		6:
			if state.all_bearings():game.complete_step()
		7:
			if state.quality_ok():game.complete_step()
func stack_action(id:String)->bool:
	if not game.helmet or not state.gloves:return warn("Штабелёр: каска и перчатки")
	if stack_motion>0.:return warn("Дождись остановки")
	match id:
		"take":
			if state.stack_load or state.stack_delivered or state.stack_dock!=0. or state.stack_lift!=0.:return warn("Подведи вилы к грузу")
			state.stack_load=true
		"raise":
			if not state.stack_load or state.stack_lift>=1.:return warn("Нет груза или вилы подняты")
			state.stack_lift=1.
		"lower":
			if not state.stack_load or state.stack_lift<=0.:return warn("Вилы уже опущены")
			state.stack_lift=0.
		"move":
			if not state.stack_load or state.stack_lift!=1.:return warn("Сначала подними груз")
			stack_goal=1. if state.stack_dock<1. else 0.;stack_motion=1.
		"drop":
			if not state.stack_load or state.stack_dock!=1. or state.stack_lift!=0.:return warn("Опусти груз в зоне приёмки")
			state.stack_load=false;state.stack_delivered=true;game.session.emit_event("logistics","Груз перемещён штабелёром")
		_:return false
	sync();return true
func tick(dt:float)->void:
	state.tick(dt,game.upgrades.state.speed("auto") if is_instance_valid(game.upgrades) else 1.,game.upgrades.state.speed("oven") if is_instance_valid(game.upgrades) else 1.,game.upgrades.state.speed("press") if is_instance_valid(game.upgrades) else 1.)
	if stack_motion>0:
		var dest:=stack_source.lerp(stack_dest,stack_goal)
		var motion:Vector3=(dest-stacker.position).limit_length(dt*.65)
		if stacker.move_and_collide(motion)!=null:stack_motion=0.;game.notify_player("Штабелёр: препятствие")
		state.stack_dock=clampf((stacker.position.z-stack_source.z)/(stack_dest.z-stack_source.z),0.,1.)
		if stacker.position.distance_to(dest)<.01:state.stack_dock=stack_goal;stack_motion=0.
	advance_if_ready();sync()
	focus=ray();hint.visible=not focus.is_empty()
	hint.text=game.settings.key_name("interact")+"  ·  "+LABELS.get(focus.get_slice(":",1),"") if hint.visible else ""
func sync()->void:
	var c=game.catalog;var p:Dictionary=c.product()
	var i:=state.next_index("cast")
	var ratio:float=0. if i<0 else state.units[i].fill/100.0
	var eased_ratio:=clampf(ratio-state.pour_remaining/.55*.25,0.,1.25)
	fill_mesh.visible=ratio>0.;fill_mesh.scale=Vector3(p.diameter/125.,maxf(.015,minf(1.,eased_ratio)),p.diameter/125.)
	fill_mesh.position.y=1.077+.01*minf(1.,eased_ratio)
	pour_stream.visible=state.pour_remaining>0. and state.prepared and (not is_instance_valid(game.facility) or game.facility.state.power)
	pour_stream.scale.x=.75+.25*smoothstep(0.,.12,state.pour_remaining);pour_stream.scale.z=pour_stream.scale.x
	pour_ripple.visible=pour_stream.visible and not game.settings.reduced_motion
	pour_ripple.scale=Vector3.ONE*(1.+(.55-state.pour_remaining)*1.8)
	pour_ripple.position.y=fill_mesh.position.y+.012
	auto_piece.visible=state.auto_time>0.
	var auto_t:=1.-state.auto_time/3.
	auto_ram.position.y=.27-.12*smoothstep(0.,.22,auto_t)*(1.-smoothstep(.75,1.,auto_t))
	screens.manual.text="%s | %d%%  %d/2"%[MATERIAL_SHORT[state.selected_material],roundi(ratio*100),2 if i<0 else i]
	screens.auto.text="ЗАКРЫТО" if not state.auto_unlocked() else ("%s · %.1f"%[MATERIAL_SHORT[state.selected_material],state.auto_time])
	for n in State.OVEN_COUNT:
		var o:Dictionary=state.ovens[n];oven_door[n].rotation.y=-1.45 if o.door else 0.
		oven_piece[n].visible=o.unit>=0;oven_piece[n].scale=Vector3.ONE*p.diameter/200.
		oven_light[n].light_energy=(1.0+.45*smoothstep(0.,2.,o.time)) if o.running and (not is_instance_valid(game.facility) or game.facility.state.power) else 0.
		screens["oven%d"%n].text="%.1f с"%o.time if o.running else ("ГОТОВО" if o.unit>=0 and state.units[o.unit].heated else ("ЗАГРУЖЕНО" if o.unit>=0 else "ПУСТО"))
	screens.air.text="%d / 100  %s"%[roundi(state.air),"ВКЛ" if state.compressor else "ВЫКЛ"]
	var press_t:=1.-state.press_time/State.PRESS_SECONDS
	ram.position.y=1.49-.22*smoothstep(0.,.30,press_t)*(1.-smoothstep(.68,1.,press_t))
	var idx:=state.press_target()
	press_piece.visible=game.step==6;press_piece.scale=Vector3.ONE*p.diameter/200.
	for n in 2:press_bearings[n].visible=idx>=0 and state.units[idx].bearings>n
	screens.press.text="%s  %d/4  A:%d"%[state.selected_bearing,state.units[0].bearings+state.units[1].bearings,roundi(state.air)]
	for n in 2:
		var u:Dictionary=state.units[n];assembly_pieces[n].visible=game.step>=7 and not state.packed;assembly_pieces[n].scale=Vector3.ONE*p.diameter/200.
		assembly_bushes[n].visible=u.bush;brackets[n].visible=u.assembled and p.support!="без кронштейна"
		pivots[n].visible=p.support.begins_with("поворотный");brakes[n].visible=p.support.ends_with("тормозом")
	var checked:=0;var fault:=""
	for u in state.units:
		if u.checked:checked+=1;fault=u.defect if u.defect!="" else fault
	var size:int=p.diameter+(2 if fault=="flash" else (-3 if fault=="underfill" else 0))
	caliper_jaw.position.x=clampf(size*.001-.112,-.03,.112)
	label_plate.text=("Ø %d мм · "%size+("ГОДНО" if fault=="" else {"flash":"наплыв","underfill":"недолив","misaligned":"перекос"}[fault])) if checked>0 else "Измерение ожидается"
	screens.assembly.text="%s · %s · ОТК %d/2"%[state.selected_bushing,SUPPORT_SHORT[state.selected_support],checked]
	for n in 2:
		cartons[n].visible=state.packed
		carton_labels[n].text=("WW-%03d/%d\n%s"%( [state.shipments+(0 if game.step==9 else 1),n+1,c.product_id.to_upper()])) if state.labelled else ""
	screens.dispatch.text="ПАРТИЯ %03d · %s"%[state.shipments+(0 if game.step==9 else 1),"ЭТИКЕТКА" if state.labelled else ("ТАРА" if state.packed else "ОЖИДАНИЕ")]
	if stack_motion==0.:stacker.position=stack_source.lerp(stack_dest,state.stack_dock)
	cargo_collision.disabled=not state.stack_load;cargo_collision.position.y=.20+.74*state.stack_lift
	forks.position.y=lerpf(forks.position.y,.10+.74*state.stack_lift,.25)
	pallet.position=(stacker.position+Vector3(0,forks.position.y+.08,-.55)) if state.stack_load else (stack_dest if state.stack_delivered else stack_source)+Vector3(0,.18,-.55)
	screens.stack.text="ГРУЗ ПЕРЕДАН" if state.stack_delivered else ("ГРУЗ / %.0f%%"%(state.stack_lift*100) if state.stack_load else "ПУСТО")
	hud_summary.text="СИЗ: очки %s · перчатки %s · щиток %s\n"%["✓" if state.glasses else "—","✓" if state.gloves else "—","✓" if state.shield else "—"]+"Партия 2 шт.   ·   Отгружено %d   ·   Исправлено %d   ·   Списано %d"%[state.shipments,state.rework_count,state.scrap_count]
func reset()->void:state.reset();stack_motion=0.;sync()
func new_batch()->void:state.new_batch();sync()
func restore(d:Dictionary)->void:state.restore(d);stack_motion=0.;sync()
