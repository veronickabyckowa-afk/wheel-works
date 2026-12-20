extends Node3D
const Model=preload("res://practice_model.gd")
const Materials=preload("res://art_material.gd")
var design:=preload("res://shop_design.gd").new()
var geo:=Model.new()
var game:Node
var cache:Dictionary={}
var wear:Array=[]
var emitters:Dictionary={}
var fx:Dictionary={}
var task_lights:Array=[]
var probes:Array=[]
var clock:=0.
var motion:=preload("res://machine_motion.gd").new()
var sounds:Dictionary={}
func setup(owner:Node,hall:Node3D)->void:
	game=owner;add_child(geo);geo.setup()
	for pair in [["cream","d4c7b3"],["navy","283a50"],["burgundy","713646"],["concrete","a59a89"],["paper","eee6d4"],["brass","b69c74"],["tyre","2a2a2b"],["window","536574"]]:
		geo.material(pair[0],pair[1],.12,.62)
	add_child(design)
	design.setup(hall)
	retexture(hall)
	# Lathe machines were reparented before the hall material pass.
	for group in game.lathe_detail.groups:retexture(group)
	for maker in [game.lathe_detail.model,game.saw.model,game.prep.model,game.production.model,game.metal.geo,game.facility.geo,game.logistics.geo,game.handling.model,game.forms.model,geo]:finish_materials(maker)
	add_child(motion);motion.setup(game,hall)
	build_reflections()
	# Physical models retain existing colliders. Art details never narrow the lanes.
	build_facade();build_floor();build_office();build_lighting();build_effects();build_audio()
func finish_materials(maker:Node)->void:
	for id in maker.colors:
		var mat:StandardMaterial3D=maker.colors[id]
		if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or mat.emission_enabled or mat.albedo_texture!=null:continue
		if id in ["steel","zip","brass"] or mat.metallic>.65:Materials.apply_to(mat,"steel",4.,false)
		elif id in ["rubber","tyre","glove"]:Materials.apply_to(mat,"rubber",6.,false)
		elif id in ["wood"]:Materials.apply_to(mat,"wood",2.,false)
		elif id in ["fabric","seam"]:Materials.apply_to(mat,"cloth",6.,false)
		elif id in ["concrete"]:Materials.apply_to(mat,"concrete",1.3)
		elif id in ["paint","blue","red","dark","navy","burgundy","cream"]:Materials.apply_to(mat,"paint",2.5,false)
		elif id=="poly":Materials.apply_to(mat,"polymer",4.,false)
		elif id=="cardboard":Materials.apply_to(mat,"cardboard",3.,false)
func build_reflections()->void:
	# Baked-once reflection volumes: no dynamic mirror-like redraw each frame.
	for spec in [[Vector3(-3.8,2.1,-11),Vector3(14.,6.,22.)],[Vector3(-2.,2.4,-27),Vector3(16.,6.,14.)],[Vector3(6.,2.4,-9),Vector3(8.,6.,19.)],[Vector3(19.,2.4,-14),Vector3(14.,6.,27.)]]:
		var p:=ReflectionProbe.new();add_child(p);p.position=spec[0];p.size=spec[1];p.box_projection=true;p.interior=true;p.intensity=.58;p.cull_mask=1;p.update_mode=ReflectionProbe.UPDATE_ONCE;probes.append(p)
func classify(name:String)->String:
	var n:=name.to_lower()
	if "concrete" in n or "slab" in n:return "concrete"
	if "beech" in n or "wood" in n:return "wood"
	if "rubber" in n or "cable" in n:return "rubber"
	if "cast iron" in n or "abrasive" in n:return "cast"
	if "cardboard" in n:return "cardboard"
	if "polyurethane" in n or "plastic" in n:return "polymer"
	if "steel" in n or "nickel" in n or "stainless" in n or "bronze" in n:return "steel"
	if "glass" in n or "window" in n or "smoked" in n or "light diffuser" in n:return ""
	return "paint"
