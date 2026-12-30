extends Node

# Original PCM for Zona Cero. A private submix contains loud transients without
# changing the editor's bus layout, master volume or the system volume.
const RATE := 24000
const BED_RATE := 16000
const VOICES := 16
const SURFACES := ["asphalt", "grass", "wood", "gravel"]
const GUNS := ["pistol", "rifle", "shotgun"]
const NOTES := [1.0,1.5,2.0,1.125,1.1892,1.5,0.75,0.6674]
# Duration in seconds, peak amplitude, pitch scatter, audible radius in metres.
const CUES := {
	"caminante":[1.1,.29,.13,20.],
	"corredor":[0.63,.29,.13,20.],
	"pesado":[1.21,.29,.13,20.],
	"coraza":[1.34,.29,.13,20.],
	"rastrero":[0.81,.29,.13,20.],
	"vocero":[1.05,.29,.13,20.],
	"salobre":[0.74,.29,.13,20.],
	"dentellada":[0.32,.43,.09,24.],
	"aranazo":[0.27,.43,.09,24.],
	"mazazo":[0.55,.43,.09,24.],
	"golpe":[0.47,.43,.09,24.],
	"embestida":[0.72,.43,.09,24.],
	"salto":[0.44,.43,.09,24.],
	"mordida":[0.26,.43,.09,24.],
	"zarpazo":[0.42,.43,.09,24.],
	"grito":[1.55,.54,.05,65.],
	"barrido":[0.48,.43,.09,24.],
	"escupitajo":[0.56,.43,.09,24.],
	"hover":[0.062,.073,.035,6.0], "click":[.15,.13,.04,6.0],
	"pistol":[.65,.57,.035,47.0], "rifle":[.64,.52,.052,47.0],
	"shotgun":[.94,.68,.04,47.0], "impact":[.31,.24,.15,17.0],
	"reload":[1.19,.26,.025,13.0], "loot":[.39,.19,.045,9.0],
	"hit":[.21,.28,.095,12.0], "hurt":[.42,.35,.10,12.0],
	"kill":[.53,.24,.025,14.0], "death":[1.42,.33,.035,14.0],
	"infected":[1.29,.33,.14,18.0], "bird":[1.14,.054,.19,50.0],
	"bell":[2.25,.062,0.0,30.0], "leaves":[1.6,.075,.18,21.0],
	"asphalt":[.34,.175,.08,12.0], "wood":[.40,.197,.072,13.0],
	"gravel":[.37,.19,.10,13.0], "grass":[.38,.16,.096,10.0]
}
var _volume := .75
var _mode := ""
var _voices: Array[AudioStreamPlayer] = []
var _beds := {}
var _bank := {}
var _preview := {}
var _last := {}
var _rng := RandomNumberGenerator.new()
var _next_detail := 1.5
var _note_index := 0
var _quiet_time := 0.0
var _mix: StringName
var _builder := Thread.new()
var _producer := Synth.new()
var _closed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mix = StringName("ZonaCero_" + str(get_instance_id()))
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, _mix)
	var limit := AudioEffectHardLimiter.new()
	limit.ceiling_db = -1.5
	limit.release = .095
	AudioServer.add_bus_effect(bus,limit)
	for i in VOICES:
		_voices.append(_player())
	for mode in ["menu", "game"]:
		var bed := _player()
		bed.set_meta("blend",0.0)
		_beds[mode] = bed
	# First action must respond even when bypassing the title screen.
	for cue in ["hover","click"]:
		_receive(cue,_producer.build(cue,0))
	for cue in ["asphalt","pistol","rifle","shotgun"]:
		_receive(cue,_producer.build(cue,-1))
		_preview[cue]=true
	if _builder.start(_producer.render, Thread.PRIORITY_LOW) != OK:
		_producer.render()


func _player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = _mix
	player.volume_db = -80.0
	add_child(player)
	return player


