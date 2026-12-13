extends RefCounted

# Approach the speaker from the open side of their stall. The walk camera
# keeps its own orbit, zoom and first-person settings behind this shot.
const FRONT=[Vector3(.34,0,1),Vector3(-.55,0,1),Vector3(-.58,0,1),Vector3(-1,0,-.35)]
var start=Transform3D.IDENTITY
var portrait=Transform3D.IDENTITY
var start_fov=65.
var host
var home_yaw=0.
var actor_yaw=0.
var shown=true
var player_yaw=0.
var age=0.
var speaking=0.
var returning=0.
var departing
var last_yaw=0.
var occluded=false

func settle():
	if departing:
		departing.rotation.y=home_yaw
		departing=null
	returning=0.

func begin(g,who):
	settle()
	host=g.story.keeper if who==3 else g.town.square.hosts[who-4]
	start=g.camera.transform
	start_fov=g.camera.fov
	shown=g.hiker.visible
	player_yaw=g.hiker.rotation.y
	home_yaw=host.rotation.y
	var front=FRONT[who-3].normalized()
	var to_player=g.hiker.position-host.position
	to_player.y=0.
	var eye=host.position+front*2.08+Vector3.UP*(1.59*host.scale.y)
	var focus=host.position+Vector3.UP*(1.21*host.scale.y)
	portrait=Transform3D(Basis.IDENTITY,eye).looking_at(focus)
	var direction=front.lerp(to_player.normalized(),.27).normalized()
	actor_yaw=atan2(-direction.x,-direction.z)
	age=0.
	occluded=false
	speaking=0.
	returning=0.
	host.close=true
	host.greeting=g.clock
	g.moving=0.

func animate(g,dt):
	age+=dt
	speaking+=dt
	var amount=smoothstep(0.,.48,age)
	g.camera.transform=start.interpolate_with(portrait,amount)
	g.camera.fov=lerpf(start_fov,46.,amount)
	var across=host.position-g.hiker.position
	g.hiker.rotation.y=lerp_angle(player_yaw,atan2(-across.x,-across.z),amount)
	g.hiker.walk(g.clock+age,0.,0.)
	var rel=portrait.affine_inverse()*(g.hiker.position+Vector3.UP*1.5)
	occluded=amount>=.43 and rel.z>=-2.03 and absf(rel.x)<=.67
	g.hiker.visible=shown and not occluded
	host.rotation.y=lerp_angle(home_yaw,actor_yaw,amount)
	host.greet(g.clock+age,g.hiker.position,speaking)

func finish(g):
	if not host: return
	departing=host
	last_yaw=host.rotation.y
	host.greeting=g.clock-age
	host.greet(g.clock,g.hiker.position)
	g.hiker.rotation.y=player_yaw
	g.hiker.visible=shown
	portrait=g.camera.transform
	start_fov=g.camera.fov
	returning=.37
	host=null

func blend_back(g,dt):
	if returning<=0.: return
	if dt<=0. or g.phase!="trail":
		settle()
		return
	returning=maxf(0.,returning-dt)
	var weight=smoothstep(0.,.37,returning)
	g.camera.transform=g.camera.transform.interpolate_with(portrait,weight)
	g.camera.fov=lerpf(g.camera.fov,start_fov,weight)
	if weight>.43 and occluded: g.hiker.hide()
	departing.rotation.y=lerp_angle(home_yaw,last_yaw,weight)
	if returning==0.: settle()
