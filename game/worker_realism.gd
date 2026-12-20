extends RefCounted
## Human head/hand topology adapted from MakeHuman CC0, original rig and materials.
## Meshes are shared across repeated profile previews; only pose and PPE are per actor.
static var source:Dictionary={}
static var cache:Dictionary={}
# male youth / female youth / older male, weights, asymmetry and individual shape.
const IDENTITIES=[
 [0,.62,.0,.035,.012], [0,.43,.0,.075,.005], [0,.34,.0,-.045,.025],
 [1,0.,.0,-.035,-.008], [0,.45,.0,.03,-.015], [0,.72,.0,.055,.022],
 [0,.58,.0,-.015,.010], [0,.29,.0,.02,-.018], [0,.16,.0,-.07,.008],
 [0,.23,.0,.046,-.032], [1,0.,.0,.049,.016], [0,.28,.0,-.038,.033]]
const SKIN=["b98770","c7977b","d1a996","d8ab94","b68a71","ba947e","c49c87","bd907a","d6ae94","b47c60","e1b09c","95634f"]
const HAIR=["514139","594333","382e28","533a2e","453631","3c3531","65584f","6a513b","302a27","251e21","753e32","211d24"]
const IRIS=["5a6757","6b523b","637982","685a44","59554a","4d6569","7c7d68","6e5847","536b78","60432f","426589","432c25"]
static func ensure()->void:
	if source.is_empty():
		var pack:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/human_anatomy.json"))
		source=JSON.parse_string(Marshalls.base64_to_raw(pack.gzip).decompress_dynamic(-1,FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
static func vec(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
static func gauss(x:float,y:float,cx:float,cy:float,sx:float,sy:float)->float:
	return exp(-pow((x-cx)/sx,2.)-pow((y-cy)/sy,2.))
static func eye_center(identity:int)->Vector3:
	ensure()
	var v:Array=IDENTITIES[identity%IDENTITIES.size()]
	return vec(source.head.eyes[int(v[0])]).lerp(vec(source.head.eyes[2]),v[1])+Vector3(0.,-.0016,0.)
const EYES:=[1.07,1.10,1.13,1.14,1.05,1.07,1.06,1.15,1.12,1.12,1.15,1.10]
const CHIN:=[.95,1.06,1.02,.92,.89,1.08,1.055,.95,1.015,1.,.96,1.04]
const NOSE:=[1.27,.91,.85,.82,1.32,1.14,1.07,.88,1.17,1.01,.78,1.22]
static func position(i:int,id:int)->Vector3:
	var d:Array=IDENTITIES[id%IDENTITIES.size()];var p:=vec(source.head.morphs[int(d[0])][i]).lerp(vec(source.head.morphs[2][i]),d[1])
	var q:=vec(source.head.base[i])
	# Small individual jaw, nose and facial asymmetry, not uniform scaling of a single face.
	p.x*=1.+d[3]*(.4+.6*gauss(absf(q.x),q.y,.52,6.65,.55,.72))
	p.z+=d[4]*.20*gauss(q.x,q.y,0.,6.97,.25,.27)
	p.x+=.0012*sin(q.y*3.+id*1.8)*smoothstep(.15,1.3,q.z)
	p.x*=lerpf(.72,1.,smoothstep(-.095,-.055,p.y))
	p.z*=lerpf(.52,1.,smoothstep(-.095,-.046,p.y)) if p.z<0. else 1.
	# Sculpt the jaw and cheek planes below the eye sockets.
	var jaw:float=[.04,.08,-.022,-.045,.073,.055,-.06,-.02,-.08,.018,-.095,.077][id]
	p.x*=1.+jaw*gauss(p.x,p.y,0.,-.032,.105,.039)
	p.z+=jaw*.047*gauss(p.x,p.y,0.,-.048,.033,.020)*smoothstep(.04,.09,p.z)
	var mood:float=[.002,.005, .001,.005,.002,-.001,.0,.006,.003,.004,.005,.001][id]
	p.y+=(mood+.0015*signf(p.x))*gauss(absf(p.x),p.y,.024,-.021,.013,.012)*smoothstep(.065,.092,p.z)
	var maturity:float=[.85,.64,.34,.46,.74,.92,.95,.48,.25,.36,.33,.51][id]
	var fold:=gauss(absf(p.x),p.y,.021-.32*p.y,-.014,.0038,.018)*smoothstep(.064,.090,p.z)
	p.z-=.00135*fold*maturity
	p.z+=.0023*maturity*gauss(absf(p.x),p.y,.033,.062,.025,.01)*smoothstep(.055,.078,p.z)
	var upper:=gauss(absf(p.x),p.y,.031,.054,.013,.004)*smoothstep(.074,.086,p.z)
	p.y+=upper*(.0006 if id in [3,10] else .0021)
	var cheek:=gauss(absf(p.x),p.y,.042,.017,.024,.021)*smoothstep(.046,.075,p.z)
	p.z+=cheek*(.004 if id in [1,3,7] else -.0015)
	p.x*=1.+cheek*(.044 if id in [3,4,7] else -.02)
	var muzzle:=gauss(p.x,p.y,0.,-.019,.046,.017)*smoothstep(.066,.089,p.z)
	p.x*=1.+muzzle*(.12 if id in [1,3,5,7] else -.045)
	p.z+=muzzle*(.002 if id in [3,8] else -.001)
	p.x*=1.+gauss(p.x,p.y,0.,.005,.020,.013)*smoothstep(.086,.106,p.z)*(.15 if id in [0,4,5] else -.1)
	# Taper the base of the cut neck into the shirt.
	var neck:=smoothstep(-.016,-.075,p.y)*smoothstep(.05,-.015,p.z)
	p.z=lerpf(p.z,maxf(p.z,-.042),neck)
	p.x*=1.-.31*neck
	var tuck:=smoothstep(-.019,-.063,p.y)*smoothstep(.075,.025,p.z)
	var ellipse:=Vector2(p.x/.042,p.z/.039).length()
	if ellipse>1.:
		p.x=lerpf(p.x,p.x/ellipse,tuck)
		p.z=lerpf(p.z,p.z/ellipse,tuck)
	p.z=lerpf(p.z,clampf(p.z,-.037,.037),tuck)
	# Keep the eyeball and rim of each lid concentric as the eye aperture grows.
	var center:=eye_center(id)
	center.x*=signf(p.x)
	var delta:=p-center
	var socket:=smoothstep(.032,.016,Vector2(delta.x,delta.y).length())*smoothstep(.049,.073,p.z)
	p+=delta*(EYES[id]-1.)*socket
	var nose:=gauss(p.x,p.y,0.,.007,.019,.022)*smoothstep(.073,.104,p.z)
	p.x*=1.+nose*(NOSE[id]-1.)
	p.z+=nose*(NOSE[id]-1.)*.033
	p.y*=1.+(CHIN[id]-1.)*smoothstep(.018,-.05,p.y)*smoothstep(.012,.065,p.z)
	p.x*=1.+[.02,.03,-.05,.055,.11,.015,-.04,.055,-.035,-.01,.02,.025][id]*gauss(absf(p.x),p.y,.054,.003,.028,.046)
	return p
# GL Compatibility shades in sRGB. Exported glTF vertex colors are linear.
static func vertex_tint(color:Color)->Color:
	return color if RenderingServer.get_current_rendering_method()=="gl_compatibility" and DisplayServer.get_name()!="headless" else color.srgb_to_linear()
static func skin_color(q:Vector3,id:int,p:Vector3)->Color:
	var col:=Color(SKIN[id%IDENTITIES.size()]);var front:=smoothstep(.60,1.39,q.z);var x:=absf(q.x)
	var cheek:=gauss(x,q.y,.52,6.97,.28,.32)*front
	var nose:=gauss(x,q.y,.09,6.92,.17,.22)*front
	var lip:=gauss(x,q.y,.13,6.68,.30,.095)*smoothstep(1.34,1.52,q.z)
	var orbit:=gauss(x,q.y,.31,7.23,.25,.11)*front
	var brow:=gauss(x,q.y,.38,7.49-.12*absf(x-.3),.29,.085)*front
	var ear:=smoothstep(.66,.85,x)*gauss(x,q.y,.79,7.06,.22,.43)
	col=col.lerp(Color("c6655e"),clampf(.41*cheek+.30*nose+.40*ear,0.,.4))
	col=col.lerp(Color("9e625e"),lip*.92)
	var age:float=IDENTITIES[id][1]
	var lid:=gauss(x,q.y,.338,7.108,.178,.043)*front
	col=col.lerp(Color("735754"),orbit*.32+lid*(.08+age*.16))
	col=col.lerp(Color(HAIR[id%IDENTITIES.size()]),brow*.15)
	if id in [0,1,4,5,6,7]:
		var beard:=gauss(x,q.y,.39,6.45,.50,.31)*front+gauss(x,q.y,.18,6.79,.18,.07)*front
		col=col.lerp(Color("726052"),clampf(beard*(.17 if id in [1,7] else .34),0.,.36))
	var fine:=sin(q.x*410.+q.y*264.+q.z*189.)*sin(q.y*311.-q.z*415.)
	var mask:=grooming(p,id)
	var tint:=Color(HAIR[id]).lerp(Color("968779"),.57 if id==6 else .0)
	col=col.lerp(tint,maxf(mask.x*.23,mask.y*(.58 if id in [0,5] else .22)))
	return vertex_tint(col.lightened(maxf(0.,fine)*.026).darkened(maxf(0.,-fine)*.035))
static func normal_array(verts:PackedVector3Array,fs:Array,mirror:bool=false)->PackedVector3Array:
	var normals:=PackedVector3Array();normals.resize(verts.size())
	for face in fs:
		for j in range(1,face.size()-1):
			var a:int=face[0];var b:int=face[j];var c:int=face[j+1]
			var n:Vector3=(verts[b]-verts[a]).cross(verts[c]-verts[a])
			if mirror:n=-n
			normals[a]+=n;normals[b]+=n;normals[c]+=n
	for i in normals.size():normals[i]=normals[i].normalized()
	return normals
static func indices(fs:Array,mirror:bool=false)->PackedInt32Array:
	var arr:=PackedInt32Array()
	for f in fs:
		for j in range(1,f.size()-1):
			# OBJ uses CCW, Godot uses clockwise winding.
			arr.append(f[0]);arr.append(f[j] if mirror else f[j+1]);arr.append(f[j+1] if mirror else f[j])
	return arr
static func arrays(v:PackedVector3Array,fs:Array,colors:PackedColorArray,mirror:bool=false)->Array:
	var a:Array=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_NORMAL]=normal_array(v,fs,mirror);a[Mesh.ARRAY_INDEX]=indices(fs,mirror)
	if colors.size()==v.size():a[Mesh.ARRAY_COLOR]=colors
	return a
static func head(id:int)->ArrayMesh:
	ensure();id=posmod(id,IDENTITIES.size());var key:="head%d"%id
	if cache.has(key):return cache[key]
	var vertices:=PackedVector3Array();var colors:=PackedColorArray()
	var talk_pos:=PackedVector3Array();var blink_pos:=PackedVector3Array()
	var smile:=PackedVector3Array()
	var focus:=PackedVector3Array()
	var ec:=eye_center(id)
	for i in source.head.base.size():
		var p:=position(i,id);var q:=vec(source.head.base[i]);vertices.append(p);colors.append(skin_color(q,id,p))
		# Subtle talk shape: lower lip and chin move down rather than a detached mouth object.
		var v:=p;var w:=gauss(q.x,q.y,0.,6.56,.43,.20)*smoothstep(.65,1.45,q.z)
		v.y-=.0055*w;v.z-=.0015*w;talk_pos.append(v)
		v=p
		# Blink brings the upper lid down near the eyeball, leaves nose and brow untouched.
		var d:=Vector2(absf(p.x)-ec.x,p.y-ec.y)
		if d.y>0. and d.y<.016 and absf(d.x)<.020 and p.z>ec.z:
			v.y-=minf(d.y+.004,.013)*exp(-pow(d.x/.015,4.))*smoothstep(.016,.008,d.y)
		blink_pos.append(v)
		var front:=smoothstep(.052,.085,p.z)
		var corner:=gauss(absf(p.x),p.y,.026,-.018,.016,.014)*front
		var cheek:=gauss(absf(p.x),p.y,.04,.021,.022,.018)*front
		smile.append(p+Vector3(signf(p.x)*.003*corner,.004*corner+.0028*cheek,.002*cheek))
		var brow:=gauss(absf(p.x),p.y,.019,.071,.025,.013)*front
		var lip:=gauss(p.x,p.y,0.,-.019,.024,.01)*front
		focus.append(p+Vector3(-signf(p.x)*.002*brow,-.004*brow-.001*corner,-.0015*lip))
	var fs:Array=source.head.faces;var ar:=arrays(vertices,fs,colors)
	var uv:=PackedVector2Array()
	for point in vertices:uv.append(face_uv(point))
	ar[Mesh.ARRAY_TEX_UV]=uv
	var mesh:=ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var shapes:=[]
	for label in ["Speech","Blink","Smile","Focus"]:
		mesh.add_blend_shape(label)
	for verts in [talk_pos,blink_pos,smile,focus]:
		var shape:=[]
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX]=verts
		shape[Mesh.ARRAY_NORMAL]=normal_array(verts,fs)
		shapes.append(shape)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar,shapes)
	cache[key]=mesh;return mesh
