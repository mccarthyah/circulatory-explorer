extends SceneTree
## Exercises the mobile UI and touch gestures without an iOS device.
const HUD := preload("res://scripts/explorer_hud.gd")
const CAMERA := preload("res://scripts/fly_camera.gd")
const MOBILE := preload("res://scripts/mobile_ui.gd")
var failures := 0
var taps := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _initialize() -> void:
	call_deferred("_run")

func touch(cam: Camera3D, index: int, pos: Vector2, down: bool, canceled := false) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = down
	ev.canceled = canceled
	cam._input(ev)

func drag(cam: Camera3D, index: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	cam._input(ev)

func screen_point(control: Control, local: Vector2) -> Vector2:
	return control.get_global_transform_with_canvas() * local

func send_touch(pos: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = down
	Input.parse_input_event(ev)

func swipe(from: Vector2, to: Vector2) -> void:
	send_touch(from, true)
	await process_frame
	var previous := from
	for step in range(1, 5):
		var next := from.lerp(to, float(step) / 4.0)
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = next
		ev.relative = next - previous
		Input.parse_input_event(ev)
		previous = next
		await process_frame
	send_touch(to, false)
	await process_frame

func _run() -> void:
	check(MOBILE.enabled(), "mobile test override")
	Input.emulate_touch_from_mouse = true # Makes the headless display report touchscreen support.
	Input.emulate_mouse_from_touch = true
	Input.use_accumulated_input = false
	root.size = Vector2i(390, 844)
	MOBILE.configure(root)
	var menu = load("res://scenes/start.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	check(menu.buttons.size() == 6, "mobile start choices")
	check(menu.buttons["torso"].custom_minimum_size.y >= 44, "start buttons are touch-sized")
	check(menu.buttons["torso"].get_theme_font_size("font_size") >= 16, "start buttons have readable text")
	check(menu._safe_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "start menu scrollbar hidden")
	check(menu.LOGO != null, "custom menu logo loads")
	for key in menu.buttons:
		var card: Button = menu.buttons[key]
		check(not card.text.is_empty(), "menu card has an accessible label: " + key)
		check(card.get_global_rect().end.x <= root.get_visible_rect().end.x + 1.0, "portrait menu card fits: " + key)
	var menu_taps := [0]
	menu.buttons["torso"].pressed.connect(func() -> void: menu_taps[0] += 1)
	menu._loading = true # Keep the scene in place while testing a real touch.
	var card_point := screen_point(menu.buttons["torso"], menu.buttons["torso"].size * 0.5)
	send_touch(card_point, true)
	await process_frame
	send_touch(card_point, false)
	await process_frame
	check(menu_taps[0] == 1, "custom menu card responds to touch")
	menu._loading = false
	root.size = Vector2i(844, 390)
	await process_frame
	await process_frame
	await process_frame
	check(menu.mobile_landscape and not menu._mobile_layout.vertical, "landscape uses side-by-side brand and selector")
	check(menu._choices.columns == 2, "landscape has two columns of choices")
	check(menu.buttons["torso"].get_global_rect().position.x > menu._brand_area.get_global_rect().end.x, "selector sits beside brand")
	check(menu.buttons["lower"].get_global_rect().position.x > menu.buttons["torso"].get_global_rect().position.x, "landscape choices share a row")
	var scroll_rect: Rect2 = menu._safe_scroll.get_global_rect()
	for key in menu.buttons:
		var card: Button = menu.buttons[key]
		check(scroll_rect.encloses(card.get_global_rect()), "landscape choice visible without scrolling: " + key)
		var taps := [0]
		card.pressed.connect(func() -> void: taps[0] += 1)
		menu._loading = true
		var point := screen_point(card, card.size * 0.5)
		send_touch(point, true)
		await process_frame
		send_touch(point, false)
		await process_frame
		check(taps[0] == 1, "landscape choice responds to touch: " + key)
	menu._loading = false
	check(scroll_rect.encloses(menu.credits_button.get_global_rect()), "landscape credits visible without scrolling")
	root.size = Vector2i(568, 320)
	await process_frame
	await process_frame
	await process_frame
	check(menu.mobile_landscape and menu._choices.columns == 2, "small landscape phone uses two columns")
	for key in menu.buttons:
		var card: Button = menu.buttons[key]
		check(card.get_global_rect().end.x <= menu._safe_scroll.get_global_rect().end.x + 1.0, "small landscape choice fits width: " + key)
		check(card.size.y >= 44, "small landscape choice remains touch-sized: " + key)
	# A short portrait screen still allows scrolling by swiping a card.
	root.size = Vector2i(390, 400)
	await process_frame
	await process_frame
	await process_frame
	check(not menu.mobile_landscape and menu._mobile_layout.vertical and menu._choices.columns == 1, "rotation restores portrait layout")
	var start_scroll: int = menu._safe_scroll.scroll_vertical
	var choice: Button = menu.buttons["torso"]
	var start := screen_point(choice, choice.size * 0.5)
	await swipe(start, start - Vector2(0, 110))
	check(menu._safe_scroll.scroll_vertical > start_scroll, "swiping a start button scrolls overflowing portrait menu")
	check(not menu._loading, "swiping a start button does not select it")
	root.size = Vector2i(390, 844)
	await process_frame
	await process_frame
	menu._show_credits()
	await process_frame
	check(menu.credits_dialog.visible, "mobile credits open")
	check(menu.credits_dialog.notice.get_theme_font_size("normal_font_size") >= 16, "mobile credits text size")
	await process_frame
	var notice: RichTextLabel = menu.credits_dialog.notice
	check(notice.get_v_scroll_bar().modulate.a == 0.0, "credits scrollbar hidden")
	start = screen_point(notice, notice.size * 0.6)
	await swipe(start, start - Vector2(0, 100))
	check(notice.get_v_scroll_bar().value > 0, "credits text scrolls by touch")
	menu.credits_dialog.hide()
	root.size = Vector2i(844, 390)
	await process_frame
	await process_frame
	menu._show_credits()
	await process_frame
	await process_frame
	check(menu.credits_dialog.size.y <= root.get_visible_rect().size.y, "landscape credits dialog fits screen")
	menu.credits_dialog.hide()
	menu.free()
	root.size = Vector2i(390, 844)
	var hud = HUD.new()
	root.add_child(hud)
	await process_frame
	await process_frame
	check(hud.mobile and not hud.left_panel.visible, "mobile drawer starts closed")
	check(hud.mobile_hint.visible, "touch hint visible in free mode")
	check(hud.mobile_controls_button.custom_minimum_size.y >= 44, "mobile toolbar buttons are touch-sized")
	check(hud.list.get_theme_font_size("font_size") >= 16, "search results readable")
	check(hud.mode_buttons.size() == 3, "mobile mode controls exist")
	check(hud.top_bar.get_global_rect().end.x <= hud.root.get_global_rect().end.x + 1.0, "portrait toolbar fits")
	check(hud.top_bar.get_global_rect().end.y <= hud.left_panel.get_global_rect().position.y + 1.0, "portrait controls do not overlap toolbar")
	hud.mobile_controls_button.pressed.emit()
	await process_frame
	check(hud.left_panel.visible and not hud.mobile_hint.visible, "mobile controls open and hide the hint")
	await process_frame
	await process_frame
	check(hud.mobile_controls_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "drawer scrollbar hidden")
	check(hud.mobile_info_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "details scrollbar hidden")
	check(hud.controls_active == "find" and hud.controls_pages["find"].visible and not hud.controls_pages["layers"].visible, "controls start on find tab")
	var tab: Button = hud.controls_tabs["saved"]
	start = screen_point(tab, tab.size * 0.5)
	send_touch(start, true)
	await process_frame
	send_touch(start, false)
	await process_frame
	check(hud.controls_active == "saved" and hud.controls_pages["saved"].visible, "touch selects saved tab")
	root.size = Vector2i(844, 390)
	await process_frame
	await process_frame
	var initial_scroll: int = hud.mobile_controls_scroll.scroll_vertical
	var reset_button: Button = hud.show_all_button
	start = screen_point(reset_button, reset_button.size * 0.5)
	await swipe(start, start - Vector2(0, 100))
	check(hud.mobile_controls_scroll.scroll_vertical > initial_scroll, "swiping a drawer button scrolls")
	check(hud.left_panel.visible, "swiping a drawer button does not activate it")
	root.size = Vector2i(390, 844)
	await process_frame
	await process_frame
	hud.select_controls_tab("layers")
	await process_frame
	await process_frame
	hud.set_regional_view(true)
	for box in [hud.context_check, hud.z_organs_check, hud.hra_heart_check]:
		check(not box.disabled, "regional optional anatomy checkbox enabled: " + box.text)
		box.set_pressed_no_signal(false)
		hud.mobile_controls_scroll.ensure_control_visible(box)
		await process_frame
		await process_frame
		start = screen_point(box, box.size * 0.5)
		send_touch(start, true)
		await process_frame
		send_touch(start, false)
		await process_frame
		check(box.button_pressed, "touch tap enables anatomy checkbox: " + box.text)
		await swipe(start, start - Vector2(0, 55))
		check(box.button_pressed, "swipe does not toggle anatomy checkbox: " + box.text)
	hud.set_regional_view(false)
	hud.select_controls_tab("find")
	await process_frame
	await process_frame
	for i in 80:
		hud.list.add_item("Structure %d" % i)
	hud.mobile_controls_scroll.ensure_control_visible(hud.list)
	await process_frame
	await process_frame
	check(hud.list.get_v_scroll_bar().modulate.a == 0.0, "structure list scrollbar hidden")
	var picks := [0]
	hud.list.item_selected.connect(func(_idx: int) -> void: picks[0] += 1)
	start = screen_point(hud.list, Vector2(hud.list.size.x * 0.5, hud.list.size.y * 0.7))
	await swipe(start, start - Vector2(0, 80))
	check(hud.list.get_v_scroll_bar().value > 0, "structure list scrolls by touch")
	check(picks[0] == 0, "swiping the list does not select a structure")
	send_touch(start, true)
	await process_frame
	send_touch(start, false)
	await process_frame
	check(picks[0] == 1, "tapping the list selects a structure")
	hud.select_controls_tab("layers")
	await process_frame
	await process_frame
	var slider: HSlider = hud.sliders["arteries"]
	hud.mobile_controls_scroll.ensure_control_visible(slider)
	await process_frame
	await process_frame
	var before_opacity := slider.value
	var before_scroll: int = hud.mobile_controls_scroll.scroll_vertical
	start = screen_point(slider, slider.size * 0.5)
	await swipe(start, start - Vector2(0, 70))
	check(hud.mobile_controls_scroll.scroll_vertical > before_scroll, "vertical swipe on slider scrolls drawer")
	check(is_equal_approx(slider.value, before_opacity), "vertical swipe does not change opacity")
	hud.mobile_controls_scroll.ensure_control_visible(slider)
	await process_frame
	await process_frame
	start = screen_point(slider, Vector2(slider.size.x * 0.7, slider.size.y * 0.5))
	await swipe(start, start - Vector2(45, 0))
	check(slider.value < before_opacity, "horizontal slider drag changes opacity")
	check(hud.point_over_ui(hud.left_panel.get_global_rect().get_center()), "drawer blocks camera touches")
	hud.mobile_controls_button.pressed.emit()
	check(not hud.left_panel.visible and hud.mobile_hint.visible, "mobile controls close and restore hint")
	var branch_taps := [0]
	hud.hide_branch_requested.connect(func(_id: String) -> void: branch_taps[0] += 1)
	hud.show_part({"id": "vessel", "name": "Artery", "fma": "FMA1", "group": "artery", "branch_count": 2, "branch_hide_count": 3})
	await process_frame
	await process_frame
	hud.mobile_info_scroll.ensure_control_visible(hud.branch_button)
	await process_frame
	await process_frame
	start = screen_point(hud.branch_button, hud.branch_button.size * 0.5)
	send_touch(start, true)
	await process_frame
	send_touch(start, false)
	await process_frame
	check(branch_taps[0] == 1 and hud.branch_note.text.contains("incomplete"), "mobile branch action is tappable and notes incomplete mapping")
	hud.show_part({"id": "test", "name": "Structure", "fma": "FMA123", "group": "vein", "lineage": ["Anatomy", "Long anatomical name ".repeat(80)]})
	await process_frame
	await process_frame
	var details_start: int = hud.mobile_info_scroll.scroll_vertical
	start = screen_point(hud.name_label, hud.name_label.size * 0.5)
	await swipe(start, start - Vector2(0, 90))
	check(hud.mobile_info_scroll.scroll_vertical > details_start, "details panel scrolls by touch")
	hud.show_info(false)
	root.size = Vector2i(844, 390)
	await process_frame
	await process_frame
	check(hud.mobile_landscape and hud.mobile_header.vertical and hud.mobile_modes.vertical, "landscape controls form a left rail")
	check(hud.top_bar.get_global_rect().position.x < 20 and hud.top_bar.size.x < hud.root.size.x * 0.4, "landscape toolbar sits at left")
	check(hud.top_bar.get_global_rect().end.x <= hud.left_panel.get_global_rect().position.x + 1.0, "landscape drawer sits beside controls")
	check(hud.left_panel.get_global_rect().end.x < hud.root.get_global_rect().end.x - 100, "landscape drawer leaves model visible")
	check(hud.top_bar.get_global_rect().end.x <= hud.root.get_global_rect().end.x + 1.0, "landscape toolbar fits")
	check(hud.left_panel.get_global_rect().end.y <= hud.root.get_global_rect().end.y + 1.0, "landscape drawer fits")
	hud.mobile_controls_button.pressed.emit()
	await process_frame
	for key in ["find", "layers", "saved", "settings"]:
		var button: Button = hud.controls_tabs[key]
		check(button.get_global_rect().end.x <= hud.left_panel.get_global_rect().end.x + 1.0, "landscape control tab fits: " + key)
		start = screen_point(button, button.size * 0.5)
		send_touch(start, true)
		await process_frame
		send_touch(start, false)
		await process_frame
		check(hud.controls_active == key and hud.controls_pages[key].visible, "landscape control tab responds to touch: " + key)
	hud.mobile_controls_button.pressed.emit()
	hud.set_mode("tour")
	check(hud.caption_panel.visible and hud.mobile_pause_button != null and not hud.mobile_hint.visible, "mobile tour controls available")
	check(hud.caption_text.get_v_scroll_bar().modulate.a == 0.0, "tour text scrollbar hidden")
	hud.set_caption("A long caption", "Long anatomy text for testing touch scrolling. ".repeat(40), 0, 1)
	await process_frame
	await process_frame
	start = screen_point(hud.caption_text, hud.caption_text.size * 0.7)
	await swipe(start, start - Vector2(0, 50))
	check(hud.caption_text.get_v_scroll_bar().value > 0, "tour caption scrolls by touch")
	hud.set_mode("free")
	var cam = CAMERA.new()
	root.add_child(cam)
	cam.touch_over_ui = func(p: Vector2) -> bool: return p.x < 50.0
	cam.touch_tapped.connect(func(_p: Vector2) -> void: taps += 1)
	cam.aim_from(Vector3(0, 0, 40), Vector3.ZERO)
	var origin: Vector3 = cam.position
	touch(cam, 0, Vector2(10, 100), true)
	drag(cam, 0, Vector2(30, 100))
	touch(cam, 0, Vector2(30, 100), false)
	check(cam._touches.is_empty() and cam.position == origin and taps == 0, "touch beginning on UI is ignored")
	touch(cam, 0, Vector2(150, 200), true)
	touch(cam, 0, Vector2(150, 200), false)
	check(taps == 1, "tap emitted")
	touch(cam, 0, Vector2(150, 200), true)
	drag(cam, 0, Vector2(180, 220))
	touch(cam, 0, Vector2(180, 220), false)
	check(cam._yaw < 0 and cam._pitch < 0 and taps == 1, "one-finger drag orbits without tapping")
	check(not cam.position.is_equal_approx(origin) and is_equal_approx(cam.position.distance_to(cam.orbit_target), 40.0), "orbit moves camera around the focus at constant distance")
	check((-cam.global_basis.z).dot((cam.orbit_target - cam.global_position).normalized()) > 0.999, "orbit keeps the focus centered")
	cam.aim_from(Vector3(0, 0, 40), Vector3.ZERO)
	touch(cam, 0, Vector2(100, 200), true)
	touch(cam, 1, Vector2(200, 200), true)
	drag(cam, 1, Vector2(240, 200))
	check(cam.position.z < 40.0 and cam.position.z > 0.0, "pinch out zooms towards focus without crossing")
	var after_out: float = cam.position.z
	drag(cam, 1, Vector2(200, 200))
	check(cam.position.z > after_out, "pinch in zooms backward")
	touch(cam, 1, Vector2(200, 200), false)
	touch(cam, 0, Vector2(100, 200), false)
	check(taps == 1 and cam._touches.is_empty(), "pinch does not select and fingers clear")
	cam.aim_from(Vector3(0, 0, 40), Vector3.ZERO)
	touch(cam, 0, Vector2(100, 200), true)
	touch(cam, 1, Vector2(200, 200), true)
	drag(cam, 0, Vector2(110, 200))
	drag(cam, 1, Vector2(210, 200))
	check(cam.position.x < 0.0 and cam.orbit_target.x < 0.0, "two-finger drag pans camera and focus together")
	touch(cam, 1, Vector2(210, 200), false)
	touch(cam, 0, Vector2(110, 200), false)
	touch(cam, 0, Vector2(150, 200), true)
	touch(cam, 0, Vector2(150, 200), false, true)
	check(taps == 1, "canceled touch does not select")
	cam.free()
	hud.free()
	if failures == 0:
		print("PASS: mobile menus, touch targets and gestures")
	quit(1 if failures else 0)
