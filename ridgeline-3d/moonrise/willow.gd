extends Node3D
const Route=preload("res://route.gd")
const Spirit=preload("res://moonrise/spirit.gd")
const CENTER=Vector2(26.25,41.45)
var rng=RandomNumberGenerator.new()
var bark=SurfaceTool.new()
var drops=[]
var lights=[]
var silk=ShaderMaterial.new()
var lanterns
var heart=OmniLight3D.new()
var pollen
var bloom=0.

func segment(a,b,r,s):
	var y=(b-a).normalized()
	var x=y.cross(Vector3.BACK).normalized()
	if x.length_squared()<.1: x=Vector3.RIGHT
	var z=x.cross(y).normalized()
	var sides=8 if r>.14 else 5
	var cross_section=[]
	for k in sides:
		var theta=TAU*k/sides
		cross_section.append(x*cos(theta)+z*sin(theta))
	for k in sides:
		var n=cross_section[k]
		var m=cross_section[(k+1)%sides]
		var normal=(m+n).normalized()
		var col=Color("56334b").lerp(Color("ac6953"),rng.randf_range(.04,.77))
		if normal.y>.46 and r>.054: col=Color("d4e4ff")
		for v in [a+n*r,b+n*s,b+m*s,a+n*r,b+m*s,a+m*r]:
			bark.set_normal(normal)
			bark.set_color(col)
			bark.add_vertex(v)

func tassel(begin,length_):
	var n=ceili(length_*8.)
	var tip=begin
	var seed_=rng.randf()
	for i in n:
		var f=(i+1.)/n
		tip+=Vector3(.034*sin(i*.36+seed_*TAU),-length_/n,.023*cos(i*.54+seed_*TAU))
		var size=1.-.52*f
		var basis_=Basis.from_euler(Vector3(.24,seed_*TAU+i*2.,(-1. if i%2 else 1.)*.43)).scaled_local(Vector3(.118,.265,.094)*size)
		drops.append([Transform3D(basis_,tip),Color(f,rng.randf_range(.25,1.),clampf(.55+f*.22+seed_*.22,0.,1.),seed_)])
	if length_>1.17 and rng.randf()<.5:
		drops.append([Transform3D(Basis.IDENTITY.scaled(Vector3(.13,.21,.13)),tip),Color(.17,1.,.5,seed_)])
		lights.append([tip,rng.randf_range(.78,1.58),Color("8bdeff98")])

func branch(start,angle,extent,climb,radius):
	var p=start
	var axis=Vector3(cos(angle),0,sin(angle))
	var bend=axis.cross(Vector3.UP)
	for j in 6:
		var u=j/6.
		var q=p+axis*(extent/6.)+Vector3.UP*(climb*(1.-1.4*u)*.43)+bend*.17*sin(5.*u+angle)
		segment(p,q,radius*(1.-u),radius*(.86-u))
		if j>=2:
			for side in [-1,1]:
				var twig=q+bend*side*rng.randf_range(.48,1.09)+axis*.44+Vector3.UP*rng.randf_range(-.13,.53)
				segment(q,twig,.071,.019)
				tassel(twig,rng.randf_range(.64,2.38))
				tassel(twig.lerp(q,.49),rng.randf_range(.48,1.76))
		p=q

func build(g):
	rng.seed=50045
	position=Vector3(CENTER.x,Route.ground(CENTER.x,CENTER.y,0),-CENTER.y)
	g.waypoints.block(g.landscape,position,1.15,5.6)
	g.nearby.clear()
	g.index_obstacles()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var theta=i*TAU/12.
		var dir=Vector3(cos(theta),0,sin(theta))
		var toe=dir*rng.randf_range(1.7,3.54)
		toe.y=Route.ground(position.x+toe.x,-position.z-toe.z,0)-position.y-.13
		var joint=toe*.53+Vector3.UP*.33
		segment(Vector3.UP*.57,joint,.41,.27)
		segment(joint,toe,.27,.042)
	var trunk=[Vector3(0,-.55,0),Vector3(-.25,1.18,.06),Vector3(.14,2.41,.2),Vector3(.55,3.57,-.04),Vector3(.21,4.87,-.33),Vector3(-.51,5.5,-.35)]
	for i in trunk.size()-1:
		segment(trunk[i],trunk[i+1],.86-i*.126,.734-i*.126)
	for j in 15:
		var k=j/4+2
		branch(trunk[k],j*2.4,rng.randf_range(4.01,5.5)-(k-2)*.79,rng.randf_range(1.9,3.2)-(k-2)*.24,.352-(k-2)*.062)
	var stem=MeshInstance3D.new()
	stem.mesh=bark.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=1.
	stem.material_override=mat
	add_child(stem)
	var leaves=MultiMeshInstance3D.new()
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	var seed_mesh=SphereMesh.new()
	seed_mesh.radial_segments=5
	seed_mesh.rings=1
	silk.shader=preload("res://moonrise/willow.gdshader")
	seed_mesh.material=silk
	batch.mesh=seed_mesh
	batch.instance_count=drops.size()
	for i in drops.size():
		batch.set_instance_transform(i,drops[i][0])
		batch.set_instance_custom_data(i,drops[i][1])
	leaves.multimesh=batch
	leaves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaves)
	drops.clear()
	lanterns=Spirit.halos(self,lights,1.6)
	add_child(heart)
	heart.position=Vector3(0,2.98,1.62)
	heart.omni_range=9.4
	heart.light_specular=0.
	pollen=g.spirit.sparks.duplicate()
	add_child(pollen)
	pollen.amount=183
	pollen.position=Vector3.UP*3.1
	pollen.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	pollen.emission_sphere_radius=3.2
	pollen.gravity=Vector3(-.075,.25,.04)
	pollen.lifetime=3.6
	pollen.scale_amount_max=2.2
	pollen.emitting=false

func update_tree(t,dt,awake):
	if not awake: bloom=0.
	else: bloom=move_toward(bloom,1.,dt*.247)
	silk.set_shader_parameter("bloom",bloom)
	silk.set_shader_parameter("time",t)
	heart.light_color=Color("5bbcff").lerp(Color("ff9c31"),smoothstep(.0,.48,bloom))
	heart.light_energy=1.6+3.46*bloom+.18*sin(2.4*t)
	pollen.emitting=awake
	for i in lights.size():
		var w=.71+.28*sin(2.*t+i*3.64)
		lanterns.set_instance_color(i,Color(Color("75cdff").lerp(Color("ffb446"),bloom),w))
