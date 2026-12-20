extends Node3D
const Bank=preload("res://sound_design.gd")
const BUSES={"WW Machines":"machine_volume","WW Ambience":"ambience_volume","WW Music":"music_volume","WW Effects":"effects_volume","WW Voice":"voice_volume"}
var game:Node
var voice:=preload("res://voice_actor.gd").new()
var music:AudioStreamPlayer
var outside:AudioStreamPlayer
var ventilation:AudioStreamPlayer
var foot:AudioStreamPlayer3D
var switcher:Array[AudioStreamPlayer3D]=[]
var before:=Vector3.INF
var distance:=0.
var step_number:=0
var active:Dictionary={}
var clock:=0.
var occlusion:Dictionary={}
var next_occlusion:=0.
var voice_duck:=0.
var staff_feet:Array[AudioStreamPlayer3D]=[]
var staff_last:Array[Vector3]=[]
var staff_distance:Array[float]=[]
func setup(owner:Node)->void:
	game=owner
	for id in BUSES:
		if AudioServer.get_bus_index(id)<0:
			AudioServer.add_bus();var i:=AudioServer.bus_count-1;AudioServer.set_bus_name(i,id);AudioServer.set_bus_send(i,"Master")
	add_child(voice);voice.setup(game)
	music=AudioStreamPlayer.new();add_child(music);music.bus="WW Music";music.volume_db=-13.;music.stream=Bank.score()
	outside=bed("outside");ventilation=bed("vent")
	foot=AudioStreamPlayer3D.new();add_child(foot);foot.bus="WW Effects";foot.unit_size=1.;foot.max_distance=9.;foot.volume_db=-12.
	for i in 4:
		var a:=AudioStreamPlayer3D.new();add_child(a);a.bus="WW Effects";a.max_distance=16.;a.unit_size=2.;a.volume_db=-18.;switcher.append(a)
	for i in 9:
		var step:=AudioStreamPlayer3D.new();add_child(step);step.bus="WW Effects";step.unit_size=1.1;step.max_distance=9.;step.volume_db=-22.;staff_feet.append(step);staff_last.append(Vector3.INF);staff_distance.append(0.)
	apply()
func bed(kind:String)->AudioStreamPlayer:
	var a:=AudioStreamPlayer.new();add_child(a);a.stream=Bank.loop_for(kind);a.bus="WW Ambience";a.volume_db=-50.;return a
func apply()->void:
	for id in BUSES:
		var value:float=game.settings.get(BUSES[id])/100.
		var idx:=AudioServer.get_bus_index(id);AudioServer.set_bus_mute(idx,value==0.);AudioServer.set_bus_volume_db(idx,linear_to_db(maxf(.001,value)))
	if game.settings.voice_volume==0 or game.settings.volume==0:voice.stop()
func fade(a:AudioStreamPlayer,db:float,dt:float)->void:
	if db>-55. and not a.playing:a.play()
	a.volume_db=lerpf(a.volume_db,db,1.-exp(-dt*5.))
	if db<=-55. and a.volume_db< -54. and a.playing:a.stop()
func menu_tick(dt:float)->void:
	fade(music,-13. if game.menu.title_screen.visible else -60.,dt)
	if not game.menu.opening.visible:fade(outside,-60.,dt);fade(ventilation,-60.,dt)
	foot.stop()
	if game.menu.opening.visible:
		var ext:bool=game.menu.opening.shot in [0,4]
		fade(outside,-19. if ext else -60.,dt);fade(ventilation,-60. if ext else -22.,dt)
		voice.tick()
	elif game.menu.title_screen.visible:voice.stop()
	else:voice.tick()
	for a in switcher:a.stop()
	before=Vector3.INF;distance=0.;active.clear()
	for i in staff_feet.size():staff_feet[i].stop();staff_last[i]=Vector3.INF;staff_distance[i]=0.
func surface(p:Vector3)->String:
	if p.z>0.:return "step_outside"
	if p.y>.4 and p.y<3.8:return "step_steel"
	return "step_concrete"
