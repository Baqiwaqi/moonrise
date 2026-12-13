extends Node3D
const Spirit=preload("res://moonrise/spirit.gd")
const GOLD=Color("ffce53")
const MINT=Color("60ffe2")
var home:Vector3
var radius:float
var kind:String
var phase:float
var seed_rng=RandomNumberGenerator.new()
var paint=ShaderMaterial.new()
var shape=SurfaceTool.new()
var motion=Vector3.ZERO
var jewel
var flag_light
var gate
var broken=-1.
var solid=true
var collected=false
var checked=false

func tri(a,b,c,col):
	shape.set_color(col)
	var n=(b-a).cross(c-a).normalized()
	if n.dot((a+b+c)/3.+Vector3.UP*.43)<0.: n=-n
	shape.set_normal(n)
	for p in ([a,b,c] if (b-a).cross(c-a).dot(n)<0. else [a,c,b]): shape.add_vertex(p)

func ring(r,y,jitter,count):
	var points=[]
	for i in count:
		var theta=TAU*i/count
		points.append(Vector3(cos(theta),0.,sin(theta))*r*seed_rng.randf_range(1.-jitter,1.+jitter)+Vector3.UP*(y+seed_rng.randf_range(-jitter,jitter)))
	return points

func link(top,bottom,col):
	for i in top.size():
		var j=(i+1)%top.size()
		var tint=col.lightened(seed_rng.randf_range(0.,.11))
		tri(top[i],bottom[i],bottom[j],tint)
		tri(bottom[j],top[j],top[i],tint.darkened(.048))

func piece(parent,m,point,col,shine=false):
	var obj=MeshInstance3D.new()
	obj.mesh=m
	obj.position=point
	var mat=StandardMaterial3D.new()
	mat.albedo_color=col
	mat.roughness=1.
	if shine:
		mat.emission_enabled=true
		mat.emission=col
		mat.emission_energy_multiplier=.72
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.material_override=mat
	parent.add_child(obj)
	return obj

func beam(parent,a,b,w,col,shine=false):
	var m=CylinderMesh.new()
	m.height=a.distance_to(b)
	m.top_radius=w
	m.bottom_radius=w
	m.rings=1
	m.radial_segments=7
	var part=piece(parent,m,(a+b)*.5,col,shine)
	part.basis=Basis(Quaternion(Vector3.UP,(a-b).normalized()))
	return part

func hoop(parent,r,thickness,color,shine=true):
	var m=TorusMesh.new()
	m.inner_radius=r-thickness
	m.outer_radius=r+thickness
	m.ring_segments=7
	m.rings=42
	var part=piece(parent,m,Vector3.ZERO,color,shine)
	part.rotation.x=PI*.5
	return part

func make_gate():
	gate=Node3D.new()
	add_child(gate)
	gate.position=Vector3.UP*1.48
	hoop(gate,2.38,.156,Color("674565"),false)
	hoop(gate,2.21,.061,GOLD)
	hoop(gate,2.68,.024,GOLD)
	var rays=[]
	for j in 17:
		var theta=TAU*j/17.
		var dir=Vector3(sin(theta),cos(theta),0.)
		beam(gate,dir*2.39,dir*(3.28 if j%2==0 else 2.85),.044,GOLD)
		rays.append([dir*2.3,1.9,Color("ff9f3c91")])
	Spirit.halos(gate,rays,.28)

func make_star():
	jewel=Node3D.new()
	add_child(jewel)
	var gems=SurfaceTool.new()
	gems.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a=Vector3.UP.rotated(Vector3.BACK,TAU*i/8.)*(.105 if i%2 else .395)
		var b=Vector3.UP.rotated(Vector3.BACK,TAU*(i+1)/8.)*(.395 if i%2 else .105)
		for s in [-1,1]:
			gems.set_color(Color("fffbd4") if (s==1)==(i%2==0) else Color("ffac2d"))
			for q in [a,b,Vector3.BACK*s*.125]: gems.add_vertex(q)
	var mesh=MeshInstance3D.new()
	mesh.mesh=gems.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jewel.add_child(mesh)
	hoop(jewel,.513,.018,GOLD)
	Spirit.halos(jewel,[[Vector3.ZERO,3.8,Color("ff9320aa")],[Vector3.ZERO,1.4,Color("ffc550a1")]])

func checkpoint():
	var pole=Vector3(-radius*.75,0.,-.59)
	var peak=pole+Vector3.UP*2.38
	beam(self,pole,peak,.055,Color("62303f"))
	var sail=BoxMesh.new()
	sail.size=Vector3(.89,.49,.055)
	flag_light=piece(self,sail,peak+Vector3(-.44,-.34,0),Color("fff1cb"),true)
	beam(self,peak+Vector3.UP*.043,peak+Vector3.UP*.226,.094,GOLD,true)
	Spirit.halos(self,[[peak,1.46,Color("ffc450aa")]],1.)

