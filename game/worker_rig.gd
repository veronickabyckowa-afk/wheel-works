extends Node3D
## Original articulated worker. Metric proportions, reusable skeleton and PPE attachments.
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
	role=job;add_child(geo);geo.setup();add_child(skeleton)
	geo.material("skin",["b98565","d2a58a","996b55"][variant%3],0.,.69)
	geo.material("hair",["302724","755446","252124"][variant%3],0.,.92)
	geo.material("uniform",{"mentor":"33475a","lathe":"46556b","assembly":"4e5364","casting":"684745","warehouse":"596574"}.get(job,"344155"),0.,.92)
	geo.material("trim","aeaa9c",0.,.72)
	geo.material("hat","e8e5db" if job=="mentor" else "bf6238",.05,.43)
	geo.material("eye","f0e9df",0.,.6);geo.material("iris","383d43",0.,.5)
	var glass:=geo.material("visor","899fae",.05,.17);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.albedo_color.a=.22
	var hips:=bone("hips","",Vector3(0,.91,0))

	var chest:=bone("chest","hips",Vector3(0,.15,0))

	geo.box(chest,Vector3(0,.14,.121),Vector3(.018,.32,.009),"trim")
	if job=="casting":
		geo.material("apron","5e4138",0.,.9)
		geo.box(chest,Vector3(0,.08,.137),Vector3(.29,.39,.025),"apron")
		geo.box(hips,Vector3(0,-.12,.129),Vector3(.29,.33,.027),"apron")
	if job=="warehouse":
		for side in [-1,1]:
			geo.box(chest,Vector3(side*.12,.16,.13),Vector3(.028,.29,.012),"trim")
		geo.box(chest,Vector3(0,.045,.135),Vector3(.32,.026,.014),"trim")
	if job=="mentor":
		geo.box(chest,Vector3(-.12,.24,.13),Vector3(.09,.044,.014),"cream" if geo.colors.has("cream") else "white")
	for side in [-1,1]:
		geo.box(chest,Vector3(side*.105,.14,.12),Vector3(.105,.10,.017),"uniform")
		geo.box(chest,Vector3(side*.105,.19,.13),Vector3(.09,.012,.01),"trim")
	var neck:=bone("neck","chest",Vector3(0,.335,0))
	geo.cylinder(neck,Vector3(0,.025,0),.055,.09,"skin")
	var head:=bone("head","neck",Vector3(0,.105,0))
	ell(head,Vector3(0,.055,0),Vector3(.175,.234,.195),"skin")
	ell(head,Vector3(0,.128,-.025),Vector3(.18,.115,.18),"hair")
	for side in [-1,1]:
		ell(head,Vector3(side*.087,.052,0),Vector3(.033,.058,.035),"skin")
		ell(head,Vector3(side*.037,.073,.087),Vector3(.035,.014,.012),"eye")
		ell(head,Vector3(side*.037,.073,.094),Vector3(.012,.012,.006),"iris")
		eye_lids.append(ell(head,Vector3(side*.037,.073,.099),Vector3(.038,.014,.008),"skin"))
		eyebrows.append(ell(head,Vector3(side*.038,.087,.088),Vector3(.040,.006,.008),"hair"))
	ell(head,Vector3(0,.047,.097),Vector3(.033,.048,.041),"skin")
	mouth=ell(head,Vector3(0,.012,.089),Vector3(.055,.009,.010),"hair")
	if job=="mentor":ell(head,Vector3(0,.027,.093),Vector3(.072,.018,.012),"hair")
	if job=="casting":ell(head,Vector3(0,.055,-.095),Vector3(.075,.070,.075),"hair")
	if variant==1:
		for side in [-1,1]:ell(head,Vector3(side*.078,.077,-.025),Vector3(.03,.085,.12),"hair")
	helmet=geo.node(head)
	ell(helmet,Vector3(0,.151,0),Vector3(.224,.13,.228),"hat")
	ell(helmet,Vector3(0,.108,.028),Vector3(.24,.018,.27),"hat")
	glasses=geo.node(head);shield=geo.node(head)
	for side in [-1,1]:
		geo.box(glasses,Vector3(side*.043,.073,.108),Vector3(.074,.038,.014),"visor")
		geo.box(glasses,Vector3(side*.086,.073,.035),Vector3(.012,.012,.14),"dark")
	geo.box(glasses,Vector3(0,.073,.112),Vector3(.022,.008,.008),"dark")
	geo.box(shield,Vector3(0,.043,.132),Vector3(.185,.215,.016),"visor")
	geo.box(shield,Vector3(0,.151,.13),Vector3(.19,.027,.02),"dark")
	for side in [-1,1]:
		var suf:="L" if side<0 else "R"
		var upper:=bone("arm"+suf,"chest",Vector3(side*.215,.26,0))

		var fore:=bone("fore"+suf,"arm"+suf,Vector3(0,-.28,0))

		geo.cylinder(fore,Vector3(0,-.218,0),.042,.028,"trim")
		var hand:=bone("hand"+suf,"fore"+suf,Vector3(0,-.245,0))
		ell(hand,Vector3(0,-.047,0),Vector3(.071,.115,.047),"skin")
		glove_nodes.append(ell(hand,Vector3(0,-.047,0),Vector3(.077,.12,.052),"glove"))
		var thigh:=bone("thigh"+suf,"hips",Vector3(side*.099,-.06,0))

		var shin:=bone("shin"+suf,"thigh"+suf,Vector3(0,-.40,0))

		var foot:=bone("foot"+suf,"shin"+suf,Vector3(0,-.36,0))
		ell(foot,Vector3(0,-.026,.041),Vector3(.13,.112,.25),"rubber")
		ell(foot,Vector3(0,-.064,.044),Vector3(.134,.042,.255),"dark")
	build_clothing()
	scale=Vector3.ONE*[1.0,.95,1.04][variant%3]
	equipment(true,true,job=="casting",true)
	for lid in eye_lids:lid.hide()
	skeleton.force_update_all_bone_transforms()
