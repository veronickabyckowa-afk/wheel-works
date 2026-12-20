extends "res://hall_preview.gd"
# Export a real M05 state, static hall, posed crew and actual HUD rectangles separately.
func run():
	root.size=Vector2i(1440,900)
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame
	g.set_physics_process(false);g.menu.close_menu()
	var args:=OS.get_cmdline_user_args()
	var c=g.career
	c.start("Алексей",0);c.operate("gate");c.operate("mentor");c.operate("locker")
	g.player.position=Vector3(-2,.015,-5.28)
	for a in [0,1,0]:c.respond(a)
	assert(c.state.mission==4)
	g.session.minutes=622.;g.player.position=Vector3(-1.3,0,-3.6)
	g.camera.look_at(Vector3(-3.1,1.52,-6.8))
	g.update_daylight();g.show_job();g.update_shift(.01);g.notice.text="";g.subtitles_label.hide()
	c.talking=0.
	for i in 12:c.tick(.016)
	var h=g.shift_hud;h.show()
	for i in 3:
		h.tick(.016);await process_frame
	var labels:=[]
	for l in [h.task,h.navigation,h.clock,h.warnings,h.toast,h.hint,h.speech]:
		if not l.visible:continue
		var b:Rect2=l.get_global_rect()
		labels.append([b.position.x,b.position.y,b.size.x,b.size.y,l.text,l.get_theme_font_size("font_size"),l==h.task or l==h.hint,l.horizontal_alignment])
	var f:=FileAccess.open(args[0]+".json",FileAccess.WRITE)
	f.store_string(JSON.stringify([labels,h.bearing,h.marker.position.x,h.marker.position.y,h.pin.visible,h.pin.position.x,h.pin.position.y]));f.close()
	if "layout" in args:quit();return
	map_dir=args[0].get_basename()+"-maps";DirAccess.make_dir_recursive_absolute(map_dir)
	is_cropped=true;crop=AABB(Vector3(-9.5,-.2,-23.),Vector3(14.,8.,22.))
	gather(g)
	f=FileAccess.open(map_dir.path_join("materials.json"),FileAccess.WRITE);f.store_string(JSON.stringify(finishes));f.close()
	var result:=Node3D.new();root.add_child(result)
	for key in batches:
		var obj:=MeshInstance3D.new();batches[key].index();obj.mesh=batches[key].commit();obj.material_override=materials[key];result.add_child(obj)
	var doc:=GLTFDocument.new();var state:=GLTFState.new()
	var err:=doc.append_from_scene(result,state)
	if err==OK:err=doc.write_to_filesystem(state,args[0])
	var posed:=Node3D.new();root.add_child(posed)
	var helper=preload("res://staff_preview.gd").new()
	for idx in [0,1]:
		var r=c.workers[idx].rig
		r.skeleton.force_update_all_bone_transforms()
		helper.collect(r,posed,r,r.get_parent().global_transform)
	helper.free()
	state=GLTFState.new()
	err=doc.append_from_scene(posed,state)
	if err==OK:err=doc.write_to_filesystem(state,args[0]+".crew.glb")
	quit(err)
