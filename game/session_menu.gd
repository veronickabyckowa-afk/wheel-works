extends Control
var game: Node
const TitleScreen=preload("res://title_screen.gd")
var title_screen:Control
var shade:ColorRect
var center:CenterContainer
var nav:HBoxContainer
var back_button:Button
var front:=false
var leave_after_save:=false
var body_scroll:ScrollContainer
const Worker=preload("res://worker_rig.gd")
var preview_ppe:=false
var draft_name:="Алексей"
var draft_appearance:=0
var preview_rig:Node3D
var preview_speed:=0.
var tab := "pause"
var selected_item := -1
var awaiting_key := ""
var pending_action := ""
var pending_slot := -1
var body: VBoxContainer
var footer: Label
var card: VBoxContainer
var title_label: Label
var mouse_before := Input.MOUSE_MODE_CAPTURED
const INK := Color("1c2433")
const PAPER := Color("f3eee7")
const ACCENT := Color("9c3e55")

var opening=preload("res://opening.gd").new()
var panel:PanelContainer
func setup(owner_game: Node) -> void:
	game=owner_game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade=ColorRect.new()
	shade.color=Color("111e30b8")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel=PanelContainer.new()
	panel.custom_minimum_size=Vector2(1020,640)
	var style:=StyleBoxFlat.new()
	style.bg_color=PAPER
	style.border_width_top=5
	style.border_color=ACCENT
	style.shadow_size=14
	style.shadow_color=Color("0c19293a")
	style.content_margin_left=32
	style.content_margin_right=32
	style.content_margin_top=24
	style.content_margin_bottom=24
	style.corner_radius_top_left=6
	style.corner_radius_top_right=6
	style.corner_radius_bottom_left=6
	style.corner_radius_bottom_right=6
	panel.add_theme_stylebox_override("panel",style)
	center.add_child(panel)
	card=VBoxContainer.new()
	card.add_theme_constant_override("separation",10)
	panel.add_child(card)
	var top:=HBoxContainer.new()
	card.add_child(top)
	title_label=label("",28)
	title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(title_label)
	back_button=button("Закрыть  ·  Esc",back)
	top.add_child(back_button)
	var rule:=HSeparator.new()
	card.add_child(rule)
	nav=HBoxContainer.new()
	card.add_child(nav)
	for pair in [["Смена","pause"],["Сохранить","save"],["Загрузить","load"],["Инвентарь","inventory"],["Журнал","journal"],["Задания","missions"],["Каталог","catalog"],["Заказ","orders"],["Настройки","settings"]]:
		var key: String=pair[1]
		nav.add_child(button(pair[0],func():show_tab(key)))
	body_scroll=ScrollContainer.new()
	body_scroll.custom_minimum_size.y=480
	body_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	card.add_child(body_scroll)
	body=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",7)
	body_scroll.add_child(body)
	footer=label("",14)
	card.add_child(footer)
	title_screen=TitleScreen.new();add_child(title_screen);move_child(title_screen,0);title_screen.setup(self)
	add_child(opening);opening.setup(self)
	hide()
func label(value: String, size: int=17) -> Label:
	var l:=Label.new()
	l.text=value
	l.add_theme_color_override("font_color",INK)
	l.add_theme_font_override("font",TitleScreen.REGULAR if size<22 else TitleScreen.BOLD)
	l.add_theme_font_size_override("font_size",size)
	return l
func button(value: String, callback: Callable) -> Button:
	var b:=Button.new()
	b.text=value
	b.custom_minimum_size=Vector2(0,34)
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_font_override("font",TitleScreen.BOLD)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var box:=StyleBoxFlat.new()
		box.bg_color=Color("e6ded2") if state=="normal" else Color("cdd7de")
		if state=="pressed":box.bg_color=Color("b5c4d2")
		if state=="disabled":box.bg_color=Color("e9e3da")
		box.content_margin_left=12
		box.content_margin_right=12
		box.content_margin_top=4
		box.content_margin_bottom=4
		if state=="focus":
			box.bg_color=Color.TRANSPARENT
			box.border_color=ACCENT
			box.set_border_width_all(2)
		b.add_theme_stylebox_override(state,box)
	b.add_theme_color_override("font_color",INK)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_color_override("font_focus_color",INK)
	b.add_theme_color_override("font_disabled_color",Color("90867e"))
	b.pressed.connect(callback)
	return b
func open_menu(which: String) -> void:
	if not visible:mouse_before=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	show()
	show_tab(which)
func close_menu() -> void:
	opening.stop()
	awaiting_key=""
	pending_action=""
	selected_item=-1
	leave_after_save=false
	front=false
	title_screen.hide()
	hide()
	Input.mouse_mode=mouse_before
func back()->void:
	if opening.visible:opening.finish();return
	if awaiting_key!="":
		awaiting_key="";refresh();return
	if front:
		if tab=="home":return
		if tab=="intro":close_menu();return
		show_tab("home");return
	if leave_after_save and tab=="save":show_tab("leave");return
	if tab=="leave":show_tab("pause");return
	close_menu()

func clear_body() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
func show_tab(which: String) -> void:
	opening.stop()
	tab=which
	if which!="save":leave_after_save=false
	body_scroll.scroll_vertical=0
	if which=="home":front=true
	awaiting_key=""
	pending_action=""
	selected_item=-1
	refresh()
func refresh() -> void:
	var scroll_position:=body_scroll.scroll_vertical
	clear_body()
	title_screen.hide()
	if front and tab!="home":title_screen.backdrop()
	center.visible=tab!="home"
	shade.visible=tab!="home"
	var machine:=tab in ["metal","advanced"]
	nav.visible=not front and tab in ["pause","load","save","inventory","journal","missions","catalog","orders","settings","display","audio","general","access"]
	footer.visible=not machine and tab!="crew_chat"
	panel.custom_minimum_size=Vector2(690,350) if machine else Vector2(1020,640)
	body_scroll.custom_minimum_size.y=252 if machine else 480
	body_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	if machine:scroll_position=0
	back_button.text="Назад  ·  Esc" if front or tab=="leave" else "Закрыть  ·  Esc"
	if machine:back_button.text="К станку   Esc"
	body_scroll.set_deferred("scroll_vertical",scroll_position)
	footer.text=("%s  ·  %s МСК"%[game.session.date_text(),game.session.time_text()]) if front else ("%s  ·  %s  %s МСК" % ["Слот "+str(game.settings.active_slot+1) if game.slot_armed else "Без активной записи",game.session.date_text(),game.session.time_text()])
	match tab:
		"save","load":slots()
		"inventory":inventory()
		"journal":journal_view()
		"settings":settings_view()
		"general":general_view()
		"audio":audio_view()
		"access":access_view()
		"leave":leave_view()
		"quit":quit_view()
		"display":display_view()
		"catalog":catalog_view()
		"orders":orders_view()
		"home":home_view()
		"profile":profile_view()
		"crew_chat":
			var i:int=game.career.selected_speaker
			title_label.text=game.career.PERSON_NAMES[i]
			for topic in 3:
				body.add_child(button(game.career.Lines.QUESTIONS[topic],func():
					close_menu();game.career.chat(i,topic)))
			body.add_child(button("Увидимся",close_menu))
		"intro":intro_view()
		"missions":mission_view()
		"campaign":campaign_view()
		"side":side_view()
		"events":events_view()
		"achievements":achievements_view()
		"tender":tender_view()
		"briefing":briefing_view()
		"skills":skills_view()
		"metal":metal_view()
		"probation":probation_view()
		"incidents":incidents_view()
		"gate_shift":gate_shift_view()
		"enterprise":enterprise_view()
		"enterprise_orders":enterprise_orders()
		"enterprise_supply":enterprise_supply()
		"enterprise_machines":enterprise_machines()
		"enterprise_report":enterprise_report()
		"staff":staff_view()
		"management":management_view()
		"market":market_view()
		"queue":queue_view()
		"team":team_view()
		"finance":finance_view()
		"logistics":logistics_view()
		"upgrades":upgrades_view()
		"maintenance":maintenance_view()
		"stock_audit":stock_audit_view()
		"advanced":advanced_view()
		"vending","cooler":needs_view()
		_:pause_view()
func catalog_view() -> void:
	title_label.text="Заказ / каталог изделий"
	var catalog=game.catalog
	var products:=OptionButton.new()
	products.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var ids: Array=catalog.PRODUCTS.keys()
	for id in ids:
		var p: Dictionary=catalog.PRODUCTS[id]
		products.add_item("%s   Ø%d × %d мм"%[p.name,p.diameter,p.width])
	products.select(ids.find(catalog.product_id));products.disabled=not game.can_change_product()
	products.item_selected.connect(func(i):game.choose_product(ids[i]);refresh())
	body.add_child(products)
	var materials:=OptionButton.new()
	var mids: Array=catalog.product().materials
	for id in mids:materials.add_item(catalog.MATERIALS[id].name)
	materials.select(mids.find(catalog.material_id));materials.disabled=not game.can_change_product()
	materials.item_selected.connect(func(i):game.choose_material(mids[i]);refresh())
	body.add_child(materials)
	var p: Dictionary=catalog.product();var m: Dictionary=catalog.material();var h: Dictionary=catalog.hub();var b: Dictionary=catalog.bearing();var v: Dictionary=catalog.bushing()
	body.add_child(label("Кронштейн: "+p.support,17))
	body.add_child(label("Ступица %s  ·  Ø%d × %d мм  ·  посадочное Ø%d"%[h.name,h.outer,h.width,h.seat]))
	body.add_child(label("Подшипник %s  ·  %d × %d × %d мм  ·  2 шт."%[b.name,b.bore,b.outer,b.width]))
	body.add_child(label("Втулка %s  ·  Ø%d / Ø%d × %d мм"%[v.name,v.bore,v.outer,v.length]))
	body.add_child(label("Игровые свойства: твёрдость %d  ·  сцепление %d/10  ·  износостойкость %d/10"%[m.hardness,m.grip,m.wear],16))
	body.add_child(label("Игровая грузоподъёмность: %d  ·  заготовка для пилы: %d мм"%[catalog.load_score(),game.saw.State.LENGTHS[p.length_index]],17))
	body.add_child(label("Условные позиции Wheel Works, не каталог производителя.",14))
	if not game.can_change_product():body.add_child(label("Заказ уже в работе. Изменения доступны для следующего заказа.",15))
