extends "res://scenery.gd"

const Spirit=preload("res://moonrise/spirit.gd")
const SNOW=Color("dfecff")
const OAK=Color("773c30")
const BEAM=Color("41253a")
const IVORY=Color("fff0b0")
const LIGHT=Color("ffb64b")
const Sites=preload("res://moonrise/town/sites.gd")
const ARCH=Sites.GATE
const BELLS=Sites.BOWER
const CLOCK=Sites.POST
const COLORS=[Color("ff7264"),Color("ffca4f"),Color("43ecce"),Color("b999ff")]
const STOPS=Sites.STOPS
var glows=[]
var sparks=[]
var chimes=[]
var bell_glow=[]
var badge_lights=[]
var porches=[]
var panes=[]
var moth
var arch_lamp
var festive
var land
var hosts=[]

func _ready():
	# Share the mesh helpers with Scenery. The valley already owns the pier.
	pass

func block(p,r,h):
	land.obstacles.append(Vector3(p.x,r,p.z))
	land.spurs.append(Vector4(p.x,p.z,r,p.y+h))

func beam(a,b,w,col,depth=0.):
	var up=(b-a).normalized()
	var across=up.cross(Vector3.BACK)
	if across.length_squared()<.01: across=up.cross(Vector3.RIGHT)
	across=across.normalized()
	var x=across*w*.5
	var z=across.cross(up)*(.5*depth if depth else .5*w)
	var q=[-x-z,x-z,x+z,-x+z]
	for i in 4:
		var j=(i+1)%4
		quad(a+q[i],b+q[i],b+q[j],a+q[j],col.darkened(.05*i))
	quad(b+q[0],b+q[1],b+q[2],b+q[3],col)
	quad(a+q[3],a+q[2],a+q[1],a+q[0],col)

func obj(parent,shape,p,col,lit=false):
	var node=MeshInstance3D.new()
	node.mesh=shape
	var mat=StandardMaterial3D.new()
	mat.albedo_color=col
	if lit:
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=mat
	parent.add_child(node)
	node.position=p
	return node

func bulb(parent,p,r,col):
	var shape=SphereMesh.new()
	shape.radial_segments=9
	shape.rings=5
	shape.radius=r
	shape.height=2.*r
	return obj(parent,shape,p,col,true)

func lettering(p,t,px,yaw=0.,col=IVORY):
	var signboard=Label3D.new()
	signboard.font=preload("res://fonts/body.ttf")
	signboard.font_size=84
	signboard.pixel_size=px/84.
	signboard.outline_size=5
	signboard.text=t
	signboard.modulate=col
	signboard.position=p
	signboard.rotation.y=yaw
	add_child(signboard)
	return signboard

func lamp(p,col,energy,r):
	var light=OmniLight3D.new()
	add_child(light)
	light.position=p
	light.light_color=col
	light.omni_range=r
	light.light_energy=energy
	light.light_specular=0.
	return light

