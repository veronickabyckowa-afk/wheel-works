extends RefCounted
# Produce one context action. All changes still go through existing station rules.
static func action(g:Node)->Array:
	var p=g.production.state
	var product:Dictionary=g.catalog.product()
	var zone:=""
	var verb:=""
	var text:=""
	match g.step:
		0:
			var s=g.saw.state
			if s.running:return [null,"","Идёт распил  ·  %.1f с"%(s.DURATION-s.time)]
			if s.ready:verb="guard" if s.closed else "unload"
			elif s.closed and (not s.loaded or s.length_index!=product.length_index):verb="guard"
			elif s.length_index!=product.length_index:verb="length"
			elif not s.loaded:verb="load"
			else:verb="start" if s.closed else "guard"
			text=g.saw.ACTIONS[verb]
			if verb=="guard":text="Открыть защиту" if s.closed else "Закрыть защиту"
			if verb=="length":text="Выбрать длину %d мм"%s.LENGTHS[product.length_index]
			return [g.saw,verb,text]
		1:
			var m=g.metal.state.machines.lathe
			if m.running:return [null,"","Обработка  ·  "+g.metal.status("lathe")]
			return [g.metal,"lathe","Открыть пульт" if not m.ready else "Открыть пульт и забрать ступицу"]
		2:
			var s=g.prep.state
			if s.running:return [null,"","Идёт подготовка  ·  дождись остановки"]
			if s.ready:verb="unload" if s.door_open else "door"
			elif not s.loaded:verb="load" if s.door_open else "door"
			else:verb="door" if s.door_open else "start"
			text={"load":"Положить ступицу","start":"Запустить обработку","unload":"Забрать ступицу","door":"Закрыть крышку" if s.door_open else "Открыть крышку"}[verb]
			return [g.prep,verb,text]
		3:
			var f=g.forms.state
			if f.held and (f.held!=product.diameter or f.mounted):return [g.forms,"home:%d"%f.held,"Вернуть форму на стойку"]
			if not g.forms.matches_order():
				if f.mounted:return [g.forms,"take:%d"%f.mounted,"Снять старую форму"]
				return [g.forms,"mount" if f.held else "take:%d"%product.diameter,("Установить" if f.held else "Взять")+" форму Ø%d мм"%product.diameter]
			if p.auto_time>0:return [null,"","Заливка в процессе"]
			zone="manual"
			var i:int=p.next_index("cast")
			if i<0:return []
			if p.selected_material!=g.catalog.material_id:verb="material";text="Выбрать "+g.catalog.material().name
			elif not p.prepared:verb="prepare";text="Подготовить смесь для колеса %d"%[i+1]
			elif p.units[i].fill<100:verb="dose";text="Добавить порцию   ·   %d / 100"%p.units[i].fill
			else:verb="finish";text="Залить форму"
		4:
			var idx:int=3 if product.diameter>160 else (2 if product.diameter>125 else 0)
			for i in 4:
				if p.ovens[i].unit>=0:
					idx=i
					if not p.ovens[i].running:break
			var oven:Dictionary=p.ovens[idx]
			zone="oven%d"%idx
			if oven.running:return [null,"","Печь %d   ·   осталось %.1f с"%[idx+1,oven.time]]
			if oven.unit<0:verb="load" if oven.door else "door"
			elif p.units[oven.unit].heated:verb="unload" if oven.door else "door"
			else:verb="door" if oven.door else "start"
			if verb=="door":text="Закрыть дверцу" if oven.door else "Открыть дверцу"
		5,6:
			if p.press_time>0:return [null,"","Пресс работает  ·  %.1f с"%p.press_time]
			if g.step==5 or p.air<30.:
				if p.compressor:return [null,"","Набор давления  ·  %d%%"%p.air]
				zone="air";verb="on";text="Включить компрессор"
			else:
				zone="press"
				if p.selected_bearing!=g.catalog.hub().bearing:verb="bearing";text="Выбрать "+g.catalog.hub().bearing
				else:verb="start" if p.aligned else "align"
		7:
			zone="assembly"
			if p.coating_time>0:return [null,"","Идёт нанесение покрытия"]
			if p.selected_bushing!=g.catalog.hub().bushing:verb="bushing_type";text="Выбрать "+g.catalog.hub().bushing
			elif not p.all_flag("bush"):verb="bush";text="Вставить втулку"
			elif p.selected_support!=product.support:verb="support";text="Выбрать опору — "+product.support
			elif not p.all_flag("assembled"):
				if product.support!="без кронштейна" and g.career.state.active and g.probation.qualified() and g.metal.state.brackets<2:
					var id:String=g.metal.state.next_bracket()
					return [g.metal,id,"Кронштейн  ·  "+g.metal.state.NAMES[id]]
				verb="assemble"
			elif not p.all_flag("checked"):verb="measure"
			else:
				verb="rework"
				for u in p.units:
					if u.defect=="underfill":verb="scrap"
		8:
			zone="dispatch";verb="ship" if p.labelled else ("label" if p.packed else "pack")
		_:return []
	if zone not in p.checked_stations:verb="check";text="Осмотреть пост"
	if text=="":text=g.production.LABELS[verb]
	if zone.begins_with("oven"):text="Печь %d  ·  "%[int(zone.right(1))+1]+text
	return [g.production,zone+":"+verb,text]

static func nearby(g:Node,a:Array)->bool:
	if a.is_empty() or a[0]==null or not a[0].targets.has(a[1]):return false
	var dest:Vector3=a[0].targets[a[1]].global_position
	if g.camera.global_position.distance_to(dest)>2.7:return false
	var q:=PhysicsRayQueryParameters3D.create(g.camera.global_position,dest,1,[g.player.get_rid()])
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit.position.distance_to(dest)<.55

static func use(g:Node)->void:
	var a:=action(g)
	if a.is_empty():return
	if a[0]==null:g.notify_player(a[2]);return
	if not nearby(g,a):g.notify_player("Подойди к пульту ближе");return
	if g.handling.owns_hands() or g.practice.state.held()!="" or (g.forms.state.held and a[0]!=g.forms):
		g.notify_player("Сначала освободи руки");return
	if a[0]==g.metal:g.metal.selected=a[1];g.menu.open_menu("metal")
	elif a[0]==g.forms:g.forms.operate(a[1],"interact" if a[1].begins_with("take:") else "place")
	else:a[0].operate(a[1])
