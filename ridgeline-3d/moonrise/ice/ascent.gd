extends "res://scenery.gd"

const ORIGIN=Vector3(0,83.,0)
const STEPS=12
const HEIGHT=.49
const LIP=STEPS*HEIGHT+1.84
const HONEY=Color("ffcc5d")
const HIT=.49
const GOLD_WINDOW=.115
const MINT_WINDOW=.205
const CATCH_COST=13.
var contact=preload("res://moonrise/ice/contact.gd").new()
var stance
var mantle
var options=[]
var tools=[]
var fractures=[]
var crack_pattern
var fracture_colors=[]
var flash
var ice_material=ShaderMaterial.new()
var shadows=PackedVector3Array()
var count=0
var clean=0
var score=0
var chain=0
var elapsed=0.
var beat=0.
var finish_age=0.
var struck=false
var remaining=0.
var duration=.62
var side=1
var x=0.
var dest=0.
var notice=""
var good=false
var direct=false
var finished=false
var best=false
var hint_time=0.
var blocked=0
var top_light
var summit
var built=false

func _ready():
	hide()

func depth(h):
	return -.12*sin(h*1.4)+.43*smoothstep(3.,5.,h)

func build(g):
	built=true
	position=ORIGIN
	var s=g.town.square
	rng.seed=5629
	start_batch()
	# Adjacent ribs share their edges, with a shallower central runnel.
	var prev=[]
	for i in 45:
		var col=[]
		var u=(i-contact.CENTER)*contact.WIDTH
		var lip=rng.randf_range(-.075,.075)
		var raised=smoothstep(1.7,3.8,absf(u))
		var tall=rng.randf_range(.04,1.9)*raised
		for j in 22:
			var f=j/21.
			var y=lerpf(-1.6,LIP-.145+tall,f)
			var z=depth(y)+lip+.04*sin(y*3.1+i)+raised*(.67+.61*sin(i*2.))
			var v=Vector3(u+.036*cos(j+i),y,z)
			col.append(v)
			if i and j:
				var tint=.53+.17*sin(i*2.31)+.17*lip+.13*cos(y*1.7+i*.6)
				quad(prev[j-1],prev[j],v,col[j-1],Color(tint,0.,0.))
		if i:
			var a=prev[-1]
			var b=col[-1]
			var snow=Color(1.,1.,1.)
			quad(a,b,b+Vector3(.0,.145,.05),a+Vector3(.0,.145,.05),snow)
			quad(a+Vector3(.0,.145,.05),b+Vector3(.0,.145,.05),b+Vector3(0,.14,-3.),a+Vector3(0,.14,-3.),snow)
			if i%2==1 and raised>.46:
				var tip=b+Vector3(.01,-rng.randf_range(.52,1.85),.41)
				triangle(a,b,tip,Color(.65,0.,0.))
				triangle(a,tip,a+Vector3(0,0,.26),Color(.32,0.,0.))
		contact.columns.append(col)
		prev=col
	for j in [0,4,8]:
		# Thin, scalloped rest shelves and curtains of hanging ice.
		var y=j*HEIGHT-.04
		var length=3.12 if j==0 else 2.45
		contact.shelves[j]=[]
		var prev_rim
		for i in 34:
			var u=(i-16.5)/16.5
			var width=(.31+.092*cos(u*9.+j)+rng.randf_range(-.035,.035))*(1.-pow(absf(u),4.))
			var rim=Vector3(u*length,y-.093*absf(u)+.015*sin(i),depth(y)+width)
			if i:
				var inward=Vector3(0,.02,-.58)
				var drop=Vector3(0,-rng.randf_range(.047,.105),-.03)
				quad(prev_rim,rim,rim+inward,prev_rim+inward,Color(.74,.82,1.))
				quad(prev_rim+drop,rim+drop,rim,prev_rim,Color(.83,.23,.47))
				if i%2==0:
					triangle(prev_rim,rim,rim+Vector3(-.05,-rng.randf_range(.11,.49),-.026),Color(.81,.12,.43))
			contact.shelves[j].append(rim)
			prev_rim=rim
	for side_ in [-1,1]:
		for i in 34:
			var center=Vector3(side_*rng.randf_range(1.87,3.8),rng.randf_range(-1.,LIP),.88)
			center.z+=depth(center.y)
			var radius=rng.randf_range(.09,.34)
			var spike=center+Vector3(.08,-rng.randf_range(.71,2.6),.055)
			for k in 5:
				var a=center+Vector3.RIGHT.rotated(Vector3.UP,k*TAU/5.)*radius
				var b=center+Vector3.RIGHT.rotated(Vector3.UP,(k+1)*TAU/5.)*radius
				triangle(a,b,spike,Color(rng.randf_range(.18,.84),.21,0.))
	var ice=finish_batch("Glassfall")
	var drops=[]
	for i in 71:
		var y=rng.randf_range(-.25,LIP)
		var u=rng.randf_range(-2.87,2.87)
		drops.append([Vector3(u,y,depth(y)+.11),rng.randf_range(.075,.35),Color("8effffab")])
	s.Spirit.halos(self,drops,1.)
	shadows.resize(4)
	ice_material.shader=preload("res://moonrise/ice/glacier.gdshader")
	ice_material.set_shader_parameter("stone",preload("res://art/rock.webp"))
	ice.material_override=ice_material
	build_marks(s)
	start_batch()
	summit=Vector3(.86,LIP,-.65)
	plank(summit+Vector3.UP*.78,Vector3(.142,1.65,.142),Color("6d3533"))
	for j in [-1,1]:
		plank(summit+Vector3.UP*(1.71+.28*j),Vector3(.65,.097,.65),Color("582636"))
	finish_batch("Summit lantern")
	var globe=BoxMesh.new()
	globe.size=Vector3(.4,.55,.4)
	for k in [-1,1]:
		var post=BoxMesh.new()
		post.size=Vector3(.046,.5,.072)
		s.obj(self,post,summit+Vector3(.226*k,1.71,0.),Color("311432"))
	var glass=s.obj(self,globe,summit+Vector3.UP*1.71,Color("3a6176"))
	glass.scale=Vector3.ONE*.96
	top_light=s.obj(self,globe,summit+Vector3.UP*1.71,HONEY,true)
	s.Spirit.halos(top_light,[[Vector3.ZERO,3.1,HONEY]],.58)
	for k in 2:
		var tool=Node3D.new()
		g.hiker.add_child(tool)
		tools.append(tool)
		g.hiker.part(tool,"box","fba829",Vector3(0,.143,0),Vector3(.046,.45,.042))
		g.hiker.part(tool,"box","192839",Vector3(0,0,0),Vector3(.053,.184,.053))
		g.hiker.part(tool,"box","d6f6ff",Vector3(0,.37,-.077),Vector3(.062,.065,.315)).rotation.x=-.19
		g.hiker.part(tool,"box","263e54",Vector3(0,.34,-.215),Vector3(.044,.109,.046))

