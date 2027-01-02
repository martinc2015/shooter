extends SceneTree
## Verifies only the neutral environmental draw batch. No city session is loaded.
const District := preload("res://shooter/district.gd")

class Stage extends Node3D:
	var sun: DirectionalLight3D
	var environment := Environment.new()
	var mats := {}

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		quit(1)

func run() -> void:
	var stage := Stage.new()
	root.add_child(stage)
	stage.sun = DirectionalLight3D.new()
	stage.add_child(stage.sun)
	stage.sun.rotation_degrees = Vector3(-35,-162,0)
	stage.environment.sky = Sky.new()
	for web in [false,true]:
		var district = District.new()
		stage.add_child(district)
		district.setup(stage)
		var expected := [0,22,38,50] if web else [0,34,64,88]
		district._configure_airborne(0,web)
		expect(not is_instance_valid(district.airborne),"Bajo no crea el lote")
		district._configure_airborne(1,web)
		var initial: MultiMeshInstance3D = district.airborne
		var material := initial.material_override as ShaderMaterial
		expect(initial.multimesh.instance_count==88,"Capacidad de lote")
		expect(initial.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Sin pasadas de sombra")
		var dir: Vector3 = material.get_shader_parameter("daylight")
		expect(dir.is_equal_approx(stage.sun.global_transform.basis.z.normalized()),"Luz ambiental coherente")
		for level in [1,2,3,2,1,0,3]:
			district._configure_airborne(level,web)
			expect(initial==district.airborne,"No recrear lotes al cambiar de perfil")
			expect(initial.multimesh.visible_instance_count==expected[level],"Cantidad de partículas original")
			expect(initial.visible==(level>0),"Visibilidad del lote")
		district.queue_free()
		await process_frame
	stage.queue_free()
	await process_frame
	print("PARTÍCULAS AMBIENTALES: perfiles Windows/Web, dirección solar y reutilización OK")
	quit()
