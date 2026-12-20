extends Control
const FONT=preload("res://assets/ui/Manrope-Regular.ttf")
const BOLD=preload("res://assets/ui/Manrope-Bold.ttf")
const STANDS={"gate":Vector2(-.9,5.1),"mentor":Vector2(-2,-5.28),"locker":Vector2(13.15,-17.05),"metal":Vector2(-2,-6),"casting":Vector2(1.42,-4.4),"assembly":Vector2(2,-27.5),"warehouse":Vector2(14.8,-15),"kit":Vector2(21.75,-17.4),"receive":Vector2(17.25,-25.5),"bench":Vector2(16.55,-25.4)}
const NAMES={"metal":"Металл","casting":"Заливка","assembly":"Сборка","warehouse":"Склад"}
const Help=preload("res://workshop_help.gd")
var g:Node
var task:Label
var clock:Label
var hint:Label
var info:Label
var toast:Label
var speech:Label
var warnings:Label
var sources:Array
var goal:=""
var path:Array[Vector3]=[]
var retry:=0.
var marker:Control
var pin:Control
var bearing:=0.
var near:=false
var detail:=false
var route_text:=""
var navigation:Label
func box(at:Vector2,width:float,fs:int,primary:=false)->Label:
	var l:=Label.new();add_child(l);l.position=at;l.size.x=width;l.mouse_filter=MOUSE_FILTER_IGNORE
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font",BOLD if primary else FONT)
	l.add_theme_font_size_override("font_size",fs);l.add_theme_color_override("font_color",Color("fff6e6"))
	var bg:=StyleBoxFlat.new();bg.bg_color=Color("111e30f5");bg.set_corner_radius_all(7)
	bg.content_margin_left=19;bg.content_margin_right=19;bg.content_margin_top=12;bg.content_margin_bottom=12
	if primary:bg.border_width_left=5;bg.border_color=Color("cc5877")
	l.add_theme_stylebox_override("normal",bg);l.hide();return l
func setup(owner:Node,layer:CanvasLayer)->void:
	g=owner
	# Keep simulation labels as data sources, with a single visible presenter.
	var data:=Control.new();layer.add_child(data);data.hide()
	for child in layer.get_children():
		if child is Label and child!=g.practice.crosshair:child.reparent(data,false)
	layer.add_child(self);set_anchors_and_offsets_preset(PRESET_FULL_RECT);mouse_filter=MOUSE_FILTER_IGNORE
	task=box(Vector2(24,22),406,19,true)
	navigation=box(Vector2(90,122),300,16)
	clock=box(Vector2(1096,22),320,16);clock.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	warnings=box(Vector2(1096,90),320,16,true)
	info=box(Vector2(24,192),590,16)
	toast=box(Vector2(355,552),730,17)
	hint=box(Vector2(313,663),814,18,true)
	speech=box(Vector2(180,775),1080,20)
	for l in [toast,hint,speech]:l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	sources=[g.logistics.hint,g.career.focus_hud,g.facility.focus,g.metal.focus,g.forms.hint,g.production.hint,g.prep.hint,g.saw.hint,g.handling.hint,g.practice.hint]
	marker=Control.new();add_child(marker);marker.mouse_filter=MOUSE_FILTER_IGNORE
	marker.draw.connect(draw_marker)
	g.practice.crosshair.hide()
	pin=Control.new();add_child(pin);pin.mouse_filter=MOUSE_FILTER_IGNORE
	pin.set_anchors_and_offsets_preset(PRESET_CENTER)
	pin.draw.connect(func():
		pin.draw_circle(Vector2.ZERO,4,Color("111e30"))
		pin.draw_circle(Vector2.ZERO,2.4,Color("fff3dc")))
