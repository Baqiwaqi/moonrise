extends Node3D
const Route=preload("res://route.gd")
const Spirit=preload("res://moonrise/spirit.gd")
var rng=RandomNumberGenerator.new()
var caps=ImmediateMesh.new()
var lamps=[]
var glow=[]
var seeds=[]
var swarm

func ring(base,axis,r,h):
	return base+axis*(r*cos(h))+Vector3.BACK*(r*sin(h))

func strip(p,axis,r1,h1,r2,h2,c1,c2):
	var up=axis.cross(Vector3.FORWARD)
	for i in 12:
		var a=TAU*i/12.
		var b=TAU*(i+1)/12.
		var tl=ring(p+up*h1,axis,r1,a)
		var tr=ring(p+up*h1,axis,r1,b)
		var bl=ring(p+up*h2,axis,r2,a)
		var br=ring(p+up*h2,axis,r2,b)
		for point in [tl,tr,bl,bl,tr,br]:
			caps.surface_set_color(c1 if point==tl or point==tr else c2)
			caps.surface_add_vertex(point)

func shroom(p,r,col):
	var axis=Vector3.RIGHT.rotated(Vector3.BACK,rng.randf_range(-.39,.39))*r
	var stem=Color("35517a")
	var light=col.lerp(Color.WHITE,.54)
	var shade=col.darkened(.68)
	strip(p,axis,.23,-.85,.115,1.42,stem,light)
	strip(p,axis,.115,1.42,.97,1.03,light,col)
	strip(p,axis,.97,1.03,1.,1.14,light,light)
	strip(p,axis,1.,1.14,.65,1.72,col,shade)
	strip(p,axis,.65,1.72,.0,1.92,shade,col.darkened(.54))
	var center=p+axis.cross(Vector3.FORWARD)*1.12
	glow.append([center,5.9*r,Color(col,.62)])
	for j in 6:
		var theta=rng.randf_range(0.,TAU)
		var f=rng.randf_range(.15,.83)
		var spot_at=ring(center+axis.cross(Vector3.FORWARD)*(.028+.58*f),axis,1.-.35*f,theta)
		lamps.append([spot_at,.46*r,light])

func _ready():
	rng.seed=341
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://moonrise/caps.gdshader")
	caps.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	var colors=[Color("38edfa"),Color("ffa571"),Color("ee80ff"),Color("77ffbc")]
	for i in 49:
		var d=-1.85+2.86*i+rng.randf_range(-.5,.5)
		var s=1. if i%2 else -1.
		var x=Route.center(d)+s*rng.randf_range(1.84,2.94)
		var section=Route.band(d)
		if i==0: x-=2.2
		if section<3 and Route.WALLS[section]-d<1.6: continue
		var col=colors[section]
		for k in rng.randi_range(3,6):
			var z=d+rng.randf_range(-.71,.71)
			var xx=x+rng.randf_range(-.36,.5)
			var size=rng.randf_range(.09,.21) if k else rng.randf_range(.23,.39)
			if z>5.4: shroom(Vector3(xx,Route.ground(xx,z,section)-.04,-z),size,col)
	caps.surface_end()
	var grove=MeshInstance3D.new()
	grove.mesh=caps
	grove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grove)
	Spirit.halos(self,glow)
	Spirit.halos(self,lamps,2.)
	# Suspended sparks gather in little eddies beside the path and above the canopy.
	var lights=[]
	for j in 395:
		var d=rng.randf_range(-6.,146.)
		var x=Route.center(d)+rng.randf_range(-4.3,4.3)
		var y=Route.ground(x,d,Route.band(d))+rng.randf_range(.24,4.9)
		if j%4==0:
			x+=rng.randf_range(-13.,13.)
			y+=rng.randf_range(3.,21.)
		var p=Vector3(x,y,-d)
		var radius=rng.randf_range(.13,.44) if j%4 else rng.randf_range(.55,1.85)
		seeds.append([p,radius])
		lights.append([p,radius,Color("ffcd68") if j%3 else Color("83ffdc")])
	swarm=Spirit.halos(self,lights,2.)

func shimmer(t,focus):
	for i in seeds.size():
		var seed_=seeds[i]
		var p=seed_[0]
		if absf(p.z-focus.z)>38.: continue
		var phase=t+i*31.7
		var r=seed_[1]*(.67+.34*sin(phase*1.52))
		p+=Vector3(.32*cos(phase*.47),.39*sin(phase*.61),.38*sin(phase*.33))
		swarm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r),p))
