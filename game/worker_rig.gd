extends Node3D
## Original articulated worker. Metric proportions, reusable skeleton and PPE attachments.
const ArtMaterial=preload("res://art_material.gd")
const Anatomy=preload("res://worker_anatomy.gd")
const Real=preload("res://worker_realism.gd")
const Model=preload("res://practice_model.gd")
var geo:=Model.new()
var skeleton:=Skeleton3D.new()
var bones:Dictionary={}
var parts:Dictionary={}
var eye_lids:Array=[]
var eyebrows:Array=[]
var face:MeshInstance3D
var eyes:Array=[]
var identity:=0
var helmet:Node3D
var glasses:Node3D
var shield:Node3D
var glove_nodes:Array=[]
var phase:=0.
var face_time:=0.
var smile_weight:=0.
var focus_weight:=0.
var role:=""
var respirator:Node3D
var welding_mask:Node3D
var tool:Node3D
var bare_hands:Array=[]
var body_variant:=0
var uniform_id:=""
func bone(id:String,parent:String,origin:Vector3)->Node3D:
	var idx:=skeleton.get_bone_count()
	skeleton.add_bone(id);bones[id]=idx
	if not parent.is_empty():skeleton.set_bone_parent(idx,bones[parent])
	skeleton.set_bone_rest(idx,Transform3D(Basis.IDENTITY,origin))
	skeleton.set_bone_pose_position(idx,origin)
	var attachment:=BoneAttachment3D.new();attachment.bone_name=id;skeleton.add_child(attachment)
	parts[id]=attachment
	return attachment
func ell(p:Node3D,at:Vector3,scale_v:Vector3,mat:String)->MeshInstance3D:
	var mesh:=SphereMesh.new();mesh.radius=.5;mesh.height=1.;mesh.radial_segments=24;mesh.rings=12
	var n:=geo.mesh(p,mesh,at,mat);n.scale=scale_v;return n
func sleeve(p:Node3D,at:Vector3,length:float,top:float,bottom:float,mat:String)->void:
	var m:=CylinderMesh.new();m.top_radius=top;m.bottom_radius=bottom;m.height=length;m.radial_segments=24
	geo.mesh(p,m,at,mat)
# A continuous folded band following the slope of the jacket around the neck.
func jacket_collar()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		for corner in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
			var angle:=lerpf(.18,TAU-.18,(i+float(corner[0]))/48.)
			var front:=pow(maxf(cos(angle),0.),6.)
			var edge:=float(corner[1])
			var radius:=lerpf(.065,.115,edge)
			var y:=lerpf(.374-.014*front,.33-.022*front,edge)
			var depth:=lerpf(.063,.094+.016*front,edge)
			st.add_vertex(Vector3(sin(angle)*radius,y,cos(angle)*depth))
	st.generate_normals()
	st.index()
	return st.commit()