func chalet(g,p,angle,paint,h,w):
	var face=Vector3.BACK.rotated(Vector3.UP,angle)
	var side=Vector3.RIGHT.rotated(Vector3.UP,angle)
	var front=p+face*2.
	for s in [-1,1]:
		for t in [-1,1]:
			block(p+side*s*(w-.94)+face*t*.99,1.53,h+1.4)
	plank(p+Vector3.UP*(h*.5-.4),Vector3(w*2.,h+.8,4.),paint,angle)
	plank(p+Vector3.UP*.15,Vector3(2.*w+.23,.53,4.16),Color("5c5267"),angle)
	var peak=p+Vector3.UP*(h+1.96)
	for s in [-1,1]:
		var edge=p+side*(w+.45)*s+Vector3.UP*(h-.17)
		var drift=Vector3.UP*.235
		var deep=face*2.52
		quad(peak+deep,peak-deep,edge-deep,edge+deep,OAK)
		quad(peak+deep+drift,peak-deep+drift,edge-deep+drift,edge+deep+drift,SNOW)
		quad(edge+deep,edge-deep,edge-deep+drift,edge+deep+drift,SNOW)
		for t in [-1,1]:
			var e=face*t*2.
			triangle(peak+e,p+e+side*w*s+Vector3.UP*(h-.13),p+e+Vector3.UP*(h-.13),paint)
			beam(peak+deep*t,edge+deep*t,.24,BEAM)
			beam(peak+deep*t+drift,edge+deep*t+drift,.24,SNOW)
			plank(p+e+side*s*(w-.09)+Vector3.UP*h*.5,Vector3(.22,h+.16,.23),BEAM,angle)
		for j in 9:
			var a=peak.lerp(edge,j/9.)+deep
			if j%2==0:
				sparks.append([a+Vector3.DOWN*.144,.28,IVORY])
				glows.append([a+Vector3.DOWN*.144,.92,Color("ff912cb7")])
			var tip=edge+deep*rng.randf_range(-1.,1.)
			triangle(tip+face*.06,tip-face*.07,tip-Vector3.UP*rng.randf_range(.12,.6),SNOW)
		window(front+side*(w*.61)*s+Vector3.UP*1.52,angle,.94,paint)
		if h>4.:
			window(front+side*w*.58*s+Vector3.UP*(h-1.),angle,1.01,paint)
		for j in 7:
			var log_end=front+side*s*w+Vector3.UP*(.61+j*.34)
			plank(log_end,Vector3(.26,.26,.38),OAK,angle)
		for level in [1.52,h-1.] if h>4. else [1.52]:
			window(p+side*w*s+Vector3.UP*level,angle+PI*.5*s,.95,paint)
	for level in [h,2.76]:
		plank(p+Vector3.UP*level,Vector3(w*2.+.32,.19,4.3),BEAM,angle)
	window(front+Vector3.UP*(h+.59),angle,.66,paint)
	plank(front+Vector3.UP*1.09,Vector3(1.13,2.18,.16),BEAM,angle)
	for k in 5: plank(front+side*(k-2)*.19+Vector3.UP*1.07+face*.09,Vector3(.17,2.06,.08),OAK,angle)
	wreath(front+face*.153+Vector3.UP*1.61,side,face)
	sparks.append([front+face*.17+side*.31+Vector3.UP*1.03,.22,LIGHT])
	for j in 2:
		plank(front+face*(.45-.24*j)+Vector3.UP*(.075+j*.14),Vector3(1.42,.16,.53),OAK,angle)
	plank(front+Vector3.UP*2.39+face*.21,Vector3(1.68,.22,.71),BEAM,angle)
	plank(front+Vector3.UP*2.54+face*.21,Vector3(1.73,.12,.76),SNOW,angle)
	var chimney=peak-side*.98-face*.81
	plank(chimney,Vector3(.57,2.3,.54),Color("80514a"),angle)
	plank(chimney+Vector3.UP*1.06,Vector3(.76,.19,.72),BEAM,angle)
	plank(chimney+Vector3.UP*1.2,Vector3(.78,.1,.76),SNOW,angle)
	g.waypoints.vapor(CPUParticles3D.new(),chimney+Vector3.UP*1.25,false)

func wreath(center,side,face):
	# A fir wreath under the porch roof, with holly and two ribbon tails.
	for k in 16:
		var a=k*TAU/16.
		var dir=side*cos(a)+Vector3.UP*sin(a)
		var across=side*sin(a)-Vector3.UP*cos(a)
		var p=center+dir*.211+face*(.022*(k%2))
		var green=Color("146054") if k%2 else Color("2c8066")
		quad(p-dir*.077,p+across*.13,p+dir*.095,p-across*.107,green)
		if k%4==0:
			var berry=p+face*.056
			quad(berry-side*.034,berry+Vector3.UP*.035,berry+side*.032,berry+Vector3.DOWN*.03,Color("ed4030"))
	var bow=center+face*.082+Vector3.DOWN*.162
	for sign_ in [-1,1]:
		var edge=bow+sign_*side*.126
		triangle(bow,edge+Vector3.UP*.071,edge-Vector3.UP*.044,Color("ff5039"))
		triangle(bow,edge-Vector3.UP*.185,bow-Vector3.UP*.13,Color("c61f2a"))

