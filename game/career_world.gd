extends Node3D
const Lines=preload("res://crew_lines.gd")
var selected_speaker:=0
const STOPS=[
[Vector3(-3.13,0,-5.28)],
[Vector3(-4.75,0,-6.98),Vector3(-4.5,0,-10.5),Vector3(-5.5,0,-10.5),Vector3(-4.5,0,-7.)],
[Vector3(6.5,0,-27.65),Vector3(4.,0,-27.5),Vector3(5.,0,-28.)],
[Vector3(4.05,0,-5.72),Vector3(4.5,0,-4.5),Vector3(6.,0,-5.5)],
[Vector3(18.45,0,-8.8),Vector3(16.,0,-9.),Vector3(17.,0,-9.5)],
[Vector3(-6.3,0,-29.95),Vector3(-4.5,0,-30.),Vector3(-3.5,0,-28.5)],
[Vector3(-4.3,3.65,-31),Vector3(-5.5,3.65,-32.),Vector3(-3.5,3.65,-31.)],
[Vector3(5.8,0,7.8),Vector3(4.5,0,6.5),Vector3(3.,0,4.),Vector3(4.,0,6.)],
[Vector3(7.,0,7.8),Vector3(4.5,0,8.5),Vector3(2.,0,8.5),Vector3(3.,0,9.)]]
const State=preload("res://career_state.gd")
const Rig=preload("res://worker_rig.gd")
const Model=preload("res://practice_model.gd")
const Routing=preload("res://staff_routes.gd")
const Behavior=preload("res://staff_behavior.gd")
const JOBS=["mentor","lathe","assembly","casting","warehouse","weld","director","driver","driver"]
const PERSON_NAMES=["Сергей · мастер","Виктор · токарь","Илья · слесарь","Лена · заливщик","Павел · кладовщик","Роман · сварщик","Олег · директор","Артём · водитель","Никита · поставщик"]
const TRAITS=["спокойный","педантичный","общительный","внимательная","практичный","сдержанный","деловой","шутник","торопливый"]
const SKILLS=[5,5,4,5,4,5,5,3,3]
const BREAK_DEST=[Vector3(10.,0,-12.),Vector3(13.5,0,-13.5),Vector3(9.5,0,-13.5),Vector3(4.5,0,2.),Vector3(4.5,0,3.2),Vector3(4.5,0,5.4),Vector3(-4.3,3.65,-31.0),Vector3(5.5,0,6.5),Vector3(6.5,0,6.5)]
const COMMENTS=[
	["Сначала разберёмся в задаче, потом запустим станок.","Утром сверяем план, после обеда проверяем остатки."],
	["Проверяй размеры до запуска.","Не подгоняй размер на глаз. Сверь чертёж."],
	["Не спеши затягивать крепления.","Если деталь пошла криво, остановись и проверь посадку."],
	["Печь должна завершить цикл.","Проверь форму и маркировку материала."],
	["Комплект для стажёра на складе.","Не забудь отметить приход, иначе остатки не сойдутся."],
	["Сначала осмотр поста и защитный щиток.","После сборки передай кронштейн на зачистку."],
	["Сроки и качество важнее красивого отчёта.","Согласуй закупку с мастером, потом оформляй заказ."],
	["На КПП опять очередь. Хорошо, что приехал раньше.","Не загромождайте разгрузку, скоро машина."],
	["Сверим количество мест по накладной.","Если не хватает материала, сообщи мастеру."]]
