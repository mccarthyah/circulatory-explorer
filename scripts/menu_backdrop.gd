extends Control
## Decorative, resolution-independent atlas backdrop. Never intercepts input.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("07101e"))
	# Soft radial light without a shader, so the Compatibility renderer and
	# low-power mobile devices get the same appearance.
	var origin := Vector2(size.x * 0.78, size.y * 0.08)
	var radius := maxf(size.x, size.y) * 0.85
	for i in range(18, 0, -1):
		var r := radius * float(i) / 18.0
		draw_circle(origin, r, Color(0.06, 0.22, 0.29, 0.016))
	var spacing := 80.0
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.34, 0.65, 0.69, 0.025), 1.0)
		x += spacing
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.34, 0.65, 0.69, 0.025), 1.0)
		y += spacing
	# Orbital lines echo the vessel mark without competing with content.
	var center := Vector2(size.x * 0.88, size.y * 0.32)
	for r in [160.0, 220.0, 280.0]:
		draw_arc(center, r, -1.6, 2.4, 80, Color(0.25, 0.67, 0.68, 0.08), 1.0, true)
