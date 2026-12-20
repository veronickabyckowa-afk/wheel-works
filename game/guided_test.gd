extends SceneTree
const Help=preload("res://workshop_help.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame
	g.set_physics_process(false);g.menu.close_menu()
	g.helmet=true;g.production.state.shield=true
	var h=g.shift_hud
	var k:=InputEventKey.new();k.physical_keycode=g.settings.bindings.work;k.pressed=true
	for i in 105:
		if g.step==9:break
		var a:=Help.action(g)
		assert(not a.is_empty())
		print(i," ",g.step," ",a[1]," ",a[2])
		if a[0]==null:
			g.saw.tick(6.);g.prep.tick(6.);g.metal.tick(6.);g.production.tick(8.);continue
		assert(a[0].targets.has(a[1]))
		var pos:Vector3=a[0].targets[a[1]].global_position
		g.player.position=pos+Vector3(0,-1.65,.3)
		await physics_frame
		h.tick(.016);assert(Help.nearby(g,a))
		g._unhandled_input(k)
		if a[0]==g.metal:
			assert(g.menu.visible and not g.menu.nav.visible)
			for j in 5:
				if not g.menu.visible:break
				var btn=g.menu.body.get_child(3)
				assert(btn is Button and not btn.disabled)
				btn.pressed.emit()
		g.production.tick(.016)
	assert(g.step==9 and g.production.state.shipments==1)
	g.career.state.active=true;g.career.state.mission=8;g.probation.stage=8
	for i in 48:
		g.campaign.stage=i
		assert(h.objective().contains(g.campaign.title()))
	for res in [Vector2i(1280,720),Vector2i(1440,900),Vector2i(2560,1080)]:
		root.size=res;await process_frame;await process_frame;h.tick(.016)
		assert(h.pin.position.distance_to(h.size*.5)<1.)
	print("PASS guided: contextual work key, five panel steps, nine operations, all 48 campaign titles and reticle.")
	quit()