func pause_view() -> void:
	title_label.text="Рабочая смена / пауза"
	body.add_child(label(game.session.date_text()+"  /  "+game.session.period(),23))
	body.add_child(label("Заказ: %d из 9 операций завершено" % game.step))
	body.add_child(button("Продолжить работу",close_menu))
	body.add_child(button("Главное меню",func():show_tab("leave")))
	body.add_child(button("Безопасность / журнал происшествий",func():show_tab("incidents")))
	body.add_child(label("Время, производство и движение приостановлены."))
	if game.career.state.active:
		body.add_child(button("Навыки и личный баланс",func():show_tab("skills")))
	else:body.add_child(button("Начать карьеру (новая смена)",func():show_tab("profile")))
	var st=game.production.state
	var row:=HBoxContainer.new();body.add_child(row)
	for pair in [["Очки","glasses"],["Перчатки","gloves"],["Щиток","shield"]]:
		var k:String=pair[1]
		row.add_child(button(pair[0]+(" ✓" if st.get(k) else " –"),func():st.set(k,not st.get(k));refresh()))
	body.add_child(label("Для печей требуется щиток. Игровые правила, не реальная инструкция.",15))
	body.add_child(button("Режим металлообработки: "+("Сложный" if game.metal.state.difficult else "Обычный"),func():game.metal.state.difficult=not game.metal.state.difficult;game.upgrades.state.hard=game.metal.state.difficult;refresh()))

func orders_view()->void:
	title_label.text="Производственный заказ"
	var st=game.production.state
	var c=game.catalog
	body.add_child(label("%s · %s · 2 шт."%[c.product().name,c.material().name],19))
	body.add_child(label("Операция %d/9 · %s"%[game.step,game.jobs[game.step] if game.step<9 else "Отгружено"]))
	body.add_child(label("Комплектующие: %s / %s / %s"%[c.bearing().name,c.bushing().name,c.product().support],15))
	for i in st.units.size():
		var u:Dictionary=st.units[i]
		var status:String=("Годно" if u.defect=="" else {"flash":"Наплыв","underfill":"Недолив","misaligned":"Перекос"}[u.defect]) if u.checked else "ОТК ожидается"
		body.add_child(label("№ %d  ·  Заливка %d%%  ·  Печь %s  ·  Подшипники %d/2  ·  %s"%[i+1,u.fill,"✓" if u.demold else "—",u.bearings,status],16))
	body.add_child(label("Упаковка: %s  ·  Этикетка: %s  ·  Отгружено партий: %d"%["✓" if st.packed else "—","✓" if st.labelled else "—",st.shipments]))
	body.add_child(label("Автоматическая заливка: "+("доступна" if st.auto_unlocked() else "после первой отгрузки")+"  ·  Гальваника: "+("доступна" if st.coating_unlocked() else "после второй отгрузки"),15))
	body.add_child(button("К работе",close_menu))
func slots() -> void:
	title_label.text="Сохранение смены" if tab=="save" else "Загрузка смены"
	for slot in 3:
		var row:=HBoxContainer.new()
		body.add_child(row)
		var list=game.store.candidates(slot)
		var info: String="Свободно" if not game.store.has_files(slot) else "Запись повреждена"
		if not list.is_empty():
			var entry=list[0]
			var stamp:=Time.get_datetime_string_from_unix_time(int(entry.time/1000.0)+10800,true)
			var person:String=entry.data[20].name if entry.data[0]>=10 and entry.data[20].active else "Свободный цех"
			info="%s  ·  %s МСК  ·  этап %d/9%s" % [person,stamp,entry.data[5],"  /  авто" if entry.auto else ""]
			if entry.backup:info+="  /  резерв"
		var l:=label("Слот %d   |   %s" % [slot+1,info],16)
		l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if tab=="save":row.add_child(button("Записать",func():request_slot("save",slot)))
		else:
			var load_btn:=button("Последняя запись",func():request_slot("load",slot))
			load_btn.disabled=list.is_empty()
			row.add_child(load_btn)
			if list.any(func(e):return not e.auto and not e.backup):
				row.add_child(button("Ручная",func():request_slot("manual",slot)))
		var delete:=button("Удалить",func():request_slot("delete",slot))
		delete.disabled=not game.store.has_files(slot)
		row.add_child(delete)
	if tab=="load" and not game.store.read(game.store.LEGACY).is_empty():
		body.add_child(button("Загрузить сохранение версии 0.5.1",func():
			if game.load_shift(game.store.LEGACY):close_menu();game.notify_player("Старая смена восстановлена. Сохрани в новый слот.")
		))
	if pending_action!="":
		var verb: String="Перезаписать" if pending_action=="save" else ("Удалить" if pending_action=="delete" else "Загрузить")
		body.add_child(label("%s слот %d? Текущий несохранённый прогресс может быть потерян." % [verb,pending_slot+1],15))
		var confirmations:=HBoxContainer.new()
		body.add_child(confirmations)
		confirmations.add_child(button("Подтвердить",confirm_slot))
		confirmations.add_child(button("Отмена",func():pending_action="";refresh()))
func request_slot(action: String, slot: int) -> void:
	pending_action=action
	pending_slot=slot
	if action=="save" and not game.store.has_files(slot):confirm_slot()
	else:refresh()
func confirm_slot() -> void:
	var success:=false
	match pending_action:
		"save":success=game.save_to_slot(pending_slot)
		"load":success=game.load_slot(pending_slot)
		"manual":success=game.load_slot(pending_slot,true)
		"delete":success=game.store.erase(pending_slot)
	var action:=pending_action
	pending_action=""
	if success and action!="delete":
		if action=="save" and leave_after_save:
			game.restart();show_tab("home");return
		close_menu()
		game.notify_player("Смена сохранена" if action=="save" else "Смена восстановлена")
	else:
		refresh()
		footer.text="Слот удалён" if success else "Действие не выполнено. Остальные записи не изменены."
func inventory() -> void:
	title_label.text="Личный инвентарь"
	body.add_child(label("Выбери предмет, затем другую ячейку, чтобы переместить его.",15))
	var grid:=GridContainer.new()
	grid.columns=3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	body.add_child(grid)
	for i in game.session.CAPACITY:
		var item=game.session.items[i]
		var desc: String="Пусто" if item==null else "%s ×%d" % [game.session.ITEM_NAMES[item.id],item.count]
		var b:=button("%02d  ·  %s%s" % [i+1,desc,"  ◀" if i==selected_item else ""],func():select_item(i))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y=54
		grid.add_child(b)
func select_item(index: int) -> void:
	if selected_item==-1:
		if game.session.items[index]!=null:selected_item=index
	else:
		game.session.move_item(selected_item,index)
		selected_item=-1
	refresh()
func journal_view() -> void:
	title_label.text="Журнал смены"
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size.y=300
	body.add_child(scroll)
	var list:=VBoxContainer.new()
	scroll.add_child(list)
	for i in range(game.session.journal.size()-1,-1,-1):
		var e=game.session.journal[i]
		list.add_child(label(e.time+"   /   "+e.message,16))
func option_style(btn:Button,active:bool,fill:=true)->Button:
	if fill:btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y=40
	if active:
		var style:=StyleBoxFlat.new();style.bg_color=ACCENT
		style.content_margin_left=12;style.content_margin_right=12;style.content_margin_top=6;style.content_margin_bottom=6
		for state in ["normal","disabled","hover","pressed"]:btn.add_theme_stylebox_override(state,style)
		for state in ["font_color","font_disabled_color","font_hover_color","font_pressed_color","font_focus_color"]:btn.add_theme_color_override(state,PAPER)
	return btn

func settings_nav()->void:
	var line:=HBoxContainer.new();body.add_child(line)
	for pair in [["Графика","display"],["Звук","audio"],["Управление","settings"],["Игра","general"],["Доступность","access"]]:
		var key:String=pair[1];var btn:=button(pair[0],func():show_tab(key))
		btn.disabled=tab==key;line.add_child(option_style(btn,tab==key))

func general_view()->void:
	title_label.text="Настройки / игра";settings_nav()
	body.add_child(label("Автосохранение",20))
	var auto_line:=HBoxContainer.new();body.add_child(auto_line)
	for interval in [0,5,10,15]:
		var b:=button(("Выкл." if interval==0 else "%d мин"%interval)+(" ✓" if game.settings.autosave_minutes==interval else ""),func():
			game.settings.autosave_minutes=interval;game.settings.save();game.reset_autosave_timer();refresh())
		auto_line.add_child(option_style(b,game.settings.autosave_minutes==interval))
	body.add_child(wrap_label("Интервал считается в реальном времени. Автозапись выполняется только во время игры в выбранном слоте.",16))