func _receive(name_: String, package: Dictionary) -> void:
	# Only the main thread creates Godot resources.
	var sounds := {}
	for key in package:
		var wave := AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.stereo = true
		wave.mix_rate = BED_RATE if _beds.has(name_) else RATE
		wave.data = package[key]
		if _beds.has(name_):
			wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wave.loop_end = wave.data.size() >> 2
			_beds[name_].stream = wave
			return
		sounds[key] = wave
	if not _bank.has(name_) or _preview.erase(name_):
		_bank[name_] = []
	_bank[name_].append(sounds)


func _collect() -> void:
	for job in _producer.harvest():
		_receive(job[0],job[1])


func ambient(mode: String) -> void:
	if mode == _mode: return
	_mode = mode
	_next_detail = 1.5
	_note_index = 0


func _level(amplitude: float) -> float:
	return linear_to_db(maxf(.00001,amplitude*_volume))


func set_volume(value: float) -> void:
	_volume = clampf(value,0,1)
	for voice in _voices:
		if voice.playing: voice.volume_db = _level(voice.get_meta("gain",0.0))
	for bed in _beds.values():
		bed.volume_db = _level(bed.get_meta("blend"))


func _process(dt: float) -> void:
	if _builder.is_started():
		if not _builder.is_alive(): _builder.wait_to_finish()
		_collect()
	elif not _producer.drained: _collect()
	_quiet_time = maxf(_quiet_time-dt,0)
	for mode in _beds:
		var bed: AudioStreamPlayer = _beds[mode]
		if not bed.stream: continue
		var target := (0.52 if _quiet_time>0 else 1.0) if mode==_mode else 0.0
		var blend := move_toward(float(bed.get_meta("blend")),target,dt*(3.9 if _quiet_time>0 else 1.2))
		bed.set_meta("blend",blend)
		bed.volume_db = _level(blend)
		if blend>0 and not bed.playing: bed.play()
		elif blend<=0 and bed.playing: bed.stop()
	_next_detail -= dt
	if _next_detail<=0 and _beds.has(_mode):
		var music := _mode=="menu"
		_next_detail = _rng.randf_range(2.6,4.7) if music else _rng.randf_range(3.0,7.8)
		if not music and _quiet_time>0: return
		var detail := "bell" if music else ("bird" if _rng.randf()<.6 else "leaves")
		play_sfx(detail,0.0,_rng.randf_range(-.9,.9))


func play_step(surface:String, running:bool, distance:float=0.0, pan:float=0.0) -> void:
	if surface not in SURFACES: surface = "grass"
	if not _bank.has(surface): surface = "asphalt"
	_play(surface,distance,pan,running)


func play_sfx(kind:String, distance:float=0.0, pan:float=0.0) -> void:
	_play("asphalt" if kind=="step" else kind,distance,pan,false)


func _play(kind:String, distance:float, pan:float, running:bool) -> void:
	if _closed or not _bank.has(kind) or _volume<=0: return
	var cue: Array = CUES[kind]
	var range_m := float(cue[3])*(1.25 if running else 1.0)
	var d := clampf(distance/range_m,0,1)
	var gun := kind in GUNS
	var gain := float(cue[1])*pow(1.0-d,1.6 if gun else 2.05)
	if running: gain *= 1.31
	if gain<.003: return
	var quiet := kind in ["leaves","bird","bell","hover"]
	var priority := gain + (.52 if distance<.1 and not quiet else 0.0)
	var voice: AudioStreamPlayer
	var weakest := priority
	for slot in _voices:
		if not slot.playing:
			voice = slot
			break
		var score := float(slot.get_meta("priority",0.0))/(1.0+slot.get_playback_position()*6.0)
		if score < weakest:
			weakest = score
			voice = slot
	if not voice: return
	if gun and distance<11.0: _quiet_time = .58
	var count: int = _bank[kind].size()
	var pick := _rng.randi_range(0,count-1)
	if count>1 and pick==_last.get(kind):
		pick = (pick+_rng.randi_range(1,count-1))%count
	_last[kind] = pick
	var part: Dictionary = _bank[kind][pick]
	var channel := roundi(clampf(pan,-1,1)*2)
	if gun and d>.31: channel += 10
	var spread := float(cue[2])
	var pitch := _rng.randf_range(1-spread,1+spread)
	if kind=="bell":
		pitch = NOTES[_note_index%NOTES.size()]
		_note_index += 1
	voice.stop()
	voice.pitch_scale = pitch*(1.0-.066*d)*(1.067 if running else 1.0)
	voice.set_meta("priority",priority)
	voice.set_meta("gain",gain)
	voice.volume_db = _level(gain)
	voice.stream = part.get(channel,part[0])
	voice.play()


