extends "res://scenery.gd"
const Spirit=preload("res://moonrise/spirit.gd")
const GOLD=Color("ffbb56")
const BLUE=Color("71f7ef")
var lanterns=[]
var pools=[]
var flame=ShaderMaterial.new()
var singing=[]
var snow_star=Node3D.new()
var heart
var shine=0.
var lodge_light
var lake=preload("res://moonrise/mirrorwater.gd").new()
var fire_audio=AudioStreamPlayer3D.new()
var ring_audio=AudioStreamPlayer3D.new()
var smoke=CPUParticles3D.new()
var coals=CPUParticles3D.new()
var breath=CPUParticles3D.new()
var next_breath=1.
var environment
var fire=Vector3(-17.5,4.,-42.4)

var trail_lights=[]
var wind=0.

func _ready():
	pass

func light_at(p,color,energy,radius):
	var lamp=OmniLight3D.new()
	lamp.light_color=color
	lamp.light_energy=energy
	lamp.omni_range=radius
	lamp.light_specular=0.
	add_child(lamp)
	lamp.position=p
	return lamp

func glow_box(p,size,col):
	var part=MeshInstance3D.new()
	var shape=BoxMesh.new()
	shape.size=size
	part.mesh=shape
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=col
	part.material_override=mat
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	part.position=p
	return part

func block(land,p,r,h):
	land.obstacles.append(Vector3(p.x,r,p.z))
	land.spurs.append(Vector4(p.x,p.z,r,p.y+h))

func lantern(land,p):
	var wood=Color("593934")
	var iron=Color("342837")
	plank(p+Vector3.UP*.66,Vector3(.138,1.64,.138),wood)
	plank(p+Vector3.UP*1.52,Vector3(.36,.085,.36),iron)
	plank(p+Vector3.UP*1.95,Vector3(.42,.095,.42),iron)
	plank(p+Vector3.UP*2.03,Vector3(.38,.09,.38),Color("e0edff"))
	plank(p+Vector3.UP*2.11,Vector3(.23,.095,.23),Color("c2d6fd"))
	var center=p+Vector3.UP*1.735
	for s in [-.125,.125]:
		for z in [-.125,.125]: plank(center+Vector3(s,0,z),Vector3(.036,.4,.036),iron)
	glow_box(center,Vector3(.247,.385,.247),Color("ffe7a2"))
	trail_lights.append(center)
	lanterns.append([center,2.4,Color("ff9e387a")])
	block(land,p,.38,1.95)

func build(g):
	var land=g.landscape
	environment=g.winter.env
	lake.build(g,self)
	rng.seed=40122
	start_batch()
	for i in [8.,14.,21.,30.,34.,40.,52.,60.,65.,76.,79.,91.,95.,101.,108.,116.,123.,129.]:
		var x=Route.path_x(Route.WEST,i)+(1.46 if int(i)%3 else -1.6)
		if i==30.: x=-6.44 # Clear the sightline down the pier.
		var p=Vector3(x,Route.ground(x,i,Route.band(i)),-i)
		lantern(land,p)
	for i in 3: pools.append(light_at(Vector3.ZERO,GOLD,1.2,4.7))
	cabin(land)
	stone_circle(land)
	finish_batch("Lantern road")
	Spirit.halos(self,lanterns)
	soundscape(fire_audio,fire+Vector3.UP*.4,false)
	soundscape(ring_audio,heart,true)
	land.obstacles.append(Vector3(fire.x,.93,fire.z))
	g.nearby.clear()
	g.index_obstacles()