func slider_setting(key:String,title:String,low:int,high:int,step:int)->void:
	var st=game.settings
	var line:=HBoxContainer.new();body.add_child(line)
	var cap:=label("%s: %d%%"%[title,st.get(key)],17);cap.custom_minimum_size.x=300;line.add_child(cap)
	var slider:=HSlider.new();slider.min_value=low;slider.max_value=high;slider.step=step;slider.value=st.get(key)
	slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL;slider.custom_minimum_size.y=32
	for pair in [["slider","d3c9be"],["grabber_area","84334b"],["grabber_area_highlight","a14b62"]]:
		var bar:=StyleBoxFlat.new();bar.bg_color=Color(pair[1]);bar.content_margin_top=3;bar.content_margin_bottom=3;bar.set_corner_radius_all(3);slider.add_theme_stylebox_override(pair[0],bar)
	# A high-contrast thumb that remains legible on the cream settings panel.
	var img:=Image.create(20,20,false,Image.FORMAT_RGBA8)
	for y in 20:
		for x in 20:
			var d:=Vector2(x-9.5,y-9.5).length();var c:=Color("84334b") if d<6.5 else Color("f3eee7")
			c.a=1.-smoothstep(8.7,9.5,d);img.set_pixel(x,y,c)
	var knob:=ImageTexture.create_from_image(img)
	slider.add_theme_icon_override("grabber",knob);slider.add_theme_icon_override("grabber_highlight",knob)
	line.add_child(slider)
	slider.value_changed.connect(func(v):st.set(key,int(v));cap.text="%s: %d%%"%[title,int(v)];display_apply())

func audio_view()->void:
	title_label.text="Настройки / звук";settings_nav()
	slider_setting("volume","Общая громкость",0,100,5)
	slider_setting("machine_volume","Оборудование",0,100,5)
	slider_setting("ambience_volume","Окружение",0,100,5)
	slider_setting("music_volume","Музыка",0,100,5)
	slider_setting("effects_volume","Шаги и эффекты",0,100,5)
	slider_setting("voice_volume","Голоса",0,100,5)
	var st=game.settings
	var fallback:=button("Системное чтение диалогов"+(" ✓" if st.system_voice else " —"),func():st.system_voice=not st.system_voice;display_apply();refresh())
	fallback.disabled=not game.art.mixer.voice.available();body.add_child(fallback)
	body.add_child(wrap_label("Системное чтение доступно при установленном русском голосе ОС; записи персонажей используются автоматически.",14))
	body.add_child(button("Восстановить настройки звука",func():game.settings.reset_audio();display_apply();refresh()))

func access_view()->void:
	title_label.text="Настройки / доступность";settings_nav()
	var st=game.settings
	for pair in [["subtitles","Субтитры"],["large_subtitles","Крупные субтитры"],["reduced_motion","Уменьшение движения"]]:
		var key:String=pair[0];body.add_child(button(pair[1]+(" ✓" if st.get(key) else " —"),func():st.set(key,not st.get(key));display_apply();refresh()))
	body.add_child(wrap_label("Уменьшение движения отключает искры и покачивание рук. Важные подсказки остаются видимыми при отключённых субтитрах.",16))
	body.add_child(button("Восстановить настройки звука и доступности",func():st.reset_access();display_apply();refresh()))

func settings_view()->void:
	title_label.text="Настройки / управление";settings_nav()
	slider_setting("sensitivity","Чувствительность мыши",50,200,10)
	body.add_child(wrap_label("ЛКМ — действие, ПКМ у сотрудника — темы разговора. Выбери действие для переназначения. Esc отменяет выбор.",15))
	var grid:=GridContainer.new();grid.columns=2
	grid.add_theme_constant_override("h_separation",12);grid.add_theme_constant_override("v_separation",4);body.add_child(grid)
	for action in game.settings.DEFAULTS:
		var desc:String=game.settings.LABELS[action]+"  /  "+game.settings.key_name(action)
		if action==awaiting_key:desc="Нажми новую клавишу…"
		var b:=button(desc,func():awaiting_key=action;refresh())
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;grid.add_child(b)
	body.add_child(button("Вернуть стандартное управление",func():game.settings.reset_keys();game.settings.sensitivity=100;display_apply();game.refresh_help();awaiting_key="";refresh()))

func receive_key(code: int) -> bool:
	if awaiting_key=="":return false
	if code==KEY_ESCAPE:awaiting_key="";refresh();return true
	if game.settings.rebind(awaiting_key,code):
		game.settings.save()
		game.refresh_help()
		awaiting_key=""
		refresh()
	else:footer.text="Клавиша уже занята или зарезервирована. Выбери другую."
	return true


func home_view()->void:
	title_label.text="WHEEL WORKS"
	title_screen.refresh()

func continue_latest()->void:
	var slot:int=title_screen.resume_slot
	if slot>=0 and game.load_slot(slot):
		close_menu();game.notify_player("Смена восстановлена")
	else:show_tab("load")

func start_free()->void:
	game.restart()
	close_menu()

func leave_view()->void:
	title_label.text="Вернуться в главное меню?"
	body.add_child(wrap_label("Несохранённые изменения будут потеряны. Существующие сохранения останутся на месте.",19))
	body.add_child(button("Сохранить и выйти",func():leave_after_save=true;show_tab("save")))
	body.add_child(button("Выйти без сохранения",func():game.restart();show_tab("home")))
	body.add_child(button("Вернуться в смену",func():show_tab("pause")))

func quit_view()->void:
	title_label.text="Выйти из Wheel Works?"
	body.add_child(button("Выйти из игры",func():get_tree().quit()))
	body.add_child(button("Главное меню",func():show_tab("home")))

func free_slot()->int:
	for slot in 3:
		if not game.store.has_files(slot):return slot
	return -1

func profile_view()->void:
	title_label.text="Личное дело / новый сотрудник"
	var line:=HBoxContainer.new();body.add_child(line)
	var edit:=LineEdit.new();edit.text=draft_name;edit.max_length=24;edit.placeholder_text="Имя";edit.size_flags_horizontal=Control.SIZE_EXPAND_FILL;line.add_child(edit)
	edit.text_changed.connect(func(t):draft_name=t)
	var choose:=OptionButton.new()
	for name in ["Тип 1","Тип 2","Тип 3"]:choose.add_item(name)
	choose.select(draft_appearance);line.add_child(choose)
	choose.item_selected.connect(func(i):draft_appearance=i;refresh())
	portrait(draft_appearance,preview_ppe,preview_ppe,false,preview_ppe,252)
	body.add_child(button("Снять каску и очки" if preview_ppe else "Примерить каску и очки",func():preview_ppe=not preview_ppe;refresh()))
	var gait:=OptionButton.new()
	for text in ["Стойка","Ходьба","Бег"]:gait.add_item(text)
	gait.select(0 if preview_speed==0. else (1 if preview_speed<2. else 2));gait.item_selected.connect(func(i):preview_speed=[0.,1.4,2.7][i];refresh());body.add_child(gait)
	body.add_child(label("07:45 · Первый рабочий день. Начало на проходной.",17))
	body.add_child(wrap_label("Карьера начнётся в свободном слоте %d."%(free_slot()+1) if free_slot()>=0 else "Все слоты заняты. Новая карьера останется без автосохранения до ручной записи в выбранный слот.",15))
	if not front:body.add_child(wrap_label("Новая карьера сбросит несохранённую текущую смену.",14))
	body.add_child(button("Начать первый день",func():
		if draft_name.strip_edges().is_empty():footer.text="Введи имя.";return
		game.restart()
		if game.career.start(draft_name,draft_appearance):
			var slot:=free_slot()
			var saved:bool=slot>=0 and game.save_to_slot(slot)
			show_tab("intro")
			opening.play(false)
			if not saved:footer.text="Карьера пока не сохранена. Выбери слот через меню сохранения."
		else:footer.text="Проверь имя персонажа."))
func mission_view()->void:
	title_label.text="Журнал заданий"
	var st=game.career.state
	if not st.active:
		body.add_child(label("В свободном цехе сюжет не активен."))
		body.add_child(button("Начать карьеру",func():show_tab("profile")));return
	if game.campaign.available(game):campaign_view();return
	for i in st.TASKS.size():
		var entry: Array=st.TASKS[i]
		var prefix: String="✓" if i<st.mission else ("▶" if i==st.mission else "·")
		body.add_child(label("%s  %s  %s"%[prefix,entry[0],entry[1]],17))
	if st.mission<8:body.add_child(label(st.TASKS[st.mission][2],15))
	else:
		var p=game.probation
		var line:=HBoxContainer.new();body.add_child(line)
		for i in p.TASKS.size():
			var entry:Array=p.TASKS[i]
			line.add_child(label(("✓ " if i<p.stage else ("▶ " if i==p.stage else "· "))+entry[0],14))
		body.add_child(label(p.TASKS[p.stage][2] if p.stage<8 else "Испытательный срок завершён. Самостоятельная работа доступна.",15))
	if game.facility.unlocked():body.add_child(button("Карьерные задачи",func():show_tab("management")))
	body.add_child(button("Навыки и баланс",func():show_tab("skills")))