func retexture(root:Node)->void:
	for child in root.get_children():
		if child is MeshInstance3D and child.mesh!=null:
			for i in child.mesh.get_surface_count():
				var m:Material=child.get_active_material(i)
				if not m is StandardMaterial3D:continue
				var name:String=m.resource_name
				if name.is_empty():continue
				var kind:=classify(name)
				if str(child.name).begins_with("Grinding abrasive wheel"):kind="cast"
				if kind.is_empty():continue
				var key:=name+kind
				if not cache.has(key):
					var copy:StandardMaterial3D=m.duplicate()
					if kind=="concrete":copy.albedo_color=Color("938e85")
					if name in ["Bone","Offwhite industrial enamel"]:copy.albedo_color=Color("e2d7c5")
					if "Lower walls" in name:copy.albedo_color=Color("3b5069")
					if "Beech" in name:copy.albedo_color=Color("a98d71")
					if "Roof /" in name:copy.albedo_color=Color("919ba4")
					if "Ink" in name:copy.albedo_color=Color("27364a")
					if "Garnet" in name:copy.albedo_color=Color("803750")
					if "Ultramarine" in name:copy.albedo_color=Color("305574")
					Materials.apply_to(copy,kind,{"concrete":1.4,"wood":2.1,"steel":4.8,"rubber":5.5,"cast":5.2}.get(kind,3.8))
					cache[key]=copy
				child.set_surface_override_material(i,cache[key])
		retexture(child)
func build_floor()->void:
	# Fine control joints in the slab, kept below the painted pedestrian markings.
	for z in [-6.,-12.,-18.,-24.,-30.]:
		for x in [-4.6,4.6]:geo.box(self,Vector3(x,.002,z),Vector3(8.7,.002,.013),"concrete")
	for x in [16.,20.,24.]:
		geo.box(self,Vector3(x,.002,-14),Vector3(.013,.002,27.5),"concrete")
	var im:=Image.create(64,64,false,Image.FORMAT_RGBA8)
	var rng:=RandomNumberGenerator.new();rng.seed=722
	var wear_noise:=FastNoiseLite.new();wear_noise.seed=722;wear_noise.frequency=.10
	for y in 64:
		for x in 64:
			var d:=Vector2((x-31.5)/32.,(y-31.5)/32.).length()
			var opacity:=pow(maxf(0.,1.-d),1.8)*(.08+.17*smoothstep(-.4,.45,wear_noise.get_noise_2d(x,y))+.02*rng.randf())
			im.set_pixel(x,y,Color(.25,.20,.16,opacity))
	var stain:=StandardMaterial3D.new();stain.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;stain.albedo_texture=ImageTexture.create_from_image(im);stain.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for p in [Vector3(-6.25,.004,-7.2),Vector3(-6.25,.004,-11.2),Vector3(-6.25,.004,-15.2),Vector3(-5.3,.004,-19.2),Vector3(-5.4,.004,-23.5),Vector3(-5.3,.004,-31.0),Vector3(4.5,.004,-2.8),Vector3(5.1,.004,-28.3),Vector3(20,.004,-9.6)]:
		var plane:=PlaneMesh.new();plane.size=Vector2(1.8,1.2);var m:=MeshInstance3D.new();m.mesh=plane;m.material_override=stain;add_child(m);m.position=p;wear.append(m)