const BREAK_LINES=["Кофе сегодня хороший, наконец-то.","На обеде никто не работает спринтами.","Вчера смену закрыли вовремя, редкость.","Кто забрал мой маркер?","После перерыва сверим остатки.","Вечером расскажу историю про старый цех.","Надо заказать воду для участка.","На проходной опять обсуждали дорогу.","Завтра привезут следующую партию."]
const HOME=[Vector3(-3.13,0,-5.28),Vector3(-4.75,0,-6.98),Vector3(6.5,0,-27.65),Vector3(4.05,0,-5.72),Vector3(18.45,0,-8.8),Vector3(-6.3,0,-29.95),Vector3(-4.3,3.65,-31),Vector3(5.8,0,7.8),Vector3(7.0,0,7.8)]
const PATROL=[Vector3.ZERO,Vector3.ZERO,Vector3(1.05,0,0),Vector3(0,0,.82),Vector3(1.5,0,0),Vector3(0,0,.4),Vector3.ZERO,Vector3(.4,0,0),Vector3(0,0,-.4)]
const SIGNS={"metal":Vector3(-2.0,1.35,-7.2),"casting":Vector3(2.42,1.35,-4.4),"assembly":Vector3(3.0,1.35,-27.5),"warehouse":Vector3(14.8,1.35,-14.0)}
var state:=State.new()
var geo:=Model.new()
var game:Node
var workers:Array=[]
var targets:Dictionary={}
var kit_mesh:Node3D
var kit_held:Node3D
var locker:Node3D
var locker_kit:Node3D
var barrier:Node3D
var gate_body:StaticBody3D
var mission_hud:Label
var focus_hud:Label
var clock:=0.
var talking:=0.
var ambient_wait:=8.
var conversation:Dictionary={}
var conversation_count:=0
var mentor:CharacterBody3D
var locker_open:=false
func setup(owner:Node,hud:CanvasLayer)->void:
	game=owner;add_child(geo);geo.setup()
	geo.material("navy","283748",.08,.7);geo.material("cream","e2d9c9",.0,.8);geo.material("asphalt","4e5159",0.,.95)
	geo.material("bronze","ae865f",.2,.7);geo.material("glass","9db0ba",.1,.2)
	geo.material("card","b0926c",0.,.84);geo.material("paper_card","ede4d3",0.,.9)
	build_yard();build_locker();build_signs();build_kit()
	for i in HOME.size():
		var body:=CharacterBody3D.new();body.collision_layer=1;body.collision_mask=1|4|8;body.position=HOME[i];add_child(body)
		var c:=CollisionShape3D.new();var sh:=CapsuleShape3D.new();sh.radius=.24;sh.height=1.72;c.shape=sh;c.position.y=.86;body.add_child(c)
		var rig:=Rig.new();body.add_child(rig);rig.setup(JOBS[i],[0,2,1,1,2,0,0,2,1][i],i)
		workers.append({"body":body,"rig":rig,"home":HOME[i],"leg":0,"wait":float(i)*.23+.3,"period":"","path":[],"stuck":0.,"talk":0.,"dialog":-1.,"skill":SKILLS[i],"intent":"","goal":HOME[i],"retry":float(i)*.08,"blocked":false,"avoid_dynamic":false,"station":"","activity":"idle","peer":-1,"line_seq":0})
		game.people.append(body)
		if i==0:
			mentor=body
			targets.mentor=geo.target(body,"career:mentor",Vector3(0,1.15,0),Vector3(.65,1.10,.65))
		else:
			body.rotation.y=-PI*.5 if i==1 else PI*.5
			targets["worker%d"%i]=geo.target(body,"career:worker%d"%i,Vector3(0,1.15,0),Vector3(.65,1.10,.65))
	mission_hud=Label.new();mission_hud.position=Vector2(26,306);mission_hud.add_theme_font_size_override("font_size",19);mission_hud.add_theme_constant_override("outline_size",6);hud.add_child(mission_hud)
	focus_hud=Label.new();focus_hud.add_theme_font_size_override("font_size",18);focus_hud.add_theme_constant_override("outline_size",6);focus_hud.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;hud.add_child(focus_hud);focus_hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);focus_hud.offset_left=-560;focus_hud.offset_right=560;focus_hud.offset_top=-275;focus_hud.offset_bottom=-235
	sync()
func block(p:Vector3,s:Vector3,mat:String)->void:
	geo.box(self,p,s,mat);geo.body(self,p,s)
func mark(id:String,text:String,p:Vector3,rot:float=0.)->void:
	var n:=geo.node(self,p);n.rotation.y=rot
	geo.box(n,Vector3.ZERO,Vector3(.95,.33,.045),"navy")
	geo.box(n,Vector3(0,-p.y*.5,0),Vector3(.065,p.y,.055),"navy")
	geo.box(n,Vector3(0,-p.y+.023,0),Vector3(.24,.046,.16),"dark")
	geo.box(n,Vector3(-.44,0,.024),Vector3(.065,.33,.007),"red")
	geo.text_plate(n,Vector3(.028,0,.032),text,48,.00175)
	var pin:=geo.node(n,Vector3(0,.256,0));pin.name="ReadMarker"
	geo.box(pin,Vector3.ZERO,Vector3(.47,.118,.032),"red")
	geo.text_plate(pin,Vector3(0,0,.021),"ОСМОТР",30,.0021)
	targets[id]=geo.target(n,"career:"+id,Vector3(0,0,.045),Vector3(.95,.36,.15))