# Masks use the morphed mesh in millimetres. Keep the hairline off the ears.
static func grooming(p:Vector3,id:int)->Vector2:
	var x:=absf(p.x)*1000.
	var y:=p.y*1000.
	var z:=p.z*1000.
	var temple:=smoothstep(42.,71.,x)
	var recession:float=[12.,2.,4.,0.,6.,14.,21.,3.,1.,0.,1.,9.][id]
	var line:=110.+recession+temple*9.+3.*sin(p.x*80.+id)
	line=lerpf(10.,line,smoothstep(-42.,75.,z))
	line=maxf(line,55.*smoothstep(57.,72.,x)+9.)
	var scalp:=smoothstep(line-3.,line+3.,y)*(1.-smoothstep(76.,82.,x))

	var beard:=0.
	if id in [0,1,4,5,7,11]:
		var jaw:=smoothstep(-32.+.60*x,-41.+.62*x,y)*smoothstep(6.,29.,z)*smoothstep(-80.,-55.,y)
		var upper:=smoothstep(0.,-7.,y)*smoothstep(-18.-x*.20,-11.-x*.20,y)*smoothstep(30.,17.,x)*smoothstep(81.,97.,z)
		beard=maxf(jaw,upper)*(1.-smoothstep(65.,72.,x))
	return Vector2(scalp,beard)

