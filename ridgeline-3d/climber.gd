extends Node3D
# The model faces -Z. All limbs share the same two-bone solver on land and rock.
const INK = "192132"
const JACKET = "ee4b16"
const SKIN = "d68a5c"
var gear: Node3D
var chalk: Node3D
var chest: Node3D
var hips: Node3D
var head: Node3D
var limbs := []
var hands := []
var boots := []
var toes := []
var materials := {}
var patches=[]

func part(parent:Node3D,kind:String,col:String,where:Vector3,dims:Vector3,angle=0.):
	var obj=MeshInstance3D.new()
	var shape
	if kind=="box":
		shape=BoxMesh.new()
	elif kind=="round":
		shape=SphereMesh.new()
		shape.radial_segments=10
		shape.rings=5
	elif kind=="limb" or kind=="coat":
		shape=CylinderMesh.new()
		shape.radial_segments=9
		shape.height=1.
		shape.top_radius=.51 if kind=="limb" else .59
		shape.bottom_radius=.40 if kind=="limb" else .48
		shape.rings=1
	obj.mesh=shape
	if not materials.has(col):
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://cloth.gdshader")
		mat.set_shader_parameter("tint",Color(col))
		materials[col]=mat
	obj.material_override=materials[col]
	parent.add_child(obj)
	obj.position=where
	obj.scale=dims
	obj.rotation.z=angle
	return obj

func node(parent):
	var n=Node3D.new()
	parent.add_child(n)
	return n