func build_facade()->void:
	# Coherent brick / muted indigo / ivory identity. Shared with interior wayfinding.
	for x in [-5.4,5.4]:
		geo.box(self,Vector3(x,4.35,.13),Vector3(7.05,3.8,.08),"cream")
		geo.box(self,Vector3(x,1.7,.15),Vector3(7.05,1.6,.09),"burgundy")
		for i in 12:geo.box(self,Vector3(x-3.3+i*.60,4.35,.19),Vector3(.025,3.7,.025),"brass")
	for y in [4.1,4.32]:geo.box(self,Vector3(0,y,.15),Vector3(3.65,.18,.16),"navy")
	for x in [-1.77,1.77]:geo.box(self,Vector3(x,2.1,.15),Vector3(.18,4.2,.15),"navy")
	# Building number and high-quality original lettermark; no filler labels.
	geo.box(self,Vector3(4.6,3.10,.24),Vector3(2.2,.72,.07),"navy")
	geo.text_plate(self,Vector3(4.6,3.17,.284),"WW  /  01",56,.003)
	geo.text_plate(self,Vector3(4.6,2.93,.284),"ПРОИЗВОДСТВО",30,.0021)
	# Bay markings and approach lanes within the existing yard, away from checkpoint.
	for x in [3.6,6.1,8.5]:geo.box(self,Vector3(x,.007,4.4),Vector3(.055,.014,4.8),"paper")
	for z in [2.,6.8]:geo.box(self,Vector3(6.05,.007,z),Vector3(4.9,.014,.055),"paper")
	for z in [2.4,3.2,4.0,4.8,5.6]:geo.box(self,Vector3(2.5,.007,z),Vector3(.055,.014,.5),"paper")
	# A compact parked service van. Static visual only, reserved parking bay.
	var van:=geo.node(self,Vector3(7.2,0,4.28));geo.box(van,Vector3(0,.82,0),Vector3(1.65,1.22,3.4),"cream")
	geo.box(van,Vector3(0,1.43,.57),Vector3(1.6,.73,1.35),"cream")
	geo.box(van,Vector3(0,1.54,1.25),Vector3(1.43,.46,.045),"window")
	for side in [-1,1]:
		geo.box(van,Vector3(side*.832,1.54,.66),Vector3(.027,.42,.90),"window")
		geo.box(van,Vector3(side*.837,.92,-.65),Vector3(.015,.26,1.38),"navy")
		for z in [-1.05,1.05]:
			geo.cylinder(van,Vector3(side*.80,.30,z),.31,.19,"tyre",Vector3(0,0,PI/2))
			geo.cylinder(van,Vector3(side*.91,.30,z),.15,.025,"steel",Vector3(0,0,PI/2))
	geo.box(van,Vector3(0,.49,1.74),Vector3(1.62,.19,.12),"dark")
	for x in [-.57,.57]:geo.box(van,Vector3(x,.91,1.718),Vector3(.32,.17,.04),"white")
	geo.body(van,Vector3(0,.95,0),Vector3(1.7,1.9,3.5))
	# Existing yard left of the booth: striped loading area, kept free of props.
	for x in [-8.35,-5.3]:
		geo.box(self,Vector3(x,.008,4.6),Vector3(.055,.014,5.2),"paper")
	for z in [2.,7.2]:geo.box(self,Vector3(-6.825,.008,z),Vector3(3.05,.014,.055),"paper")
	for i in 7:geo.box(self,Vector3(-8.1+i*.40,.009,2.26),Vector3(.06,.015,.52),"burgundy",Vector3(0,PI/4,0))
	geo.text_plate(self,Vector3(-6.8,1.95,.28),"РАЗГРУЗКА",42,.0023)
func build_office()->void:
	# Props sit on the current desk and material shelves, no new walk-blocking geometry.
	geo.box(self,Vector3(-6.0,4.45,-32.95),Vector3(.45,.018,.23),"dark")
	geo.box(self,Vector3(-6.0,4.475,-32.95),Vector3(.41,.013,.19),"navy")
	for i in 8:geo.box(self,Vector3(-6.18+i*.052,4.485,-32.96),Vector3(.036,.008,.15),"dark")
	geo.box(self,Vector3(-5.60,4.45,-33.16),Vector3(.27,.025,.32),"paper")
	geo.box(self,Vector3(-5.60,4.468,-33.16),Vector3(.24,.006,.29),"white")
	geo.cylinder(self,Vector3(-6.66,4.50,-33.0),.045,.11,"burgundy")
	geo.box(self,Vector3(-7.3,5.27,-33.73),Vector3(1.14,.67,.06),"navy")
	geo.text_plate(self,Vector3(-7.3,5.42,-33.69),"ПЛАН СМЕНЫ",34,.0018)
	for i in 3:geo.box(self,Vector3(-7.3,5.27-i*.12,-33.69),Vector3(.85,.055,.006),"paper")
	for idx in 3:
		var p:=Vector3(-1.85+idx*.65,4.88,-34.25)
		geo.box(self,p,Vector3(.23,.11,.015),"paper")
		geo.text_plate(self,p+Vector3(0,0,.009),["A / ОСНОВА","B / ОТВЕРДИТЕЛЬ","C / ДОБАВКА"][idx],23,.00085,true)
	geo.box(self,Vector3(-.2,4.35,-33.95),Vector3(.31,.18,.26),"wood")
	geo.box(self,Vector3(-.2,4.46,-33.80),Vector3(.18,.07,.012),"paper")
	for i in 4:geo.ring(self,Vector3(5.5+i*.20,4.47,-33.05),.09,.044,.07,"steel")
