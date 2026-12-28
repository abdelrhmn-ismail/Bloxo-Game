class_name PowerupEffect
extends Node2D
## Dedicated 3D sprite animations for all four power-ups:
##   hammer  – 3D golden hammer winds up, smashes down on the target block
##             with a golden shockwave and star spark burst.
##   bomb    – 3D ruby bomb drops onto the 3x3 center, swells with a sparking
##             fuse, then detonates into a fiery explosion & double shockwave.
##   shuffle – 3D amethyst shuffle arrows spin rapidly over the tray inside a
##             swirling magic vortex ring with purple/gold stardust.
##   undo    – 3D sapphire undo arrow sweeps counterclockwise across the board
##             with an icy-blue time-rewind ripple ring.

const HAMMER_IMPACT := 0.17
const BOMB_IMPACT := 0.24

var kind := ""
var origin := Vector2.ZERO
var target := Vector2.ZERO
var radius := 120.0
var duration := 0.55
var elapsed := 0.0
var _tex: Texture2D
var _particles: Array = []
var _rng := RandomNumberGenerator.new()


func setup(power_kind: String, from_pos: Vector2, target_pos: Vector2, area_radius: float) -> void:
	kind = power_kind
	origin = from_pos
	target = target_pos
	radius = maxf(64.0, area_radius)
	_tex = PowerupIcon.sprite_for(kind)
	_rng.randomize()

	match kind:
		"hammer":
			duration = 0.52
			_spawn_particles(18, 220.0, 520.0, [Color("#FFD84A"), Color("#FF9400"), Color("#FFFFFF")])
		"bomb":
			duration = 0.72
			_spawn_particles(32, 260.0, 680.0, [Color("#FF3B1F"), Color("#FFA800"), Color("#FFE866"), Color("#FFFFFF")])
		"shuffle":
			duration = 0.54
			_spawn_particles(20, 180.0, 440.0, [Color("#C05BFF"), Color("#FFD84A"), Color("#FFFFFF")])
		"undo":
			duration = 0.54
			_spawn_particles(20, 180.0, 440.0, [Color("#38B6FF"), Color("#A8ECFF"), Color("#FFFFFF")])
		_:
			duration = 0.4


func _spawn_particles(count: int, min_spd: float, max_spd: float, colors: Array) -> void:
	_particles.clear()
	for i in count:
		var ang := (float(i) / float(count)) * TAU + _rng.randf_range(-0.18, 0.18)
		_particles.append({
			"dir": Vector2.from_angle(ang),
			"speed": _rng.randf_range(min_spd, max_spd),
			"size": _rng.randf_range(9.0, 20.0),
			"color": colors[i % colors.size()],
			"star": i % 2 == 0,
		})


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	match kind:
		"hammer":
			_draw_hammer()
		"bomb":
			_draw_bomb()
		"shuffle":
			_draw_shuffle()
		"undo":
			_draw_undo()


# --- 1) HAMMER: wind-up → heavy smash → golden shockwave & sparks ----------

func _draw_hammer() -> void:
	var icon_size := radius * 1.95
	var pos := target
	var rot := 0.0
	var sc := 1.0
	var alpha := 1.0

	if elapsed < HAMMER_IMPACT:
		var k := elapsed / HAMMER_IMPACT
		if k < 0.55:
			# Fly in & wind back up
			var w := ease(k / 0.55, 0.35)
			pos = target + Vector2(radius * 0.55, -radius * (0.75 + 0.35 * w))
			rot = lerpf(0.25, 0.92, w)
			sc = lerpf(0.65, 1.15, w)
		else:
			# Fast downward smash onto the jewel block
			var s := ease((k - 0.55) / 0.45, 2.4)
			pos = target + Vector2(radius * lerpf(0.55, 0.18, s), -radius * lerpf(1.1, 0.18, s))
			rot = lerpf(0.92, -0.68, s)
			sc = lerpf(1.15, 1.05, s)
	else:
		var after := (elapsed - HAMMER_IMPACT) / maxf(0.01, duration - HAMMER_IMPACT)
		# Impact shockwave + radial golden sparks
		_draw_ring(target, radius * (0.25 + 1.35 * after), Color("#FFD84A"), (1.0 - after) * 0.95, 10.0 * (1.0 - after) + 2.0)
		if after < 0.45:
			var fk := 1.0 - after / 0.45
			draw_circle(target, radius * (0.35 + 0.45 * (1.0 - fk)), Color(1.0, 0.94, 0.65, fk * 0.72))
		_draw_particles(target, elapsed - HAMMER_IMPACT, 1.0 - after)

		# Recoil & fade out
		var recoil := sin(minf(after * 2.2, 1.0) * PI) * 0.22
		pos = target + Vector2(radius * 0.18, -radius * (0.18 + recoil))
		rot = -0.68 + recoil * 1.1
		sc = 1.05 - 0.15 * after
		alpha = clampf(1.0 - maxf(0.0, after - 0.35) / 0.65, 0.0, 1.0)

	_draw_sprite(pos, icon_size * sc, rot, alpha)


# --- 2) BOMB: drop → swelling sparkling fuse → fiery 3x3 detonation --------