func build_yard()->void:
	block(Vector3(0,-.13,5.3),Vector3(18,.26,10.6),"asphalt")
	for x in [-8.85,8.85]:block(Vector3(x,.65,5.3),Vector3(.12,1.3,10.6),"navy")
	for x in [-7.3,7.3]:block(Vector3(x,.65,10.5),Vector3(3.0,1.3,.12),"navy")
	for z in range(1,10):
		geo.box(self,Vector3(1.25,.006,z),Vector3(.05,.01,.55),"cream")
	# Booth faces clear pedestrian lane. Original workshop entrance remains unobstructed.
	for z in [3.8,6.4]:block(Vector3(-3.4,1.25,z),Vector3(2.6,2.50,.12),"navy")
	block(Vector3(-4.65,1.25,5.1),Vector3(.12,2.5,2.6),"navy")
	block(Vector3(-3.4,2.55,5.1),Vector3(2.8,.18,2.8),"cream")
	block(Vector3(-2.14,.47,5.1),Vector3(.12,.94,2.6),"navy")
	block(Vector3(-2.14,2.13,5.1),Vector3(.12,.74,2.6),"navy")
	var kiosk:=geo.node(self,Vector3(-2.05,1.32,5.1));kiosk.rotation.y=PI/2
	geo.box(kiosk,Vector3.ZERO,Vector3(.72,.40,.08),"navy")
	geo.text_plate(kiosk,Vector3(0,.037,.05),"ПРОПУСК",36,.0021)
	geo.box(kiosk,Vector3(0,-.096,.055),Vector3(.31,.041,.013),"dark")
	geo.box(kiosk,Vector3(0,-.099,.071),Vector3(.128,.009,.057),"paper_card")
	geo.box(kiosk,Vector3(0,-.28,.045),Vector3(2.42,.061,.24),"steel")
	for side in [-1,1]:
		geo.box(kiosk,Vector3(side*.51,.03,-.01),Vector3(.036,.83,.052),"cream")
		for y in [-.19,.19]:geo.cylinder(kiosk,Vector3(side*.329,y,.043),.008,.009,"steel",Vector3(PI/2,0,0),8)
	geo.box(kiosk,Vector3(0,.86,.06),Vector3(2.66,.35,.08),"red")
	geo.text_plate(kiosk,Vector3(0,.86,.112),"ПРОХОДНАЯ",58,.0032)
	geo.box(kiosk,Vector3(0,1.12,.19),Vector3(2.78,.075,.52),"navy")
	geo.box(kiosk,Vector3(0,1.078,.25),Vector3(1.45,.018,.095),"white")
	for j in 3:
		geo.box(kiosk,Vector3(-.84,-.235+j*.012,.025),Vector3(.26,.012,.155),"paper_card",Vector3(0,.06*j,0))
	geo.cylinder(kiosk,Vector3(.82,-.191,.046),.042,.108,"red")
	geo.ring(kiosk,Vector3(.872,-.189,.046),.029,.021,.01,"red",Vector3(PI/2,0,0))
	targets.gate=geo.target(kiosk,"career:gate",Vector3(0,0,.08),Vector3(.75,.42,.18))
	barrier=geo.node(self,Vector3(-1.6,.98,.85))
	geo.box(barrier,Vector3(1.6,0,0),Vector3(3.2,.11,.08),"cream")
	for i in 5:geo.box(barrier,Vector3(.32+float(i)*.62,0,.046),Vector3(.20,.11,.01),"red")
	gate_body=geo.body(self,Vector3(0,.98,.85),Vector3(3.2,.15,.1))
	geo.box(self,Vector3(-1.64,.52,.85),Vector3(.20,1.04,.20),"navy")
	var wall:=geo.node(self,Vector3(0,3.15,.12))
	geo.box(wall,Vector3.ZERO,Vector3(3.4,.62,.12),"navy")
	geo.text_plate(wall,Vector3(0,.01,.068),"WHEEL WORKS",44,.0025)
	geo.text_plate(wall,Vector3(0,-.19,.068),"ПРОИЗВОДСТВО КОЛЁСНЫХ ОПОР",26,.00135)
func build_locker()->void:
	# Facing the aisle in the existing changing room, not in doorway.
	var shell:=geo.node(self,Vector3(13.05,1.10,-18.22))
	geo.box(shell,Vector3(0,0,-.045),Vector3(.44,1.76,.08),"dark")
	for x in [-.21,.21]:geo.box(shell,Vector3(x,0,.03),Vector3(.025,1.76,.16),"blue")
	for y in [-.86,.13,.86]:geo.box(shell,Vector3(0,y,.03),Vector3(.44,.035,.16),"blue")
	locker_kit=geo.node(shell,Vector3(0,.35,.03))
	var hat:=SphereMesh.new();hat.radius=.11;hat.height=.14
	geo.mesh(locker_kit,hat,Vector3(0,.07,0),"bronze")
	geo.box(locker_kit,Vector3(0,.025,.02),Vector3(.25,.023,.20),"bronze")
	geo.box(locker_kit,Vector3(0,-.53,0),Vector3(.28,.11,.13),"fabric")
	locker=geo.node(self,Vector3(12.83,1.1,-18.12))
	geo.box(locker,Vector3(.22,0,0),Vector3(.44,1.77,.04),"blue")
	for y in [.49,.54,.59]:geo.box(locker,Vector3(.22,y,.024),Vector3(.26,.012,.008),"dark")
	geo.box(locker,Vector3(.36,-.04,.04),Vector3(.026,.13,.025),"steel")
	geo.text_plate(locker,Vector3(.22,.72,.025),"01",28,.0014)
	targets.locker=geo.target(locker,"career:locker",Vector3(.22,0,.06),Vector3(.46,1.76,.14))
	# Notice board and full kit displayed on locker front, separate from existing bench.
	geo.box(self,Vector3(12.9,1.76,-17.32),Vector3(.78,.44,.03),"cream")
	geo.text_plate(self,Vector3(12.9,1.76,-17.30),"РАЗДЕВАЛКА",26,.0012,true)
func build_signs()->void:
	mark("metal","МЕТАЛЛ  ←",SIGNS.metal)
	mark("casting","ЗАЛИВКА  →",SIGNS.casting,-PI/2)
	mark("assembly","СБОРКА  →",SIGNS.assembly,-PI/2)
	mark("warehouse","СКЛАД  →",SIGNS.warehouse,PI)