func cabin(land):
	var snow=Color("c7dffe")
	var night=Color("34233b")
	var anchor=Vector3(-17.,4.,-47.)
	# Glazed side windows, log trim and snowy sills.
	for side in [-1,1]:
		var sill=anchor+Vector3(2.68*side,1.78,0.)
		glow_box(sill,Vector3(.034,1.02,1.31),Color("ffbb57"))
		for i in [-1,0,1]:
			var width=.058 if not i else .12
			plank(sill+Vector3(0,i*.55,0),Vector3(.12,width,1.48),night)
			plank(sill+Vector3(0,0,i*.687),Vector3(.14,1.19,width),night)
		plank(sill+Vector3.DOWN*.64,Vector3(.38,.095,1.65),snow)
		lanterns.append([sill,3.8,Color("ff902e81")])
		# A draped strand of spruce over the door, with candlelight in the tips.
		for i in 23:
			var u=float(i)/22.
			var end=anchor+Vector3(side*(.06+u*2.52),3.16-.37*sin(PI*u)-.14*u,2.25)
			var sprig=Color("225649") if i%2 else Color("337052")
			plank(end,Vector3(.184,.106,.133),sprig,side*.35)
			for k in [-1,1]:
				var tip=end+Vector3(.047*side,-.13+.054*sin(3.2*i),k*.113)
				triangle(end+Vector3.LEFT*.112,end+Vector3.RIGHT*.11,tip,sprig.lightened(.11))
			if i%4==1:
				var bulb=end+Vector3(0,-.116,.097)
				glow_box(bulb,Vector3.ONE*.083,Color("ffeb97"))
				lanterns.append([bulb,.89,Color("ff972faa")])
			elif i%2==0:
				plank(end+Vector3(.04,.04,.087),Vector3.ONE*.083,Color("b71932"),.69)
	# Two slabs of drifted snow and a wooden ridge beam over the old hut.
	for s in [-1,1]:
		var gable=anchor+Vector3(1.48*s,3.8,0.)
		var panel=MeshInstance3D.new()
		panel.mesh=BoxMesh.new()
		panel.mesh.size=Vector3(3.64,.255,5.15)
		var mat=StandardMaterial3D.new()
		mat.albedo_color=snow
		panel.material_override=mat
		add_child(panel)
		panel.position=gable
		panel.rotation.z=-s*.525
		var glass=anchor+Vector3(s*1.52,1.78,2.147)
		glow_box(glass,Vector3(.99,.97,.033),Color("ffbf5b"))
		plank(glass+Vector3.BACK*.034,Vector3(.067,1.,.057),night)
		plank(glass+Vector3.BACK*.034,Vector3(1.,.064,.057),night)
		plank(glass+Vector3.DOWN*.551,Vector3(1.4,.136,.37),snow)
		lanterns.append([glass,4.6,Color("ff962791")])
		light_at(glass+Vector3.BACK*.52,GOLD,.95,3.6)
	plank(anchor+Vector3.UP*4.74,Vector3(.28,.14,5.21),snow)
	for s in [-1,1]:
		plank(anchor+Vector3(.55*s,1.12,2.16),Vector3(.12,2.23,.15),night)
		plank(anchor+Vector3(2.48*s,1.58,2.1),Vector3(.205,3.2,.22),Color("522628"))
		for i in 9:
			plank(anchor+Vector3(2.57*s,1.01+i*.232,2.08),Vector3(.23,.195,.34),Color("844528") if i%2 else Color("a05a35"))
	plank(anchor+Vector3(0,2.23,2.22),Vector3(1.46,.18,.28),night)
	plank(anchor+Vector3(0,2.36,2.22),Vector3(1.46,.1,.28),snow)
	plank(anchor+Vector3(0,2.95,2.063),Vector3(5.41,.2,.17),Color("572735"))
	for i in 4: plank(anchor+Vector3(.2*i-.3,1.06,2.18),Vector3(.186,2.06,.062),Color("663626"))
	glow_box(anchor+Vector3(.32,1.,2.23),Vector3(.083,.088,.08),GOLD)
	for i in 2:
		plank(anchor+Vector3(0,.086+i*.151,2.65-i*.34),Vector3(1.84,.17,.42),Color("603835"))
		plank(anchor+Vector3(0,.183+i*.151,2.65-i*.34),Vector3(1.78,.057,.4),snow)
	for j in 17:
		var a=TAU*j/17.
		plank(fire+Vector3(.74*cos(a),.13,.74*sin(a)),Vector3(.29,rng.randf_range(.24,.41),.32),Color("625869"),-a)
	for i in 5:
		plank(fire+Vector3.UP*(.16+.065*i),Vector3(.17,.18,1.18),Color("6d3021"),i*1.14)
	var blaze=MeshInstance3D.new()
	blaze.mesh=QuadMesh.new()
	blaze.mesh.size=Vector2(1.47,1.56)
	blaze.position=fire+Vector3.UP*1.02
	flame.shader=preload("res://moonrise/flame.gdshader")
	blaze.material_override=flame
	blaze.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blaze)
	lodge_light=light_at(fire+Vector3.UP*1.24,Color("ff932d"),3.45,7.)
	lanterns.append([fire+Vector3.UP*.98,5.,Color("ff8133b1")])
	vapor(smoke,anchor+Vector3(-1.28,4.74,-1.05),false)
	vapor(coals,fire+Vector3.UP*.79,true)
	vapor(breath,Vector3.ZERO,false)
	breath.emitting=false
	breath.one_shot=true
	breath.explosiveness=.74
	breath.lifetime=.91
	breath.amount=10
	breath.mesh.size=Vector2(.44,.36)
	breath.initial_velocity_min=.43
	breath.initial_velocity_max=.84
	breath.color_ramp.colors=PackedColorArray([Color("d4e4ff00"),Color("e1f2ff24"),Color("bedaff00")])
	breath.color_ramp.offsets=PackedFloat32Array([0.,.28,1.])
	block(land,anchor,2.63,4.5)