func _draw_bomb() -> void:
	if elapsed < BOMB_IMPACT:
		var k := elapsed / BOMB_IMPACT
		var drop_k := minf(1.0, k / 0.42)
		var pos := origin.lerp(target, ease(drop_k, 0.45))
		pos.y -= sin(drop_k * PI) * 140.0
		var swell := 1.0 + 0.34 * pow(maxf(0.0, (k - 0.35) / 0.65), 1.5)
		var jitter := Vector2(_rng.randf_range(-5.0, 5.0), _rng.randf_range(-5.0, 5.0)) * maxf(0.0, k - 0.35)
		var icon_size := radius * 0.95 * swell

		# Pulsing danger target circle on the 3x3 zone
		var warn_a := 0.25 + 0.35 * sin(k * PI * 4.0)
		draw_circle(target, radius * 0.95, Color(1.0, 0.22, 0.15, warn_a * 0.35))
		_draw_ring(target, radius * 0.95, Color("#FF4D2E"), warn_a, 4.0)

		_draw_sprite(pos + jitter, icon_size, sin(k * PI * 5.0) * 0.14, 1.0)

		# Bright fuse spark flash
		var spark_pos := pos + Vector2(icon_size * 0.28, -icon_size * 0.32)
		var sr := 14.0 + 10.0 * (0.5 + 0.5 * sin(elapsed * 45.0))
		_draw_star(spark_pos, sr, Color("#FFF4A3"))
	else:
		var after := (elapsed - BOMB_IMPACT) / maxf(0.01, duration - BOMB_IMPACT)
		# Multi-layer fiery explosion fireball across the full 3x3 blast radius
		var blast_r := radius * (0.35 + 1.15 * ease(after, 0.4))
		var fade := 1.0 - after
		draw_circle(target, blast_r, Color(1.0, 0.26, 0.08, fade * 0.42))
		draw_circle(target, blast_r * 0.76, Color(1.0, 0.62, 0.06, fade * 0.58))
		draw_circle(target, blast_r * 0.48, Color(1.0, 0.95, 0.68, fade * 0.78))

		# Double expanding shockwave rings
		_draw_ring(target, radius * (0.3 + 1.35 * after), Color("#FFD238"), fade * 0.95, 12.0 * fade + 2.0)
		_draw_ring(target, radius * (0.15 + 1.05 * after), Color("#FF421F"), fade * 0.8, 7.0 * fade + 1.5)
		_draw_particles(target, elapsed - BOMB_IMPACT, fade)


# --- 3) SHUFFLE: spinning amethyst arrows + magic vortex over the tray -----

func _draw_shuffle() -> void:
	var k := elapsed / duration
	var fade := 1.0 - maxf(0.0, (k - 0.55) / 0.45)
	var pop := sin(minf(k * 1.6, 1.0) * PI)
	var sc := 0.8 + 0.42 * pop
	var rot := ease(k, 0.45) * TAU * 1.25

	# Swirling amethyst vortex rings
	_draw_ring(target, radius * (0.25 + 0.95 * k), Color("#C85BFF"), (1.0 - k) * 0.85, 8.0 * (1.0 - k) + 2.0)
	_draw_ring(target, radius * (0.15 + 0.65 * k), Color("#FFD84A"), (1.0 - k) * 0.65, 4.5 * (1.0 - k) + 1.5)
	draw_circle(target, radius * 0.55 * (1.0 - k * 0.4), Color(0.65, 0.2, 1.0, (1.0 - k) * 0.25))
	_draw_particles(target, elapsed, 1.0 - k)
	_draw_sprite(target, radius * 0.92 * sc, rot, fade)


# --- 4) UNDO: counterclockwise sapphire time-rewind sweep across board -----

func _draw_undo() -> void:
	var k := elapsed / duration
	var fade := 1.0 - maxf(0.0, (k - 0.55) / 0.45)
	var pop := sin(minf(k * 1.6, 1.0) * PI)
	var sc := 0.82 + 0.4 * pop
	var rot := 0.65 - ease(k, 0.45) * TAU * 1.15 # counterclockwise rewind!

	# Sapphire time-rewind ripple rings
	_draw_ring(target, radius * (0.95 - 0.7 * k), Color("#38B6FF"), (1.0 - k) * 0.85, 8.0 * (1.0 - k) + 2.0)
	_draw_ring(target, radius * (0.2 + 0.85 * k), Color("#A8ECFF"), (1.0 - k) * 0.6, 4.0 * (1.0 - k) + 1.5)
	draw_circle(target, radius * 0.5 * (1.0 - k * 0.35), Color(0.12, 0.55, 1.0, (1.0 - k) * 0.24))
	_draw_particles(target, elapsed, 1.0 - k)
	_draw_sprite(target, radius * 0.95 * sc, rot, fade)


# --- drawing helpers -------------------------------------------------------

func _draw_sprite(pos: Vector2, side: float, rot: float, alpha: float) -> void:
	if _tex == null or alpha <= 0.01 or side <= 2.0:
		return
	draw_set_transform(pos, rot, Vector2.ONE)
	var rect := Rect2(-Vector2(side, side) * 0.5, Vector2(side, side))
	draw_texture_rect(_tex, rect, false, Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_ring(center: Vector2, r: float, color: Color, alpha: float, width: float) -> void:
	if r <= 2.0 or alpha <= 0.01:
		return
	draw_arc(center, r, 0.0, TAU, 40, Color(color, alpha), width, true)


func _draw_particles(center: Vector2, t_since: float, alpha: float) -> void:
	if alpha <= 0.02:
		return
	for p in _particles:
		var s: float = p["size"] * alpha
		if s < 1.5:
			continue
		var pos: Vector2 = center + p["dir"] * (p["speed"] * t_since)
		var col := Color(p["color"], alpha)
		if p["star"]:
			_draw_star(pos, s, col)
		else:
			draw_circle(pos, s * 0.45, col)


func _draw_star(p: Vector2, r: float, col: Color) -> void:
	if r < 1.5:
		return
	var thin := r * 0.26
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(0, -r), p + Vector2(thin, 0),
		p + Vector2(0, r), p + Vector2(-thin, 0),
	]), col)
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(-r, 0), p + Vector2(0, -thin),
		p + Vector2(r, 0), p + Vector2(0, thin),
	]), col)
