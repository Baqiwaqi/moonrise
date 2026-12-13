extends "res://landscape.gd"

# Snowy crags at the sides of the course rise out of the mist. Keep their
# silhouettes irregular so the low flat landing areas remain unmistakable.
func build_ranges():
	rng.seed=121021
	var firs=[]
	for side in [-1,1]:
		for i in 12:
			var z=4.-i*14.+randf2(-5.,5.)
			var x=side*randf2(18.,27.)
			var y=randf2(60.,72.)-.046*z
			if i==1: x=side*16.8
			for j in 4:
				var p=Vector3(x+randf2(-3.,3.),y+randf2(-4.,2.),z+randf2(-3.,3.))
				var r=randf2(2.2,4.7)
				crag(p,r)
				for k in 4:
					var v=p+Vector3(randf2(-.52,.52)*r,-.15,randf2(-.52,.52)*r)
					firs.append([v,randf2(1.7,6.8)])
			crag(Vector3(x*1.83,randf2(68.,87.),z-8.),randf2(5.,10.))
			if i%2==1: crag(Vector3(side*randf2(9.8,13.7),randf2(55.,61.),z+3.),randf2(1.4,2.7))
	rock_mat.shader=preload("res://moonrise/frost.gdshader")
	rock_mat.set_shader_parameter("stone",ROCK)
	batch("Spires",rock_mat)
	for f in firs:
		var h=f[1]
		var rect=choose([Rect2(.001,.001,.354,.758),Rect2(.722,.001,.274,.758)])
		plant(f[0],h*rect.size.x/.758,h,rect,randf2(-.42,.42),randf2(.77,1.),3)
	plant_mat.shader=preload("res://moonrise/pines.gdshader")
	plant_mat.set_shader_parameter("atlas",preload("res://art/flora.png"))
	batch("Fir crowns",plant_mat)

func crag(p,r):
	at(p)
	var top=[]
	var foot=[]
	var base=[]
	var n=rng.randi_range(6,9)
	var lean=Vector3(randf2(-2.,2.),0.,randf2(-2.,2.))
	for k in n:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,TAU*k/n)*r*randf2(.77,1.1)
		top.append(p+dir*.82+Vector3.UP*randf2(-.68,.37))
		foot.append(p+dir+Vector3.DOWN*randf2(.76,2.4))
		base.append(Vector3(p.x,47.,p.z)+dir*1.37+lean)
	for k in n:
		var j=(k+1)%n
		var col=choose(rock_colors)
		tri(p,top[j],top[k],Color.WHITE)
		tri(top[k],top[j],foot[j],col)
		tri(top[k],foot[j],foot[k],col)
		tri(foot[k],foot[j],base[j],col)
		tri(foot[k],base[j],base[k],col)
