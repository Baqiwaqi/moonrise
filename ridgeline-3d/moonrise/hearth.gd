extends RefCounted
const ROAD=-3
const MAT=Vector2(-15.61,42.92)
var active=false
var settled=0.
var at=0.
var sun=0.
var goal=0.
var original_heading=0.
var last_sun=-1.
var began=0.

func clear(g):
	active=false
	settled=0.
	at=0.
	sun=0.
	goal=0.
	last_sun=-1.
	if g.winter.env: light(g)

func near(g):
	return g.phase=="trail" and g.hiker.position.distance_to(g.waypoints.fire)<5.22

func going(g):
	return g.trails.touring and g.trails.destination==ROAD

func toggle(g):
	if active:
		leave(g)
	elif going(g):
		g.trails.stop()
	else:
		g.trails.stop()
		g.follow.clear()
		g.trails.destination=ROAD
		g.trails.touring=g.trails.plan(Vector2(g.hiker.position.x,-g.hiker.position.z),MAT)
		g.look_until=g.clock

func leave(g):
	active=false
	g.look_until=g.clock+1.
	g.hiker.walk(g.clock,0.,0.)
	g.moving=0.
	g.velocity=Vector3.ZERO

func arrive(g):
	var p=g.hiker.position
	if not going(g) or Vector2(p.x,-p.z).distance_to(MAT)>1.04: return
	g.trails.stop()
	g.guided=false
	g.velocity=Vector3.ZERO
	g.moving=0.
	active=true
	began=g.clock
	at=0.
	original_heading=g.hiker.rotation.y
	goal=1.-goal
	g.look_until=g.clock
	for i in 4: g.sounds.tone([196.,293.66,392.,493.88][i],1.45,.42*i)

func kneel(g,dt):
	at=g.clock-began
	var h=g.hiker
	var f=smoothstep(0.,1.02,at)
	h.rotation.y=lerp_angle(original_heading,1.96,smoothstep(0.,.78,at))
	if g.clock>g.look_until and not g.dragging and at<3.3:
		g.yaw=lerp_angle(g.yaw,2.14,1.-exp(-dt*2.15))
		g.pitch=lerpf(g.pitch,.041 if g.eyes else .067,1.-exp(-dt*2.45))
	var boots=[]
	var hands=[]
	for s in [-1,1]:
		var foot=Vector3(s*.14,0,lerpf(0.,.324 if s==1 else -.316,f))
		var sample=h.transform*foot
		foot.y=g.walking_height(sample.x,-sample.z)-h.position.y+.006
		boots.append(foot)
		var reach=Vector3(s*.139,.769+.024*sin(g.clock*2.+s),-.48)
		hands.append(Vector3(s*.31,.75,-.088).lerp(reach,f))
	h.pose(Vector3(0,.89-.44*f,0),boots,hands,0.,false,.012*sin(g.clock*2.2),true)
	h.chest.rotation.x=-.08-.13*f
	h.head.rotation.y=sin(g.clock*.72)*.11

func tick(g,dt):
	settled=move_toward(settled,1. if active else 0.,dt*1.02)
	sun=move_toward(sun,goal,dt/9.6)
	if sun!=last_sun: light(g)

func light(g):
	last_sun=sun
	var d=smoothstep(.0,1.,sun)
	var env=g.winter.env
	var source=g.landscape.lightsource
	env.sky.sky_material.set_shader_parameter("daybreak",d)
	env.ambient_light_color=Color("7993dd").lerp(Color("acacd3"),d)
	env.ambient_light_energy=lerpf(.61,.51,d)
	env.fog_light_color=Color("988de5").lerp(Color("ffbe9d"),d)
	source.light_color=Color("ffceb5").lerp(Color("ffbc7f"),d)
	source.light_energy=.45+.21*d
	source.look_at(Vector3(1.,lerpf(-.92,-.43,d),lerpf(-.42,-.75,d)))
	g.paper.set_shader_parameter("daybreak",d)
