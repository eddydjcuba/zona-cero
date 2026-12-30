extends SceneTree
const Mixer=preload("res://sound.gd")
var mixer=Mixer.new()
var failures=0
var checks=0
func _initialize():
	call_deferred("_run")

func _check(good:bool,msg:String):
	checks+=1
	if not good:
		failures+=1
		printerr("FAIL ",msg)

func _active()->int:
	return mixer._voices.filter(func(v):return v.playing).size()

func _stop():
	for v in mixer._voices:v.stop()

func _power(wav:AudioStreamWAV)->Vector2:
	var data=wav.data
	var power=Vector2.ZERO
	for i in range(0,data.size(),4):
		var pair=Vector2(data.decode_s16(i),data.decode_s16(i+2))/32768.0
		power+=pair*pair
	return power*4.0/data.size()

func _run():
	var t=Time.get_ticks_usec()
	var buses=AudioServer.bus_count
	root.add_child(mixer)
	print("Inicio de audio (ms) ",(Time.get_ticks_usec()-t)*.001)
	var bus=AudioServer.get_bus_index(mixer._mix)
	_check(bus>=0 and AudioServer.get_bus_effect(bus,0) is AudioEffectHardLimiter,"Limitador propio")
	mixer.ambient("menu")
	while mixer._builder.is_started() and Time.get_ticks_usec()-t<10000000:
		await process_frame
	print("Generación completa en segundo plano (ms) ",(Time.get_ticks_usec()-t)*.001)
	_check(not mixer._builder.is_started(),"Preparación")
	_check(mixer._bank.size()==Mixer.CUES.size(),"Biblioteca completa")
	var arena=preload("res://arena.gd").new()
	var calls=[]
	arena.creature.connect(func(kind,offset):calls.append(kind);mixer.play_sfx(kind,offset.length(),.8))
	var rules=preload("res://bahia/fauna_combat.gd")
	for species in rules.CHOICES:
		for attack in rules.CHOICES[species]:
			var p={"id":12,"alive":true,"species":species,"x":2.,"y":1.,"attack":attack,"attack_phase":.12,"stunned":false}
			calls.clear()
			arena._voices([],.5)
			arena._voices([p],.03)
			p.attack_phase=.48
			arena._voices([p],.03)
			arena._voices([p],.03)
			_check(calls==[species,attack],"Aviso y ejecución únicos "+attack)
			for cue in [species,attack]:
				_check(mixer._bank[cue][0].has(2),"Estéreo "+cue)
	arena.sun.free()
	arena.camera.free()
	arena.effects.free()
	arena.free()
	_check(mixer._beds.menu.playing and mixer._beds.game.stream!=null,"Ambientes de menú y partida")
	var total=0
	for kind in mixer._bank:
		for part in mixer._bank[kind]:
			for wave in part.values():
				total+=wave.data.size()
			var power=_power(part[0])
			_check(power.x>.00001 and power.x<.36 and absf(power.x-power.y)<.0001,"Señal centrada de "+kind)
	print("Efectos PCM estéreo (MiB) ",total/1048576.0)
	mixer.ambient("game")
	_stop()
	for surface in Mixer.SURFACES:
		mixer.play_step(surface,false)
		var a=mixer._voices[0]
		mixer.play_step(surface,true)
		var b=mixer._voices[1]
		_check(a.stream!=b.stream and mixer._bank[surface].size()==4,"Alternar "+surface)
		_check(a.volume_db<b.volume_db,"Carrera "+surface)
		_stop()
	mixer.play_sfx("pistol",.1,-1)
	mixer.play_sfx("pistol",22,1)
	var left=mixer._voices[0]
	var right=mixer._voices[1]
	var a=_power(left.stream)
	var b=_power(right.stream)
	_check(a.x>a.y*3 and b.y>b.x*3,"Paneo estéreo")
	_check(left.volume_db>right.volume_db,"Atenuación")
	var db=left.volume_db
	mixer.set_volume(.375)
	_check(absf(left.volume_db-db+6.02)<.01,"Ajuste de volumen durante la reproducción")
	mixer.set_volume(0)
	_check(left.volume_db<=-80,"Silenciar")
	_stop()
	mixer.play_sfx("pistol")
	_check(_active()==0,"No reproducir en silencio")
	mixer.set_volume(1)
	mixer.play_step("wood",true,50)
	mixer.play_sfx("rifle",52)
	_check(_active()==0,"Fuera del radio audible")
	for i in 60:mixer.play_sfx("bird",8)
	_check(_active()==Mixer.VOICES,"Límite de voces")
	mixer.play_sfx("shotgun")
	_check(mixer._voices.any(func(v):return v.get_meta("gain")>.6),"Prioridad de disparo local")
	_stop()
	var capture=AudioEffectCapture.new()
	capture.buffer_length=.4
	AudioServer.add_bus_effect(bus,capture)
	for i in Mixer.VOICES:mixer.play_sfx("shotgun")
	# The mixer runs on another thread. Wait for 240 ms of audio even when
	# software rendering competes with it for CPU time.
	var deadline=Time.get_ticks_msec()+4000
	var required=ceili(AudioServer.get_mix_rate()*.24)
	while capture.get_frames_available()<required and Time.get_ticks_msec()<deadline:
		await process_frame
	_check(capture.get_frames_available()>=required,"Captura de la mezcla")
	var frames=capture.get_buffer(capture.get_frames_available())
	var peak=0.0
	for pair in frames:peak=maxf(peak,maxf(absf(pair.x),absf(pair.y)))
	print("Pico de 16 disparos simultáneos ",peak)
	_check(peak>0.1 and peak<.9,"Mezcla de ráfagas sin saturación")
	_stop()
	await create_timer(.68).timeout
	_check(mixer._beds.game.playing and not mixer._beds.menu.playing,"Transición del ambiente")
	mixer.shutdown()
	mixer.shutdown()
	_check(_active()==0 and AudioServer.bus_count==buses,"Limpieza de recursos")
	mixer.queue_free()
	await create_timer(.18).timeout
	print("Audio: ",checks," comprobaciones, ",failures," fallos.")
	quit(int(failures>0))