func build_kit()->void:
	var source:=Vector3(22.7,.64,-17.4)
	kit_mesh=geo.node(self,source)
	geo.box(kit_mesh,Vector3.ZERO,Vector3(.38,.25,.30),"card")
	geo.box(kit_mesh,Vector3(0,.128,0),Vector3(.06,.005,.30),"cream")
	geo.text_plate(kit_mesh,Vector3(0,0,.154),"УЧЕБНЫЙ",23,.0012,true)
	targets.kit=geo.target(kit_mesh,"career:kit",Vector3.ZERO,Vector3(.42,.30,.34))
	kit_held=geo.node(game.camera,Vector3(0,-.42,-.66))
	geo.box(kit_held,Vector3.ZERO,Vector3(.38,.25,.30),"card")
	geo.box(kit_held,Vector3(0,.128,0),Vector3(.06,.005,.30),"cream")
	mark("receive","КОМПЛЕКТ",Vector3(16.2,1.18,-25.5),PI/2)
func start(n:String,a:int)->bool:
	if not state.begin(n,a):return false
	game.helmet=false;game.production.state.glasses=false;game.production.state.gloves=false;game.production.state.shield=false
	game.player.position=Vector3(0,.04,8.2);game.player.velocity=Vector3.ZERO
	var view:Vector3=targets.gate.global_position-game.camera.global_position
	game.yaw=atan2(-view.x,-view.z);game.pitch=asin(view.normalized().y)
	game.player.rotation=Vector3(0,game.yaw,0);game.camera.rotation=Vector3(game.pitch,0,0)
	state.fine_base=game.fines;game.session.emit_event("mission","Первый день: "+n);sync();return true
func reset()->void:
	state.reset();clock=0.;talking=0.;locker_open=false;conversation={};conversation_count=0;ambient_wait=8.
	for w in workers:
		w.body.position=w.home;w.leg=0;w.wait=.4+float(workers.find(w))*.19;w.period="";w.path=[];w.stuck=0.;w.talk=0.;w.intent="";w.goal=w.home;w.retry=0.;w.blocked=false;w.avoid_dynamic=false;w.station="";w.activity="idle";w.peer=-1;w.line_seq=0;w.topic_0=0;w.topic_1=0;w.topic_2=0;w["anim_dt"]=0.;w["anim_mode"]="";w.rig.reset_motion()
	sync()
func ray()->String:
	var p:Vector3=game.camera.global_position
	var q:=PhysicsRayQueryParameters3D.create(p,p-game.camera.global_transform.basis.z*2.35,15,[game.player.get_rid()]);q.collide_with_areas=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider.has_meta("target"):return ""
	var id:=str(hit.collider.get_meta("target"))
	return id.trim_prefix("career:") if id.begins_with("career:") else ""
func advance_story()->void:
	var label:String=State.TASKS[state.mission][1]
	if state.finish():
		game.session.emit_event("mission","Выполнено: "+label);game.notify_player("Задание выполнено: "+label)
	sync()
func respond(i:int)->bool:
	if state.mission!=3 or game.player.position.distance_to(mentor.position)>2.6:return false
	var old:=state.mission
	var ok:=state.answer(i)
	if ok and old!=state.mission:game.session.emit_event("mission","Вводный инструктаж пройден")
	elif not ok:game.notify_player("Ответ неверный. Сергей объясняет правило; попробуй ещё раз.")
	sync();return ok
func operate(id:String)->bool:
	if not state.active:return false
	var m:=state.mission
	if id=="gate":
		if m==0:advance_story();game.notify_player("Пропуск выдан. Сергей ждёт в цехе.")
		elif m==7:
			if not state.settle(game.fines):return false
			game.probation.last_fines=game.fines;game.probation.last_pay_day=game.session.day();game.session.emit_event("career","Первая смена закрыта. Расчёт зачислен.");game.notify_player("Первая смена завершена!")
		elif m==8 and game.session.day()>0:
			var pay:int=game.probation.settle(game.session.day(),game.session.minute_of_day(),game.fines)
			if pay>=0:game.session.emit_event("career","Расчёт смены: %d ₽"%pay);game.notify_player("Расчёт смены: %d ₽"%pay)
			else:game.notify_player("Расчёт доступен после 16:00 в рабочий день, один раз за смену.")
		else:game.notify_player("КПП: пропуск действителен")
		if m==8 and game.probation.last_pay_day==game.session.day():game.menu.open_menu("gate_shift")
	elif id=="mentor":
		cancel_conversation();talking=3.
		if m==1:advance_story();game.speak("Сергей: Слышишь скрип? Это Паша. Зайди в раздевалку за формой, потом ко мне.")
		elif m==3:game.menu.open_menu("briefing")
		elif m==6:
			if not game.helmet or not game.production.state.glasses:
				game.speak("Сергей: сначала надень каску и очки.")
			elif not game.handling.state.complete():game.speak("Сергей: проверь все четыре крепления учебного колеса.")
			elif game.handling.state.locations.wrench!="home_wrench" or game.handling.state.locations.impact!="home_impact":game.speak("Сергей: верни инструмент на место.")
			else:advance_story();game.speak("Сергей: Люфта нет. Теперь Паше придётся здороваться. Раньше за него колесо скрипело.")
		elif m==8:game.menu.open_menu("probation")
		else:game.speak("Сергей: "+State.TASKS[m][2])
	elif id.begins_with("worker"):
		var i:=int(id.trim_prefix("worker"))
		if i<1 or i>=PERSON_NAMES.size():return false
		if i==4 and m==8 and game.probation.stage==1:
			var saved_items: Array=game.session.items.duplicate(true)
			if game.session.add_item("bearing",4)==0:
				game.probation.finish();game.notify_player("Поставка принята: 4 подшипника.");game.session.emit_event("mission","Принята поставка подшипников")
			else:game.session.items=saved_items;game.notify_player("Освободи место в инвентаре.")
		else:
			chat(i,0)
	elif id=="locker":
		if m!=2:return false
		game.helmet=true;game.production.state.glasses=true;game.production.state.gloves=true;game.production.state.shield=true
		locker_open=true;advance_story();game.notify_player("Комплект СИЗ получен. Вернись к Сергею.")
	elif id in State.SIGNS:
		if state.sign(id):game.notify_player("Участки изучены: %d/4"%state.visited.size())
		else:game.notify_player("Участок «"+game.shift_hud.NAMES[id]+"»"+(" уже отмечен" if id in state.visited else ""))
	elif id=="kit":
		if not game.handling.owns_hands() and game.practice.state.held().is_empty() and game.forms.state.held==0 and state.take_kit():game.notify_player("Комплект взят. Доставь к учебному посту.")
		else:return false
	elif id=="receive":
		if not state.deliver_kit():return false
		game.notify_player("Комплект передан на сборку.")
	else:return false
	sync();return true