func skills_view()->void:
	var st=game.career.state
	title_label.text="Личное дело / навыки"
	body.add_child(label("%s  ·  %s"%[st.name_text,game.probation.rank() if st.mission==8 else "Стажёр"],22))
	portrait(st.appearance,game.helmet,game.production.state.glasses,game.production.state.shield,game.production.state.gloves,182)
	body.add_child(label("Опыт: %d XP   ·   Репутация: %d   ·   Личные средства: %d ₽"%[st.xp,st.reputation,game.facility.personal()],18))
	for i in st.SKILLS.size():
		body.add_child(label("%s  ·  %s"%[st.SKILLS[i],"Освоено на вводном уровне" if st.skills[i] else "Не освоено"]))
	body.add_child(label("Расчёт первой смены: "+("получен" if st.paid else "ожидается"),16))
	if st.mission==8:
		var p=game.probation
		body.add_child(label("%s · %d XP · Баланс %d ₽ · Репутация %d"%[p.rank(),st.xp+p.xp,game.facility.personal(),st.reputation-p.errors+game.metal.state.reputation],16))
	body.add_child(button("Коллектив",func():show_tab("staff")))
	body.add_child(button("К заданиям",func():show_tab("missions")))
	if game.facility.unlocked():body.add_child(button("Предприятие",func():show_tab("enterprise")))
func briefing_view()->void:
	title_label.text="Сергей / вводный инструктаж"
	var st=game.career.state
	if not st.active or st.mission!=3:
		body.add_child(label("Инструктаж завершён."));body.add_child(button("Продолжить",close_menu));return
	var question: Array=st.QUESTIONS[st.correct]
	body.add_child(label("Вопрос %d/3"%(st.correct+1)))
	body.add_child(label(question[0],19))
	for i in 2:
		body.add_child(button(question[i+1],func():
			var success:bool=game.career.respond(i)
			if not success:
				refresh();footer.text="Неверный ответ. Сергей просит повторить.";return
			refresh()))
	body.add_child(label("Учебные правила игры, не реальная аттестация.",14))


func portrait(appearance:int,h:bool,g:bool,shield:bool,gloves:bool,height:float)->void:
	var frame:=SubViewportContainer.new();frame.custom_minimum_size=Vector2(280,height);frame.stretch=true
	body.add_child(frame)
	var viewport:=SubViewport.new();viewport.size=Vector2i(640,350);viewport.own_world_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;frame.add_child(viewport)
	var scene:=Node3D.new();viewport.add_child(scene)
	preview_rig=Worker.new();scene.add_child(preview_rig);preview_rig.setup("trainee",appearance);preview_rig.equipment(h,g,shield,gloves)
	var cam:=Camera3D.new();scene.add_child(cam);cam.position=Vector3(0,1.08,3.8);cam.look_at(Vector3(0,.93,0));cam.current=true;cam.fov=39.
	if tab=="profile" and preview_speed==0.:
		cam.position=Vector3(.32,1.52,1.23);cam.look_at(Vector3(0,1.41,0));cam.fov=36.
	var light:=DirectionalLight3D.new();scene.add_child(light);light.rotation_degrees=Vector3(-35,-30,0);light.light_energy=1.6
	var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("514c4c");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("eee3d7");env.environment.ambient_light_energy=.7;scene.add_child(env)

func _process(dt:float)->void:
	if opening.visible:opening.advance(dt);return
	if visible and is_instance_valid(preview_rig) and tab in ["profile","skills"]:
		preview_rig.animate(dt,preview_speed if tab=="profile" else 0.)


func intro_view()->void:
	title_label.text="Первая смена"
	body.add_child(label("Собери первое колесо и получи оплату",26))
	body.add_child(label("Слева у входа — окно КПП. Посмотри на табличку «Пропуск».",19))
	body.add_child(label("ЛКМ или %s — действие. Удерживай %s для сводки смены."%[game.settings.key_name("interact"),game.settings.key_name("summary")],17))
	body.add_child(label("Движение   %s %s %s %s     •     Обзор   мышь"%[game.settings.key_name("move_forward"),game.settings.key_name("move_left"),game.settings.key_name("move_back"),game.settings.key_name("move_right")],17))
	body.add_child(button("Начать смену",close_menu))

func metal_view()->void:
	var post=game.metal;var st=post.state;var id:String=post.selected;var m:Dictionary=st.machines[id]
	title_label.text=st.NAMES[id]+" / пульт"
	body.add_child(label("%s  ·  Износ %d%%  ·  Готовых деталей %d"%[post.status(id),m.wear,m.total],23))
	body.add_child(label("Допуск: %s  ·  СИЗ: %s"%["есть" if post.enabled(id) else "нет","есть" if post.ppe(id) else "нет"]))
	if id!="lathe":
		var choice:=OptionButton.new();var types:Array=st.BRACKETS.keys()
		for k in types:choice.add_item(st.BRACKETS[k].name+" / "+k)
		choice.select(types.find(st.bracket_type));choice.item_selected.connect(func(i):st.change_bracket(types[i]);refresh());body.add_child(choice)
		body.add_child(label("Следующий пост: %s  ·  Кронштейнов %d/2"%[st.NAMES[st.next_bracket()],st.brackets]))
	var step:String=post.next_action(id)
	var reason:String=post.blocker(id)
	var labels:={"check":"1 / 5    Осмотреть станок","load":"2 / 5    Установить заготовку","secure":"3 / 5    Закрепить деталь","start":"4 / 5    Запустить цикл","unload":"5 / 5    Забрать деталь","service":"Обслужить станок   ·   160 ₽","stop":"Остановить цикл"}
	var guide:={"check":"Проверь готовность поста до загрузки.","load":"Проверка пройдена. Подай заготовку на станок.","secure":"Заготовка на месте. Зафиксируй её перед пуском.","start":"После пуска дождись остановки и снова открой пульт.","unload":"Цикл завершён. Забери деталь для следующей операции.","service":"Узел изношен. После обслуживания повтори осмотр.","stop":"Закрой пульт, чтобы продолжить обработку."}
	body.add_child(wrap_label(reason if reason!="" else guide[step]))
	var action:=button(labels[step],func():
		var ok:bool=post.operate(id,step)
		if ok and step=="unload":close_menu()
		elif visible:refresh())
	action.disabled=reason!=""
	action.custom_minimum_size.y=56
	action.add_theme_font_size_override("font_size",19)
	body.add_child(action)
	if not action.disabled:action.grab_focus()
	if not game.helmet:body.add_child(button("Надеть каску",func():game.helmet=true;refresh()))
	for k in st.REQUIRED[id]:
		if not game.production.state.get(k):
			body.add_child(button("Надеть "+{"glasses":"очки","shield":"щиток","gloves":"перчатки"}[k],func():game.production.state.set(k,true);refresh()))
	if step!="service" and m.wear>0 and not m.loaded and game.facility.business.budget>=160:
		body.add_child(button("Профилактика   ·   160 ₽",func():post.operate(id,"service");refresh()))
func probation_view()->void:
	title_label.text="Сергей / испытательный срок"
	var p=game.probation
	if p.qualified():
		body.add_child(label("Квалификация получена. Доступны самостоятельные заказы и кронштейны.",18))
		body.add_child(button("Получить ежедневное поручение",func():p.daily(game.session.day(),game.production.state.shipments);refresh()))
		if p.daily_day==game.session.day():
			body.add_child(label("Отгрузи ещё одну партию сегодня. "+("Премия получена" if p.daily_done else "Премия 200 ₽")))
			body.add_child(button("Получить премию",func():p.claim_daily(game.session.day(),game.production.state.shipments);refresh()))
		body.add_child(button("В цех",close_menu));return
	body.add_child(label(p.TASKS[p.stage][0]+" · "+p.TASKS[p.stage][2],19))
	match p.stage:
		0:
			body.add_child(label("Какой подшипник предусмотрен для "+game.catalog.product().name+"?"))
			for id in game.catalog.BEARINGS:
				body.add_child(button(game.catalog.BEARINGS[id].name,func():var ok:bool=p.choose(id==game.catalog.hub().bearing);refresh();footer.text="Верно" if ok else "Сверься с каталогом"))
		5:
			body.add_child(label("На контроль пришло колесо с незаполненным объёмом формы. Что произошло?"))
			for i in 3:
				body.add_child(button(["Недолив материала","Перекос подшипника","Ошибка этикетки"][i],func():var ok:bool=p.choose(i==0);refresh();footer.text="Верно" if ok else "Сергей объясняет причину. Попробуй снова."))
		6:
			if p.urgent_deadline<0:body.add_child(button("Принять поручение · 8 игровых часов",func():p.begin_urgent(game.session.minutes,game.production.state.shipments);refresh()))
			else:body.add_child(label("Осталось %.0f игровых минут. Премия 300 ₽."%maxf(0,p.urgent_deadline-game.session.minutes)))
		7:
			var q:Array=p.QUESTIONS[p.correct];body.add_child(label("Вопрос %d/3: %s"%[p.correct+1,q[0]]))
			for i in 2:body.add_child(button(q[i+1],func():var ok:bool=p.answer(i);refresh();footer.text="Верно" if ok else "Экзамен начинается заново"))
		_:
			if p.stage==4:body.add_child(label("Годных колёс: %d / 5"%((game.production.state.shipments-p.shipment_base)*2)))
	body.add_child(button("В цех",close_menu))
