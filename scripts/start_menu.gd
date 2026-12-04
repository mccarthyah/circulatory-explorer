extends Control
## Lightweight entry screen. It does not create an AnatomyModel or load any GLBs.

const CREDITS_DIALOG := preload("res://scripts/credits_dialog.gd")
const MOBILE_UI := preload("res://scripts/mobile_ui.gd")
var _mobile := false
var _safe_scroll: ScrollContainer
const CHOICES := [
	["torso", "Torso", "Chest, abdomen and shoulder vessels"],
	["lower", "Waist down", "Pelvis and lower limbs"],
	["head", "Head & neck", "Cerebral and neck vessels"],
	["heart", "Heart", "Heart structures and coronary vessels"],
	["cardiac", "Cardiac", "Heart, pulmonary and major shoulder vessels"],
	["all", "All anatomy", "Full model, guided tour and interior voyage"],
]
var buttons: Dictionary = {}
var _loading := false
var note: Label
var credits_button: Button
var credits_dialog


func _ready() -> void:
	_mobile = MOBILE_UI.enabled()
	MOBILE_UI.configure(get_window())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var accept := InputEventJoypadButton.new()
	accept.device = -1
	accept.button_index = JOY_BUTTON_A
	if not InputMap.action_has_event("ui_accept", accept):
		InputMap.action_add_event("ui_accept", accept)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.019, 0.035)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	if _mobile:
		_safe_scroll = scroll
		_apply_safe_area()
		get_viewport().size_changed.connect(_apply_safe_area)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18 if _mobile else 38)
	margin.add_theme_constant_override("margin_right", 18 if _mobile else 38)
	margin.add_theme_constant_override("margin_top", 26 if _mobile else 44)
	margin.add_theme_constant_override("margin_bottom", 26 if _mobile else 44)
	center.add_child(margin)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 0 if _mobile else 780
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12 if _mobile else 16)
	margin.add_child(col)

	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 16)
	col.add_child(brand)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/anatovue_icon.png")
	icon.custom_minimum_size = Vector2(64, 64) if _mobile else Vector2(86, 86)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(icon)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 3)
	brand.add_child(titles)
	titles.add_child(_label("ANATOMY  /  INTERACTIVE ATLAS", 11, Color(0.52, 0.76, 0.84)))
	titles.add_child(_label("AnatoVue", 30 if _mobile else 40, Color(0.96, 0.98, 1.0)))
	titles.add_child(_label("Circulatory Explorer", 16 if _mobile else 19, Color(0.70, 0.78, 0.85)))
	var intro := _label("Explore the pathways that keep us moving.", 17 if _mobile else 20, Color(0.84, 0.89, 0.92))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(intro)
	var divider := HSeparator.new()
	col.add_child(divider)
	col.add_child(_label("CHOOSE YOUR VIEW", 12, Color(0.55, 0.75, 0.82)))
	var helper := _label("Start with a region, or explore the full model.", 14, Color(0.61, 0.68, 0.76))
	helper.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(helper)
	var choices := GridContainer.new()
	choices.columns = 1 if _mobile else 2
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("h_separation", 10)
	choices.add_theme_constant_override("v_separation", 10)
	col.add_child(choices)
	for i in CHOICES.size():
		var item: Array = CHOICES[i]
		var button := Button.new()
		button.text = "%s   →" % String(item[1]) if _mobile else "%s   →\n%s" % [item[1], item[2]]
		button.tooltip_text = String(item[2])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 56 if _mobile else 80)
		button.add_theme_font_size_override("font_size", 16)
		var primary := String(item[0]) == "all"
		button.add_theme_stylebox_override("normal", _button_style(Color(0.07, 0.16, 0.19) if primary else Color(0.055, 0.075, 0.105), Color(0.25, 0.47, 0.47) if primary else Color(0.16, 0.23, 0.29)))
		button.add_theme_stylebox_override("hover", _button_style(Color(0.09, 0.20, 0.23), Color(0.40, 0.73, 0.71)))
		button.add_theme_stylebox_override("focus", _button_style(Color(0.09, 0.20, 0.23), Color(0.52, 0.84, 0.79)))
		button.pressed.connect(_choose.bind(String(item[0])))
		buttons[item[0]] = button
		choices.add_child(button)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	col.add_child(footer)
	note = _label("Starts in Performance · Graphics adjustable in Controls", 12, Color(0.51, 0.60, 0.66))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(note)
	credits_button = Button.new()
	credits_button.text = "Credits & licenses"
	credits_button.focus_mode = Control.FOCUS_ALL
	credits_button.pressed.connect(_show_credits)
	col.add_child(credits_button)
	if _mobile:
		MOBILE_UI.enlarge_controls(self)
		MOBILE_UI.configure_scroll(_safe_scroll)
	else:
		buttons["torso"].grab_focus.call_deferred()

func _apply_safe_area() -> void:
	if _safe_scroll != null:
		MOBILE_UI.inset_full_rect(_safe_scroll)


func _show_credits() -> void:
	if credits_dialog == null:
		credits_dialog = CREDITS_DIALOG.new()
		add_child(credits_dialog)
	if _mobile:
		credits_dialog.popup_centered_ratio(0.9)
	else:
		credits_dialog.popup_centered(Vector2i(760, 580))


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button_style(color: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(16)
	return style


func _choose(region: String) -> void:
	if _loading or not buttons.has(region):
		return
	_loading = true
	for button in buttons.values():
		button.disabled = true
	note.text = "Loading %s…" % region.capitalize()
	# Wait for the loading message to paint before the synchronous GLB load.
	await get_tree().process_frame
	await get_tree().process_frame
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		note.text = "Could not open the explorer. Please restart the application."
		_loading = false
		for button in buttons.values():
			button.disabled = false
		return
	var explorer = packed.instantiate()
	explorer.region = region
	get_tree().root.add_child(explorer)
	get_tree().current_scene = explorer
	queue_free()
