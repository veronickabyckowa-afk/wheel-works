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
var contact_weight:=0.
var last_contact:=Vector3.INF
var last_normal:=Vector3.ZERO
var contact_error:=INF
var work_tools:Dictionary={}
var pose_mode:="idle"
var stride_weight:=0.
var speech_level:=-1.
const ARM_LENGTH=.28
const FORE_LENGTH=.245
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
	var stand:=identity in [1,4,8,10]
	var lapel:=identity in [0,6,7,9]
	var gap:=.075 if stand else (.34 if lapel else .16)
	for layer in 5:
		for i in 64:
			for corner in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
				var k:int=layer+corner[1]
				var angle:=lerpf(gap,TAU-gap,(i+float(corner[0]))/64.)
				var front:=pow(maxf(cos(angle),0.),6.)
				var edge:float=[0.,.08,.57,.97,1.,.98][k]
				var radius:=lerpf(.061,.078 if stand else .093,edge)
				var fall:=.011 if stand else (.033 if lapel else .020)
				var y:=lerpf(.376-.012*front,.344-fall*front,edge)
				var depth:=lerpf(.059,.077+front*(.009 if stand else .018),edge)
				var roll:float=[-.003,.001,.005,.002,.0,-.003][k]
				var turn:=angle+sin(angle)*front*edge*(.66 if lapel else .24)
				st.add_vertex(Vector3(sin(turn)*(radius+roll),y+roll,cos(turn)*(depth+roll)))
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

var optical:Node3D
var fringe:Node3D

# Tapered locks with elliptical sections along a cubic guide, in millimetres.
func strand(parent:Node3D,a:Vector3,b:Vector3,c:Vector3,d:Vector3,width:float,depth:float,base:Color)->void:
	var v:=PackedVector3Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	var faces:=[]
	for row in 21:
		var t:=row/20.
		var center:=a.bezier_interpolate(b,c,d,t)
		var tangent:=a.bezier_derivative(b,c,d,t).normalized()
		var lateral:=Vector3.BACK.cross(tangent).normalized()
		var outward:=tangent.cross(lateral)
		var radius:=pow(maxf(.0001,sin(PI*t)),.61)*(1.23-.54*t)
		for j in 17:
			var u:=float(j)/16.
			var angle:=TAU*u
			var offset:=width*cos(angle)*lateral+depth*sin(angle)*outward
			v.append((center+radius*offset)*.001)
			colors.append(Real.vertex_tint(base.lightened(.042+.039*sin(angle*5.+.6*t))))
			uv.append(Vector2(u*.32,t))
			if j and row:
				var k:=row*17+j
				faces.append([k-18,k-17,k,k-1])
	var data:=Real.arrays(v,faces,colors)
	data[Mesh.ARRAY_TEX_UV]=uv
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	geo.mesh(parent,mesh,Vector3.ZERO,"hair_tint")

func portrait_details(head:Node3D)->void:
	optical=geo.node(head)
	fringe=geo.node(head)
	var shade:=Color(Real.HAIR[identity])
	if identity==0:
		for side in [-1,1]:
			var moustache:=Color("796659")
			strand(head,Vector3(0,-10,106),Vector3(side*10,-6,116),Vector3(side*26,-14,105),Vector3(side*32,-24,87),3.7,1.9,moustache)
	if identity in [2,6]:
		var square:=identity==6
		geo.material("spectacle","514439" if square else "29374b",.48,.33)
		for side in [-1,1]:
			var rim:=geo.ring(optical,Vector3(side*.034,.05,.111),.026,.0238,.003,"spectacle",Vector3(PI*.5,side*.17,0))
			rim.scale.z=.66 if square else .89
			geo.box(optical,Vector3(side*.071,.055,.052),Vector3(.003,.004,.112),"spectacle",Vector3(0,-side*.16,0))
		geo.box(optical,Vector3(0,.055,.116),Vector3(.021,.0027,.003),"spectacle")
	if identity in [3,10]:
		var direction:=1 if identity==3 else -1
		if identity==3:
			strand(fringe,Vector3(-32,137,69),Vector3(-4,145,115),Vector3(52,104,101),Vector3(68,78,40),10.,3.8,shade)

		for side in [-1,1]:
			strand(fringe,Vector3(side*49,131,61),Vector3(side*75,105,66),Vector3(side*70,63,46),Vector3(side*63,32,55),5.5,2.4,shade)
		strand(fringe,Vector3(-direction*36,137,68),Vector3(-direction*12,111,118),Vector3(direction*46,83,108),Vector3(direction*69,84,38),9.,3.4,shade)
		strand(fringe,Vector3(-direction*39,130,68),Vector3(-direction*4,129,117),Vector3(direction*35,95,107),Vector3(direction*64,87,56),10.,3.6,shade)

