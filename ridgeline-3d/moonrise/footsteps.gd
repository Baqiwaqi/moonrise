extends RefCounted

enum { PACKED, POWDER, TIMBER, COBBLES }
const RATE=22050

# Short, seeded recordings assembled once. Every step has two contacts
# (heel and sole), with a different settling sound under the boot.
static func make(surface:int,variation:int):
	var rng=RandomNumberGenerator.new()
	rng.seed=74316+variation*31+surface*1321
	var clip=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=RATE
	var seconds=[.243,.338,.294,.18][surface]
	var frames=roundi(RATE*seconds)
	var data=PackedByteArray()
	data.resize(frames*2)
	var deep=0.
	var soft=0.
	var grit=0.
	var strain=0.
	var cracks=0.
	var touch=rng.randf_range(.047,.079)
	var thump=rng.randf_range(89.,121.)
	var board=[131.,114.,142.,125.][variation]
	var powder=surface==POWDER
	for i in frames:
		var t=float(i)/RATE
		var noise=rng.randf_range(-1.,1.)
		deep+=.043*(noise-deep)
		soft+=.224*(noise-soft)
		grit+=.72*(noise-grit)
		var heel=minf(1.,t*348.)*exp(-40.*t)
		var dt=maxf(0.,t-touch)
		var toe=minf(1.,dt*193.)*exp(-36.*dt)
		var impact=heel+.55*toe
		var sole=sin(TAU*thump*t+.66*sin(74.*t))
		var sample=(.48*deep+.135*sole)*impact
		match surface:
			TIMBER:
				# Quick hollow knock and the lower vibration of the boards.
				var a=TAU*board*t
				var ring=.088*sin(a)+.045*sin(2.42*a)+.019*sin(5.18*a)
				sample+=ring*minf(1.,t*693.)*exp(-18.*t)
				sample+=(.19*(soft-deep)+.094*(grit-soft))*impact
				sample+=.041*sin(TAU*dt*board*1.48)*toe
			COBBLES:
				sample+=impact*(.23*soft+.115*grit)
				sample+=.054*sin(t*TAU*(407.+variation*18.))*impact*impact
			_:
				# Clumps of individual snow crystals fracture, then settle.
				strain=lerpf(strain,rng.randf_range(-1.,1.),.014)
				if rng.randf()<.036: cracks=rng.randf_range(.28,1.)
				cracks*=.944
				var compression=smoothstep(.0,.032,t)*exp(-t*(8.4 if powder else 14.))
				var grains=(.66+absf(strain)*3.2+cracks)*compression
				var texture=.132*soft+.058*(grit-soft) if powder else .109*soft+.136*(grit-soft)
				sample+=texture*grains+.099*grit*impact
				if powder:
					sample+=.216*deep*smoothstep(.01,.08,t)*exp(-6.9*t)
		sample*=1.-smoothstep(seconds-.042,seconds,t)
		data.encode_s16(i*2,roundi(clampf(sample,-.94,.94)*32767.))
	clip.data=data
	return clip
