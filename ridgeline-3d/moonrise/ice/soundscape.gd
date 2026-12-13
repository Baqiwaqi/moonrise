extends Node

# The ice has a continuous contact sound. Load, carving and a sideways
# stop change its intensity, without restarting a sample at each stride.
var edge=AudioStreamPlayer.new()
var pick=AudioStreamPlayer.new()
var gain=0.
var pitches=[.98,1.055,.94,1.02]
var impacts=[]

func _ready():
	add_child(edge)
	add_child(pick)
	var noise=RandomNumberGenerator.new()
	noise.seed=61027
	edge.stream=texture_clip(noise,1.32,true)
	for k in 2: impacts.append(texture_clip(noise,.38,false))

func texture_clip(noise,seconds,loop):
	var sound=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=22050
	var frames=roundi(seconds*sound.mix_rate)
	var data=PackedByteArray()
	data.resize(frames*2)
	var deep=0.
	var frost=0.
	var grit=0.
	var ring=noise.randf_range(783.,924.)
	for i in frames:
		var t=float(i)/sound.mix_rate
		var n=noise.randf_range(-1.,1.)
		deep+=.042*(n-deep)
		frost+=.32*(n-frost)
		grit+=.73*(n-grit)
		var sample=0.
		if loop:
			var a=TAU*i/frames
			var grain=.71+.11*cos(9.*a)+.1*sin(17.*a)+.08*cos(31.*a)
			sample=(.18*(frost-deep)+.094*(grit-frost))*grain
		else:
			var crack=(.66*frost+.17*grit)*exp(-72.*t)
			var body=.21*sin(TAU*139.*t+1.91*sin(121.*t))*exp(-26.*t)
			var tail=sin(TAU*ring*t)+.47*sin(TAU*ring*1.613*t)
			sample=(crack+body+.067*tail*exp(-16.*t)+.05*frost*exp(-10.*t))*minf(1.,t*790.)
		data.encode_s16(i*2,roundi(clampf(sample,-.999,.999)*32767.))
	if loop:
		sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
		sound.loop_end=frames
	sound.data=data
	return sound

func quiet(paused):
	edge.stream_paused=paused
	pick.stream_paused=paused

func stop():
	edge.stop()
	pick.stop()
	gain=0.

func glide(g,dt,speed,cycle,carve,drive,braking):
	var push=pow(absf(sin(cycle)),3.)*drive
	var pressure=.205+.21*push+.27*absf(carve)
	pressure=lerpf(pressure,1.44,braking)
	var target=pressure*smoothstep(.04,4.7,speed) if not g.sounds.muted else 0.
	gain=lerpf(gain,target,1.-exp(-dt*17.))
	if g.sounds.muted or gain<.003:
		edge.stop()
		return
	edge.pitch_scale=.72+.074*speed+.048*push+.15*braking
	edge.volume_db=linear_to_db(gain)
	if not edge.playing: edge.play()

func impact(g,side,clean,count):
	if g.sounds.muted: return
	pick.stream=impacts[int(side>0)]
	pick.pitch_scale=pitches[count%4]*(1. if clean else .83)
	pick.volume_db=-3. if clean else -6.
	pick.play()
	if clean: g.sounds.tone([392.,440.,523.25,587.33,659.25,784.][mini(count,5)],.32)
