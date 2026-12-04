extends ItemList
## ItemList selects on mouse-down and has no touch-drag scrolling. Defer touch
## selection until release so swipes scroll the list instead of opening a part.

var _touching := false
var _dragged := false
var _start := Vector2.ZERO
var _last := Vector2.ZERO

func _ready() -> void:
	var bar := get_v_scroll_bar()
	bar.modulate.a = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_h_scroll_bar().modulate.a = 0.0
	get_h_scroll_bar().mouse_filter = Control.MOUSE_FILTER_IGNORE

func _gui_input(event: InputEvent) -> void:
	if event.device != InputEvent.DEVICE_ID_EMULATION:
		return # Preserve normal mouse, keyboard and controller behavior.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if button.pressed:
			_touching = true
			_dragged = false
			_start = button.position
			_last = button.position
		elif _touching:
			if not _dragged and not button.canceled and Rect2(Vector2.ZERO, size).has_point(button.position):
				var index := get_item_at_position(button.position, true)
				if index >= 0 and is_item_selectable(index) and not is_item_disabled(index):
					select(index)
					item_selected.emit(index)
			_touching = false
		accept_event()
	elif event is InputEventMouseMotion and _touching:
		var motion := event as InputEventMouseMotion
		if motion.position.distance_to(_start) > 8.0:
			_dragged = true
		if _dragged:
			get_v_scroll_bar().value -= motion.position.y - _last.y
		_last = motion.position
		accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_touching = false
