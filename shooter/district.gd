extends Node3D
## Visual-only extension. Never register scenery in the path or hit databases.
const Mineral := preload("res://shooter/mineral.res")
const Paint := preload("res://shooter/paving.gdshader")
const Airborne := preload("res://shooter/airborne.gdshader")
const AIRBORNE_NATIVE := [0, 34, 64, 88]
const AIRBORNE_WEB := [0, 22, 38, 50]
var airborne: MultiMeshInstance3D
var center := Vector3.ZERO
var panes := {}
var reveals := {}
var street_normal := Vector2.ZERO
var frame_tint := Color.WHITE
var business := 0
var relief_batches: Array[MultiMeshInstance3D] = []
var covers := {}
var windows := preload("res://shooter/windows.gd").new()
var accents := {}
var entry_faces: Array = []
var trees := {}
var shrubs := {}
var shade := StandardMaterial3D.new()
var glass := ShaderMaterial.new()
var blocks: Array[Rect2] = []
var original_occlusion := false
var original_deband := false
var original_aa := 0
var original_sharpness := 0.
var armed := false

func setup(city) -> void:
	var viewport := get_viewport()
	original_occlusion = viewport.use_occlusion_culling
	original_deband = viewport.use_debanding
	original_aa = viewport.screen_space_aa
	original_sharpness = viewport.texture_mipmap_bias
	armed = true
	shade.vertex_color_use_as_albedo = true
	shade.roughness = .55
	shade.metallic = .19
	glass.shader = preload("res://shooter/glazing.gdshader")
	glass.set_shader_parameter("mineral",Mineral)
	add_child(windows)
	windows.setup()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://shooter/sky.gdshader")
	sky.set_shader_parameter("mineral",Mineral)
	var env: Environment = city.environment
	env.sky.sky_material = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.2
	env.tonemap_exposure = .90
	env.ambient_light_sky_contribution = .78
	env.ambient_light_color = Color("#e4eaf1")
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.01
	env.adjustment_contrast = 1.09
	env.adjustment_saturation = 1.04
	env.fog_enabled = true
	env.fog_density = .0017
	env.fog_light_color = Color("#aebdcb")
	env.fog_aerial_perspective = .31
	env.fog_sky_affect = .06
	env.glow_enabled = true
	env.set_glow_level(1, true)
	env.set_glow_level(2, true)
	env.set_glow_level(3, false)
	env.glow_strength = .82
	env.glow_bloom = .018
	env.glow_intensity = .18
	env.glow_hdr_threshold = 1.35
	city.sun.rotation_degrees = Vector3(-35,-162,0)
	city.sun.light_color = Color("#ffebd3")
	city.sun.light_energy = 2.18
	city.sun.light_angular_distance = .45
	for row in [
		["road","#525255",0,Vector2.ONE,.79], ["walk","#9d968d",4,Vector2(2.5,2.5),.78],
		["curb","#96938c",5,Vector2.ONE,.74], ["steel","#637782",6,Vector2(.55,.78),.48],
		["concrete","#b7ae9e",1,Vector2(.43,.71),.75], ["ochre","#a3674c",2,Vector2(3.85,12.5),.79],
		["stone","#8a8781",2,Vector2(.92,2.15),.76], ["ground_yellow","#efbb58",3,Vector2.ONE,.6],
		["ground_white","#e6e4cd",3,Vector2.ONE,.6]]:
		var mat := ShaderMaterial.new()
		mat.shader = Paint
		if row[2] in [0,3]:
			mat.set_shader_parameter("asphalt",preload("res://shooter/asphalt_diff.jpg"))
			mat.set_shader_parameter("relief",preload("res://shooter/asphalt_nor_gl.jpg"))
			mat.set_shader_parameter("finish_map",preload("res://shooter/asphalt_rough.jpg"))
		else:
			mat.set_shader_parameter("relief",preload("res://shooter/wall_normal.png"))
			mat.set_shader_parameter("finish_map",preload("res://shooter/wall_roughness.png"))
		mat.set_shader_parameter("mineral",Mineral)
		mat.set_shader_parameter("base",Color(row[1]))
		mat.set_shader_parameter("kind",row[2])
		mat.set_shader_parameter("courses",row[3])
		mat.set_shader_parameter("gloss",row[4])
		city.mats[row[0]] = mat