func build_marks(s):
	# Generate the branching pattern once, then drape it over each facet
	# on impact so that the points never hang out over the summit.
	start_batch()
	for j in 7:
		var ray=Vector3.UP.rotated(Vector3.BACK,TAU*(j+rng.randf_range(-.24,.24))/7.)
		var normal=Vector3(-ray.y,ray.x,0)
		var elbow=ray*rng.randf_range(.046,.124)+normal*.022
		var point=ray*rng.randf_range(.14,.28)
		triangle(-normal*.011,normal*.011,elbow,Color.WHITE)
		triangle(elbow-normal*.007,elbow+normal*.007,point,Color.WHITE)
		if j%2==0:
			triangle(elbow*.75,elbow,elbow+normal*.078+ray*.035,Color.WHITE)
	var base=finish_batch("Ice fracture")
	crack_pattern=base.mesh.get_faces()
	base.free()
	var colors=[Color("8abbdc"),Color("c2fbff"),Color("ffe6a5")]
	for color in colors:
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.albedo_color=color
		fracture_colors.append(mat)
	for i in STEPS:
		var mark=MeshInstance3D.new()
		add_child(mark)
		mark.hide()
		mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fractures.append(mark)
	flash=Node3D.new()
	add_child(flash)
	s.Spirit.halos(flash,[[Vector3.ZERO,1.42,Color("ffffd4")]],.91)
	flash.hide()

