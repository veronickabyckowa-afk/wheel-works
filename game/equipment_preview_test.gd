extends SceneTree
## Export only actual game meshes for offline art inspection.
func _initialize():call_deferred("run")
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame
	s.set_physics_process(false)
	var a:=OS.get_cmdline_user_args()
	var node: Node3D
	if a[0]=="lathe":
		node=s.lathe_detail.groups[0]
		node.position=Vector3.ZERO
	else:
		node=s.handling
		node.position=Vector3(-19.,0,25.5)
	var doc:=GLTFDocument.new();var state:=GLTFState.new()
	var err:=doc.append_from_scene(node,state)
	if err==OK:err=doc.write_to_filesystem(state,a[1])
	print("Geometry export ",err);quit(err)