func draw_marker()->void:
	marker.draw_circle(Vector2.ZERO,21,Color("111e30f5"))
	marker.draw_arc(Vector2.ZERO,20,0,TAU,40,Color("ce607b"),2,true)
	var v:=PackedVector2Array()
	for p in [Vector2(0,-12),Vector2(10,9),Vector2(0,5),Vector2(-10,9)]:v.append(p.rotated(bearing))
	marker.draw_colored_polygon(v,Color("fff3dc"))
func put(l:Label,s:String)->void:
	l.visible=not s.is_empty()
	if l.text!=s:l.text=s;l.size.y=0
func next_goal()->String:
	var st=g.career.state
	if not st.active:return ""
	if st.mission>=8:
		if g.probation.stage in [0,5,7] or (g.probation.stage==6 and g.probation.urgent_deadline<0):return "mentor"
		return ""
	if st.mission==4:
		for id in ["metal","casting","assembly","warehouse"]:
			if id not in st.visited:return id
	if st.mission==5:return "receive" if st.kit==1 else "kit"
	if st.mission==6:
		var h=g.handling.state
		return "mentor" if h.complete() and h.locations.wrench=="home_wrench" and h.locations.impact=="home_impact" else "bench"
	return ["gate","mentor","locker","mentor","","","","gate"][st.mission]
func guide(dt:float)->String:
	var target:=next_goal()
	if target!=goal:goal=target;path.clear();retry=0.
	marker.hide()
	if goal=="":
		near=false
		return ""
	var pos:Vector3=g.player.global_position
	var stand:=Vector3(STANDS[goal].x,0,STANDS[goal].y)
	var dest:Vector3=g.career.targets[goal].global_position if goal!="bench" else g.handling.station.global_position+Vector3.UP
	var flat:=Vector3(pos.x,0,pos.z)
	retry-=dt
	while not path.is_empty() and flat.distance_to(path[0])<.58:path.pop_front()
	near=flat.distance_to(stand)<1.02
	if not near and retry<=0. and (path.is_empty() or flat.distance_to(path[0])>1.55):
		path=route(flat,stand)
		retry=1.25
	var point:=dest
	var distance:=flat.distance_to(Vector3(dest.x,0,dest.z))
	if not near and not path.is_empty():
		point=path[0]
		# Pick the furthest visible step on the current straight segment.
		for k in range(1,mini(7,path.size())):
			if k>=2 and not (path[k]-path[k-1]).is_equal_approx(path[1]-path[0]):break
			point=path[k]
		point.y=.82
		distance=flat.distance_to(path[0])+.5*(path.size()-1)
	if not near and flat.distance_to(stand)<3.3 and goal!="bench":
		var sight:=PhysicsRayQueryParameters3D.create(g.camera.global_position,dest,1,[g.player.get_rid()])
		var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(sight)
		if hit.is_empty() or hit.position.distance_to(dest)<.4:point=dest
	var local:Vector3=g.player.to_local(point)
	bearing=atan2(local.x,-local.z)
	marker.position=Vector2(62,task.position.y+task.size.y+30)
	marker.show();marker.queue_redraw()
	var direction:String=["Прямо","Правее","Направо","Назад вправо","Развернись","Назад влево","Налево","Левее"][posmod(roundi(bearing*4./PI),8)]
	if near:
		if absf(bearing)>.46:return direction+"  ·  цель рядом"
		if goal!="bench" and g.career.focus_hud.visible and g.career.ray()==goal:
			marker.hide();return ""
		var to_target:Vector3=g.camera.to_local(dest)
		if to_target.y<-.18:return "Опусти взгляд"
		if to_target.y>.18:return "Подними взгляд"
		return "Наведи точку на "+("стол" if goal=="bench" else "цель")
	return "%s   ·   %.1f м"%[direction,distance]
func route(origin:Vector3,dest:Vector3)->Array[Vector3]:
	var excluded:Array[RID]=[g.player.get_rid()]
	for w in g.career.workers:excluded.append(w.body.get_rid())
	return preload("res://staff_routes.gd").plan(g.get_world_3d(),origin,dest,excluded)
