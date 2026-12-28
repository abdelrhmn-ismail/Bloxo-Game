class_name GradientBackground
extends Node2D
## Animated cosmic royal-purple background with soft golden/violet nebula
## glow, subtle golden orbital rings, and twinkling star sparkles.

var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _sparkles: Array = []
var _dust: Array = []


func _ready() -> void:
	_rng.seed = 7
	for i in 52:
		_sparkles.append({
			"pos": Vector2(_rng.randf(), _rng.randf()),
			"size": _rng.randf_range(7.0, 20.0),
			"phase": _rng.randf() * TAU,
			"speed": _rng.randf_range(0.9, 2.4),
			"gold": _rng.randf() < 0.65,
		})
	for i in 36:
		_dust.append({
			"pos": Vector2(_rng.randf(), _rng.randf()),
			"r": _rng.randf_range(1.5, 4.0),
			"phase": _rng.randf() * TAU,
			"speed": _rng.randf_range(0.5, 1.5),
		})


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := get_viewport_rect().size
	var top := Palette.background_top
	var bottom := Palette.background_bottom
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
		PackedColorArray([top, top, bottom, bottom]))

	# Soft multi-layered cosmic aura halos (smooth feathered glow)
	var cx := s.x * 0.5
	for i in 5:
		var k := 1.0 - float(i) * 0.16
		draw_circle(Vector2(cx, s.y * 0.25), s.x * 0.68 * k, Color(0.50, 0.16, 0.90, 0.032))
		draw_circle(Vector2(cx, s.y * 0.25), s.x * 0.42 * k, Color(1.0, 0.72, 0.15, 0.022))
		draw_circle(Vector2(s.x * 0.12, s.y * 0.84), s.x * 0.48 * k, Color(0.62, 0.12, 0.82, 0.024))
		draw_circle(Vector2(s.x * 0.88, s.y * 0.76), s.x * 0.46 * k, Color(0.14, 0.48, 0.98, 0.024))

	# Subtle golden orbital swirl accent in the upper sky
	_draw_orbit(Vector2(cx, s.y * 0.24), s.x * 0.48, s.x * 0.16, -0.22, Color(1.0, 0.82, 0.25, 0.11))
	_draw_orbit(Vector2(cx, s.y * 0.24), s.x * 0.36, s.x * 0.11, -0.22, Color(1.0, 0.88, 0.45, 0.09))

	# Tiny ambient stardust dots
	for d in _dust:
		var a := 0.25 + 0.35 * (0.5 + 0.5 * sin(_t * d["speed"] + d["phase"]))
		draw_circle(d["pos"] * s, d["r"], Color(1.0, 0.95, 0.82, a))

	# Twinkling 4-point star sparkles (golden & white-lavender)
	var gold := Palette.decor
	var white := Color(0.92, 0.88, 1.0, 0.9)
	for sp in _sparkles:
		var a := pow(maxf(0.0, sin(_t * sp["speed"] + sp["phase"])), 3.0)
		if a < 0.02:
			continue
		var p: Vector2 = sp["pos"] * s
		var r: float = sp["size"] * (0.55 + 0.45 * a)
		var base_col: Color = gold if sp["gold"] else white
		var col := Color(base_col, base_col.a * a)
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0, -r), p + Vector2(r * 0.2, 0),
			p + Vector2(0, r), p + Vector2(-r * 0.2, 0),
		]), col)
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(-r, 0), p + Vector2(0, -r * 0.2),
			p + Vector2(r, 0), p + Vector2(0, r * 0.2),
		]), col)


func _draw_orbit(center: Vector2, rx: float, ry: float, tilt: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var steps := 48
	for i in steps + 1:
		var ang := float(i) / float(steps) * TAU
		var local := Vector2(cos(ang) * rx, sin(ang) * ry).rotated(tilt)
		pts.append(center + local)
	draw_polyline(pts, color, 2.5, true)