func setup(job:String,variant:int=0,person:int=-1)->void:
	face_time=.5;role=job;body_variant=variant%3;identity=person if person>=0 else (9+body_variant if job=="trainee" else [1,3,7][body_variant]);add_child(geo);geo.setup();add_child(skeleton)
	geo.material("skin",Real.SKIN[identity],0.,.69)
	geo.material("hair",Real.HAIR[identity],0.,.92)
	geo.material("uniform",{"mentor":"34465b","lathe":"29405a","assembly":"46576b","casting":"655153","warehouse":"4e6170","weld":"524e55","director":"243345","driver":"5b5148","trainee":"3b5068"}.get(job,"344155"),0.,.92)
	geo.colors.uniform.albedo_color=Color(["34465b","243e61","536179","723b50","435870","483d46","20304a","665347","45597b","234a73","71344f","374560"][identity])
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
	geo.colors.skin_tint.metallic_specular=.20
	geo.colors.skin_tint.roughness=.72
	geo.colors.skin_tint.texture_repeat=false
	geo.colors.skin_tint.normal_enabled=true
	geo.colors.skin_tint.normal_texture=Real.skin_normal(identity)
	geo.colors.skin_tint.normal_scale=.14
	ArtMaterial.apply_to(geo.colors.skin,"skin",7.,false)
	geo.material("hair_tint","ffffff",0.,.86);geo.colors.hair_tint.vertex_color_use_as_albedo=true;geo.colors.hair_tint.cull_mode=BaseMaterial3D.CULL_DISABLED
	geo.material("iris_tint","ffffff",0.,.36);geo.colors.iris_tint.vertex_color_use_as_albedo=true
	geo.colors.iris_tint.metallic_specular=.18
	geo.material("eye_white","e5d9ce",0.,.48)
	geo.material("stitch","747579",0.,.96)
	geo.material("sole","29272a",0.,.83)
	geo.colors.uniform.roughness=.91
	geo.colors.uniform.metallic_specular=.22
	geo.colors.uniform.vertex_color_use_as_albedo=true
	ArtMaterial.apply_to(geo.colors.uniform,"cloth",18.,false)
	ArtMaterial.apply_to(geo.colors.collar,"cloth",18.,false)
	geo.colors.uniform.normal_scale=.36
	ArtMaterial.apply_to(geo.colors.leather,"rubber",8.,false)
	ArtMaterial.apply_to(geo.colors.glove,"cloth",10.,false)
	geo.material("hat","e8e5db" if job in ["mentor","director"] else ("793448" if job in ["casting","weld"] else "244970"),.05,.43)
	geo.material("eye","f0e9df",0.,.6);geo.material("iris","383d43",0.,.5)
	var glass:=geo.material("visor","b7c3ca",.0,.25);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.albedo_color.a=.075
	var hips:=bone("hips","",Vector3(0,.91,0))

	var chest:=bone("chest","hips",Vector3(0,.15,0))

	# Seams, folded collar and cloth pockets follow the body rather than floating badges.
	geo.colors.collar.albedo_color=Color(["293954","192839","323e4c","4b2332","283748","29202a","182235","40332c","20314b","152b48","4c2133","252a36"][identity])
	geo.colors.collar.cull_mode=BaseMaterial3D.CULL_DISABLED
	geo.mesh(chest,jacket_collar(),Vector3.ZERO,"collar")
	geo.box(chest,Vector3(0,.14,.124),Vector3(.007,.31,.006),"collar")
	geo.box(chest,Vector3(0,.294,.117),Vector3(.014,.019,.009),"zip",Vector3(-.34,0,0))
	geo.box(chest,Vector3(.002,.281,.126),Vector3(.006,.021,.004),"zip",Vector3(-.22,0,.15))
	for j in 17:geo.box(chest,Vector3(0,.004+j*.017,.129),Vector3(.009,.004,.002),"zip")
	for side in [-1,1]:
		tailored_pocket(chest,side)
		for j in 7:
			geo.box(chest,Vector3(side*.115-.038+j*.012,.103,.119-absf(side*.115-.038+j*.012)*.10),Vector3(.005,.0013,.0015),"stitch",Vector3(0,side*.22,0))
		for j in 7:
			geo.box(chest,Vector3(side*.150,.105+j*.010,.091),Vector3(.0013,.005,.0015),"stitch",Vector3(0,side*.30,0))
		geo.box(chest,Vector3(side*.112,.178,.114),Vector3(.087,.014,.006),"collar",Vector3(0,side*.30,0))
		geo.cylinder(chest,Vector3(side*.112,.172,.122),.004,.003,"zip",Vector3(PI/2,0,0),12)
		geo.box(hips,Vector3(side*.135,.007,.070),Vector3(.028,.085,.003),"collar",Vector3(0,side*.55,side*.15))
		for j in 9:geo.box(chest,Vector3(side*.179,.045+j*.027,.060),Vector3(.002,.014,.002),"stitch",Vector3(0,side*.3,0))
	geo.box(hips,Vector3(0,.016,.111),Vector3(.040,.027,.005),"collar")
	geo.box(hips,Vector3(0,.016,.115),Vector3(.021,.017,.003),"zip")
	if job in ["casting","weld"]:
		geo.material("apron","64463d" if job=="casting" else "443b38",0.,.9)
		geo.colors.apron.cull_mode=BaseMaterial3D.CULL_DISABLED
		ArtMaterial.apply_to(geo.colors.apron,"leather",13.,false)
		geo.mesh(chest,apron_mesh(),Vector3.ZERO,"apron")
		for side in [-1,1]:
			var x:float=side*.095
			geo.colors.leather.cull_mode=BaseMaterial3D.CULL_DISABLED
			geo.mesh(chest,apron_strap(side),Vector3.ZERO,"leather")
			geo.cylinder(chest,Vector3(x,.252,.161),.006,.005,"zip",Vector3(PI/2,0,0),16)
	if job=="warehouse" or identity==7:
		for side in [-1,1]:
			for j in 9:
				var y:=.072+j*.024;geo.box(chest,Vector3(side*.124,y,.103+.012*sin(j*.28)),Vector3(.031,.025,.003),"reflect",Vector3(0,side*.36,0))
		for j in 13:
			var x:float=(j-6)*.024;geo.box(chest,Vector3(x,.049,.119-.22*x*x/.15),Vector3(.025,.020,.003),"reflect",Vector3(0,x*2.,0))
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
		eye.scale=Vector3.ONE*Real.EYES[identity]
		ell(eye,Vector3.ZERO,Vector3.ONE*.0292,"eye_white")
		geo.mesh(eye,Real.iris(identity),Vector3.ZERO,"iris_tint")
	# Tied hair and shorter styles use the same anatomical scalp with different silhouettes.
	if identity in [3,10]:
		ell(head,Vector3(0,.035,-.106),Vector3(.071,.064,.076),"hair")
	portrait_details(head)
	helmet=geo.node(head)
	geo.mesh(helmet,Anatomy.loft([[.106,.108,.118,.008],[.115,.104,.119,.003],[.128,.104,.118,.001],[.143,.102,.114,0.],[.158,.098,.107,-.003],[.17,.091,.098,-.004],[.182,.08,.087,-.004],[.19,.064,.071,-.004],[.196,.044,.048,-.005],[.199,.023,.027,-.005],[.2,.001,.001,-.005]]),Vector3.ZERO,"hat")
	geo.mesh(helmet,Anatomy.loft([[.099,.107,.136,.027],[.101,.112,.141,.029],[.105,.113,.142,.029],[.109,.11,.127,.018],[.115,.103,.113,.010]]),Vector3.ZERO,"hat")
	for side in [-1,1]:
		geo.box(helmet,Vector3(side*.089,.081,-.005),Vector3(.009,.051,.014),"collar",Vector3(0,0,-side*.37))
		geo.cylinder(helmet,Vector3(side*.106,.117,0),.009,.006,"collar",Vector3(0,0,PI/2),20)
		for vent in 4:
			var a:float=.15+vent*.115
			geo.box(helmet,Vector3(side*.101*cos(a),.142,.114*sin(a)),Vector3(.0025,.005,.009),"collar",Vector3(0,-side*a,side*.18))
	for x in [-.034,0.,.034]:
		geo.box(helmet,Vector3(x,.199-absf(x)*.17,-.007),Vector3(.009,.009,.085),"hat")
	geo.box(helmet,Vector3(0,.092,-.102),Vector3(.065,.017,.016),"collar")
	geo.cylinder(helmet,Vector3(0,.091,-.114),.011,.010,"dark",Vector3(PI/2,0,0),20)
	geo.material("stripe",["7d303f","ccd2db","79283e","ece3d1","b5a48a","223451","283955","efe1c0","822941","e5e3d9","d5c6b0","c3ccd4"][identity],.12,.43)
	for mark in 1+identity%3:
		var offset:=float(mark-identity%3*.5)*.014
		geo.box(helmet,Vector3(offset,.133,.118-absf(offset)*.12),Vector3(.009,.027,.003),"stripe",Vector3(-.19,0,.18))
	geo.mesh(helmet,Anatomy.loft([[.104,.108,.12,.012],[.109,.109,.123,.012],[.113,.105,.119,.012]]),Vector3.ZERO,"collar")
	glasses=geo.node(head);shield=geo.node(head)
	for side in [-1,1]:
		var lens:=ell(glasses,Vector3(side*.034,ec.y,.114),Vector3(.069,.040,.008),"visor");lens.rotation.y=side*.19
		var rim:=geo.ring(glasses,Vector3(side*.034,ec.y,.115),.035,.0337,.0025,"trim",Vector3(PI/2,side*.19,0))
		rim.scale.z=.63
		geo.box(glasses,Vector3(side*.071,.055,.042),Vector3(.004,.005,.111),"collar",Vector3(0,-side*.14,0))
	geo.box(glasses,Vector3(0,.057,.115),Vector3(.020,.004,.006),"collar")
	geo.mesh(shield,Anatomy.loft([[-.060,.09,.021,.145],[.036,.102,.018,.148],[.128,.104,.015,.135]],40),Vector3.ZERO,"visor")
	geo.box(shield,Vector3(0,.132,.139),Vector3(.205,.023,.025),"collar")
	welding_mask=geo.node(head,Vector3(0,0,.033))
	geo.mesh(welding_mask,Anatomy.loft([[-.070,.062,.025,.125],[-.020,.103,.030,.134],[.095,.108,.035,.128],[.151,.091,.026,.105]],40),Vector3.ZERO,"collar")
	geo.box(welding_mask,Vector3(0,.051,.165),Vector3(.137,.069,.013),"zip")
	geo.box(welding_mask,Vector3(0,-.015,.164),Vector3(.07,.013,.010),"zip")
	geo.box(welding_mask,Vector3(0,.051,.174),Vector3(.123,.055,.008),"visor_dark")
	for side in [-1,1]:
		geo.cylinder(welding_mask,Vector3(side*.062,.051,.174),.0025,.004,"dark",Vector3(PI/2,0,0),12)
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
		for j in 5:
			for x in [-.028,.028]:geo.box(foot,Vector3(x,-.085,-.048+j*.042),Vector3(.047,.006,.019),"rubber")
		geo.mesh(foot,Anatomy.loft([[-.055,.052,.075,.09],[-.045,.055,.077,.09],[-.027,.051,.070,.084],[-.016,.046,.054,.072]],32),Vector3.ZERO,"sole")
	build_clothing()
	build_work_tools()
	var stature:float=[1.035,1.045,1.01,.985,1.04,1.055,1.02,1.045,.99,1.02,.975,1.065][identity]
	var width:float=[1.02,1.03,.96,.89,1.08,1.09,.98,1.01,.94,.99,.935,1.065][identity]
	scale=Vector3(width,stature,width)
	equipment(true,job not in ["director","driver"],job=="casting",job not in ["mentor","director","driver"])
	skeleton.force_update_all_bone_transforms()
	set_render_layers(self)