func _exit_tree() -> void:
	if armed:
		_restore_ssao_quality()
		var viewport := get_viewport()
		viewport.use_occlusion_culling = original_occlusion
		viewport.use_debanding = original_deband
		viewport.screen_space_aa = original_aa
		viewport.texture_mipmap_bias = original_sharpness

func _restore_ssao_quality() -> void:
	RenderingServer.environment_set_ssao_quality(
		ProjectSettings.get_setting("rendering/environment/ssao/quality",2),
		ProjectSettings.get_setting("rendering/environment/ssao/half_size",true),
		ProjectSettings.get_setting("rendering/environment/ssao/adaptive_target",.5),
		ProjectSettings.get_setting("rendering/environment/ssao/blur_passes",2),
		ProjectSettings.get_setting("rendering/environment/ssao/fadeout_from",50.),
		ProjectSettings.get_setting("rendering/environment/ssao/fadeout_to",300.))

func configure(city,level: int,advanced: bool) -> void:
	var env: Environment = city.environment
	var vp := get_viewport()
	var ultra := advanced and level == 3
	# DLC3 daylight: one directional shadow is sufficient under street fixtures.
	# Six point-light shadow views per lamp were the dominant Ultra crowd cost.
	if advanced and level >= 2:
		vp.msaa_3d = Viewport.MSAA_2X if level == 2 else Viewport.MSAA_4X
		city.get_node("Peatones").lod_distances = Vector3(8,28,82) if level == 2 else Vector3(12,36,96)
		city.sun.directional_shadow_max_distance = 104. if level == 2 else 136.
		RenderingServer.directional_shadow_atlas_set_size(2048 if level == 2 else 4096,false)
		if level == 2:
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM,true,.5,2,50.,300.)
		else:
			_restore_ssao_quality()
	vp.use_debanding = advanced and level >= 1
	vp.texture_mipmap_bias = -.16 if level >= 2 else (-.06 if level == 1 else 0.)
	vp.use_occlusion_culling = advanced
	# Preserve the shadow budget; recover cool detail in the shaded facades
	# through the same sky fill instead of introducing another light.
	var fill := level == 1 or level == 2
	env.ambient_light_energy = (.73 if advanced else .82) if fill else (.60 if level == 0 else .50)
	env.tonemap_exposure = .95 if fill else .90
	# Compatibility loses more detail in deep shade after tone mapping.
	city.sun.shadow_opacity = .86 if fill and city.graphics.web else 1.0
	env.ssao_enabled = advanced and level >= 1
	env.ssao_radius = .48
	env.ssao_intensity = 2.74
	env.ssao_light_affect = .29
	env.ssao_detail = .85
	env.ssil_enabled = ultra
	env.ssil_intensity = .78
	env.ssil_sharpness = .62
	env.ssr_enabled = ultra
	env.ssr_max_steps = 72
	env.ssr_fade_in = .08
	env.ssr_fade_out = 1.8
	env.volumetric_fog_enabled = ultra
	env.volumetric_fog_density = .0020
	env.volumetric_fog_length = 92.
	env.volumetric_fog_albedo = Color("#ddd3c5")
	env.volumetric_fog_sky_affect = .18
	env.volumetric_fog_anisotropy = .35
	env.fog_density = .0010 if ultra else (.0017 if level >= 1 else .0019)
	env.fog_aerial_perspective = .48 if level >= 2 else .36
	env.fog_sun_scatter = .095
	env.fog_light_color = Color("#b0c2d6")
	env.glow_enabled = advanced and level >= 1
	env.glow_intensity = .24 if level >= 2 else (.20 if level == 1 else .12)
	env.glow_strength = .84
	env.glow_bloom = .014 if ultra else (.009 if level >= 2 else .0)
	env.glow_hdr_threshold = 1.28 if ultra else 1.38
	env.adjustment_brightness = 1.015 if level >= 2 else 1.0
	env.adjustment_contrast = (1.04 if advanced else 1.0) if fill else (1.08 if level == 3 else 1.06)
	env.adjustment_saturation = 1.0
	city.sun.shadow_bias = .018
	city.sun.shadow_normal_bias = .64
	city.sun.shadow_blur = 1.18 if level >= 2 else .68
	city.sun.light_energy = 2.12 if level >= 2 else 2.06
	city.sun.directional_shadow_split_1 = .072
	city.sun.directional_shadow_split_2 = .196
	city.sun.directional_shadow_split_3 = .48
	city.sun.directional_shadow_blend_splits = true
	# Sunlit streets only need a local wash directly below a fixture. Keep
	# contact shadows at the curb without rendering six views of the crowd.
	for lamp in city.lamps:
		lamp.omni_range = 5.4 if level >= 2 else 5.1
		lamp.light_energy = .60 if level >= 2 else .53
		lamp.light_indirect_energy = .8
		lamp.shadow_enabled = false
	city.get_node("Peatones").configure_shooter(blocks,level)
	_configure_airborne(level, city.graphics.web)
	windows.shards.quality = level
	for detail in relief_batches:
		detail.lod_bias = ([.24,.35,.55,.8] if city.graphics.web else [.48,.8,1.2,1.8])[level]

