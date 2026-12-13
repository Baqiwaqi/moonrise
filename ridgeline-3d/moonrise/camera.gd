extends RefCounted

var original=Transform3D.IDENTITY
var original_fov=65.
var show_hiker=true
var previous_visibility=true
var yaw=0.
var pitch=0.
var fov=65.
var grid=false
var notice=""
var age=0.
var particles={}

func enter(g):
	g.open("camera")
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	original=g.camera.global_transform
	fov=g.camera.fov
	original_fov=fov
	previous_visibility=g.hiker.visible
	show_hiker=previous_visibility
	yaw=0.
	pitch=0.
	grid=false
	notice=""
	for emitter in g.find_children("*","CPUParticles3D",true,false):
		particles[emitter]=emitter.speed_scale
		emitter.speed_scale=0.

func leave(g):
	g.camera.global_transform=original
	g.camera.fov=original_fov
	g.hiker.visible=previous_visibility
	for emitter in particles:
		if is_instance_valid(emitter): emitter.speed_scale=particles[emitter]
	particles.clear()
	g.photo=false
	g.open("")

func input(g,e):
	if e is InputEventMouseMotion:
		yaw-=e.relative.x*.0022*fov/65.
		pitch=clampf(pitch-e.relative.y*.0022*fov/65.,-1.13,1.13)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: fov=maxf(20.,fov-3.)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: fov=minf(92.,fov+3.)
		if e.button_index==MOUSE_BUTTON_LEFT: save(g)
	if e is InputEventKey and not e.echo and e.pressed:
		match e.keycode:
			KEY_P,KEY_ESCAPE: leave(g)
			KEY_H: g.photo=not g.photo
			KEY_G: grid=not grid
			KEY_R:
				yaw=0.
				pitch=0.
				fov=original_fov
			KEY_SPACE,KEY_ENTER: save(g)
			KEY_V:
				if previous_visibility:
					show_hiker=not show_hiker
					g.hiker.visible=show_hiker

func update(g,dt):
	age+=dt
	yaw+=(g.key(KEY_LEFT)-g.key(KEY_RIGHT))*dt*fov/65.
	pitch=clampf(pitch+(g.key(KEY_UP)-g.key(KEY_DOWN))*dt*fov/65.,-1.13,1.13)
	fov=clampf(fov+(g.key(KEY_S)-g.key(KEY_W))*dt*37.,20.,92.)
	g.camera.basis=Basis(Vector3.UP,yaw)*original.basis*Basis(Vector3.RIGHT,pitch)
	g.camera.fov=fov
	g.hud.queue_redraw()

func save(g):
	if g.taking_photo or DisplayServer.get_name()=="headless": return
	g.taking_photo=true
	g.hud.visible=false
	await RenderingServer.frame_post_draw
	var image=g.get_viewport().get_texture().get_image()
	g.hud.visible=true
	var folder=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("Moonrise")
	var error=DirAccess.make_dir_recursive_absolute(folder)
	if error==OK:
		var file=Time.get_datetime_string_from_system(false,true).replace(":","-")
		error=image.save_png(folder.path_join("%s-%d.png"%[file,Time.get_ticks_msec()]))
	g.taking_photo=false
	age=0.
	notice="Saved to Pictures / Moonrise" if error==OK else "Could not save photo"
	if error==OK: g.sounds.tone(741,.13)
