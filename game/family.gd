extends Node3D
const Order=preload("res://family_order.gd")
const SAVE="user://family_01.save"
const Title=preload("res://title_screen.gd")
var order=Order.new()
var d=order.d
var shop=preload("res://family_shop.gd").new()
var settings=preload("res://game_settings.gd").new()
var cam=Camera3D.new()
var side=PanelContainer.new()
var list=VBoxContainer.new()
var scroll=ScrollContainer.new()
var screen="phone"
var locker=false
var dropped=false
var post=0
var clock=0.
var total=0.
var job=""
var motion=0.
var dest=0.
var main_button
var progress
var saved=true
var sound=AudioStreamPlayer.new()
func _ready():
	settings.read();settings.apply()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if FileAccess.file_exists(SAVE):
		var f=FileAccess.open(SAVE,FileAccess.READ)
		var data=f.get_var() if f else null
		if data is Dictionary and data.get("step") in Order.ROUTE:
			d.merge(data,true);screen="";post=order.post()
	var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("1a2333")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("f7e9de");env.ambient_light_energy=.81
	add_child(cam);cam.environment=env;cam.fov=47;cam.far=9;cam.current=true
	get_viewport().msaa_3d=[0,0,2][settings.quality]
	get_viewport().scaling_3d_scale=[.75,.9,1.][settings.quality]
	var light=DirectionalLight3D.new();add_child(light);light.rotation_degrees=Vector3(-49,-29,0);light.light_energy=1.35;light.shadow_enabled=settings.quality>0;light.directional_shadow_max_distance=7.
	add_child(shop);shop.setup(cam,d.look,Order.POSTS);shop.details()
	add_child(sound)
	var layer=CanvasLayer.new();add_child(layer);layer.add_child(side)
	side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE);side.offset_left=-444
	var style=StyleBoxFlat.new();style.bg_color=Color("111c2c");style.content_margin_left=26;style.content_margin_right=20;style.content_margin_top=25;style.content_margin_bottom=21;side.add_theme_stylebox_override("panel",style)
	side.add_child(scroll);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list);list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;list.add_theme_constant_override("separation",10)
	refresh()
func save_game():
	if screen in ["phone","call","intro"]:return
	var f=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	saved=false
	if not f:return
	f.store_var(d);f.flush()
	if f.get_error()!=OK:return
	f.close()
	saved=DirAccess.rename_absolute(SAVE+".tmp",SAVE)==OK
func label(t,size=19,c="f1e9d9"):
	var l=Label.new();list.add_child(l);l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font",Title.BOLD if size>=23 else Title.REGULAR)
	l.add_theme_color_override("font_color",Color(c));l.add_theme_font_size_override("font_size",size);return l
func btn(t,fn,primary=false,parent=list):
	var b=Button.new();parent.add_child(b);b.text=t;b.custom_minimum_size=Vector2(45,46);b.add_theme_font_override("font",Title.BOLD);b.add_theme_font_size_override("font_size",17)
	for state in ["normal","pressed","hover","focus"]:
		var s=StyleBoxFlat.new();s.bg_color=Color("96354e" if primary else "24344b")
		if state!="normal":s.bg_color=s.bg_color.lightened(.14)
		b.add_theme_stylebox_override(state,s)
	b.pressed.connect(func():
		if b.get_parent()==null or not b.is_inside_tree():return
		fn.call();refresh())
	if primary and not is_instance_valid(main_button):main_button=b
	return b
func adjust(key,title,values,unit="",names=[]):
	var line=HBoxContainer.new();list.add_child(line)
	var ix=values.find(d[key])
	var value=str(d[key])+unit if names.is_empty() else names[ix]
	var l=Label.new();line.add_child(l);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;l.text=title+"  "+value;l.add_theme_font_size_override("font_size",17)
	for s in [-1,1]:
		btn("−" if s<0 else "+",func():d[key]=values[wrapi(ix+s,0,values.size())];d.note="",false,line)
func go(step,note=""):order.advance(step,note)
func next(t,step):btn(t,func():go(step),true)
func travel():
	dest=order.post()*3.
	motion=absf(dest-post*3.)/5.5 if not settings.reduced_motion else .01
	total=motion
