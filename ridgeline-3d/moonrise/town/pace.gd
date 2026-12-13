extends RefCounted

# A replay is only a moving light. Sample actual footsteps in meadow
# coordinates with timestamps so a different frame rate keeps the same pace.
const SAMPLE=.06
const BO_TIME=12.
const ORDER=[3,2,1,0,5,4,6]
var best=PackedVector3Array()
var splits=PackedFloat32Array()
var path=PackedVector3Array()
var times=PackedFloat32Array()
var trace=PackedVector3Array()
var caught=PackedFloat32Array()
var pickups=[]
var enabled=true
var previous=0.
var personal=false

func read(data,fastest):
	best.clear()
	splits.clear()
	if fastest<=0.: return
	var points=data.get_value("town","lantern_path",PackedVector3Array())
	var stamps=data.get_value("town","lantern_splits",PackedFloat32Array())
	if not points is PackedVector3Array or not stamps is PackedFloat32Array: return
	if points.size()<2 or points.size()>400 or stamps.size()!=7: return
	var last=-1.
	for p in points:
		if not p.is_finite() or absf(p.x)>10. or p.y< -2.5 or p.y>12.: return
		if p.z<=last or p.z>22.01: return
		last=p.z
	if points[0].z!=0. or absf(last-fastest)>.011: return
	last=0.
	for t in stamps:
		if not is_finite(t) or t<=last or t>22.01: return
		last=t
	if absf(last-fastest)>.011: return
	best=points
	splits=stamps

func write(data):
	if best.is_empty(): return
	data.set_value("town","lantern_path",best)
	data.set_value("town","lantern_splits",splits)

func start(t,p):
	previous=t.fastest
	trace=PackedVector3Array([Vector3(p.x,p.z,0.)])
	caught=PackedFloat32Array()
	pickups.clear()
	personal=not best.is_empty()
	if personal:
		path=best
		times=splits
		return
	# Bo demonstrates a loop around the outside, then cuts to the middle.
	path=trace.duplicate()
	times=PackedFloat32Array()
	var distance=0.
	var here=Vector2(p.x,p.z)
	for id in ORDER:
		var next=t.OFFSETS[id]
		distance+=here.distance_to(next)
		path.append(Vector3(next.x,next.y,distance))
		here=next
	for i in range(1,path.size()):
		path[i].z*=BO_TIME/distance
		times.append(path[i].z)

func sample(p,t):
	if t-trace[-1].z>=SAMPLE: trace.append(Vector3(p.x,p.z,t))

func collect(id,t):
	caught.append(t)
	pickups.append(id)

func record(p):
	var stamp=caught[-1]
	if stamp>trace[-1].z: trace.append(Vector3(p.x,p.z,stamp))
	best=trace.duplicate()
	splits=caught.duplicate()

func at(t):
	var lo=0
	var hi=path.size()-1
	while hi-lo>1:
		var mid=(hi+lo)/2
		if path[mid].z<t: lo=mid
		else: hi=mid
	var f=clampf(inverse_lerp(path[lo].z,path[hi].z,t),0.,1.)
	var p=path[lo].lerp(path[hi],f)
	return Vector3(p.x,.92,p.y)
