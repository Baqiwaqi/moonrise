extends RefCounted

# Intervals above D. Leave space between the phrases for steps, wind and water.
const HARMONY=[[0,7,14],[-3,4,12],[-7,0,9],[-5,2,7],[0,7,16],[-3,4,14],[-7,0,9],[-5,2,12]]
const AIR=[[19,21,26,0,23,21],[16,19,21,0,0,0],[14,16,19,21,19,16],[14,0,12,0,0,0],
	[19,21,26,28,30,26],[23,21,19,0,16,19],[16,0,14,12,9,0],[14,0,19,0,0,0]]
var voices=[]
var velvet
var pluck
var enabled=true
var cursor=0
var beat=0
var remaining=.7

func instrument(bell):
	var clip=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=16000
	clip.stereo=true
	var data=PackedByteArray()
	var n=clip.mix_rate*(4 if bell else 7)
	data.resize(n*4)
	for i in n:
		var t=float(i)/clip.mix_rate
		var phase=TAU*(440. if bell else 146.8324)*t
		var env=smoothstep(0.,.019 if bell else .89,t)*exp(-t*(1.67 if bell else .319))
		env*=1.-smoothstep(.72,1.,float(i)/n)
		var core=sin(phase)+.23*sin(phase*2.002)
		if bell: core+=exp(-t*3.)*(.29*sin(phase*3.017)+.18*sin(phase*5.018))
		else: core+=.13*sin(3.*phase)*sin(2.1*t)
		for ch in 2:
			var side=phase*(.9986 if ch else 1.0014)
			var sample=(core+.47*sin(side)+.19*sin(side*.5))*env
			data.encode_s16(i*4+ch*2,int(sample*6900.))
	clip.data=data
	return clip

func build(g):
	velvet=instrument(false)
	pluck=instrument(true)
	for i in 12:
		var voice=AudioStreamPlayer.new()
		g.sounds.add_child(voice)
		voices.append(voice)

func pause(muted):
	for v in voices: v.stream_paused=muted or not enabled

func note(semitone,bell,gain):
	var voice=voices[cursor]
	cursor=(cursor+1)%voices.size()
	voice.stream=pluck if bell else velvet
	voice.volume_db=gain
	voice.pitch_scale=pow(2.,(semitone-(19 if bell else 0))/12.)
	voice.play()

func tick(g,dt):
	if not enabled or g.sounds.muted: return
	remaining-=dt
	if remaining>0.: return
	var flying=g.phase in ["flight","trial"]
	var bloom=g.wild.awake and g.clock-g.wild.found_at<9.
	var warm=g.hearth.active or g.hearth.sun>.54
	var pulse=.43 if flying else (.81 if g.hearth.active else .66)
	remaining+=pulse
	var bar=beat/8
	var slot=beat%8
	var lift=3. if flying or bloom else (1. if warm else -2.)
	if slot==0:
		for i in 3: note(HARMONY[bar][i],false,-15.-i*2.+lift)
	if slot<6 and (bar%2==0 or g.wild.awake or warm or flying):
		var melody=AIR[bar][slot]
		if melody>0: note(melody,true,-16.+lift)
	if (flying or warm or bloom) and slot%2==1:
		note(HARMONY[bar][(slot/2)%3]+12,true,-22.+lift)
	beat=(beat+1)%64
