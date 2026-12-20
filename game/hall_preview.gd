extends SceneTree
# Static review mesh, merged by material. No physics, HUD, actors or save files.
var batches:={}
var materials:={}
var finishes:={}
var map_dir:=""
var crop:=AABB()
var is_cropped:=false
func _initialize():call_deferred("run")
func batch(mesh:Mesh,index:int,xf:Transform3D,mat:Material):
	if not mat is StandardMaterial3D or mesh.surface_get_arrays(index)[Mesh.ARRAY_VERTEX]==null:return
	var color:Color=mat.albedo_color
	var key:=color.to_html()+"_"+str(snappedf(mat.metallic,.1))+"_"+str(mat.emission_enabled)
	var kind:String=mat.get_meta("ww_finish","")
	if not kind.is_empty():
		key+="_"+kind+"_"+str(mat.get_meta("ww_scale",1.))+"_"+str(snappedf(mat.roughness,.05))
		if not finishes.has(key):
			finishes[key]={"kind":kind,"scale":mat.get_meta("ww_scale",1.),"roughness":mat.roughness,"strength":mat.normal_scale}
			for pair in [["albedo",mat.albedo_texture],["rough",mat.roughness_texture]]:
				var path:=map_dir.path_join(kind+"-"+pair[0]+".png")
				if not FileAccess.file_exists(path):pair[1].get_image().save_png(path)
	if not batches.has(key):
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[key]=tool
		var m:=StandardMaterial3D.new()
		m.albedo_color=color
		m.metallic=mat.metallic
		m.roughness=mat.roughness
		m.emission_enabled=mat.emission_enabled
		m.emission=mat.emission
		m.emission_energy_multiplier=mat.emission_energy_multiplier
		m.transparency=mat.transparency
		m.resource_name=key
		materials[key]=m
	var data:=mesh.surface_get_arrays(index)
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX] if data[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	var tool:SurfaceTool=batches[key]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL] if data[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
	var normal_matrix:=xf.basis.inverse().transposed()
	for j in (vertices.size() if ids.is_empty() else ids.size()):
		var i:=j if ids.is_empty() else ids[j]
		tool.set_normal((normal_matrix*normals[i]).normalized() if not normals.is_empty() else Vector3.UP)
		tool.add_vertex(xf*vertices[i])
func gather(n:Node):
	if n is CanvasLayer or n is Control or n is CharacterBody3D or n is SubViewport:return
	if n is Node3D and not n.visible:return
	if n is MeshInstance3D and n.mesh and n.layers!=2:
		if is_cropped and not crop.intersects(n.global_transform*n.get_aabb()):return
		for i in n.mesh.get_surface_count():
			batch(n.mesh,i,n.global_transform,n.get_active_material(i))
	elif n is Label3D and n.text!="" and n.billboard==0:
		if is_cropped and not crop.has_point(n.global_position):return
		var t:=TextMesh.new()
		t.font_size=n.font_size;t.pixel_size=n.pixel_size;t.depth=.001;t.text=n.text
		var m:=StandardMaterial3D.new();m.albedo_color=n.modulate
		if t.get_surface_count()>0:batch(t,0,n.global_transform,m)
	for c in n.get_children():gather(c)
func run():
	var game=load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var args:=OS.get_cmdline_user_args()
	map_dir=args[0].get_basename()+"-maps";DirAccess.make_dir_recursive_absolute(map_dir)
	if args.size()>2:
		is_cropped=true
		crop=AABB(Vector3(-9.,-.2,-24.),Vector3(10.,7.5,20.)) if args[2]=="machining" else AABB(Vector3(1.,-.2,-8.),Vector3(8.5,7.5,8.5))
	if args.size()>1 and args[1]=="active":
		for id in ["lathe","mill","drill","grind","weld"]:
			var m:Dictionary=game.metal.state.machines[id];m.loaded=true;m.running=true;m.time=1.1
		game.metal.sync();game.art.motion.sync(.18)
		game.forms.state.mounted=game.catalog.product().diameter;game.forms.sync(true)
		game.production.state.cast_action("prepare","standard",true);game.production.state.cast_action("dose","standard",true);game.production.state.tick(.18);game.production.sync()
	gather(game)
	var f:=FileAccess.open(map_dir.path_join("materials.json"),FileAccess.WRITE);f.store_string(JSON.stringify(finishes));f.close()
	var result:=Node3D.new();root.add_child(result)
	for key in batches:
		var obj:=MeshInstance3D.new()
		batches[key].index()
		obj.mesh=batches[key].commit()
		obj.material_override=materials[key]
		result.add_child(obj)
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	var err:=doc.append_from_scene(result,state)
	if err==OK:err=doc.write_to_filesystem(state,OS.get_cmdline_user_args()[0])
	print("Review surfaces ",batches.size()," status ",err)
	quit(err)