# The scalp is a swept continuous surface. A shared tiled texture supplies the
# fine fibres, so the silhouette and parting stay stable across camera distances.
static func fibre_map()->Texture2D:
	if cache.has("fibres"):return cache.fibres
	var img:=Image.create(256,128,false,Image.FORMAT_RGB8)
	var rng:=RandomNumberGenerator.new()
	rng.seed=64
	for x in 256:
		var value:=rng.randf_range(.75,.99)
		for y in 128:
			var v:=value+.041*sin(TAU*(3.*y/128.+x*.42))+.018*cos(TAU*(9.*y/128.+x*.15))
			img.set_pixel(x,y,Color(v,v,v))
	img.generate_mipmaps()
	cache.fibres=ImageTexture.create_from_image(img)
	return cache.fibres

static func hair(id:int)->ArrayMesh:
	id=posmod(id,IDENTITIES.size())
	var key:="hair%d"%id
	if cache.has(key):return cache[key]
	const N:=192
	const ROWS:=44
	var verts:=PackedVector3Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	var faces:=[]
	var sweep:float=[-.32,.82,-.63,-1.03,.2,.08,-.78,.52,-.65,-.92,.74,-.23][id]
	var lift:float=[6.,13.,8.,10.,5.,3.,8.,11.,13.,11.,10.,5.][id]
	var recede:float=[12.,1.,4.,-9.,7.,12.,31.,3.,0.,-4.,-5.,8.][id]
	var is_bun:=id in [3,10]
	var width:float=[79.,80.,76.,74.,79.,80.,77.,78.,76.,79.,77.,77.][id]
	var base:=Color(HAIR[id]).lerp(Color("b2a99e"),[.34,.0,.0,.0,.12,.43,.69,.0,.0,.0,.0,.06][id])
	for row in ROWS+1:
		var f:=float(row)/ROWS
		for j in N+1:
			var a:=TAU*(float(j)/N-.5)
			var side:=absf(a)
			var front:=smoothstep(1.6,.32,side)
			var edge:=lerpf(74.,9.,smoothstep(1.71,2.63,side))
			edge-=17.*exp(-pow((side-1.27)/.14,2.))
			edge+=smoothstep(1.28,.72,side)*(29.+recede+8.*sin(a*2.7)*sin(a*2.7))
			edge+=front*(3.*sin(7.*a+id)+2.*sin(13.*a+1.))
			if is_bun:
				edge+=front*(7.+9.*sin(a*3.1))
			elif id==6:
				edge+=front*(14.*sin(2.6*a)*sin(2.6*a)-4.)
			elif id==5:
				edge=lerpf(edge,117.+7.*sin(a*2.)*sin(a*2.),front)
			if id in [2,7,9,10]:
				edge-=front*(6.+8.*sin(a*4.+id)+3.*cos(a*13.))
			if id in [0,4]:edge+=front*16.
			if id in [1,7,9]:
				edge-=front*(9.+9.*sin(a*3.+id*.76)+2.5*cos(17.*a+id))
			if id in [2,8]:
				edge-=front*(11.+4.8*sin(5.*a+id)+2.*cos(23.*a))
			var angle:=lerpf(asin(clampf((edge-76.)/98.,-.99,.99)),PI*.5,f)
			var crest:=smoothstep(0.,.20,f)*smoothstep(1.,.55,f)
			var t:=a+sweep*f*(1.9-f)*.83
			var wave:float=a*[22.,17.,13.,15.,31.,46.,25.,19.,14.,16.,12.,44.][id]+1.3*sin(6.*a+id)+2.4*f
			var groove:=pow(.5+.5*cos(wave),4.)
			var part:=exp(-pow((a+signf(sweep)*.49)/.047,2.))*front
			var shape:=lift*(.29+.71*front)*(.88+.12*sin(7.*a)-.13*groove-.44*part)
			var puff:=smoothstep(.0,.13,f)*(3.+shape*crest)
			if id==5:puff*=.29
			if id in [2,7,8,9,10,11]:
				puff+=crest*(.65*sin(wave*2.)+1.2*cos(wave+f*7.))
			if id in [0,4,6]:puff*=.61
			var radius:=cos(angle)*(1.+.11*sin(angle)*sin(angle))
			var x:=(width+puff)*sin(t)*radius
			var z:=(-6. if not is_bun else 6.)+((108. if not is_bun else 101.)+puff)*cos(t)*radius
			var y:=76.+sin(angle)*(96.+(lift*.50 if not is_bun else 5.))+crest*shape*.62
			var root:=smoothstep(.052,0.,f)
			if id in [2,7,8,9,10,11]:
				y+=crest*front*1.7*sin(wave)
			var point:=Vector3(x*(1.-root*.11),y-root*2.,z*(1.-root*.11))
			verts.append(point*.001)
			var hue:=base.lightened(.044+.034*sin(wave*.48)+.026*sin(a*79.))
			hue=hue.darkened(.075*groove+.28*part+.17*root)
			if id in [5,11]:
				hue=base.lerp(Color(SKIN[id]),.08+.085*sin(577.*a+195.*f))
			colors.append(vertex_tint(hue))
			uv.append(Vector2(3.*j/N+.015*sin(5.*f+7.*a),f))
			if row and j:
				var k:=row*(N+1)+j
				faces.append([k-N-2,k-N-1,k,k-1])
	var data:=arrays(verts,faces,colors)
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	for row in ROWS+1:
		var first:=row*(N+1)
		var merged:=(normals[first]+normals[first+N]).normalized()
		normals[first]=merged
		normals[first+N]=merged
	for j in N+1:normals[ROWS*(N+1)+j]=Vector3.UP
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uv
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	cache[key]=mesh
	return mesh
