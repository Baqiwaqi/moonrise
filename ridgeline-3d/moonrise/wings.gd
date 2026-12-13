extends Node3D
# A pair of folded, veined silk wings. The traveller and the moth share a pattern.
var sides=[]
var mesh=ImmediateMesh.new()

func triangle(a,b,c,one,two,three):
	for pair in [[a,one],[b,two],[c,three]]:
		mesh.surface_set_color(Color(pair[1]))
		mesh.surface_add_vertex(pair[0])

func spot(center,radius,col):
	for j in 14:
		var a=Vector2.RIGHT.rotated(TAU*j/14.)*radius
		var b=Vector2.RIGHT.rotated(TAU*(j+1)/14.)*radius
		triangle(center,center+Vector3(a.x,a.y,0),center+Vector3(b.x,b.y,0),col,col,col)

func lobe(points,focus,edge):
	var start=Vector3(.012,0.,0.)
	var pupil=Vector3(focus.x,focus.y,.11)
	for j in points.size()-1:
		var a=Vector3(points[j].x,points[j].y,0.)
		var b=Vector3(points[j+1].x,points[j+1].y,0.)
		var c=a*.93+Vector3.BACK*.025
		var d=b*.93+Vector3.BACK*.025
		triangle(a,b,c,"fff2aa",edge,"ffffd4")
		triangle(c,d,b,"fff2ae","fff7ce",edge)
		var hue="ffab49" if j%2 else "ffd961"
		triangle(start,c,d,"fffdd4",hue,"ff884b")
		triangle(start,c,c.lerp(d,.09),"ffffe7","ffefa7","fffaca")
		if j>1 and j<points.size()-2: spot(c*.88+Vector3.BACK*.052,.023,"fffac8")
	spot(pupil,.133,"fff9b3")
	spot(pupil+Vector3.BACK*.004,.10,"92425e")
	spot(pupil+Vector3.BACK*.009,.069,"212948")
	spot(pupil+Vector3(-.013,.018,.014),.042,"57f3e5")

func _ready():
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	lobe([Vector2(.01,.06),Vector2(.31,.43),Vector2(.68,.65),Vector2(1.05,.73),Vector2(.99,.52),Vector2(.86,.25),Vector2(.67,.1),Vector2(.31,.014),Vector2(.01,-.02)],Vector2(.63,.37),"ffbd47")
	lobe([Vector2(.06,.018),Vector2(.63,.056),Vector2(.75,-.10),Vector2(.62,-.28),Vector2(.56,-.30),Vector2(.39,-.66),Vector2(.38,-.34),Vector2(.2,-.26),Vector2(.02,-.05)],Vector2(.41,-.135),"ff8b67")
	mesh.surface_end()
	for sign_ in [-1,1]:
		var part=MeshInstance3D.new()
		part.mesh=mesh
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
		part.scale.x=sign_
		sides.append(part)

func flutter(angle):
	for i in 2:
		sides[i].basis=Basis(Vector3.UP,angle*(i*2-1)).scaled_local(Vector3(i*2-1,1.,1.))

func dye(style):
	var mat
	if style>0:
		mat=ShaderMaterial.new()
		mat.shader=preload("res://moonrise/sky/silk.gdshader")
		mat.set_shader_parameter("style",float(style))
	for part in sides: part.material_override=mat