func _configure_airborne(level: int, web: bool) -> void:
	var count: int = (AIRBORNE_WEB if web else AIRBORNE_NATIVE)[level]
	if count > 0 and not is_instance_valid(airborne):
		var particles := MultiMesh.new()
		particles.mesh = QuadMesh.new()
		particles.transform_format = MultiMesh.TRANSFORM_3D
		particles.use_custom_data = true
		particles.instance_count = int(AIRBORNE_NATIVE.back())
		# Independent visual seed: does not consume any city or crowd randomness.
		var seeds := RandomNumberGenerator.new()
		seeds.seed = 187228
		for i in particles.instance_count:
			particles.set_instance_transform(i, Transform3D.IDENTITY)
			particles.set_instance_custom_data(i, Color(seeds.randf(), seeds.randf(), seeds.randf(), seeds.randf()))
		var material := ShaderMaterial.new()
		material.shader = Airborne
		# Match the existing directional light; no new emitter or light node.
		material.set_shader_parameter("daylight", get_parent().sun.global_transform.basis.z.normalized())
		airborne = MultiMeshInstance3D.new()
		airborne.name = "ParticulasAmbiente"
		airborne.material_override = material
		airborne.multimesh = particles
		airborne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		airborne.ignore_occlusion_culling = true
		# World-space vertex placement stays inside the playable district + fade.
		airborne.custom_aabb = AABB(Vector3(-128, -1, -128), Vector3(256, 6, 256))
		add_child(airborne)
	if is_instance_valid(airborne):
		airborne.multimesh.visible_instance_count = count
		airborne.visible = count > 0

func pane(cell: Vector2i,p: Vector3,size: Vector3,mat: String) -> void:
	var x := size.x < size.z
	var normal := Vector3.RIGHT if x else Vector3.BACK
	if (p-center).dot(normal)<0:
		normal = -normal
	var b := Basis(Vector3.UP,atan2(normal.x,normal.z))
	var width := size.z if x else size.x
	var tf := Transform3D(b.scaled_local(Vector3(width,size.y,1)),p+normal*minf(size.x,size.z)*.5)
	if not panes.has(cell):
		panes[cell] = []
	# Projecting reveals only on the two street elevations. Leave the
	# ballistic plane, registration order and perforation mask untouched.
	if normal.x*street_normal.x+normal.z*street_normal.y>0.:
		if not reveals.has(cell):
			reveals[cell] = []
		var depth := 1.65 if p.y<3. else 1.22
		var casing := Transform3D(tf.basis.scaled_local(Vector3(1,1,depth)),tf.origin)
		reveals[cell].append([casing,frame_tint])
	var seed := fposmod(p.x*11.41+p.y*17.77+p.z*3.117,1.)
	if p.y<3.:
		# Six bits of seed plus two of shop type, robust to GL byte rounding.
		var use := business if x else (business+2)%4
		seed = (float(64*use)+floorf(seed*64.))/255.
	var heat := .5 if mat=="window_warm" else (1. if mat=="window_cool" else .0)
	panes[cell].append([tf,windows.register(tf,Color(seed,1. if p.y<3. else 0.,heat))])