func set_render_layers(n:Node)->void:
	if n is MeshInstance3D:n.layers=2
	for child in n.get_children():set_render_layers(child)
func equipment(h:bool,g:bool,s:bool,gloves:bool)->void:
	optical.visible=not g and not s
	fringe.visible=not h
	helmet.visible=h;glasses.visible=g;shield.visible=s
	for n in glove_nodes:n.visible=gloves
	for n in bare_hands:n.visible=not gloves
	if is_instance_valid(welding_mask):welding_mask.visible=role=="weld" and h
func pose(id:String,x:float,y:float=0.,z:float=0.)->void:
	skeleton.set_bone_pose_rotation(bones[id],Quaternion.from_euler(Vector3(x,y,z)))
func build_work_tools()->void:
	# Hand-mounted, original inspection props. They are visual, not inventory items.
	var h:Node3D=parts.handL
	var board:=geo.node(h,Vector3(-.025,-.09,.035));work_tools.clipboard=board
	geo.box(board,Vector3(0,-.045,.005),Vector3(.17,.23,.012),"leather")
	geo.box(board,Vector3(0,-.045,.013),Vector3(.15,.205,.003),"white")
	geo.box(board,Vector3(0,.045,.02),Vector3(.067,.023,.009),"steel")
	for row in 6:geo.box(board,Vector3(-.01,.018-row*.025,.016),Vector3(.092 if row%3 else .07,.0017,.001),"dark")
	var cal:=geo.node(h,Vector3(0,-.105,.018));work_tools.inspect=cal
	geo.box(cal,Vector3(.01,-.047,0),Vector3(.017,.19,.008),"steel")
	geo.box(cal,Vector3(.035,-.12,0),Vector3(.055,.014,.009),"steel")
	geo.box(cal,Vector3(.036,-.02,0),Vector3(.055,.017,.013),"steel")
	for row in 10:geo.box(cal,Vector3(.015,-.09+row*.012,.005),Vector3(.008,.001,.001),"dark")
	geo.box(cal,Vector3(.018,-.015,.009),Vector3(.030,.033,.009),"dark")
	var hub:=geo.node(h,Vector3(0,-.074,.042));work_tools.lathe=hub
	geo.ring(hub,Vector3.ZERO,.047,.021,.051,"steel",Vector3(PI/2,0,0))
	var spanner:=geo.node(h,Vector3(0,-.04,.028));work_tools.assembly=spanner
	geo.box(spanner,Vector3.ZERO,Vector3(.013,.18,.009),"steel")
	for side in [-1,1]:geo.ring(spanner,Vector3(0,.092*side,0),.018,.011,.01,"steel",Vector3(PI/2,0,0))
	var mould:=geo.node(h,Vector3(0,-.072,.026));work_tools.casting=mould
	geo.ring(mould,Vector3.ZERO,.065,.044,.035,"dark",Vector3(PI/2,0,0))
	for key in work_tools:work_tools[key].hide()