func objective()->String:
	var st=g.career.state
	if not st.active:return job()
	if st.mission>=8:
		var c=g.campaign
		if c.available(g):
			if c.completed():return job()
			var t:Array=c.TASKS[c.stage]
			var progress:="%d / %d"%[mini(c.value(g,t[2]),t[3]),t[3]]
			if c.ready(g):return c.title()+"\nEsc → Задания → Сдать задание"
			return c.title()+"   ·   "+progress+"\n"+t[1]
		var p=g.probation
		if p.stage in [2,3,4] or (p.stage==6 and p.urgent_deadline>=0):
			return p.TASKS[p.stage][1]+("   ·   %d / 3 партий"%[g.production.state.shipments-p.shipment_base] if p.stage==4 else "")+"\n"+job()
		return p.TASKS[p.stage][1]+"\n"+p.TASKS[p.stage][2]
	match st.mission:
		0:
			if g.career.ray()=="gate":return "Получи пропуск на КПП"
			if near:return "Посмотри на табличку «Пропуск»\nНаведи на неё центр экрана"
			return "Подойди к окну проходной\n"+g.settings.key_name("move_forward")+"   Идти вперёд    ·    Мышь   Осмотреться"
		1:return "Пройди за шлагбаум\nСергей ждёт у токарных станков"
		2:return "Забери спецодежду\nРаздевалка, шкафчик 01"
		3:return "Вернись к Сергею\nПройди вводный инструктаж"
		4:return "Маршрут колеса    %d / 4\nПрочитай указатель «%s»"%[st.visited.size(),NAMES.get(goal,"")]
		5:return "Отнеси коробку на сборку\nСтойка «Комплект»" if st.kit==1 else "Забери коробку на складе\nИщи надпись «Учебный»"
		6:
			var h=g.handling.state
			if goal=="mentor":return "Покажи колесо Сергею"
			if h.complete():return "Верни оба инструмента на места"
			var done:=0
			for v in h.fasteners:
				if v>=.95 and v<=1.08:done+=1
			var next:="Наведи ключ на крепление"
			if h.held()=="":
				next="Возьми ключ на учебном столе"
				for slot in [1,2]:
					if h.at("belt%d"%slot) in ["wrench","impact"]:next=g.settings.key_name("belt_%d"%slot)+"   Достань инструмент с пояса"
			elif h.reverse:next=g.settings.key_name("tool_reverse")+"   Переключи на затяжку"
			for v in h.fasteners:
				if v>1.08:next="Ослабь перетянутое крепление" if h.reverse else g.settings.key_name("tool_reverse")+"   Включи реверс"
			return "Сборка    %d / 4\n"%done+next
	return "Вернись на КПП за расчётом"
func job()->String:
	if g.step>=9:return "Партия отгружена\n"+g.settings.key_name("work")+"   Начать следующий заказ"
	return "%d / 9   ·   %s"%[g.step+1,g.job_point().title]

func assist()->String:
	var a:=Help.action(g)
	if a.is_empty():return ""
	if a[0]==null:return a[2]
	if not a[0].targets.has(a[1]):return ""
	if Help.nearby(g,a):
		if a[0]==g.production:
			for k in g.production.REQUIRED.get(a[1].get_slice(":",0),[]):
				if not g.production.state.get(k):return "Esc → Смена → "+{"shield":"Щиток","gloves":"Перчатки","glasses":"Очки"}[k]
		return g.settings.key_name("work")+"   "+a[2]
	var dest:Vector3=a[0].targets[a[1]].global_position
	var v:Vector3=g.player.to_local(dest)
	bearing=atan2(v.x,-v.z)
	marker.position.x=62;marker.show();marker.queue_redraw()
	return "%s   ·   %.1f м"%[a[2],Vector2(v.x,v.z).length()]

