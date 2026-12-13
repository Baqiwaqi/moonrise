extends RefCounted

const Spirit=preload("res://moonrise/spirit.gd")
const Route=preload("res://route.gd")
var surface
var lights
var fish=PackedVector4Array()
var watching=false
var blend=0.
var began=0.

func build(g,road):
	for item in g.landscape.get_children():
		if item is MeshInstance3D and item.mesh is PlaneMesh and is_equal_approx(item.position.y,Route.WATER):
			surface=item.material_override
			surface.shader=preload("res://moonrise/water.gdshader")
			surface.set_shader_parameter("valley",preload("res://art/valley.webp"))
	fish.resize(5)
	var points=[]
	for i in 48:
		points.append([Vector3(-24,1,-28),.01,Color("ffde89") if i%4==0 else Color("8affe4")])
	lights=Spirit.halos(road,points,1.3)
	# Snow catches on the mooring posts. Leave the far end of the pier clear.
	road.start_batch()
	for i in 3:
		for side in [-1,1]:
			var p=Vector3(g.Scenery.TIP+.26+i*2.35,g.Scenery.DECK+.53,-28.+side*(g.Scenery.HALF-.085))
			road.plank(p,Vector3(.227,.076,.23),Color("e7faff"))
			if i!=2: continue
			road.plank(p+Vector3.UP*.17,Vector3(.24,.32,.24),Color("472b39"))
			road.glow_box(p+Vector3.UP*.31,Vector3(.225,.32,.23),Color("ffda81"))
			road.plank(p+Vector3.UP*.49,Vector3(.31,.073,.31),Color("583242"))
			road.plank(p+Vector3.UP*.555,Vector3(.32,.08,.32),Color("e0f3ff"))
			road.trail_lights.append(p+Vector3.UP*.27)
			Spirit.halos(road,[[p+Vector3.UP*.3,1.92,Color("ff972d99")]])
	road.finish_batch("Winter moorings")
	animate(g)

func near(g):
	var p=g.hiker.position
	return g.phase=="trail" and g.town.mode<0 and p.x< -13.6 and g.on_pier(p.x,-p.z)

func toggle(g):
	if not near(g): return
	watching=not watching
	if not watching: return
	g.trails.stop()
	g.town.thread.clear()
	g.follow.clear()
	g.velocity=Vector3.ZERO
	g.guided=false
	g.moving=0.
	g.look_until=g.clock
	began=g.clock

func clear():
	watching=false
	blend=0.

func frame(g,dt):
	if not near(g):
		clear()
		return
	if watching and (g.velocity.length_squared()>.01 or g.guided or g.dragging or g.look_until>g.clock):
		watching=false
	blend=move_toward(blend,1. if watching else 0.,dt*(.53 if watching else 1.65))
	if blend<=0.: return
	var t=g.clock-began
	var f=smoothstep(0.,1.,blend)
	if watching:
		g.hiker.rotation.y=lerp_angle(g.hiker.rotation.y,1.23,1.-exp(-dt*3.1))
	# Keep the hiker at the left of the frame and the waterfall to the right.
	var p=g.hiker.position
	var eye=p+Vector3(3.82,2.13+.056*sin(t*.4),-.22)
	if g.eyes: eye=p+Vector3.UP*1.6
	var target=Vector3(-24.,2.48+.18*sin(.24*t),-33.12+.55*cos(t*.18))
	var shot=Transform3D(Basis.IDENTITY,eye).looking_at(target)
	g.camera.global_transform=g.camera.global_transform.interpolate_with(shot,f)
	g.camera.fov=lerpf(g.camera.fov,58.,f)

func position(t,i):
	var a=t*(.22+.017*i)+i*1.89
	return Vector2(-23.3+(3.3+.25*i)*cos(a)+.54*sin(3.*a),-28.8+3.46*sin(2.*a+i*.45)+.31*cos(a*3.))

func animate(g):
	var t=g.clock
	surface.set_shader_parameter("daybreak",smoothstep(0.,1.,g.hearth.sun))
	if g.hiker.position.distance_squared_to(Vector3(-24,1,-28))>2601.:
		lights.visible_instance_count=0
		return
	lights.visible_instance_count=-1
	for i in fish.size():
		var p=position(t,i)
		var heading=(position(t+.05,i)-position(t-.05,i)).normalized()
		fish[i]=Vector4(p.x,p.y,heading.x,heading.y)
	surface.set_shader_parameter("shoal",fish)
	surface.set_shader_parameter("time",t)
	for i in lights.instance_count:
		var a=i*2.4+t*(.21+.047*sin(i))
		var p=Vector3(-24.+cos(a)*(3.+3.28*sin(i*7.)),1.08,-28.+sin(a)*6.24)
		var ebb=.5+.5*sin(.79*t+i*5.7)
		p.y+=ebb*ebb*(.56+1.23*blend)+.17*sin(3.*a)
		var r=(.18+.45*ebb*ebb)*(.94-.41*g.hearth.sun)
		# Let the will-o'-the-wisps part around faces and the lap markers.
		if g.phase=="skate":
			var rink=g.story.rink
			var distance=p.distance_squared_to(g.hiker.position+Vector3.UP)
			for person in rink.people:
				distance=minf(distance,p.distance_squared_to(person.position+Vector3.UP))
			r*=lerpf(.18,1.,smoothstep(.85,3.8,distance))
			if rink.racing: r*=.59
		lights.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r),p))
