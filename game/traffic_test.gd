extends SceneTree
func _initialize():call_deferred("run")
func clear(s: Node,p: Vector2,size: Vector2) -> bool:
	var box:=BoxShape3D.new();box.size=Vector3(size.x,1.7,size.y)
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=box;q.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,.87,p.y))
	q.exclude=[s.player.get_rid()];q.collision_mask=1|4|8;q.margin=.001
	return s.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func run():
	var s=load("res://Main.tscn").instantiate();root.add_child(s)
	await physics_frame
	await physics_frame
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://traffic_plan.json"))
	var fails:=0
	# Flood-fill actual body-clear cells from the entrance (0.25 m grid).
	var origin:=Vector2i(0,-4)
	var todo: Array[Vector2i]=[origin]
	var visited: Dictionary={origin:true}
	var head:=0
	while head<todo.size():
		var cell:=todo[head];head+=1
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i=cell+delta
			if visited.has(next) or next.x< -35 or next.x>103 or next.y< -143 or next.y> -1:continue
			visited[next]=false
			var p:=Vector2(next)*.25
			if p.x>9 and p.x<14 and (p.y>-11 or p.y< -19):continue
			if p.x>=14 and p.y< -28:continue
			if clear(s,p,Vector2(.59,.59)):
				visited[next]=true;todo.append(next)
	for lane in data.lanes:
		var a:=Vector2(lane.a[0],lane.a[1]);var b:=Vector2(lane.b[0],lane.b[1])
		var size:=Vector2(.09,float(lane.width)) if absf(a.x-b.x)>.1 else Vector2(float(lane.width),.09)
		for i in 1+ceili(a.distance_to(b)/.05):
			var p:=a.lerp(b,float(i)/ceili(a.distance_to(b)/.05))
			if not clear(s,p,size):
				printerr("Lane ",lane.id," blocked at ",p);fails+=1;break
	for pad in data.maintenance:
		var p:=Vector2(pad.p[0],pad.p[1])
		var reachable:=false
		for dx in [-1,0,1]:
			for dz in [-1,0,1]:
				var c:=Vector2i((p*4).round())+Vector2i(dx,dz)
				if visited.get(c,false) and (Vector2(c)*.25).distance_to(p)<.33:reachable=true
		if not reachable:
			printerr("Service pad inaccessible ",pad.name);fails+=1
		if not clear(s,p,Vector2.ONE*float(data.maintenance_pad)):
			printerr("Service pad ",pad.name," blocked at ",p);fails+=1
	if fails>0:quit(1);return
	print("PASS traffic: 4 marked lanes, 21 service pads, actual collision geometry")
	quit()
