extends CharacterBody3D
var yaw=0.
var pitch=-.18
var stride=0.
var hint=Label.new()
var g
var active=false
func setup(game,layer):
	g=game
	var col=CollisionShape3D.new();col.shape=CapsuleShape3D.new();col.shape.radius=.29;col.shape.height=1.75;col.position.y=.875;add_child(col)
	collision_layer=2;collision_mask=1
	layer.add_child(hint);hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hint.offset_left=-274;hint.offset_right=274;hint.offset_top=23;hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_override("font",g.Title.BOLD);hint.add_theme_font_size_override("font_size",19)
	var bg=StyleBoxFlat.new();bg.bg_color=Color("201f22f3");bg.set_content_margin_all(11);bg.border_width_bottom=2;bg.border_color=Color("d9b891");hint.add_theme_stylebox_override("normal",bg);hint.hide()
func enter():
	if active:return
	position=Vector3(g.post*3.,0,2.4)
	active=true;pitch=-.19;yaw=0.;stride=0.
	if g.post!=g.order.post():yaw=signf(g.post-g.order.post())*1.5
	g.refresh()
func target():
	return g.shop.body.position if g.dropped else Vector3(g.order.post()*3.,0,.44)
func gap():
	var v=target()-position
	return Vector2(v.x,v.z).length()
func use():
	if gap()>2.12:return
	if g.dropped:g.pickup()
	else:g.post=g.order.post();active=false
	g.refresh()
func sync():
	var show_walk=active and g.screen==""
	hint.visible=show_walk;g.side.visible=not show_walk
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if show_walk else Input.MOUSE_MODE_VISIBLE
func look(delta):
	var k=g.settings.sensitivity*.000022
	yaw=wrapf(yaw-delta.x*k,-PI,PI);pitch=clampf(pitch-delta.y*k,-1.23,.81)
func _physics_process(dt):
	if not active or g.screen!="":return
	var axis=Input.get_vector("ww_move_left","ww_move_right","ww_move_forward","ww_move_back")
	walk(axis,dt)
func walk(axis,dt):
	var speed=2.65 if g.order.carrying() and not g.dropped else (5. if Input.is_action_pressed("ww_sprint") else 3.3)
	velocity=Vector3(axis.x,0,axis.y).rotated(Vector3.UP,yaw)*speed
	move_and_slide()
	position.x=clampf(position.x,-1.28,25.25);position.z=clampf(position.z,.91,4.52);position.y=0
	stride+=dt*velocity.length()*3.2
func near_cat():
	return not g.dropped and not g.order.carrying() and position.distance_to(Vector3(1.47,0,4.83))<1.6 and cos(yaw)<-.4
func view():
	var cam=g.cam
	cam.fov=65;cam.far=33;cam.h_offset=0.
	cam.position=position+Vector3.UP*(1.64+(0. if g.settings.reduced_motion else sin(stride)*.018))
	cam.rotation=Vector3(pitch,yaw,0)
	follow(cam)
	var v=target()-position
	var angle=wrapf(atan2(-v.x,-v.z)-yaw,-PI,PI)
	var arrow="↑" if absf(angle)<.36 else ("↶" if angle>0 else "↷")
	var name_text="Подобрать деталь" if g.dropped else g.Order.POSTS[g.order.post()]
	var action=g.settings.key_name("work")+"  "+name_text if gap()<=2.12 else "%s  %s   %.1f м"%[arrow,name_text,gap()]
	hint.text=action+("     ·     "+g.settings.key_name("journal")+"  Маршрут" if not g.dropped else "")+"     ·     "+g.settings.key_name("inspect")+"  Вид"
	if near_cat():hint.text=g.settings.key_name("interact")+"  Шайба     ·     "+g.settings.key_name("journal")+"  Маршрут"
var third=true
var external=false
func follow(cam):
	external=false
	if not third:return
	var pivot=position+Vector3.UP*1.35
	var aim=Basis.from_euler(Vector3(clampf(pitch,-.63,.19),yaw,0))
	var eye=pivot+aim*Vector3(.32,.23,3.55)
	# Keep the orbit on the occupied side of the walls and the machine row.
	var dir=eye-pivot
	var fraction=1.
	for a in [0,1,2]:
		if absf(dir[a])<.001:continue
		var edge=Vector3(25.3,3.21,4.52)[a] if dir[a]>0 else Vector3(-4.18,.57,.72)[a]
		fraction=minf(fraction,(edge-pivot[a])/dir[a])
	var lift=1.-smoothstep(.18,.56,fraction)
	cam.position=pivot+dir*maxf(0.,fraction)*(1.-.31*lift)
	cam.position.y=lerpf(cam.position.y,3.10,lift)
	cam.look_at((pivot+aim*Vector3(.24,-.1,-1.2)).lerp(position+Vector3.UP*.86+aim*Vector3(0,0,-.22),lift))
	cam.fov=55.+10.*lift;external=true
func character(dt):
	var a=g.shop.avatar
	a.visible=external
	if not external:return
	a.position=position
	a.rotation.y=PI+yaw
	a.animate(dt,velocity.length())
	if g.order.carrying() and not g.dropped:
		for s in [-1,1]:
			var suffix="L" if s<0 else "R"
			a.pose("arm"+suffix,-.57,0,s*.08);a.pose("fore"+suffix,-1.13)
