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
	for i in 9:
		var r:=Rig.new();root.add_child(r);r.setup(["mentor","lathe","assembly","casting","warehouse","weld","director","driver","trainee"][i],i%3,i)
		if not check(r.face.mesh.surface_get_array_len(0)>4000 and r.face.mesh.get_blend_shape_count()==2,"anatomical topology"):return
		if not check(not seen.has(r.face.mesh) and Real.head(i)==r.face.mesh,"distinct cached profiles"):return
		seen[r.face.mesh]=true
		r.equipment(false,false,false,false)
		if not check(not r.helmet.visible and r.bare_hands[0].visible and not r.glove_nodes[0].visible,"PPE"):return
		r.animate(.2,0.,"talk")
		if not check(r.face.get_blend_shape_value(0)>0. and r.face.layers==2,"facial animation and reflection isolation"):return
		r.free()
	for side in [-1,1]:
		if not check(Real.hand(side,false).surface_get_array_len(0)>1500,"hand anatomy"):return
	for kind in ["skin","cloth","steel","paint","wood","rubber","concrete"]:
		var m:=Materials.maps(kind)
		if not check(m.size()==3 and m[0].get_width()==256 and m[1].get_image().has_mipmaps(),"PBR maps "+kind):return
	print("PASS realism: nine identities, anatomical head and hands, facial poses, PPE, cached PBR maps")
	quit()
