extends SceneTree
## Render a repeatable inspection of all 40 active meshes, without taking
## control of a game session or running any route or physics logic.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Se requiere un escritorio aislado con GPU.")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	var path := args[0] if args.size() else "res://.godot/perfiles"
	root.size = Vector2i(1920,1080)
	var gallery = load("res://tests/visual_gallery/gallery.gd").new()
	root.add_child(gallery)
	gallery.phase = "portrait"
	gallery.select_view()
	var mat: ShaderMaterial = gallery.clothes.get_child(0).material_override
	mat.set_shader_parameter("fine_detail",true)
	mat.set_shader_parameter("relief",load("res://assets/peatones/relieve_hd.webp" if ResourceLoader.exists("res://assets/peatones/relieve_hd.webp") else "res://assets/peatones/relieve.webp"))
	for n in gallery.clothes.get_children(): n.free()
	# Stagger the rows in depth so torsos never obscure the next row.
	for i in 40:
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = load("res://shooter/people/humano_%02d_cerca.res" % i)
		mm.instance_count = 1
		mm.set_instance_transform(0,Transform3D.IDENTITY)
		mm.set_instance_custom_data(0,Color(.35,1.,.12,0.))
		var m = MultiMeshInstance3D.new()
		m.material_override = mat
		m.multimesh = mm
		m.position = Vector3((4.5-i%10)*.31,(1.5-floori(i/10.))*.405,-.61*floori(i/10.))
		m.rotation.y = -.16
		gallery.clothes.add_child(m)
	gallery.cam.look_at_from_position(Vector3(0,1.61,-4.),Vector3(0,1.61,0))
	gallery.cam.size = 1.78
	for v in ["todos","cuerpos","cara","perfil","paso","apoyo"]:
		if v=="cuerpos":
			for m in gallery.clothes.get_children():
				var i = m.get_index()
				m.position = Vector3((4.5-i%10)*.64,0,0)
				m.visible = i<10
			gallery.cam.position.y = .96
			gallery.cam.size = 3.62
		if v=="cara":
			for m in gallery.clothes.get_children():
				var k = [1,7,10,22,35].find(m.get_index())
				m.visible = k>=0
				m.position = Vector3((2-k)*.325,0,0)
			gallery.cam.position.y = 1.47
			gallery.cam.size = .92
		if v=="perfil":
			for m in gallery.clothes.get_children(): m.rotation.y = -.92
		if v in ["paso","apoyo"]:
			for m in gallery.clothes.get_children():
				m.position.x*=1.9 if v=="paso" else 1.
				m.rotation.y = -1.36
			gallery.cam.position.y = .94
			gallery.cam.size = 1.94
			mat.set_shader_parameter("walk_time",.15 if v=="paso" else .4)
		for j in 6: await RenderingServer.frame_post_draw
		var output := "%s-%s.png" % [path,v]
		if root.get_texture().get_image().save_png(output)!=OK:
			push_error("No se pudo escribir "+output)
			quit(1)
			return
		print(output)
	quit()
