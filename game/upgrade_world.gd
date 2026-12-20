extends Node3D
const State=preload("res://upgrade_state.gd")
const Model=preload("res://practice_model.gd")
var state:=State.new()
var game:Node
var geo:=Model.new()
var robot:Node3D
var link1:Node3D
var link2:Node3D
var clock:=0.
var last_action:=""
func setup(owner:Node)->void:
	game=owner;add_child(geo);geo.setup()
	game.facility.business.stock_changed.connect(record_stock)
	record_stock()
	# Original compact robotic arm on the unused top of the assembly bench.
	robot=geo.node(self,Vector3(7.5,.87,-30.8))
	geo.cylinder(robot,Vector3(0,.09,0),.18,.18,"blue")
	link1=geo.node(robot,Vector3(0,.19,0));geo.cylinder(link1,Vector3.ZERO,.10,.20,"dark",Vector3(PI/2,0,0))
	geo.box(link1,Vector3(0,.22,0),Vector3(.13,.44,.12),"blue")
	link2=geo.node(link1,Vector3(0,.44,0));geo.cylinder(link2,Vector3.ZERO,.075,.15,"steel",Vector3(PI/2,0,0))
	geo.box(link2,Vector3(0,.20,0),Vector3(.10,.40,.10),"blue")
	for x in [-.05,.05]:geo.box(link2,Vector3(x,.43,0),Vector3(.025,.16,.03),"steel")
	sync()
func record_stock()->void:state.reconcile(game.facility.business.stock,game.session.minutes)
func sync()->void:
	robot.visible="robot" in state.installed
	link1.rotation.z=.55*sin(clock*2.) if state.enabled and game.step==7 else .2
	link2.rotation.z=-1.05+.28*sin(clock*3.) if state.enabled and game.step==7 else -.75
func busy(id:String)->bool:
	var p=game.production.state
	match id:
		"saw":return game.saw.state.running
		"prep":return game.prep.state.running
		"auto":return p.auto_time>0.
		"manual":return p.prepared
		"air":return p.compressor
		"press":return p.press_time>0.
		"assembly":return p.coating_time>0.
	if id.begins_with("oven"):return p.ovens[int(id.right(1))].running
	return false
func set_enabled(value:bool)->void:
	state.enabled=value;state.line_base=game.production.state.shipments;state.line_wait=0.
func tick(dt:float)->void:
	clock+=dt
	var b=game.facility.business;var p=game.production.state
	for id in State.POSTS:
		var running:bool=busy(id)
		if game.metal.state.machines.has(id):running=game.metal.state.machines[id].running or (id=="lathe" and game.busy>0.)
		if b.machines.has(id):running=b.machines[id].running
		if running:state.usage(id,dt)
	state.reconcile(b.stock,game.session.minutes)
	if state.line_base<0:state.line_base=p.shipments
	if state.enabled and p.shipments>state.line_base:state.line_shipments+=p.shipments-state.line_base
	state.line_base=p.shipments
	if not state.enabled or not game.facility.state.power or not game.facility.unlocked():sync();return
	state.line_wait=maxf(0.,state.line_wait-dt)
	if state.line_wait>0.:sync();return
	var id:=next_action()
	if id!="" and game.production.operate(id,true):
		state.line_ops+=1;last_action=id;state.line_wait=.65
	else:state.line_wait=.75
	sync()
func next_action()->String:
	var p=game.production.state;var c=game.catalog
	var zone:="";var verb:=""
	match game.step:
		3:
			if "auto" not in state.installed or not p.auto_unlocked() or p.auto_time>0. or not game.forms.matches_order():return ""
			zone="auto";verb="material" if p.selected_material!=c.material_id else "auto"
		4:
			if "oven" not in state.installed:return ""
			var n:=0 if c.product().diameter<=125 else (2 if c.product().diameter<=160 else 3)
			var o:Dictionary=p.ovens[n];zone="oven%d"%n
			if o.running:return ""
			if o.unit<0:verb="load" if o.door else "door"
			elif p.units[o.unit].heated:verb="unload" if o.door else "door"
			else:verb="door" if o.door else "start"
		5:
			if "press" not in state.installed or p.compressor:return ""
			zone="air";verb="on"
		6:
			if "press" not in state.installed or p.press_time>0.:return ""
			if p.air<30.:
				if not p.compressor:zone="air";verb="on"
				else:return ""
			else:zone="press";verb="bearing" if p.selected_bearing!=c.hub().bearing else ("align" if not p.aligned else "start")
		7:
			if "robot" not in state.installed:return ""
			zone="assembly"
			if p.selected_bushing!=c.hub().bushing:verb="bushing_type"
			elif not p.all_flag("bush"):verb="bush"
			elif p.selected_support!=c.product().support:verb="support"
			elif not p.all_flag("assembled"):verb="assemble"
			elif not p.all_flag("checked"):verb="measure"
			else:return ""
		8:
			if "packing" not in state.installed or not p.all_flag("checked") or p.shipped:return ""
			zone="dispatch"
			if not p.packed:verb="pack"
			elif not p.labelled:verb="label"
			else:return "" # Shipment remains an explicit player action.
		_:return ""
	if zone=="" or not state.can_work(zone):return ""
	if zone not in p.checked_stations:return zone+":check"
	return zone+":"+verb
func reset()->void:state.reset();record_stock();sync()
func restore(d:Dictionary)->void:state.restore(d);sync()