func impact(g):
	var mark=fractures[count]
	mark.position=target(side)
	var vertices=PackedVector3Array()
	var rotation=Basis(Vector3.BACK,count*2.39)
	for offset in crack_pattern:
		var point=mark.position+rotation*offset*(1. if good else .61)
		var surface=contact.face(point.x,minf(point.y,LIP-.146))
		vertices.append(surface-mark.position+Vector3.BACK*.009)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	var crack=ArrayMesh.new()
	crack.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mark.mesh=crack
	mark.material_override=fracture_colors[2 if good and direct else int(good)]
	mark.show()
	flash.position=mark.position+Vector3.BACK*.056
	flash.visible=good
	flash.scale=Vector3.ONE
	g.chalk.position=flash.global_position
	g.chalk.restart()
	g.chalk.emitting=true
	g.story.audio.impact(g,side,good,chain)

func reset(g):
	if not built: build(g)
	show()
	for mark in fractures: mark.hide()
	flash.hide()
	for tool in tools: tool.show()
	count=0
	clean=0
	chain=0
	score=0
	elapsed=0.
	finish_age=0.
	beat=0.
	remaining=0.
	notice=""
	hint_time=0.
	blocked=0
	struck=false
	good=false
	direct=false
	x=0.
	dest=0.
	side=1
	finished=false
	best=false
	top_light.hide()
	stance=contact.stance(0,0.,0.)
	choices()
	frame(g)

func leave():
	hide()
	for tool in tools: tool.hide()

func gold_side():
	return [-1,1,1,-1,1,-1,-1,1,-1,1,-1,1][mini(count,STEPS-1)]

func next_edge():
	return PI if beat<PI else TAU

func pulse():
	# Hold the chosen moment through contact. The backswing takes the
	# cursor to the far edge, so a new target never opens halfway through.
	var angle=beat
	if remaining>0.:
		angle=lerpf(beat,next_edge(),smoothstep(HIT,.99,1.-remaining/duration))
	var u=-cos(angle)
	return .5+.5*u*(.68+.32*u*u)

func in_window(s):
	return absf(pulse()-.5)<(GOLD_WINDOW if s==gold_side() else MINT_WINDOW)

func price(s):
	return stamina_cost(s)+(0. if in_window(s) else CATCH_COST)

func aim(s):
	return x+clampf(s*.362-.32*x,-.48,.48)

func choices():
	options.clear()
	for s in [-1,1]:
		options.append(contact.stance(count+1,aim(s),(count+1)*HEIGHT))

func target(s):
	var k=int(s>0)
	return options[k].tips[k]

func stamina_cost(s):
	return 20. if s==gold_side() else 12.

func strike(g,s):
	if finished or remaining>0.: return
	var cost=price(s)
	if g.story.energy<cost:
		# An unavailable placement is a rest, never a missed strike.
		notice="Wait for the centre" if g.story.energy>=stamina_cost(s) else "Catch your breath"
		hint_time=.7
		blocked=s
		return
	blocked=0
	hint_time=0.
	direct=s==gold_side()
	good=in_window(s)
	g.story.energy-=cost
	side=s
	dest=aim(s)
	struck=false
	remaining=duration
	notice=""
	g.sounds.tone(261.,.12)

func settle(g):
	x=dest
	stance=options[int(side>0)]
	count+=1
	beat=fposmod(next_edge(),TAU)
	chain=chain+1 if good else 0
	if good: clean+=1
	var points=100+int(direct)*45+int(good)*55+mini(chain,5)*10
	score+=points
	notice=("Clean ×%d"%chain if good else "Caught") + "   +%d"%points
	if count==STEPS:
		finished=true
		mantle=contact.top_out(stance,side,LIP)
		best=score>g.story.high
		g.story.high=maxi(score,g.story.high)
		g.story.save(g)
		g.town.fanfare(g)
		return
	if count%4==0:
		var gained=minf(35.,100.-g.story.energy)
		g.story.energy+=gained
		notice="Rest shelf    +%d stamina"%roundi(gained) if gained>=.5 else "Rest shelf    Fully rested"
	hint_time=1.2
	choices()

func tick(g,dt):
	if flash.visible:
		flash.scale*=exp(-dt*8.)
		if flash.scale.x<.08: flash.hide()
	if finished:
		finish_age+=dt
		g.story.energy=minf(100.,g.story.energy+dt*26.)
	else:
		elapsed+=dt
		var idle=dt
		if remaining>0.:
			idle=maxf(0.,dt-remaining)
			remaining=maxf(0.,remaining-dt)
			# Crossing the contact instant fires once, even on a long frame.
			if not struck and remaining<=duration*(1.-HIT):
				struck=true
				impact(g)
				notice="Clean strike" if good else "Caught    −%d extra stamina"%int(CATCH_COST)
			if remaining==0.: settle(g)
		if idle>0. and not finished:
			beat=fposmod(beat+idle*(3.25+.075*count),TAU)
			g.story.energy=minf(100.,g.story.energy+idle*(26. if count%4==0 else 13.))
			if hint_time>0.:
				hint_time=maxf(0.,hint_time-idle)
				if hint_time==0. or (blocked!=0 and g.story.energy>=price(blocked)):
					notice=""
					hint_time=0.
					blocked=0
	frame(g)

