extends SceneTree
const Bank=preload("res://sound_design.gd")
const Voice=preload("res://voice_actor.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://Main.tscn").instantiate();root.add_child(g)
	await process_frame;await physics_frame;g.set_physics_process(false)
	var a=g.art;var mix=a.mixer
	var signatures:={}
	for id in Bank.PROFILES:
		var w:=Bank.loop_for(id)
		assert(w.loop_mode==AudioStreamWAV.LOOP_FORWARD and w.loop_end==Bank.RATE*2)
		assert(w.data.size()==Bank.RATE*4 and w.mix_rate==Bank.RATE)
		var d:=w.data;assert(absi(d.decode_s16(0)-d.decode_s16(d.size()-2))<=1)
		var sig:=hash(d);assert(not signatures.has(sig));signatures[sig]=id
		var peak:=0;var square:=0.
		for i in range(0,d.size(),28):
			var x:=d.decode_s16(i);peak=maxi(peak,absi(x));square+=x*x/float(32767*32767)
		assert(peak>100 and peak<31000 and square>0.)
	assert(Bank.score().data.size()==Bank.RATE*48 and Bank.score().loop_end==Bank.RATE*24)
	for kind in ["step_steel","step_outside","step_concrete","start","stop"]:
		assert(Bank.foley(kind).data.size()>8000 and Bank.foley(kind).loop_mode==AudioStreamWAV.LOOP_DISABLED)
	for id in a.emitters:assert(a.emitters[id].bus=="WW Machines")
	assert(a.emitters.size()==22 and mix.staff_feet.size()==9)
	for i in 4:assert(a.emitters["oven%d"%i].global_position.distance_to(g.production.oven_light[i].global_position)<.01)
	assert(a.finish_pass.groups.size()==6 and a.finish_pass.find_children("*","CollisionObject3D",true,false).is_empty())
	assert(a.finish_pass.materials.size()==7)
	assert(g.art.design.finishes.ink.normal_enabled)
	g.settings.machine_volume=0;g.settings.music_volume=37;g.settings.ambience_volume=22;g.settings.effects_volume=61;g.settings.voice_volume=17;g.settings.system_voice=false
	g.settings.path="user://finish_audio_test.cfg";assert(g.settings.save());mix.apply()
	assert(AudioServer.is_bus_mute(AudioServer.get_bus_index("WW Machines")))
	var restored=preload("res://game_settings.gd").new();restored.path=g.settings.path;restored.read()
	assert(restored.machine_volume==0 and restored.music_volume==37 and restored.ambience_volume==22 and restored.effects_volume==61 and restored.voice_volume==17 and not restored.system_voice)
	g.settings.reset_audio();mix.apply();assert(not AudioServer.is_bus_mute(AudioServer.get_bus_index("WW Machines")))
	assert(Voice.parse("Сергей: Привет.").actor==0 and Voice.parse("Лена · заливщик: Привет.").actor==3 and Voice.parse("Сообщение").is_empty())
	var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/voices/manifest.json"))
	assert(manifest.size()>=100)
	assert(is_equal_approx(Voice.sample_envelope({"rate":50,"values":[0.,.6,0.]},.01),.3))
	assert(Voice.sample_envelope({},0.)==-1. and Voice.sample_envelope({"rate":50,"values":[.6]},.5)==0.)
	for line in manifest:
		assert(Voice.parse(line.name+": "+line.text).file=="res://assets/voices/"+line.path)
	assert(not mix.voice.speak("Лена: Проверка без записанного файла."))
	assert(mix.surface(Vector3(0,0,3))=="step_outside" and mix.surface(Vector3(0,1.3,-4))=="step_steel" and mix.surface(Vector3(0,0,-4))=="step_concrete")
	g.production.state.mix_remaining=1.;g.production.state.pour_remaining=.5
	a.tick(.1);assert(a.emitters.mixer.playing and a.emitters.pour.playing and a.fx.pour.visible)
	assert(mix.occlusion.has("pour") and mix.occlusion.has("mixer"))
	g.facility.state.power=false;a.tick(.1);assert(not a.emitters.mixer.playing and not a.emitters.pour.playing and not a.finish_pass.lamp_nodes[0].visible and not a.fx.pour.visible)
	g.facility.state.power=true;a.tick(.1);assert(a.finish_pass.lamp_nodes[0].visible)
	g.menu.open_menu("home");mix.menu_tick(.5);assert(mix.music.playing)
	a.mute();assert(not a.emitters.mixer.playing)
	var count:=0
	for worker in g.career.workers:
		for node in worker.rig.get_children():
			if node is MeshInstance3D and node.skin!=null:
				var weights:PackedFloat32Array=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
				for i in range(0,weights.size(),4):
					assert(absf(weights[i]+weights[i+1]+weights[i+2]+weights[i+3]-1.)<.0001)
				count+=1
	assert(count==54)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.settings.path))
	print("PASS finish/audio: ",Bank.PROFILES.size()," unique seamless loops, 22 positional emitters, score, 5 buses, voice manifest, menu/power, 6 detail groups and 54 normalized skin meshes")
	quit()
