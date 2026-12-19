extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var s=load("res://Main.tscn").instantiate()
	root.add_child(s)
	await physics_frame
	await physics_frame
	s.set_physics_process(false)
	var p: CharacterBody3D=s.player
	p.position=Vector3(-.25,.04,-21.45)
	p.velocity=Vector3.ZERO
	for i in range(220):
		await physics_frame
		p.velocity.z=-2.5
		p.velocity.x=0
		p.velocity.y-=9.8/60.
		if p.is_on_floor(): p.velocity.y=0
		p.move_and_slide()
	print("STAIR RESULT: ",p.position)
	p.position=Vector3(8.35,.04,-15.0)
	p.velocity=Vector3.ZERO
	for i in range(170):
		await physics_frame
		p.velocity.x=2.5
		p.velocity.z=0
		p.velocity.y-=9.8/60.
		if p.is_on_floor(): p.velocity.y=0
		p.move_and_slide()
	print("WAREHOUSE RESULT: ",p.position)
	p.position=Vector3(1.42,.04,-1)
	p.velocity=Vector3.ZERO
	for i in range(624):
		await physics_frame
		p.velocity.x=0
		p.velocity.z=-2.5
		p.velocity.y-=9.8/60.
		if p.is_on_floor(): p.velocity.y=0
		p.move_and_slide()
	print("AISLE RESULT: ",p.position)
	p.position=Vector3(1.42,.04,-15)
	p.velocity=Vector3.ZERO
	for i in range(471):
		await physics_frame
		p.velocity.x=2.5
		p.velocity.z=0
		p.velocity.y-=9.8/60.
		if p.is_on_floor(): p.velocity.y=0
		p.move_and_slide()
	print("TRANSFER RESULT: ",p.position)
	quit()