func shutdown() -> void:
	if _closed: return
	_closed = true
	set_process(false)
	_producer.cancel()
	if _builder.is_started(): _builder.wait_to_finish()
	for player in _voices:
		player.stop()
		player.stream = null
	for bed in _beds.values():
		bed.stop()
		bed.stream = null
	_bank.clear()
	var bus := AudioServer.get_bus_index(_mix)
	if bus>0: AudioServer.remove_bus(bus)


func _exit_tree() -> void:
	shutdown()


# Private render queue. Never touch nodes, streams or audio buses from this thread.
class Synth:
	var _mutex := Mutex.new()
	var _pending := []
	var _cancelled := false
	var drained := false
	var _rng := RandomNumberGenerator.new()
	var _mono := PackedFloat32Array()

	func cancel() -> void:
		_mutex.lock()
		_cancelled = true
		_mutex.unlock()

	func harvest() -> Array:
		_mutex.lock()
		var ready := _pending
		_pending = []
		_mutex.unlock()
		drained = ready.is_empty()
		return ready

	func render() -> void:
		var jobs := ["loot","hit","hurt","wood","grass","gravel","reload","impact","asphalt","infected","menu","game","pistol","rifle","shotgun","kill","death","bird","bell","leaves"]
		var counts := {}
		for name in preload("res://bahia/fauna_combat.gd").CHOICES:
			jobs.append(name)
			jobs.append_array(preload("res://bahia/fauna_combat.gd").CHOICES[name])
		for i in 3: jobs.append_array(SURFACES)
		for i in 2: jobs.append_array(["bird","infected","impact","leaves","pistol","rifle","shotgun"])
		for key in jobs:
			_mutex.lock()
			var stop := _cancelled
			_mutex.unlock()
			if stop: return
			var variant := int(counts.get(key,0))
			var package := build(key,variant)
			counts[key] = variant+1
			_mutex.lock()
			_pending.append([key,package])
			_mutex.unlock()

	func build(kind:String, variant:int) -> Dictionary:
		_rng.seed = kind.hash()+variant*34783
		if kind in ["menu","game"]: return {0:_bed(kind)}
		_mono = PackedFloat32Array()
		var length := float(CUES[kind][0])
		_mono.resize(roundi(RATE*(minf(length,.23) if variant<0 else length)))
		match kind:
			"asphalt","wood","grass","gravel": _foot(kind)
			"pistol","rifle","shotgun": _fire(kind)
			"bird","infected","leaves": _wildlife(kind,variant)
			_:
				if kind in preload("res://bahia/fauna_combat.gd").CHOICES or kind=="grito":_throat(kind,length)
				elif kind in preload("res://bahia/fauna_combat.gd").ATTACKS:_attack(kind,length)
				else:_events(kind)
		var peak := .001
		var n := _mono.size()
		for i in n:
			_mono[i] *= minf(i/9.0,1.0)*minf((n-1-i)/470.0,1.0)
			peak = maxf(peak,absf(_mono[i]))
		for i in n: _mono[i] /= peak
		if variant<0: return {0:_stereo(0)}
		var sounds := {}
		var directional := kind in SURFACES or kind in GUNS or kind in ["bird","infected","impact","leaves","bell","reload"]
		directional=directional or kind in preload("res://bahia/fauna_combat.gd").CHOICES or kind in preload("res://bahia/fauna_combat.gd").ATTACKS
		for channel in range(-2,3) if directional else [0]:
			sounds[channel] = _stereo(channel)
		if kind in GUNS:
			# At range, the high crack is lost before the low pressure wave.
			var damped := 0.0
			for i in n:
				damped += (_mono[i]-damped)*.32
				_mono[i] = damped
			for channel in range(-2,3): sounds[channel+10] = _stereo(channel)
		return sounds

	func _stereo(channel:int) -> PackedByteArray:
		var bytes := PackedByteArray()
		bytes.resize(_mono.size()*4)
		var angle := PI*(.25+channel*.102)
		var left := 31700.0*cos(angle)
		var right := 31700.0*sin(angle)
		var lag := absi(channel)*6
		for i in _mono.size():
			var delayed := _mono[maxi(0,i-lag)]
			bytes.encode_s16(i*4,int(left*(delayed if channel>0 else _mono[i])))
			bytes.encode_s16(i*4+2,int(right*(delayed if channel<0 else _mono[i])))
		return bytes

	# Filtered noise layers. Attack and decay specify the temporal envelope.
	func _noise(start:float, dur:float, level:float, lo:float, hi:float, attack:=.001, decay:=4.0) -> void:
		var first := int(start*RATE)
		var lower := 1.0-exp(-TAU*lo/RATE)
		var upper := 1.0-exp(-TAU*hi/RATE)
		var fast := 0.0
		var slow := 0.0
		var ramp := maxf(attack*RATE,1)
		var n := mini(int(dur*RATE),_mono.size()-first)
		for i in n:
			var v := _rng.randf_range(-1,1)
			fast += upper*(v-fast)
			slow += lower*(v-slow)
			var env := minf(1.0,i/ramp)*exp(-decay*i/n)*minf(1.0,(n-i)/ramp)
			_mono[i+first] += (fast-slow)*env*level

	func _ring(start:float, dur:float, level:float, freq:float, bend:=0.0, decay:=6.0) -> void:
		var first := int(start*RATE)
		var n := mini(int(dur*RATE),_mono.size()-first)
		var phase := 0.0
		for i in n:
			phase += TAU*(freq+bend*exp(-16.0*i/n))/RATE
			_mono[first+i] += level*sin(phase)*minf(1.0,i/21.0)*exp(-decay*i/n)*minf(1.0,(n-i)/61.0)

	func _grit(at:float,span:float,count:int,level:float,hz:float) -> void:
		for j in count:
			var delay := _rng.randf()
			var level2 := level*_rng.randf_range(.28,1)*(1.0-delay*.6)
			var offset := at+delay*span
			_noise(offset,_rng.randf_range(.006,.032),level2,hz*.36,hz*2.5)
			if j%3==0: _ring(offset,.022,level2*.32,hz*_rng.randf_range(.58,1.4),250)

	func _metal(at:float,gain:float,pitch:float) -> void:
		_noise(at,.042,gain*.94,340,8200)
		_ring(at,.048,gain*.52,pitch,97)
		_ring(at+.003,.083,gain*.26,pitch*2.86)
		_ring(at+.009,.117,gain*.138,pitch*4.52)

	func _foot(surface:String) -> void:
		# Heel, transfer to the sole, then fabric and metal from a swinging pack.
		var shoe := _rng.randf_range(.88,1.1)
		var roll := _rng.randf_range(.048,.08)
		_ring(0,.12,.52,69*shoe,125)
		_noise(.001,.127,2.1,38,355,.004)
		_noise(roll,.11,1.1,135,650,.011)
		match surface:
			"asphalt":
				_noise(.001,.051,.98,730,6100)
				_ring(.003,.068,.36,237*shoe,60)
				_noise(roll,.087,.46,700,2800)
				_grit(.03,.117,8,.28,1610)
			"gravel":
				_grit(0,.15,37,.82,1900)
				_grit(.09,.16,21,.46,3170)
				_noise(.018,.19,.95,295,2050,.013)
			"grass":
				_noise(0,.26,1.02,1520,7050,.026)
				_noise(.07,.21,.66,2250,9600,.035)
				_grit(.009,.172,24,.31,2290)
			"wood":
				_ring(.002,.26,.66,133*shoe,12)
				_ring(.001,.17,.36,312*shoe,41)
				_ring(.002,.107,.31,641*shoe)
				_noise(.001,.046,.93,225,3500)
				_ring(roll,.18,.31,207*shoe)
				_noise(.044,.24,.48,330,1090,.026)
		_noise(.044,.26,.37,790,5000,.055,2.6)
		_metal(roll+.048,.13,_rng.randf_range(840,1130))
		_metal(roll+.078,.068,_rng.randf_range(1200,1490))

	func _fire(kind:String) -> void:
		var pump := kind=="shotgun"
		var base := 63.0 if pump else (111.0 if kind=="rifle" else 144.0)
		# Near-field crack, high pressure front and body.
		_noise(0,.035,2.7,1700,11200,.0002)
		_noise(0,.112,1.75,200,5700)
		_ring(.001,.14,1.24,base,302)
		_noise(.004,.26 if pump else .16,4.8,50,660,.003)
		_ring(.01,.23,.48,base*.6,32)
		if pump:
			_noise(.022,.16,1.4,340,3600)
			_noise(.055,.31,3.5,25,386)
		# Breech and return spring. The forest response has several paths.
		_metal(.049,.36,650)
		_metal(.103,.21,1210)
		_noise(.032,.56,.89,70,1500,.035)
		_noise(.113,.71,1.23,40,475,.078)
		for i in _mono.size(): _mono[i] = tanh(_mono[i]*1.23)
		for delay in [.068,.121,.167,.273]:
			var lag := int(RATE*(delay+_rng.randf_range(-.007,.006)))
			var filtered := 0.0
			var amp := .19*exp(-delay*4.0)
			for i in range(lag,_mono.size()):
				filtered += (_mono[i-lag]-filtered)*.31
				_mono[i] += filtered*amp
		if pump:
			_noise(.405,.122,.59,400,6700,.014)
			_metal(.468,.41,433)
			_metal(.637,.43,568)

	func _events(kind:String) -> void:
		match kind:
			"reload":
				_metal(.011,.65,563)
				_noise(.05,.17,.84,233,2780,.026)
				_metal(.125,.71,438)
				_noise(.184,.53,.41,730,5300,.145,2.5)
				_grit(.33,.19,8,.16,2010)
				_noise(.52,.13,1.0,490,3350,.019)
				_metal(.616,1.08,327)
				_ring(.617,.166,.54,114,66)
				_noise(.836,.18,.87,227,4100,.017)
				_metal(.914,.71,642)
				_metal(1.027,1.15,403)
			"loot":
				_noise(0,.29,.95,710,7100,.04)
				_grit(.016,.147,23,.69,1940)
				_metal(.16,.74,823)
				_metal(.199,.41,1344)
			"impact","hit","hurt":
				_ring(0,.141,1.1,78,110)
				_noise(0,.145,2.4,65,750)
				_noise(0,.089,1,510,4150)
				if kind=="impact":
					_grit(.01,.229,21,.61,1855)
					_ring(.004,.145,.19,2160,510)
				elif kind=="hit":
					_metal(.016,.97,1440)
					_ring(.018,.12,.44,830,460)
				else:
					_noise(.014,.39,1.72,270,850,.042)
					_ring(.091,.25,.66,54,127)
			"death","kill":
				var f := 46.0 if kind=="death" else 147.0
				_ring(0,1.32,.93,f,105)
				_ring(.039,.85,.55,f*1.5)
				_ring(.108,1.26,.36,f*2.03)
				_noise(0,.49,2.7,80,920)
				if kind=="kill": _metal(.092,.62,723)
			"click","hover":
				_metal(0,1.0,928 if kind=="hover" else 481)
				_ring(.004,.12,.68,185)
				if kind=="click": _metal(.052,.46,633)
			"bell":
				for h in [1.0,1.502,2.01,3.024]:
					_ring(0,2.25,1.0/(h*h),293.66*h)

	func _throat(kind:String,length:float):
		var hz=float({"caminante":104,"corredor":172,"pesado":72,"coraza":53,"rastrero":89,"vocero":243,"salobre":126,"grito":395}[kind])
		var phase=0.
		var shake=13. if kind in ["rastrero","corredor","salobre"] else 5.
		for i in _mono.size():
			var t=float(i)/RATE
			var u=t/length
			var rasp=sin(t*TAU*shake+.6*sin(t*23.))
			phase+=TAU*hz*(.94+.31*sin(u*PI*1.5)+.06*rasp+_rng.randf_range(-.05,.05))/RATE
			var tone=sin(phase)+.42*sin(phase*2.+.65*sin(phase*3.))+.25*sin(phase*.5)
			_mono[i]=tanh(tone*1.7)*sin(PI*u)*(.72+.28*rasp)
		_noise(0,length,.52,hz*3,hz*10,.06,1.6)
		if kind=="salobre":_grit(.03,.53,31,.7,720)
		if kind=="coraza":_metal(.14,.45,.66)

	func _attack(kind:String,length:float):
		var hz=float({"dentellada":880,"aranazo":2300,"mazazo":57,"golpe":89,"embestida":68,"salto":260,"mordida":530,"zarpazo":1340,"barrido":340,"escupitajo":660}[kind])
		_noise(0,length,.83,hz*.6,hz*2.8,length*.12,2.8)
		if hz<100:
			_ring(.04,length*.8,.84,hz,-.35,4.)
			if kind=="embestida":_metal(.09,.42,.72)
		elif kind in ["mordida","dentellada","escupitajo"]:
			_grit(.02,length*.73,28 if kind=="escupitajo" else 9,.84,hz)
		else:_noise(length*.25,length*.7,.64,165,1450,.03,3.)

	func _wildlife(kind:String,variant:int) -> void:
		if kind=="leaves":
			_noise(0,1.56,.92,930,7460,.55,1.26)
			_noise(.12,1.4,1.6,232,1830,.51,1.4)
			_grit(.19,.98,86,.27,2970)
			return
		var phase := 0.0
		if kind=="bird":
			for j in 2+variant:
				var at := int((j*.242+_rng.randf_range(.012,.081))*RATE)
				var n := int(_rng.randf_range(.082,.196)*RATE)
				var hz := _rng.randf_range(1850,2950)
				for i in n:
					var t := float(i)/n
					phase += TAU*(hz+360*sin(t*4.8)+120*sin(t*13.9)-t*413)/RATE
					_mono[at+i] += (sin(phase)+.12*sin(phase*2))*sin(t*PI)*(1.0-.166*j)
			return
		# Raspy throat: jittered glottal pulses driving three changing formants.
		var wobble := 0.0
		for i in _mono.size():
			var t := float(i)/RATE
			wobble = lerpf(wobble,_rng.randf_range(-1,1),.059)
			phase += TAU*(54+variant*8+14*sin(6*t)+6*sin(21*t)+51*wobble)/RATE
			var air := (absf(sin(phase))+.18)*wobble
			var vowel := .54*sin(phase)+.18*sin(phase*5.0)+.08*sin(phase*14)+air*4.2
			var rattle := (.58+.42*sin(114*t+sin(t*16.4)*1.71))*(.79+.21*sin(16.8*t))
			_mono[i] = tanh(vowel*1.9)*pow(sin(PI*i/_mono.size()),1.3)*rattle
		_noise(.11,1.13,1.68,365,2410,.15,1.7)
		_noise(.66,.56,.63,1000,4380,.12,2.1)

	func _bed(kind:String) -> PackedByteArray:
		var bytes := PackedByteArray()
		var n := BED_RATE*12
		bytes.resize(n*4)
		var menu := kind=="menu"
		for side in 2:
			var low := 0.0
			var mid := 0.0
			var body := 0.0
			for i in n:
				var t := float(i)/BED_RATE
				var air := _rng.randf_range(-1,1)
				low += .016*(air-low)
				mid += .156*(air-mid)
				body += .49*(air-body)
				var swell := .65+.17*sin(1.57*t+side*.44)+.18*sin(t*2.61+side*1.3)
				var v := .269*low+.062*(mid-low)*swell+.034*(body-mid)*swell*swell
				if menu:
					v *= .58
					var u := TAU*t
					v += (.035*sin(u*73.4)+.024*sin(u*(110.0+.09*side))+.012*sin(u*174.6))*swell
				else:
					v += .009*sin(685*t+2*sin(t*4)+side*.21)*swell
				# Staggering the stereo gusts keeps the loop seam unobtrusive.
				var fade := minf(1.0,minf(i,n-1-i)/2500.0)
				bytes.encode_s16(i*4+side*2,int(v*fade*29400))
		return bytes