func vapor(system,p,ember):
	system.lifetime=1.84 if ember else 4.7
	system.amount=40 if ember else 29
	system.gravity=Vector3(.12,.22,0)
	system.direction=Vector3.UP
	system.spread=24.
	system.initial_velocity_min=.69
	system.initial_velocity_max=1.32
	system.scale_amount_min=.5
	system.scale_amount_max=1.42
	system.color_ramp=Gradient.new()
	system.color_ramp.colors=PackedColorArray([Color("ffdb6c"),Color("ff802800")]) if ember else PackedColorArray([Color("c4d6ff60"),Color("c9dbff00")])
	var shape=SphereMesh.new()
	shape.radial_segments=6
	shape.rings=3
	shape.radius=.024 if ember else .39
	shape.height=shape.radius*2.2
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shape.material=mat
	if not ember:
		var cloud=QuadMesh.new()
		cloud.size=Vector2(1.7,1.7)
		cloud.material=ShaderMaterial.new()
		cloud.material.shader=preload("res://moonrise/mist.gdshader")
		system.mesh=cloud
	else: system.mesh=shape
	system.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(system)
	system.position=p

func stone_circle(land):
	# A gap towards the lodge and another along the mountain trail.
	var center=preload("res://moonrise/trails.gd").PLACES[2]
	var base=Route.ground(center.x,center.y,1)
	heart=Vector3(center.x,base+2.42,-center.y)
	for i in 12:
		if i in [0,1,6,7]: continue
		var a=TAU*i/12.-.26
		var x=center.x+sin(a)*5.47
		var d=center.y+cos(a)*5.47
		var p=Vector3(x,Route.ground(x,d,1)-.63,-d)
		var h=rng.randf_range(3.48,5.66)
		var n=Vector3(-sin(a),0,cos(a))
		var tangent=n.cross(Vector3.UP)
		var col=Color("4b4967").lightened(rng.randf_range(.01,.17))
		var last=[]
		for level in [Vector2(0.,1.02),Vector2(.23,.88),Vector2(.88,.74),Vector2(1.,.51),Vector2(1.047,.42)]:
			var top=[]
			for j in 7:
				var ang=TAU*j/7.
				top.append(p+Vector3.UP*h*level.x+(cos(ang)*tangent+sin(ang)*n)*level.y+n*.19*level.x)
			if not last.is_empty():
				for j in 7:
					var hue=Color("d4ecff") if level.x>1. else col.lightened(rng.randf_range(.0,.11))
					quad(last[j],last[(j+1)%7],top[(j+1)%7],top[j],hue)
			last=top
		for j in range(1,6): triangle(last[0],last[j],last[j+1],Color("edf7ff"))
		var rune=p+Vector3.UP*(h*.65)+n*.99
		for j in 4:
			var theta=PI*.5*j+PI*.25
			var bar=glow_box(rune+Vector3.UP*cos(theta)*.24+tangent*sin(theta)*.24,Vector3(.048,.36,.06),BLUE)
			bar.basis=Basis(tangent,Vector3.UP,-n).rotated(n,theta+PI*.5)
			singing.append(bar)
		lanterns.append([rune,2.9,Color("75e4ff62")])
		block(land,p,1.14,h)
	light_at(heart,BLUE,2.32,7.)
	add_child(snow_star)
	snow_star.position=heart
	for i in 6:
		var theta=i*PI/3.
		var dir=Vector3.UP.rotated(Vector3.BACK,theta)
		var ray=glow_box(dir*.41,Vector3(.045,.86,.04),Color("cafff9"))
		ray.reparent(snow_star,false)
		ray.rotation.z=theta
		for sign_ in [-1,1]:
			var angle=theta+.84*sign_
			var twig=glow_box(dir*.47+Vector3.UP.rotated(Vector3.BACK,angle)*.17,Vector3(.047,.35,.052),Color("59ffe6"))
			twig.reparent(snow_star,false)
			twig.rotation.z=angle
	Spirit.halos(snow_star,[[Vector3.ZERO,5.,Color("56ffe495")],[Vector3.ZERO,1.35,Color("b6ffff")]],.36)

