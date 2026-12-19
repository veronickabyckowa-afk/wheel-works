extends RefCounted
## Human head/hand topology adapted from MakeHuman CC0, original rig and materials.
## Meshes are shared across repeated profile previews; only pose and PPE are per actor.
static var source:Dictionary={}
static var cache:Dictionary={}
# male youth / female youth / older male, weights, asymmetry and individual shape.
const IDENTITIES=[
 [0,.62,.0,.035,.012], [0,.12,.0,.075,.005], [0,.22,.0,-.045,.025],
 [1,0.,.0,-.035,-.008], [0,.45,.0,.03,-.015], [0,.72,.0,.055,.022],
 [0,.58,.0,-.015,.010], [0,.06,.0,.02,-.018], [0,.04,.0,-.07,.008]]
const SKIN=["b98770","c7977b","d1a996","d8ab94","b68a71","ba947e","c49c87","bd907a","d6ae94"]
const HAIR=["514139","594333","382e28","533a2e","453631","3c3531","65584f","6a513b","302a27"]
const IRIS=["5a6757","6b523b","637982","685a44","59554a","4d6569","7c7d68","6e5847","536b78"]
static func ensure()->void:
	if source.is_empty():
		var pack:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/human_anatomy.json"))
		source=JSON.parse_string(Marshalls.base64_to_raw(pack.gzip).decompress_dynamic(-1,FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
static func vec(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
static func gauss(x:float,y:float,cx:float,cy:float,sx:float,sy:float)->float:
	return exp(-pow((x-cx)/sx,2.)-pow((y-cy)/sy,2.))
static func eye_center(identity:int)->Vector3:
	ensure()
	var v:Array=IDENTITIES[identity%9]
	return vec(source.head.eyes[int(v[0])]).lerp(vec(source.head.eyes[2]),v[1])+Vector3(0.,-.0016,0.)
static func position(i:int,id:int)->Vector3:
	var d:Array=IDENTITIES[id%9];var p:=vec(source.head.morphs[int(d[0])][i]).lerp(vec(source.head.morphs[2][i]),d[1])
	var q:=vec(source.head.base[i])
	# Small individual jaw, nose and facial asymmetry, not uniform scaling of a single face.
	p.x*=1.+d[3]*(.4+.6*gauss(absf(q.x),q.y,.52,6.65,.55,.72))
	p.z+=d[4]*.20*gauss(q.x,q.y,0.,6.97,.25,.27)
	p.x+=.0012*sin(q.y*3.+id*1.8)*smoothstep(.15,1.3,q.z)
	p.x*=lerpf(.72,1.,smoothstep(-.095,-.055,p.y))
	p.z*=lerpf(.52,1.,smoothstep(-.095,-.046,p.y)) if p.z<0. else 1.
	# Sculpt the jaw and cheek planes below the eye sockets.
	var jaw:float=[.04,.08,-.06,-.045,.09,.055,-.06,-.02,-.08][id]
	p.x*=1.+jaw*gauss(p.x,p.y,0.,-.032,.105,.039)
	p.z+=jaw*.047*gauss(p.x,p.y,0.,-.048,.033,.020)*smoothstep(.04,.09,p.z)
	p.y+=.003*gauss(absf(p.x),p.y,.024,-.021,.013,.012)*smoothstep(.065,.092,p.z)
	var upper:=gauss(absf(p.x),p.y,.031,.054,.013,.004)*smoothstep(.074,.086,p.z)
	p.y+=upper*(.00045 if id==3 else .0016)
	return p
static func skin_color(q:Vector3,id:int,p:Vector3)->Color:
	var col:=Color(SKIN[id%9]);var front:=smoothstep(.60,1.39,q.z);var x:=absf(q.x)
	var cheek:=gauss(x,q.y,.52,6.97,.28,.32)*front
	var nose:=gauss(x,q.y,.09,6.92,.17,.22)*front
	var lip:=gauss(x,q.y,.13,6.68,.30,.095)*smoothstep(1.34,1.52,q.z)
	var orbit:=gauss(x,q.y,.31,7.23,.25,.11)*front
	var brow:=gauss(x,q.y,.38,7.49-.12*absf(x-.3),.29,.085)*front
	var ear:=smoothstep(.66,.85,x)*gauss(x,q.y,.79,7.06,.22,.43)
	col=col.lerp(Color("bd796c"),clampf(.23*cheek+.18*nose+.33*ear,0.,.4))
	col=col.lerp(Color("9e625e"),lip*.77)
	col=col.lerp(Color("826f68"),orbit*.24)
	col=col.lerp(Color(HAIR[id%9]),brow*.94)
	if id in [0,1,4,5,6,7]:
		var beard:=gauss(x,q.y,.39,6.45,.50,.31)*front+gauss(x,q.y,.18,6.79,.18,.07)*front
		col=col.lerp(Color("726052"),clampf(beard*(.17 if id in [1,7] else .34),0.,.36))
	var fine:=sin(q.x*410.+q.y*264.+q.z*189.)*sin(q.y*311.-q.z*415.)
	var mask:=grooming(p,id)
	var tint:=Color(HAIR[id]).lerp(Color("968779"),.57 if id==6 else .0)
	col=col.lerp(tint,maxf(mask.x,maxf(mask.y*.89,mask.z*(.66 if id in [0,5] else .31))))
	return col.lightened(maxf(0.,fine)*.026).darkened(maxf(0.,-fine)*.035).srgb_to_linear()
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
	ensure();id=posmod(id,9);var key:="head%d"%id
	if cache.has(key):return cache[key]
	var vertices:=PackedVector3Array();var colors:=PackedColorArray()
	var talk_pos:=PackedVector3Array();var blink_pos:=PackedVector3Array()
	var ec:=eye_center(id)
	for i in source.head.base.size():
		var p:=position(i,id);var q:=vec(source.head.base[i]);vertices.append(p);colors.append(skin_color(q,id,p))
		# Subtle talk shape: lower lip and chin move down rather than a detached mouth object.
		var v:=p;var w:=gauss(q.x,q.y,0.,6.56,.43,.20)*smoothstep(.65,1.45,q.z)
		v.y-=.0055*w;v.z-=.0015*w;talk_pos.append(v)
		v=p
		# Blink brings the upper lid down near the eyeball, leaves nose and brow untouched.
		var d:=Vector2(absf(p.x)-ec.x,p.y-ec.y)
		if d.y>0. and d.y<.013 and absf(d.x)<.016 and p.z>ec.z:
			v.y-=minf(d.y+.003,.010)*exp(-pow(d.x/.012,4.))*smoothstep(.013,.006,d.y)
		blink_pos.append(v)
	var fs:Array=source.head.faces;var ar:=arrays(vertices,fs,colors)
	var bm:Array=[];bm.resize(Mesh.ARRAY_MAX);bm[Mesh.ARRAY_VERTEX]=talk_pos;bm[Mesh.ARRAY_NORMAL]=normal_array(talk_pos,fs)
	var bk:Array=[];bk.resize(Mesh.ARRAY_MAX);bk[Mesh.ARRAY_VERTEX]=blink_pos;bk[Mesh.ARRAY_NORMAL]=normal_array(blink_pos,fs)
	var mesh:=ArrayMesh.new();mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED;mesh.add_blend_shape("Speech");mesh.add_blend_shape("Blink")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar,[bm,bk])
	cache[key]=mesh;return mesh
# Masks use the morphed mesh in millimetres. Keep the hairline off the ears.
static func grooming(p:Vector3,id:int)->Vector3:
	var x:=absf(p.x)*1000.
	var y:=p.y*1000.
	var z:=p.z*1000.
	var temple:=smoothstep(42.,71.,x)
	var recession:float=[12.,2.,4.,0.,6.,14.,21.,3.,1.][id]
	var line:=110.+recession+temple*9.+3.*sin(p.x*80.+id)
	line=lerpf(10.,line,smoothstep(-42.,75.,z))
	line=maxf(line,55.*smoothstep(57.,72.,x)+9.)
	var scalp:=smoothstep(line-3.,line+3.,y)*(1.-smoothstep(76.,82.,x))
	var arch:=sin(clampf((x-11.)/44.,0.,1.)*PI)
	var by:=68.+arch*(6. if id in [3,6,8] else 3.)-maxf(x-43.,0.)*.47+1.4*sin(id+signf(p.x))
	var brow:=smoothstep(9.,16.,x)*smoothstep(56.,46.,x)*smoothstep(6. if id!=3 else 4.,1.,absf(y-by))*smoothstep(53.,74.,z)
	var beard:=0.
	if id in [0,1,4,5,7]:
		var jaw:=smoothstep(-32.+.60*x,-41.+.62*x,y)*smoothstep(6.,29.,z)*smoothstep(-80.,-55.,y)
		var upper:=smoothstep(0.,-7.,y)*smoothstep(-18.-x*.20,-11.-x*.20,y)*smoothstep(30.,17.,x)*smoothstep(81.,97.,z)
		beard=maxf(jaw,upper)*(1.-smoothstep(65.,72.,x))
	return Vector3(scalp,brow,beard)

static func hair(id:int)->ArrayMesh:
	ensure()
	id=posmod(id,9)
	var key:="hair%d"%id
	if cache.has(key):return cache[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=RandomNumberGenerator.new()
	rng.seed=3849+id
	var data:=head(id).surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var sweep:float=[-.45,.85,-.9,.26,.7,-.6,-.87,.42,-.75][id]
	var lift:float=[7.,16.,14.,13.,5.,4.,9.,12.,17.][id]
	for f in source.head.faces:
		for k in range(1,f.size()-1):
			var a:int=f[0]
			var b:int=f[k]
			var c:int=f[k+1]
			var ab:=points[b]-points[a]
			var ac:=points[c]-points[a]
			var count:=int(ab.cross(ac).length()*70000.+rng.randf())
			for j in count:
				var u:=rng.randf()
				var v:=rng.randf()
				if u+v>1.:
					u=1.-u
					v=1.-v
				var p:=points[a]+ab*u+ac*v
				var mask:=grooming(p,id)
				if mask.z>0. and id not in [0,5]:continue
				if mask[mask.max_axis_index()]<=rng.randf():continue
				var n:=(normals[a]*(1.-u-v)+normals[b]*u+normals[c]*v).normalized()
				var top:=smoothstep(.068,.135,p.y)
				var direction:=Vector3(sweep*top*2.7,-1.+top*1.45,-.66)
				var length:=lerpf(7.,lift*1.7,top)
				var height:=lerpf(3.,lift,top)
				var width:=1.13
				if mask.y>0.:
					direction=Vector3(signf(p.x),.25,-.2)
					length=5.
					height=1.3
					width=.64
				elif mask.z>0.:
					direction=Vector3(signf(p.x)*.18,-1.,-.28)
					length=10. if id in [0,5] else 3.
					height=5. if id in [0,5] else 1.6
					width=.76
				direction+=Vector3(rng.randf_range(-.15,.15),rng.randf_range(-.1,.1),rng.randf_range(-.12,.12))
				var t:=direction.slide(n).normalized()
				var across:=n.cross(t).normalized()
				var h:=height*.001*rng.randf_range(.68,1.08)
				var flow:=t*length*.001*rng.randf_range(.72,1.14)
				var middle:=p+flow*.47+n*h
				var tip:=p+flow+n*(h*.47-flow.length_squared()*5.)
				var w:=across*width*.001
				var color:=Color(HAIR[id]).lightened(rng.randf_range(.0,.105))
				if mask.y>0.:color=color.darkened(.42)
				if mask.y==0. and id in [0,5,6] and rng.randf()<(.67 if id==6 else .23):color=Color("94887e")
				for idx in [0,1,2,2,1,3,2,3,4]:
					var side:float=[-1.,1.,-1.,1.,0.][idx]
					st.set_normal((n+across*side*.48).normalized())
					st.set_color(color.darkened(.12 if idx<2 else .0).srgb_to_linear())
					st.add_vertex((p-n*.0004 if idx<2 else middle if idx<4 else tip)+w*side)
	st.index()
	var mesh:=st.commit()
	cache[key]=mesh
	return mesh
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
	var rings:=[0.,.0028,.0032,.0042,.0054,.0061,.0065]
	for i in rings.size()-1:
		for j in 64:
			for ij in [[i,j],[i+1,j+1],[i+1,j],[i,j],[i,j+1],[i+1,j+1]]:
				var k:int=ij[0];var t:float=TAU*float(ij[1]%64)/64.;var r:float=rings[k]
				var col:=Color(IRIS[id%9])
				if k<=1:col=Color("111414")
				elif k>=5:col=Color("303637").lerp(col,.26 if k==5 else 0.)
				else:col=col.lightened(.11+.13*sin(t*31.+k*1.2)+.07*cos(t*19.))
				var z:=sqrt(.0146*.0146-r*r)+.0003
				st.set_color(col.srgb_to_linear());st.set_normal(Vector3(cos(t)*r,sin(t)*r,z).normalized());st.add_vertex(Vector3(cos(t)*r,sin(t)*r,z))
	st.index();var mesh:=st.commit();cache[key]=mesh;return mesh