func box(cell: Vector2i, base: Transform3D,p: Vector3,s: Vector3,c: Color) -> void:
	if not accents.has(cell):
		accents[cell] = []
	accents[cell].append([base*Transform3D(Basis.from_scale(s),p),c.srgb_to_linear()])

# One static body per district cell, never one per window.
func barrier(cell: Vector2i,base: Transform3D,p: Vector3,s: Vector3,c: Color):
	box(cell,base,p,s,c)
	if not covers.has(cell):
		var body := StaticBody3D.new()
		body.collision_layer = 32
		body.collision_mask = 0
		add_child(body)
		covers[cell] = body
	var col := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = s
	col.shape = volume
	col.transform = base.translated_local(p)
	covers[cell].add_child(col)

# A single opaque quad batch for decorative entry faces. Thin trim sat flush
# against masonry: its rear faces and cascade shadows provided no readable
# shape. Keep the front, plus only the exposed faces needed by deep fittings.
# Extra bits select top (1), underside (2), left (4), right (8), back (16).
func _entry_part(base: Transform3D, pos: Vector3, size: Vector3, color: Color, extra: int = 0) -> void:
	var t := base.translated_local(pos)
	var c := color.srgb_to_linear()
	var face := Transform3D(Basis.from_scale(Vector3(size.x,size.y,1.)),Vector3(0,0,size.z*.5))
	entry_faces.append([t*face,c])
	if extra & 3:
		for signum: int in [1,-1]:
			if (extra & (1 if signum == 1 else 2)) != 0:
				var axis := Basis(Vector3.RIGHT,-signum*PI*.5).scaled_local(Vector3(size.x,size.z,1.))
				entry_faces.append([t*Transform3D(axis,Vector3(0,signum*size.y*.5,0)),c])
	if extra & 12:
		for signum: int in [-1,1]:
			if (extra & (4 if signum == -1 else 8)) != 0:
				var axis := Basis(Vector3.UP,signum*PI*.5).scaled_local(Vector3(size.z,size.y,1.))
				entry_faces.append([t*Transform3D(axis,Vector3(signum*size.x*.5,0,0)),c])
	if extra & 16:
		var rear := Basis(Vector3.UP,PI).scaled_local(Vector3(size.x,size.y,1.))
		entry_faces.append([t*Transform3D(rear,Vector3(0,0,-size.z*.5)),c])

func _street_entry(front: Transform3D, length: float, typ: int) -> void:
	var x := length * (.1015 if typ % 2 == 0 else -.1015)
	var frame := front.translated_local(Vector3(x,0,.24))
	var wood := Color("#855a40")
	var bronze := Color("#c39659")
	var enamel := Color("#426c67")
	var blue := Color("#435769")
	var cream := Color("#cfc0a3")
	var finish: Color = [cream, wood, enamel, blue][typ]
	var leaf := minf(1.12, length*.082)
	# Set back the actual clear glass by framing it; never add a glass plane.
	_entry_part(frame,Vector3(0,.19,.16),Vector3(leaf*2.+.22,.09,.40),cream, 13)
	for side in [-1.,1.]:
		_entry_part(frame,Vector3(leaf*side,1.39,.07),Vector3(.12,2.43,.20),finish, 12)
		_entry_part(frame,Vector3(leaf*.52*side,.445,.062),Vector3(leaf*.9,.38,.10),finish.darkened(.15))
		# Escutcheon and bar share one low-poly extrusion against the glazing.
		_entry_part(frame,Vector3(.12*side,1.225,.169),Vector3(.045,.36,.15),bronze, 12)
	_entry_part(frame,Vector3(0,1.36,.08),Vector3(.060,2.26,.16),finish, 12)
	_entry_part(frame,Vector3(0,2.55,.09),Vector3(leaf*2.+.16,.115,.22),finish, 3)
	if typ == 0:
		# An ashlar segmental head: blocks turn along the chord, not on a decal.
		for i in 7:
			var a := lerpf(-.99,.99,float(i)/6.)
			var v := frame.translated_local(Vector3(sin(a)*leaf*1.13,2.55+.34*cos(a),.105))
			v.basis = v.basis.rotated(v.basis.z,-atan2(.34*sin(a),leaf*1.13*cos(a)))
			_entry_part(v,Vector3.ZERO,Vector3(leaf*.34,.14 if i != 3 else .22,.215),cream, 1)
	elif typ == 1:
		# Timber transom and recessed panels. Studs are omitted at this scale.
		for side in [-1.,1.]:
			_entry_part(frame,Vector3(leaf*.51*side,2.73,.095),Vector3(.056,.29,.18),wood)
			_entry_part(frame,Vector3(leaf*.52*side,.45,.115),Vector3(leaf*.69,.222,.034),wood.lightened(.13))
		_entry_part(frame,Vector3(0,2.89,.095),Vector3(leaf*2.+.23,.10,.24),wood, 3)
	elif typ == 2:
		# A shop's fabric canopy. Inclined alternating panels, a separate valance
		# and a thin lip read as stretched canvas rather than a flat concrete slab.
		var width := minf(4.40, length*.32)
		var pitch := frame.translated_local(Vector3(0,2.78,.88))
		pitch.basis = pitch.basis.rotated(front.basis.x,.29)
		for i in 7:
			var cx := (i-3)*width/7.
			var stripe := Color("#f0e1bd") if i%2 == 1 else Color("#76a99c")
			_entry_part(pitch,Vector3(cx,0,0),Vector3(width/7.+.001,.058,1.76),stripe, 3)
			if i % 2 == 1:
				_entry_part(frame,Vector3(cx,2.444,1.734),Vector3(width/7.,.175,.028),stripe)
		_entry_part(frame,Vector3(0,2.444,1.705),Vector3(width,.175,.035),enamel, 16)
	else:
		# Deep steel portal and a floating brushed transom facing the street.
		_entry_part(frame,Vector3(0,2.76,.18),Vector3(leaf*2.+.44,.24,.52),blue, 15)
		_entry_part(frame,Vector3(0,2.625,.39),Vector3(leaf*2.+.36,.03,.045),cream)