func start(kind,seconds):
	job=kind;clock=seconds;total=seconds;d.note=""
	var wav=AudioStreamWAV.new();wav.mix_rate=16000;wav.format=AudioStreamWAV.FORMAT_8_BITS
	var buf=PackedByteArray();buf.resize(3200)
	for i in buf.size():
		var hz=85 if kind=="turn" else 140
		buf[i]=int(13*sin(TAU*hz*i/16000.)+randf_range(-6,6))&255 if kind in ["cut","turn"] else int(randf_range(-5,5))&255
	wav.data=buf;wav.loop_mode=AudioStreamWAV.LOOP_FORWARD;wav.loop_end=buf.size();sound.stream=wav;sound.volume_db=linear_to_db(settings.machine_volume*.006);sound.play()
func finish():
	sound.stop()
	match job:
		"cut":go("blank")
		"turn":order.turn()
		"heat":go("hot","Форма и ступица • %d °C"%d.temp)
		"pour":go("filled")
		"cure":go("wheel")
		"weld":go("fixed")
		"eject":go("dead" if shop.body.position.z>1.3 and absf(shop.body.position.x-post*3)<.53 else "lost")
	job="";clock=0.;refresh()
func drop_piece(eject=false,place=false):
	var b=shop.body
	b.position=Vector3(post*3.,1.24,0) if eject else Vector3(post*3.,.98 if place else 1.28,1.45)
	if place:b.position=Vector3(post*3+.73,1.01,.36)
	b.rotation=Vector3.ZERO;b.freeze=false;b.angular_velocity=Vector3(1,2,1) if not place else Vector3.ZERO
	b.linear_velocity=Vector3(randf_range(-4,4),2,5) if eject else Vector3.ZERO
	if eject:start("eject",.57)
	else:dropped=true
func pickup():
	shop.body.freeze=true;dropped=false
