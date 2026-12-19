extends RefCounted
## Deterministic tileable surface maps; original microgeometry, not AI image assets.
static var textures:Dictionary={}
static func maps(kind:String)->Array:
	if textures.has(kind):return textures[kind]
	var n:=FastNoiseLite.new();n.seed=318+kind.hash()%10000;n.frequency=.055
	var image:=Image.create(128,128,false,Image.FORMAT_RGBA8)
	var bump:=Image.create(128,128,false,Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var a:float=TAU*x/128.;var b:float=TAU*y/128.
			var f:float=n.get_noise_3d(cos(a)*15.+cos(b)*11.,sin(a)*15.,sin(b)*11.)
			var fine:float=n.get_noise_2d(x*13.,y*13.)
			var v:=.92+f*.12+fine*.045
			match kind:
				"wood":v=.84+.12*sin(a*22.+sin(b*3.)*1.6+f*3.)+f*.06
				"steel":v=.89+.08*sin(b*45.+f*2.)+.025*fine
				"cloth":v=.88+.06*sin(a*58.)*sin(b*58.)+.04*f
				"rubber":v=.94+.025*fine+.035*f
				"concrete":v=.89+.10*f+.07*fine
				"paint":v=.94+.045*f+.02*fine
			v=clampf(v,.52,1.);image.set_pixel(x,y,Color(v,v,v,1.))
			var dx:float=n.get_noise_2d(x*7.+1.,y*7.)-n.get_noise_2d(x*7.-1.,y*7.)
			var dy:float=n.get_noise_2d(x*7.,y*7.+1.)-n.get_noise_2d(x*7.,y*7.-1.)
			var amount:float=.13 if kind in ["concrete","cloth","rubber"] else .045
			bump.set_pixel(x,y,Color(.5+dx*amount,.5+dy*amount,1.,1.))
	image.generate_mipmaps();bump.generate_mipmaps()
	var result:Array=[ImageTexture.create_from_image(image),ImageTexture.create_from_image(bump)]
	textures[kind]=result;return result
static func apply_to(m:StandardMaterial3D,kind:String,scale_v:float=1.,world:bool=true)->void:
	var t:=maps(kind);m.albedo_texture=t[0];m.normal_enabled=true;m.normal_texture=t[1];m.normal_scale=.30 if kind=="steel" else .48
	m.uv1_triplanar=true;m.uv1_world_triplanar=world;m.uv1_scale=Vector3.ONE*scale_v
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