func tower(cell: Vector2i,p: Vector3,w: float,d: float,h: float,sx: float,sz: float,typ: int) -> void:
	center = p
	street_normal = Vector2(sx,sz)
	business = typ
	var pigment: Color = [Color("#b6aa96"),Color("#766457"),Color("#ccb395"),Color("#455764")][typ]
	frame_tint = pigment.darkened(.14*fposmod(p.x*.081+p.z*.13,1.)).srgb_to_linear()
	# Convex interior only. The stepped upper floors do not fill the footprint.
	var hull := BoxOccluder3D.new()
	hull.size = Vector3(w-.7,3.84+h*.72,d-.7)
	blocks.append(Rect2(Vector2(p.x-w*.5,p.z-d*.5),Vector2(w,d)).grow(-.18))
	if not OS.has_feature("web"):
		var instance := OccluderInstance3D.new()
		instance.occluder = hull
		instance.position = p+Vector3.UP*hull.size.y*.5
		add_child(instance)
	var dark := Color("#293235")
	var stone := Color("#bfaf93")
	var metal := Color("#737675")
	var paint: Color = [Color("#206266"),Color("#723b31"),Color("#304452"),Color("#243e37")][typ]
	# Rooftop equipment (visual only).
	var roof := Transform3D(Basis.IDENTITY,p)
	box(cell,roof,Vector3(w*.12,h+1.2,0),Vector3(w*.28,.9,d*.22),Color("#7f8688"))
	box(cell,roof,Vector3(-w*.18,h+1.0,d*.08),Vector3(w*.16,.5,d*.14),Color("#6f777a"))
	box(cell,roof,Vector3(0,h+.45,0),Vector3(w*.92,.12,d*.92),stone.darkened(.15))
	for side in [-1,1]:
		box(cell,roof,Vector3(0,h+.65,d*.45*side),Vector3(w*.916,.32,.11),metal)
		box(cell,roof,Vector3(w*.452*side,h+.65,0),Vector3(.11,.32,d*.90),metal)
	if typ == 2 and h<36.:
		var aerial := roof.translated_local(Vector3(-w*.24,h+.6,d*.23))
		box(cell,aerial,Vector3(0,1.58,0),Vector3(.05,3.16,.05),metal)
		for y in [2.43,2.78,3.12]:
			box(cell,aerial,Vector3(0,y,0),Vector3(1.28,.045,.045),dark)
	for face in 2:
		var normal := Vector3(0,0,sz) if face == 0 else Vector3(sx,0,0)
		var length := w if face == 0 else d
		var tf := Transform3D(Basis(Vector3.UP,atan2(normal.x,normal.z)),p+normal*(d if face==0 else w)*.5)
		# One readable entrance, on the main street side only. Limit tiny
		# fittings to central architecture rather than increasing distant LOD.
		if face == 0 and p.length_squared() < 72.*72.:
			_street_entry(tf,length,typ)
		# Limestone plinth, fascia and recessed fluted pilasters.
		box(cell,tf,Vector3(0,.3,.03),Vector3(length,.28,.15),dark)
		box(cell,tf,Vector3(0,3.61,.055),Vector3(length,.64,.14),paint)
		var facade_h := h*.72
		var bays := (length-.55)/5.
		# Office fins, residential piers and articulated stone capitals.
		var pier: Color = [stone,Color("#9e988e"),Color("#8f6552"),metal][typ]
		for bay in 6:
			if typ==2 and bay in [1,2,3,4]:
				continue
			if typ==1 and bay in [1,4]:
				continue
			var at := (bay-2.5)*bays
			var depth := .47 if typ==3 else .29
			var breadth := .105 if typ==3 else (.39 if typ==0 else .24)
			box(cell,tf,Vector3(at,4.05+facade_h*.5,-.29+depth*.5),Vector3(breadth,facade_h,depth),pier)
			if typ==0:
				box(cell,tf,Vector3(at,4.47,-.08),Vector3(.51,.38,.48),stone.darkened(.17))
				box(cell,tf,Vector3(at,3.84+facade_h,-.12),Vector3(.57,.31,.43),stone)
		box(cell,tf,Vector3(0,4.19,-.015),Vector3(length+.41,.11,.46),pier)
		box(cell,tf,Vector3(0,4.30,-.064),Vector3(length+.19,.08,.34),dark)
		if typ!=3:
			box(cell,tf,Vector3(0,4.17+facade_h,.038),Vector3(length+.46,.17,.52),pier)
			box(cell,tf,Vector3(0,4.33+facade_h,.12),Vector3(length+.62,.14,.61),stone)
		for signum in [-1,1]:
			var x: float = (length*.5-.47)*signum
			box(cell,tf,Vector3(x,1.93,.084),Vector3(.58,3.66,.19),stone)
			for k in 4:
				box(cell,tf,Vector3(x+(k-1.5)*.107,1.91,.19),Vector3(.043,3.21,.038),metal)
		# Rainwater pipe, brackets and service panel stay in the accent batch.
		if p.length()<74. and (face+typ)%2==0:
			var pipe_x := length*.5-.125
			var pipe_color := Color("#626360") if typ!=2 else Color("#694939")
			box(cell,tf,Vector3(pipe_x,2.1,.212),Vector3(.092,3.9,.085),pipe_color)
			for y in [.42,1.36,2.78,3.85]:
				box(cell,tf,Vector3(pipe_x,y,.211),Vector3(.125,.055,.124),dark)
			var cabinet := tf.translated_local(Vector3(-length*.5+.46,.86,.24))
			box(cell,cabinet,Vector3.ZERO,Vector3(.43,.56,.096),dark)
			box(cell,cabinet,Vector3(0,0,.051),Vector3(.40,.53,.016),metal)
			for vent in 5:
				box(cell,cabinet,Vector3(0,.18-.031*vent,.064),Vector3(.27,.013,.018),dark)
			box(cell,cabinet,Vector3(.14,-.04,.068),Vector3(.034,.044,.018),dark)
		if face == 1:
			box(cell,tf,Vector3(0,3.61,.68),Vector3(length*.52,.65,.12),dark)
			# Awnings and storefront depth near street level.
			barrier(cell,tf,Vector3(0,2.48,.86),Vector3(length*.82,.09,1.18),paint.darkened(.08))
			# Keep the valance above the display instead of bisecting it.
			var reach := length*.82
			for side in [-1,1]:
				var brace := tf.translated_local(Vector3(side*reach*.475,2.71,.82))
				brace.basis = brace.basis.rotated(tf.basis.x,.41)
				box(cell,brace,Vector3.ZERO,Vector3(.042,.043,1.36),dark)
			box(cell,tf,Vector3(0,2.402,1.43),Vector3(reach,.15,.06),paint)
			if typ in [0,1]:
				for stripe in 12:
					var column := (stripe-5.5)*reach/12.
					box(cell,tf,Vector3(column,2.402,1.447),Vector3(reach/24.,.15,.036),stone)
					box(cell,tf,Vector3(column,2.48,.86),Vector3(reach/24.,.098,1.19),stone)
			box(cell,tf,Vector3(0,2.355,.17),Vector3(reach,.075,.16),dark)
			for side in [-1,1]:
				box(cell,tf,Vector3(side*length*.38,1.2,.34),Vector3(.10,2.1,.16),dark)
			if p.length()<70:
				var title: String = ["BOTÁNICA","PANADERÍA","BARRIO SUR","CAFÉ CENTRAL"][typ]
				get_parent().place_sign(title,tf*Vector3(0,3.6,.755),tf.basis.get_euler().y,48,.009,"gold")
		for f in range(0,int((h*.72-.3)/2.55),2):
			var y := 4.33+2.55*f
			if face == 0 and p.length()<63. and typ%2==0 and absf(y-maxf(8.5,h*.30)) < 3.45:
				continue
			var span := length*.54
			var off := 0. if typ%2==0 else (.17*length if f%4==0 else -.17*length)
			var bal := tf.translated_local(Vector3(off,y,0))
			barrier(cell,bal,Vector3(0,0,.34),Vector3(span,.185,1.35),stone)
			barrier(cell,bal,Vector3(0,.56,.91),Vector3(span,.83,.067),paint)
			box(cell,bal,Vector3(0,-.12,.18),Vector3(span*.98,.06,.34),dark)
			for side in [-1,1]:
				barrier(cell,bal,Vector3(side*(span*.5-.04),.57,.37),Vector3(.082,.85,1.17),dark)
			for rail in 3:
				box(cell,bal,Vector3((rail-1)*span*.48,.64,.964),Vector3(.065,1.05,.066),metal)
			barrier(cell,bal,Vector3(0,1.16,.96),Vector3(span,.061,.074),metal)
			if f <= 4:
				for post in [-2,-1,1,2]:
					box(cell,bal,Vector3(post*span*.16,.61,1.006),Vector3(.032,1.05,.038),metal)
				box(cell,bal,Vector3(0,.215,.984),Vector3(span,.034,.051),dark)
				box(cell,bal,Vector3(-span*.32,.94,.97),Vector3(1.42,.28,.36),Color("#a55b43"))
				if not shrubs.has(cell):
					shrubs[cell] = []
				shrubs[cell].append([bal*Transform3D(Basis.from_scale(Vector3(.40,.24,.34)),Vector3(-span*.32,.455,1.01)),Color.WHITE])
			# Small AC / utility box for facade depth.
			if f % 4 == 2:
				var ac := bal.translated_local(Vector3(span*.28,-.42,.18))
				box(cell,ac,Vector3.ZERO,Vector3(.69,.42,.42),Color("#b0b4ae"))
				box(cell,ac,Vector3(-.067,0,.212),Vector3(.47,.31,.012),dark)
				for grille in 5:
					box(cell,ac,Vector3(-.067,.06*(grille-2),.226),Vector3(.47,.026,.035),metal)
		# Suspended shop flag, beyond head height.
		if face == 0 and p.length()<63. and typ%2==0:
			continue
		var blade := tf.translated_local(Vector3(-length*.39,4.67,.83))
		box(cell,blade,Vector3(0,.87,-.55),Vector3(.08,.07,1.14),metal)
		box(cell,blade,Vector3.ZERO,Vector3(.18,1.68,.93),paint)
		for k in 4:
			box(cell,blade,Vector3(0,(k-1.5)*.32,0),Vector3(.2,.14,.44-.075*k),stone)

