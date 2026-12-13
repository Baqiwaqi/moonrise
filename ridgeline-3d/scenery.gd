extends Node3D
const Route=preload("res://route.gd")
const DECK=1.24
const SHORE=-10.64
const TIP=-17.6
const HALF=1.13
var boat:MeshInstance3D
var mesh=SurfaceTool.new()
var rng=RandomNumberGenerator.new()

# The timber deck and the boat each draw in one batch.
func triangle(a,b,c,col):
	mesh.set_color(col)
	mesh.add_vertex(a)
	mesh.add_vertex(b)
	mesh.add_vertex(c)

func quad(a,b,c,d,col):
	triangle(a,b,c,col)
	triangle(a,c,d,col)

func plank(p:Vector3,s:Vector3,col:Color,yaw=0.):
	var x=Vector3.RIGHT.rotated(Vector3.UP,yaw)*s.x*.5
	var z=Vector3.BACK.rotated(Vector3.UP,yaw)*s.z*.5
	var y=Vector3.UP*s.y*.5
	var ends=[p-x-z,p+x-z,p+x+z,p-x+z]
	for k in 4:
		var a=ends[k]
		var b=ends[(k+1)%4]
		quad(a+y,b+y,b-y,a-y,col.darkened(.13))
	quad(ends[0]+y,ends[1]+y,ends[2]+y,ends[3]+y,col)
	quad(ends[3]-y,ends[2]-y,ends[1]-y,ends[0]-y,col.darkened(.32))

func start_batch():
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)

func finish_batch(label):
	mesh.generate_normals()
	var item=MeshInstance3D.new()
	item.name=label
	item.mesh=mesh.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=1.
	item.material_override=mat
	add_child(item)
	return item

func _ready():
	rng.seed=121542
	start_batch()
	var length=(SHORE-TIP)/30.
	for k in 30:
		var p=Vector3(TIP+(k+.5)*length,DECK-.06,-Route.LAKE.y)
		var hue=Color("b87949").lightened(rng.randf_range(-.12,.15))
		plank(p,Vector3(length-.01,.12,HALF*2.+rng.randf_range(-.035,.035)),hue)
		for j in 3:
			var line=p+Vector3(rng.randf_range(-.09,.09),.061,rng.randf_range(-.55,.55))
			plank(line,Vector3(.007,.003,rng.randf_range(.15,.83)),hue.darkened(.18))
	for s in [-1,1]:
		var z=-Route.LAKE.y+s*(HALF-.085)
		plank(Vector3((SHORE+TIP)*.5,DECK-.21,z),Vector3(SHORE-TIP,.19,.16),Color("774127"))
		for i in 3:
			var root_pos=Vector3(TIP+.26+i*2.35,DECK,z)
			plank(root_pos-Vector3.UP*.51,Vector3(.17,1.96,.17),Color("71432b"))
			plank(root_pos+Vector3.UP*.48,Vector3(.18,.04,.18),Color("d6985d"))
			for j in 3: plank(root_pos+Vector3.UP*(.27+j*.04),Vector3(.2,.033,.2),Color("e1bf80"))
	finish_batch("Lago Aureo pier")

	# Tapered hull, gunwales, seats and a loose wooden paddle.
	start_batch()
	for s in [-1,1]:
		var prev=[]
		for i in 21:
			var t=(i-10.)*.1
			var width=.48*(1.-t*t)
			var p=Vector3(t*2.,.23+.24*pow(t,4.),0)
			var rim=p+Vector3.BACK*width*s
			var strip=[Vector3(t*2.,-.12,0),rim+Vector3(0,-.074,-s*.008),rim,rim+Vector3(0,.01,-.048*s),Vector3(t*2.,.026,0)]
			if i:
				for j in 4:
					quad(prev[j],strip[j],strip[j+1],prev[j+1],Color(["ce391f","ff9e38","ffdc93","773d25"][j]))
			prev=strip
	for x in [-.76,.76]:
		plank(Vector3(x,.21,0),Vector3(.24,.065,.75),Color("f7c37a"))
	plank(Vector3(.23,.282,0),Vector3(2.57,.048,.045),Color("e2bb70"),-.19)
	plank(Vector3(1.34,.286,.21),Vector3(.55,.054,.16),Color("d78634"),-.19)
	boat=finish_batch("Canoe")
	cascade()
	boat.position=Vector3(-15.36,Route.WATER,-Route.LAKE.y+1.79)

func animate(t):
	boat.position.y=Route.WATER+.027*sin(t*1.72)
	boat.rotation=Vector3(.044*sin(t*1.13),.044*cos(t*.62),.016*sin(.96*t))


func cascade():
	# Time along each parabolic arc is also the coordinate for the
	# moving brushwork, so the streaks lengthen with the falling water.
	start_batch()
	for ribbon in [Vector3(-.14,1.02,1.),Vector3(1.09,.29,.86),Vector3(-1.41,.2,.77),Vector3(.34,.46,1.14)]:
		var prev=[]
		for j in 23:
			var t=j/22.
			var drop=6.9-7.15*t*t
			var centre=Route.FALLS+Vector3(ribbon.x*(1.+t*t*.29),drop,(t*ribbon.z-1.)*3.23)
			var radius=Vector3(ribbon.y*(1.+.39*t*t),0.,.09*sin(5.*t))
			var row=[centre-radius,centre+radius]
			if j>0:
				for index in [0,1,3,0,3,2]:
					var side=index%2
					var along=t if index>=2 else (j-1)/22.
					mesh.set_uv(Vector2(side,along))
					mesh.add_vertex(row[side] if index>=2 else prev[side])
			prev=row
	var water=finish_batch("Cascade")
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://cascade.gdshader")
	water.material_override=paint
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Small clouds of spray expand as they rise from the plunge pool.
	start_batch()
	for j in 32:
		var p=Route.FALLS+Vector3(rng.randf_range(-1.7,1.7),.12,rng.randf_range(-.6,.65))
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			mesh.set_uv(uv)
			mesh.set_uv2(Vector2(float(j)/32.,.37+fmod(j*.47,.55)))
			mesh.add_vertex(p+Vector3(uv.x-.5,uv.y-.5,0.))
	var mist=finish_batch("Spray")
	var vapour=ShaderMaterial.new()
	vapour.shader=preload("res://spray.gdshader")
	mist.material_override=vapour
	mist.extra_cull_margin=2.
	mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
