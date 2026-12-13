extends Node3D
const Route=preload("res://route.gd")
const FOX_TRAIL=-2
const START=Vector2(.94,-4.55)
const END=Vector2(25.2,38.7)
var fox=preload("res://moonrise/fox.gd").new()
var willow=preload("res://moonrise/willow.gd").new()
var feather=preload("res://moonrise/wings.gd").new()
var departure=Vector3.ZERO
var road=Curve3D.new()
var route_length=0.
var paw_ink=ShaderMaterial.new()
var offset=0.
var speed=0.
var awake=false
var found_at=-100.
var way_back=[]
var nearby=false
var last_band=0

func build(g):
	add_child(fox)
	fox.back.add_child(feather)
	feather.position=Vector3(0,.099,-.078)
	feather.visible=false
	add_child(willow)
	willow.build(g)

func lay_tracks(g):
	# The fox and guided walker use the same traversable corridor.
	var path=g.trails.grid.get_point_path(g.trails.nearest(START),g.trails.nearest(END))
	for i in path.size():
		var p=path[i]
		if i>0 and i<path.size()-1: p=(path[i-1]+2.*p+path[i+1])*.25
		road.add_point(Vector3(p.x,0,-p.y))
	road.bake_interval=.1
	route_length=road.get_baked_length()
	var field=MultiMeshInstance3D.new()
	var marks=MultiMesh.new()
	marks.transform_format=MultiMesh.TRANSFORM_3D
	marks.use_custom_data=true
	var quad=QuadMesh.new()
	quad.size=Vector2(.146,.173)
	paw_ink.shader=preload("res://moonrise/paws.gdshader")
	quad.material=paw_ink
	marks.mesh=quad
	marks.instance_count=int((route_length+4.)/.314)
	for i in marks.instance_count:
		var s=i*.314-4.
		var p=road.sample_baked(maxf(s,0.))
		if s<0.: p=p.lerp(Vector3(-.69,0,9.12),-s*.25)
		var front=(road.sample_baked(maxf(0.,s+.3))-p).normalized()
		p+=front.cross(Vector3.UP)*(.079 if i%2 else -.079)
		p.y=g.walking_height(p.x,-p.z)+.037
		var dx=g.walking_height(p.x+.09,-p.z)-g.walking_height(p.x-.09,-p.z)
		var dz=g.walking_height(p.x,-p.z-.09)-g.walking_height(p.x,-p.z+.09)
		var n=Vector3(-dx,.18,-dz).normalized()
		var right=front.cross(n).normalized()
		marks.set_instance_transform(i,Transform3D(Basis(right,n.cross(right),n),p))
		marks.set_instance_custom_data(i,Color(maxf(0.,s)/route_length,0,0))
	field.multimesh=marks
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(field)
	reset(g)

func reset(g):
	awake=false
	found_at=-100.
	way_back.clear()
	nearby=false
	offset=0.
	speed=0.
	last_band=0
	if route_length==0.: return
	nearby=true
	feather.visible=false
	fox.visible=true
	fox.position=road.sample_baked(0.)
	fox.position.y=g.walking_height(fox.position.x,-fox.position.z)
	fox.rotation=Vector3(0,2.89,0)
	fox.amount=0.
	fox.idle=2.
	fox.scale=Vector3.ONE
	fox.animate(g,0.,Vector3.ZERO,g.hiker.position-fox.position)
	willow.update_tree(g.clock,0.,false)
	paw_ink.set_shader_parameter("reached",0.)

func guiding(g):
	return g.trails.touring and g.trails.destination==FOX_TRAIL

func follow(g):
	g.follow.clear()
	if guiding(g):
		g.trails.stop()
		return
	g.trails.stop()
	var p=g.hiker.position
	g.trails.destination=FOX_TRAIL
	g.trails.touring=g.trails.plan(Vector2(p.x,-p.z),END)
	g.look_until=g.clock
	g.sounds.tone(784,.43)
	g.sounds.tone(987.77,.67,.15)

func lead(g,dt,player):
	var progress=road.get_closest_offset(player)
	var nearest=road.sample_baked(progress)
	var gap=nearest.distance_to(player)
	# Wait at bends. Only walk ahead when the hiker actually follows.
	var distance=player.distance_to(road.sample_baked(offset))
	nearby=not awake and (distance<7.2 or (gap<2.1 and progress>1.))
	if gap<2.2 or guiding(g):
		var aim=minf(route_length,progress+3.85)
		if not guiding(g) and progress<.08 and player.distance_to(nearest)>2.55: aim=0.
		var desired=clampf((aim-offset)*1.99,0.,5.46)
		speed=move_toward(speed,desired,dt*7.8)
	else:
		speed=move_toward(speed,0.,dt*9.)
	offset=minf(route_length,offset+speed*dt)
	paw_ink.set_shader_parameter("reached",offset/route_length)
	var p=road.sample_baked(offset,true)
	var dist=player.distance_to(Vector3(willow.CENTER.x,0,-willow.CENTER.y))
	if g.phase=="trail" and dist<9.46:
		awake=true
		found_at=g.clock
		nearby=false
		last_band=g.band
		if guiding(g): g.trails.stop()
		for i in 6: g.sounds.tone([293.66,440.,587.33,659.25,880.,1174.66][i],1.84,.216*i)
	return p