func solve_contact(world_target:Vector3,world_normal:Vector3,weight:float)->float:
	# Two-bone analytic IK. All calculations are in skeleton space, including nonuniform avatar scale.
	skeleton.force_update_all_bone_transforms()
	var shoulder:=skeleton.get_bone_global_pose(bones.armR).origin
	var tangent:=skeleton.to_local(world_target+world_normal*.095)-skeleton.to_local(world_target)
	var wrist:=skeleton.to_local(world_target)+tangent
	var delta:=wrist-shoulder;var distance:=delta.length()
	if distance<.03:return INF
	var axis:=delta.normalized()
	var reach:=clampf(distance,.095,ARM_LENGTH+FORE_LENGTH-.004)
	var pole:=Vector3(.45,-1.,-.12)
	var bend:Vector3=(pole-axis*pole.dot(axis)).normalized()
	if bend.length_squared()<.01:bend=axis.cross(Vector3.FORWARD).normalized()
	var along:float=(ARM_LENGTH*ARM_LENGTH-FORE_LENGTH*FORE_LENGTH+reach*reach)/(2.*reach)
	var height:=sqrt(maxf(0.,ARM_LENGTH*ARM_LENGTH-along*along))
	var elbow:=shoulder+axis*along+bend*height
	var end:=shoulder+axis*reach
	var upper_global:=Quaternion(Vector3.DOWN,(elbow-shoulder).normalized())
	var lower_global:=Quaternion(Vector3.DOWN,(end-elbow).normalized())
	var chest_q:=skeleton.get_bone_global_pose(bones.chest).basis.get_rotation_quaternion()
	var upper_local:=chest_q.inverse()*upper_global
	var lower_local:=upper_global.inverse()*lower_global
	var arm_idx:int=bones.armR;var fore_idx:int=bones.foreR;var hand_idx:int=bones.handR
	skeleton.set_bone_pose_rotation(arm_idx,skeleton.get_bone_pose_rotation(arm_idx).slerp(upper_local,weight))
	skeleton.set_bone_pose_rotation(fore_idx,skeleton.get_bone_pose_rotation(fore_idx).slerp(lower_local,weight))
	# Project the fingers toward the panel, not through its face.
	var palm_dir:Vector3=-tangent.normalized()
	var hand_global:=Quaternion(Vector3.DOWN,palm_dir)
	skeleton.set_bone_pose_rotation(hand_idx,Quaternion.IDENTITY.slerp(lower_global.inverse()*hand_global,weight))
	skeleton.force_update_all_bone_transforms()
	var actual:=skeleton.get_bone_global_pose(hand_idx).origin
	return skeleton.to_global(actual).distance_to(skeleton.to_global(wrist))