func tree(cell: Vector2i,p: Vector3) -> void:
	if not trees.has(cell):
		trees[cell] = []
	var s := 1.+.155*sin(p.x+p.z)
	trees[cell].append([Transform3D(Basis(Vector3.UP,p.x).scaled(Vector3.ONE*s),p),Color.WHITE])
	var t := Transform3D(Basis.IDENTITY,p)
	for j in 4:
		box(cell,t,Vector3(0,.27+.071*j,0),Vector3(2.075,.046,2.075),Color("#966646"))

func batch(list: Array,mesh: Mesh,mat: Material,custom: bool,shadows: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.mesh = mesh
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not custom
	mm.use_custom_data = custom
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i,list[i][0])
		if custom:
			mm.set_instance_custom_data(i,list[i][1])
		else:
			mm.set_instance_color(i,list[i][1])
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = mm
	visual.material_override = mat
	if not shadows:
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	return visual

func finish(city) -> void:
	var quad := QuadMesh.new()
	var casing := preload("res://shooter/surround.gd").new().build()
	var trim := ShaderMaterial.new()
	trim.shader = preload("res://shooter/joinery.gdshader")
	trim.set_shader_parameter("mineral",Mineral)
	for list in reveals.values():
		relief_batches.append(batch(list,casing,trim,false,false))
	reveals.clear()
	for list in panes.values():
		batch(list,quad,glass,true,false)
	if not entry_faces.is_empty():
		batch(entry_faces,quad,shade,false,false)
		entry_faces.clear()
	var grove := preload("res://shooter/grove_mesh.res")
	var leaves := ShaderMaterial.new()
	leaves.shader = preload("res://shooter/leaves.gdshader")
	var shrub := preload("res://shooter/grove.gd").new().build_shrub()
	# Street furniture: simple benches and bins near building corners (visual only).
	var street_cell := Vector2i(999,999)
	var furniture := StaticBody3D.new()
	furniture.collision_layer = 16 # debris only, excluded from sight and player
	furniture.collision_mask = 0
	add_child(furniture)
	if not accents.has(street_cell):
		accents[street_cell] = []
	var bench_mat := Color("#6b6258").srgb_to_linear()
	var bin_mat := Color("#59656b").srgb_to_linear()
	for i in range(mini(blocks.size(), 120)):
		var rect: Rect2 = blocks[i]
		if i % 3 != 0:
			continue
		var p := Vector3(rect.position.x + rect.size.x * .5, 0, rect.end.y + 1.2)
		var b := Transform3D(Basis.IDENTITY,p)
		accents[street_cell].append([b*Transform3D(Basis.from_scale(Vector3(1.1,.08,.42)),Vector3(0,.44,0)),bench_mat])
		accents[street_cell].append([b*Transform3D(Basis.from_scale(Vector3(.08,.42,.38)),Vector3(-.48,.22,0)),bench_mat])
		accents[street_cell].append([b*Transform3D(Basis.from_scale(Vector3(.08,.42,.38)),Vector3(.48,.22,0)),bench_mat])
		accents[street_cell].append([b*Transform3D(Basis.from_scale(Vector3(.28,.52,.28)),Vector3(.95,.26,.12)),bin_mat])
		# Slats follow the original seat footprint.
		for row in 4:
			box(street_cell,b,Vector3(0,.48,.102*row-.155),Vector3(1.09,.022,.091),Color("#86634c"))
		for side in [-1,1]:
			box(street_cell,b,Vector3(.49*side,.519,0),Vector3(.042,.145,.34),Color("#343c40"))
		box(street_cell,b,Vector3(.95,.524,.12),Vector3(.306,.047,.306),Color("#39413e"))
		box(street_cell,b,Vector3(.95,.549,.12),Vector3(.207,.007,.209),Color("#151a18"))
		for offset in [Vector3(0,.44,0),Vector3(.95,.26,.12)]:
			var col := CollisionShape3D.new()
			var box_shape := BoxShape3D.new()
			box_shape.size = Vector3(1.1,.08,.42) if offset.x==0 else Vector3(.28,.52,.28)
			col.shape = box_shape
			col.position = p+offset
			furniture.add_child(col)
	for list in shrubs.values():
		batch(list,shrub,leaves,false,false)
	shrubs.clear()
	for list in trees.values():
		batch(list,grove,leaves,false,true)
	for list in accents.values():
		batch(list,city.meshes.box,shade,false,true)
	trees.clear()
	accents.clear()
	panes.clear()
	windows.finish(glass)