func input_action(action:String)->bool:
	if not state.active:return false
	var id:=ray()
	if action in ["interact","place"] and not id.is_empty():
		if operate(id):return true
		return false
	if state.kit==1:
		game.notify_player("Сначала доставь коробку.");return true
	return false
func staff_path(i:int,dest:Vector3)->Array[Vector3]:
	var excluded:Array[RID]=[game.player.get_rid()]
	for w in workers:excluded.append(w.body.get_rid())
	return Routing.plan(get_world_3d(),workers[i].body.position,dest,excluded)
func panel_contact(id:String)->Dictionary:
	if not is_instance_valid(game.facility) or not game.facility.targets.has(id):return {}
	var t:Node3D=game.facility.targets[id]
	var normal:Vector3=t.global_transform.basis.z.normalized()
	var center:Vector3=t.global_position
	var right:Vector3=t.global_transform.basis.x.normalized()
	return {"target":center+right*.20+Vector3(0,-.133,0),"normal":normal}
func assignment_id(i:int)->String:
	if not is_instance_valid(game.facility):return ""
	var m=game.facility.management;var b=game.facility.business
	if not m.active or m.assigned!=i or m.current.is_empty() or b.contract.is_empty() or b.phase==2:return ""
	return b.next_station()
func intended(i:int)->Dictionary:
	var w:Dictionary=workers[i];var period:String=game.session.period()
	if i==6:return {"key":"office","dest":w.home,"station":""}
	if Behavior.is_rest(period):return {"key":period,"dest":BREAK_DEST[i],"station":""}
	var extra:bool=is_instance_valid(game.upgrades) and game.facility.management.rank>=2 and game.upgrades.state.second_shift and game.upgrades.state.shift_day==game.session.day() and game.session.minute_of_day()>=1020. and game.session.minute_of_day()<1380.
	if Behavior.absent_period(period) and not extra:return {"key":period,"dest":Behavior.OFF_DUTY[i],"station":""}
	var id:=assignment_id(i)
	if not id.is_empty() and (period=="Рабочая смена" or extra):
		var panel:=panel_contact(id)
		if not panel.is_empty():
			var center:Vector3=panel.target;var n:Vector3=panel.normal
			return {"key":"assignment:"+id,"dest":Vector3(center.x,0,center.z)+n*.40+n.cross(Vector3.UP).normalized()*-.15,"station":id}
	return {"key":"home","dest":w.home,"station":""}
func plan_intent(i:int,intent:Dictionary,avoid_dynamic:bool=false)->Array[Vector3]:
	var excluded:Array[RID]=[workers[i].body.get_rid()]
	if not avoid_dynamic:
		excluded.append(game.player.get_rid())
		for j in workers.size():
			if j!=i:excluded.append(workers[j].body.get_rid())
	var w:Dictionary=workers[i]
	var dest:Vector3=intent.dest
	if intent.station.is_empty():return Routing.plan(get_world_3d(),w.body.position,dest,excluded)
	var panel:=panel_contact(intent.station);var center:Vector3=panel.target;var n:Vector3=panel.normal
	var tangent:=n.cross(Vector3.UP).normalized()
	var candidates:Array=[dest]
	for lateral in [-.26,-.12,0.]:
		candidates.append(Vector3(center.x,0,center.z)+n*.40+tangent*lateral)
	for lateral in [-.26,-.12,0.]:
		candidates.append(Vector3(center.x,0,center.z)+n*.50+tangent*lateral)
	return Routing.plan_any(get_world_3d(),w.body.position,candidates,excluded,true)
