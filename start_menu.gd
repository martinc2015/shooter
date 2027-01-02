extends "res://direct_start.gd"

const COVER_PATH := "res://assets/portada/cazador.webp"
const Options := preload("res://graphics_options.gd")
var graphics := preload("res://graphics.gd").new()
var options: Options
var play: Button
var settings: Button
var starting := false
var layout: VBoxContainer
var cover: TextureRect
var footer: Label

func _ready() -> void:
	_prepare_display()
	var backdrop := ColorRect.new()
	backdrop.color = Color("#101c24")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 24
	layout.offset_right = -24
	layout.offset_top = 12
	layout.offset_bottom = -12
	var title := _label("CAZADOR", 48, Color("#f4e9d5"))
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color",Color("#172027"))
	layout.add_child(title)
	var subtitle := _label("BUENOS AIRES", 15, Color("#e0af75"))
	layout.add_child(subtitle)
	cover = TextureRect.new()
	cover.name = "ImagenPortada"
	cover.texture = _cover_texture()
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cover.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(cover)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	layout.add_child(buttons)
	play = _button("Jugar", true)
	buttons.add_child(play)
	settings = _button("Configuración", false)
	buttons.add_child(settings)
	play.pressed.connect(_play)
	graphics.level = graphics.read_level()
	options = Options.new(graphics)
	add_child(options)
	options.visibility_changed.connect(_sync_buttons)
	options.closed.connect(play.grab_focus)
	settings.pressed.connect(options.open)
	footer = _label(_build_caption(), 15, Color("#aebbc2"))
	footer.name = "DatosVersion"
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(footer)
	resized.connect(_fit_menu)
	get_window().size_changed.connect(_fit_menu)
	_fit_menu()
	play.grab_focus()
	if not OS.has_feature("web") and DisplayServer.get_name()!="headless":
		RenderingServer.frame_post_draw.connect(_warm_district,CONNECT_ONE_SHOT)
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("window").call("cazandoLoadStage","portada")

# Godot keeps a virtual canvas for input and graphics; only the menu adapts.
func _fit_menu() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var portrait := graphics.touch_web and size.y > size.x
	layout.alignment = BoxContainer.ALIGNMENT_CENTER if portrait else BoxContainer.ALIGNMENT_BEGIN
	cover.size_flags_vertical = Control.SIZE_FILL if portrait else Control.SIZE_EXPAND_FILL
	var cover_height := 0.0
	if portrait and cover.texture != null:
		var available_width := maxf(1.0, size.x + layout.offset_right - layout.offset_left)
		cover_height = minf(available_width / cover.texture.get_size().aspect(), size.y * 0.46)
	cover.custom_minimum_size.y = cover_height

	# Use CSS pixels on Web, not the backing store enlarged by devicePixelRatio.
	var displayed := Vector2(get_window().size)
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		displayed = Vector2(float(browser.innerWidth), float(browser.innerHeight))
	var scale_ratio := minf(displayed.x / size.x, displayed.y / size.y)
	if scale_ratio > 0.0:
		footer.add_theme_font_size_override("font_size", clampi(ceili(13.0 / scale_ratio), 15, 48))

# Keep the original WebP in the pack rather than transcoding the already
# compressed source to a much larger lossless texture. Decode the same pixels
# once on entry; the texture is owned by the menu, not a permanent preload.
func _cover_texture() -> ImageTexture:
	var image := Image.new()
	var error := image.load_webp_from_buffer(FileAccess.get_file_as_bytes(COVER_PATH))
	if error != OK:
		push_error("No se pudo leer la portada: %s" % error_string(error))
		return null
	return ImageTexture.create_from_image(image)

func _warm_district():
	if not starting:
		_prefetch(graphics.level)

func _label(caption: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",size)
	return label

func _button(caption: String, primary: bool) -> Button:
	var button := Button.new()
	button.name = caption
	button.text = caption
	button.custom_minimum_size = Vector2(228, 110 if graphics.touch_web else 56)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size",(30 if primary else 27) if graphics.touch_web else (24 if primary else 21))
	for entry in [["normal","#88592e"],["hover","#aa743b"],["pressed","#68441f"]]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(entry[1]) if primary else Color(entry[1]).lerp(Color("#26343e"),.85)
		style.set_corner_radius_all(9)
		style.set_border_width_all(1)
		style.border_color = Color("#c3925c") if primary else Color("#607582")
		button.add_theme_stylebox_override(entry[0],style)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("#6cebf1")
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(9)
	button.add_theme_stylebox_override("focus", focus)
	return button

func _sync_buttons() -> void:
	play.disabled = starting or options.visible
	settings.disabled = starting or options.visible

func _play() -> void:
	if starting or options.visible:
		return
	if pending.is_empty():
		_prefetch(graphics.level)
	starting = true
	_sync_buttons()
	# Capture pointer in the actual desktop browser gesture. Mobile audio
	# is similarly unlocked by the shared entry point.
	if OS.has_feature("web") and not Touch.enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not await _start_game():
		starting = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_sync_buttons()
		play.grab_focus()

func _input(event: InputEvent) -> void:
	if not starting and not options.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		options.open()
		get_viewport().set_input_as_handled()

func _build_caption() -> String:
	const BUILD := "res://build_info.json"
	if FileAccess.file_exists(BUILD):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILD))
		if data is Dictionary and data.has_all(["version","date","author"]):
			return "v%s   •   %s   •   %s" % [data.version,data.date,data.author]
	return "Versión de desarrollo"
