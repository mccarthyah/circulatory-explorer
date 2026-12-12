extends HSlider
## Distinguish vertical drawer swipes from horizontal adjustments. This avoids
## changing opacity just because a scroll gesture started on a slider.

var _touching := false
var _start := Vector2.ZERO
var _last := Vector2.ZERO
var _axis := 0 # 0 undecided, 1 horizontal slider, 2 vertical scroll

func _gui_input(event: InputEvent) -> void:
	if event.device != InputEvent.DEVICE_ID_EMULATION or not editable:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if button.pressed:
			_touching = true
			_axis = 0
			_start = button.position
			_last = button.position
		elif _touching:
			if _axis != 2 and not button.canceled:
				_update_from_touch(button.position.x)
			_touching = false
		accept_event()
	elif event is InputEventMouseMotion and _touching:
		var motion := event as InputEventMouseMotion
		var delta := motion.position - _start
		if _axis == 0 and delta.length() > 8.0:
			_axis = 1 if absf(delta.x) > absf(delta.y) else 2
		if _axis == 1:
			_update_from_touch(motion.position.x)
		elif _axis == 2:
			var scroll := _parent_scroll()
			if scroll != null:
				scroll.get_v_scroll_bar().value -= motion.position.y - _last.y
		_last = motion.position
		accept_event()

func _update_from_touch(x: float) -> void:
	if size.x > 0:
		ratio = clampf(x / size.x, 0.0, 1.0)

func _parent_scroll() -> ScrollContainer:
	var current := get_parent()
	while current != null:
		if current is ScrollContainer:
			return current as ScrollContainer
		current = current.get_parent()
	return null

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_touching = false