func ground_step(side:int,hip_y:float,stride:float)->void:
	var suf:="L" if side<0 else "R"
	var cycle:=fposmod(phase/TAU+(0.5 if side<0 else 0.),1.)
	var half:=.37*stride
	var z:=lerpf(half,-half,cycle/.62) if cycle<.62 else lerpf(-half,half,smoothstep(.62,1.,cycle))
	var lift:=0. if cycle<.62 else sin(PI*(cycle-.62)/.38)*.09*stride
	var hip:=Vector3(side*.099,hip_y-.06,0.)
	var ankle:=Vector3(side*.099,.086+lift,z)
	var delta:=ankle-hip;var axis:=delta.normalized()
	var length:=clampf(delta.length(),.12,.758)
	var pole:Vector3=(Vector3.BACK-axis*Vector3.BACK.dot(axis)).normalized()
	var along:float=(.40*.40-.36*.36+length*length)/(2.*length)
	var knee:=hip+axis*along+pole*sqrt(maxf(0.,.40*.40-along*along))
	var end:=hip+axis*length
	var upper:=Quaternion(Vector3.DOWN,(knee-hip).normalized())
	var lower:=Quaternion(Vector3.DOWN,(end-knee).normalized())
	skeleton.set_bone_pose_rotation(bones["thigh"+suf],upper)
	skeleton.set_bone_pose_rotation(bones["shin"+suf],upper.inverse()*lower)
	# Flat sole in the stance phase, slight toe pitch only on the swinging leg.
	skeleton.set_bone_pose_rotation(bones["foot"+suf],lower.inverse()*Quaternion.from_euler(Vector3(-lift*.8,0,0)))
