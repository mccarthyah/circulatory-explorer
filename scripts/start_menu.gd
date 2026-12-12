extends Control
## Lightweight entry screen. It does not create an AnatomyModel or load any GLBs.

const CREDITS_DIALOG := preload("res://scripts/credits_dialog.gd")
const MOBILE_UI := preload("res://scripts/mobile_ui.gd")
const BACKDROP := preload("res://scripts/menu_backdrop.gd")
const MENU_CARD := preload("res://scripts/menu_card.gd")
const LOGO := preload("res://assets/anatovue_menu_logo.png")
const CHOICES := [
	["torso", "Torso", "Chest, abdomen & shoulders", Color("f47d84")],
	["lower", "Waist down", "Pelvis & lower limbs", Color("f5aa80")],
	["head", "Head & neck", "Cerebral & neck vessels", Color("82cce8")],
	["heart", "Heart", "Heart & coronary vessels", Color("f67891")],
	["cardiac", "Cardiac", "Heart, lungs & major vessels", Color("b29ce8")],
	["all", "All anatomy", "Full model, tour & interior voyage", Color("68dfcf")],
]
var _mobile := false
var _safe_scroll: ScrollContainer
var _mobile_layout: BoxContainer
var _brand_area: VBoxContainer
var _brand: BoxContainer
var _logo: TextureRect
var _eyebrow: Label
var _intro: Label
var _selection: VBoxContainer
var _choices: GridContainer
var mobile_landscape := false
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
	var bg := BACKDROP.new()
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
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18 if _mobile else 38)
	margin.add_theme_constant_override("margin_right", 18 if _mobile else 38)
	margin.add_theme_constant_override("margin_top", 16 if _mobile else 32)
	margin.add_theme_constant_override("margin_bottom", 24 if _mobile else 32)
	if _mobile:
		margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.add_child(margin)
	else:
		var center := CenterContainer.new()
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		center.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.add_child(center)
		center.add_child(margin)
	var layout := BoxContainer.new()
	layout.vertical = true
	layout.custom_minimum_size.x = 0 if _mobile else 820
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 10 if _mobile else 14)
	margin.add_child(layout)
	_mobile_layout = layout
	_brand_area = VBoxContainer.new()
	_brand_area.add_theme_constant_override("separation", 8 if _mobile else 14)
	layout.add_child(_brand_area)
	_selection = VBoxContainer.new()
	_selection.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selection.add_theme_constant_override("separation", 10 if _mobile else 14)
	layout.add_child(_selection)

	# The brand artwork is decorative; the adjacent live text stays crisp and
	# accessible at every screen size.
	var brand := BoxContainer.new()
	brand.vertical = false
	brand.add_theme_constant_override("separation", 10 if _mobile else 22)
	_brand = brand
	_brand_area.add_child(brand)
	var icon := TextureRect.new()
	icon.texture = LOGO
	_logo = icon
	icon.custom_minimum_size = Vector2(100, 100) if _mobile else Vector2(160, 160)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(icon)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.add_theme_constant_override("separation", 4)
	brand.add_child(titles)
	var eyebrow := _label("THE INTERACTIVE ATLAS", 11, Color("69d8cd"))
	_eyebrow = eyebrow
	eyebrow.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(eyebrow)
	titles.add_child(_label("AnatoVue", 30 if _mobile else 48, Color("f3f8fb")))
	var subtitle := _label("CIRCULATORY EXPLORER", 12 if _mobile else 15, Color("a0b7c7"))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(subtitle)
	var intro := _label("See the remarkable pathways within.", 16 if _mobile else 20, Color("c8d9e2"))
	_intro = intro
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brand_area.add_child(intro)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 10)
	_selection.add_child(heading)
	var marker := ColorRect.new()
	marker.color = Color("6cddcf")
	marker.custom_minimum_size = Vector2(22, 3)
	marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(marker)
	heading.add_child(_label("CHOOSE YOUR VIEW", 12, Color("8ddbd5")))
	var choices := GridContainer.new()
	choices.columns = 1 if _mobile else 2
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("h_separation", 12)
	choices.add_theme_constant_override("v_separation", 10)
	_choices = choices
	_selection.add_child(choices)
	for i in CHOICES.size():
		var item: Array = CHOICES[i]
		var button := _make_card(item, i)
		button.pressed.connect(_choose.bind(String(item[0])))
		buttons[item[0]] = button
		choices.add_child(button)
	note = _label("PERFORMANCE MODE  /  Graphics adjustable in Controls", 12, Color("8399aa"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_selection.add_child(note)
	credits_button = Button.new()
	credits_button.text = "Credits & licenses"
	credits_button.focus_mode = Control.FOCUS_ALL
	credits_button.pressed.connect(_show_credits)
	_selection.add_child(credits_button)
	if _mobile:
		MOBILE_UI.enlarge_controls(self)
		MOBILE_UI.configure_scroll(_safe_scroll)
		_layout_mobile()
	else:
		buttons["torso"].grab_focus.call_deferred()


func _make_card(item: Array, index: int) -> Button:
	var button := MENU_CARD.new()
	button.accent = item[3]
	button.motif = index
	# Keep a native button label for accessibility; the styled child label is
	# drawn instead of the default button text.
	button.text = String(item[1])
	button.tooltip_text = "%s — %s" % [item[1], item[2]]
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, Color.TRANSPARENT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 74 if _mobile else 98)
	button.add_theme_font_size_override("font_size", 16)
	var primary := String(item[0]) == "all"
	button.add_theme_stylebox_override("normal", _card_style(Color("102a32") if primary else Color("101e30"), Color("285052") if primary else Color("203448"), 0))
	button.add_theme_stylebox_override("hover", _card_style(Color("183a42"), item[3], 4))
	button.add_theme_stylebox_override("pressed", _card_style(Color("204953"), item[3], 0))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("9af6e9")
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(10)
	button.add_theme_stylebox_override("focus", focus)
	var content := MarginContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("margin_left", 18)
	content.add_theme_constant_override("margin_right", 18)
	content.add_theme_constant_override("margin_top", 10)
	content.add_theme_constant_override("margin_bottom", 10)
	button.add_child(content)
	var row := HBoxContainer.new()
	row.name = "HBoxContainer"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	content.add_child(row)
	var number := _label("%02d" % (index + 1), 12, item[3])
	number.name = "CardNumber"
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(number)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 3)
	row.add_child(text)
	var title := _label(String(item[1]), 18 if _mobile else 21, Color("f2f8fa"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(title)
	if not _mobile:
		var description := _label(String(item[2]), 13, Color("a4b8c5"))
		description.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(description)
	var arrow := _label("↗", 24, item[3])
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(arrow)
	return button


func _card_style(fill: Color, border: Color, shadow: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = shadow
	return style


func _apply_safe_area() -> void:
	if _safe_scroll != null:
		MOBILE_UI.inset_full_rect(_safe_scroll)
		_layout_mobile()


func _layout_mobile() -> void:
	if not _mobile or _mobile_layout == null or _choices == null or credits_button == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var safe := MOBILE_UI.safe_insets(get_viewport())
	var available_width := viewport_size.x - safe.x - safe.z
	mobile_landscape = viewport_size.x > viewport_size.y
	_mobile_layout.vertical = not mobile_landscape
	_mobile_layout.add_theme_constant_override("separation", 16 if mobile_landscape else 10)
	_brand.vertical = mobile_landscape
	# Prioritize the logo, view choices and credits in the shorter layout.
	_eyebrow.visible = not mobile_landscape
	_intro.visible = not mobile_landscape
	_brand_area.custom_minimum_size.x = 180 if mobile_landscape else 0
	_brand_area.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if mobile_landscape else Control.SIZE_EXPAND_FILL
	_logo.custom_minimum_size = Vector2(82, 82) if mobile_landscape else Vector2(100, 100)
	_choices.columns = 2 if mobile_landscape else 1
	var destination: VBoxContainer = _brand_area if mobile_landscape else _selection
	if note.get_parent() != destination:
		note.reparent(destination)
		credits_button.reparent(destination)
	# Narrow landscape phones need room for the titles and arrow. The card's
	# native label and minimum 44-point touch target are retained.
	for button in buttons.values():
		var content: MarginContainer = button.get_child(0)
		var number: Label = content.get_node("HBoxContainer/CardNumber")
		var compact := mobile_landscape and available_width < 700
		number.visible = not compact
		content.add_theme_constant_override("margin_left", 10 if compact else 18)
		content.add_theme_constant_override("margin_right", 10 if compact else 18)
	_safe_scroll.scroll_vertical = 0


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
