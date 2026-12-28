class_name ClearEffect
extends Node2D
## One cleared jewel cell: pops with a bright crystal flash, throws
## sparkling jewel shards, and adds a star gleam on multi-line/combo clears.

const DURATION := 0.45
const GRAVITY := Vector2(0, 1400)

var rect: Rect2
var color: Color
var delay := 0.0
var intensity := 1
var t := 0.0
var sparks: Array = []


func setup(cell_rect: Rect2, cell_color: Color, start_delay: float, burst_intensity: int = 1) -> void:
	rect = cell_rect
	color = cell_color
	delay = start_delay
	intensity = clampi(burst_intensity, 1, 5)
	var count := 4 + (intensity - 1) * 2
	var speed_boost := 1.0 + (intensity - 1) * 0.14
	for i in count:
		sparks.append({
			"vel": Vector2.from_angle(randf() * TAU) * randf_range(260.0, 560.0) * speed_boost + Vector2(0, -260),
			"size": randf_range(rect.size.x * 0.11, rect.size.x * 0.22),
			"star": i % 2 == 0,
			"gold": intensity >= 2 and i % 3 == 0,
		})


func _process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
	else:
		t += delta / DURATION
		if t >= 1.0:
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	if delay > 0.0:
		CellPainter.draw_cell(self, rect, color.lightened(0.3))
		return
	var center := rect.get_center()
	var grow := 1.0 + (0.32 + 0.06 * (intensity - 1)) * sin(t * PI)
	var cell_size := rect.size * maxf(0.0, 1.0 - t) * grow
	var r := Rect2(center - cell_size * 0.5, cell_size)
	CellPainter.draw_cell(self, r, color.lightened(0.45 * (1.0 - t)), 1.0 - t * 0.35)

	# Expanding bright jewel flash ring on multi-line / combo clears
	if intensity >= 2 and t < 0.7:
		var k := t / 0.7
		var ring_r := rect.size.x * (0.35 + 0.55 * k)
		var ring_col := Color(1.0, 0.92, 0.55, (1.0 - k) * 0.65)
		draw_arc(center, ring_r, 0.0, TAU, 24, ring_col, maxf(2.0, 5.0 * (1.0 - k)), true)

	var time := t * DURATION
	for spark in sparks:
		var s: float = spark["size"] * (1.0 - t)
		if s < 1.5:
			continue
		var p: Vector2 = center + spark["vel"] * time + GRAVITY * time * time * 0.5
		var col: Color = Color("#FFE666", 1.0 - t) if spark["gold"] else Color(color.lightened(0.35), 1.0 - t)
		if spark["star"]:
			var arm := s * 0.85
			var thin := arm * 0.28
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(0, -arm), p + Vector2(thin, 0),
				p + Vector2(0, arm), p + Vector2(-thin, 0),
			]), col)
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(-arm, 0), p + Vector2(0, -thin),
				p + Vector2(arm, 0), p + Vector2(0, thin),
			]), col)
		else:
			draw_rect(Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), col)