func tick(dt:float)->void:
	var st=g.career.state
	var training:bool=st.active and st.mission<8
	route_text=guide(dt)
	if not training and goal=="":
		if st.active and g.probation.stage==1:
			var v:Vector3=g.player.to_local(g.career.targets.worker4.global_position)
			bearing=atan2(v.x,-v.z);marker.position.x=62;marker.show();marker.queue_redraw()
			route_text="Павел   ·   %.1f м"%Vector2(v.x,v.z).length()
		elif not g.campaign.available(g) or g.campaign.completed() or g.campaign.TASKS[g.campaign.stage][2]=="shipments":
			route_text=assist()
	put(task,objective())
	put(navigation,route_text)
	navigation.position.y=task.position.y+task.size.y+9.
	marker.position.y=navigation.position.y+navigation.size.y*.5
	put(clock,g.session.time_text()+"    ·    "+g.settings.key_name("summary")+"   Сводка    ·    Esc   Меню")
	var warn:="";var f=g.facility.state
	if not g.helmet and (not training or st.mission>=3):warn=g.settings.key_name("helmet")+"   Надеть каску"
	if st.active and f.energy<20.:warn+="\nНужен отдых"
	if st.active and f.water<20.:warn+="\nНужна вода"
	if st.active and f.food<20.:warn+="\nПора поесть"
	put(warnings,warn.strip_edges())
	var msg:=""
	for l in sources:
		if not l.visible or l.text.is_empty():continue
		if training and l!=g.career.focus_hud and l!=g.facility.focus and not (st.mission==6 and l==g.handling.hint):continue
		msg=l.text;break
	if msg=="" and g.handling.belt.visible:msg=g.handling.belt.text
	if msg=="" and g.inspected:msg=g.zone_label.text
	if msg=="" and not training and g.zone_label.text!="":msg=g.zone_label.text
	if msg=="" and training and near:msg="Наведи точку на цель  ·  ЛКМ или "+g.settings.key_name("interact")
	if g.handling.focus.begins_with("bolt") and g.handling.state.held()=="wrench":
		var idx:=int(g.handling.focus.trim_prefix("bolt"))
		var pct:float=g.handling.state.fasteners[idx]*100.
		msg="Крепление %d    ·    %.0f%%    ·    "%[idx+1,pct]+("Готово" if pct>=95. and pct<=108. else ("ЛКМ   Ослабить" if g.handling.state.reverse else "ЛКМ   Затянуть"))+"    ·    "+g.settings.key_name("tool_reverse")+"   Реверс"
	elif g.handling.focus=="home_"+g.handling.state.held():msg="ЛКМ   Вернуть инструмент на место"
	put(hint,msg)
	put(toast,g.notice.text)
	speech.add_theme_font_size_override("font_size",25 if g.settings.large_subtitles else 20)
	put(speech,g.subtitles_label.text if g.subtitles_label.visible else "")
	put(info,"\n\n".join(PackedStringArray([g.time_label.text,g.career.mission_hud.text if st.active else "",g.status.text,g.production.hud_summary.text,g.facility.needs_hud.text if g.facility.needs_hud.visible else "",g.handling.belt.text if g.handling.belt.visible else "",g.help.text])).strip_edges() if detail else "")
	clock.position.x=size.x-clock.size.x-24.;warnings.position.x=clock.position.x
	for l in [speech,hint,toast]:l.position.x=(size.x-l.size.x)*.5
	pin.visible=not detail
	var floor_y:=size.y-24.
	for l in [speech,hint,toast]:
		if l.visible:
			floor_y-=l.size.y;l.position.y=floor_y;floor_y-=10.
	if floor_y<size.y*.5+24.:toast.hide()
	if hint.visible and hint.position.y<size.y*.5+16.:hint.hide()
	info.position.y=maxf(192.,task.position.y+task.size.y+72.)
	if detail:
		toast.hide();hint.hide();speech.hide()
		info.position.y=22.;task.hide();marker.hide();navigation.hide()
