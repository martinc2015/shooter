extends "res://city.gd"
# Diagnostic scene: no player, crowd logic, input, audio or gameplay session.
var cam: Camera3D
var clothes: Node3D
var facade: Array[Node3D] = []
var phase := "street"
var elapsed := 0
func _ready() -> void:
	set_physics_process(false)
	rng.seed = 918302
	build_materials()
	build_atmosphere()
	district = load("res://shooter/district.gd").new()
	add_child(district)
	district.setup(self)
	shape(Vector3(0,-.09,0),Vector3(200,.18,200),"road")
	shape(Vector3(0,.073,0),Vector3(72,.145,15),"walk")
	for k in 4:
		building(Vector3((k-1)*15.5,0,0),14.,13.,[18.,27.,20.,30.][k],1,1,k,true)
	district.finish(self)
	submit_batches()
	for node in get_children():
		if node is VisualInstance3D or node==district:
			facade.append(node)
	clothes=Node3D.new()
	add_child(clothes)
	var mat=preload("res://crowd.gd").material(true)
	mat.set_shader_parameter("shooter",true)
	mat.set_shader_parameter("walk_frames",64)
	mat.set_shader_parameter("walk_time",0.0)
	mat.set_shader_parameter("portrait",true)
	mat.set_shader_parameter("fade_range",Vector2(-1.,-.5))
	for k in 3:
		var mm=MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=load("res://shooter/people/humano_%02d_cerca.res" % [1,7,23][k])
		mm.instance_count=1
		mm.set_instance_transform(0,Transform3D.IDENTITY)
		mm.set_instance_custom_data(0,Color(.35,1.,.12,0.))
		var model=MultiMeshInstance3D.new()
		model.multimesh=mm
		model.material_override=mat
		model.position=Vector3((k-1)*.70,0,0)
		model.rotation.y=-.12
		clothes.add_child(model)
	cam=Camera3D.new()
	add_child(cam)
	cam.current=true
	if OS.has_feature("web"):
		phase=str(JavaScriptBridge.eval("new URL(location.href).searchParams.get('view') || 'street'"))
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--view="):
				phase=arg.trim_prefix("--view=")
	select_view()
	if phase in ["ambient","sunlit","ambient-close"]:
		district._configure_airborne(3,OS.has_feature("web"))
		if phase=="ambient-close":
			# Two reproducible seeds for an inspection of the actual particle
			# material at street scale, not a density/performance measurement.
			district.airborne.multimesh.set_instance_custom_data(0,Color(.78,.46,.47,.91))
			district.airborne.multimesh.set_instance_custom_data(1,Color(.80,.48,.52,.40))
			district.airborne.multimesh.visible_instance_count=2
	set_process(true)
func select_view():
	var studio=phase in ["cloth","people","portrait"]
	clothes.visible=studio
	for node in facade: node.visible=not studio
	if studio:
		environment.background_mode=Environment.BG_COLOR
		environment.background_color=Color("#637080")
		sun.rotation_degrees=Vector3(-35,150,-10)
		sun.shadow_enabled=false
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.size=1.38 if phase=="cloth" else 2.22
		var y=1.17 if phase=="cloth" else .91
		cam.look_at_from_position(Vector3(0,y,-3.),Vector3(0,y,0))
		if phase=="portrait":
			cam.size=.46
			cam.look_at_from_position(Vector3(.16,1.61,-2.7),Vector3(0,1.61,0))
	elif phase=="ambient-close":
		cam.fov=46.
		cam.look_at_from_position(Vector3(1.02,1.76,12.0),Vector3(1.02,1.72,18.0))
	elif phase=="ambient":
		cam.fov=60.
		cam.look_at_from_position(Vector3(-1.7,1.73,11.6),Vector3(-9.,1.62,6.5))
	elif phase=="sunlit":
		cam.fov=66.
		cam.look_at_from_position(Vector3(15.0,1.73,16.6),Vector3(3.,1.35,10.))
	elif phase=="awning":
		cam.fov=60.
		cam.look_at_from_position(Vector3(11.,1.64,14.6),Vector3(15.9,2.29,6.5))
	elif phase=="near":
		cam.fov=64.
		cam.look_at_from_position(Vector3(-2.,1.77,12.0),Vector3(.3,2.15,6.5))
	else:
		cam.fov=65.
		cam.look_at_from_position(Vector3(-12.,2.6,29.),Vector3(3.,5.1,0))
func _process(_dt):
	elapsed+=1
	if elapsed==12 and OS.has_feature("web"):
		print("ART_READY ",phase)
	if elapsed==32:
		if phase in ["ambient","sunlit","ambient-close"]:
			print("AMBIENT_COUNT ",district.airborne.multimesh.visible_instance_count)
		print("ART_METRIC ",phase," prim=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
