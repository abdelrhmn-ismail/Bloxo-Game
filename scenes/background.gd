class_name GradientBackground
extends Node2D
## Animated cosmic royal-purple background.
## Draws a pre-baked static cosmic backdrop texture (1 quad, zero overdraw)
## plus lightweight twinkling stars throttled to 20 FPS for silky mobile FPS.

const BG_TEX_PATH := "res://assets/images/cosmic_bg.webp"
const REDRAW_INTERVAL := 0.05 # 20 FPS is plenty for slow twinkling stars

var _t := 0.0
var _accum := 0.0
var _rng := RandomNumberGenerator.new()
var _sparkles: Array = []
var _dust: Array = []
var _bg_tex: Texture2D


func _ready() -> void:
	if ResourceLoader.exists(BG_TEX_PATH):
		_bg_tex = load(BG_TEX_PATH)
	_rng.seed = 7
	for i in 22:
		_sparkles.append({
			"pos": Vector2(_rng.randf(), _rng.randf()),
			"size": _rng.randf_range(7.0, 18.0),
			"phase": _rng.randf() * TAU,
			"speed": _rng.randf_range(0.9, 2.2),
			"gold": _rng.randf() < 0.65,
		})
	for i in 12:
		_dust.append({
			"pos": Vector2(_rng.randf(), _rng.randf()),
			"r": _rng.randf_range(1.8, 3.6),
			"phase": _rng.randf() * TAU,
			"speed": _rng.randf_range(0.5, 1.3),
		})


func _process(delta: float) -> void:
	_t += delta
	_accum += delta
	if _accum >= REDRAW_INTERVAL:
		_accum = fmod(_accum, REDRAW_INTERVAL)
		queue_redraw()


func _draw() -> void:
	var s := get_viewport_rect().size
	if _bg_tex != null:
		draw_texture_rect(_bg_tex, Rect2(Vector2.ZERO, s), false)
	else:
		var top := Palette.background_top
		var bottom := Palette.background_bottom
		draw_polygon(
			PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
			PackedColorArray([top, top, bottom, bottom]))

	# Tiny ambient stardust dots (fast rects)
	for d in _dust:
		var a := 0.25 + 0.35 * (0.5 + 0.5 * sin(_t * d["speed"] + d["phase"]))
		var r: float = d["r"]
		var p: Vector2 = d["pos"] * s
		draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), Color(1.0, 0.95, 0.82, a))

	# Twinkling 4-point star sparkles (fast crossed rects, zero polygon allocs)
	var gold := Palette.decor
	var white := Color(0.92, 0.88, 1.0, 0.9)
	for sp in _sparkles:
		var a := pow(maxf(0.0, sin(_t * sp["speed"] + sp["phase"])), 3.0)
		if a < 0.04:
			continue
		var p: Vector2 = sp["pos"] * s
		var r: float = sp["size"] * (0.55 + 0.45 * a)
		var thin := maxf(1.5, r * 0.22)
		var base_col: Color = gold if sp["gold"] else white
		var col := Color(base_col, base_col.a * a)
		draw_rect(Rect2(p.x - thin * 0.5, p.y - r, thin, r * 2.0), col)
		draw_rect(Rect2(p.x - r, p.y - thin * 0.5, r * 2.0, thin), col)