func machine():
	match d.step:
		"locker":
			if not locker:btn("Открыть шкаф • "+d.name,func():locker=true,true)
			else:next("Забрать комплект в инвентарь","kit")
		"kit":btn("Открыть инвентарь",func():screen="inventory",true)
		"bar":
			label("Колесо Ø125   /   Ступица Ø100\nØ110 даёт меньше стружки, чем Ø120.")
			adjust("diam","Диаметр",[110,120]," мм");adjust("length","Длина",[240,360,480]," мм")
			if d.count>0:adjust("metal","Металл",[0,1,2],"",Order.METALS)
			next("Взять пруток","saw")
		"saw":next("Установить в тиски","cut")
		"cut":btn("Опустить ручную пилу",func():start("cut",1.9),true)
		"blank":next("Забрать отрезанную заготовку","lathe")
		"lathe":
			btn("Вставить в патрон",func():d.clamp=false;d.center=false;go("turn"),true)
		"turn":
			label("Режим для Ø%d  •  %d об/мин\nБез зажима деталь может вылететь!"%[d.diam,order.rpm()])
			if not d.center:btn("Выровнять по оси",func():d.center=true,true)
			elif not d.clamp:btn("Зажать патрон",func():d.clamp=true,true)
			else:label("По оси   /   Патрон зажат",16,"9dc5e6")
			adjust("rpm","Обороты",[400,600,800,1000])
			btn("Пуск" if d.clamp else "Пуск без зажима • риск",func():
				if not d.clamp:drop_piece(true)
				elif d.rpm!=order.rpm():d.note="Остановлено. Подберите обороты."
				elif d.chips+(2 if d.diam==110 else 3)>6:d.note="Лоток переполнится. Уберите стружку."
				else:start("turn",1.5 if d.upgrade else 3.),d.clamp)
			cleaning()
		"dead","lost":
			label("Смена прервана. Смертельная травма." if d.step=="dead" else "Заготовка вылетела из патрона.")
			btn("Повторить с установки",func():pickup();go("lathe"),true)
		"hub":
			next("Взять ступицу","oven");cleaning()
		"oven":next("Поставить ступицу и форму в печь","heat")
		"heat":
			label("Ступица и форма   /   100–110 °C\nИгровой допуск ±20 °C")
			adjust("temp","Печь",range(60,151,5)," °C")
			btn("Прогреть вместе",func():start("heat",2.5),true)
		"hot":
			next("Вынуть форму со ступицей","table");next("Изменить нагрев","heat")
		"table":next("Поставить на стол","mix")
		"mix":
			label("Карта смеси   /   А 1000 г  •  Б 300 г\nПигмент 0,5% от полной массы",17)
			if d.count>0:
				adjust("type","А",[0,1],"",Order.TYPES);adjust("color","Тон",[0,1,2],"",Order.COLORS)
			else:label("ТС-840   /   Вишня",16,"aac3dc")
			label("Материал   %d–%d °C   /   Пигмент %.2f%%"%[order.range_min(),order.range_min()+15,order.pigment()],16,"aac3dc")
			adjust("material","Нагрев",range(40,96,5)," °C")
			adjust("a","А · Основа",range(800,1201,50)," г");adjust("b","Б · МОСА",range(200,401,25)," г")
			adjust("paint","Пигмент",[0.,2.,4.,6.5,9.,12.]," г")
			btn("Замешать порцию",order.mix,true)
		"pour":btn("Залить форму",func():start("pour",3.2),true)
		"filled":next("Взять заполненную форму","return")
		"return":btn("Вернуть форму в печь",order.transfer,true)
		"cure":btn("Выдержать в печи",func():start("cure",2.4),true)
		"wheel":
			if d.count>0:adjust("fit","Узел",[0,1,2],"",Order.FIT)
			btn("Извлечь колесо",func():d.pressure=1.5;go("qc" if d.fit==2 else "press"),true)
		"press":next("Установить на пресс","seat")
		"seat":
			label(Order.FIT[d.fit]+"   /   1–2 бар\nМеняйте давление кнопками − и +. Выше 2 бар ступица лопнет.")
			adjust("pressure","Давление",[0.,.5,1.,1.5,2.,2.5,3.]," бар")
			btn("Запрессовать",order.seat,true)
		"loose":
			next("Дожать","seat");btn("Передать с люфтом",func():go("qc"))
		"broken":next("Нести на сварку","weld")
		"weld":btn("Восстановить ступицу",func():start("weld",2.1),true)
		"fixed":next("Взять на повторную проточку","lathe")
		"ready":next("Взять на проверку","qc")
		"qc":btn("Сдать изделие в ОТК",order.inspect_batch,true)
		"report":
			label("Готово заказов   %d\nСледующий заказ • %s, %s"%[d.count,Order.METALS[order.target()],Order.COLORS[order.target()]])
			if d.cash>=900 and not d.upgrade:btn("Быстрая подача   −900 ₽",func():d.upgrade=true;d.cash-=900)
			btn("Следующий заказ",order.start_order,true)
func cleaning():
	if d.chips and d.scrap<6:btn("Собрать стружку   %d / 6"%d.chips,order.clean)
	label("Контейнер   %d / 6"%d.scrap,16,"aec4de")
	if d.scrap==6:btn("Вызвать машину   +300 ₽",order.truck)