func accompany(g,dt,player):
	var p=Vector3(fox.position.x,0.,fox.position.z)
	if g.phase!="trail":
		way_back.clear()
		return p
	# Follow the hiker's own footsteps around obstacles. After a climb, come
	# over the lip behind them when there is room on the new shelf.
	if last_band!=g.band:
		last_band=g.band
		way_back.clear()
		if p.distance_to(player)>4.:
			p=player+g.hiker.basis.z*.75
			fox.scale=Vector3.ONE*.012
	if way_back.is_empty() or player.distance_to(way_back.back())>.37:
		way_back.append(player)
	if g.clock-found_at<2.4: return p
	while way_back.size()>1 and p.distance_to(way_back.front())<.49: way_back.pop_front()
	var distance=player.distance_to(p)
	var target=way_back.front()
	if way_back.size()==1 and distance<2.8 and g.velocity.length()<.13:
		var side=g.hiker.basis.x
		var perch=player+side*1.12-g.hiker.basis.z*.44
		if g.hearth.active: perch=player-side*1.08-g.hiker.basis.z*.43
		var cell=g.trails.nearest(Vector2(perch.x,-perch.z))
		var clear=Vector2(cell)*g.trails.STEP
		if clear.distance_to(Vector2(perch.x,-perch.z))<.64:
			target=Vector3(clear.x,0,-clear.y)
			distance=target.distance_to(p)+1.42
	if way_back.size()>7: distance=maxf(distance,3.)
	var goal=clampf((distance-1.42)*2.1,0.,6.15)
	speed=move_toward(speed,goal,dt*8.)
	return p.move_toward(target,speed*dt)

func launch():
	departure=fox.position

func fly(g,dt):
	var t=g.flight_time
	var lift=smoothstep(.15,2.4,t)
	var p=g.hiker.position
	var side=3.45+.32*sin(t*.95)
	var turn=smoothstep(7.5,12.,t)
	var aim=p+Vector3(side*cos(PI*turn),1.25+.46*sin(t*2.)+2.25*sin(PI*turn),1.7+1.91*cos(t*.62))
	fox.position=departure.lerp(aim,lift)
	fox.visible=true
	fox.rotation=Vector3(-.25*lift,lerp_angle(g.hiker.rotation.y,PI+.4*sin(t*1.6),lift),g.bank*.22)
	fox.animate(g,dt,Vector3.ZERO,Vector3.ZERO)
	fox.back.position.y=.45
	fox.back.rotation.x=-.14
	for leg in fox.legs:
		var side_=leg[0]
		var fore=leg[1]
		var parts=leg[2]
		var hip=fox.back.transform*Vector3(.1*side_,0.,-.239 if fore else .235)
		var paw=hip+Vector3(.03*side_,-.247,.228 if not fore else -.164)
		var knee=hip.lerp(paw,.58)+Vector3(0.,-.072,.074 if fore else -.089)
		fox.link(parts[0],hip,knee,.121 if fore else .163)
		fox.link(parts[1],knee,paw,.075)
		parts[2].position=paw
	feather.visible=true
	feather.scale=Vector3.ONE*maxf(.01,lift*.92)
	feather.flutter(.32+.45*sin(t*6.4))

func tick(g,dt):
	if g.phase=="flight":
		if awake: fly(g,dt)
		else: fox.visible=false
		willow.update_tree(g.clock,dt,awake)
		return
	var p=g.hiker.position
	var player=Vector3(p.x,0.,p.z)
	var previous=Vector3(fox.position.x,0.,fox.position.z)
	var target=accompany(g,dt,player) if awake else lead(g,dt,player)
	var shrink=awake and g.phase!="trail"
	var size=move_toward(fox.scale.x,.012 if shrink else 1.,dt*2.)
	fox.scale=Vector3.ONE*size
	fox.visible=size>.04 and player.distance_to(target)<48.
	fox.position=target
	fox.position.y=g.walking_height(target.x,-target.z)+.01
	if fox.visible:
		var watch=player-target if speed<.42 else target-previous
		fox.animate(g,dt,target-previous,watch)
	willow.update_tree(g.clock,dt,awake)
	if awake and g.phase=="trail" and not g.dragging and g.clock>g.look_until and g.velocity.length()<.24 and g.clock-found_at<3.:
		var diff=willow.position+Vector3.UP*3.59-g.hiker.position
		g.yaw=lerp_angle(g.yaw,atan2(-diff.x,-diff.z),1.-exp(-dt*2.7))
		g.pitch=lerpf(g.pitch,-.287 if g.eyes else -.153,1.-exp(-dt*2.4))