func build():
	hips=node(self)
	chest=node(self)
	head=node(chest)
	gear=node(chest)
	chalk=node(chest)
	part(hips,"round",INK,Vector3.ZERO,Vector3(.418,.285,.28))
	part(chest,"coat",JACKET,Vector3(0,.248,0),Vector3(.43,.48,.29))
	part(chest,"round","c63613",Vector3(0,.47,.03),Vector3(.5,.188,.35))
	part(chest,"round","fa6721",Vector3(0,.52,.085),Vector3(.42,.169,.31))
	part(chest,"box","9a341e",Vector3(0,.24,-.151),Vector3(.018,.39,.024))
	part(chest,"coat","912c1b",Vector3(0,.026,0),Vector3(.431,.05,.30))
	head.position=Vector3(0,.548,-.028)
	part(head,"round",SKIN,Vector3(0,.103,-.022),Vector3(.275,.312,.262))
	# Jacket yoke, seams and the little embroidered summit on its back.
	for s in [-1,1]:
		part(chest,"box","b9321b",Vector3(s*.088,.351,.138),Vector3(.191,.021,.022),.25*s)
		part(chest,"box","ffd589",Vector3(s*.027,.279,.155),Vector3(.018,.094,.016),.63*s)
		part(chest,"round","cd401a",Vector3(.153*s,.136,.096),Vector3(.028,.172,.028),.07*s)
	part(head,"round","36242a",Vector3(0,.161,.017),Vector3(.308,.313,.311))
	part(head,"round","442831",Vector3(0,.208,-.056),Vector3(.297,.19,.228))
	part(head,"round","442831",Vector3(-.052,.216,-.114),Vector3(.206,.146,.114),.31)
	part(head,"round",SKIN,Vector3(0,.098,-.152),Vector3(.043,.056,.052))
	part(head,"box","773835",Vector3(0,.048,-.143),Vector3(.056,.01,.012))
	part(gear,"box","152f32",Vector3(0,.237,.213),Vector3(.403,.505,.227))
	part(gear,"round","214844",Vector3(0,.267,.277),Vector3(.478,.569,.273))
	part(gear,"box","305952",Vector3(0,.192,.355),Vector3(.313,.26,.121))
	part(gear,"round","386860",Vector3(0,.432,.285),Vector3(.488,.20,.27))
	part(gear,"box","172e34",Vector3(0,.303,.415),Vector3(.29,.021,.014))
	part(gear,"box","132e32",Vector3(0,.098,.419),Vector3(.279,.012,.014))
	part(gear,"box","ce833c",Vector3(0,.223,.42),Vector3(.062,.062,.015),PI/4.)
	part(gear,"box","f4bf53",Vector3(-.224,.175,.273),Vector3(.081,.225,.124))
	part(gear,"round","24373c",Vector3(-.222,.29,.269),Vector3(.074,.042,.083))
	part(chalk,"coat",INK,Vector3(0,.061,0),Vector3(.432,.046,.33))
	part(chalk,"coat","2d928b",Vector3(0,.012,.181),Vector3(.195,.197,.183))
	part(chalk,"round",INK,Vector3(0,.108,.174),Vector3(.227,.058,.206))
	part(chalk,"round","ecdfbe",Vector3(0,.12,.17),Vector3(.188,.05,.171))
	for s in [-1,1]:
		part(gear,"box","142b30",Vector3(s*.168,.142,.337),Vector3(.027,.199,.171))
		part(gear,"box","cd8945",Vector3(s*.169,.129,.428),Vector3(.039,.032,.011))
		part(gear,"box","4c7b66",Vector3(s*.082,.46,.413),Vector3(.083,.012,.008))
		part(head,"round","4f3026",Vector3(s*.068,.213,.072),Vector3(.144,.149,.112),s*.39)
		part(head,"round",SKIN,Vector3(s*.138,.104,-.041),Vector3(.05,.074,.042))
		part(head,"round",INK,Vector3(s*.055,.12,-.142),Vector3(.02,.028,.021))
		part(gear,"box","172c33",Vector3(s*.138,.378,.407),Vector3(.03,.207,.025))
		part(gear,"box","d2944a",Vector3(s*.138,.364,.416),Vector3(.052,.045,.02))
		part(gear,"round","183737",Vector3(s*.19,.361,-.07),Vector3(.083,.4,.205),-s*.08)
		part(gear,"box","fff0b7",Vector3(s*.02,.457,.421),Vector3(.018,.059,.009),s*.68)
		var shoe=node(self)
		boots.append(shoe)
		part(shoe,"round","673c29",Vector3(0,.071,-.042),Vector3(.162,.16,.28))
		part(shoe,"round",INK,Vector3(0,.029,-.05),Vector3(.168,.063,.286))
		toes.append(part(shoe,"box","c67e32",Vector3(0,.088,.012),Vector3(.139,.052,.129)))
		var palm=part(self,"round",SKIN,Vector3.ZERO,Vector3(.109,.145,.098))
		hands.append(palm)
		part(palm,"round",SKIN,Vector3(-s*.41,.01,-.14),Vector3(.48,.6,.54),s*.3)
		part(shoe,"box","dfa443",Vector3(0,.083,.086),Vector3(.121,.026,.014))
		for arm in [false,true]:
			var col=JACKET if arm else "24334a"
			var lower="ec5317" if arm else "213049"
			var w=.151 if arm else .206
			var upper_bone=part(self,"limb",col,Vector3.ZERO,Vector3(w,1,w))
			var lower_bone=part(self,"limb",lower,Vector3.ZERO,Vector3(w*.84,1,w*.84))
			var joint=part(self,"round",lower,Vector3.ZERO,Vector3.ONE*w*.89)
			var root=part(self,"round",col,Vector3.ZERO,Vector3.ONE*w)
			limbs.append([upper_bone,lower_bone,joint,root])

	# Buttons, hair, straps, etc. move rigidly with their parent. Bake them
	# once so they share a draw in both the colour and shadow passes.
	var painted=ShaderMaterial.new()
	painted.shader=preload("res://cloth.gdshader")
	for parent in [chest,head,gear,chalk,boots[0],boots[1]]:
		combine(parent,painted)
	# A sewn badge for each clean wall, carried into future walks.
	for i in 3:
		var patch=node(gear)
		patch.position=Vector3((i-1)*.083,.113,.414)
		part(patch,"box","132934",Vector3.ZERO,Vector3(.077,.059,.015))
		part(patch,"box",["f5c055","e7643d","79e0ca"][i],Vector3(0,0,.009),Vector3(.064,.046,.006))
		for s in [-1,1]:
			part(patch,"box","153737",Vector3(.01*s,0,.015),Vector3(.008,.035,.005),s*.61)
		combine(patch,painted)
		patches.append(patch)
		patch.visible=false
	materials.clear()

func badges(clean):
	for k in patches.size(): patches[k].visible=clean[k]

func combine(parent,painted):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece in parent.get_children():
		if not piece is MeshInstance3D or piece in toes: continue
		var data=piece.mesh.surface_get_arrays(0)
		var inverse=piece.basis.inverse().transposed()
		surface.set_color(piece.material_override.get_shader_parameter("tint"))
		for index in data[Mesh.ARRAY_INDEX]:
			surface.set_normal((inverse*data[Mesh.ARRAY_NORMAL][index]).normalized())
			surface.add_vertex(piece.transform*data[Mesh.ARRAY_VERTEX][index])
		piece.free()
	surface.index()
	var group=MeshInstance3D.new()
	group.mesh=surface.commit()
	group.material_override=painted
	parent.add_child(group)

func bone(mesh,a:Vector3,b:Vector3):
	var y=(a-b).normalized()
	var x=y.cross(Vector3.BACK).normalized()
	if x.length_squared()<.01: x=Vector3.RIGHT
	var z=x.cross(y).normalized()
	var w=mesh.scale.x
	mesh.transform=Transform3D(Basis(x*w,y*(a.distance_to(b)+.03),z*w),(a+b)*.5)

