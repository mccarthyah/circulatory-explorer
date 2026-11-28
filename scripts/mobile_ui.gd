extends RefCounted
## Shared sizing and safe-area policy for the touch interface.

static func enabled() -> bool:
	return OS.has_feature("mobile") or OS.get_environment("ANATOVUE_TEST_MOBILE") == "1"

static func configure(window: Window) -> void:
	if enabled():
		# A square reference keeps the shorter dimension stable on rotation.
		# iPads have a larger point-space display and can show more content
		# without making text or touch targets phone-sized in physical inches.
		var short_side := 680 if OS.get_model_name().begins_with("iPad") else 390
		window.content_scale_size = Vector2i(short_side, short_side)

static func safe_insets(viewport: Viewport) -> Vector4:
	if not enabled() or DisplayServer.get_name() == "headless":
		return Vector4.ZERO
	var window_size := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window_size.x <= 0 or window_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	# iOS reports the safe rectangle in window/screen pixels. Ignore obviously
	# incompatible coordinates rather than shrinking the interface to nothing.
	var bounds := Rect2(Vector2.ZERO, window_size)
	var clipped := safe.intersection(bounds)
	if clipped.size.x < window_size.x * 0.5 or clipped.size.y < window_size.y * 0.5:
		return Vector4.ZERO
	var ratio := viewport.get_visible_rect().size / window_size
	return Vector4(clipped.position.x * ratio.x, clipped.position.y * ratio.y,
		(window_size.x - clipped.end.x) * ratio.x, (window_size.y - clipped.end.y) * ratio.y)

static func inset_full_rect(control: Control) -> void:
	var safe := safe_insets(control.get_viewport())
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.offset_left = safe.x
	control.offset_top = safe.y
	control.offset_right = -safe.z
	control.offset_bottom = -safe.w

static func enlarge_controls(node: Node) -> void:
	# Explicit per-widget font overrides would otherwise defeat a theme change.
	if node is Label or node is Button or node is LineEdit or node is ItemList:
		var c := node as Control
		c.add_theme_font_size_override("font_size", maxi(16, c.get_theme_font_size("font_size")))
	if node is RichTextLabel:
		var c := node as RichTextLabel
		c.add_theme_font_size_override("normal_font_size", 16)
		c.add_theme_font_size_override("bold_font_size", 16)
	if node is Button or node is LineEdit:
		var c := node as Control
		c.custom_minimum_size.y = maxf(c.custom_minimum_size.y, 44.0)
	if node is HSlider:
		var c := node as Control
		c.custom_minimum_size.y = maxf(c.custom_minimum_size.y, 36.0)
	if node is OptionButton:
		var popup := (node as OptionButton).get_popup()
		popup.add_theme_font_size_override("font_size", 16)
	for child in node.get_children():
		enlarge_controls(child)
