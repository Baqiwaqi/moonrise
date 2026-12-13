extends RefCounted
var eye_height=0.
var blend=0.
var zoom_speed=0.

var posts=[]
var horizon=Vector3.ZERO
var last_focus=Vector3.ZERO
var predicted_arm=0.
var frame_dt=0.

func prepare(g):
	# Tall rocks and buildings retract the boom. A low lamp close to
	# the lens only needs a small lift as the camera passes over it.
	var solid=[]
	for body in g.landscape.spurs:
		if body.z<.4 and body.w-g.walking_height(body.x,-body.y)<2.35:
			posts.append(body)
		else: solid.append(body)
	g.landscape.spurs=solid

func clear_posts(focus,dir,bounds):
	if posts.is_empty() or bounds.x<.1: return bounds
	var lens=focus+dir*bounds.x
	var at=Vector2(lens.x,lens.z)
	for post in posts:
		var r2=at.distance_squared_to(Vector2(post.x,post.y))
		if r2>=7.29 or lens.y>post.w+.73: continue
		var extra=(post.w+.73-lens.y)/bounds.x
		bounds.y=maxf(bounds.y,extra*(1.-smoothstep(.2,2.7,sqrt(r2))))
		if r2<.39:
			bounds.z=maxf(bounds.z,extra*(1.-smoothstep(.12,.62,sqrt(r2))))
	return bounds

func reset():
	eye_height=0.
	predicted_arm=0.
	blend=0.
	zoom_speed=0.

func update(g,dt):
	var trail=g.phase=="trail"
	var first=trail and g.eyes
	var p=g.hiker.position
	var camera=g.camera
	var target=p.y+1.605-.44*g.hearth.settled
	if dt==0. or absf(eye_height-target)>1.4:
		eye_height=target
	else:
		eye_height=lerpf(eye_height,target,1.-exp(-dt*10.))
	if not trail:
		blend=0.
	elif dt<=0.:
		blend=float(first)
	else:
		blend=move_toward(blend,float(first),dt*2.35)
	var mix_=smoothstep(0.,1.,blend)
	if trail and g.hearth.settled>0.:
		var turn=Basis(Vector3.UP,g.view_yaw)*Basis(Vector3.RIGHT,-g.view_pitch)
		var camp=p+Vector3.UP*1.34+turn.z*2.64+turn.x*.61
		camera.global_transform=camera.global_transform.interpolate_with(Transform3D(turn,camp),smoothstep(0.,1.,g.hearth.settled))
	if trail and mix_>0.:
		var right=Vector3.RIGHT.rotated(Vector3.UP,g.view_yaw)
		var sway=.014*sin(g.walk_cycle)*g.moving
		var breath=sin(g.clock*1.93)*.004*(1.-g.moving)
		var up=-.011*cos(g.walk_cycle*2.)*g.moving+breath
		var eye=Vector3(p.x,eye_height+up,p.z)+right*sway
		var rotation=Basis(Vector3.UP,g.view_yaw)*Basis(Vector3.RIGHT,-g.view_pitch)
		camera.global_transform=camera.global_transform.interpolate_with(Transform3D(rotation,eye),mix_)
	var center=p+Vector3.UP*(.6 if g.phase=="approach" else 1.37)
	g.hiker.visible=not ((trail or g.phase=="approach") and (mix_>.77 or camera.position.distance_to(center)<.87))
	var speed=smoothstep(2.6,4.7,g.velocity.length()) if trail else 0.
	zoom_speed=lerpf(zoom_speed,speed,1.-exp(-dt*3.1))
	camera.fov=65.+mix_*8.+zoom_speed*3.2
