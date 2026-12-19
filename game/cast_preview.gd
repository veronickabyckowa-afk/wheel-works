extends "res://worker_preview_test.gd"
const JOBS=["mentor","lathe","assembly","casting","warehouse","weld","director","driver","driver","trainee","trainee","trainee"]
func run():
	var source:=Node3D.new()
	root.add_child(source)
	for i in 12:
		var r:=Rig.new()
		source.add_child(r)
		r.setup(JOBS[i],[0,2,1,1,2,0,0,2,1,0,1,2][i],i if i<9 else -1)
		r.position=Vector3((i-5.5)*.8,1.57-1.55*r.scale.y,0.)
		r.rotation.y=[.38,.19,-.25,-.36,.41,.13,-.23,-.38,.34,.18,-.21,-.37][i]
		if not "ppe" in OS.get_cmdline_user_args():r.equipment(false,false,false,false)
		if "acting" in OS.get_cmdline_user_args():
			for frame in 30:r.animate(1./60.,0.,"talk" if i in [0,2,3,7,9,10] else "idle")
		r.skeleton.force_update_all_bone_transforms()
	await process_frame
	var posed:=Node3D.new()
	root.add_child(posed)
	extract(source,posed)
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	var result:=doc.append_from_scene(posed,state)
	if result==OK:result=doc.write_to_filesystem(state,OS.get_cmdline_user_args()[0])
	quit(result)
