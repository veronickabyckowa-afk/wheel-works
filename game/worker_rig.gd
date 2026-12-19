extends Node3D
## Original articulated worker. Metric proportions, reusable skeleton and PPE attachments.
const ArtMaterial=preload("res://art_material.gd")
const Anatomy=preload("res://worker_anatomy.gd")
const Model=preload("res://practice_model.gd")
var geo:=Model.new()
var skeleton:=Skeleton3D.new()
var bones:Dictionary={}
var parts:Dictionary={}
var eye_lids:Array=[]
var eyebrows:Array=[]
var mouth:MeshInstance3D
var helmet:Node3D
var glasses:Node3D
var shield:Node3D
var glove_nodes:Array=[]
var phase:=0.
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
func setup(job:String,variant:int=0)->void:
	role=job;body_variant=variant%3;add_child(geo);geo.setup();add_child(skeleton)
	geo.material("skin",["b68164","d8aa91","a3755b"][variant%3],0.,.69)
	geo.material("hair",["302724","755446","252124"][variant%3],0.,.92)
	geo.material("uniform",{"mentor":"34465b","lathe":"29405a","assembly":"46576b","casting":"655153","warehouse":"4e6170","weld":"524e55","director":"243345","driver":"5b5148","trainee":"3b5068"}.get(job,"344155"),0.,.92)
	geo.material("trim","b8b2a1",0.,.72)
	geo.material("collar","222e3d",0.,.94)
	geo.material("leather","3b302b",0.,.85)
	geo.material("lip","935a4e" if variant!=1 else "af756b",0.,.75)
	geo.material("pupil","12191e",0.,.4)
	geo.material("ear","ad735e" if variant!=1 else "c38c78",0.,.8)
	geo.material("reflect","c8c0aa",.22,.55)
	geo.material("visor_dark","212d39",.15,.22)
	geo.material("zip","777c80",.45,.5)
	geo.material("skin_tint","ffffff",0.,.73)
	geo.colors.skin_tint.vertex_color_use_as_albedo=true
	geo.colors.uniform.roughness=.92
	ArtMaterial.apply_to(geo.colors.uniform,"cloth",11.,false)
	ArtMaterial.apply_to(geo.colors.leather,"rubber",8.,false)
	geo.material("hat","e8e5db" if job in ["mentor","director"] else "c46c38",.05,.43)
	geo.material("eye","f0e9df",0.,.6);geo.material("iris","383d43",0.,.5)
	var glass:=geo.material("visor","b7c3ca",.0,.25);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.albedo_color.a=.12
	var hips:=bone("hips","",Vector3(0,.91,0))

	var chest:=bone("chest","hips",Vector3(0,.15,0))

	# Seams, folded collar and cloth pockets follow the body rather than floating badges.
	geo.box(chest,Vector3(0,.14,.124),Vector3(.007,.31,.006),"collar")
	for j in 17:geo.box(chest,Vector3(0,.004+j*.017,.129),Vector3(.011,.005,.003),"zip")
	for side in [-1,1]:
		geo.box(chest,Vector3(side*.069,.304,.101),Vector3(.087,.054,.021),"collar",Vector3(0,0,side*.35))
		geo.box(chest,Vector3(side*.115,.137,.116),Vector3(.095,.094,.012),"uniform",Vector3(0,side*.22,0))
		geo.box(chest,Vector3(side*.115,.183,.127),Vector3(.101,.021,.009),"collar",Vector3(0,side*.22,0))
		geo.cylinder(chest,Vector3(side*.115,.177,.135),.006,.004,"zip",Vector3(PI/2,0,0),12)
		geo.box(hips,Vector3(side*.135,-.012,.077),Vector3(.045,.15,.013),"collar",Vector3(0,side*.55,0))
	geo.box(hips,Vector3(0,.015,.109),Vector3(.062,.034,.012),"collar")
	if job in ["casting","weld"]:
		geo.material("apron","64463d" if job=="casting" else "443b38",0.,.9)
		var apron:=Anatomy.loft([[-.43,.144,.012,.104],[-.24,.15,.015,.120],[-.06,.153,.015,.127],[.11,.156,.016,.134],[.28,.116,.009,.118]],36)
		geo.mesh(chest,apron,Vector3(0,0,.032),"apron")
		for side in [-1,1]:geo.box(chest,Vector3(side*.108,.282,.112),Vector3(.025,.12,.012),"leather",Vector3(0,0,side*.12))
	if job in ["warehouse","driver"]:
		for side in [-1,1]:geo.box(chest,Vector3(side*.126,.15,.125),Vector3(.032,.27,.012),"reflect",Vector3(0,side*.20,0))
		geo.box(chest,Vector3(0,.045,.135),Vector3(.32,.021,.012),"reflect")
	if job in ["mentor","director"]:
		geo.box(chest,Vector3(-.119,.235,.124),Vector3(.081,.031,.009),"white",Vector3(0,-.17,0))
		geo.text_plate(chest,Vector3(-.119,.236,.130),"WW",18,.00085,true)
	var neck:=bone("neck","chest",Vector3(0,.335,0))
	geo.cylinder(neck,Vector3(0,.025,0),.055,.09,"skin")
	var head:=bone("head","neck",Vector3(0,.105,0))
	geo.mesh(head,Anatomy.head(body_variant,geo.colors.skin.albedo_color),Vector3.ZERO,"skin_tint")
	geo.mesh(head,Anatomy.hair(body_variant),Vector3.ZERO,"hair")
	for side in [-1,1]:
		ell(head,Vector3(side*.085,.054,-.004),Vector3(.025,.049,.029),"skin").rotation.z=side*-.12
		ell(head,Vector3(side*.094,.054,.004),Vector3(.012,.029,.016),"ear")
		ell(head,Vector3(side*.035,.074,.075),Vector3(.031,.012,.017),"eye")
		ell(head,Vector3(side*.035,.074,.084),Vector3(.010,.010,.004),"iris")
		ell(head,Vector3(side*.035,.074,.0865),Vector3(.0045,.005,.002),"pupil")
		ell(head,Vector3(side*.035-.002,.076,.0875),Vector3(.002,.002,.001),"white")
		eye_lids.append(ell(head,Vector3(side*.035,.074,.085),Vector3(.034,.012,.008),"skin"))
		eyebrows.append(ell(head,Vector3(side*.035,.094,.082),Vector3(.038,.0045,.007),"hair"))
		ell(head,Vector3(side*.011,.029,.092),Vector3(.005,.002,.003),"ear")
	mouth=ell(head,Vector3(0,-.003,.083),Vector3(.041,.005,.006),"lip")
	ell(head,Vector3(0,-.009,.082),Vector3(.033,.006,.007),"lip")
	if job in ["mentor","driver"]:
		for j in 11:
			var x:float=(j-5)*.0035
			ell(head,Vector3(x,.015+absf(x)*.20,.087),Vector3(.006,.010,.006),"hair")
	if job=="casting":ell(head,Vector3(0,.053,-.101),Vector3(.075,.070,.067),"hair")
	helmet=geo.node(head)
	geo.mesh(helmet,Anatomy.loft([[.106,.108,.118,.008],[.115,.103,.119,.003],[.15,.104,.108,-.004],[.184,.08,.08,-.004],[.197,.025,.035,-.005],[.198,.001,.001,-.005]]),Vector3.ZERO,"hat")
	geo.mesh(helmet,Anatomy.loft([[.103,.110,.124,.022],[.109,.112,.128,.021],[.115,.103,.113,.010]]),Vector3.ZERO,"hat")
	for side in [-1,1]:
		geo.box(helmet,Vector3(side*.097,.074,-.005),Vector3(.009,.058,.008),"collar",Vector3(0,0,side*.19))
	geo.box(helmet,Vector3(0,.185,.002),Vector3(.018,.012,.13),"hat")
	glasses=geo.node(head);shield=geo.node(head)
	for side in [-1,1]:
		var lens:=ell(glasses,Vector3(side*.038,.074,.096),Vector3(.075,.035,.022),"visor");lens.rotation.y=side*.19
		geo.box(glasses,Vector3(side*.082,.075,.026),Vector3(.008,.008,.134),"collar")
	geo.box(glasses,Vector3(0,.079,.102),Vector3(.018,.006,.007),"collar")
	geo.mesh(shield,Anatomy.loft([[-.045,.09,.021,.128],[.04,.102,.018,.127],[.128,.104,.015,.119]],40),Vector3.ZERO,"visor")
	geo.box(shield,Vector3(0,.132,.122),Vector3(.205,.023,.025),"collar")
	welding_mask=geo.node(head)
	geo.mesh(welding_mask,Anatomy.loft([[-.058,.062,.025,.105],[-.020,.103,.030,.113],[.095,.108,.035,.108],[.151,.091,.026,.09]],40),Vector3.ZERO,"collar")
	geo.box(welding_mask,Vector3(0,.078,.147),Vector3(.125,.055,.013),"visor_dark")
	geo.box(welding_mask,Vector3(0,.018,.146),Vector3(.07,.013,.010),"zip")
	welding_mask.visible=job=="weld"
	for side in [-1,1]:
		var suf:="L" if side<0 else "R"
		var upper:=bone("arm"+suf,"chest",Vector3(side*.215,.26,0))

		var fore:=bone("fore"+suf,"arm"+suf,Vector3(0,-.28,0))

		geo.cylinder(fore,Vector3(0,-.218,0),.042,.028,"trim")
		var hand:=bone("hand"+suf,"fore"+suf,Vector3(0,-.245,0))
		var bare:=geo.node(hand);bare_hands.append(bare)
		var glove:=geo.node(hand);glove_nodes.append(glove)
		for hand_mesh in [bare,glove]:
			var mat:="skin" if hand_mesh==bare else "glove"
			ell(hand_mesh,Vector3(0,-.038,0),Vector3(.064,.079,.035),mat)
			for j in 4:
				var length:float=[.039,.054,.057,.044][j]
				var digit:=ell(hand_mesh,Vector3((j-1.5)*.015,-.069-length*.32,.005),Vector3(.015,length,.018),mat)
				digit.rotation.x=-.19
			ell(hand_mesh,Vector3(-side*.039,-.047,.008),Vector3(.020,.049,.022),mat).rotation.z=side*.47
		var thigh:=bone("thigh"+suf,"hips",Vector3(side*.099,-.06,0))
		var shin:=bone("shin"+suf,"thigh"+suf,Vector3(0,-.40,0))
		var foot:=bone("foot"+suf,"shin"+suf,Vector3(0,-.36,0))
		geo.mesh(foot,Anatomy.loft([[-.080,.060,.125,.043],[-.060,.064,.125,.044],[-.042,.059,.119,.042],[-.012,.057,.096,.018],[.027,.049,.054,-.009],[.065,.046,.048,-.010]]),Vector3.ZERO,"leather")
		geo.mesh(foot,Anatomy.loft([[-.083,.062,.128,.043],[-.072,.065,.132,.043],[-.060,.062,.128,.043]]),Vector3.ZERO,"rubber")
		for j in 5:geo.box(foot,Vector3(0,.018-j*.006,.025+j*.015),Vector3(.058,.006,.008),"collar")
		for j in 5:geo.box(foot,Vector3(0,-.085,-.048+j*.042),Vector3(.109,.006,.019),"rubber")
	build_clothing()
	scale=Vector3([1.0,.91,1.06][body_variant],[1.0,.95,1.04][body_variant],[1.0,.91,1.04][body_variant])
	equipment(true,job not in ["director","driver"],job=="casting",job not in ["mentor","director","driver"])
	for lid in eye_lids:lid.hide()
	skeleton.force_update_all_bone_transforms()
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
	for e in eye_lids:e.visible=fposmod(phase,9.)<.22
	mouth.scale.y=.005*(1.+1.2*absf(sin(phase*3.)) if mode=="talk" else 1.)
	for e in eyebrows:e.position.y=.094+(.006*sin(phase) if mode=="talk" else 0.)


# Seamless sleeves/trousers with smoothly blended bone weights. Each row is
# [x,y,z,half_width,half_depth,primary_bone,secondary_bone,secondary_weight].
func fabric_surface(rows:Array)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(geo.colors.uniform)
	var segments:=24
	if rows[0][1]<rows[-1][1]:rows.reverse()
	for i in rows.size()-1:
		for j in segments:
			for ij in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
				var r:Array=rows[ij[0]]
				var t:float=TAU*float(ij[1]%segments)/segments
				var w:float=r[7]
				st.set_bones(PackedInt32Array([bones[r[5]],bones[r[6]],0,0]))
				st.set_weights(PackedFloat32Array([1.-w,w,0.,0.]))
				var wrinkle:float=1.+.035*sin(t*6.+r[1]*43.)+.018*cos(t*9.-r[1]*67.)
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