func apron_strap(side:int)->ArrayMesh:
	# The path wraps over the top of the shoulder and returns down the back.
	var path:=[Vector2(.244,.160),Vector2(.266,.159),Vector2(.287,.130),
		Vector2(.307,.088),Vector2(.329,.056),Vector2(.338,.024),
		Vector2(.338,-.021),Vector2(.326,-.060),Vector2(.303,-.090),
		Vector2(.264,-.109),Vector2(.215,-.097)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in path.size()-1:
		for corner in [[0,0],[0,1],[1,1],[0,0],[1,1],[1,0]]:
			var point:Vector2=path[row+corner[0]]
			var x:float=side*(.095+maxf(point.x-.27,0.)*.17)+(corner[1]-.5)*.021
			st.add_vertex(Vector3(x,point.x,point.y))
	st.generate_normals()
	st.index()
	return st.commit()

func setup(job:String,variant:int=0,person:int=-1)->void:
	face_time=.5;role=job;body_variant=variant%3;identity=person if person>=0 else [1,3,7][body_variant];add_child(geo);geo.setup();add_child(skeleton)
	geo.material("skin",Real.SKIN[identity],0.,.69)
	geo.material("hair",Real.HAIR[identity],0.,.92)
	geo.material("uniform",{"mentor":"34465b","lathe":"29405a","assembly":"46576b","casting":"655153","warehouse":"4e6170","weld":"524e55","director":"243345","driver":"5b5148","trainee":"3b5068"}.get(job,"344155"),0.,.92)
	geo.material("trim","656975",0.,.86)
	geo.material("collar","222e3d",0.,.94)
	geo.material("leather","3b302b",0.,.85)
	geo.material("lip","935a4e" if variant!=1 else "af756b",0.,.75)
	geo.material("pupil","12191e",0.,.4)
	geo.material("ear","ad735e" if variant!=1 else "c38c78",0.,.8)
	geo.material("reflect","c8c0aa",.22,.55)
	geo.material("visor_dark","212d39",.15,.22)
	geo.material("zip","51585e",.45,.5)
	geo.material("skin_tint","ffffff",0.,.73)
	geo.colors.skin_tint.vertex_color_use_as_albedo=true
	geo.colors.skin_tint.roughness=.64
	geo.colors.skin_tint.albedo_texture=Real.complexion(identity)
	geo.colors.skin_tint.metallic_specular=.28
	geo.colors.skin_tint.texture_repeat=false
	ArtMaterial.apply_to(geo.colors.skin,"skin",7.,false)
	geo.material("hair_tint","ffffff",0.,.86);geo.colors.hair_tint.vertex_color_use_as_albedo=true;geo.colors.hair_tint.cull_mode=BaseMaterial3D.CULL_DISABLED
	geo.material("iris_tint","ffffff",0.,.36);geo.colors.iris_tint.vertex_color_use_as_albedo=true
	geo.colors.iris_tint.metallic_specular=.18
	geo.material("eye_white","d6c6bd",0.,.39)
	geo.material("stitch","747579",0.,.96)
	geo.material("sole","29272a",0.,.83)
	geo.colors.uniform.roughness=.91
	geo.colors.uniform.vertex_color_use_as_albedo=true
	ArtMaterial.apply_to(geo.colors.uniform,"cloth",11.,false)
	ArtMaterial.apply_to(geo.colors.leather,"rubber",8.,false)
	ArtMaterial.apply_to(geo.colors.glove,"cloth",10.,false)
	geo.material("hat","e8e5db" if job in ["mentor","director"] else ("793448" if job in ["casting","weld"] else "244970"),.05,.43)
	geo.material("eye","f0e9df",0.,.6);geo.material("iris","383d43",0.,.5)
	var glass:=geo.material("visor","b7c3ca",.0,.25);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.albedo_color.a=.12
	var hips:=bone("hips","",Vector3(0,.91,0))

	var chest:=bone("chest","hips",Vector3(0,.15,0))

	# Seams, folded collar and cloth pockets follow the body rather than floating badges.
	geo.colors.collar.cull_mode=BaseMaterial3D.CULL_DISABLED
	geo.mesh(chest,jacket_collar(),Vector3.ZERO,"collar")
	geo.box(chest,Vector3(0,.14,.124),Vector3(.007,.31,.006),"collar")
	for j in 17:geo.box(chest,Vector3(0,.004+j*.017,.129),Vector3(.009,.004,.002),"zip")
	for side in [-1,1]:
		geo.box(chest,Vector3(side*.115,.137,.116),Vector3(.095,.094,.007),"uniform",Vector3(0,side*.22,0))
		for j in 7:
			geo.box(chest,Vector3(side*.115-.038+j*.012,.094,.126),Vector3(.007,.0015,.0018),"stitch",Vector3(0,side*.22,0))
		for j in 7:
			geo.box(chest,Vector3(side*.115+.044,.100+j*.012,.119),Vector3(.0015,.007,.0018),"stitch",Vector3(0,side*.22,0))
		geo.box(chest,Vector3(side*.115,.183,.127),Vector3(.101,.021,.009),"collar",Vector3(0,side*.22,0))
		geo.cylinder(chest,Vector3(side*.115,.177,.135),.006,.004,"zip",Vector3(PI/2,0,0),12)
		geo.box(hips,Vector3(side*.135,-.012,.077),Vector3(.045,.15,.006),"collar",Vector3(0,side*.55,0))
		for j in 9:geo.box(chest,Vector3(side*.179,.045+j*.027,.060),Vector3(.002,.014,.002),"stitch",Vector3(0,side*.3,0))
	geo.box(hips,Vector3(0,.015,.109),Vector3(.062,.034,.012),"collar")
	if job in ["casting","weld"]:
		geo.material("apron","64463d" if job=="casting" else "443b38",0.,.9)
		var apron:=Anatomy.loft([[-.43,.144,.012,.104],[-.24,.15,.015,.120],[-.06,.153,.015,.127],[.11,.156,.016,.134],[.28,.116,.009,.118]],36)
		geo.mesh(chest,apron,Vector3(0,0,.032),"apron")
		for side in [-1,1]:
			var x:float=side*.095
			geo.colors.leather.cull_mode=BaseMaterial3D.CULL_DISABLED
			geo.mesh(chest,apron_strap(side),Vector3.ZERO,"leather")
			geo.cylinder(chest,Vector3(x,.252,.161),.006,.005,"zip",Vector3(PI/2,0,0),16)
	if job in ["warehouse","driver"]:
		for side in [-1,1]:geo.box(chest,Vector3(side*.126,.15,.125),Vector3(.032,.27,.012),"reflect",Vector3(0,side*.20,0))
		geo.box(chest,Vector3(0,.045,.135),Vector3(.32,.021,.012),"reflect")
	if job in ["mentor","director"]:
		geo.box(chest,Vector3(-.119,.235,.124),Vector3(.081,.031,.009),"white",Vector3(0,-.17,0))
		geo.text_plate(chest,Vector3(-.119,.236,.130),"WW",18,.00085,true)
	var neck:=bone("neck","chest",Vector3(0,.335,0))
	# CC0 anatomical mesh includes eyelids, ears, lips, nose and neck.
	var head:=bone("head","neck",Vector3(0,.105,0))
	face=geo.mesh(head,Real.head(identity),Vector3.ZERO,"skin_tint")
	# Continuous scalp and directional fibre texture.
	geo.colors.hair_tint.albedo_texture=Real.fibre_map()
	geo.mesh(head,Real.hair(identity),Vector3.ZERO,"hair_tint")
	geo.material("neck_skin",Real.SKIN[identity],0.,.77)
	geo.colors.neck_skin.albedo_color=Color(Real.SKIN[identity]).darkened(.16)
	geo.mesh(neck,Anatomy.loft([[-.019,.049,.043,0.],[.012,.048,.045,0.],[.042,.046,.044,0.],[.083,.044,.042,0.]]),Vector3.ZERO,"neck_skin")
	geo.mesh(neck,Anatomy.loft([[-.012,.058,.054,0.],[.030,.057,.050,0.]]),Vector3.ZERO,"collar")
	var ec:=Real.eye_center(identity)
	for side in [-1,1]:
		var eye:=geo.node(head,Vector3(side*ec.x,ec.y,ec.z));eyes.append(eye)
		ell(eye,Vector3.ZERO,Vector3.ONE*.0292,"eye_white")
		geo.mesh(eye,Real.iris(identity),Vector3.ZERO,"iris_tint")
	# Tied hair and shorter styles use the same anatomical scalp with different silhouettes.
	if job=="casting":
		ell(head,Vector3(0,.035,-.106),Vector3(.071,.064,.076),"hair")
	helmet=geo.node(head)
	geo.mesh(helmet,Anatomy.loft([[.106,.108,.118,.008],[.115,.103,.119,.003],[.15,.104,.108,-.004],[.184,.08,.08,-.004],[.197,.025,.035,-.005],[.198,.001,.001,-.005]]),Vector3.ZERO,"hat")
	geo.mesh(helmet,Anatomy.loft([[.103,.110,.124,.022],[.109,.112,.128,.021],[.115,.103,.113,.010]]),Vector3.ZERO,"hat")
	for side in [-1,1]:
		geo.box(helmet,Vector3(side*.097,.074,-.005),Vector3(.009,.058,.008),"collar",Vector3(0,0,side*.19))
	for x in [-.034,0.,.034]:
		geo.box(helmet,Vector3(x,.188-absf(x)*.25,-.012),Vector3(.008,.006,.103),"hat")
	geo.box(helmet,Vector3(0,.092,-.102),Vector3(.065,.017,.016),"collar")
	geo.cylinder(helmet,Vector3(0,.091,-.114),.011,.010,"dark",Vector3(PI/2,0,0),20)
	geo.box(helmet,Vector3(0,.113,.126),Vector3(.048,.019,.004),"white")
	glasses=geo.node(head);shield=geo.node(head)
	for side in [-1,1]:
		var lens:=ell(glasses,Vector3(side*ec.x,ec.y,.098),Vector3(.064,.030,.020),"visor");lens.rotation.y=side*.19
		geo.box(glasses,Vector3(side*.076,.056,.028),Vector3(.004,.006,.132),"collar")
	geo.box(glasses,Vector3(0,.057,.105),Vector3(.020,.004,.006),"collar")
	geo.mesh(shield,Anatomy.loft([[-.060,.09,.021,.145],[.036,.102,.018,.148],[.128,.104,.015,.135]],40),Vector3.ZERO,"visor")
	geo.box(shield,Vector3(0,.132,.139),Vector3(.205,.023,.025),"collar")
	welding_mask=geo.node(head)
	geo.mesh(welding_mask,Anatomy.loft([[-.070,.062,.025,.125],[-.020,.103,.030,.134],[.095,.108,.035,.128],[.151,.091,.026,.105]],40),Vector3.ZERO,"collar")
	geo.box(welding_mask,Vector3(0,.051,.165),Vector3(.125,.055,.013),"visor_dark")
	geo.box(welding_mask,Vector3(0,-.015,.164),Vector3(.07,.013,.010),"zip")
	welding_mask.visible=job=="weld"
	for side in [-1,1]:
		var suf:="L" if side<0 else "R"
		var upper:=bone("arm"+suf,"chest",Vector3(side*.215,.26,0))

		var fore:=bone("fore"+suf,"arm"+suf,Vector3(0,-.28,0))

		geo.cylinder(fore,Vector3(0,-.218,0),.042,.028,"trim")
		var hand:=bone("hand"+suf,"fore"+suf,Vector3(0,-.245,0))
		var bare:=geo.node(hand);bare_hands.append(bare)
		var glove:=geo.node(hand);glove_nodes.append(glove)
		geo.mesh(bare,Real.hand(side,false),Vector3.ZERO,"skin")
		geo.mesh(glove,Real.hand(side,true),Vector3.ZERO,"glove")
		geo.cylinder(glove,Vector3(0,.001,0),.033,.026,"collar",Vector3.ZERO,32)
		for j in 3:geo.box(glove,Vector3((j-1)*.013,-.052,.011),Vector3(.010,.045,.003),"collar",Vector3(.12,0,0))
		var thigh:=bone("thigh"+suf,"hips",Vector3(side*.099,-.06,0))
		var shin:=bone("shin"+suf,"thigh"+suf,Vector3(0,-.40,0))
		var foot:=bone("foot"+suf,"shin"+suf,Vector3(0,-.36,0))
		geo.mesh(foot,Anatomy.loft([[-.080,.060,.125,.043],[-.060,.064,.125,.044],[-.042,.059,.119,.042],[-.012,.057,.096,.018],[.027,.049,.054,-.009],[.065,.046,.048,-.010]]),Vector3.ZERO,"leather")
		geo.mesh(foot,Anatomy.loft([[-.083,.062,.128,.043],[-.072,.065,.132,.043],[-.060,.062,.128,.043]]),Vector3.ZERO,"sole")
		for j in 5:
			var z:=.019+j*.016
			for dx in [-.028,.028]:geo.cylinder(foot,Vector3(dx,.022-j*.005,z),.004,.003,"zip",Vector3(PI*.15,0,0),12)
			geo.box(foot,Vector3(0,.021-j*.005,z),Vector3(.058,.003,.004),"collar",Vector3(0,.20 if j%2==0 else -.20,0))
		geo.box(foot,Vector3(0,.030,-.049),Vector3(.040,.049,.008),"leather")
		geo.box(foot,Vector3(0,-.043,.152),Vector3(.077,.013,.005),"sole")
		for j in 5:geo.box(foot,Vector3(0,-.085,-.048+j*.042),Vector3(.109,.006,.019),"rubber")
	build_clothing()
	var stature:float=[1.035,1.045,1.01,.985,1.04,1.055,1.02,1.045,.99][identity]
	var width:float=[1.02,1.03,.96,.89,1.08,1.09,.98,1.01,.94][identity]
	scale=Vector3(width,stature,width)
	equipment(true,job not in ["director","driver"],job=="casting",job not in ["mentor","director","driver"])
	skeleton.force_update_all_bone_transforms()
	set_render_layers(self)
func set_render_layers(n:Node)->void:
	if n is MeshInstance3D:n.layers=2
	for child in n.get_children():set_render_layers(child)
func equipment(h:bool,g:bool,s:bool,gloves:bool)->void:
	helmet.visible=h;glasses.visible=g;shield.visible=s
	for n in glove_nodes:n.visible=gloves
	for n in bare_hands:n.visible=not gloves
	if is_instance_valid(welding_mask):welding_mask.visible=role=="weld" and h
func pose(id:String,x:float,y:float=0.,z:float=0.)->void:
	skeleton.set_bone_pose_rotation(bones[id],Quaternion.from_euler(Vector3(x,y,z)))
func animate(dt:float,speed:float,mode:String="idle")->void:
	phase+=dt*(8.0 if speed>2.0 else 5.8 if speed>.05 else 2.0)
	var stride:=clampf(speed/2.8,0.,1.)
	for side in [-1,1]:
		var suf:="L" if side<0 else "R"
		var swing:float=sin(phase)*side*stride
		pose("thigh"+suf,swing*.78)
		pose("shin"+suf,maxf(0.,-swing)*.8)
		pose("arm"+suf,-swing*.55,0.,side*.12)
		pose("fore"+suf,-.12-absf(swing)*.22)
		if mode in ["work","lathe","assembly","casting","warehouse","weld","driver","director"]:
			var reach:float={"lathe":-.55,"assembly":-.88,"casting":-.65,"warehouse":-.32,"weld":-.78,"driver":-.36,"director":-.24}.get(mode,-.72)
			var amp:float={"lathe":.08,"assembly":.24,"casting":.12,"warehouse":.29,"weld":.06,"driver":.11,"director":.08}.get(mode,.13)
			pose("arm"+suf,reach+amp*sin(phase*2.+side),0.,side*.18);pose("fore"+suf,-.80+amp*cos(phase*2.+side))
		if mode=="talk" and side==1:
			pose("arm"+suf,-.6,0.,.30);pose("fore"+suf,-1.0+.22*sin(phase*2.))
	pose("head",.04*sin(phase)+(.15 if mode=="weld" else 0.),.09*sin(phase*.6))
	pose("chest",.035*sin(phase),.045*sin(phase*.5)*stride)
	skeleton.set_bone_pose_position(bones.hips,Vector3(0,.91+absf(sin(phase))*stride*.028,0))
	# Facial timing is independent of running speed.
	face_time+=dt
	var beat:=face_time+identity*1.713
	var cycle:=fposmod(beat,3.35+.19*(identity%5))
	var blink:=smoothstep(0.,.068,cycle)*(1.-smoothstep(.078,.178,cycle))
	var glance:=smoothstep(.8,.96,cycle)*(1.-smoothstep(1.48,1.67,cycle))
	var watching:=mode in ["lathe","assembly","casting","weld","work"]
	var gaze_y:=-.14 if watching else .012*sin(beat*.92)
	var gaze_x:=.022*sin(beat*.84)+glance*(.035 if watching else .112)*cos(floor(beat/3.35)+identity)
	var softness:=1.-exp(-dt*8.)
	var warmth:float=[.32,.56,.27,.68,.38,.19,.25,.58,.45][identity]
	smile_weight=lerpf(smile_weight,warmth if mode=="talk" else 0.,softness)
	focus_weight=lerpf(focus_weight,.7 if watching else 0.,softness)
	var speech:=absf(sin(beat*7.1))*(.36+.14*sin(beat*3.)) if mode=="talk" else 0.
	# Normalized blend shapes share one weight budget. Preserve full eyelid closure.
	var available:=(1.-blink)/maxf(1.,speech+smile_weight+focus_weight)
	face.set_blend_shape_value(0,speech*available)
	face.set_blend_shape_value(2,smile_weight*available)
	face.set_blend_shape_value(3,focus_weight*available)
	face.set_blend_shape_value(1,blink)
	for eye in eyes:
		eye.rotation=Vector3(-gaze_y,gaze_x,0.)


# Seamless sleeves/trousers with smoothly blended bone weights. Each row is
# [x,y,z,half_width,half_depth,primary_bone,secondary_bone,secondary_weight].
func fabric_surface(rows:Array)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(geo.colors.uniform)
	var segments:=40
	if rows[0][1]<rows[-1][1]:rows.reverse()
	var refined:Array=[]
	for i in rows.size()-1:
		var a:Array=rows[i];var b:Array=rows[i+1]
		for k in 3:
			var t:=float(k)/3.;var r:Array=a.duplicate()
			for j in 5:r[j]=lerpf(a[j],b[j],t)
			# Keep compatible weight pairs; rest geometry is continuous across the joint.
			if a[5]==b[5] and a[6]==b[6]:r[7]=lerpf(a[7],b[7],t)
			elif t>.5:r[5]=b[5];r[6]=b[6];r[7]=b[7]
			refined.append(r)
	refined.append(rows[-1]);rows=refined
	for i in rows.size()-1:
		for j in segments:
			for ij in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
				var r:Array=rows[ij[0]]
				var t:float=TAU*float(ij[1]%segments)/segments
				var w:float=r[7]
				st.set_bones(PackedInt32Array([bones[r[5]],bones[r[6]],0,0]))
				st.set_weights(PackedFloat32Array([1.-w,w,0.,0.]))
				var fold:float=.022*sin(t*5.+r[1]*39.)+.013*cos(t*11.-r[1]*75.)
				var wrinkle:float=1.+fold
				var tint:=clampf(.96+.035*sin(t*4.+r[1]*19.)+.025*cos(t*13.-r[1]*77.),.84,1.)
				st.set_color(Color(tint,tint,tint,1.))
				st.set_uv(Vector2(float(ij[1])/segments,r[1]*2.))
				st.add_vertex(Vector3(r[0]+cos(t)*r[3]*wrinkle,r[1],r[2]+sin(t)*r[4]*wrinkle))
	st.generate_normals();st.index()
	var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=geo.colors.uniform;add_child(mi)
	var skin:=Skin.new()
	for i in skeleton.get_bone_count():skin.add_bind(i,skeleton.get_bone_global_rest(i).affine_inverse())
	mi.skin=skin;mi.skeleton=mi.get_path_to(skeleton)
func build_clothing()->void:
	fabric_surface([
		[0,.77,0,.001,.001,"hips","chest",0.],
		[0,.79,0,.145,.096,"hips","chest",0.],
		[0,.86,0,.165,.111,"hips","chest",0.],
		[0,.94,0,.160,.106,"hips","chest",.13],
		[0,1.04,0,.145,.103,"hips","chest",.62],
		[0,1.15,0,.172,.12,"chest","hips",0.],
		[0,1.25,0,.195,.122,"chest","hips",0.],
		[0,1.32,0,.205,.115,"chest","hips",0.],
		[0,1.37,0,.145,.095,"chest","hips",0.],
		[0,1.405,0,.066,.059,"chest","neck",.15],
		[0,1.412,0,.001,.001,"neck","chest",0.]])
	for side in [-1,1]:
		var suffix:="L" if side<0 else "R"
		var a:="arm"+suffix;var f:="fore"+suffix;var th:="thigh"+suffix;var sh:="shin"+suffix
		fabric_surface([
			[side*.168,1.367,0,.001,.001,a,"chest",.85],
			[side*.177,1.362,0,.032,.039,a,"chest",.70],
			[side*.190,1.348,0,.052,.061,a,"chest",.55],
			[side*.201,1.325,0,.066,.074,a,"chest",.36],
			[side*.215,1.28,0,.072,.077,a,"chest",.12],
			[side*.224,1.20,0,.067,.068,a,f,0.],
			[side*.223,1.12,0,.058,.061,a,f,.15],
			[side*.218,1.055,0,.053,.055,a,f,.5],
			[side*.217,1.00,0,.052,.054,f,a,.12],
			[side*.217,.93,0,.046,.048,f,a,0.],
			[side*.215,.85,0,.038,.041,f,a,0.],
			[side*.215,.80,0,.037,.039,f,a,0.],
			[side*.215,.795,0,.001,.001,f,a,0.]])
		fabric_surface([
			[side*.09,.91,0,.001,.001,th,"hips",1.],
			[side*.084,.875,0,.092,.102,th,"hips",.80],
			[side*.092,.81,0,.093,.101,th,"hips",.40],
			[side*.102,.71,0,.084,.093,th,sh,0.],
			[side*.103,.60,0,.073,.079,th,sh,0.],
			[side*.103,.51,0,.066,.067,th,sh,.22],
			[side*.101,.45,0,.062,.064,th,sh,.50],
			[side*.098,.39,0,.063,.070,sh,th,.12],
			[side*.097,.29,0,.065,.071,sh,th,0.],
			[side*.099,.19,0,.053,.054,sh,th,0.],
			[side*.099,.122,0,.051,.056,sh,th,0.],
			[side*.099,.11,0,.001,.001,sh,th,0.]])
