extends SceneTree
## Export the same geometry used in the scene for an offline Blender inspection render.
func _initialize():call_deferred("run")
func run():
	var s=load("res://Main.tscn").instantiate()
	root.add_child(s)
	await physics_frame
	s.set_physics_process(false)
	var b=s.practice
	b.state.drawer_open=true
	b.state.cabinet_open=true
	b.state.locations.hub="fixture"
	b.state.locations.tool_a="holder"
	b.state.clamped=true
	b.sync(true)
	b.position=Vector3.ZERO
	b.rotation=Vector3.ZERO
	var d:=GLTFDocument.new()
	var state:=GLTFState.new()
	var err:=d.append_from_scene(b,state)
	var args:=OS.get_cmdline_user_args()
	var output:=args[0] if not args.is_empty() else "user://practice-preview.glb"
	if err==OK:err=d.write_to_filesystem(state,output)
	print("Preview GLTF status ",err)
	quit(err)