func scheduled_motion(i:int,dt:float)->float:
	var w:Dictionary=workers[i];var body:CharacterBody3D=w.body
	var intent:=intended(i)
	w.period=game.session.period()
	w.retry=maxf(0.,w.retry-dt)
	if w.intent!=intent.key:
		w.intent=intent.key;w.station=intent.station;w.path=[];w.blocked=true;w.retry=float(i)*.055;w.stuck=0.;w.avoid_dynamic=false
	if i==6:w.blocked=false;return 0.
	if w.blocked and w.retry<=0.:
		w.path=plan_intent(i,intent,w.avoid_dynamic)
		w.blocked=w.path.is_empty();w.avoid_dynamic=false;w.retry=2.2+i*.11
		if not w.blocked:w.goal=w.path[-1]
	if w.path.is_empty():return 0.
	# Speaking interrupts walking briefly; next frame resumes the same route.
	if w.talk>0. or w.peer>=0:return 0.
	var dest:Vector3=w.path[0];var dir:Vector3=dest-body.position
	if dir.length()<.045:w.path.pop_front();return 0.
	var fatigue:=0.
	if is_instance_valid(game.facility) and game.facility.management.staff.has(i):fatigue=game.facility.management.staff[i].fatigue
	var move:Vector3=dir.limit_length(dt*Behavior.pace(i,fatigue));var prior:=body.position
	body.move_and_collide(move);var speed:float=prior.distance_to(body.position)/maxf(dt,.001)
	if speed>.05:
		w.stuck=0.;body.rotation.y=lerp_angle(body.rotation.y,atan2(move.x,move.z),1.-exp(-dt*7.))
	else:
		w.stuck+=dt
		if w.stuck>1.8:
			w.path=[];w.blocked=true;w.avoid_dynamic=true;w.retry=.6+i*.095;w.stuck=0.
	return speed
func assignment_ready(i:int,id:String)->bool:
	if i<0 or i>=workers.size() or not employed(i):return false
	var w:Dictionary=workers[i];var panel:=panel_contact(id)
	if panel.is_empty() or w.station!=id or w.blocked or not w.path.is_empty() or w.talk>0.:return false
	var body:CharacterBody3D=w.body
	var horizontal:Vector3=panel.target-body.position;horizontal.y=0.
	var front:float=(-horizontal).dot(panel.normal)
	# Physical proximity and correct side of the control panel.
	return horizontal.length()<=.72 and front>.18
func chat(i:int,topic:int)->void:
	cancel_conversation()
	var w:Dictionary=workers[i]
	var pool:Array=[Lines.CHAT[i],COMMENTS[i],Behavior.PARTNER_LINES[i]][topic]
	var key:="topic_%d"%topic
	var n:int=w.get(key,0)
	var line:String=pool[posmod(n+game.session.day()*2,pool.size())]
	w[key]=n+1;w.line_seq+=1
	w.talk=clampf(line.length()*.065,2.1,6.);w.peer=-1
	var message:String=PERSON_NAMES[i]+": "+line
	game.speak(message);game.session.emit_event("dialogue",message)
func chat_menu()->bool:
	var hit:=ray()
	if not state.active or not (hit.begins_with("worker") or hit=="mentor"):return false
	selected_speaker=int(hit.trim_prefix("worker")) if hit!="mentor" else 0
	game.menu.open_menu("crew_chat");return true
func rounds(i:int,dt:float)->float:
	var w:Dictionary=workers[i];var body:CharacterBody3D=w.body
	if i==0 or w.talk>0. or w.peer>=0:return 0.
	if w.wait>0.:w.wait-=dt;return 0.
	if w.path.is_empty():
		w.leg=(w.leg+1)%STOPS[i].size()
		var dest:Vector3=STOPS[i][w.leg]
		w.path=staff_path(i,dest)
		if w.path.is_empty():w.wait=1.6;return 0.
	var vec:Vector3=w.path[0]-body.position
	if vec.length()<.05:
		w.path.pop_front()
		if w.path.is_empty():w.wait=2.3+fposmod(i*1.7+w.leg,3.);w.stuck=0.
		return 0.
	var last:=body.position
	body.move_and_collide(vec.limit_length(dt*Behavior.pace(i)))
	var speed:=last.distance_to(body.position)/maxf(dt,.001)
	if speed>.05:
		body.rotation.y=lerp_angle(body.rotation.y,atan2(vec.x,vec.z),1.-exp(-dt*9.));w.stuck=0.
	else:
		w.stuck+=dt
		if w.stuck>.85:w.path.clear();w.wait=.55;w.stuck=0.
	return speed
func employed(i:int)->bool:
	return not is_instance_valid(game.facility) or not game.facility.management.active or not game.facility.management.staff.has(i) or game.facility.management.staff[i].employed
func staff_status(i:int)->String:
	if not employed(i):return "Уволен"
	if is_instance_valid(game.facility) and game.facility.management.active:
		var m=game.facility.management
		if m.assigned==i:
			var w:Dictionary=workers[i]
			if w.blocked:return "Ожидает свободный проход"
			if not w.path.is_empty():return "Идёт к посту"
			if not w.station.is_empty():return "На назначенном посту"
			return "Назначен на заказ"
		if m.learner==i and m.training_until>=0.:return "Обучение"
	var w:Dictionary=workers[i]
	if not w.path.is_empty():return "В пути"
	if game.session.period() in ["Перерыв","Обед"]:return "Перерыв"
	if game.session.period() in ["Вне смены","Выходной"]:return "Вне смены"
	return "На посту"