func light_windows():
	# One opaque emissive draw per house. The crossbars still sit over
	# the glass and distant homes retain their warm silhouettes.
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=BoxMesh.new()
	batch.instance_count=panes.size()
	for i in panes.size():
		batch.set_instance_transform(i,panes[i][0])
		batch.set_instance_color(i,panes[i][1])
	panes.clear()
	var windows=MultiMeshInstance3D.new()
	windows.multimesh=batch
	windows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	windows.material_override=mat
	add_child(windows)

func window(p,yaw,w,paint):
	var face=Vector3.BACK.rotated(Vector3.UP,yaw)
	var side=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	plank(p,Vector3(w+.24,w+.25,.13),BEAM,yaw)
	var basis=Basis(Vector3.UP,yaw).scaled_local(Vector3(w,w,.04))
	var tint=Color("ffbc64") if rng.randf()>.3 else Color("ffe596")
	panes.append([Transform3D(basis,p+face*.086),tint])
	for s in [-1,1]:
		plank(p+side*s*(.5*w+.22)+face*.085,Vector3(.24,w+.04,.1),paint.darkened(.35),yaw)
	plank(p+face*.121,Vector3(.066,w+.04,.08),BEAM,yaw)
	plank(p+face*.121,Vector3(w+.04,.061,.08),BEAM,yaw)
	plank(p+face*.16-Vector3.UP*(w*.5+.09),Vector3(w+.4,.126,.31),SNOW,yaw)
	glows.append([p+face*.2,3.54*w,Color("ff8c35ac")])

func garland(a,b,dip,n):
	var last=a
	for i in range(1,n+1):
		var u=float(i)/n
		var point=a.lerp(b,u)-Vector3.UP*dip*4.*u*(1.-u)
		beam(last,point,.027,BEAM)
		var light=point-Vector3.UP*.094
		var c=IVORY if i%3 else COLORS[(i/3)%4]
		sparks.append([light,.38,c])
		glows.append([light,1.3,Color(c,.54)])
		if i%2==1:
			var dir=(point-last).normalized()*.147
			triangle(point-dir,point+dir,point-Vector3.UP*.412,COLORS[(i/2)%4].darkened(.14))
		last=point

func portal():
	for s in [-1,1]:
		var foot=ARCH+Vector3.RIGHT*s*1.86
		plank(foot+Vector3.UP*1.88,Vector3(.29,3.98,.37),OAK)
		for y in [.21,.59,3.43,3.84]:
			plank(foot+Vector3.UP*y,Vector3(.43,.17,.51),BEAM)
		block(foot,.48,3.89)
		beam(foot+Vector3.UP*2.82,ARCH+Vector3(.91*s,3.77,0),.19,OAK)
		var orb=foot+Vector3.UP*4.43
		bulb(self,orb,.15,LIGHT)
		glows.append([orb,2.45,Color("ff943f")])
	plank(ARCH+Vector3.UP*3.86,Vector3(4.64,.78,.42),Color("153950"))
	plank(ARCH+Vector3.UP*4.28,Vector3(4.83,.136,.64),SNOW)
	lettering(ARCH+Vector3(0,3.88,.234),"S K Y   T R I A L S",.374)
	for r in [1.44,1.58]:
		var hoop=TorusMesh.new()
		hoop.inner_radius=r-.031
		hoop.outer_radius=r+.031
		hoop.rings=62
		hoop.ring_segments=7
		obj(self,hoop,ARCH+Vector3.UP*1.67,IVORY if r<1.5 else LIGHT,true).rotation.x=PI*.5
	for j in 24:
		var v=Vector3.UP.rotated(Vector3.BACK,TAU*j/24.)
		var point=ARCH+Vector3.UP*1.67+v*1.51
		glows.append([point,1.45,Color("ff982d9a")])
		if j%3==0: bulb(self,point,.068,IVORY)
	moth=preload("res://moonrise/wings.gd").new()
	add_child(moth)
	moth.scale=Vector3.ONE*.72
	arch_lamp=lamp(ARCH+Vector3(0,1.48,.57),LIGHT,2.6,6.1)

