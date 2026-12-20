extends RefCounted
## Collision-aware, floor-bounded pedestrian routes for staff. Keeps corridors
## free; the moving body still checks dynamic obstacles at every step.
const CELL=.5
static func inside(p:Vector2)->bool:
	if p.y>=0:return absf(p.x)<8.6 and p.y<10.2
	if p.x<9:return p.x> -8.6 and p.y> -35.6
	if p.x<14:return p.y< -11.2 and p.y> -18.8
	if p.x<26.:return p.y> -27.6
	return p.x<36.7 and p.y< -8.3 and p.y> -19.7
static func plan(world:World3D,origin:Vector3,dest:Vector3,excluded:Array[RID])->Array[Vector3]:
	return plan_any(world,origin,[dest],excluded)
# Search all candidate stances in one grid traversal, rather than one query per stance.
static func plan_any(world:World3D,origin:Vector3,dests:Array,excluded:Array[RID],exact:bool=false)->Array[Vector3]:
	if dests.is_empty():return []
	var goals:Dictionary={}
	for dest in dests:
		if absf(origin.y-dest.y)>.2:continue
		goals[Vector2i((Vector2(dest.x,dest.z)/CELL).round())]=dest
	if goals.is_empty():return []
	var sh:=CapsuleShape3D.new();sh.radius=.26;sh.height=1.72
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=sh;q.collision_mask=1|4|8;q.exclude=excluded
	var start:=Vector2i((Vector2(origin.x,origin.z)/CELL).round())
	var goal:=start;var found:=false
	var pending:Array[Vector2i]=[start];var parents:Dictionary={start:start};var i:=0
	while i<pending.size():
		var c:=pending[i];i+=1
		if goals.has(c):
			var valid:=true
			if exact:
				var p:Vector2=Vector2(c)*CELL
				var endpoint:Vector3=goals[c]
				q.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,origin.y+.88,p.y))
				q.motion=Vector3(endpoint.x-p.x,0,endpoint.z-p.y)
				var cast:=world.direct_space_state.cast_motion(q)
				valid=not cast.is_empty() and cast[0]>=.999
				q.transform=Transform3D(Basis.IDENTITY,endpoint+Vector3(0,.88,0))
				q.motion=Vector3.ZERO
				valid=valid and world.direct_space_state.intersect_shape(q,1).is_empty()
			if valid:goal=c;found=true;break
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n:Vector2i=c+delta
			if parents.has(n):continue
			parents[n]=null
			var p:=Vector2(n)*CELL
			if not inside(p):continue
			q.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,origin.y+.88,p.y))
			if not world.direct_space_state.intersect_shape(q,1).is_empty():continue
			parents[n]=c;pending.append(n)
	if not found:return []
	var result:Array[Vector3]=[];var c:=goal
	while c!=start:
		result.push_front(Vector3(c.x*CELL,origin.y,c.y*CELL));c=parents[c]
	# No shortcut through corners: retain grid steps.
	if result.is_empty():result.append(Vector3(goal.x*CELL,origin.y,goal.y*CELL))
	if exact and result[-1].distance_to(goals[goal])>.025:result.append(goals[goal])
	return result
