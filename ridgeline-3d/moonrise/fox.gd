extends Node3D
# The muzzle points down local -Z. A diagonal pair of paws shares a trot phase.
const RUSSET="ec5921"
const RUST="bc371f"
const CREAM="fff0c8"
const INK="291b2e"
const FROST="a5ffed"
var back=Node3D.new()
var head=Node3D.new()
var ears=[]
var eyes=[]
var legs=[]
var brush=ShaderMaterial.new()
var coats={}
var pace=0.
var amount=0.

var idle=0.
var amber=OmniLight3D.new()

func fur(parent,col,at,size,point=false):
	var part=MeshInstance3D.new()
	if point:
		var cone=CylinderMesh.new()
		cone.height=1.
		cone.top_radius=.024
		cone.bottom_radius=.5
		cone.radial_segments=7
		cone.rings=1
		part.mesh=cone
	else:
		var form=SphereMesh.new()
		form.radial_segments=10
		form.rings=5
		part.mesh=form
	if not coats.has(col):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(col)
		mat.roughness=1.
		mat.emission_enabled=true
		mat.emission=Color(col)
		mat.emission_energy_multiplier=1. if col==FROST else (.44 if col in [RUSSET,CREAM] else .15)
		coats[col]=mat
	part.material_override=coats[col]
	parent.add_child(part)
	part.position=at
	part.scale=size
	return part

func _ready():
	add_child(back)
	back.add_child(head)
	fur(back,RUSSET,Vector3.ZERO,Vector3(.34,.38,.84))
	fur(back,CREAM,Vector3(0,-.076,-.155),Vector3(.332,.279,.581))
	fur(back,RUST,Vector3(0,.044,.204),Vector3(.357,.33,.449))
	var throat=fur(back,CREAM,Vector3(0,.028,-.276),Vector3(.384,.45,.344))
	throat.rotation.x=-.42
	fur(head,RUSSET,Vector3.ZERO,Vector3(.435,.365,.391))
	fur(head,CREAM,Vector3(0,-.057,-.096),Vector3(.374,.172,.315))
	fur(head,CREAM,Vector3(0,-.06,-.199),Vector3(.193,.125,.211))
	fur(head,RUSSET,Vector3(0,-.015,-.177),Vector3(.174,.132,.199))
	fur(head,INK,Vector3(0,-.022,-.288),Vector3(.084,.065,.052))
	for s in [-1,1]:
		var ear=Node3D.new()
		head.add_child(ear)
		ear.position=Vector3(s*.138,.129,.012)
		ears.append(ear)
		fur(ear,RUST,Vector3.UP*.061,Vector3(.17,.254,.16),true)
		fur(ear,"4a2639",Vector3(0,.067,-.03),Vector3(.137,.202,.119),true)
		fur(ear,"fc9966",Vector3(0,.05,-.055),Vector3(.091,.123,.082),true)
		var eye=Node3D.new()
		head.add_child(eye)
		eye.position=Vector3(s*.113,.032,-.157)
		eyes.append(eye)
		fur(eye,INK,Vector3.ZERO,Vector3(.059,.071,.044))
		fur(eye,FROST,Vector3(-.004,.012,-.02),Vector3(.017,.02,.012))
		var cheek=fur(head,CREAM,Vector3(.176*s,-.067,-.039),Vector3(.107,.183,.154),true)
		cheek.rotation.z=-s*1.94
		var brow=fur(head,CREAM,Vector3(s*.124,.093,-.126),Vector3(.074,.023,.032))
		brow.rotation.z=s*.37
		for fore in [false,true]:
			var parts=[fur(self,RUSSET,Vector3.ZERO,Vector3.ONE),fur(self,INK,Vector3.ZERO,Vector3.ONE),fur(self,INK,Vector3.ZERO,Vector3(.096,.093,.149))]
			legs.append([s,fore,parts])
	var tail=MeshInstance3D.new()
	var shape=SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii=[.078,.097,.119,.132,.146,.15,.142,.118,.089,.057,.006]
	for j in 10:
		for i in 12:
			for corner in [Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j+1),Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i+1,j)]:
				var theta=TAU*corner.x/12.
				var n=Vector3(cos(theta),sin(theta),0.)
				shape.set_normal((n+Vector3.BACK*(.8*corner.y/10.-.23)).normalized())
				shape.set_uv(Vector2(corner.x/12.,corner.y/10.))
				shape.add_vertex(n*radii[corner.y]+Vector3.BACK*.086*corner.y)
	tail.mesh=shape.commit()
	tail.position=Vector3(0,.034,.3)
	brush.shader=preload("res://moonrise/brush.gdshader")
	tail.material_override=brush
	tail.extra_cull_margin=1.
	back.add_child(tail)
	add_child(amber)
	amber.light_color=Color("ff993c")
	amber.light_energy=.45
	amber.omni_range=1.55
	amber.position=Vector3(0,.85,-.37)
	amber.light_specular=0.