func solve(i,a:Vector3,b:Vector3,pole:Vector3,length:float):
	var diff=b-a
	var bend=pole.slide(diff.normalized()).normalized()
	var middle=(a+b)*.5+bend*sqrt(maxf(.0004,length*length-diff.length_squared()*.25))
	var parts=limbs[i]
	bone(parts[0],a,middle)
	bone(parts[1],middle,b)
	parts[2].position=middle
	parts[3].position=a

func pose(body:Vector3,feet:Array,palms:Array,tilt:float,wall:bool,breath:float,packed:bool,pitch:float=NAN):
	gear.visible=packed
	chalk.visible=not packed
	hips.position=body
	chest.position=body+Vector3.UP*breath
	if is_nan(pitch): pitch=-.155 if wall else -.08
	chest.rotation=Vector3(pitch,0,tilt)
	head.rotation.x=.32 if wall else .1
	for k in 2:
		var s=2*k-1
		boots[k].position=feet[k]
		boots[k].rotation.y=-s*.26 if wall else -s*.06
		boots[k].scale=Vector3(.86,.76,.9) if not packed else Vector3.ONE
		toes[k].visible=packed
		hands[k].position=palms[k]
		var shoulder=chest.transform*Vector3(s*.217,.427,0)
		var hip=body+Vector3(s*.112,0,0)
		var ankle=feet[k]+Vector3(0,.103,.015)
		solve(k*2,hip,ankle,Vector3(s*1.9,0,-1) if wall else Vector3(s*.09,0,-1),.408)
		solve(k*2+1,shoulder,palms[k],Vector3(s,-1,.6) if wall else Vector3(s*.2,0,1),.321)

# A planted foot travels back in local space at ground speed. Only the
# returning foot lifts, and each boot samples the surface below its sole.
func walk(t:float,pace:float,amount:float,packed=true,surface=null,stride=.67,slope=0.,turn=0.,brace=0.,stance=null):
	# When sprinting, a longer step spends less of its cycle in contact.
	# This keeps the foot moving at ground speed without stretching the legs.
	var run=smoothstep(.8,1.31,stride)*amount if stance else 0.
	var contact_time=1.-.332*run
	var sway=.022*sin(pace)*amount
	var up=.89-amount*(.024+.014*cos(2.*pace))-.036*run*cos(2.*pace-1.6)
	var feet=[]
	var palms=[]
	for s in [-1,1]:
		var f=fposmod(pace/PI+(1. if s<0 else 0.),2.)
		var swing=maxf(0.,f-contact_time)/(2.-contact_time)
		var travel=f-.5*contact_time if f<contact_time else (.5-smoothstep(0.,1.,swing))*contact_time
		var z=travel*stride*amount
		var lift=sin(swing*PI)*amount*(.123+.12*absf(slope)+.052*smoothstep(.69,.85,stride))
		var foot=Vector3(s*.121,lift+.137*run*sin(swing*PI)*(1.-swing),z)
		if stance: foot=stance.call(foot,int(s>0),swing)
		if surface:
			var p=transform*foot
			foot.y+=surface.call(p.x,-p.z)-position.y+.006
		feet.append(foot)
		var arm_swing=cos(PI*f+.5*run)*amount
		palms.append(Vector3(s*.31+sway,.758+.065*absf(arm_swing)+run*(.18-.091*arm_swing),-.07+.32*arm_swing-.088*run))
		var reach=sqrt(maxf(.04,.813*.813-(foot.z+.015)**2-(foot.x-s*.112-sway)**2))
		up=minf(up,foot.y+.103+reach)
	pose(Vector3(sway,up-.17*brace,0),feet,palms,-sway+.13*turn,false,.009*sin(t*3),packed)
	chest.rotation.x-=.31*slope+.13*smoothstep(.69,.85,stride)*amount+.64*brace
	chest.rotation.y=.087*cos(pace)*amount
	head.rotation.y=turn*.48
	if brace<=0.: return
	head.rotation.x+=.45*brace
	# On steep rock each palm travels back with the opposite boot while
	# planted, then clears the surface as the hiker reaches up again.
	for k in 2:
		var s=2*k-1
		var f=fposmod(pace/PI+k,2.)
		var swing=maxf(0.,f-1.)
		var travel=f-.5 if f<1. else .5-smoothstep(0.,1.,swing)
		var contact=Vector3(s*.295,0.,-.627+travel*stride)
		var q=transform*contact
		contact.y=surface.call(q.x,-q.z)-position.y+.056+.16*sin(PI*swing)
		var shoulder=chest.transform*Vector3(s*.217,.427,0.)
		var grip=palms[k].lerp(contact,brace)
		hands[k].position=shoulder+(grip-shoulder).limit_length(.639)
		solve(k*2+1,shoulder,hands[k].position,Vector3(s*.84,.12,1),.321)
