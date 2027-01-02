extends ColorRect

const Graphics := preload("res://graphics.gd")
signal quality_changed(index: int)
signal closed
var choices: Array[Button] = []
var status: Label
var automatic: Button
var graphics: Graphics
var profile_grid: GridContainer
var scales: OptionButton
var resume: Button

func _init(settings: Graphics) -> void:
	graphics = settings
	name = "OpcionesGraficas"
	color = Color("#071019f5")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12 if graphics.touch_web else 18)
	center.add_child(box)
	var platform := "WEB  /  WebGL 2.0" if graphics.web else "WINDOWS  /  " + RenderingServer.get_current_rendering_method().replace("forward_plus","Forward+").replace("gl_compatibility","Compatibility")
	option_label(box, platform, 20 if graphics.touch_web else 16, Color("#6cebf1"))
	option_label(box, "Opciones gráficas", 36, Color.WHITE)
	profile_grid = GridContainer.new()
	profile_grid.columns = 5
	profile_grid.add_theme_constant_override("h_separation", 12)
	profile_grid.add_theme_constant_override("v_separation", 12)
	profile_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(profile_grid)
	var group := ButtonGroup.new()
	for i in Graphics.LABELS.size():
		var button := Button.new()
		button.text = "%d   %s" % [i+1, graphics.LABELS[i]]
		button.custom_minimum_size = Vector2(126, 52)
		button.add_theme_font_size_override("font_size", 20)
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_color_override("font_pressed_color",Color("#6cebf1"))
		button.pressed.connect(select_level.bind(i))
		profile_grid.add_child(button)
		choices.append(button)
	automatic = Button.new()
	automatic.text = "Automático"
	automatic.custom_minimum_size = Vector2(144, 52)
	automatic.add_theme_font_size_override("font_size", 20)
	automatic.add_theme_color_override("font_pressed_color", Color("#6cebf1"))
	automatic.toggle_mode = true
	automatic.button_group = group
	automatic.pressed.connect(select_auto)
	profile_grid.add_child(automatic)
	status = option_label(box, "", 22 if graphics.touch_web else 16, Color("#d3e5e9"))
	scales = OptionButton.new()
	scales.add_theme_font_size_override("font_size", 20)
	for label in ["Escala 3D del perfil","Escala 3D al 70 %","Escala 3D al 85 %","Escala 3D al 100 %"]:
		scales.add_item(label)
	scales.select([0.,.7,.85,1.].find(graphics.render_scale))
	scales.item_selected.connect(func(index: int):
		var error := graphics.save_scale([0.,.7,.85,1.][index])
		quality_changed.emit(graphics.level)
		status.text = "Escala guardada" if error==OK else "Escala aplicada solo en esta sesión")
	box.add_child(scales)
	resume = Button.new()
	resume.add_theme_font_size_override("font_size", 20)
	resume.text = "Volver" if graphics.touch_web else "Volver   ·   Esc"
	resume.custom_minimum_size.y = 46
	resume.pressed.connect(close)
	box.add_child(resume)
	# Keep keyboard navigation inside the visible panel.
	resume.focus_next = resume.get_path_to(choices[0])
	choices[0].focus_previous = choices[0].get_path_to(resume)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("#f5d09b")
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(5)
	for control in choices + [automatic, scales, resume]:
		control.add_theme_stylebox_override("focus", focus)
		control.add_theme_font_size_override("font_size", 26 if graphics.touch_web else 20)
		control.add_theme_color_override("font_color", Color("#f2f4f6"))
		control.add_theme_color_override("font_pressed_color", Color("#6cebf1"))
		control.add_theme_color_override("font_hover_pressed_color", Color("#6cebf1"))
		for entry in [["normal", "#243341", "#435a69"], ["hover", "#31485b", "#7190a0"], ["pressed", "#153b45", "#6cebf1"], ["hover_pressed", "#214e58", "#6cebf1"]]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color(entry[1])
			style.border_color = Color(entry[2])
			style.set_corner_radius_all(6)
			style.set_border_width_all(2)
			style.content_margin_left = 12.0
			style.content_margin_right = 12.0
			control.add_theme_stylebox_override(entry[0], style)
	resized.connect(_layout_controls)
	_layout_controls()

func _layout_controls() -> void:
	if not is_instance_valid(profile_grid):
		return
	var compact := size.x < 820.0
	profile_grid.columns = 2 if compact else 5
	var row_height := (clampf((size.y - 250.0) / 5.0, 76.0, 110.0) if compact else 110.0) if graphics.touch_web else 52.0
	for choice in choices + [automatic]:
		choice.custom_minimum_size = Vector2(260.0 if compact else 144.0, row_height)
	scales.custom_minimum_size.y = row_height
	resume.custom_minimum_size.y = row_height

func option_label(parent: Control, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func select_auto() -> void:
	graphics.enable_auto()
	quality_changed.emit(graphics.level)
	automatic.button_pressed = true
	status.text = "Auto: " + graphics.effective_label()

func select_level(index: int) -> void:
	if graphics.touch_web:
		graphics.mobile_auto = false
		graphics.mobile_economy = false
	else:
		graphics.desktop_auto = false
	graphics.level = index
	quality_changed.emit(index)
	choices[index].button_pressed = true
	choices[index].grab_focus()
	status.text = "Perfil %s guardado" % graphics.LABELS[index] if graphics.save_level() == OK else "Aplicado solo para esta sesión"

func open() -> void:
	show()
	_layout_controls()
	if automatic and graphics.is_auto():
		automatic.button_pressed = true
		automatic.grab_focus()
		status.text = "Auto: " + graphics.effective_label()
		return
	choices[graphics.level].button_pressed = true
	choices[graphics.level].grab_focus()
	status.text = "Perfil activo · %s" % graphics.LABELS[graphics.level]

func close() -> void:
	hide()
	closed.emit()

func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
		return
	elif event.keycode in [KEY_1, KEY_2, KEY_3, KEY_4]:
		select_level(event.keycode - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()