func link(part,a,b,width):
	var y=(b-a).normalized()
	var x=y.cross(Vector3.BACK).normalized()
	if x.length_squared()<.01: x=Vector3.RIGHT
	var z=x.cross(y).normalized()
	part.transform=Transform3D(Basis(x*width,y*(a.distance_to(b)+.083),z*width),(a+b)*.5)

func animate(g,dt,delta,watch):
	var t=g.clock
	var speed=delta.length()/maxf(dt,.001)
	amount=lerpf(amount,smoothstep(.04,1.08,speed),1.-exp(-dt*12.))
	pace=fposmod(pace+delta.length()*TAU/1.26,TAU)
	idle=idle+dt if speed<.15 else 0.
	var squat=smoothstep(.34,1.27,idle)
	if speed>.06:
		var aim=atan2(-delta.x,-delta.z)
		rotation.y+=clampf(angle_difference(rotation.y,aim),-7.3*dt,7.3*dt)
	elif watch.length_squared()>.08:
		var toward=atan2(-watch.x,-watch.z)
		rotation.y+=clampf(angle_difference(rotation.y,toward),-dt*2.,dt*2.)
	var tilt=clampf(angle_difference(rotation.y,atan2(-watch.x,-watch.z)),-.84,.84) if watch.length_squared()>.08 else 0.
	back.position=Vector3(0,.448+.012*sin(t*3.)+.029*cos(2.*pace)*amount-.106*squat,0)
	back.rotation.x=.44*squat+.047*sin(2.*pace)*amount
	head.position=Vector3(0,.213,-.364)
	head.rotation=Vector3(-.34*squat+.082*sin(t*2.7)+.095*(1.-amount),tilt+.094*sin(t*2.2),.12*sin(t*2.31)*(1.-amount))
	for i in 2:
		ears[i].rotation.z=(1.-2.*i)*(.37+.17*amount+.23*pow(maxf(0.,sin(t*3.1+i)),18.))
		eyes[i].scale.y=.09+.91*smoothstep(.0,.105,absf(fposmod(t,3.8)-1.77))
	for leg in legs:
		var side=leg[0]
		var fore=leg[1]
		var parts=leg[2]
		var hip=back.transform*Vector3(.095*side,0.,-.239 if fore else .235)
		var f=fposmod(pace/PI+float(fore==(side>0)),2.)
		var lift=maxf(f-1.,0.)
		var step_z=(f-.5 if f<1. else .5-smoothstep(0.,1.,lift))*.59*amount
		var paw=Vector3(.118*side,.052+.116*amount*sin(lift*PI),(-.273 if fore else .26-.17*squat)+step_z)
		var sample=transform*paw
		paw.y+=clampf(g.walking_height(sample.x,-sample.z)-position.y,-.235,.235)
		var knee=hip.lerp(paw,.54)+Vector3(0,.023,(.045 if fore else -.091)-.13*squat*float(not fore))
		link(parts[0],hip,knee,.121 if fore else .163)
		link(parts[1],knee,paw,.075)
		parts[2].position=paw+Vector3.FORWARD*.023
	brush.set_shader_parameter("curl",.16+1.91*squat+.09*sin(t*3.1))
	brush.set_shader_parameter("sway",lerpf(.29*sin(t*3.12)-.065,.47+.14*sin(t*2.6),squat))
	brush.set_shader_parameter("lift",-.32+.18*sin(t*2.31)+.23*squat)