func incidents_view()->void:
	title_label.text="Журнал безопасности"
	var st=game.metal.state
	body.add_child(label("Штрафы на металлопостах: %d ₽ · Репутация: %d"%[st.penalty,st.reputation]))
	if st.incidents.is_empty():body.add_child(label("Нарушений на новых постах нет."))
	for i in range(maxi(0,st.incidents.size()-5),st.incidents.size()):
		var row:Dictionary=st.incidents[i]
		body.add_child(label(st.NAMES[row.station]+": "+row.reason,15))
		if not row.reviewed:
			var causes:=OptionButton.new();causes.add_item("Указать причину происшествия")
			for cause in st.CAUSES:causes.add_item(cause)
			causes.item_selected.connect(func(n):
				if n==0:return
				var ok:bool=st.review(i,n-1)
				if ok:game.session.emit_event("safety","Причина зарегистрирована: "+row.reason)
				refresh();footer.text="Разбор завершён" if ok else "Причина не совпадает с обстоятельствами")
			body.add_child(causes)
		else:body.add_child(label("Разбор завершён",14))
func gate_shift_view()->void:
	title_label.text="КПП / конец дня"
	body.add_child(label("Следующий рабочий день начнётся в 07:45."))
	body.add_child(button("Домой / новая смена",func():
		if game.next_shift():close_menu()
		else:footer.text="Заверши активные операции, дождись расчёта."))
	body.add_child(button("Остаться",close_menu))

func enterprise_view()->void:
	title_label.text="Компьютер мастера / производство"
	var fac=game.facility;var b=fac.business
	if not fac.unlocked():body.add_child(label("Доступ после квалификационного экзамена."));return
	body.add_child(label("Бюджет предприятия: %d ₽  ·  Личный кошелёк: %d ₽"%[b.budget,fac.personal()],20))
	var x=fac.management
	body.add_child(label("Доход %d  ·  Расход %d  ·  Результат %d ₽"%[b.revenue-x.borrowed,b.expense-x.principal_paid,b.revenue-b.expense-x.borrowed+x.principal_paid],16))
	body.add_child(label("Энергия %d · Обслуживание %d · Закупки %d · Аренда %d ₽"%[b.energy,b.repairs,b.purchases,b.rent_cost],15))
	var row:=HBoxContainer.new();body.add_child(row)
	for pair in [["Заказы","enterprise_orders"],["Закупки","enterprise_supply"],["Станки","enterprise_machines"],["Отчёт","enterprise_report"],["Коллектив","staff"]]:
		row.add_child(button(pair[0],func():show_tab(pair[1])))
	body.add_child(label("Аренда дополнительного помещения: "+("действует" if b.rented else "не оформлена")))
	if not b.rented:body.add_child(button("Арендовать · 1 800 ₽ / 7 дней",func():b.lease(game.session.day());fac.sync();refresh()))
	var row2:=HBoxContainer.new();body.add_child(row2)
	for pair in [["Управление","management"],["Логистика","logistics"],["Модернизация","upgrades"],["ТО / загрузка","maintenance"],["Учёт склада","stock_audit"]]:row2.add_child(button(pair[0],func():show_tab(pair[1])))
	if game.campaign.available(game):body.add_child(button("Кампания и поручения",func():show_tab("campaign")))
	body.add_child(button("В цех",close_menu))
func staff_view()->void:
	title_label.text="Сотрудники / текущая смена"
	var c=game.career
	body.add_child(label("Смена: "+game.session.period(),18))
	for i in c.workers.size():
		body.add_child(label(c.PERSON_NAMES[i],19))
		body.add_child(label("%s · Квалификация %d/5 · %s"%[c.TRAITS[i],game.facility.management.staff[i].skill if game.facility.management.active and game.facility.management.staff.has(i) else c.SKILLS[i],c.staff_status(i)],15))
	body.add_child(button("Управление коллективом",func():show_tab("team")))
	body.add_child(button("Назад",func():show_tab("skills")))
func enterprise_orders()->void:
	title_label.text="Специальные заказы"
	if game.facility.management.active:queue_view();return
	var b=game.facility.business
	if b.contract.is_empty():
		for k in b.RECIPE:
			body.add_child(button({"precision":"Прецизионная деталь","heavy":"Крупная ступица","plate":"Пластина кронштейна"}[k]+" · %d ₽"%b.REVENUE[k],func():var ok:bool=b.accept(k);refresh();footer.text="Принято" if ok else "Необходимо оборудование и аренда"))
	else:
		body.add_child(label("Заказ: %s · Операции %d/2"%[b.contract,b.phase],20))
		body.add_child(label("Следующий станок: "+b.NAMES.get(b.next_station(),"Готово к отгрузке")))
		body.add_child(label("Прямые затраты: %d ₽ · Выручка по договору: %d ₽"%[b.contract_cost,b.REVENUE[b.contract]]))
		body.add_child(button("Отгрузить специальный заказ",func():b.ship();refresh()))
	body.add_child(button("Назад",func():show_tab("enterprise")))
func enterprise_supply()->void:
	title_label.text="Закупки и склад"
	var b=game.facility.business;var names={"steel":"Металл","insert":"Оснастка","electrode":"Электроды","blank":"Заготовки","water":"Вода"}
	var m=game.facility.management
	body.add_child(label("Касса: %d ₽  ·  цена закупки за 5 единиц"%b.budget,18))
	for k in b.SUPPLIES:
		var r:=HBoxContainer.new();body.add_child(r)
		var incoming:=0
		for d in b.deliveries:
			if d.id==k:incoming+=d.qty
		var l:=label("%s: %d (+%d в пути) · учёт %d ₽/шт."%[names[k],b.stock[k],incoming,b.unit_cost(k)],15);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;r.add_child(l)
		for supplier in b.SUPPLIERS:
			var q:Dictionary=b.quote(k,5,supplier)
			r.add_child(button("%s · %d ₽"%[b.SUPPLIERS[supplier],q.cost],func():mg_action(func():return b.order_from(k,5,game.session.minutes,supplier))))
	body.add_child(label("Эконом: 240 мин / Стандарт: 120 мин / Экспресс: 30 мин",15))
	for d in b.deliveries:
		body.add_child(label("%s ×%d · %s · через %.0f мин"%[names[d.id],d.qty,b.SUPPLIERS[d.get("supplier","standard")],maxf(0.,d.due-game.session.minutes)],14))
	if m.active:body.add_child(button("Политика автозакупок",func():show_tab("finance")))
	body.add_child(button("Назад",func():show_tab("enterprise")))
func enterprise_machines()->void:
	title_label.text="Расширение / оборудование"
	var f=game.facility;var b=f.business
	for id in b.NAMES:
		var r:=HBoxContainer.new();body.add_child(r);var l:=label("%s · %s"%[b.NAMES[id],"установлен" if id in b.installed else "%d ₽"%b.PRICE[id]],16);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;r.add_child(l)
		if id not in b.installed:r.add_child(button("Купить",func():b.buy(id);f.sync();refresh()))
	body.add_child(button("Назад",func():show_tab("enterprise")))
func enterprise_report()->void:
	title_label.text="Отчёт и загрузка станков"
	var b=game.facility.business
	var m=game.facility.management
	body.add_child(label("Результат без основного долга: %d ₽ · Спецзаказов: %d"%[b.revenue-b.expense-m.borrowed+m.principal_paid,b.contracts_done],18))
	body.add_child(label("Последний заказ: %s · Себестоимость %d ₽ · Маржа %+d ₽"%[b.last_contract,b.last_cost,b.last_profit],16))
	var largest:="";var seconds:=-1.
	for id in b.installed:
		var machine:Dictionary=b.machines[id];body.add_child(label("%s · %d циклов · %.1f с · износ %d%%"%[b.NAMES[id],machine.cycles,machine.seconds,machine.wear],15))
		if machine.seconds>seconds:largest=id;seconds=machine.seconds
	body.add_child(label("Наибольшая накопленная загрузка: "+b.NAMES.get(largest,"—"),15))
	for row in b.ledger.slice(maxi(0,b.ledger.size()-3)):body.add_child(label("%s: %+d ₽"%[row.name,row.amount],14))
	body.add_child(button("Назад",func():show_tab("enterprise")))
func advanced_view()->void:
	var f=game.facility;var b=f.business;var id:String=f.selected;var m:Dictionary=b.machines[id]
	title_label.text=b.NAMES[id]+" / специальный пост"
	body.add_child(label("Цикл %s · Износ %d%% · Программа %d"%["готово" if m.ready else str(m.left),m.wear,m.program+1],20))
	var step:=""
	var msg:=""
	var program:int=b.RECIPE.keys().find(b.contract)
	if m.running:step="stop";msg="Выйди из пульта, чтобы продолжить цикл."
	elif game.facility.management.assigned!=-1:msg="Заказ уже выполняет сотрудник. Проверь очередь заказов."
	elif not f.state.power:msg="Восстанови питание цеха."
	elif not game.helmet or not game.production.state.glasses:msg="Нужны каска и очки. Проверь защиту в меню смены."
	elif id not in b.installed or (b.PRICE[id]>0 and not b.rented):msg="Проверь аренду помещения и установку станка на компьютере мастера."
	elif m.ready:step="unload"
	elif m.wear>=90:step="service";msg="Стоимость обслуживания 160 ₽."
	elif b.contract=="":msg="Выбери специальный заказ на компьютере мастера."
	elif b.next_station()!=id:msg="Следующий пост — "+b.NAMES.get(b.next_station(),"сдача заказа")
	elif not m.checked:step="check"
	elif not m.loaded and b.stock[b.MATERIALS[id]]<1:msg="Закажи материал на компьютере мастера в разделе закупок."
	elif not m.loaded:step="load"
	elif m.program!=program:step="program";msg="Для этого заказа нужна программа %d. Кнопка переключает их по кругу."%(program+1)
	elif not m.secured:step="secure"
	else:step="start";msg="Энергия на цикл — %d ₽. После пуска пульт закроется."%b.POWER[id]
	if msg!="":body.add_child(wrap_label(msg))
	if step!="":
		var names:={"check":"Осмотреть пост","load":"Подать заготовку","program":"Переключить программу","secure":"Закрепить деталь","start":"Запустить цикл","stop":"Остановить цикл","unload":"Забрать деталь","service":"Обслужить станок"}
		var next:=button(names[step],func():
			if not f.operate(id,step):body.add_child(wrap_label("Проверь остаток средств на счёте предприятия."));return
			if step=="unload":close_menu()
			elif visible:refresh())
		next.custom_minimum_size.y=54;body.add_child(next)
	body.add_child(button("В цех",close_menu))
