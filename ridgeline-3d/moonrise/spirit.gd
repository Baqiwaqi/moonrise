extends Node3D
var wings=preload("res://moonrise/wings.gd").new()
var lamp=OmniLight3D.new()
var sparks=CPUParticles3D.new()

static func halos(parent,points,core=0.):
	return halo_field(parent,points,core).multimesh

# Hide static light groups through the node. In Compatibility, setting the
# visible count to zero before frame one can skip the initial buffer upload.
static func halo_field(parent,points,core=0.):
	var field=MultiMeshInstance3D.new()
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	var quad=QuadMesh.new()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://moonrise/halo.gdshader")
	mat.set_shader_parameter("core",core)
	quad.material=mat
	batch.mesh=quad
	batch.instance_count=points.size()
	for i in points.size():
		var p=points[i]
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*p[1]),p[0]))
		batch.set_instance_color(i,p[2])
	field.multimesh=batch
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(field)
	return field

func _ready():
	add_child(wings)
	wings.scale=Vector3.ONE*.29
	lamp.light_color=Color("ffb448")
	lamp.omni_range=4.4
	lamp.light_energy=2.
	lamp.light_specular=0.
	add_child(lamp)
	halos(self,[[Vector3.ZERO,2.1,Color("ff922c93")],[Vector3.ZERO,.59,Color("ffef89")]],.4)
	sparks.amount=48
	sparks.lifetime=1.36
	sparks.gravity=Vector3(0,-.7,0)
	sparks.spread=180.
	sparks.initial_velocity_min=.1
	sparks.initial_velocity_max=.47
	sparks.color_ramp=Gradient.new()
	sparks.color_ramp.colors=PackedColorArray([Color("fffcc2"),Color("ffbb39a8"),Color("ff702200")])
	var dust=QuadMesh.new()
	dust.size=Vector2(.028,.028)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	dust.material=mat
	sparks.mesh=dust
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)

func fly(target,cam,t,dt):
	position=target if dt<=0 else position.lerp(target,1.-exp(-dt*7.))
	wings.basis=cam.basis.rotated(cam.basis.z,.29*sin(t*3.)).scaled(Vector3.ONE*.29)
	wings.flutter(.57+.69*sin(18.*t+.76*sin(t*5.)))
	lamp.light_energy=1.9+.26*sin(4.*t)