func equipment(h:bool,g:bool,s:bool,gloves:bool)->void:
	helmet.visible=h;glasses.visible=g;shield.visible=s
	for n in glove_nodes:n.visible=gloves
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
		if mode in ["work","lathe","assembly","casting","warehouse"]:
			var reach:float={"lathe":-.55,"assembly":-.88,"casting":-.65,"warehouse":-.32}.get(mode,-.72)
			var amp:float={"lathe":.08,"assembly":.24,"casting":.12,"warehouse":.29}.get(mode,.13)
			pose("arm"+suf,reach+amp*sin(phase*2.+side),0.,side*.18);pose("fore"+suf,-.80+amp*cos(phase*2.+side))
		if mode=="talk" and side==1:
			pose("arm"+suf,-.6,0.,.30);pose("fore"+suf,-1.0+.22*sin(phase*2.))
	pose("head",.04*sin(phase),.09*sin(phase*.6))
	pose("chest",.035*sin(phase),.045*sin(phase*.5)*stride)
	skeleton.set_bone_pose_position(bones.hips,Vector3(0,.91+absf(sin(phase))*stride*.028,0))
	for e in eye_lids:e.visible=fposmod(phase,9.)<.22
	mouth.scale.y=.009*(1.+1.2*absf(sin(phase*3.)) if mode=="talk" else 1.)
	for e in eyebrows:e.position.y=.087+(.006*sin(phase) if mode=="talk" else 0.)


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
				st.add_vertex(Vector3(r[0]+cos(t)*r[3],r[1],r[2]+sin(t)*r[4]))
	st.generate_normals()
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
			[side*.176,1.37,0,.001,.001,a,"chest",.5],
			[side*.205,1.34,0,.068,.075,a,"chest",.36],
			[side*.224,1.28,0,.072,.077,a,"chest",.12],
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
