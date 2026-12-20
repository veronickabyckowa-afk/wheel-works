extends Control
## The home screen shares the exact save and settings actions of the in-game menu.
const BACKDROP=preload("res://assets/ui/wheel.jpg")
const REGULAR=preload("res://assets/ui/Manrope-Regular.ttf")
const BOLD=preload("res://assets/ui/Manrope-Bold.ttf")
const BG=Color("101825")
const TEXT=Color("f1e9d9")
const MUTED=Color("b8c5d0")
var menu:Control
var content:MarginContainer
var family_button:Button
var actions:VBoxContainer
var status:Label
var continue_button:Button
var new_button:Button
var resume_slot:=-1

func setup(owner:Control)->void:
	menu=owner
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var base:=ColorRect.new();base.color=BG;add_child(base);base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var photo:=TextureRect.new()
	photo.texture=BACKDROP;photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(photo)
	photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	photo.anchor_left=0.
	var veil:=TextureRect.new();var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.21,.38,.55,1.])
	ramp.colors=PackedColorArray([Color("080f1cf9"),Color("0a1220f3"),Color("0a1220bb"),Color("10182508"),Color("10182512")])
	var tex:=GradientTexture2D.new();tex.gradient=ramp;tex.width=1024;tex.height=8
	veil.texture=tex;veil.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(veil);veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin:=MarginContainer.new();add_child(margin);margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);content=margin
	for side in ["left","right"]:margin.add_theme_constant_override("margin_"+side,72)
	for side in ["top","bottom"]:margin.add_theme_constant_override("margin_"+side,48)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",0);margin.add_child(column)
	var top:=HBoxContainer.new();column.add_child(top)
	var fill:=Control.new();fill.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(fill)
	top.add_child(copy("0.34",15,MUTED))
	var middle:=HBoxContainer.new();middle.size_flags_vertical=Control.SIZE_EXPAND_FILL;column.add_child(middle)
	var left:=VBoxContainer.new();left.custom_minimum_size.x=386;left.alignment=BoxContainer.ALIGNMENT_CENTER;middle.add_child(left)
	left.add_theme_constant_override("separation",10)
	var stripe:=ColorRect.new();stripe.color=Color("c45068");stripe.custom_minimum_size=Vector2(92,5);stripe.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN;left.add_child(stripe)
	var logo:=copy("WHEEL\nWORKS",86,TEXT,true);logo.add_theme_constant_override("line_spacing",-21);left.add_child(logo)
	left.add_child(copy("Симулятор производства",17,MUTED))
	var gap:=Control.new();gap.custom_minimum_size.y=12;left.add_child(gap)
	family_button=action("Семейная мастерская",func():get_tree().change_scene_to_file("res://family.tscn"),true);left.add_child(family_button)
	actions=VBoxContainer.new();actions.add_theme_constant_override("separation",7);left.add_child(actions)
	continue_button=action("Продолжить карьеру",func():menu.continue_latest(),true);actions.add_child(continue_button)
	new_button=action("Новая карьера на заводе",func():menu.show_tab("profile"),true);actions.add_child(new_button)
	actions.add_child(action("Загрузить сохранение",func():menu.show_tab("load")))
	actions.add_child(action("Свободный цех",func():menu.start_free()))
	actions.add_child(action("Посмотреть вступление",func():menu.opening.play(true)))
	actions.add_child(action("Настройки",func():menu.show_tab("display")))
	actions.add_child(action("Выход",func():menu.show_tab("quit")))
	status=copy("",14,MUTED);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.custom_minimum_size.x=386;left.add_child(status)
	var foot:=HBoxContainer.new();column.add_child(foot)
	foot.add_child(copy("WHEEL WORKS   ©   2026",13,MUTED))
	var gap2:=Control.new();gap2.size_flags_horizontal=Control.SIZE_EXPAND_FILL;foot.add_child(gap2)
	hide()

func copy(value:String,size:int,color:Color,bold:=false)->Label:
	var l:=Label.new();l.text=value;l.add_theme_color_override("font_color",color);l.add_theme_font_size_override("font_size",size)
	l.add_theme_font_override("font",BOLD if bold else REGULAR)
	return l

func action(value:String,callback:Callable,primary:=false)->Button:
	var b:=Button.new();b.text=value;b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size=Vector2(386,46);b.add_theme_font_override("font",BOLD);b.add_theme_font_size_override("font_size",19)
	style_action(b,primary)
	b.pressed.connect(callback)
	return b

func style_action(b:Button,primary:bool)->void:
	for state in ["normal","hover","pressed","focus","disabled"]:
		var s:=StyleBoxFlat.new()
		s.bg_color=Color("91324a") if primary else Color.TRANSPARENT
		if state=="hover":s.bg_color=Color("a14b62") if primary else Color("43556c")
		if state=="pressed":s.bg_color=Color("683047")
		if state=="disabled":s.bg_color=Color("233041")
		s.content_margin_left=20;s.content_margin_right=20;s.content_margin_top=8;s.content_margin_bottom=8
		if state=="focus":s.bg_color=Color.TRANSPARENT;s.border_color=Color("f1e9d9");s.border_width_left=4
		b.add_theme_stylebox_override(state,s)
	b.add_theme_color_override("font_color",TEXT);b.add_theme_color_override("font_hover_color",TEXT);b.add_theme_color_override("font_pressed_color",TEXT)
	b.add_theme_color_override("font_focus_color",TEXT);b.add_theme_color_override("font_disabled_color",Color("8292a4"))

func refresh()->void:
	var latest_time:=-1
	var latest:Dictionary={}
	resume_slot=-1
	for slot in 3:
		var list:Array=menu.game.store.candidates(slot)
		if list.is_empty():continue
		if list[0].time>latest_time:
			latest_time=list[0].time;latest=list[0];resume_slot=slot
	continue_button.disabled=resume_slot<0
	continue_button.visible=resume_slot>=0
	actions.get_child(2).visible=resume_slot>=0
	style_action(new_button,false)
	continue_button.text="Продолжить" if resume_slot>=0 else "Продолжить"
	status.text=""
	if resume_slot>=0:
		var data:Array=latest.data
		var person:String=data[20].name if data[0]>=10 and data[20].active else "Свободный цех"
		status.text="%s  ·  Слот %d  ·  %s"%[person,resume_slot+1,"автозапись" if latest.auto else "сохранение"]
		if latest.backup:status.text+=" (резерв)"
	show();content.show()
	if continue_button.disabled:family_button.grab_focus()
	else:continue_button.grab_focus()

func backdrop()->void:
	show();content.hide()
