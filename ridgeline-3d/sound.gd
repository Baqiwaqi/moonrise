extends Node
var falls=AudioStreamPlayer3D.new()
var wind=AudioStreamPlayer.new()
var rng=RandomNumberGenerator.new()
var muted=false
var steps=[]
var footprint=AudioStreamPlayer.new()
var foot_index=0

func wave(length:float,hz:float,background=false):
	var clip=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=22050
	var frames=int(length*clip.mix_rate)
	var data=PackedByteArray()
	data.resize(frames*2)
	var prev=0.
	for i in frames:
		var t=float(i)/clip.mix_rate
		var amp=minf(1.,t*55.)*exp(-5.*t/length)
		var sample=0.
		if hz>0:
			sample=(sin(t*TAU*hz)+.15*sin(t*TAU*hz*2.))*amp*.128
		else:
			prev=lerpf(prev,rng.randf_range(-1.,1.),.048 if background else .24)
			sample=prev*(.14+.06*sin(TAU*t/length) if background else amp*.38)
		data.encode_s16(i*2,int(sample*32767.))
	clip.data=data
	if background:
		clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
		clip.loop_end=frames
	return clip

func stream_noise():
	# Overlapping bands of low rumble and finer foam, with a slow surge.
	var clip=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=22050
	clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	clip.loop_end=44100
	var data=PackedByteArray()
	data.resize(clip.loop_end*2)
	var deep=0.
	var froth=0.
	for i in clip.loop_end:
		var sample=rng.randf_range(-1.,1.)
		deep=lerpf(deep,sample,.044)
		froth=lerpf(froth,sample,.46)
		var t=TAU*i/clip.loop_end
		var amp=deep*.61+froth*(.15+.018*sin(3.*t)+.009*cos(7.*t))
		data.encode_s16(i*2,int(amp*32767.))
	clip.data=data
	return clip

func build():
	wind.stream=wave(4.,0.,true)
	add_child(wind)
	wind.play()
	falls.position=preload("res://route.gd").FALLS+Vector3.UP*2.
	falls.stream=stream_noise()
	falls.unit_size=16.
	falls.max_distance=56.
	falls.volume_db=1.
	add_child(falls)
	falls.play()
	add_child(footprint)
	footprint.max_polyphony=3
	for i in 4: steps.append(wave(.14+.012*i,0.))

func tone(hz,length,delay=0.):
	if muted: return
	if delay>0: await get_tree().create_timer(delay).timeout
	if muted: return
	var sound=AudioStreamPlayer.new()
	sound.stream=wave(length,hz)
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()

func step():
	if muted: return
	foot_index=(foot_index+1)%steps.size()
	footprint.stream=steps[foot_index]
	footprint.pitch_scale=rng.randf_range(.92,1.08)
	footprint.play()

func toggle():
	muted=not muted
	wind.stream_paused=muted
	# 3D playback is queued until the next physics tick. Stop also
	# cancels a pending start if M is pressed during scene setup.
	if muted:
		falls.stop()
	else:
		falls.play()
		tone(740,.2)

func _exit_tree():
	falls.stop()
	falls.stream=null
	wind.stop()
	wind.stream=null

func grip(precise,streak):
	if muted: return
	footprint.stream=steps[0]
	footprint.pitch_scale=1.53
	footprint.play()
	if precise:
		var notes=[392.,440.,523.25,587.33,659.25,784.]
		tone(notes[clampi(streak-1,0,notes.size()-1)],.28)
	else: tone(294.,.13)

func scrape():
	if muted: return
	footprint.stream=steps[3]
	footprint.pitch_scale=.62
	footprint.play()
	tone(147,.23)