func soundscape(player,point,ring):
	var clip=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=16000
	clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	clip.loop_end=64000
	var data=PackedByteArray()
	data.resize(clip.loop_end*2)
	var warm=0.
	var pop=0.
	for i in clip.loop_end:
		var t=float(i)/clip.mix_rate
		var sample=0.
		if ring:
			sample=(sin(TAU*196*t)+.38*sin(TAU*294*t)+.21*sin(TAU*494*t))*(.038+.024*sin(TAU*t*.5))
		else:
			if rng.randf()<.00049: pop=rng.randf_range(.06,.41)
			pop*=.966
			var noise=rng.randf_range(-1.,1.)
			warm=lerpf(warm,noise,.113)
			sample=.23*warm+noise*(.018+pop)
		data.encode_s16(i*2,int(sample*32767.))
	clip.data=data
	player.stream=clip
	player.max_distance=17.
	player.unit_size=4.
	add_child(player)
	player.position=point
	player.play()

func weather(g,dt):
	var t=g.clock
	var p=g.hiker.position
	var d=-p.z
	var altitude=smoothstep(12.,32.,p.y)
	var shelter=1.-smoothstep(2.,11.,p.distance_to(fire))
	var gust=smoothstep(.04,.91,sin(t*.31+.031*d)+.35*sin(t*.71))
	if t>next_breath and g.phase=="trail":
		next_breath=t+lerpf(4.3,2.,smoothstep(.3,4.7,g.velocity.length()))
		var forward=-g.camera.basis.z if g.eyes else -g.hiker.basis.z
		breath.position=g.camera.position+forward*.42-Vector3.UP*.146 if g.eyes else p+Vector3.UP*1.55+forward*.22
		breath.direction=forward+Vector3.UP*.2
		breath.initial_velocity_min=.52+g.velocity.length()*.55
		breath.initial_velocity_max=.87+g.velocity.length()
		breath.restart()
		breath.emitting=true
	wind=lerpf(wind,(.29+.27*altitude+.44*gust)*(1.-shelter),1.-exp(-dt*1.5))
	g.air.pollen.set_shader_parameter("breeze",wind)
	if g.phase!="flight":
		g.sounds.wind.volume_db=lerpf(-9.,3.,wind)
		environment.fog_density=.0065+.006*wind
	var close=[]
	var nearest=[]
	for point in trail_lights:
		var dist=point.distance_squared_to(p)
		if dist>144.: continue
		var index=close.bsearch(dist)
		close.insert(index,dist)
		nearest.insert(index,point)
	for i in pools.size():
		pools[i].visible=i<nearest.size()
		if pools[i].visible:
			pools[i].position=nearest[i]
			pools[i].light_energy=1.3*(1.-smoothstep(5.,12.,sqrt(close[i])))
	flame.set_shader_parameter("time",t)
	lodge_light.light_energy=3.45+.33*sin(8.*t)+.19*cos(18.*t)
	for audio in [fire_audio,ring_audio]:
		audio.stream_paused=g.sounds.muted
	shine=lerpf(shine,float(g.trails.found[2]),1.-exp(-dt*1.7))
	snow_star.position=heart+Vector3.UP*(.16*sin(t*1.32)+.28*shine)
	snow_star.rotation=Vector3(.07*sin(t),-.42+.36*sin(t*.4),t*.24)
	snow_star.scale=Vector3.ONE*(.36+.65*shine)
	for i in singing.size():
		singing[i].visible=shine*singing.size()>i or i%4==0
	lake.animate(g)

func stop_audio():
	for audio in [fire_audio,ring_audio]:
		audio.stop()
		audio.stream=null
