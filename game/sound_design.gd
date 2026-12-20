extends RefCounted
## Original procedural Foley and score. Periodic oscillators plus a crossfaded
## coloured noise bed; no third-party recordings or OS speech dependency.
const RATE:=24000
static var cache:Dictionary={}
const PROFILES={
	"lathe":[48.,96.,144.,.20,.12,.19,.09,4.],
	"mill":[62.,186.,310.,.16,.11,.14,.23,9.],
	"drill":[98.,294.,588.,.11,.08,.23,.17,12.],
	"grind":[81.,324.,648.,.10,.10,.08,.42,18.],
	"weld":[50.,100.,400.,.05,.08,.04,.48,31.],
	"saw":[72.,216.,504.,.13,.08,.16,.34,15.],
	"prep":[48.,144.,384.,.08,.06,.02,.28,2.],
	"auto":[42.,84.,252.,.22,.13,.08,.09,3.],
	"press":[42.,126.,210.,.18,.15,.06,.25,2.],
	"air":[32.,96.,192.,.23,.07,.07,.24,5.],
	"oven":[35.,70.,140.,.12,.10,.02,.11,2.],
	"edm":[50.,200.,650.,.09,.06,.12,.32,23.],
	"super":[58.,174.,348.,.16,.11,.09,.19,7.],
	"dip":[32.,64.,128.,.16,.07,.03,.13,2.],
	"cnc_lathe":[92.,184.,460.,.14,.11,.14,.11,8.],
	"cnc_mill":[118.,354.,708.,.12,.08,.13,.20,11.],
	"laser":[52.,156.,624.,.09,.13,.05,.22,6.],
	"vent":[27.,54.,108.,.14,.08,.03,.13,2.],
	"mixer":[34.,68.,170.,.18,.08,.06,.12,3.],
	"pour":[26.,52.,110.,.015,.009,.005,.29,5.],
	"outside":[12.,24.,48.,.015,.009,.005,.16,1.]
}
static func wav(samples:PackedFloat32Array,loop:bool=false)->AudioStreamWAV:
	var data:=PackedByteArray();data.resize(samples.size()*2)
	for i in samples.size():data.encode_s16(i*2,clampi(roundi(samples[i]*32767.),-32767,32767))
	var a:=AudioStreamWAV.new();a.format=AudioStreamWAV.FORMAT_16_BITS;a.mix_rate=RATE;a.data=data
	if loop:a.loop_mode=AudioStreamWAV.LOOP_FORWARD;a.loop_end=samples.size()
	return a
static func loop_for(id:String)->AudioStreamWAV:
	var key:="loop_"+id
	if cache.has(key):return cache[key]
	var p:Array=PROFILES.get(id,PROFILES.auto)
	var rng:=RandomNumberGenerator.new();rng.seed=24711+id.hash()
	var n:=RATE*2;var values:=PackedFloat32Array();values.resize(n)
	var low:=0.;var mid:=0.
	for i in n:
		var t:=float(i)/RATE;var white:=rng.randf_range(-1.,1.)
		low=lerpf(low,white,.045);mid=lerpf(mid,white,.32)
		var pulse:=.65+.35*sin(TAU*p[7]*t+.32*sin(TAU*t*2.))
		var vibration:float=sin(TAU*p[0]*t+.17*sin(TAU*t*3.))*p[3]+sin(TAU*p[1]*t)*p[4]+sin(TAU*p[2]*t)*p[5]
		var hiss:float=(.48*white+.72*mid+low*1.1)*p[6]
		if id=="weld":hiss*=pow(.5+.5*sin(TAU*31.*t+.9*sin(TAU*4.*t)),1.6)
		if id=="outside":hiss=low*.38*(.7+.3*sin(TAU*t*.5))
		if id=="pour":hiss=(mid*.22+low*.46)*(.72+.28*sin(TAU*t*5.))
		values[i]=tanh((vibration*(.82+.18*pulse)+hiss*pulse)*.82)*.8
	# Match seam without changing tone or length, attenuating only a tiny boundary.
	var edge:=240
	for i in edge:
		var f:=smoothstep(0.,edge,i);var blend:float=(values[i]+values[n-1-i])*.5
		values[i]=lerpf(blend,values[i],f);values[n-1-i]=lerpf(blend,values[n-1-i],f)
	cache[key]=wav(values,true);return cache[key]
