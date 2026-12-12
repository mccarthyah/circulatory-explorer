extends RichTextLabel
## Swipe long text without requiring a visible scrollbar. The default rich text
## widget handles wheels but does not implement one-finger touch scrolling.

var _touching := false
var _last := Vector2.ZERO

func _ready() -> void:
	selection_enabled = false
	get_v_scroll_bar().modulate.a = 0.0
	get_v_scroll_bar().mouse_filter = Control.MOUSE_FILTER_IGNORE

func _gui_input(event: InputEvent) -> void:
	if event.device != InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		_touching = button.pressed
		_last = button.position
		accept_event()
	elif event is InputEventMouseMotion and _touching:
		var motion := event as InputEventMouseMotion
		get_v_scroll_bar().value -= motion.position.y - _last.y
		_last = motion.position
		accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_touching = false
