extends RefCounted
## Original tileable PBR maps. Height derivatives use wrapped neighbours.
static var textures:Dictionary={}
const SIZE:=256
static func maps(kind:String)->Array:
	if textures.has(kind):return textures[kind]
	var n:=FastNoiseLite.new();n.seed=318+kind.hash()%10000;n.frequency=.055
	var image:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var bump:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var rough:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var heights:=PackedFloat32Array();heights.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var a:float=TAU*x/float(SIZE);var b:float=TAU*y/float(SIZE)
			var f:float=n.get_noise_3d(cos(a)*15.+cos(b)*11.,sin(a)*15.,sin(b)*11.)
			var fine:float=n.get_noise_2d(x*13.,y*13.)
			var v:=.92+f*.08+fine*.025;var h:=f*.3+fine*.15;var r:=.82
			match kind:
				"skin":
					v=.98+.012*fine;h=.018*fine;r=.65+.06*f
				"wood":
					var grain:=sin(a*25.+sin(b*3.)*1.6+f*3.)
					v=.86+.11*grain+f*.05;h=.32*grain+.2*f;r=.79+.08*f
				"steel":
					var grain:=sin(b*71.+f*2.);var scratches:=pow(maxf(0.,sin(b*107.+sin(a*4.)*.23)),12.)
					v=.91+.045*grain-.09*scratches+.02*fine;h=.12*grain-.19*scratches+.06*fine;r=.34+.14*scratches+.07*f
				"cloth":
					var weave:=sin(a*95.)*sin(b*95.)
					v=.91+.065*weave+.035*f;h=.18*weave+.12*f;r=.87+.06*weave
				"rubber":
					v=.88+.05*fine+.06*f;h=.15*fine+.18*f;r=.81+.12*fine
				"concrete":
					var pits:=pow(maxf(0.,fine),3.)
					var aggregate:=smoothstep(.41,.72,absf(fine))
					v=.91+.115*f-.15*pits-.064*aggregate
					h=.22*f-.18*pits+.052*aggregate
					r=.74+.13*f+.09*aggregate
				"paint":
					var speck:=pow(maxf(0.,fine),5.)
					var flecks:=smoothstep(.55,.69,fine)*smoothstep(.14,.41,f)
					v=.95+.05*f-.11*speck-.18*flecks
					h=.09*f-.15*speck-.12*flecks
					r=.48+.12*f+.13*speck+.21*flecks
			heights[y*SIZE+x]=h;v=clampf(v,.47,1.);r=clampf(r,.12,.98)
			image.set_pixel(x,y,Color(v,v,v,1.));rough.set_pixel(x,y,Color(r,r,r,1.))
	for y in SIZE:
		for x in SIZE:
			var dx:float=heights[y*SIZE+(x+1)%SIZE]-heights[y*SIZE+posmod(x-1,SIZE)]
			var dy:float=heights[((y+1)%SIZE)*SIZE+x]-heights[posmod(y-1,SIZE)*SIZE+x]
			var strength:=.7 if kind in ["concrete","cloth","rubber"] else .34
			var normal:=Vector3(-dx*strength,-dy*strength,1.).normalized()*.5+Vector3.ONE*.5
			bump.set_pixel(x,y,Color(normal.x,normal.y,normal.z,1.))
	image.generate_mipmaps();bump.generate_mipmaps();rough.generate_mipmaps()
	var result:Array=[ImageTexture.create_from_image(image),ImageTexture.create_from_image(bump),ImageTexture.create_from_image(rough)]
	textures[kind]=result;return result
static func apply_to(m:StandardMaterial3D,kind:String,scale_v:float=1.,world:bool=true)->void:
	var t:=maps(kind);m.albedo_texture=t[0];m.normal_enabled=true;m.normal_texture=t[1];m.normal_scale=.30 if kind=="steel" else .48
	m.roughness_texture=t[2];m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	# Texture encodes absolute roughness. Keep the assigned material's roughness as a multiplier.
	m.roughness=clampf(m.roughness/.70,0.,1.)
	m.uv1_triplanar=true;m.uv1_world_triplanar=world;m.uv1_scale=Vector3.ONE*scale_v
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
