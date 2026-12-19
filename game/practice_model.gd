extends Node3D
## Original procedural geometry, built from metres; no image textures are used.
var colors: Dictionary = {}
func material(id: String, color: String, metal: float=0.0, rough: float=.65) -> StandardMaterial3D:
	if colors.has(id):return colors[id]
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.metallic=metal
	m.roughness=rough
	colors[id]=m
	return m
func setup() -> void:
	material("paint","c5bdb0",.15,.62)
	material("steel","a8adb3",.78,.34)
	material("dark","343b45",.55,.47)
	material("wood","9e7654",.0,.78)
	material("rubber","25272c",.0,.82)
	material("red","8e3447",.1,.52)
	material("blue","38536f",.2,.53)
	material("white","ece5db",.05,.63)
	material("glove","3d3937",.0,.88)
	material("fabric","303d50",.0,.94)
	material("seam","545c68",.0,.94)
func node(parent: Node3D, p: Vector3=Vector3.ZERO) -> Node3D:
	var n:=Node3D.new();parent.add_child(n);n.position=p;return n
func mesh(parent: Node3D,m: Mesh,p: Vector3,mat: String,rot: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=m;n.material_override=colors[mat];parent.add_child(n);n.position=p;n.rotation=rot;return n
func box(parent: Node3D,p: Vector3,s: Vector3,mat: String,rot: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var m:=BoxMesh.new();m.size=s;return mesh(parent,m,p,mat,rot)
func cylinder(parent: Node3D,p: Vector3,r: float,h: float,mat: String,rot: Vector3=Vector3.ZERO,segments: int=40) -> MeshInstance3D:
	var m:=CylinderMesh.new();m.top_radius=r;m.bottom_radius=r;m.height=h;m.radial_segments=segments;return mesh(parent,m,p,mat,rot)
func capsule(parent: Node3D,p: Vector3,r: float,h: float,mat: String,rot: Vector3=Vector3.ZERO,scale_v: Vector3=Vector3.ONE) -> MeshInstance3D:
	var m:=CapsuleMesh.new();m.radius=r;m.height=h;m.radial_segments=12;m.rings=6;var n:=mesh(parent,m,p,mat,rot);n.scale=scale_v;return n
func ring(parent: Node3D,p: Vector3,outer: float,inner: float,height: float,mat: String,rot: Vector3=Vector3.ZERO) -> MeshInstance3D:
	# Chamfered annular section, closed inner and outer walls.
	var c:=minf(.005,(outer-inner)*.12)
	var h:=height*.5
	var section: Array[Vector2]=[Vector2(inner,-h+c),Vector2(inner+c,-h),Vector2(outer-c,-h),Vector2(outer,-h+c),Vector2(outer,h-c),Vector2(outer-c,h),Vector2(inner+c,h),Vector2(inner,h-c)]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in section.size():
		var a:=section[k];var b:=section[(k+1)%section.size()]
		for i in 64:
			var t:=TAU*i/64.;var u:=TAU*(i+1)/64.
			var v0:=Vector3(a.x*cos(t),a.y,a.x*sin(t));var v1:=Vector3(b.x*cos(t),b.y,b.x*sin(t));var v2:=Vector3(b.x*cos(u),b.y,b.x*sin(u));var v3:=Vector3(a.x*cos(u),a.y,a.x*sin(u))
			for v in [v0,v2,v1,v0,v3,v2]:st.add_vertex(v)
	st.generate_normals();return mesh(parent,st.commit(),p,mat,rot)
func text_plate(parent: Node3D,p: Vector3,value: String,size: int=36,scale_px: float=.0015,black: bool=false) -> Label3D:
	var l:=Label3D.new();l.text=value;l.font_size=size;l.pixel_size=scale_px;l.modulate=Color("20252f") if black else Color("f3eee7");l.outline_size=0;l.double_sided=false;parent.add_child(l);l.position=p;return l
func body(parent: Node3D,p: Vector3,s: Vector3) -> StaticBody3D:
	var b:=StaticBody3D.new();parent.add_child(b);b.position=p
	var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=s;c.shape=sh;b.add_child(c);return b
func target(parent: Node3D,id: String,p: Vector3,s: Vector3) -> Area3D:
	var a:=Area3D.new();a.collision_layer=2;a.collision_mask=0;a.monitoring=false;a.monitorable=false;a.set_meta("target",id);parent.add_child(a);a.position=p
	var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=s;c.shape=sh;a.add_child(c);return a
func fastener(parent: Node3D,p: Vector3) -> void:
	cylinder(parent,p,.009,.006,"steel",Vector3(PI/2,0,0),6)
	box(parent,p+Vector3(0,0,.003),Vector3(.012,.0015,.001),"dark")