func needs_view()->void:
	var f=game.facility;var st=f.state
	title_label.text="Кулер" if tab=="cooler" else "Автомат"
	body.add_child(label("Кошелёк: %d ₽ · Еда %d · Вода %d · Энергия %d"%[f.personal(),st.food,st.water,st.energy],18))
	if tab=="cooler":
		body.add_child(label("Порций воды: %d"%st.water_servings))
		body.add_child(button("Выпить воду",func():st.drink();refresh()))
		body.add_child(button("Заменить бутыль со склада",func():st.refill(f.business);refresh()))
	else:
		for pair in [["Снек","snack"],["Кофе","coffee"],["Энергетик","energy"]]:body.add_child(button("%s · %d ₽"%[pair[0],st.COST[pair[1]]],func():st.vending(pair[1],f.personal());refresh()))
	body.add_child(button("Закрыть",close_menu))

func mg_action(action:Callable)->void:
	var ok:bool=action.call()
	game.facility.sync();game.career.sync();refresh()
	footer.text="Выполнено" if ok else "Недоступно: проверь условия, баланс и текущий заказ"
func management_view()->void:
	title_label.text="Управление / карьерный рост"
	var m=game.facility.management
	if not game.facility.unlocked():body.add_child(label("Сначала пройди квалификационный экзамен."));return
	if not m.active:
		body.add_child(label("После квалификации можно взять ответственность за коллектив и бюджет."))
		body.add_child(button("Начать управленческую карьеру",func():mg_action(func():return game.facility.business.contract.is_empty() and m.start(game.session.day()))))
	else:
		body.add_child(label(m.role()+"  ·  Рейтинг предприятия %d/100"%m.rating,21))
		body.add_child(label("Бригадир: завершить обучение ученика (%d/1)"%m.trained))
		body.add_child(label("Мастер: выполнить заказ силами коллектива (%d/1)"%m.team_done))
		body.add_child(label("Директор: 3 заказа (%d/3), рейтинг ≥55 (%d)"%[m.completed,m.rating]))
		body.add_child(label("Владелец: выкупить производство за 14 000 ₽"))
		body.add_child(button("Получить повышение",func():mg_action(m.promote)))
		var row:=HBoxContainer.new();body.add_child(row)
		for p in [["Рынок","market"],["Очередь","queue"],["Коллектив","team"],["Финансы","finance"]]:row.add_child(button(p[0],func():show_tab(p[1])))
		if m.notice!="":body.add_child(label(m.notice,15))
	body.add_child(button("Назад",func():show_tab("enterprise")))
func market_view()->void:
	title_label.text="Рынок / заказчики"
	var m=game.facility.management;var b=game.facility.business
	body.add_child(button("Найти предложения на сегодня",func():mg_action(func():return m.search(game.session.day(),game.session.minutes))))
	for j in m.offers:
		var r:=HBoxContainer.new();body.add_child(r)
		var l:=label("%s · %s ×%d · %d ₽/партия"%[j.customer,m.TITLES[j.recipe],j.batches,j.price],15);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;r.add_child(l)
		r.add_child(button("Принять",func():mg_action(func():return m.enqueue(j.id,game.session.minutes))))
		r.add_child(button("Торг −5%",func():market_bid(j.id,-5)))
		r.add_child(button("Торг +8%",func():market_bid(j.id,8)))
		body.add_child(label("Осталось %.0f мин · %s · конкурент %d ₽ · спрос %d%%"%[maxf(0.,j.due-game.session.minutes),"Срочный" if j.urgent else "Обычный",m.rival_quote(j),m.demand(j.recipe,m.market_day)],14))
	for i in 3:
		var recipe:String=b.RECIPE.keys()[i]
		body.add_child(label("%s · предложение конкурента %d ₽ / %s"%[m.COMPETITORS[i],m.market_quote(recipe,i,game.session.day()),m.TITLES[recipe]],14))
	if game.campaign.available(game):body.add_child(button("Тендер / конкуренты",func():show_tab("tender")))
	body.add_child(button("Очередь заказов",func():show_tab("queue")))
	body.add_child(button("Назад",func():show_tab("management")))
func market_bid(id:int,percent:int)->void:
	var m=game.facility.management
	var ok:bool=m.bid(id,game.session.minutes,percent)
	refresh();footer.text="Тендер выигран" if ok else m.notice if not m.notice.is_empty() else "Предложение недоступно"
func queue_view()->void:
	title_label.text="Диспетчерская / очередь"
	var m=game.facility.management;var b=game.facility.business
	if not m.active:body.add_child(button("Начать управление",func():show_tab("management")));return
	body.add_child(label("Узкое место: "+m.bottleneck(b,game.facility.state.power),15))
	var plan:Dictionary=m.plan(b)
	body.add_child(label("Остаток выручки %d ₽ · предстоящие прямые затраты ≈ %d ₽"%[plan.receipts,plan.direct],15))
	var deficits:Array[String]=[]
	for id in plan.shortage:
		if plan.shortage[id]>0:deficits.append("%s ×%d"%[id,plan.shortage[id]])
	if not deficits.is_empty():body.add_child(label("Дефицит с учётом поставок: "+", ".join(deficits),15))
	if not plan.missing.is_empty():body.add_child(label("Недоступные посты: "+", ".join(plan.missing.map(func(id):return b.NAMES[id])),15))
	if not m.current.is_empty():
		var j:Dictionary=m.current
		body.add_child(label("№%d · %s · партия %d/%d · операция %d/2"%[j.id,m.TITLES[j.recipe],j.done+1,j.batches,b.phase],19))
		body.add_child(label("Срок: %.0f мин · качество %d%% · %s"%[j.due-game.session.minutes,j.quality,"Исполнитель: "+m.NAMES[m.assigned] if m.assigned!=-1 else "Самостоятельно"]))
		var id:String=b.next_station()
		if id!="":
			var mat:String=b.MATERIALS[id];body.add_child(label("Следующий пост: %s · запас %s %d · износ %d%%"%[b.NAMES[id],mat,b.stock[mat],b.machines[id].wear],15))
		elif b.phase==2:body.add_child(button("Отгрузить готовую партию",func():mg_action(func():return m.finish_batch(b,game.session.minutes))))
		if m.assigned!=-1:body.add_child(button("Снять назначение (ручное управление)",func():m.stop_assignment();refresh()))
		elif m.rank>=1:
			var r:=HBoxContainer.new();body.add_child(r)
			for i in m.STAFF:
				if m.staff[i].employed:r.add_child(button(m.NAMES[i],func():mg_action(func():return m.assign(i))))
	else:body.add_child(button("Запустить первый заказ из очереди",func():mg_action(func():return m.begin(b))))
	var scroll:=ScrollContainer.new();scroll.custom_minimum_size.y=140;body.add_child(scroll)
	var list:=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(list)
	for index in m.queue.size():
		var j=m.queue[index];var r:=HBoxContainer.new();list.add_child(r)
		var l:=label("№%d · %s ×%d · %d ₽"%[j.id,m.TITLES[j.recipe],j.batches,j.price],15);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;r.add_child(l)
		if index>0:r.add_child(button("Выше",func():mg_action(func():return m.prioritize(index))))
		r.add_child(button("Отказ",func():mg_action(func():return m.cancel(index))))
	body.add_child(button("Рынок",func():show_tab("market")))
	body.add_child(button("Назад",func():show_tab("management")))
func team_view()->void:
	title_label.text="Коллектив / управление"
	var m=game.facility.management;var b=game.facility.business
	if not m.active:body.add_child(button("Начать управление",func():show_tab("management")));return
	body.add_child(label("Ученик: %s · Наставник: %s"%[m.NAMES.get(m.learner,"не выбран"),m.NAMES.get(m.instructor,"Сергей" if m.instructor==0 else "—")],16))
	for i in m.STAFF:
		var w:Dictionary=m.staff[i];var r:=HBoxContainer.new();body.add_child(r)
		var l:=label("%s · %s · навык %d/5 · %d ₽"%[m.NAMES[i],"в штате" if w.employed else "уволен",w.skill,w.salary],16);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;r.add_child(l)
		if w.employed:
			r.add_child(button("Учить",func():mg_action(func():return m.teach(b,i,game.session.minutes))))
			if m.rank>=1:r.add_child(button("Уволить",func():mg_action(func():return m.fire(i))))
			var other:=HBoxContainer.new();body.add_child(other)
			other.add_child(label("Мотивация %d · усталость %d"%[w.motivation,w.fatigue],14))
			if m.rank>=1:
				other.add_child(button("−50 ₽",func():mg_action(func():return m.salary(i,maxi(150,w.salary-50)))))
				other.add_child(button("+50 ₽",func():mg_action(func():return m.salary(i,mini(420,w.salary+50)))))
		elif m.rank>=1:r.add_child(button("Нанять",func():mg_action(func():return m.hire(b,i))))
	body.add_child(button("Назад",func():show_tab("management")))
