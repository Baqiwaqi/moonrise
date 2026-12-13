extends RefCounted

# The route stays in the central runnel, where the ice has a single depth
# at each (x, y). Keep the generated vertices so contact follows every facet.
const WIDTH=.219
const CENTER=22
const TIP=Vector3(0,.34,-.238)
const TOE=Vector3(0,.04,-.19)
var columns=[]
var shelves={}

func face(x,y):
	var ray=Vector3(x,y,4.)
	var band=floori(x/WIDTH)+CENTER
	for i in range(band-1,band+2):
		var left=columns[i]
		var right=columns[i+1]
		for j in range(1,left.size()):
			if left[j].y<y or left[j-1].y>y: continue
			# Same diagonal as Scenery.quad.
			var hit=Geometry3D.ray_intersects_triangle(ray,Vector3.FORWARD,left[j-1],left[j],right[j])
			if hit==null:
				hit=Geometry3D.ray_intersects_triangle(ray,Vector3.FORWARD,left[j-1],right[j],right[j-1])
			if hit!=null: return hit
	# A ray on a shared edge may miss both triangles by a rounding error.
	var stripe=columns[band]
	for j in range(1,stripe.size()):
		if stripe[j].y>=y:
			var a=stripe[j-1]
			var b=stripe[j]
			return Vector3(x,y,lerpf(a.z,b.z,inverse_lerp(a.y,b.y,y)))
	return Vector3(x,y,stripe[-1].z)

func boot(step,x,height,side):
	if shelves.has(step):
		var ledge=shelves[step]
		for j in range(1,ledge.size()):
			var a=ledge[j-1]
			var b=ledge[j]
			if x<=b.x:
				var lip=a.lerp(b,inverse_lerp(a.x,b.x,x))
				return lip+Vector3(0,.006,-.052)
	var toe=TOE.rotated(Vector3.UP,-side*.26)
	return face(x+toe.x,height+toe.y)-toe

func stance(step,x,height):
	var feet=[]
	var tips=[]
	for side in [-1,1]:
		feet.append(boot(step,x+.236*side,height,side))
		tips.append(face(x+.36*side,height+1.67))
	var center=face(x,height+.86)
	var back=maxf(center.z+.365,(feet[0].z+feet[1].z)*.5+.205)
	return {"root":Vector3(x,height,back),"feet":feet,"tips":tips}

# Correct the torso first. Extremities planted in ice must not slide as
# the hips shift, and the two-bone solver should never stretch the limbs.
func balance(body,feet,hands,tilt,breath,pitch):
	var chest=Basis.from_euler(Vector3(pitch,0.,tilt))
	for pass_index in 4:
		for i in 2:
			var side=i*2-1
			var ankle=feet[i]+Vector3(0,.103,.015)
			var hip=ankle-Vector3(side*.112,0.,0.)
			body=hip+(body-hip).limit_length(.812)
			var shoulder=hands[i]-chest*Vector3(.217*side,.427,0.)-Vector3.UP*breath
			body=shoulder+(body-shoulder).limit_length(.638)
	return body

# Two high steps below the rim, then transfer one boot at a time onto
# the snow. Cache the four footholds once at the last strike.
func top_out(stance,lead,lip):
	var high=[]
	var landing=[]
	var edge=[]
	var start=stance.root
	var center=clampf(start.x,-1.,.28)
	for i in 2:
		var s=2*i-1
		var active=s==lead
		var x=lerpf(start.x,center,.26)+s*.23
		high.append(boot(-1,x,start.y+(.58 if active else 1.04),s))
		var ledge=face(x,lip-.146)
		edge.append(Vector3(x+.08*s,lip+.09,ledge.z+.26))
		landing.append(Vector3(center+s*.16,lip,ledge.z-(.28 if active else .37)))
	return {"high":high,"edge":edge,"landing":landing,"end":(landing[0]+landing[1])*.5}

func mantle_root(stance,top,t):
	var start=stance.root
	var root=start.lerp(top.end,smoothstep(1.13,2.1,t))
	root.y=start.y+.54*smoothstep(.15,.80,t)+.53*smoothstep(.64,1.35,t)+.77*smoothstep(1.13,2.13,t)
	root.z+=.094*sin(PI*smoothstep(.0,1.4,t))
	return root

func mantle_foot(stance,top,i,active,t):
	var lift=smoothstep(.04,.41,t) if active else smoothstep(.41,.94,t)
	var over=smoothstep(.94,1.48,t) if active else smoothstep(1.48,2.1,t)
	var toe=stance.feet[i].lerp(top.high[i],lift)
	toe+=Vector3(0,.15,.19)*sin(PI*lift)
	# Keep the boot out in front until the toe clears the lip.
	var step=toe.lerp(top.landing[i],smoothstep(.44,1.,over))
	step.y=lerpf(toe.y,top.landing[i].y,smoothstep(0.,.61,over))+.14*sin(PI*over)
	step.z+=.323*sin(PI*over)
	return step

func mantle_grip(grip,top,i,active,t,root):
	var plant=smoothstep(.47,.86,t) if active else smoothstep(.19,.62,t)
	var release=smoothstep(1.31,1.85,t) if active else smoothstep(1.46,2.04,t)
	var palm=grip.lerp(top.edge[i],plant)+Vector3(0,.17,.18)*sin(PI*plant)
	var s=2*i-1
	return (palm-root).lerp(Vector3(s*.36,.82,-.1),release)
