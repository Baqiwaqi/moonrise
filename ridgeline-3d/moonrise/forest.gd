extends "res://landscape.gd"

# Outer envelope of each painted fir, from the leader to the lowest skirt.
# The narrower upper strips avoid drawing empty corners across the sky.
const PROFILE=[
	Vector2(.0,.082),Vector2(.16,.33),Vector2(.38,.47),
	Vector2(.72,.5),Vector2(.945,.5)
]
const SIDES=7
var roots=PackedVector3Array()

func plant(p:Vector3,w:float,h:float,region:Rect2,rot:float,shade:float,count:int,offset=.5):
	if count!=3 or region.position.y>.77:
		super.plant(p,w,h,region,rot,shade,count,offset)
		return
	if clearing(p.x,-p.z): return
	at(p)
	# Vary the outline independently of the scatter RNG, which also lays
	# out the trails, rocks and collision circles.
	var seed_angle=p.x*3.13+p.z*1.72
	var spread=w*(.97+.113*cos(seed_angle))
	var lean=Vector3(sin(seed_angle),0,cos(seed_angle*1.83))*.032*h
	var snow=.54+.29*sin(seed_angle*2.7)
	for j in count:
		var theta=rot+PI*j/count
		var sway=sin(seed_angle*1.73+j*2.094)
		var prev=-1
		for row in PROFILE:
			var height=1.-row.x
			var turn=theta+.19*sway*sin(height*5.+j)
			var dir=Vector3(cos(turn),0,sin(turn))
			var center=p+Vector3.UP*h*height+lean*height*height
			var base=vertices.size()
			for side in [-1,0,1]:
				var distance=side*row.y
				var reach=spread*distance*(1.+.093*sway*side)
				var dy=h*(.037*sway-.031)*absf(distance)*sin(height*PI)
				vertices.append(center+dir*reach+Vector3.UP*dy)
				texcoords.append(region.position+Vector2(.5+distance,row.x)*region.size)
				normals.append((Vector3.UP+dir*side*.85).normalized())
				# Red is the old shade, green is snow load, blue is exposure.
				colors.append(Color(shade,snow,absf(distance)*2.,.5))
			if prev>=0:
				for k in 2:
					for idx in [prev+k,prev+k+1,base+k+1,prev+k,base+k+1,base+k]:
						indices.append(idx)
			prev=base
	trunk(p,h,rot,lean,shade)

func trunk(p,h,rot,lean,shade):
	var radius=minf(.33,.041+.022*h)
	roots.append(Vector3(p.x,-p.z,radius))
	var base=vertices.size()
	for j in SIDES:
		var angle=rot+j*TAU/SIDES
		var dir=Vector3(cos(angle),0,sin(angle))
		for y in [0.,.37]:
			var r=radius*(1.-1.28*y)*(.98+.09*sin(j*3.7))
			vertices.append(p+dir*r+lean*y*y+Vector3.UP*(h*y-.12))
			texcoords.append(Vector2(.154+.047*float(j%4)/3.,.746-y*.063))
			normals.append(dir)
			colors.append(Color(shade,y/.37,0.,0.))
	for j in SIDES:
		var a=base+2*j
		var b=base+2*((j+1)%SIDES)
		for idx in [a,b,b+1,a,b+1,a+1]: indices.append(idx)

# Reduce distant snowfields to half resolution along each axis. A fan
# along the perimeter retains every shared edge, including the corners.
var grids={}

func emit(label,mat,cast,arrays,lods={}):
	if mat==ground_mat:
		var rows=arrays[Mesh.ARRAY_VERTEX].size()/(SPAN+1)
		if rows>=7 and rows%2==1:
			if not grids.has(rows): grids[rows]=distant_grid(rows)
			lods={.054:grids[rows]}
	super.emit(label,mat,cast,arrays,lods)

func distant_grid(rows:int):
	var w=SPAN+1
	var out=PackedInt32Array()
	for r in range(0,rows-1,2):
		for c in range(0,SPAN,2):
			var a=r*w+c
			var b=a+2*w
			if r>0 and r<rows-3 and c>0 and c<SPAN-2:
				out.append_array(PackedInt32Array([a,b,b+2,a,b+2,a+2]))
				continue
			var edge=[a]
			if c==0: edge.append(a+w)
			edge.append(b)
			if r==rows-3: edge.append(b+1)
			edge.append(b+2)
			if c==SPAN-2: edge.append(a+w+2)
			edge.append(a+2)
			if r==0: edge.append(a+1)
			for i in edge.size():
				out.append(a+w+1)
				out.append(edge[i-1])
				out.append(edge[i])
	return out