func footsteps(dt:float)->void:
	var p:Vector3=game.player.global_position
	if before!=Vector3.INF:
		var travel:=Vector2(p.x-before.x,p.z-before.z).length()
		if travel>1. or game.logistics.active!="" or game.handling.carrying_cart:distance=0.
		elif game.player.is_on_floor():
			distance+=travel
			if distance>=.79:
				distance=fmod(distance,.79);step_number+=1;foot.global_position=p+Vector3.UP*.15;foot.stream=Bank.foley(surface(p),step_number%4);foot.pitch_scale=.94+float(step_number%5)*.032;foot.play()
	before=p
func staff_steps()->void:
	var here:Vector3=game.player.global_position
	for i in staff_feet.size():
		var w:Dictionary=game.career.workers[i];var p:Vector3=w.body.global_position
		var previous:Vector3=staff_last[i];staff_last[i]=p
		if previous==Vector3.INF:continue
		var moved:=Vector2(p.x-previous.x,p.z-previous.z).length()
		if moved>1. or p.distance_to(here)>10. or not game.career.employed(i):staff_distance[i]=0.;continue
		if moved<=.0002:continue
		staff_distance[i]+=moved
		if staff_distance[i]>=.68+float(i%3)*.07:
			staff_distance[i]=fmod(staff_distance[i],.68+float(i%3)*.07);step_number+=1
			var a:AudioStreamPlayer3D=staff_feet[i];a.global_position=p+Vector3.UP*.15;a.stream=Bank.foley(surface(p),step_number%4);a.pitch_scale=.88+float(i)*.023;a.play()
func resolve_occlusion(emitters:Dictionary,states:Dictionary,power:bool)->void:
	var listener:Vector3=game.camera.global_position
	for id in emitters:
		var a:AudioStreamPlayer3D=emitters[id]
		if not states.get(id,false) or not power or listener.distance_to(a.global_position)>16.:
			occlusion[id]=false;continue
		var q:=PhysicsRayQueryParameters3D.create(listener,a.global_position,1,[game.player.get_rid()])
		var hit:Dictionary=get_world_3d().direct_space_state.intersect_ray(q)
		occlusion[id]=not hit.is_empty() and hit.position.distance_to(a.global_position)>.42
func tick(dt:float,emitters:Dictionary,states:Dictionary,power:bool)->void:
	clock+=dt
	var p:Vector3=game.player.global_position
	fade(music,-60.,dt);fade(outside,-26. if p.z>.5 else -51.,dt);fade(ventilation,-34. if p.z<0. and power else -60.,dt)
	footsteps(dt);staff_steps();voice.tick()
	voice_duck=lerpf(voice_duck,5.5 if voice.active() else 0.,1.-exp(-dt*(9. if voice.active() else 3.)))
	if clock>=next_occlusion:
		next_occlusion=clock+.25;resolve_occlusion(emitters,states,power)
	for id in emitters:
		var a:AudioStreamPlayer3D=emitters[id];var on:bool=states.get(id,false) and power
		if on!=active.get(id,false):
			if p.distance_to(a.global_position)<16.:
				var b:AudioStreamPlayer3D=switcher[step_number%switcher.size()];step_number+=1;b.global_position=a.global_position;b.stream=Bank.foley("start" if on else "stop",posmod(str(id).hash(),4));b.play()
			active[id]=on
		# Fade in/out to avoid hard start/stop clicks. Preserve power-off stop.
		if on and not a.playing:a.volume_db=-48.;a.play()
		if on:
			var target:float=-20.-voice_duck
			if p.z>0. and a.global_position.z < -1.:target-=10.
			if p.y>3.7 and a.global_position.y<3.:target-=9.
			if occlusion.get(id,false):target-=8.
			a.attenuation_filter_cutoff_hz=lerpf(a.attenuation_filter_cutoff_hz,1600. if occlusion.get(id,false) else 8500.,1.-exp(-dt*5.))
			a.volume_db=lerpf(a.volume_db,target,1.-exp(-dt*7.))
		elif a.playing:
			a.volume_db=lerpf(a.volume_db,-60.,1.-exp(-dt*12.))
			if a.volume_db< -50. or not power:a.stop()