func build_lighting()->void:
	# Task luminaires have separate color temperatures and shadow budget.
	var diffuser:=geo.material("diffuser","f8ecd5",0.,.42)
	diffuser.emission_enabled=true
	diffuser.emission=Color("fff1d2")
	diffuser.emission_energy_multiplier=1.5
	for p in [Vector3(-6.2,2.62,-8),Vector3(-6.2,2.62,-12),Vector3(-6.2,2.62,-16),Vector3(-5.3,2.9,-20.2),Vector3(-5.4,2.8,-24.3),Vector3(-5.3,3.1,-32),Vector3(4.75,2.8,-3.45),Vector3(6.55,3.2,-22.3),Vector3(5.1,2.8,-29.3),Vector3(4.2,2.7,-32.1),Vector3(7.4,2.6,-31.7)]:
		geo.box(self,p,Vector3(.56,.08,.20),"dark")
		geo.box(self,p+Vector3(0,-.045,0),Vector3(.46,.018,.15),"diffuser")
		var top:=3.6 if p.z< -28. else 6.57
		for side in [-1,1]:
			geo.cylinder(self,Vector3(p.x+side*.21,(p.y+top)*.5,p.z),.008,top-p.y,"dark",Vector3.ZERO,8)
		var l:=SpotLight3D.new();add_child(l);l.position=p+Vector3(0,-.08,0);l.rotation.x=-PI/2;l.spot_range=4.;l.spot_angle=55.;l.light_energy=1.8 if p.x<0 else 2.15;l.light_color=Color("fff3e5") if p.x<0 else Color("e1ebff");l.shadow_bias=.045;l.shadow_normal_bias=.55;l.light_specular=.7;l.set_meta("nominal_energy",l.light_energy);task_lights.append(l)
	game.daylight_sun.shadow_enabled=true
	game.daylight_sun.shadow_bias=.06;game.daylight_sun.shadow_normal_bias=.65;game.daylight_sun.directional_shadow_max_distance=45.
func build_effects()->void:
	var specs:Dictionary={
		"weld":[Vector3(-5.235,1.055,-32.0),"spark",Vector3(.3,.55,.7)],
		"grind":[Vector3(-5.83,1.33,-24.03),"spark",Vector3(.15,-.15,1)],
		"laser":[game.facility.POSTS.laser+Vector3(0,-.3,.35),"spark",Vector3(.4,.1,.4)],
		"lathe":[Vector3(-6.48,1.16,-8),"chip",Vector3(.3,.2,.6)],
		"mill":[Vector3(-5.3,1.50,-19.72),"chip",Vector3(.6,.15,.4)],
		"drill":[Vector3(7.4,1.11,-31.45),"chip",Vector3(.6,.22,.1)],
		"saw":[Vector3(-1.65,1.04,-10.3),"chip",Vector3(.5,.2,.1)]}
	for id in specs:
		var spec:Array=specs[id];var effect:=preload("res://machine_fx.gd").new();add_child(effect);effect.position=spec[0];effect.setup(spec[1],spec[2]);fx[id]=effect