func refresh():
	main_button=null
	for c in list.get_children():list.remove_child(c);c.queue_free()
	scroll.scroll_vertical=0;shop.tint(order)
	shop.bin_fill.visible=d.scrap>0;shop.bin_fill.scale.y=maxf(.01,d.scrap/6.)
	sound.stream_paused=screen=="pause"
	save_game()
	label("WHEEL WORKS     /     СЕМЕЙНОЕ ДЕЛО",15,"bdcbdc")
	if not saved:label("Не удалось записать сохранение",16,"ff98ac")
	if screen=="phone":
		label("Входящий звонок",32);label("Павел   /   Мастерская отца\n\nДо экзамена два дня. На телефоне уже три пропущенных из дома.")
		btn("Ответить",func():screen="call",true)
	elif screen=="call":
		label("Павел",34);label("Ты можешь сейчас говорить? Твои попали в аварию. Я встречу тебя у вокзала. Бери билет, с учёбой разберёмся потом.\n\nПроходит несколько месяцев. Семейное дело переходит к тебе.")
		btn("Вернуться домой",func():screen="intro",true)
	elif screen=="intro":
		label("Ключи от цеха",31);label("Павел  /  Раньше мы продавали колёса и кронштейны. Твой отец хотел делать свои. Вот его пила, токарный и стол заливки. А вот два ключа. Второй, кстати, тоже на тринадцать.\n\nТы  /  Начнём со стажировки. Покажешь, как сделать первое колесо?")
		btn("Играть за Анну",func():begin(1,"Анна"),true);btn("Играть за Алексея",func():begin(0,"Алексей"))
	elif screen=="inventory":
		label(d.name+"   /   СИЗ",30)
		for j in 3:
			var bit=1<<j
			btn(("Снять   " if d.kit&bit else "Надеть   ")+["каску","очки","жилет"][j],func():d.kit=d.kit^bit)
		if d.kit==7:btn("Вернуться к работе",func():screen="";locker=false;if_kit(),true)
		else:label("Для работы наденьте все три предмета.")
	elif screen=="pause":
		label("Пауза",32);btn("Продолжить",func():screen="",true);btn("Главное меню",home)
	else:
		var ix=order.target() if d.step!="report" else (d.count-1)%3
		label("%02d    %s"%[post+1,Order.POSTS[post]],29)
		label("Заказ %03d   •   Ø125   /   %d ₽\n%s   •   %s   •   %s\n%s"%[d.count+int(d.step!="report"),d.cash,Order.METALS[ix],Order.COLORS[ix],Order.TYPES[(d.count-int(d.step=="report"))%2].left(6),Order.FIT[ix]],16,"aec4de")
		list.add_child(HSeparator.new())
		if motion>0 or job!="":
			label("Переход" if motion>0 else {"heat":"Прогрев","cut":"Рез","turn":"Проточка","pour":"Заливка","cure":"Выдержка","weld":"Сварка","eject":"Авария"}[job],25)
			progress=ProgressBar.new();list.add_child(progress)
		elif dropped:btn("Подобрать деталь",pickup,true)
		else:
			if d.note!="":label(d.note,18,"ffc1c8")
			if post!=order.post():btn("Идти  →  "+Order.POSTS[order.post()],travel,true)
			else:machine()
			if order.carrying():
				btn("Положить   /   "+settings.key_name("place"),func():drop_piece(false,true))
				btn("Уронить   /   "+settings.key_name("drop_item"),func():drop_piece())
			if d.step not in ["locker","kit","lost","dead"]:btn("Инвентарь   /   "+settings.key_name("inventory"),func():screen="inventory")
			label(settings.key_name("work")+"   Главное действие      Esc   Пауза",15,"aec4de")
	if screen in ["phone","call","intro"]:btn("Главное меню",home)
	update_scene(0.)
func home():get_tree().change_scene_to_file("res://Main.tscn")
func begin(look,n):
	d.look=look;d.name=n;screen=""
	if look!=1:
		shop.avatar.queue_free();shop.avatar=shop.Rig.new();shop.add_child(shop.avatar);shop.avatar.setup("trainee",look);shop.avatar.position=Vector3(-3,0,0)
		# Preserve the vest when replacing the selected rig.
		shop.vest.reparent(shop.avatar,false)
func if_kit():
	if d.step=="kit":locker=false;order.start_order()
func _unhandled_input(e):
	if not e is InputEventKey or not e.pressed or e.echo:return
	if e.keycode==KEY_ESCAPE:
		if screen=="inventory" and d.kit==7:screen="";if_kit()
		elif screen=="pause":screen=""
		elif screen=="":screen="pause"
		elif screen!="inventory":home();return
	elif screen=="" and (job!="" or motion>0):return
	elif screen=="" and not dropped and post!=order.post() and e.is_action_pressed("ww_move_forward"):
		travel()
	elif e.is_action_pressed("ww_work") or e.is_action_pressed("ww_interact"):
		if is_instance_valid(main_button):main_button.pressed.emit()
		return
	elif screen=="": 
		if e.is_action_pressed("ww_inventory") and d.step!="locker":screen="inventory"
		elif order.carrying() and not dropped and (e.is_action_pressed("ww_drop_item") or e.is_action_pressed("ww_place")):drop_piece(false,e.is_action_pressed("ww_place"))
		else:return
	else:return
	refresh()