func finance_view()->void:
	title_label.text="Финансы / развитие"
	var m=game.facility.management;var b=game.facility.business
	body.add_child(label("Касса %d ₽ · кредитный долг %d ₽ · задолженность по зарплате %d ₽"%[b.budget,m.debt,m.arrears],19))
	body.add_child(label("ФОТ %d ₽ · проценты %d ₽ · премии %d ₽ · штрафы %d ₽"%[m.wages,m.interest,m.bonuses,m.penalties],16))
	body.add_child(label("Рекламации %d · к возврату %d ₽ · рейтинг %d/100"%[m.returns,m.refund_due,m.rating],16))
	var row:=HBoxContainer.new();body.add_child(row)
	row.add_child(button("Кредит 5 000 ₽",func():mg_action(func():return m.finance(b,5000,game.session.day()))))
	row.add_child(button("Погасить 1 000 ₽",func():mg_action(func():return m.repay(b))))
	row.add_child(button("Оплатить возвраты",func():mg_action(func():return m.refund(b))))
	body.add_child(label("Денежный поток: %+d ₽ · ближайший ФОТ %d ₽ · свободно после обязательств %d ₽"%[b.revenue-b.expense,m.payroll_forecast(),b.budget-m.arrears-m.refund_due-m.payroll_forecast()],15))
	body.add_child(label("Тендеры: %d выиграно · %d проиграно · %d не принято при обновлении"%[m.strategy.wins,m.strategy.losses,m.strategy.expired],15))
	body.add_child(button("Автозакупка по очереди: "+("вкл." if m.auto_buy else "выкл."),func():m.auto_buy=not m.auto_buy;refresh()))
	var policy:=HBoxContainer.new();body.add_child(policy)
	for supplier in b.SUPPLIERS:
		policy.add_child(button(("✓ " if m.strategy.supplier==supplier else "")+b.SUPPLIERS[supplier],func():mg_action(func():return m.set_supply_policy(supplier,m.strategy.reserve,m.strategy.reorder))))
	body.add_child(button("Резерв кассы: %d ₽ (изменить)"%m.strategy.reserve,func():mg_action(func():return m.set_supply_policy(m.strategy.supplier,[1500,3000,500][[500,1500,3000].find(m.strategy.reserve)],m.strategy.reorder))))
	body.add_child(button("Страховой запас: %d шт. (изменить)"%m.strategy.reorder,func():mg_action(func():return m.set_supply_policy(m.strategy.supplier,m.strategy.reserve,[4,6,2][[2,4,6].find(m.strategy.reorder)]))))
	body.add_child(button("Выкупить помещение · 14 000 ₽" if not m.owned else "Помещение в собственности",func():mg_action(func():return m.buy_property(b,game.session.day()))))
	body.add_child(button("Продвижение бренда · 600 ₽ · уровень %d/5"%m.brand,func():mg_action(func():return m.advertise(b))))
	if m.insolvency:body.add_child(button("Антикризисная помощь",func():mg_action(func():return m.rescue(b,game.session.day()))))
	for j in m.history.slice(maxi(0,m.history.size()-3)):
		body.add_child(label("№%d · %s · выручка %d ₽ · прямые затраты %d ₽"%[j.id,j.result,j.payout,j.cost],14))
	body.add_child(button("Назад",func():show_tab("management")))

func logistics_view()->void:
	title_label.text="Логистика / тяжёлые грузы"
	var l=game.logistics;var st=l.state;var b=game.facility.business
	body.add_child(label("Бюджет %d ₽ · перемещено грузов %d · контакты %d · аварии %d"%[b.budget,st.delivered,st.collisions,st.incidents],17))
	if not st.hall:
		body.add_child(label("Отдельный логистический модуль за восточной стеной дополнительного цеха."))
		body.add_child(button("Открыть модуль · 6 000 ₽",func():mg_action(func():var ok:bool=st.expand(b);l.sync();return ok)))
	else:
		for id in st.TYPES:
			var r:=HBoxContainer.new();body.add_child(r)
			var w:Dictionary=st.fleet[id]
			var label_node:=label("%s · %d кг · %s"%[st.NAMES[id],st.CAPACITY[id],"Авария" if w.fault else ("Куплен" if w.bought else "Доступен по этапам")],16);label_node.size_flags_horizontal=Control.SIZE_EXPAND_FILL;r.add_child(label_node)
			if not w.bought:r.add_child(button("Купить · %d ₽"%st.PRICE[id],func():mg_action(func():var ok:bool=st.buy(b,id,game.production.state.shipments,not game.career.state.active);l.sync();return ok)))
			elif w.fault:r.add_child(button("Эвакуация · 250 ₽",func():mg_action(func():var ok:bool=st.repair(b,id);l.sync();return ok)))
		body.add_child(label("Груз %d кг · %s · подъёмник %.2f м"%[st.mass,{"idle":"нет","source":"на площадке","carried":"на вилах","platform":"на подъёмнике","delivered":"принят"}[st.cargo],st.platform],17))
		var r:=HBoxContainer.new();body.add_child(r)
		for n in st.MASS.size():r.add_child(button("Задание · %d кг"%st.MASS[n],func():mg_action(func():return st.order(n))))
		body.add_child(label("Подойди сзади к технике, T — взять / отпустить. W/S — ход, A/D — поворот. Используй кнопки груза и вил из подсказки.",14))
	body.add_child(button("Назад",func():show_tab("enterprise")))
func upgrades_view()->void:
	title_label.text="Модернизация / автоматизация"
	var u=game.upgrades;var st=u.state;var b=game.facility.business
	for id in st.PRICES:
		var r:=HBoxContainer.new();body.add_child(r)
		var l:=label(st.TITLES[id],16);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;r.add_child(l)
		if id not in st.installed:r.add_child(button("Купить · %d ₽"%st.PRICES[id],func():mg_action(func():var ok:bool=st.buy(b,id);u.sync();return ok)))
		else:r.add_child(label("Установлен",15))
	body.add_child(button("Автоматический маршрут: "+("вкл." if st.enabled else "выкл."),func():u.set_enabled(not st.enabled);refresh()))
	body.add_child(label("Операции линии: %d · отгрузки за время работы: %d · %s"%[st.line_ops,st.line_shipments,u.last_action],14))
	if game.facility.management.rank>=2:body.add_child(button("Вторая смена (17–23) · 600 ₽: "+("вкл." if st.second_shift else "выкл."),func():st.second_shift=not st.second_shift;refresh()))
	body.add_child(button("Назад",func():show_tab("enterprise")))
func maintenance_view()->void:
	title_label.text="Обслуживание / загрузка станков"
	var u=game.upgrades;var st=u.state;var b=game.facility.business
	var scroll:=ScrollContainer.new();scroll.custom_minimum_size.y=310;body.add_child(scroll)
	var list:=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(list)
	var names={"saw":"Пила","prep":"Дробеструй","manual":"Ручная заливка","auto":"Автозаливка","air":"Компрессор","press":"Пресс","assembly":"Сборка","dispatch":"Отгрузка","oven0":"Печь 1","oven1":"Печь 2","oven2":"Печь 3","oven3":"Печь 4"}
	for id in st.POSTS:
		var r:=HBoxContainer.new();list.add_child(r)
		var wear:int=st.wear[id];var cycles:int=st.cycles[id]
		if game.metal.state.machines.has(id):wear=game.metal.state.machines[id].wear;cycles=game.metal.state.machines[id].total
		if b.machines.has(id):wear=b.machines[id].wear;cycles=b.machines[id].cycles
		var l:=label("%s · %.1f с · %d операций · износ %d%%"%[names.get(id,b.NAMES.get(id,game.metal.state.NAMES.get(id,id))),st.seconds[id],cycles,wear],15);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;r.add_child(l)
		if id in st.EXTRA and wear>0:r.add_child(button("ТО · 120 ₽",func():mg_action(func():return st.service(b,id,u.busy(id)))))
	body.add_child(button("Сложный режим: "+("вкл." if st.hard else "выкл."),func():st.hard=not st.hard;game.metal.state.difficult=st.hard;refresh()))
	body.add_child(button("Назад",func():show_tab("enterprise")))
func stock_audit_view()->void:
	title_label.text="Склад / движение материалов"
	var st=game.upgrades.state;var b=game.facility.business;st.reconcile(b.stock,game.session.minutes)
	for id in b.SUPPLIES:
		body.add_child(label("%s · нач. %d · приход %d · расход %d · остаток %d"%[id,st.base[id],st.inbound[id],st.outbound[id],st.inventory[id]],16))
	for e in st.ledger.slice(maxi(0,st.ledger.size()-4)):body.add_child(label("%s: %+d · игровая минута %.0f"%[e.id,e.delta,e.time],14))
	body.add_child(button("Закупки",func():show_tab("enterprise_supply")))
	body.add_child(button("Назад",func():show_tab("enterprise")))


# Campaign screens remain usable independently of the current production post.
func wrap_label(value:String,size:int=16)->Label:
	var t:=label(value,size)
	t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x=650
	return t