# Frontal UVs in millimetres. Fold rear and side vertices away from the brow patch.
static func face_uv(p:Vector3)->Vector2:
	return Vector2(.5+p.x*5.,.5-(p.y-.022)*5.+.38*smoothstep(.058,.024,p.z))

static func complexion(id:int)->Texture2D:
	var key:="complexion%d"%id
	if cache.has(key):return cache[key]
	const SIZE:=384
	var img:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1041+id
	img.fill(Color.WHITE)
	for j in range(45,382):
		var y:=22.+(.5-float(j)/SIZE)*200.
		for i in range(63,321):
			var x:=(float(i)/SIZE-.5)*200.
			var ax:=absf(x)
			var strength:=smoothstep(67.,52.,ax)*smoothstep(96.,81.,y)*smoothstep(-76.,-58.,y)
			var noise:=rng.randf_range(.0,.046)*strength
			var col:=Color.WHITE.darkened(noise)
			# Distinct fine complexion features, limited to facial UV inside the forehead/cheeks.
			var age:float=[.7,.24,.14,.08,.51,.86,1.,.22,.10,.08,.03,.17][id]
			var forehead:=smoothstep(33.,8.,ax)*smoothstep(112.,90.,y)
			var age_line:=0.
			for row in 3:
				var center_y:=85.+row*6.5+1.5*sin(x*.13+row)
				age_line=maxf(age_line,exp(-pow((y-center_y)/.9,2.))*forehead)
			var temple:=smoothstep(42.,62.,ax)*smoothstep(19.,33.,y)*smoothstep(70.,52.,y)
			var crease:=exp(-pow((y-(48.-.38*(ax-44.)))/.85,2.))*temple
			col=col.darkened((age_line*.10+crease*.16)*age)
			if id in [3,7,10] and rng.randf()<.012 and y>13. and y<44. and ax<52.:
				col=col.lerp(Color("b88972"),.31*strength)
			if y>52. and y<86. and ax>8. and ax<59.:
				var t:=clampf((ax-10.)/46.,0.,1.)
				var arch:float=[3.,4.,5.,8.,3.,4.,6.,5.,5.,3.,6.,2.][id]
				var center:=69.+arch*sin(PI*t*.94)-7.*pow(t,4.)+signf(x)*sin(id+.4)*1.5
				var breadth:float=[4.,4.5,3.,2.8,4.,4.8,3.8,3.2,3.4,5.,3.,5.][id]
				var d:=(y-center)/(breadth*(1.1-.73*t*t))
				var line:=smoothstep(0.,.12,t)*smoothstep(1.,.78,t)
				var hairs:=.94+.08*cos(4.*ax-y*3.)+.07*sin(ax*2.-y*6.)
				var value:=exp(-d*d*.85)*line*minf(1.,hairs)
				col=col.lerp(Color("342a27") if id!=6 else Color("736663"),value)
			if y<40. and y>6. and id in [2,3,7,8,10] and rng.randf()<.018:
				col=col.lerp(Color("bb886c"),.57*strength)
			if y<3. and id in [0,1,4,5,7,11]:
				var mask:=smoothstep(-26.+ax*.50,-40.+ax*.55,y)
				mask=maxf(mask,smoothstep(-1.,-8.,y)*smoothstep(-16.-ax*.23,-11.-ax*.23,y)*smoothstep(32.,18.,ax))
				var dark:=rng.randf_range(.05,.24) if id in [0,5] else rng.randf_range(.0,.17)
				col=col.darkened(dark*mask*strength)
			img.set_pixel(i,j,col)
	img.generate_mipmaps()
	cache[key]=ImageTexture.create_from_image(img)
	return cache[key]