func _process(dt):
	if screen=="pause":return
	if motion>0:
		motion=maxf(0,motion-dt)
		if not motion:post=order.post();refresh()
	elif job!="":
		clock=maxf(0,clock-dt)
		if not clock:finish()
	update_scene(dt)
func update_scene(dt):
	var x=post*3.
	var t=1.-maxf(clock,motion)/maxf(.001,total)
	if motion>0:x=lerpf(x,dest,smoothstep(0,1,t))
	if motion>0 or job!="":progress.value=t*100
	var inv=screen=="inventory"
	var wide=screen in ["phone","call","intro"] or post==0
	var focus=Vector3(x,1.14,0)
	var offset=Vector3(.32,1.1,2.1)
	if wide:offset=Vector3(.12,.26,3.05)
	if post==5 and not motion:focus+=Vector3(.1,0,.1);offset=Vector3(.28,.99,1.32)
	if inv:focus=Vector3(-3,1,0);offset=Vector3(.14,.28,2.55)
	elif screen in ["call","intro"]:focus=Vector3(1.15,1.46,.54);offset=Vector3(.12,.08,1.32)
	elif dropped:focus=shop.body.position;offset=Vector3(.16,.72,1.3)
	elif motion>0:offset=Vector3(0,.52,3.1)
	cam.position=focus+offset;cam.look_at(focus);cam.h_offset=444./get_viewport().get_visible_rect().size.y*offset.length()*tan(deg_to_rad(cam.fov*.5))
	shop.hand.position=Vector3(cam.h_offset-.15,-.217,-.85)
	shop.avatar.visible=inv
	if inv:shop.avatar.animate(dt,0.)
	shop.worker.visible=x<4 and not inv
	if shop.worker.visible:shop.worker.animate(dt,0.,"talk" if wide else "clipboard")
	shop.doors[1].rotation.y=move_toward(shop.doors[1].rotation.y,-1.69 if locker else 0.,dt*4)
	shop.arm.rotation.z=lerpf(-.42,.03,t) if job=="cut" else -.42
	if job=="turn":shop.spindle.rotation.x+=dt*d.rpm*.02
	if job=="heat":shop.face.text="%d °C"%lerpf(21,d.temp,t)
	shop.stream.visible=job=="pour"
	var fall=dropped or job=="eject" or d.step in ["dead","lost"]
	shop.hand.visible=order.carrying() and not fall and not inv
	var it=shop.item
	it.visible=not inv and d.step not in ["locker","kit","bar","report"]
	if not it.visible:return
	shop.mold.visible=d.step in ["heat","hot","table","mix","pour","filled","return","cure","wheel"]
	shop.bearing.visible=d.step in ["ready","loose","seat"] or (d.step=="qc" and d.fit!=2)
	shop.bearing.position.y=.092+(.115 if d.step=="seat" else .042 if d.step=="loose" else 0.)
	it.rotation=Vector3.ZERO;it.scale=Vector3.ONE
	if fall:it.global_transform=shop.body.global_transform
	elif shop.hand.visible:it.global_transform=shop.hand.global_transform;it.scale*=.64
	else:it.position=Vector3(post*3.,.95,0)
	if d.step in ["saw","cut","blank","lathe","turn","hub","fixed"]:
		it.rotate_z(PI/2)
		if d.step not in ["hub","fixed"]:
			it.scale.x*=d.diam/100.;it.scale.z*=d.diam/100.
		it.scale.y=d.length/43. if d.step in ["saw","cut"] else 1.4
		if not fall and not shop.hand.visible:
			it.position.y=1.11 if post==2 else 1.21;it.position.x-=.135 if post==3 else 0.
			if d.step=="turn" and not d.center:it.position.y+=.072
	elif post==4 and not shop.hand.visible and not fall:it.position+=Vector3(0,.15,.23)
	elif post==5 and not shop.hand.visible and not fall:it.position+=Vector3(.15,.13,.12)
	shop.tire.visible=job=="pour" or d.step in ["filled","return","cure","wheel","press","seat","loose","ready","qc"]
	shop.tire.scale.y=maxf(.01,t) if job=="pour" else 1.
	shop.tire.position.y=(shop.tire.scale.y-1)*.0675