func campaign_action(action:Callable)->void:
	var ok:bool=action.call()
	game.facility.sync();game.career.sync();refresh()
	footer.text="Принято" if ok else "Условия не выполнены. Проверь задание и бюджет."
func campaign_view()->void:
	var c=game.campaign
	title_label.text="Кампания / "+str(16+c.stage)+" из 64"
	if not c.available(game):
		body.add_child(label("Продолжение доступно после экзамена M16."))
		body.add_child(button("В журнал",func():show_tab("missions")));return
	if c.completed():
		body.add_child(label(c.ENDINGS[c.ending],24))
		body.add_child(wrap_label(c.END_TEXT[c.ending]))
		body.add_child(label("Все 64 миссии завершены. Заказы, персонал и развитие остаются доступны."))
		body.add_child(button("Продолжить свободную игру",close_menu))
	else:
		var t:Array=c.TASKS[c.stage]
		body.add_child(label(c.CHAPTERS[floori(c.stage/6.0)],15))
		body.add_child(label(c.title(),23))
		var link:=campaign_link(t[2])
		if not c.ready(game) and not link.is_empty():
			body.add_child(button(link[0],func():show_tab(link[1])))
		body.add_child(wrap_label(t[1]))
		body.add_child(label("Результат: %d / %d · грант предприятию %d ₽"%[mini(c.value(game,t[2]),t[3]),t[3],t[4]]))
		if c.stage==46:
			if c.final_won:body.add_child(label("Две партии приняты заказчиком."))
			elif c.final_id>=0:body.add_child(label("Контракт №%d в очереди / производстве."%c.final_id))
			else:body.add_child(button("Принять финальный контракт",func():campaign_action(func():return c.final_offer(game))))
		if c.stage==47:
			for i in c.ENDINGS.size():
				var btn:=button(c.ENDINGS[i],func():campaign_action(func():return c.select_ending(game,i)))
				btn.disabled=not c.ending_available(game,i);body.add_child(btn)
		else:
			var claim:=button("Сдать задание",func():campaign_action(func():return c.claim(game)));claim.disabled=not c.ready(game);body.add_child(claim)
		var scroll:=ScrollContainer.new();scroll.custom_minimum_size.y=125;body.add_child(scroll)
		var list:=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(list)
		for i in range(floori(c.stage/6.0)*6,mini(c.TASKS.size(),floori(c.stage/6.0)*6+6)):
			list.add_child(label("%s M%02d  %s"%["✓" if i<c.stage else ("▶" if i==c.stage else "·"),i+17,c.TASKS[i][0]],15))
	var row:=HBoxContainer.new();body.add_child(row)
	for pair in [["Поручения","side"],["События"+(" •" if c.event_id>=0 else ""),"events"],["Достижения","achievements"],["Предприятие","enterprise"]]:
		row.add_child(button(pair[0],func():show_tab(pair[1])))
func side_view()->void:
	title_label.text="Поручения коллег"
	var c=game.campaign
	if c.side>=0:
		var t:Array=c.SIDES[c.side];body.add_child(label(t[0],22));body.add_child(wrap_label(t[1]))
		body.add_child(label("%d / %d · награда %d ₽ в бюджет"%[maxi(0,c.value(game,t[2])-c.side_base),t[3],t[4]]))
		var claim:=button("Получить награду",func():campaign_action(func():return c.claim_side(game)))
		claim.disabled=c.value(game,t[2])-c.side_base<t[3];body.add_child(claim)
		body.add_child(button("Отказаться",func():c.cancel_side();refresh()))
	else:
		for i in c.SIDES.size():
			var t:Array=c.SIDES[i];var r:=HBoxContainer.new();body.add_child(r)
			var l:=label("%s · %s · %d ₽"%[t[0],t[1],t[4]],15);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;r.add_child(l)
			var btn:=button("Принять",func():campaign_action(func():return c.accept_side(game,i)))
			btn.disabled=c.side_days[i]>=game.session.day();r.add_child(btn)
	body.add_child(label("Выполнено поручений: %d"%c.side_done))
	body.add_child(button("К кампании",func():show_tab("campaign")))
func events_view()->void:
	title_label.text="Внеплановые ситуации"
	var c=game.campaign
	if c.event_id<0:body.add_child(label("Сейчас новых ситуаций нет. Следи за журналом в рабочие дни."))
	else:
		var e:Array=c.EVENTS[c.event_id]
		body.add_child(label(e[0],22));body.add_child(wrap_label(e[1]))
		body.add_child(button(e[2],func():campaign_action(func():return c.handle_event(game,true))))
		body.add_child(button(e[3],func():campaign_action(func():return c.handle_event(game,false))))
	body.add_child(label("Решено ситуаций: %d"%c.events_done))
	body.add_child(button("К кампании",func():show_tab("campaign")))
func achievements_view()->void:
	var c=game.campaign
	title_label.text="Достижения / %d из %d"%[c.achievements.size(),c.ACHIEVEMENTS.size()]
	var scroll:=ScrollContainer.new();scroll.custom_minimum_size.y=300;body.add_child(scroll)
	var list:=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(list)
	for a in c.ACHIEVEMENTS:
		list.add_child(label("%s %s  ·  %d/%d"%["✓" if a[0] in c.achievements else "○",a[1],mini(c.value(game,a[2]),a[3]),a[3]],17))
	body.add_child(button("К кампании",func():show_tab("campaign")))
func tender_view()->void:
	title_label.text="Рынок / конкурс поставщиков"
	var c=game.campaign;var m=game.facility.management;var b=game.facility.business
	var day:int=game.session.day();var rival:int=m.competing_price("precision",day%3,day)
	body.add_child(label("ТехПарк · прецизионная деталь · одна партия",21))
	body.add_child(label("Конкурент: %s · %d ₽"%[m.COMPETITORS[day%3],rival]))
	body.add_child(wrap_label("Сравниваются цена, рейтинг и бренд. Победа добавляет реальный заказ в очередь. Одна заявка за день, доступно бригадиру."))
	for i in [0,5,10]:
		var btn:=button("Предложить %d ₽ (−%d%%)"%[roundi(float(b.REVENUE.precision)*(1.-i/100.)),i],func():campaign_action(func():return c.tender(game,i)))
		btn.disabled=c.tender_day==day or m.rank<1;body.add_child(btn)
	body.add_child(label("Побед: %d · проигрышей: %d"%[c.tender_wins,c.tender_losses]))
	body.add_child(button("Назад",func():show_tab("market")))

func display_apply()->void:
	game.apply_display_settings();game.settings.save()
func display_view()->void:
	title_label.text="Настройки / графика";settings_nav()
	var st=game.settings
	body.add_child(label("Качество 3D",19))
	var r:=HBoxContainer.new();body.add_child(r)
	for i in 3:
		r.add_child(option_style(button(["Низкое","Среднее","Высокое"][i]+(" ✓" if st.quality==i else ""),func():st.quality=i;display_apply();refresh()),st.quality==i))
	body.add_child(wrap_label("Низкое: без теней и искр. Среднее: тени солнца, 2× MSAA. Высокое: тени рабочих светильников, 4× MSAA.",14))
	body.add_child(label("Режим экрана",19))
	var r2:=HBoxContainer.new();body.add_child(r2)
	for i in 2:
		r2.add_child(option_style(button(["Оконный","Полноэкранный"][i]+(" ✓" if st.window_mode==i else ""),func():st.window_mode=i;display_apply();refresh()),st.window_mode==i))
	body.add_child(label("Размер окна",19))
	var res:=HBoxContainer.new();body.add_child(res)
	for i in st.WINDOW_SIZES.size():
		var dims:Vector2i=st.WINDOW_SIZES[i]
		var btn:=button("%d × %d"%[dims.x,dims.y]+(" ✓" if st.window_preset==i else ""),func():st.window_preset=i;display_apply();refresh())
		btn.disabled=st.window_mode==1
		res.add_child(option_style(btn,st.window_preset==i))
	body.add_child(label("Ограничение частоты кадров",19))
	var r3:=HBoxContainer.new();body.add_child(r3)
	for rate in [30,60,120,0]:
		r3.add_child(option_style(button(("Без ограничения" if rate==0 else "%d FPS"%rate)+(" ✓" if st.frame_limit==rate else ""),func():st.frame_limit=rate;display_apply();refresh()),st.frame_limit==rate))
	body.add_child(button("Вертикальная синхронизация"+(" ✓" if st.vsync else " —"),func():st.vsync=not st.vsync;display_apply();refresh()))
	body.add_child(button("Восстановить графические настройки",func():st.reset_display();display_apply();refresh()))

func campaign_link(key:String)->Array:
	match key:
		"management","rank","rating","contracts":return ["Управление предприятием","management"]
		"trained","salary","team":return ["Управление бригадой","team"]
		"inbound":return ["Заказать материалы","enterprise_supply"]
		"rented":return ["Открыть компьютер мастера","enterprise"]
		"heavy","plate","edm":return ["Специальные заказы","enterprise_orders"]
		"hall","jack","stacker","forklift","delivered":return ["Перейти в логистику","logistics"]
		"repairs":return ["Обслуживание оборудования","maintenance"]
		"dip","cnc_lathe","cnc_mill","laser":return ["Покупка станков","enterprise_machines"]
		"owned","ready","auto_buy","brand":return ["Финансы предприятия","finance"]
		"events_done":return ["Открыть события","events"]
		"side_done":return ["Выбрать поручение","side"]
		"shipments","ending","final_won":return []
	return ["Модернизация и автоматизация","upgrades"]