func reset_motion()->void:
	contact_weight=0.;last_contact=Vector3.INF;last_normal=Vector3.ZERO;stride_weight=0.;contact_error=INF
	animate(0.,0.,"idle")
func animate(dt:float,speed:float,mode:String="idle",target:Vector3=Vector3.INF,normal:Vector3=Vector3.ZERO)->void:
	pose_mode=mode
	var gait:float=[.91,.86,1.08,.97,.94,.88,.84,1.05,1.12,1.,1.03,.96][identity]
	var cadence:float=(4.5+speed*1.65)*gait
	var wanted_stride:=clampf(speed*TAU*.62/(.74*cadence),0.,1.)
	stride_weight=lerpf(stride_weight,wanted_stride,1.-exp(-dt*12.))
	var stride:=stride_weight
	phase+=dt*lerpf(2.,cadence,smoothstep(.02,.24,speed))
	var walking:=speed>.05
	for side in [-1,1]:
		var suf:="L" if side<0 else "R"
		var swing:float=sin(phase)*side*stride
		pose("thigh"+suf,swing*.70)
		pose("shin"+suf,maxf(0.,-swing)*.86)
		pose("foot"+suf,-maxf(0.,-swing)*.36+swing*.12)
		pose("arm"+suf,-swing*.52,0.,side*.09)
		pose("fore"+suf,-.14-absf(swing)*.26)
		pose("hand"+suf,0.,0.,side*.045)
		if not walking and mode in ["work","lathe","assembly","casting","warehouse","weld","driver","director"]:
			var reach:float={"lathe":-.55,"assembly":-.88,"casting":-.65,"warehouse":-.32,"weld":-.78,"driver":-.36,"director":-.24}.get(mode,-.72)
			var amp:float={"lathe":.08,"assembly":.24,"casting":.12,"warehouse":.29,"weld":.06,"driver":.11,"director":.08}.get(mode,.13)
			var work_cycle:=fposmod(phase*(.21+.014*(identity%4))+.09*side,1.)
			var press:=smoothstep(.08,.39,work_cycle)*(1.-smoothstep(.55,.88,work_cycle))
			var effort:=amp*(1.-2.*press)*(1. if side>0 else .48)
			pose("arm"+suf,reach+effort,0.,side*.18)
			pose("fore"+suf,-.81-effort*.74)
			pose("hand"+suf,-.11*press,side*press*(.34 if mode=="assembly" else .13),.04*side)
		if not walking and mode in ["inspect","clipboard"]:
			pose("arm"+suf,-.38 if side<0 else -.28,0.,side*.12)
			pose("fore"+suf,-1.15 if side<0 else -.40-.15*sin(phase))
			pose("hand"+suf,-.12,0.,side*.04)
		if mode=="talk" and not walking and side==(1 if identity%3!=2 else -1):
			pose("arm"+suf,-.29-.22*sin(phase*.75)*sin(phase*.75),0.,side*.23);pose("fore"+suf,-.75-.25*sin(phase*1.4))
	for key in work_tools:work_tools[key].visible=key==mode and not walking
	if mode=="panel" and not walking and target.is_finite():last_contact=target;last_normal=normal
	contact_weight=lerpf(contact_weight,1. if mode=="panel" and not walking and target.is_finite() else 0.,1.-exp(-dt*12.))
	contact_error=INF
	var rhythm:=phase*(.81+.045*(identity%7))+identity*1.41
	var nod:=.045*sin(rhythm*1.85)+.017*sin(rhythm*3.1) if mode=="talk" else .019*sin(rhythm)
	var tilt:float=[.018,-.031,.057,-.04,.012,-.024,.0,.064,-.037,.028,-.05,.023][identity]
	pose("head",nod+(.15 if mode=="weld" else 0.),(.032 if mode=="talk" else .15)*sin(rhythm*.6),tilt+.012*sin(rhythm*.38))
	pose("chest",.022*sin(phase)+(.065 if mode in ["inspect","panel"] else 0.),.085*cos(phase)*stride,.032*sin(phase)*stride)
	var hip_y:=.91-.061*stride+sin(phase*2.-.72)*stride*.009
	skeleton.set_bone_pose_position(bones.hips,Vector3(.016*stride*sin(phase),hip_y,0))
	if stride>.025:
		for side in [-1,1]:ground_step(side,hip_y,stride)
	if last_contact.is_finite() and contact_weight>.008:
		var error:=solve_contact(last_contact,last_normal,contact_weight)
		if mode=="panel":contact_error=error
	# Facial timing is independent of running speed.
	face_time+=dt
	var beat:=face_time+identity*1.713
	var cycle:=fposmod(beat,3.35+.19*(identity%5))
	var blink:=smoothstep(0.,.068,cycle)*(1.-smoothstep(.078,.178,cycle))
	var glance:=smoothstep(.8,.96,cycle)*(1.-smoothstep(1.48,1.67,cycle))
	var watching:=mode in ["lathe","assembly","casting","weld","work","inspect","clipboard","panel"]
	var gaze_y:=-.115 if watching else .012*sin(beat*.92)
	var gaze_x:=.018*sin(beat*.84)+glance*(.025 if watching else .052)*cos(floor(beat/3.35)+identity)
	var softness:=1.-exp(-dt*8.)
	var warmth:float=[.32,.56,.27,.68,.38,.19,.25,.58,.45,.43,.65,.31][identity]
	smile_weight=lerpf(smile_weight,warmth if mode=="talk" else 0.,softness)
	focus_weight=lerpf(focus_weight,.7 if watching else 0.,softness)
	var speech:=absf(sin(beat*7.1))*(.36+.14*sin(beat*3.)) if mode=="talk" else 0.
	if speech_level>=0.:speech=clampf(speech_level,0.,.85)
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
func apron_mesh()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 30:
		for col in 24:
			for ij in [[row,col],[row+1,col],[row+1,col+1],[row,col],[row+1,col+1],[row,col+1]]:
				var y:=float(ij[0])/30.;var u:=float(ij[1])/24.;var x:=2.*u-1.
				var width:=lerpf(.147,.12,smoothstep(.63,1.,y))
				var z:=.163-.026*x*x+.007*sin(x*9.+y*4.)*(1.-y)*.8
				var hem:=.005*cos(x*PI)*smoothstep(.12,0.,y)
				st.set_uv(Vector2(u,y));st.add_vertex(Vector3(x*width,-.43+y*.71+hem,z))
	st.generate_normals();st.index();return st.commit()

