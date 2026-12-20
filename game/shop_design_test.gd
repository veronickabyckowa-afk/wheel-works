extends SceneTree
func _initialize():call_deferred("run")
func run():
	var game=load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var design=game.art.design
	assert(design.boards==8)
	assert(design.find_children("*","CollisionObject3D",true,false).is_empty())
	var meshes=design.find_children("*","MeshInstance3D",true,false)
	assert(meshes.size()<=12 and meshes.size()>=8)
	for part in meshes:assert(part.mesh.get_aabb().size.is_finite())
	var prev:=-1.
	for hour in [0.,6.,7.,12.]:
		game.session.minutes=hour*60.
		game.update_daylight()
		var energy:float=design.windows.emission_energy_multiplier
		assert(energy>prev)
		prev=energy
		print("Hour ",hour," / sky ",energy)
	for quality in 3:
		game.settings.quality=quality
		game.apply_display_settings()
		assert(game.daylight_sun.shadow_enabled==(quality>0))
		for lamp in game.art.task_lights:assert(lamp.shadow_enabled==(quality==2))
		for probe in game.art.probes:assert(probe.visible==(quality==2))
	for power in [false,true]:
		game.facility.state.power=power
		game.art.tick(.016)
		assert(design.powered==power)
		assert((design.finishes.strip.emission_energy_multiplier>0.)==power)
		for lamp in game.ceiling_lamps:assert(lamp.visible==power)
		for lamp in game.art.task_lights:assert((lamp.light_energy>0.)==power)
	game.menu.open_menu("home")
	await process_frame
	assert(game.menu.title_label.text=="WHEEL WORKS")
	game.menu.close_menu()
	print("PASS workshop: ",meshes.size()," batches, 8 boards, lighting, quality, menu")
	quit()
