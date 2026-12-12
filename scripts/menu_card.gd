extends Button
## An accessible native button with a decorative vessel illustration.
var accent := Color("63ddd1")
var motif := 0

func _ready() -> void:
	resized.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _draw() -> void:
	var energized := is_hovered() or has_focus()
	var alpha := 0.38 if energized else 0.17
	var c := Color(accent.r, accent.g, accent.b, alpha)
	var center := Vector2(size.x - 64.0, size.y * 0.5)
	# A unique branching line motif per region, restrained behind the arrow.
	var flip := -1.0 if motif % 2 == 0 else 1.0
	var trunk := PackedVector2Array([
		center + Vector2(-64, 28 * flip), center + Vector2(-43, 18 * flip),
		center + Vector2(-25, 0), center + Vector2(-4, -14 * flip),
		center + Vector2(22, -22 * flip)])
	draw_polyline(trunk, c, 2.0, true)
	for i in range(1, 4):
		var p := trunk[i]
		var end := p + Vector2(10 + i * 6, (20 + i * 3) * flip)
		draw_line(p, end, c, 1.4, true)
		draw_circle(end, 2.0, c)
	draw_arc(center, 31, -1.4, 1.6, 24, Color(accent.r, accent.g, accent.b, alpha * 0.6), 1.0, true)
	# Short, vivid marker is more readable than outlining the entire card.
	draw_rect(Rect2(0, 18, 3, maxf(10, size.y - 36)), accent)