func build(data,i,level):
	seed_rng.seed=350*i+83*level
	home=Vector3(data[0],68.+data[2],-data[1])
	position=home
	radius=data[3]
	kind=data[4]
	phase=.87*i
	var n=17
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim=ring(radius,0.,0.,n)
	for j in n: tri(rim[j],rim[(j+1)%n],Vector3.ZERO,Color.WHITE)
	var bevel=ring(radius*1.017,-.224,.028,n)
	var stone=ring(radius*.984,-.38,.052,n)
	var low=ring(radius*.81,-1.34,.14,n)
	var bottom=ring(radius*.35,-radius*1.26,.24,n)
	link(rim,bevel,Color("d4e4ff"))
	link(bevel,stone,Color("96bbe8"))
	link(stone,low,Color("45608d") if kind.begins_with("drift") else Color("584963"))
	link(low,bottom,Color("36304e"))
	for j in n:
		var k=(j+1)%n
		tri(bottom[j],bottom[k],Vector3(.11,-radius*1.93,-.35),Color("33294c"))
		if j%3!=0:
			var a=stone[j]
			var b=a.lerp(stone[k],seed_rng.randf_range(.15,.55))
			var c=a.lerp(b,.55)+Vector3.DOWN*seed_rng.randf_range(.31,1.32)
			var m=(a+b)*.55
			tri(a,m,c,Color("89cee8"))
			tri(m,b,c,Color("bdd9ff"))
	var rock=MeshInstance3D.new()
	rock.mesh=shape.commit()
	paint.shader=preload("res://moonrise/sky/rock.gdshader")
	paint.set_shader_parameter("radius",radius)
	paint.set_shader_parameter("offset",Vector2(phase,level*.61))
	paint.set_shader_parameter("stone",preload("res://art/rock.webp"))
	rock.material_override=paint
	add_child(rock)
	if kind=="gate": make_gate()
	if kind.ends_with("gem"): make_star()
	if kind=="flag": checkpoint()
	var drift=kind.begins_with("drift")
	var brittle=kind.begins_with("ice")
	if drift or brittle or kind=="ledge":
		var col=MINT if drift else (Color("ff6996") if brittle else GOLD)
		for j in range(1,8):
			var a=Vector3.BACK.rotated(Vector3.UP,TAU*(j-4)*.058)
			beam(self,a*radius*1.04-Vector3.UP*.235,a*radius*1.04-Vector3.UP*.34+.13*Vector3.RIGHT,.045,col,true)
		if brittle:
			for j in 5:
				var a=Vector3.BACK.rotated(Vector3.UP,TAU*j/5.)*radius
				beam(self,a*.13,a*.87,.022,col,true)
	if kind=="start" or kind=="gate":
		for sign_ in [-1,1]:
			var p=Vector3(sign_*radius*.79,0.,.5)
			beam(self,p,p+Vector3.UP*1.45,.077,Color("73382b"))
			var torch=BoxMesh.new()
			torch.size=Vector3(.27,.4,.27)
			piece(self,torch,p+Vector3.UP*1.42,GOLD,true)
			Spirit.halos(self,[[p+Vector3.UP*1.42,2.3,Color("ff9f47b2")]],.36)
	reset()

func reset():
	checked=false
	collected=false
	broken=-1.
	solid=true
	position=home
	motion=Vector3.ZERO
	paint.set_shader_parameter("danger",0.)
	if jewel: jewel.visible=true
	if flag_light: flag_light.material_override.emission=Color("fff1cb")

func move(t):
	var before=position
	if kind.begins_with("drift"):
		position.x=home.x+sin(t*1.57+phase)*1.58
	if broken>=0.:
		var age=t-broken
		solid=age<1.46
		paint.set_shader_parameter("danger",minf(1.,age*.69)*(.71+.29*sin(age*21.)))
		position.y=home.y-(.035*sin(age*33.) if solid else minf(15.,14.*pow(age-1.46,2.)))
		if age>4.:
			position.y=home.y-15.*(1.-smoothstep(4.,4.69,age))
			if age>=4.69:
				broken=-1.
				solid=true
				paint.set_shader_parameter("danger",0.)
	motion=position-before
	if jewel and not collected:
		jewel.position.y=1.09+.14*sin(t*2.64+phase)
		jewel.rotation.y=.59*sin(t*1.86+phase)
		jewel.rotation.z=.14*cos(t*2.77+phase)