func belfry():
	# Snowy timber shelter at the inland fork.
	for s in [-1,1]:
		var ridge=BELLS+Vector3(0,4.76,.04)
		var eave=BELLS+Vector3(3.19*s,3.87,.04)
		beam(ridge,eave,.21,BEAM,1.54)
		beam(ridge+Vector3.UP*.15,eave+Vector3.UP*.15,.18,SNOW,1.6)
		beam(eave+Vector3(0,-.04,.74),ridge+Vector3(0,-.04,.74),.108,OAK)
		for i in 4:
			var p=eave.lerp(ridge,.12+.215*i)+Vector3.BACK*.73
			glows.append([p,1.16,Color("ff993682")])
			bulb(self,p,.053,IVORY)
	for s in [-1,1]:
		var foot=BELLS+Vector3(s*2.46,0,0)
		plank(foot+Vector3.UP*1.65,Vector3(.24,3.4,.31),OAK)
		plank(foot+Vector3.UP*.3,Vector3(.39,.6,.44),BEAM)
		beam(foot+Vector3.UP*2.32,foot+Vector3(-s*.55,3.04,0),.17,BEAM)
		block(foot,.49,3.75)
	plank(BELLS+Vector3.UP*3.36,Vector3(5.43,.68,.45),Color("693347"))
	plank(BELLS+Vector3.UP*3.79,Vector3(5.72,.23,.74),SNOW)
	lettering(BELLS+Vector3(0,3.39,.24),"E C H O   B E L L S",.38)
	plank(BELLS+Vector3.UP*.37,Vector3(5.1,.69,.79),OAK)
	plank(BELLS+Vector3.UP*.79,Vector3(5.24,.17,.86),SNOW)
	for i in range(-4,5): block(BELLS+Vector3.RIGHT*i*.53,.63,.94)
	for i in 4:
		var pivot=Node3D.new()
		add_child(pivot)
		pivot.position=BELLS+Vector3((i-1.5)*1.12,3.,0)
		chimes.append(pivot)
		var radius=.462-i*.027
		for data in [[.046,.046,.53,-.26],[.14,.28,.18,-.58],[.28,radius,.58,-.96],[radius+.052,radius+.052,.116,-1.29]]:
			var shape=CylinderMesh.new()
			shape.top_radius=data[0]
			shape.bottom_radius=data[1]
			shape.height=data[2]
			shape.radial_segments=15
			shape.rings=1
			var part=obj(pivot,shape,Vector3.UP*data[3],Color("d39340") if data[3]>-1. else LIGHT)
			part.material_override.emission_enabled=true
			part.material_override.emission=Color("713a13")
		bulb(pivot,Vector3.DOWN*1.45,.128,COLORS[i])
		bulb(pivot,Vector3(0,-1.,radius),.148,COLORS[i])
		var glow=Node3D.new()
		pivot.add_child(glow)
		Spirit.halos(glow,[[Vector3(0,-1.,.51),3.6,COLORS[i]]],1.)
		bell_glow.append(glow)
		glow.hide()
		lettering(BELLS+Vector3((i-1.5)*1.12,.41,.42),str(i+1),.43,0.,COLORS[i])
	lamp(BELLS+Vector3(0,2.,1.61),Color("ffb760"),1.55,5.4)

func post():
	var p=CLOCK
	plank(p+Vector3.UP*1.98,Vector3(.31,4.1,.31),OAK)
	block(p,.55,4.)
	for h in [1.1,1.46,3.22]:
		plank(p+Vector3.UP*h,Vector3(.53,.19,.53),BEAM)
	for i in 3:
		var q=p+Vector3(0.,2.89,1.07*(i-1))
		plank(q+Vector3.UP*.21,Vector3(.26,.22,1.16),OAK)
		plank(q+Vector3.UP*.38,Vector3(.37,.13,1.23),SNOW)
		var point=q+Vector3(-.25,-.46,0)
		var cell=BoxMesh.new()
		cell.size=Vector3(.59,.86,.54)
		obj(self,cell,point,IVORY,true)
		for y in [-.46,.46]: plank(point+Vector3.UP*y,Vector3(.76,.12,.74),BEAM)
		glows.append([point,2.88,Color("ff8034b0")])
	plank(p+Vector3.UP*3.7,Vector3(.41,.89,4.26),Color("126161"))
	lettering(p+Vector3(-.24,3.72,0),"LANTERN RUSH",.386,-PI*.5)
	plank(p+Vector3.UP*4.19,Vector3(.59,.155,4.5),SNOW)
	lamp(p+Vector3(-.95,2.,0),LIGHT,1.65,5.)

