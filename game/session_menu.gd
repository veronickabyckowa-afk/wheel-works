extends Control
var game: Node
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

func setup(owner_game: Node) -> void:
	game=owner_game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new()
	shade.color=Color("151c28df")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	panel.custom_minimum_size=Vector2(790,480)
	var style:=StyleBoxFlat.new()
	style.bg_color=PAPER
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
	top.add_child(button("Закрыть  ·  Esc",close_menu))
	var rule:=HSeparator.new()
	card.add_child(rule)
	var nav:=HBoxContainer.new()
	card.add_child(nav)
	for pair in [["Смена","pause"],["Сохранить","save"],["Загрузить","load"],["Инвентарь","inventory"],["Журнал","journal"],["Каталог","catalog"],["Заказ","orders"],["Настройки","settings"]]:
		var key: String=pair[1]
		nav.add_child(button(pair[0],func():show_tab(key)))
	body=VBoxContainer.new()
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",7)
	card.add_child(body)
	footer=label("",14)
	card.add_child(footer)
	hide()
func label(value: String, size: int=17) -> Label:
	var l:=Label.new()
	l.text=value
	l.add_theme_color_override("font_color",INK)
	l.add_theme_font_size_override("font_size",size)
	return l
func button(value: String, callback: Callable) -> Button:
	var b:=Button.new()
	b.text=value
	b.custom_minimum_size=Vector2(0,34)
	b.add_theme_font_size_override("font_size",15)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var box:=StyleBoxFlat.new()
		box.bg_color=Color("dfd7ce") if state=="normal" else Color("c4b8ac")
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
	awaiting_key=""
	pending_action=""
	selected_item=-1
	hide()
	Input.mouse_mode=mouse_before
func clear_body() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
func show_tab(which: String) -> void:
	tab=which
	awaiting_key=""
	pending_action=""
	selected_item=-1
	refresh()
func refresh() -> void:
	clear_body()
	footer.text="Активный слот %s  ·  %s  %s МСК" % [str(game.settings.active_slot+1),game.session.date_text(),game.session.time_text()]
	match tab:
		"save","load":slots()
		"inventory":inventory()
		"journal":journal_view()
		"settings":settings_view()
		"catalog":catalog_view()
		"orders":orders_view()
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
	body.add_child(label("Время, производство и движение приостановлены."))
	var st=game.production.state
	var row:=HBoxContainer.new();body.add_child(row)
	for pair in [["Очки","glasses"],["Перчатки","gloves"],["Щиток","shield"]]:
		var k:String=pair[1]
		row.add_child(button(pair[0]+(" ✓" if st.get(k) else " –"),func():st.set(k,not st.get(k));refresh()))
	body.add_child(label("Для печей требуется щиток. Игровые правила, не реальная инструкция.",15))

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
			info="%s МСК  ·  этап %d/9%s" % [stamp,entry.data[5],"  /  авто" if entry.auto else ""]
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
func settings_view() -> void:
	title_label.text="Настройки игры"
	var auto_line:=HBoxContainer.new()
	body.add_child(auto_line)
	auto_line.add_child(label("Автосохранение (реальное время)  "))
	for interval in [0,5,10,15]:
		var b:=button(("Выкл." if interval==0 else "%d мин" % interval)+( " ✓" if game.settings.autosave_minutes==interval else ""),func():
			game.settings.autosave_minutes=interval
			game.settings.save()
			game.reset_autosave_timer()
			refresh())
		auto_line.add_child(b)
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",3)
	body.add_child(grid)
	for action in game.settings.DEFAULTS:
		var desc: String=game.settings.LABELS[action]+"  /  "+game.settings.key_name(action)
		if action==awaiting_key:desc="Нажми новую клавишу…"
		var b:=button(desc,func():awaiting_key=action;refresh())
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	body.add_child(button("Вернуть стандартное управление",func():game.settings.reset_keys();game.settings.save();game.refresh_help();awaiting_key="";refresh()))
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
