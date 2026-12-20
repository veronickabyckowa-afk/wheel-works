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
			var fine:float=n.get_noise_3d(cos(a)*420.+cos(b)*307.,sin(a)*420.,sin(b)*307.)
			var coarse:float=n.get_noise_3d(cos(a)*48.+cos(b)*39.,sin(a)*48.,sin(b)*39.)
			var v:=.92+f*.08+fine*.025;var h:=f*.3+fine*.15;var r:=.82
			match kind:
				"leather":
					var pore:=smoothstep(.21,.6,fine)
					v=.93+.06*coarse-.105*pore;h=.12*coarse-.25*pore;r=.73+.15*pore+.06*f
				"paper":
					v=.96+.025*coarse+.012*fine;h=.018*coarse+.025*fine;r=.91+.03*coarse
				"ceramic":
					var speck:=smoothstep(.26,.65,fine)
					v=.97+.028*coarse-.105*speck;h=.04*coarse-.09*speck;r=.54+.17*speck+.05*fine
				"skin":
					v=.98+.012*fine;h=.018*fine;r=.65+.06*f
				"wood":
					var grain:=sin(a*17.+sin(b*2.)*1.55+f*5.+coarse*.75)
					var latewood:=pow(maxf(0.,grain),7.)
					v=.91-.14*latewood+.039*grain+f*.065;h=.20*grain+.10*coarse;r=.76+.12*latewood+.06*f
				"steel":
					var grain:=sin(b*74.+sin(a*2.)*.19+coarse*.16);var scratches:=pow(maxf(0.,sin(b*103.+sin(a*4.)*.23)),18.)*smoothstep(-.17,.20,coarse)
					scratches+=.21*pow(maxf(0.,sin(a*29.+b*48.+f*.4)),22.)*smoothstep(.0,.32,coarse)
					var polish:=smoothstep(-.4,.4,f)*.09
					v=.96+.019*grain-.105*scratches+.012*fine;h=.038*grain-.11*scratches+.024*fine;r=.44-polish+.23*scratches+.07*coarse
				"cast":
					var pores:=smoothstep(.24,.57,fine)
					v=.91+.08*coarse-.16*pores;h=.14*coarse-.25*pores+.10*fine;r=.67+.17*pores+.10*coarse
				"polymer":
					v=.97+.025*coarse+.012*fine;h=.025*fine;r=.52+.08*coarse
				"cardboard":
					var fibre:=sin(a*83.+coarse*4.)*fine
					v=.92+.07*coarse+.04*fibre;h=.15*fibre+.08*coarse;r=.88+.07*fine
				"cloth":
					var warp:=sin(a*78.+.23*cos(b*39.));var weft:=sin(b*82.+.18*cos(a*41.))
					var weave:=.6*warp*weft+.4*sin(a*66.+b*66.)
					v=.94+.039*weave+.035*f;h=.16*weave+.12*f;r=.87+.06*weave
				"rubber":
					var pores:=smoothstep(.24,.56,fine)
					v=.94+.025*coarse-.095*pores;h=.11*fine-.17*pores;r=.81+.12*pores
				"concrete":
					var pits:=pow(maxf(0.,fine),3.)
					var aggregate:=smoothstep(.41,.72,absf(fine))
					var stain:=smoothstep(.16,.46,-f)*smoothstep(-.2,.26,coarse)
					v=.91+.115*f-.15*pits-.064*aggregate-.13*stain
					h=.22*f-.18*pits+.052*aggregate
					r=.74+.13*f+.09*aggregate-.18*stain
				"paint":
					var speck:=pow(maxf(0.,fine),5.)
					var flecks:=smoothstep(.24,.43,coarse)*smoothstep(.08,.27,f)*smoothstep(-.2,.34,fine)
					v=.965+.035*f-.09*speck-.23*flecks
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
	m.roughness=clampf(m.roughness/.82,.45,1.)
	m.set_meta("ww_finish",kind);m.set_meta("ww_scale",scale_v)
	m.uv1_triplanar=true;m.uv1_world_triplanar=world;m.uv1_scale=Vector3.ONE*scale_v
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
