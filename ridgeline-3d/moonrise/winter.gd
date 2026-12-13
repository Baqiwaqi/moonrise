extends RefCounted
var tracks=PackedVector4Array()
var index=0
var track_count=0
var env
var ground

func build(game):
	var land=game.landscape
	ground=land.ground_mat
	ground.shader=preload("res://moonrise/powder.gdshader")
	ground.set_shader_parameter("soil",preload("res://art/soil.png"))
	ground.set_shader_parameter("stone",land.ROCK)
	land.rock_mat.shader=preload("res://moonrise/frost.gdshader")
	land.rock_mat.set_shader_parameter("stone",land.ROCK)
	land.plant_mat.shader=preload("res://moonrise/pines.gdshader")
	land.plant_mat.set_shader_parameter("atlas",preload("res://art/flora.png"))
	for item in land.get_children():
		if item is WorldEnvironment: env=item.environment
	var sky=env.sky.sky_material
	sky.shader=preload("res://moonrise/sky.gdshader")
	sky.set_shader_parameter("valley",preload("res://art/valley.webp"))
	sky.set_shader_parameter("distance_view",preload("res://art/trail.webp"))
	env.ambient_light_color=Color("7993dd")
	env.ambient_light_energy=.61
	env.fog_light_color=Color("988de5")
	land.lightsource.light_color=Color("ffceb5")
	land.lightsource.light_energy=.45
	# Reuse the world-space particle field for windblown snow.
	var dots=game.air.motes.multimesh
	game.air.pollen.shader=preload("res://moonrise/snow.gdshader")
	dots.instance_count=4200
	var rng=RandomNumberGenerator.new()
	rng.seed=907
	for i in dots.instance_count:
		dots.set_instance_transform(i,Transform3D.IDENTITY)
		dots.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var h=game.hiker
	h.part(h.head,"round","c23124",Vector3(0,.239,0),Vector3(.357,.314,.366))
	h.part(h.head,"limb","ff6231",Vector3(0,.195,0),Vector3(.368,.079,.38))
	h.part(h.head,"round","fff5ce",Vector3(0,.412,.035),Vector3(.132,.129,.132))
	clear()

func clear():
	if not ground: return
	index=0
	track_count=0
	ground.set_shader_parameter("track_bounds",Vector4(1.,1.,-1.,-1.))
	tracks.resize(24)
	tracks.fill(Vector4(900.,900.,0.,1.))
	ground.set_shader_parameter("prints",tracks)
	env.fog_density=.0073
	env.sky.sky_material.set_shader_parameter("altitude",0.)

func stamp(boot,forward,depth=1.):
	tracks[index]=Vector4(boot.x,boot.z,forward.x*depth,forward.z*depth)
	index=(index+1)%tracks.size()
	track_count=mini(track_count+1,tracks.size())
	# Only shade the small patch containing the last two dozen prints.
	var area=Rect2(Vector2(boot.x,boot.z),Vector2.ZERO)
	for k in track_count: area=area.expand(Vector2(tracks[k].x,tracks[k].y))
	area=area.grow(.27)
	ground.set_shader_parameter("track_bounds",Vector4(area.position.x,area.position.y,area.end.x,area.end.y))
	ground.set_shader_parameter("prints",tracks)

func height(f):
	env.fog_density=lerpf(.0073,.021,f)
	env.sky.sky_material.set_shader_parameter("altitude",f)
