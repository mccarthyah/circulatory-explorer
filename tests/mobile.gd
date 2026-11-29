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

func _run() -> void:
	check(MOBILE.enabled(), "mobile test override")
	root.size = Vector2i(390, 844)
	MOBILE.configure(root)
	var menu = load("res://scenes/start.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	check(menu.buttons.size() == 6, "mobile start choices")
	check(menu.buttons["torso"].custom_minimum_size.y >= 44, "start buttons are touch-sized")
	check(menu.buttons["torso"].get_theme_font_size("font_size") >= 16, "start buttons have readable text")
	menu._show_credits()
	await process_frame
	check(menu.credits_dialog.visible, "mobile credits open")
	check(menu.credits_dialog.notice.get_theme_font_size("normal_font_size") >= 16, "mobile credits text size")
	menu.credits_dialog.hide()
	menu.free()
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
	check(hud.point_over_ui(hud.left_panel.get_global_rect().get_center()), "drawer blocks camera touches")
	hud.mobile_controls_button.pressed.emit()
	check(not hud.left_panel.visible and hud.mobile_hint.visible, "mobile controls close and restore hint")
	root.size = Vector2i(844, 390)
	await process_frame
	await process_frame
	check(hud.top_bar.get_global_rect().end.x <= hud.root.get_global_rect().end.x + 1.0, "landscape toolbar fits")
	check(hud.left_panel.get_global_rect().end.y <= hud.root.get_global_rect().end.y + 1.0, "landscape drawer fits")
	hud.set_mode("tour")
	check(hud.caption_panel.visible and hud.mobile_pause_button != null and not hud.mobile_hint.visible, "mobile tour controls available")
	hud.set_mode("free")
	var cam = CAMERA.new()
	root.add_child(cam)
	cam.touch_over_ui = func(p: Vector2) -> bool: return p.x < 50.0
	cam.touch_tapped.connect(func(_p: Vector2) -> void: taps += 1)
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
	check(cam._yaw < 0 and cam._pitch < 0 and taps == 1, "one-finger drag looks without tapping")
	cam.rotation = Vector3.ZERO
	cam.position = Vector3.ZERO
	touch(cam, 0, Vector2(100, 200), true)
	touch(cam, 1, Vector2(200, 200), true)
	drag(cam, 1, Vector2(240, 200))
	check(cam.position.z < 0.0, "pinch out zooms forward")
	var after_out: float = cam.position.z
	drag(cam, 1, Vector2(200, 200))
	check(cam.position.z > after_out, "pinch in zooms backward")
	touch(cam, 1, Vector2(200, 200), false)
	touch(cam, 0, Vector2(100, 200), false)
	check(taps == 1 and cam._touches.is_empty(), "pinch does not select and fingers clear")
	cam.position = Vector3.ZERO
	touch(cam, 0, Vector2(100, 200), true)
	touch(cam, 1, Vector2(200, 200), true)
	drag(cam, 0, Vector2(110, 200))
	drag(cam, 1, Vector2(210, 200))
	check(cam.position.x < 0.0, "two-finger drag pans")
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
