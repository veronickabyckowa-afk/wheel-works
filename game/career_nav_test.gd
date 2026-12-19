extends SceneTree
func _initialize():call_deferred("run")
func floor_at(p:Vector2)->bool:
	if p.y>=0:return absf(p.x)<8.7 and p.y<10.3
	if p.x<9:return p.x> -8.7 and p.y> -35.6
	if p.x<14:return p.y< -11.2 and p.y> -18.8
	return p.x<25.7 and p.y> -27.7
func clear(s:Node,p:Vector2)->bool:
	var shape:=BoxShape3D.new();shape.size=Vector3(.59,1.66,.59)
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,.86,p.y));q.exclude=[s.player.get_rid()];q.collision_mask=1|4|8;q.margin=.001
	return s.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame
	s.set_physics_process(false)
	assert(s.career.start("Тест",0))
	await physics_frame
	assert(s.career.gate_body.collision_layer==1)
	assert(s.career.operate("gate"))
	await physics_frame
	assert(s.career.gate_body.collision_layer==0)
	# Existing collision geometry, including the exterior and changing room.
	var cell:=Vector2i(0,32);var todo:Array[Vector2i]=[cell];var seen:Dictionary={cell:true};var head:=0
	while head<todo.size():
		var v:=todo[head];head+=1
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n:Vector2i=v+delta
			if seen.has(n):continue
			seen[n]=false
			var p:=Vector2(n)*.25
			if floor_at(p) and clear(s,p):seen[n]=true;todo.append(n)
	for p in [Vector2(-.9,5.1),Vector2(-2,-5.28),Vector2(13.15,-17.05),Vector2(-2,-6),Vector2(1.42,-4.4),Vector2(2,-27.5),Vector2(14.8,-15),Vector2(21.75,-17.4),Vector2(17.25,-25.5),Vector2(-6.2,-6.1),Vector2(-5.3,-18.3),Vector2(7.4,-30.1),Vector2(-5.3,-30.35),Vector2(-5.4,-22.65)]:
		var n:=Vector2i((p*4).round())
		if not seen.get(n,false):
			printerr("Mission approach not reachable: ",p);quit(1);return
	print("PASS career navigation: gate, mentor, changing room, 4 signs, pickup, delivery and 5 new metal panel approaches reachable")
	quit()
