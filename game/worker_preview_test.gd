extends SceneTree
# Original in-game geometry exported as a rest-pose mesh set for offline inspection.
const Rig=preload("res://worker_rig.gd")
func _initialize():call_deferred("run")
func extract(src:Node,dest:Node3D)->void:
	if src is Node3D and not src.visible:return
	if src is MeshInstance3D:
		var obj:=MeshInstance3D.new();obj.mesh=src.mesh;obj.material_override=src.material_override;dest.add_child(obj);obj.global_transform=src.global_transform
	for child in src.get_children():extract(child,dest)
func run():
	var source:=Node3D.new();root.add_child(source)
	for i in 4:
		var r:=Rig.new();source.add_child(r);r.setup(["lathe","casting","weld","director"][i],i%3,[1,3,5,6][i]);r.position.x=(i-1.5)*.84
		if "faces" in OS.get_cmdline_user_args():r.equipment(false,false,false,false);r.position.x=(i-1.5)*.37
		if "portraits" in OS.get_cmdline_user_args():
			r.position.y=1.57-1.55*r.scale.y
			r.rotation.y=[.54,.18,-.21,-.57][i]
		r.skeleton.force_update_all_bone_transforms()
	await process_frame
	var posed:=Node3D.new();root.add_child(posed);extract(source,posed)
	var doc:=GLTFDocument.new();var state:=GLTFState.new()
	var result:=doc.append_from_scene(posed,state)
	if result==OK:result=doc.write_to_filesystem(state,OS.get_cmdline_user_args()[0])
	print("Worker mesh export ",result);quit(result)
