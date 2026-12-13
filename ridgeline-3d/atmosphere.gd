extends Node3D
# A few alpine choughs soar on rising air above the valley. They bank into
# each circle, hold a shallow dihedral on the glide and row in short bursts;
# the outer primaries trail behind the wing joint and fold on the recovery.
# Pollen drifts entirely on the GPU: one uniform per frame.
const HOMES=[Vector3(-11,15,-30),Vector3(12,35,-86)]
const BOX=Vector3(18,8,18)
const MOTES="""shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
uniform vec4 drift;
void vertex(){
	vec3 base=INSTANCE_CUSTOM.xyz*vec3(18.,8.,18.);
	float seed=INSTANCE_CUSTOM.w*6.2832;
	float t=drift.w;
	vec3 p=base+vec3(t*.55+.35*sin(t*.31+seed*3.),.42*sin(t*.72+seed*5.),-t*.24+.3*cos(t*.27+seed*2.));
	vec3 local=mod(p-drift.xyz+vec3(9.,4.,9.),vec3(18.,8.,18.))-vec3(9.,4.,9.);
	float size=.021*smoothstep(.27,1.,sin(seed*7.+t*.9))*(1.-smoothstep(5.,9.,length(local)));
	vec2 corner=UV-.5;
	VERTEX=drift.xyz+local+(INV_VIEW_MATRIX[0].xyz*corner.x-INV_VIEW_MATRIX[1].xyz*corner.y)*size;
}
void fragment(){ALBEDO=vec3(1.,.875,.541);}
"""
var flock=[]
var motes=MultiMeshInstance3D.new()
var wings:Array[Node3D]=[]
var plumage:Array[StandardMaterial3D]=[]
var pollen=ShaderMaterial.new()

func feathers(far:bool)->StandardMaterial3D:
	var feather=StandardMaterial3D.new()
	feather.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	# Valley haze lifts the far birds toward the sky's blue.
	feather.albedo_color=Color("34415c") if far else Color("202839")
	feather.cull_mode=BaseMaterial3D.CULL_DISABLED
	return feather

func fan(outline:Array,side:float,feather:Material)->MeshInstance3D:
	var shape=ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES,feather)
	for j in range(1,outline.size()-1):
		for n in [0,j,j+1]: shape.surface_add_vertex(outline[n]*Vector3(side,1,1))
	shape.surface_end()
	var part=MeshInstance3D.new()
	part.mesh=shape
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part

func wing(side,feather:Material=null):
	if feather==null: feather=feathers(false)
	return fan([Vector3(0,0,-.074),Vector3(.32,.107,-.09),Vector3(.69,.06,.025),Vector3(.59,.045,.06),Vector3(.65,.04,.104),Vector3(.55,.049,.107),Vector3(.58,.05,.15),Vector3(.316,.075,.105),Vector3(0,0,.033),Vector3(0,.01,.215),Vector3(.066,0,.205),Vector3(0,0,-.15)],side,feather)

func _ready():
	for far in [false,true]: plumage.append(feathers(far))
	for k in 6:
		var feather=plumage[k/3]
		var bird=Node3D.new()
		add_child(bird)
		bird.scale=Vector3.ONE*(1.42+.1*sin(k*2.3))
		for side in [-1.,1.]:
			var part=wing(side,feather)
			bird.add_child(part)
			wings.append(part)
		# A keel for head, breast and tail keeps the bird legible edge-on.
		bird.add_child(fan([Vector3(0,.012,-.19),Vector3(0,.05,-.12),Vector3(0,.04,.03),Vector3(0,.018,.21),Vector3(0,-.012,.2),Vector3(0,-.045,.0),Vector3(0,-.03,-.11)],1.,feather))
		flock.append(bird)
	var dots=MultiMesh.new()
	dots.transform_format=MultiMesh.TRANSFORM_3D
	dots.use_custom_data=true
	dots.mesh=QuadMesh.new()
	pollen.shader=Shader.new()
	pollen.shader.code=MOTES
	dots.mesh.material=pollen
	dots.instance_count=84
	for i in dots.instance_count:
		# Scatter once inside the wrapping box, as fractions that survive
		# the half-float packing of instance data.
		var p=Vector3(i*i*43.74,i*17.16,i*i*7.91).posmodv(BOX)/BOX
		dots.set_instance_transform(i,Transform3D.IDENTITY)
		dots.set_instance_custom_data(i,Color(p.x,p.y,p.z,fposmod(i*.618034,1.)))
	motes.multimesh=dots
	motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader places every mote around the hiker, so never cull by origin.
	motes.custom_aabb=AABB(Vector3(-600,-200,-600),Vector3(1200,600,1200))
	add_child(motes)

# One bird's place on its thermal: a breathing circle that climbs on one
# side and sinks on the other while the whole column wanders on the wind.
func soar(k:int,t:float)->Vector3:
	var a=t*.228+k*.173+.4*sin(k*7.2)+.22*sin(t*.071+k*2.1)
	var radius=(18.+3.*cos(k*9.5))*(1.+.2*sin(a*.5+k*1.3))
	var column=Vector3(5.*sin(t*.031+k/3*2.),0,4.*sin(t*.027+k/3))
	return HOMES[k/3]+column+Vector3(-cos(a)*radius,2.1*sin(a*.5+k*1.6)+.6*sin(a*1.7+k),sin(a)*radius)

func animate(t:float,focus:Vector3):
	pollen.set_shader_parameter("drift",Vector4(focus.x,focus.y,focus.z,fposmod(t,7200.)))
	for k in flock.size():
		var bird:Node3D=flock[k]
		var here=soar(k,t)
		var before=here-soar(k,t-.12)
		var after=soar(k,t+.12)-here
		var course=before+after
		# Face along the flight path, pitch with climb and bank into the turn.
		var turn=wrapf(atan2(-after.x,-after.z)-atan2(-before.x,-before.z),-PI,PI)/.12
		var roll=clampf(turn*1.25,-.6,.6)+.045*sin(t*.83+k*2.)
		bird.position=here
		bird.rotation=Vector3(.8*atan2(course.y,Vector2(course.x,course.z).length()),atan2(-course.x,-course.z),roll)
		# Row in short bursts, quicker down than up, most often while climbing.
		var burst=smoothstep(.52,.9,sin(t*(.52+.06*k)+k*2.4)+2.2*course.y)
		var beat=t*11.+k*1.7
		var lift=lerpf(.15+.04*sin(t*.6+k*1.1),.08+.6*sin(beat+.5*sin(beat)),burst)
		var fold=1.-.2*burst*maxf(0.,cos(beat))
		wings[k*2].basis=Basis(Vector3(fold*cos(lift),-fold*sin(lift),0),Vector3(sin(lift),cos(lift),0),Vector3.BACK)
		wings[k*2+1].basis=Basis(Vector3(fold*cos(lift),fold*sin(lift),0),Vector3(-sin(lift),cos(lift),0),Vector3.BACK)