func cancel_conversation()->void:
	if conversation.is_empty():return
	for i in [conversation.a,conversation.b]:
		workers[i].peer=-1;workers[i].talk=0.
	conversation={}
func say_ambient(i:int,line:String)->void:
	game.speak(PERSON_NAMES[i]+": "+line,false)
	game.session.emit_event("dialogue",PERSON_NAMES[i]+": "+line)
func ambient_dialogue(dt:float)->void:
	if not conversation.is_empty():
		var a:int=conversation.a;var b:int=conversation.b
		if not Behavior.is_rest(game.session.period()) or not employed(a) or not employed(b) or workers[a].body.position.distance_to(workers[b].body.position)>3.2:
			cancel_conversation();return
		conversation.left-=dt
		if conversation.left<=0.:
			if conversation.turn==0:
				conversation.turn=1;conversation.left=3.4
				workers[a].talk=0.;workers[b].talk=3.4
				say_ambient(b,Lines.PAIRS[conversation.topic][1])
			else:cancel_conversation()
		return
	ambient_wait-=dt
	if ambient_wait>0. or not state.active:return
	ambient_wait=12.+float(conversation_count%4)*2.
	if not Behavior.is_rest(game.session.period()):return
	# Rotate the first candidate to avoid one pair dominating every break.
	for k in workers.size():
		var i:=posmod(k+conversation_count,workers.size());var a:Dictionary=workers[i]
		if not employed(i) or a.blocked or a.talk>0. or a.body.position.distance_to(game.player.position)>4. or not a.path.is_empty():continue
		for j in workers.size():
			if i==j or not employed(j):continue
			var b:Dictionary=workers[j]
			if b.blocked or b.talk>0. or b.body.position.distance_to(a.body.position)>2.7 or not b.path.is_empty():continue
			# A conversation must not pass through a wall or a large opaque obstacle.
			var exclude:Array[RID]=[a.body.get_rid(),b.body.get_rid(),game.player.get_rid()]
			var q:=PhysicsRayQueryParameters3D.create(a.body.position+Vector3.UP*1.35,b.body.position+Vector3.UP*1.35,1|4|8,exclude)
			if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():continue
			a.peer=j;b.peer=i;a.talk=3.4;b.talk=0.
			conversation={"a":i,"b":j,"turn":0,"left":3.4,"topic":posmod(conversation_count+game.session.day(),Lines.PAIRS.size())}
			say_ambient(i,Lines.PAIRS[conversation.topic][0])
			conversation_count+=1
			return
func tick(dt:float)->void:
	clock+=dt;talking=maxf(0.,talking-dt);ambient_dialogue(dt)
	for i in workers.size():
		var w:Dictionary=workers[i];var body:CharacterBody3D=w.body
		if not employed(i):continue
		var speed:=0.
		w.talk=maxf(0.,w.talk-dt)
		var scheduled:bool=(state.active and state.mission==8 and game.probation.qualified()) or (is_instance_valid(game.facility) and game.facility.management.active)
		# Collision-checked local patrols and dwell at posts, outside major traffic lanes.
		var regular:bool=Behavior.is_rest(game.session.period()) or Behavior.absent_period(game.session.period())
		var use_schedule:bool=(scheduled and (regular or not assignment_id(i).is_empty())) or (Behavior.is_rest(game.session.period()) and state.active and i!=0 and i!=6)
		if use_schedule:
			speed=scheduled_motion(i,dt)
		else:
			if w.intent!="rounds":w.intent="rounds";w.path.clear();w.station="";w.blocked=false
			speed=rounds(i,dt)

		if i==0 and speed<.05:
			var diff:Vector3=game.player.position-body.position
			if diff.length()<4.:body.rotation.y=lerp_angle(body.rotation.y,atan2(diff.x,diff.z),minf(1.,dt*4.))
		var pause:bool=use_schedule and (Behavior.is_rest(game.session.period()) or Behavior.absent_period(game.session.period()))
		var mode:="idle"
		var target:=Vector3.INF;var normal:=Vector3.ZERO
		if speed<.05 and not pause and not w.blocked:
			mode=Behavior.WORK_STYLE[i]
			if i in [1,2,3,5] and w.path.is_empty() and w.leg==0 and w.talk<=0.:
				mode=["","lathe","assembly","casting","","inspect"][i]
				var post:Vector3=[Vector3.ZERO,Vector3(-6.2,0,-8.),Vector3(5.1,0,-29.3),Vector3(4.75,0,-3.45),Vector3.ZERO,Vector3(-5.3,0,-32.)][i]
				var face:=post-body.position
				body.rotation.y=lerp_angle(body.rotation.y,atan2(face.x,face.z),1.-exp(-dt*5.))
		if not w.station.is_empty() and assignment_ready(i,w.station) and speed<.05:
			var p:=panel_contact(w.station);var direction:Vector3=-p.normal
			body.rotation.y=lerp_angle(body.rotation.y,atan2(direction.x,direction.z),1.-exp(-dt*8.))
			var machine:Dictionary=game.facility.business.machines[w.station]
			# Hands reach controls only during setup. During running, observe without reaching into mechanisms.
			var mgr=game.facility.management
			if mgr.visual_station==w.station and mgr.visual_remaining>0.:
				mode="panel";target=p.target;normal=p.normal
			else:mode="idle" if machine.running else "inspect"
		if (i==0 and talking>0.) or w.talk>0. or w.peer>=0:
			mode="talk" if w.talk>0. or (i==0 and talking>0.) else "idle"
			var other:Vector3=workers[w.peer].body.position if w.peer>=0 else game.player.position
			var diff:=other-body.position
			if speed<.05 and diff.length()<4.:body.rotation.y=lerp_angle(body.rotation.y,atan2(diff.x,diff.z),1.-exp(-dt*7.))
		var voice=game.art.mixer.voice
		if voice.speaking==i and voice.active() and speed<.05 and mode!="panel":mode="talk"
		w.rig.speech_level=voice.mouth_amplitude(i)
		w.activity=mode
		# Preserve navigation and interactions at full physics rate; only distant pose updates are reduced.
		var dist:=body.position.distance_squared_to(game.player.position)
		var interval:=0. if dist<144. or mode in ["panel","talk"] else (1./30. if dist<625. else 1./15.)
		w["anim_dt"]=w.get("anim_dt",0.)+dt
		if w.anim_dt>=interval-.00001 or w.get("anim_mode","")!=mode:
			w.rig.animate(w.anim_dt,speed,mode,target,normal)
			w.anim_dt=0.;w["anim_mode"]=mode

	sync()
	var id:=ray()
	focus_hud.visible=state.active and not id.is_empty()
	focus_hud.text="ЛКМ / "+game.settings.key_name("interact")+"  ·  "+(PERSON_NAMES[int(id.trim_prefix("worker"))] if id.begins_with("worker") else {"gate":"КПП","mentor":"Поговорить с Сергеем","locker":"Получить спецодежду","kit":"Взять комплект","receive":"Передать комплект"}.get(id,"Прочитать указатель"))
	if id.begins_with("worker") or id=="mentor":focus_hud.text+="    ·    ПКМ   Выбрать тему"
	if id=="gate" and state.mission==0:focus_hud.text="ЛКМ    Взять пропуск"
	if id in State.SIGNS:focus_hud.text+=" «"+game.shift_hud.NAMES[id]+"»"+("   ✓" if id in state.visited else "")
