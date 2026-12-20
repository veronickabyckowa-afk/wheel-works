extends Node3D
## Recorded VO is looked up by speaker and exact original Russian line.
## Optional platform speech is explicitly opt-in; subtitle-only is always valid.
var game:Node
var player:AudioStreamPlayer3D
var speaking:=-1
var system_running:=false
var envelope:Dictionary={}
var essential_playing:=false
const NAMES:=["Сергей","Виктор","Илья","Лена","Павел","Роман","Олег","Артём","Никита"]
const PITCH:=[.91,.86,1.08,1.12,.97,.82,.89,1.04,1.15]
const RATE:=[.92,.88,1.06,1.02,.96,.90,.86,1.04,1.10]
func setup(owner:Node)->void:
	game=owner
	player=AudioStreamPlayer3D.new();add_child(player);player.bus="WW Voice";player.max_distance=12.;player.unit_size=2.;player.volume_db=-5.
	player.finished.connect(func():
		speaking=-1;essential_playing=false;envelope.clear())
static func parse(message:String)->Dictionary:
	var split:=message.find(":")
	if split<=0:return {}
	var name_part:=message.substr(0,split).strip_edges().split(" · ")[0]
	var actor:=NAMES.find(name_part)
	if actor<0:return {}
	var line:=message.substr(split+1).strip_edges()
	return {"actor":actor,"line":line,"file":"res://assets/voices/%02d/%s.ogg"%[actor,line.sha256_text().substr(0,16)]}
func available()->bool:
	return DisplayServer.get_name()!="headless" and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)
func speak(message:String,essential:bool=true)->bool:
	var hit:=parse(message)
	if hit.is_empty() or game.settings.voice_volume==0 or game.settings.volume==0:return false
	if not essential and essential_playing and active():return false
	stop()
	var i:int=hit.actor
	if ResourceLoader.exists(hit.file):
		var stream:=load(hit.file) as AudioStream
		if stream!=null:
			speaking=i;essential_playing=essential
			var sidecar:String=hit.file.get_basename()+".json"
			if FileAccess.file_exists(sidecar):
				var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(sidecar))
				if parsed is Dictionary:envelope=parsed
			player.global_position=game.career.workers[i].body.global_position+Vector3.UP*1.5;player.stream=stream;player.play();return true
	if not game.settings.system_voice or not available():return false
	var voices:=DisplayServer.tts_get_voices_for_language("ru")
	if voices.is_empty():return false
	var voice:String=voices[0]
	if voices.size()>1:voice=voices[mini(1,voices.size()-1)] if i==3 else voices[0]
	var volume:int=roundi(game.settings.voice_volume*game.settings.volume/100.)
	DisplayServer.tts_speak(hit.line,voice,volume,PITCH[i],RATE[i],i,true)
	system_running=true;speaking=i;essential_playing=essential;return true
func tick()->void:
	if speaking>=0 and player.playing:player.global_position=game.career.workers[speaking].body.global_position+Vector3.UP*1.5
	if system_running and not DisplayServer.tts_is_speaking():
		system_running=false;speaking=-1;essential_playing=false
func active()->bool:
	return system_running or (is_instance_valid(player) and player.playing)
static func sample_envelope(data:Dictionary,time:float)->float:
	var values:Variant=data.get("values",[])
	if not values is Array or values.is_empty():return -1.
	var rate:float=clampf(float(data.get("rate",50.)),1.,200.)
	var index:=maxf(time,0.)*rate
	if index>=values.size():return 0.
	var a:=floori(index)
	return clampf(lerpf(float(values[a]),float(values[mini(a+1,values.size()-1)]),index-a),0.,.85)
func mouth_amplitude(actor:int)->float:
	if actor!=speaking or not player.playing:return -1.
	return sample_envelope(envelope,player.get_playback_position())
func stop()->void:
	if is_instance_valid(player):player.stop()
	speaking=-1;essential_playing=false;envelope.clear()
	if system_running:
		DisplayServer.tts_stop();system_running=false