func end_group(label):
	finish_batch(label)
	if not glows.is_empty(): Spirit.halos(self,glows)
	if not sparks.is_empty(): Spirit.halos(self,sparks,1.04)
	glows.clear()
	sparks.clear()

func signpost(p,labels):
	plank(p+Vector3.UP*1.38,Vector3(.18,2.9,.18),OAK)
	block(p,.39,2.87)
	for j in labels.size():
		var s=labels[j][0]
		var at=p+Vector3(s*.23,2.44-.49*j,.1)
		var col=[Color("155967"),Color("753846"),Color("4e3b2c")][j]
		plank(at,Vector3(2.32,.428,.14),col)
		plank(at+Vector3.UP*.243,Vector3(2.32,.072,.16),SNOW)
		var end=at+Vector3(s*1.16,0,.068)
		triangle(end+Vector3.DOWN*.214,end+Vector3.UP*.214,end+Vector3.RIGHT*s*.25,col)
		lettering(at+Vector3.BACK*.081,labels[j][1],.229)
	bulb(self,p+Vector3.UP*2.88,.12,IVORY)
	glows.append([p+Vector3.UP*2.88,2.21,Color("ffb64bd0")])

func trail_lights(g,points,color):
	for a in points:
		var p=Vector3(a.x,g.walking_height(a.x,a.y),-a.y)
		plank(p+Vector3.UP*.4,Vector3(.103,.97,.103),OAK)
		plank(p+Vector3.UP*.91,Vector3(.28,.11,.28),BEAM)
		plank(p+Vector3.UP*1.29,Vector3(.31,.11,.31),BEAM)
		plank(p+Vector3.UP*1.38,Vector3(.35,.07,.35),SNOW)
		var box=BoxMesh.new()
		box.size=Vector3(.205,.31,.205)
		var center=p+Vector3.UP*1.1
		obj(self,box,center,color,true)
		g.waypoints.trail_lights.append(center)
		glows.append([center,2.86,Color(color,.86)])
		block(p,.29,1.35)

func porch(cabin,i):
	var angle=cabin[1]
	var face=Vector3.BACK.rotated(Vector3.UP,angle)
	var side=Vector3.RIGHT.rotated(Vector3.UP,angle)
	var base=cabin[0]+face*2.26
	var nameplate=base+Vector3.UP*2.32+face*.35
	plank(nameplate,Vector3(1.96,.37,.09),BEAM,angle)
	lettering(nameplate+face*.051,Sites.HUTS[i][0],.198,angle)
	var hook=base+Vector3.UP*1.95+side*.78
	plank(hook,Vector3(.1,.095,.56),OAK,angle)
	var glass=hook+face*.22-Vector3.UP*.28
	for s in [-1,1]: plank(glass+Vector3.UP*.22*s,Vector3(.37,.083,.32),BEAM,angle)
	var shape=BoxMesh.new()
	shape.size=Vector3(.26,.39,.244)
	var light=obj(self,shape,glass,Color("3c5066"),true)
	light.rotation.y=angle
	var glow=Spirit.halo_field(self,[[glass+face*.11,3.8,Color("ff9939")]],.5)
	porches.append([light,glow])

