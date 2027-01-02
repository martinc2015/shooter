extends SceneTree
## Validate frame geometry and GPU instance data without user settings.
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var city = load("res://city.tscn").instantiate()
	city.graphics.config_path = "user://render_contract.cfg"
	city.crowd_route_seed = 1020
	root.add_child(city)
	var district = city.district
	var windows = district.windows
	check(windows.poses.size()==13607, "Conteo de vidrios")
	check(district.relief_batches.size()==16, "Un lote de marcos por manzana")
	var rings := 0
	for batch in district.relief_batches:
		rings += batch.multimesh.instance_count
		check(batch.multimesh.mesh==district.relief_batches[0].multimesh.mesh, "Malla común")
		check(batch.material_override==district.relief_batches[0].material_override, "Material común")
	# Dummy does not retain mesh arrays, so inspect the generator directly.
	var frame = preload("res://shooter/surround.gd").new()
	frame.build()
	check(frame.vertices.size()==144 and frame.indices.size()==24, "Tres niveles de sección")
	for vertex in frame.vertices:
		check(maxf(absf(vertex.x),absf(vertex.y))>.47, "Marco fuera de la abertura")
	var crowd = city.get_node("Peatones")
	check(crowd.contact_shadows.instance_count==900, "Capacidad de apoyos")
	var gpu := DisplayServer.get_name()!="headless"
	if not gpu:
		print("Sin GPU, no se comprueba la lectura de los atributos de instancia")
	var npc: Dictionary = crowd.walkers[0].duplicate()
	npc.stride_phase = .42
	npc.speed_factor = .61
	npc.route_velocity = Vector2(1.23*npc.wide*.61,0)
	npc.gait.a = 118./128.
	check(crowd.shared_material.get_shader_parameter("direct_phase"), "Fase directa en LOD cercano")
	check(crowd.far_material.get_shader_parameter("direct_phase"), "Fase directa en LOD lejanos")
	for sample in [Vector2(-8.,21.375),Vector2(0.,600.),Vector2(8.,3600.)]:
		npc.yaw_rate = sample.x
		crowd.walk_time = sample.y
		crowd.visible_slots.fill(0)
		crowd.contact_count = 0
		crowd._push_visible(npc,npc.render_pos,0)
		check(crowd.contact_count==1, "Apoyo del LOD cercano")
		if not gpu:
			continue
		var gait: Color = crowd.batches[npc.type].get_instance_custom_data(0)
		check(roundi(gait.a*128.)==118, "Conservar adornos en giros")
		check(absf(gait.g-.61)<.001, "Cadencia real")
		check(absf(gait.r-.42)<.001, "Continuidad de fase")
		var contact: Color = crowd.contact_shadows.get_instance_custom_data(0)
		check(absf(contact.r-gait.r)<.001, "Fase de apoyo")
	print("Marcos ",rings," / vidrios ",windows.poses.size()," / fallos ",failures)
	city.queue_free()
	await process_frame
	quit(1 if failures else 0)