func sync()->void:
	if not is_instance_valid(kit_mesh):return
	for id in State.SIGNS:
		var pin=targets[id].get_parent().get_node("ReadMarker")
		pin.visible=state.active and state.mission==4 and id not in state.visited
	var closed:bool=state.active and state.mission==0
	barrier.rotation.z=0. if closed else PI*.48
	gate_body.collision_layer=1 if closed else 0
	kit_mesh.visible=state.active and state.kit==0
	targets.kit.collision_layer=2 if kit_mesh.visible and state.mission==5 else 0
	kit_held.visible=state.active and state.kit==1
	var opened:bool=locker_open or (state.active and state.mission>=3)
	locker.rotation.y=-1.05 if opened else 0.
	locker_kit.visible=not opened
	mission_hud.visible=state.active
	mission_hud.text=("%s · Стажёр  |  %d XP  |  %d ₽\n%s  ·  %s"%[state.name_text,state.xp,state.balance-(game.facility.state.spent if is_instance_valid(game.facility) else 0),State.TASKS[state.mission][0],State.TASKS[state.mission][2]]) if state.mission<8 else "Первый рабочий день завершён  ·  %d XP  ·  %d ₽"%[state.xp,state.balance-(game.facility.state.spent if is_instance_valid(game.facility) else 0)]
	if state.active and state.mission==8:
		var p=game.probation
		mission_hud.text="%s · %s  |  %d XP  |  %d ₽\n%s"%[state.name_text,game.facility.management.role() if is_instance_valid(game.facility) and game.facility.management.active else p.rank(),state.xp+p.xp,state.balance+p.wallet-(game.facility.state.spent if is_instance_valid(game.facility) else 0),p.TASKS[p.stage][2] if p.stage<8 else "Самостоятельные заказы доступны"]
	for key in targets:
		if key!="kit":
			var enabled:bool=state.active and (key!="locker" or state.mission==2) and (key!="receive" or (state.mission==5 and state.kit==1))
			targets[key].collision_layer=2 if enabled else 0
	for i in workers.size():
		var present:=employed(i)
		workers[i].body.visible=present;workers[i].body.collision_layer=1 if present else 0
		if i>0 and not present:targets["worker%d"%i].collision_layer=0
		if is_instance_valid(game.facility) and game.facility.management.active and game.facility.management.staff.has(i):workers[i].skill=game.facility.management.staff[i].skill
func restore(d:Dictionary)->void:
	state.restore(d);locker_open=state.mission>=3
	cancel_conversation()
	for w in workers:
		w.body.position=w.home;w.period="";w.path=[];w.stuck=0.;w.intent="";w.retry=0.;w.blocked=false;w.avoid_dynamic=false;w.station="";w.talk=0.;w.peer=-1;w.activity="idle";w.line_seq=0;w.topic_0=0;w.topic_1=0;w.topic_2=0;w["anim_dt"]=0.;w["anim_mode"]="";w.rig.reset_motion()
	sync()