func tailored_pocket(parent:Node3D,side:int)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 9:
		for col in 10:
			for ij in [[row,col],[row+1,col],[row+1,col+1],[row,col],[row+1,col+1],[row,col+1]]:
				var y:=float(ij[0])/9.;var u:=float(ij[1])/10.
				var width:=.043*lerpf(.72,1.,smoothstep(0.,.26,y))
				var x:=side*.109+(u-.5)*width*2.
				var depth:=.125*sqrt(maxf(.04,1.-pow(x/.208,2.)))+.005+.004*sin(PI*y)*sin(PI*u)
				st.set_color(Color(1.,1.,1.));st.add_vertex(Vector3(x,.102+y*.068,depth))
	st.generate_normals();st.index()
	geo.mesh(parent,st.commit(),Vector3.ZERO,"uniform")

func fabric_surface(rows:Array,garment:String="jacket")->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(geo.colors.uniform)
	var segments:=40
	if rows[0][1]<rows[-1][1]:rows.reverse()
	var refined:Array=[]
	for i in rows.size()-1:
		var a:Array=rows[i];var b:Array=rows[i+1]
		for k in 3:
			var t:=float(k)/3.;var r:Array=a.duplicate()
			for j in 5:r[j]=lerpf(a[j],b[j],t)
			var weights:Dictionary={}
			for source in [[a,1.-t],[b,t]]:
				var row:Array=source[0];var blend:float=source[1]
				for part in [[row[5],1.-row[7]],[row[6],row[7]]]:
					var id:int=bones[part[0]]
					weights[id]=weights.get(id,0.)+part[1]*blend
			r.append(weights)
			refined.append(r)
	var last:Array=rows[-1].duplicate();last.append({bones[last[5]]:1.-last[7],bones[last[6]]:last[7]});refined.append(last);rows=refined
	for i in rows.size()-1:
		for j in segments:
			for ij in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
				var r:Array=rows[ij[0]]
				var t:float=TAU*float(ij[1]%segments)/segments
				var ids:=PackedInt32Array([0,0,0,0]);var weights:=PackedFloat32Array([0.,0.,0.,0.]);var k:=0
				for id in r[8]:
					ids[k]=id;weights[k]=r[8][id];k+=1
				st.set_bones(ids);st.set_weights(weights)
				var limb:bool=str(r[5]).begins_with("arm") or str(r[5]).begins_with("fore") or str(r[5]).begins_with("thigh") or str(r[5]).begins_with("shin")
				var leg:bool=str(r[5]).begins_with("thigh") or str(r[5]).begins_with("shin")
				var fold_y:float=.48 if leg else 1.055 if limb else .99
				var crease:=exp(-pow((r[1]-fold_y)/(.13 if limb else .19),2.))
				var diagonal:=sin((r[1]-fold_y)*91.+3.5*sin(t*2.+identity*.4))
				var fold:=.012*sin(t*5.+r[1]*39.+identity*.3)+.008*cos(t*11.-r[1]*75.)+crease*diagonal*.057
				var seam:=pow(maxf(0.,cos(t)),54.)+pow(maxf(0.,-cos(t)),54.)
				var wrinkle:=1.+fold+seam*.013
				var body_fit:float=[1.0,1.0,.95,.94,1.07,1.05,.97,1.02,.97,.99,.94,1.03][identity]
				var waist_fit:float=[1.06,.96,.93,.91,1.08,1.05,.94,1.0,.90,.96,.92,1.04][identity]
				var fit:=lerpf(waist_fit,body_fit,smoothstep(1.02,1.25,r[1]))
				var radius_x:float=r[3]*(lerpf(1.,fit,smoothstep(.82,.97,r[1])) if not limb else body_fit)
				var tint:=clampf(.96+.045*fold*10.-.055*seam-.028*cos(t*3.+r[1]*13.),.78,1.)
				var tone:=Color(tint,tint,tint,1.)
				if leg or garment=="waist":tone*=Color(.81,.85,.90,1.) if identity in [0,2,6,7,9] else Color(.87,.90,.93,1.)
				st.set_color(tone)
				st.set_uv(Vector2(float(ij[1])/segments,r[1]*2.))
				st.add_vertex(Vector3(r[0]+cos(t)*radius_x*wrinkle,r[1],r[2]+sin(t)*r[4]*wrinkle))
	st.generate_normals();st.index()
	var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=geo.colors.uniform;add_child(mi)
	var skin:=Skin.new()
	for i in skeleton.get_bone_count():skin.add_bind(i,skeleton.get_bone_global_rest(i).affine_inverse())
	mi.skin=skin;mi.skeleton=mi.get_path_to(skeleton)
