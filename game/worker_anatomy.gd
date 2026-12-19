extends RefCounted
## Original metric sculpt: ring profiles plus local facial landmark displacement.
## No external meshes, scanned likenesses or image-generated textures.
const SEGMENTS=72
const PROFILE=[
	[-.055,.019,.042,-.010],[-.045,.045,.059,-.006],[-.028,.060,.072,-.002],
	[-.006,.072,.077,-.004],[.018,.081,.081,-.006],[.046,.085,.084,-.006],
	[.075,.083,.086,-.007],[.105,.084,.085,-.010],[.130,.081,.080,-.011],
	[.150,.070,.068,-.012],[.165,.047,.049,-.011],[.171,.001,.001,-.010]]
static func gauss(x:float,y:float,cx:float,cy:float,sx:float,sy:float)->float:
	return exp(-pow((x-cx)/sx,2.)-pow((y-cy)/sy,2.))
static func profile(y:float)->Vector3:
	for i in PROFILE.size()-1:
		if y<=PROFILE[i+1][0]:
			var a:Array=PROFILE[i];var b:Array=PROFILE[i+1]
			var k:float=clampf((y-a[0])/(b[0]-a[0]),0.,1.)
			return Vector3(lerpf(a[1],b[1],k),lerpf(a[2],b[2],k),lerpf(a[3],b[3],k))
	return Vector3(.001,.001,-.01)
static func point(y:float,t:float,variant:int)->Vector3:
	var p:=profile(y)
	var x:float=sin(t)*p.x*(1.+[.045,-.065,.025][variant%3])
	var z:float=cos(t)*p.y+p.z
	var front:=smoothstep(.0,.68,cos(t))
	if front>0.:
		var ax:=absf(x)
		var landmarks:=.013*gauss(ax,y,.050,.039,.025,.031) # cheekbone
		landmarks+=.006*gauss(ax,y,.034,.094,.023,.014) # brow ridge
		landmarks-=.013*gauss(ax,y,.035,.074,.026,.016) # socket
		landmarks+=.018*gauss(x,y,0.,.061,.014,.032) # bridge
		landmarks+=.026*gauss(x,y,0.,.039,.016,.018) # nasal tip
		landmarks+=.012*gauss(ax,y,.016,.034,.012,.009) # alae
		landmarks+=.011*gauss(x,y,0.,.006,.033,.016) # muzzle
		landmarks+=.008*gauss(x,y,0.,-.030,.033,.018) # chin
		z+=landmarks*front
	return Vector3(x,y,z)
static func head(variant:int,skin:Color)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(0)
	var rings:=80
	for i in rings:
		for j in SEGMENTS:
			for ij in [[i,j],[i+1,j+1],[i+1,j],[i,j],[i,j+1],[i+1,j+1]]:
				var y:=lerpf(-.055,.171,float(ij[0])/rings)
				var t:=TAU*float(ij[1]%SEGMENTS)/SEGMENTS
				var p:=point(y,t,variant)
				var blush:=gauss(absf(p.x),y,.055,.036,.028,.030)*maxf(0.,cos(t))*.11
				var shade:=gauss(absf(p.x),y,.035,.073,.018,.012)*maxf(0.,cos(t))*.06
				st.set_color(skin.lerp(Color("b96f58"),blush).darkened(shade).srgb_to_linear())
				st.set_uv(Vector2(float(ij[1])/SEGMENTS,float(ij[0])/rings))
				st.add_vertex(p)
	st.generate_normals();st.index();return st.commit()
static func hair(variant:int)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(0)
	var rings:=20
	for i in rings:
		for j in SEGMENTS:
			for ij in [[i,j],[i+1,j+1],[i+1,j],[i,j],[i,j+1],[i+1,j+1]]:
				var t:=TAU*float(ij[1]%SEGMENTS)/SEGMENTS
				var hairline:float=lerpf(.016,.120,smoothstep(-.40,.85,cos(t)))+sin(t*3.)*.004
				var y:=lerpf(hairline,.172,float(ij[0])/rings)
				var p:=point(minf(y,.170),t,variant)
				var wave:=.0024*sin(t*19.+y*36.)+.0012*cos(t*31.)
				var swell:=maxf(.001,.007+wave)*sin(PI*.10+PI*.76*float(ij[0])/rings)
				p+=Vector3(sin(t)*swell,.004+swell*.45,cos(t)*swell)
				if ij[0]==rings:p=Vector3(0,.179,-.01)
				st.add_vertex(p)
	st.generate_normals();st.index();return st.commit()
static func loft(rows:Array,segments:int=40)->ArrayMesh:
	# row: y, half width, half depth, depth center
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(0)
	for i in rows.size()-1:
		for j in segments:
			for ij in [[i,j],[i+1,j+1],[i+1,j],[i,j],[i,j+1],[i+1,j+1]]:
				var r:Array=rows[ij[0]];var t:=TAU*float(ij[1]%segments)/segments
				st.add_vertex(Vector3(sin(t)*r[1],r[0],cos(t)*r[2]+r[3]))
	st.generate_normals();st.index();return st.commit()