func frame(g):
	var f=1.-remaining/duration if remaining>0. else 0.
	var move=smoothstep(.26,.94,f)
	var across=smoothstep(.105,.78,f)
	var h=HEIGHT*(count+move)
	var lead=lerpf(x,dest,across)
	var goal=options[int(side>0)] if remaining>0. else stance
	var p=stance.root.lerp(goal.root,move)
	p.x=lead
	var hiker=g.hiker
	var stand=smoothstep(1.51,2.27,finish_age)
	if finished:
		p=contact.mantle_root(stance,mantle,finish_age)
		top_light.visible=finish_age>=1.74
		if top_light.visible: top_light.scale=Vector3.ONE*(1.+.21*exp(-(finish_age-1.74)*6.))
	hiker.position=ORIGIN+p
	hiker.rotation=Vector3.ZERO
	var boots=[]
	var hands=[]
	var reach=sin(f*PI)
	for i in 2:
		var s=2*i-1
		var active=side==s
		# Step up on one point, then transfer weight onto it before
		# releasing the other. Endpoints are fixed in the wall's space.
		var step=smoothstep(.02,.335,f) if active else smoothstep(.335,.895,f)
		var lift=sin(PI*step)
		var foot=stance.feet[i].lerp(goal.feet[i],step)-p
		foot+=Vector3(.035*s,.12 if active else .17,.15)*lift
		if finished:
			foot=contact.mantle_foot(stance,mantle,i,active,finish_age)-p
		boots.append(foot)
		var swing=smoothstep(.055,HIT,f) if active else smoothstep(.53,.98,f)
		var arc=sin(PI*swing)*(1. if active else .59)
		var rest=Vector3(0.,0.,-.16*s)
		var travel=swing*swing*swing if active else swing
		var grip=stance.tips[i].lerp(goal.tips[i],travel)-Basis.from_euler(rest)*contact.TIP
		var palm=grip-p+Vector3(s*.056,-.014,.134)*arc
		var pitch=1.08*arc
		if finished:
			palm=contact.mantle_grip(grip,mantle,i,active,finish_age,p)
			var plant=smoothstep(.47,.86,finish_age) if active else smoothstep(.19,.62,finish_age)
			pitch=lerpf(-.83*plant,.34,stand)
		hands.append(palm)
		tools[i].position=palm
		tools[i].rotation=rest+Vector3(pitch,0.,0.)
	var crouch=sin(PI*smoothstep(.54,2.14,finish_age))
	var tilt=.127*side*reach
	var breath=.009*sin(elapsed*3.)
	var body=Vector3(.048*reach*side,.777+.015*reach-.118*crouch+.104*stand,0)
	var pitch=-.155+.105*stand-.51*crouch
	body=contact.balance(body,boots,hands,tilt,breath,pitch)
	hiker.pose(body,boots,hands,tilt,true,breath,true,pitch)
	for i in 2:
		shadows[i]=p+tools[i].transform*contact.TIP
		shadows[i+2]=p+hiker.boots[i].transform*contact.TOE
	ice_material.set_shader_parameter("contacts",shadows)
	ice_material.set_shader_parameter("climber",p+body)
	hiker.head.rotation.y=stand*.35
	hiker.head.rotation.x=.32*(1.-stand)
	var pan=smoothstep(.12,2.62,finish_age)
	var aim_point=ORIGIN+Vector3(lead*.72,h+1.145,(stance.root.z if finished else p.z)-.2)
	var eye=aim_point+Vector3(1.23,.17,4.52)
	var view=ORIGIN+Vector3(.25,LIP+1.15,-1.)
	g.camera.position=eye.lerp(view+Vector3(1.18,.85,5.75),pan)
	g.camera.look_at(aim_point.lerp(view,pan))
	g.camera.fov=52.+7.*pan