func build_clothing()->void:
	fabric_surface([
		[0,.937,0,.001,.001,"hips","chest",.1],
		[0,.94,0,.163,.109,"hips","chest",.1],
		[0,.955,0,.166,.111,"hips","chest",.15],
		[0,.979,0,.158,.106,"hips","chest",.28],
		[0,1.04,0,.145,.103,"hips","chest",.62],
		[0,1.15,0,.172,.12,"chest","hips",0.],
		[0,1.25,0,.195,.122,"chest","hips",0.],
		[0,1.32,0,.205,.115,"chest","hips",0.],
		[0,1.37,0,.145,.095,"chest","hips",0.],
		[0,1.405,0,.066,.059,"chest","neck",.15],
		[0,1.412,0,.001,.001,"neck","chest",0.]])
	fabric_surface([
		[0,.822,0,.001,.001,"hips","thighL",.0],
		[0,.837,-.003,.155,.095,"hips","thighL",.0],
		[0,.865,-.004,.172,.102,"hips","chest",.0],
		[0,.902,0,.171,.108,"hips","chest",.0],
		[0,.934,0,.159,.105,"hips","chest",.0],
		[0,.952,0,.155,.104,"hips","chest",.0],
		[0,.965,0,.001,.001,"hips","chest",.0]],"waist")
	for side in [-1,1]:
		var suffix:="L" if side<0 else "R"
		var a:="arm"+suffix;var f:="fore"+suffix;var th:="thigh"+suffix;var sh:="shin"+suffix
		fabric_surface([
			[side*.168,1.367,0,.001,.001,a,"chest",.85],
			[side*.177,1.362,0,.032,.039,a,"chest",.70],
			[side*.190,1.348,0,.052,.061,a,"chest",.55],
			[side*.201,1.325,0,.066,.074,a,"chest",.36],
			[side*.215,1.28,0,.064,.071,a,"chest",.12],
			[side*.220,1.20,0,.059,.064,a,f,0.],
			[side*.220,1.12,0,.051,.056,a,f,.15],
			[side*.218,1.055,0,.053,.055,a,f,.5],
			[side*.217,1.00,0,.052,.054,f,a,.12],
			[side*.217,.93,0,.046,.048,f,a,0.],
			[side*.215,.85,0,.038,.041,f,a,0.],
			[side*.215,.80,0,.037,.039,f,a,0.],
			[side*.215,.795,0,.001,.001,f,a,0.]])
		fabric_surface([
			[side*.09,.932,0,.001,.001,th,"hips",1.],
			[side*.086,.907,0,.084,.096,th,"hips",.94],
			[side*.084,.875,0,.092,.102,th,"hips",.80],
			[side*.092,.81,0,.093,.101,th,"hips",.40],
			[side*.102,.71,0,.084,.093,th,sh,0.],
			[side*.103,.60,.008,.072,.078,th,sh,0.],
			[side*.103,.51,0,.066,.067,th,sh,.22],
			[side*.101,.45,.013,.059,.068,th,sh,.50],
			[side*.098,.39,0,.063,.070,sh,th,.12],
			[side*.097,.29,0,.065,.071,sh,th,0.],
			[side*.099,.19,0,.053,.054,sh,th,0.],
			[side*.099,.122,0,.051,.056,sh,th,0.],
			[side*.099,.11,0,.001,.001,sh,th,0.]])