func sample_sound(kind:String)->AudioStreamWAV:
	if sounds.has(kind):return sounds[kind]
	var rng:=RandomNumberGenerator.new();rng.seed=kind.hash()
	var rate:=22050;var data:=PackedByteArray();data.resize(rate*2)
	var base:float={"motor":55.,"air":100.,"cut":140.,"weld":180.,"heat":45.}[kind]
	for i in rate:
		var t:=float(i)/rate
		var sample:float=(sin(TAU*base*t)*.50+sin(TAU*base*2.*t)*.18+sin(TAU*base*3.*t)*.08+rng.randf_range(-.20,.20))*.30
		var v:=clampi(int(sample*32767.),-32768,32767);data.encode_s16(i*2,v)
	var wav:=AudioStreamWAV.new();wav.format=AudioStreamWAV.FORMAT_16_BITS;wav.mix_rate=rate;wav.data=data;wav.loop_mode=AudioStreamWAV.LOOP_FORWARD;wav.loop_begin=0;wav.loop_end=rate;sounds[kind]=wav;return wav
func audio(id:String,p:Vector3,kind:String)->void:
	var a:=AudioStreamPlayer3D.new();add_child(a);a.position=p;a.stream=sample_sound(kind);a.volume_db=-23.;a.unit_size=2.2;a.max_distance=18.;emitters[id]=a
func build_audio()->void:
	for id in game.metal.POSTS:audio(id,game.metal.POSTS[id],"weld" if id=="weld" else "cut" if id=="grind" else "motor")
	for id in game.facility.POSTS:audio(id,game.facility.POSTS[id],"cut" if id=="laser" else "motor")
	audio("saw",Vector3(-1.65,1.,-10.3),"cut");audio("prep",Vector3(5.55,1.,-12.8),"air");audio("auto",Vector3(6.55,1.,-22.3),"motor");audio("press",Vector3(4.2,1.,-32.1),"air");audio("air",Vector3(2.35,.8,-34.4),"air")
	for i in 4:audio("oven%d"%i,[Vector3(7.84,1.,-1.6),Vector3(7.84,1.,-3.4),Vector3(7.84,1.,-5.4),Vector3(6.7,1.,-10.5)][i],"heat")
func tick(dt:float)->void:
	clock+=dt
	motion.sync(dt)
	var active:Dictionary={}
	for id in game.metal.state.machines:active[id]=game.metal.state.machines[id].running or (id=="lathe" and game.busy>0.)
	for id in game.facility.business.machines:active[id]=game.facility.business.machines[id].running
	active.saw=game.saw.state.running;active.prep=game.prep.state.running;active.auto=game.production.state.auto_time>0.;active.press=game.production.state.press_time>0.;active.air=game.production.state.compressor
	for i in 4:active["oven%d"%i]=game.production.state.ovens[i].running
	for id in emitters:
		var a:AudioStreamPlayer3D=emitters[id]
		if active.get(id,false) and game.facility.state.power and not a.playing:a.play()
		elif (not active.get(id,false) or not game.facility.state.power) and a.playing:a.stop()
	for id in fx:
		var n:Node3D=fx[id]
		n.visible=active.get(id,false) and game.facility.state.power and game.settings.quality>0 and not game.settings.reduced_motion
		if n.visible:
			if id=="weld":n.position.z=-32.065+.144*motion.progress("weld")
			if id=="lathe":n.position.x=-6.48+motion.joints.carriage.position.x*game.lathe_detail.SCALE.x
			n.animate(clock,game.settings.quality)
	var on:bool=game.facility.state.power
	if design.powered!=on:
		design.switch_lights(on)
		geo.colors.diffuser.emission_energy_multiplier=1.5 if on else 0.
		for lamp in task_lights:lamp.light_energy=lamp.get_meta("nominal_energy") if on else 0.
		for lamp in game.ceiling_lamps:lamp.visible=on
		for lamp in game.lathe_detail.get_children():
			if lamp is SpotLight3D:lamp.visible=on
func mute()->void:
	for a in emitters.values():a.stop()
	for n in fx.values():n.hide()
