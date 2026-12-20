extends Control
# A separate camera leaves the player's pose, shift clock and saved state intact.
const Title=preload("res://title_screen.gd")
const CUTS=[
	[4.9,4,"Сергей, у нашей тележки опять колесо запело.",Vector3(2.3,1.84,9.6),Vector3(.4,3.2,0),62.],
	[5.1,0,"Паш, она у тебя с понедельника на бис выходит.",Vector3(-1.3,1.65,-3.6),Vector3(-3.13,1.42,-5.28),42.],
	[4.9,4,"Смеёшься? Меня в бухгалтерии уже по звуку узнают.",Vector3(-5.1,1.65,-6.6),Vector3(-6.48,1.13,-8),38.],
	[5.6,0,"Ладно. Сегодня у нас пополнение. Соберём тебе новое колесо.",Vector3(-2.3,1.6,-3.8),Vector3(-3.13,1.48,-5.28),37.],
	[5.4,0,"А ты за пропуском? Подойди к окошку слева. Я у токарных.",Vector3(.1,1.65,7.8),Vector3(-2.05,1.52,5.1),54.]
]
var squeak:=AudioStreamPlayer.new()
var menu:Control
var cam:Camera3D
var actor:Label
var line:Label
var skip:Button
var replay:=false
var shot:=-1
var elapsed:=0.
var saved_yaw:=0.
var paused:=false
var pause_button:Button
func setup(owner_menu:Control)->void:
	menu=owner_menu
	add_child(squeak);squeak.bus="WW Effects";squeak.stream=wheel_sound();squeak.volume_db=-12.
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cam=Camera3D.new();menu.game.add_child(cam);cam.near=.04;cam.cull_mask=3
	menu.game.camera.make_current()
	for bottom in [false,true]:
		var bar:=ColorRect.new();bar.color=Color("090e17");add_child(bar)
		bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE if bottom else PRESET_TOP_WIDE)
		if bottom:bar.offset_top=-150
		else:bar.offset_bottom=64
	actor=menu.title_screen.copy("",17,Color("e594a5"),true);add_child(actor)
	line=menu.title_screen.copy("",24,Title.TEXT);add_child(line)
	for l in [actor,line]:
		l.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.offset_left=96;l.offset_right=-96
	actor.offset_top=-130;actor.offset_bottom=-98;line.offset_top=-91;line.offset_bottom=-8
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var head:=HBoxContainer.new();add_child(head);head.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	head.offset_left=42;head.offset_right=-42;head.offset_top=10;head.offset_bottom=54
	var nameplate:Label=menu.title_screen.copy("ПЕРВАЯ СМЕНА     /     07:45",16,Title.MUTED,true);head.add_child(nameplate);nameplate.size_flags_horizontal=SIZE_EXPAND_FILL
	pause_button=menu.button("Пауза",toggle);head.add_child(pause_button)
	skip=menu.button("Пропустить   Esc",finish);head.add_child(skip)
	hide()
func play(review:bool)->void:
	replay=review;paused=false;pause_button.text="Пауза"
	menu.title_screen.hide();menu.center.hide();menu.shade.hide()
	menu.game.shift_hud.hide()
	saved_yaw=menu.game.career.mentor.rotation.y
	show();cam.make_current();cut(0);squeak.play()
func toggle()->void:
	paused=not paused;squeak.stream_paused=paused;pause_button.text="Продолжить" if paused else "Пауза"
	if paused:menu.game.art.mixer.voice.stop()
func cut(index:int)->void:
	if index>=CUTS.size():finish();return
	shot=index;elapsed=0.
	var c:Array=CUTS[shot]
	var voice=menu.game.art.mixer.voice
	voice.stop()
	actor.text=voice.NAMES[c[1]]
	line.text=c[2];line.add_theme_font_size_override("font_size",29 if menu.game.settings.large_subtitles else 24)
	cam.fov=c[5];cam.position=c[3];cam.look_at(c[4])
	voice.speak(actor.text+": "+line.text)
func advance(dt:float)->void:
	if paused or not visible:return
	elapsed+=dt
	var c:Array=CUTS[shot]
	if elapsed>=c[0]:cut(shot+1);return
	var t:=smoothstep(0.,c[0],elapsed)
	if not menu.game.settings.reduced_motion:
		cam.position=c[3].lerp(c[4],t*.11)
	var mentor=menu.game.career.mentor
	var dir:Vector3=cam.position-mentor.position
	if shot in [1,3]:mentor.rotation.y=atan2(dir.x,dir.z)
	for i in [0,1,4,7,8]:
		var rig=menu.game.career.workers[i].rig
		rig.animate(dt,0.,"talk" if c[1]==i else ("lathe" if i==1 else "idle"))
func stop()->void:
	if not visible:return
	hide();squeak.stop();squeak.stream_paused=false;menu.game.art.mixer.voice.stop()
	menu.game.career.mentor.rotation.y=saved_yaw
	menu.game.camera.make_current();shot=-1
func finish()->void:
	stop()
	if replay:menu.show_tab("home")
	else:menu.close_menu()

# Three uneven turns of a squeaky trolley wheel, with a damped axle knock.
func wheel_sound()->AudioStreamWAV:
	const Bank=preload("res://sound_design.gd")
	var samples:=PackedFloat32Array();samples.resize(Bank.RATE*2)
	for j in 3:
		var offset:=int([.0,.48,1.08][j]*Bank.RATE)
		var phase:=0.
		for i in 7200:
			var t:=float(i)/Bank.RATE
			phase+=TAU*(894.+j*36.+117.*sin(t*22.)+29.*sin(t*125.))/Bank.RATE
			var envelope:=smoothstep(.0,.032,t)*(1.-smoothstep(.09,.24,t))
			samples[offset+i]=(.27*sin(phase)+.065*sin(2.03*phase))*envelope+.22*sin(TAU*153.*t)*exp(-45.*t)
	return Bank.wav(samples)
