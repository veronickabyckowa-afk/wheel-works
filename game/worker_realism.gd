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
	return vec(source.head.eyes[int(v[0])]).lerp(vec(source.head.eyes[2]),v[1])
static func position(i:int,id:int)->Vector3:
	var d:Array=IDENTITIES[id%9];var p:=vec(source.head.morphs[int(d[0])][i]).lerp(vec(source.head.morphs[2][i]),d[1])
	var q:=vec(source.head.base[i])
	# Small individual jaw, nose and facial asymmetry, not uniform scaling of a single face.
	p.x*=1.+d[3]*(.4+.6*gauss(absf(q.x),q.y,.52,6.65,.55,.72))
	p.z+=d[4]*.20*gauss(q.x,q.y,0.,6.97,.25,.27)
	p.x+=.0012*sin(q.y*3.+id*1.8)*smoothstep(.15,1.3,q.z)
	p.x*=lerpf(.72,1.,smoothstep(-.095,-.055,p.y))
	return p
static func skin_color(q:Vector3,id:int)->Color:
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
	# Short cropped hair follows the original scalp; feathered colour avoids polygonal wig edges.
	var line:=lerpf(6.91,7.67+IDENTITIES[id][1]*.08,smoothstep(-.1,1.2,q.z))+.045*sin(q.x*8.+id*.3)
	var coverage:=smoothstep(line-.035,line+.045,q.y)
	var tint:=Color(HAIR[id]).lightened(.025+.07*maxf(0.,fine))
	if id in [0,5,6]:tint=tint.lerp(Color("8a827c"),.10+.10*maxf(0.,fine))
	col=col.lerp(tint,coverage*.98)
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
		var p:=position(i,id);var q:=vec(source.head.base[i]);vertices.append(p);colors.append(skin_color(q,id))
		# Subtle talk shape: lower lip and chin move down rather than a detached mouth object.
		var v:=p;var w:=gauss(q.x,q.y,0.,6.56,.43,.20)*smoothstep(.65,1.45,q.z)
		v.y-=.0055*w;v.z-=.0015*w;talk_pos.append(v)
		v=p
		# Blink brings the upper lid down near the eyeball, leaves nose and brow untouched.
		var d:=Vector2(absf(p.x)-ec.x,p.y-ec.y)
		if d.y>0. and d.y<.010 and absf(d.x)<.016 and p.z>ec.z:
			v.y-=minf(d.y+.002,.008)*exp(-pow(d.x/.012,4.))*smoothstep(.010,.004,d.y)
		blink_pos.append(v)
	var fs:Array=source.head.faces;var ar:=arrays(vertices,fs,colors)
	var bm:Array=[];bm.resize(Mesh.ARRAY_MAX);bm[Mesh.ARRAY_VERTEX]=talk_pos;bm[Mesh.ARRAY_NORMAL]=normal_array(talk_pos,fs)
	var bk:Array=[];bk.resize(Mesh.ARRAY_MAX);bk[Mesh.ARRAY_VERTEX]=blink_pos;bk[Mesh.ARRAY_NORMAL]=normal_array(blink_pos,fs)
	var mesh:=ArrayMesh.new();mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED;mesh.add_blend_shape("Speech");mesh.add_blend_shape("Blink")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar,[bm,bk])
	cache[key]=mesh;return mesh
static func hair(id:int)->ArrayMesh:
	ensure();id=posmod(id,9);var key:="hair%d"%id
	if cache.has(key):return cache[key]
	# Short hair made of tapered, individually shaded micro-strands on the scalp.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=RandomNumberGenerator.new();rng.seed=3849+id
	for f in source.head.faces:
		if f.size()<3:continue
		var q:=Vector3.ZERO;var p:=Vector3.ZERO
		for i in f:q+=vec(source.head.base[i]);p+=position(i,id)
		q/=f.size();p/=f.size()
		var line:=lerpf(6.91,7.67+IDENTITIES[id][1]*.08,smoothstep(-.1,1.2,q.z))+.045*sin(q.x*8.+id*.3)
		var coverage:=smoothstep(line-.015,line+.065,q.y)
		if coverage<.1:continue
		var n:Vector3=(position(f[1],id)-position(f[0],id)).cross(position(f[2],id)-position(f[0],id)).normalized()
		var t:=n.cross(Vector3.UP).normalized()
		if t.length()<.1:t=Vector3.RIGHT
		var v:=n.cross(t).normalized()
		for j in int(12*coverage):
			var root_pos:=p+t*rng.randf_range(-.0023,.0023)+v*rng.randf_range(-.0023,.0023)+n*.0007
			var tip:=root_pos+n*rng.randf_range(.0015,.0035)+v*rng.randf_range(.001,.003)+t*rng.randf_range(-.001,.001)
			var col:=Color(HAIR[id]).lightened(rng.randf_range(.0,.09))
			if id in [0,5,6] and rng.randf()<.2:col=Color("858078")
			st.set_color(col.srgb_to_linear());st.set_normal(n)
			st.add_vertex(root_pos-t*.00015);st.add_vertex(tip);st.add_vertex(root_pos+t*.00015)
	st.index();var mesh:=st.commit();cache[key]=mesh;return mesh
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