static func skin_normal(id:int)->Texture2D:
	var key:="skin_normal%d"%id
	if cache.has(key):return cache[key]
	var img:=Image.create(256,256,false,Image.FORMAT_RGB8)
	var noise:=FastNoiseLite.new();noise.seed=1841+id;noise.frequency=.54
	for y in 256:
		for x in 256:
			var dx:=noise.get_noise_2d(x+1,y)-noise.get_noise_2d(x-1,y)
			var dy:=noise.get_noise_2d(x,y+1)-noise.get_noise_2d(x,y-1)
			var v:=Vector3(-dx*.12,-dy*.12,1.).normalized()*.5+Vector3.ONE*.5
			img.set_pixel(x,y,Color(v.x,v.y,v.z))
	img.generate_mipmaps();cache[key]=ImageTexture.create_from_image(img)
	return cache[key]

static func hand(side:int,gloved:bool)->ArrayMesh:
	ensure();var key:="hand%d_%d"%[side,int(gloved)]
	if cache.has(key):return cache[key]
	var v:=PackedVector3Array()
	for q in source.hand.positions:
		var p:=vec(q);p.x*=side;p.x*=.86;p.z*=.88
		if gloved:p=Vector3(p.x*1.035,p.y*1.015,p.z*1.10)
		v.append(p)
	var a:=arrays(v,source.hand.faces,PackedColorArray(),side<0);var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);cache[key]=mesh;return mesh
