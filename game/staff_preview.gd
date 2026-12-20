extends "res://worker_preview_test.gd"
## Offline visual inspection of the same rigs, including CPU-baked clothing deformation.
func bake_clothing(src:MeshInstance3D,rig:Node3D)->ArrayMesh:
	var data:Array=src.mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=data[Mesh.ARRAY_VERTEX];var norms:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=data[Mesh.ARRAY_BONES];var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var transforms:Array[Transform3D]=[]
	for i in src.skin.get_bind_count():
		transforms.append(rig.skeleton.get_bone_global_pose(src.skin.get_bind_bone(i))*src.skin.get_bind_pose(i))
	for i in pos.size():
		var vertex:=Vector3.ZERO;var normal:=Vector3.ZERO
		for j in 4:
			var weight:=weights[i*4+j]
			if weight<=0.:continue
			var xf:Transform3D=transforms[indices[i*4+j]]
			vertex+=xf*pos[i]*weight;normal+=xf.basis*norms[i]*weight
		pos[i]=vertex;norms[i]=normal.normalized()
	data[Mesh.ARRAY_VERTEX]=pos;data[Mesh.ARRAY_NORMAL]=norms
	data[Mesh.ARRAY_BONES]=null;data[Mesh.ARRAY_WEIGHTS]=null
	var out:=ArrayMesh.new();out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	out.surface_set_material(0,src.get_active_material(0))
	return out
func collect(src:Node,dest:Node3D,rig:Node3D,parent_xf:Transform3D)->void:
	if src is Node3D and not src.visible:return
	var xf:=parent_xf
	if src is BoneAttachment3D:
		# Attachments update on the render frame; explicitly capture their current skeleton pose.
		xf=rig.skeleton.global_transform*rig.skeleton.get_bone_global_pose(rig.skeleton.find_bone(src.bone_name))
	elif src is Node3D:xf=parent_xf*src.transform
	if src is MeshInstance3D:
		var obj:=MeshInstance3D.new();dest.add_child(obj);obj.global_transform=xf
		obj.mesh=src.mesh
		if src.skin!=null:obj.mesh=bake_clothing(src,rig)
		elif src.mesh is ArrayMesh and src.mesh.get_blend_shape_count()==4:obj.mesh=capture_face(src)
		obj.material_override=src.material_override
	for child in src.get_children():collect(child,dest,rig,xf)
func run():
	var source:=Node3D.new();root.add_child(source)
	var posed:=Node3D.new();root.add_child(posed)
	for i in 4:
		var r:=Rig.new();source.add_child(r);var person:int=[1,3,4,0][i];r.setup(["lathe","casting","warehouse","mentor"][i],i%3,person)
		r.position=Vector3((i-1.5)*1.12,0,0);r.rotation.y=[-.28,.12,-.15,.22][i]
		var target:Vector3=r.to_global(Vector3(.19,1.19,.40))
		var normal:Vector3=-(r.global_transform.basis.z.normalized())
		var mode:String=["panel","inspect","idle","talk"][i]
		var speed:float=1.47 if i==2 else 0.
		for frame in 44:r.animate(1./60.,speed,mode,target,normal)
		r.skeleton.force_update_all_bone_transforms()
		collect(r,posed,r,source.global_transform)
		if i==0:
			var geo:=preload("res://practice_model.gd").new();posed.add_child(geo);geo.setup()
			var panel:=geo.node(posed,target-normal*.055+Vector3(.0,.10,0))
			panel.rotation.y=r.rotation.y+PI
			geo.box(panel,Vector3.ZERO,Vector3(.35,.30,.065),"blue")
			geo.cylinder(panel,Vector3(0,-.10,.04),.024,.018,"red",Vector3(PI/2,0,0))
			geo.box(panel,Vector3(0,.07,.036),Vector3(.27,.055,.006),"dark")
			geo.box(panel,Vector3(0,-.60,-.04),Vector3(.055,.90,.055),"steel")
			geo.box(panel,Vector3(0,-1.23,-.04),Vector3(.24,.07,.28),"dark")
	var doc:=GLTFDocument.new();var state:=GLTFState.new();var result:=doc.append_from_scene(posed,state)
	if result==OK:result=doc.write_to_filesystem(state,OS.get_cmdline_user_args()[0])
	print("Staff inspection export: ",result);quit(result)