static func foley(kind:String,variation:int=0)->AudioStreamWAV:
	var key:="%s_%d"%[kind,variation]
	if cache.has(key):return cache[key]
	var rng:=RandomNumberGenerator.new();rng.seed=924+kind.hash()+variation*87
	var length:=.23 if kind.begins_with("step") else .33 if kind=="stop" else .19
	var samples:=PackedFloat32Array();samples.resize(int(RATE*length))
	var low:=0.;var mid:=0.
	for i in samples.size():
		var t:=float(i)/RATE;var u:=t/length;var white:=rng.randf_range(-1.,1.)
		low=lerpf(low,white,.08);mid=lerpf(mid,white,.42)
		var attack:=smoothstep(0.,.006,t);var tail:=exp(-u*6.)*(1.-smoothstep(.72,1.,u))
		var v:=0.
		match kind:
			"step_steel":v=(sin(TAU*(185.+variation*13.)*t)*.18+sin(TAU*410.*t)*.08+mid*.28)*tail
			"step_outside":v=(white*.15+mid*.35+low*.28)*tail*(.7+.3*sin(TAU*34.*t))
			"step_concrete":v=(low*.62+mid*.28+sin(TAU*(64.+variation*6.)*t)*.18)*tail
			"start":v=(sin(TAU*((60.+variation*9.)*t+170.*t*t))*.31+mid*.18)*tail+white*.12*exp(-pow((t-.012)/.005,2.))
			"stop":v=(sin(TAU*((160.+variation*12.)*t-180.*t*t))*.29+low*.21)*tail+mid*.16*exp(-pow((t-.11)/.019,2.))
			_:v=(sin(TAU*430.*t)*.14+mid*.25)*tail
		samples[i]=v*attack
	cache[key]=wav(samples);return cache[key]
static func score()->AudioStreamWAV:
	if cache.has("score"):return cache.score
	# Original 8-bar cue: D minor, Bb add9, F major, C sus2. Sparse felt-key,
	# soft bass and a repeating two-note motif. Exact phrase-length loop.
	var beat:=.75;var duration:=32.*beat;var n:=int(duration*RATE)
	var data:=PackedFloat32Array();data.resize(n)
	var chords:=[[50,57,65,69],[46,53,60,65],[41,48,57,64],[48,55,62,67]]
	var melody:=[69,72,65,69,67,65,60,62,69,72,74,69,67,62,64,62]
	for bar in 8:
		var chord:Array=chords[(bar/2)%4]
		for k in 4:
			add_note(data,chord[k],bar*4.*beat+(k%2)*.045,2.75,.055 if k==0 else .031)
		for j in 2:
			add_note(data,melody[bar*2+j],bar*4.*beat+(1.+j*2.)*beat,1.22,.039)
	cache.score=wav(data,true);return cache.score
static func add_note(data:PackedFloat32Array,midi:int,start:float,length:float,gain:float)->void:
	var freq:=440.*pow(2.,(midi-69.)/12.)
	for i in int(length*RATE):
		var t:=float(i)/RATE;var env:=smoothstep(0.,.025,t)*exp(-t*1.65)*(1.-smoothstep(length*.78,length,t))
		var s:=sin(TAU*freq*t)+.18*sin(TAU*freq*2.*t)*exp(-t*3.)+.055*sin(TAU*freq*3.01*t)*exp(-t*5.)
		var idx:=posmod(int(start*RATE)+i,data.size());data[idx]+=s*gain*env
