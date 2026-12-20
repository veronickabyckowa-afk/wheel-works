extends Node3D
## Bounded, deterministic visual particles. No timers, physics bodies, or gameplay changes.
var instances:MultiMeshInstance3D
var light:OmniLight3D
var count:=32
var mode:="chip"
var direction:=Vector3(0,.35,1)
func setup(kind:String,axis:Vector3)->void:
	mode=kind;direction=axis.normalized()
	count=48 if mode=="spark" else 24
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("f9d1a0") if mode=="spark" else Color("a1a7aa") if mode=="chip" else Color("92938e")
	mat.metallic=.55 if mode=="chip" else 0.;mat.roughness=.55
	if mode=="spark":
		mat.emission_enabled=true;mat.emission=Color("ffc17e");mat.emission_energy_multiplier=2.2
	var mesh:=BoxMesh.new();mesh.size=Vector3(.003,.032,.003) if mode=="spark" else Vector3(.009,.027,.004);mesh.material=mat
	instances=MultiMeshInstance3D.new();instances.multimesh=MultiMesh.new()
	instances.multimesh.transform_format=MultiMesh.TRANSFORM_3D;instances.multimesh.mesh=mesh
	instances.multimesh.instance_count=count;instances.multimesh.custom_aabb=AABB(Vector3(-1,-1,-1),Vector3(2,2,2));add_child(instances)
	if mode=="spark":
		light=OmniLight3D.new();light.omni_range=.85;light.light_color=Color("ffdab4");light.light_energy=.45;add_child(light)
	hide()
func animate(clock:float,quality:int)->void:
	var mm:=instances.multimesh
	mm.visible_instance_count=count if quality==2 else count/2
	for i in mm.visible_instance_count:
		var age:=fposmod(clock*(2.5 if mode=="spark" else 1.65)+i*.6180339,1.)
		var theta:=i*2.399963;var spread:=Vector3(cos(theta)*.24,sin(theta)*.23,cos(theta*1.7)*.22)
		var speed:=.32+fposmod(i*.172,1.)*.52
		var velocity:Vector3=(direction+spread)*speed
		var p:=velocity*age+Vector3.DOWN*age*age*(.55 if mode!="grit" else .23)
		var tangent:Vector3=velocity+Vector3.DOWN*age*1.1
		var rotation:=Basis(Quaternion(Vector3.UP,tangent.normalized())) if tangent.length()>.001 else Basis.IDENTITY
		var fade:=1.-smoothstep(.65,1.,age)
		mm.set_instance_transform(i,Transform3D(rotation.scaled(Vector3.ONE*maxf(.04,fade)),p))
	if is_instance_valid(light):light.light_energy=.26+.20*(.5+.5*sin(clock*71.))
