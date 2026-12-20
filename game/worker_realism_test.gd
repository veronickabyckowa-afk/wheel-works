extends SceneTree
const Rig=preload("res://worker_rig.gd")
const Real=preload("res://worker_realism.gd")
const Materials=preload("res://art_material.gd")
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("FAIL realism: "+msg);quit(1)
	return ok
func run():
	var seen:Dictionary={}
	var signatures:={}
	var hair_signatures:={}
	var normal_signatures:={}
	for i in 12:
		var r:=Rig.new();root.add_child(r);r.setup(["mentor","lathe","assembly","casting","warehouse","weld","director","driver","driver","trainee","trainee","trainee"][i],i%3,i if i<9 else -1)
		if not check(r.identity==i,"NPC and player mapping"):return
		var signature:=hash(r.face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
		if not check(not signatures.has(signature),"face geometry reused"):return
		signatures[signature]=true
		if not check(r.face.mesh.surface_get_array_len(0)>4000 and r.face.mesh.get_blend_shape_count()==4,"anatomical topology"):return
		if not check(not seen.has(r.face.mesh) and Real.head(i)==r.face.mesh,"distinct cached profiles"):return
		seen[r.face.mesh]=true
		var groom:=Real.hair(i)
		if not check(groom==Real.hair(i) and groom.surface_get_array_len(0)>500,"cached hair"):return
		if not check(groom.get_aabb().size.length()<.5,"hair bounds"):return
		var hs:=hash(groom.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
		if not check(not hair_signatures.has(hs),"unique hair geometry"):return
		hair_signatures[hs]=true
		var normal=Real.skin_normal(i)
		var ns:=hash(normal.get_image().get_data())
		if not check(not normal_signatures.has(ns) and r.geo.colors.skin_tint.normal_texture==normal,"unique facial normal"):return
		normal_signatures[ns]=true
		if not check(r.geo.colors.hat.albedo_color.to_html(false) in ["244970","793448","e8e5db"],"helmet palette"):return
		if i==5:
			var brim:MeshInstance3D=r.helmet.get_child(1)
			var mask:MeshInstance3D=r.welding_mask.get_child(0)
			var points:PackedVector3Array=mask.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			# Test the mask at each brim height by crossing the front centreline.
			var clearance:=INF
			var brim_points:PackedVector3Array=brim.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for tip in brim_points:
				if absf(tip.x)>.0001 or tip.z<.1:continue
				var low:=Vector3(0,-INF,0)
				var high:=Vector3(0,INF,0)
				for point in points:
					if absf(point.x)>.0001 or point.z<.12:continue
					if point.y<=tip.y and point.y>low.y:low=point
					if point.y>tip.y and point.y<high.y:high=point
				if not check(low.is_finite() and high.is_finite(),"mask spans brim"):return
				var depth:=lerpf(low.z,high.z,inverse_lerp(low.y,high.y,tip.y))
				clearance=minf(clearance,depth+r.welding_mask.position.z-tip.z)
			if not check(is_finite(clearance) and clearance>.008,"mask centre clears brim"):return
		r.face_time=fposmod(.074-i*1.713,3.35+.19*(i%5))
		r.animate(0.,3.,"idle")
		if not check(r.face.get_blend_shape_value(1)>.98,"blink closure"):return
		r.animate(.24,0.,"assembly")
		if not check(r.face.get_blend_shape_value(1)<.01 and r.eyes[0].rotation.x>.1,"gaze at work"):return
		if not check(r.face.get_blend_shape_value(3)>.5,"focused expression"):return
		if not check(Real.complexion(i)==r.geo.colors.skin_tint.albedo_texture and Real.complexion(i).get_image().has_mipmaps(),"face texture"):return
		if not check(groom.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV].size()==groom.surface_get_array_len(0),"hair UVs"):return
		for flags in 16:
			var helmet:=bool(flags&1)
			var glasses:=bool(flags&2)
			var shield:=bool(flags&4)
			var gloves:=bool(flags&8)
			r.equipment(helmet,glasses,shield,gloves)
			if not check(r.optical.visible==(not glasses and not shield) and r.fringe.visible!=helmet,"personal details and PPE"):return
			if not check(r.helmet.visible==helmet and r.glasses.visible==glasses and r.shield.visible==shield and r.glove_nodes[0].visible==gloves,"equipment switches"):return
			if not check(r.welding_mask.visible==(i==5 and helmet),"welding mask"):return
		r.equipment(false,false,false,false)
		if not check(not r.helmet.visible and r.bare_hands[0].visible and not r.glove_nodes[0].visible,"PPE"):return
		r.animate(.2,0.,"talk")
		if not check(r.face.get_blend_shape_value(0)>0. and r.face.layers==2,"facial animation and reflection isolation"):return
		if not check(r.face.get_blend_shape_value(2)>.1,"smile during conversation"):return
		for frame in 360:
			r.animate(1./60.,0.,"talk" if frame<180 else "work")
			var total:=0.
			for k in 4:
				var weight:=r.face.get_blend_shape_value(k)
				if not check(is_finite(weight) and weight>=0.,"valid facial weight"):return
				total+=weight
			if not check(total<=1.00001,"normalized expression weights"):return
		r.free()
	for side in [-1,1]:
		if not check(Real.hand(side,false).surface_get_array_len(0)>1500,"hand anatomy"):return
	for kind in ["skin","cloth","steel","paint","wood","rubber","concrete"]:
		var m:=Materials.maps(kind)
		if not check(m.size()==3 and m[0].get_width()==256 and m[1].get_image().has_mipmaps(),"PBR maps "+kind):return
	print("PASS realism: 9 NPCs and 3 player profiles, anatomical head and hands, facial poses, PPE, cached PBR maps")
	quit()
