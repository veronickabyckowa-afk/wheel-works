extends SceneTree
# Original in-game geometry exported as a rest-pose mesh set for offline inspection.
const Rig=preload("res://worker_rig.gd")
func _initialize():call_deferred("run")
# Bake only the facial morphs into a temporary export mesh, leaving the actor intact.
func capture_face(src:MeshInstance3D)->ArrayMesh:
	var data:=src.mesh.surface_get_arrays(0)
	var poses:=src.mesh.surface_get_blend_shape_arrays(0)
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
		var base:PackedVector3Array=data[channel]
		var out:=base.duplicate()
		for shape in poses.size():
			var weight:=src.get_blend_shape_value(shape)
			if weight<=0.:continue
			var target:PackedVector3Array=poses[shape][channel]
			for index in base.size():out[index]+=(target[index]-base[index])*weight
		if channel==Mesh.ARRAY_NORMAL:
			for index in out.size():out[index]=out[index].normalized()
		data[channel]=out
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func extract(src:Node,dest:Node3D)->void:
	if src is Node3D and not src.visible:return
	if src is MeshInstance3D:
		var obj:=MeshInstance3D.new();obj.mesh=src.mesh;obj.material_override=src.material_override;dest.add_child(obj);obj.global_transform=src.global_transform
		if "acting" in OS.get_cmdline_user_args() and src.mesh is ArrayMesh and src.mesh.get_blend_shape_count()==4:
			obj.mesh=capture_face(src)
	for child in src.get_children():extract(child,dest)
func run():
	var source:=Node3D.new();root.add_child(source)
	for i in 4:
		var r:=Rig.new();source.add_child(r);r.setup(["lathe","casting","weld","director"][i],i%3,[1,3,5,6][i]);r.position.x=(i-1.5)*.84
		if "faces" in OS.get_cmdline_user_args():r.equipment(false,false,false,false);r.position.x=(i-1.5)*.37
		if "portraits" in OS.get_cmdline_user_args():
			r.position.y=1.57-1.55*r.scale.y
			r.rotation.y=[.54,.18,-.21,-.57][i]
		if "acting" in OS.get_cmdline_user_args():
			var mode:String=["talk","talk","work","work"][i]
			for frame in 36:r.animate(1./60.,0.,mode)
		r.skeleton.force_update_all_bone_transforms()
	await process_frame
	var posed:=Node3D.new();root.add_child(posed);extract(source,posed)
	var doc:=GLTFDocument.new();var state:=GLTFState.new()
	var result:=doc.append_from_scene(posed,state)
	if result==OK:result=doc.write_to_filesystem(state,OS.get_cmdline_user_args()[0])
	print("Worker mesh export ",result);quit(result)