static func iris(id:int)->ArrayMesh:
	var key:="iris%d"%id
	if cache.has(key):return cache[key]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pupil:float=[.0030,.0034,.0032,.0031,.0033,.0030,.0032,.0036,.0033,.0032,.0035,.0031][id]
	var rings:=[0.,pupil,pupil+.0006,.0048,.0059,.0067,.0071]
	for i in rings.size()-1:
		for j in 64:
			for ij in [[i,j],[i+1,j+1],[i+1,j],[i,j],[i,j+1],[i+1,j+1]]:
				var k:int=ij[0];var t:float=TAU*float(ij[1]%64)/64.;var r:float=rings[k]
				var col:=Color(IRIS[id%IDENTITIES.size()])
				if k<=1:col=Color("111414")
				elif k>=5:col=Color("303637").lerp(col,.26 if k==5 else 0.)
				else:col=col.lerp(Color("4a4b46"),.20).lightened(.025+.06*sin(t*31.+k*1.2)+.04*cos(t*19.))
				var z:=sqrt(.0146*.0146-r*r)+.0003
				st.set_color(vertex_tint(col));st.set_normal(Vector3(cos(t)*r,sin(t)*r,z).normalized());st.add_vertex(Vector3(cos(t)*r,sin(t)*r,z))
	st.index();var mesh:=st.commit();cache[key]=mesh;return mesh
