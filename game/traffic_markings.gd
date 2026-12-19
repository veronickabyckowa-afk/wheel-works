extends Node3D
var paint: Dictionary={}
var data: Dictionary
func setup() -> void:
	data=JSON.parse_string(FileAccess.get_file_as_string("res://traffic_plan.json"))
	for id in ["people","cargo","crossing","service"]:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color({"people":"e6dfc7","cargo":"608cab","crossing":"e6dfc7","service":"d6ad66"}[id])
		m.roughness=.91
		paint[id]=m
	for lane in data.lanes:
		var a:=Vector2(lane.a[0],lane.a[1]);var b:=Vector2(lane.b[0],lane.b[1])
		var perpendicular: Vector2=(b-a).normalized().orthogonal()*float(lane.width)*.5
		for side in [-1,1]:
			line(a+perpendicular*side,b+perpendicular*side,.045,lane.type)
	for p in data.crossings:
		var center:=Vector2(p[0],p[1])
		for i in 6:
			var z: float=-.51+i*.204
			line(center+Vector2(-.52,z),center+Vector2(.52,z),.095,"crossing",.013)
	var r: float=float(data.maintenance_pad)*.5
	for pad in data.maintenance:
		var c:=Vector2(pad.p[0],pad.p[1])
		for x in [-1,1]:
			for z in [-1,1]:
				var corner:=c+Vector2(x*r,z*r)
				line(corner,corner-Vector2(x*.18,0),.035,"service",.011)
				line(corner,corner-Vector2(0,z*.18),.035,"service",.011)
func line(a: Vector2,b: Vector2,width: float,id: String,level: float=.009) -> void:
	var m:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=Vector3(width,.004,a.distance_to(b));m.mesh=mesh
	var c: Vector2=(a+b)*.5
	m.position=Vector3(c.x,level,c.y)
	m.rotation.y=atan2(b.x-a.x,b.y-a.y)
	m.material_override=paint[id];m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