func build(g):
	land=g.landscape
	rng.seed=7391
	for i in Sites.CABINS.size():
		var cabin=Sites.CABINS[i]
		start_batch()
		chalet(g,cabin[0],cabin[1],cabin[2],cabin[3],cabin[4])
		light_windows()
		if i>=2: porch(cabin,i-2)
		end_group("Mountain home")
	start_batch()
	signpost(Vector3(-3.53,9.4,3.8),[[-1,"Mirrorwater"],[1,"Foxfire"],[1,"High Pass"]])
	lamp(Vector3(-3.48,11.38,4.35),LIGHT,.86,4.5)
	# A sled parked beside the trailhead cottage.
	var sled=Vector3(-5.12,9.4,3.26)
	for s in [-1,1]:
		var rail=sled+Vector3(s*.32,.094,0)
		plank(rail,Vector3(.088,.13,1.87),BEAM)
		beam(rail-Vector3.BACK*.91,rail+Vector3(0,.27,-1.16),.093,BEAM)
		for k in [-1,1]:
			plank(rail+Vector3(0,.16,k*.58),Vector3(.075,.28,.11),OAK)
	for k in 5: plank(sled+Vector3((k-2)*.16,.41,0),Vector3(.131,.073,1.68),Color("cc462f"))
	block(sled,.74,.49)
	end_group("Trailhead")
	start_batch()
	g.trails.woods.build(g,g.waypoints)
	belfry()
	end_group("Spruce Hollow bells")
	start_batch()
	portal()
	trail_lights(g,[Vector2(.6,104.),Vector2(1.96,106.27),Vector2(3.42,108.18)],Color("95ffe6"))
	end_group("High pass")
	start_batch()
	post()
	trail_lights(g,[Vector2(23.48,40.5),Vector2(22.94,43.),Vector2(22.,45.6),Vector2(20.38,47.5)],Color("ffaf48"))
	# Mark the race field with warm lights against the surrounding firs.
	for s in [-1,1]:
		var p=Sites.MEADOW+Vector3(9.8*s,0.,-.12)
		plank(p+Vector3.UP*2.18,Vector3(.132,4.64,.132),OAK)
		block(p,.36,4.5)
	garland(Sites.MEADOW+Vector3(-9.8,4.39,-.12),Sites.MEADOW+Vector3(9.8,4.39,-.12),1.2,25)
	end_group("Foxfire lamps")
	for i in 3:
		var host=preload("res://moonrise/town/host.gd").new()
		add_child(host)
		host.dress(i,4+i)
		host.position=[ARCH+Vector3(2.16,0,1.05),BELLS+Vector3(2.45,0,1.05),CLOCK+Vector3(-.84,0,1.56)][i]
		host.rotation.y=[2.21,-2.62,1.8][i]
		hosts.append(host)
		land.obstacles.append(Vector3(host.position.x,.49,host.position.z))
	for i in 3:
		var p=ARCH+Vector3((i-1)*.52,4.55,.14)
		badge_lights.append(bulb(self,p,.125,Color("473048")))
	var crown=[]
	var center=ARCH+Vector3.UP*5.56
	for i in 17:
		var a=TAU*i/17.
		var dir=Vector3(cos(a),sin(a),0)
		crown.append([center+dir*.72,.57,IVORY])
		crown.append([center+dir*.72,1.6,Color("ff993177")])
		if i%2==0: crown.append([center+dir*.97,.31,LIGHT])
	for j in 13:
		var x=(j-6)*.079
		crown.append([center+Vector3(x,0,0),.43,IVORY])
		crown.append([center+Vector3(0,x,0),.43,IVORY])
	festive=Spirit.halo_field(self,crown,1.68)
	refresh(g)
	animate_square(0.,g.hiker.position)

func refresh(g):
	for i in porches.size():
		var seen=g.town.visited.has(Sites.HUTS[i][0])
		porches[i][0].material_override.albedo_color=IVORY if seen else Color("506481")
		porches[i][1].visible=seen
	var wins=g.town.stamps(g)
	if g.town.christmas.is_inside_tree():
		g.town.christmas.refresh(wins)
		g.town.christmas.envelope.visible=g.story.finished(g)
	for i in 3: badge_lights[i].material_override.albedo_color=IVORY if wins[i] else Color("704153")
	festive.visible=wins.count(true)==3
	moth.dye(g.trial.book.style)

func animate_square(t,player):
	for host in hosts:
		if host.position.distance_squared_to(player)<900. or t==0.: host.greet(t,player)
	moth.position=ARCH+Vector3(0,1.7+.17*sin(t*2.71),.12)
	moth.flutter(.49+.48*sin(t*6.))
	arch_lamp.light_energy=1.24+.24*sin(t*3.)
