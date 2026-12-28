class_name CellPainter
extends RefCounted
## Draws each block cell as a vivid 3D faceted jewel:
## chamfered octagonal gem cut, 8 directional light/shadow bevel facets,
## refracted crystal table, crisp rim highlights, and a star sparkle glint.
##
## Speed: every cell is drawn at one base size and scaled with
## draw_set_transform, so the cached StyleBoxes are reused across animations.

const K_GEM_GLOW := 3

## Size every cell is drawn at before scaling. GameScreen sets it to the
## board cell size, so board cells are drawn 1:1.
static var base_size := 128.0
static var _styles := {}
static var _empty_style: StyleBoxFlat
static var _empty_sig: Array = []
static var _gem_tex: Dictionary = {}
static var _gem_tex_loaded := false


## Called when the board cell size changes (new screen size).
static func set_base_size(size: float) -> void:
	if size > 1.0 and not is_equal_approx(size, base_size):
		base_size = size
		_styles.clear()


static func _ensure_gem_textures() -> void:
	if _gem_tex_loaded:
		return
	_gem_tex_loaded = true
	for idx in Palette.piece_colors.size():
		var path := "res://assets/images/gems/gem_%d.webp" % idx
		if ResourceLoader.exists(path):
			var tex = load(path)
			if tex is Texture2D:
				_gem_tex[Palette.piece_colors[idx].to_rgba32()] = tex


static func draw_cell(ci: CanvasItem, rect: Rect2, color: Color, alpha: float = 1.0, flash: float = 0.0) -> void:
	var a := clampf(alpha, 0.0, 1.0)
	if a <= 0.01 or rect.size.x <= 0.0:
		return
	_ensure_gem_textures()
	var tex: Texture2D = _gem_tex.get(color.to_rgba32())
	if tex != null:
		var m := 1.0 + maxf(0.0, flash)
		ci.draw_texture_rect(tex, rect.grow(rect.size.x * 0.125), false, Color(m, m, m, a))
		return
	var sa := snappedf(a, 0.05)
	var k := rect.size.x / base_size
	var local := Rect2(Vector2.ZERO, rect.size / k)
	ci.draw_set_transform(rect.position, 0.0, Vector2(k, k))
	draw_gem_vector(ci, local, color.lightened(clampf(flash, 0.0, 1.0)) if flash > 0.01 else color, sa)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Empty board cells are always drawn at the board size, so one style.
static func draw_empty(ci: CanvasItem, rect: Rect2) -> void:
	var sig := [Palette.cell_empty, Palette.cell_empty_edge, Palette.cell_radius, rect.size.x]
	if _empty_style == null or sig != _empty_sig:
		var radius := int(rect.size.x * Palette.cell_radius)
		_empty_style = _new_style(Palette.cell_empty, radius)
		_empty_style.set_border_width_all(maxi(2, int(rect.size.x * 0.035)))
		_empty_style.border_color = Palette.cell_empty_edge
		_empty_sig = sig
	ci.draw_style_box(_empty_style, rect)


## Number key for the style cache (much cheaper than building strings).
static func _key(kind: int, color: Color, a: float, w: float) -> int:
	return ((kind * 4096 + clampi(int(w), 0, 4095)) * 32 + roundi(a * 20.0)) * 4294967296 \
		+ color.to_rgba32()


# --- faceted 3D jewel style -------------------------------------------------

static func draw_gem_vector(ci: CanvasItem, rect: Rect2, color: Color, a: float) -> void:
	var w := rect.size.x
	var h := rect.size.y

	# Soft radiant halo behind the jewel
	var key := _key(K_GEM_GLOW, color, a, w)
	var g: StyleBoxFlat = _styles.get(key)
	if g == null:
		g = _new_style(Color(color.darkened(0.6), 0.85 * a), int(w * 0.18))
		g.shadow_color = Color(color.lightened(0.1), 0.5 * a)
		g.shadow_size = maxi(3, int(w * 0.11))
		_store(key, g)
	ci.draw_style_box(g, rect.grow(-w * 0.02))

	# Outer chamfered octagon (cut gemstone silhouette)
	var cut := w * 0.17
	var p := rect.position
	var o: Array[Vector2] = [
		p + Vector2(cut, 0.0),          # 0: top-left
		p + Vector2(w - cut, 0.0),      # 1: top-right
		p + Vector2(w, cut),            # 2: right-top
		p + Vector2(w, h - cut),        # 3: right-bottom
		p + Vector2(w - cut, h),        # 4: bottom-right
		p + Vector2(cut, h),            # 5: bottom-left
		p + Vector2(0.0, h - cut),      # 6: left-bottom
		p + Vector2(0.0, cut),          # 7: left-top
	]

	# Inner crown table octagon
	var inset := w * 0.24
	var icut := w * 0.09
	var x0 := p.x + inset
	var y0 := p.y + inset
	var x1 := p.x + w - inset
	var y1 := p.y + h - inset
	var i: Array[Vector2] = [
		Vector2(x0 + icut, y0),         # 0: top-left
		Vector2(x1 - icut, y0),         # 1: top-right
		Vector2(x1, y0 + icut),         # 2: right-top
		Vector2(x1, y1 - icut),         # 3: right-bottom
		Vector2(x1 - icut, y1),         # 4: bottom-right
		Vector2(x0 + icut, y1),         # 5: bottom-left
		Vector2(x0, y1 - icut),         # 6: left-bottom
		Vector2(x0, y0 + icut),         # 7: left-top
	]

	# 8 directional bevel facets (bright top-left light source, rich dark bottom-right)
	_poly(ci, [o[0], o[1], i[1], i[0]], Color(color.lightened(0.45), a)) # top
	_poly(ci, [o[1], o[2], i[2], i[1]], Color(color.lightened(0.18), a)) # top-right chamfer
	_poly(ci, [o[2], o[3], i[3], i[2]], Color(color.darkened(0.18), a))  # right
	_poly(ci, [o[3], o[4], i[4], i[3]], Color(color.darkened(0.45), a))  # bottom-right chamfer
	_poly(ci, [o[4], o[5], i[5], i[4]], Color(color.darkened(0.38), a))  # bottom
	_poly(ci, [o[5], o[6], i[6], i[5]], Color(color.darkened(0.16), a))  # bottom-left chamfer
	_poly(ci, [o[6], o[7], i[7], i[6]], Color(color.lightened(0.22), a)) # left
	_poly(ci, [o[7], o[0], i[0], i[7]], Color(color.lightened(0.62), a)) # top-left chamfer (brightest)

	# Inner crystal table with diagonal refraction split
	_poly(ci, [i[0], i[1], i[2], i[6], i[7]], Color(color.lightened(0.16), a))
	_poly(ci, [i[2], i[3], i[4], i[5], i[6]], Color(color.darkened(0.04), a))

	# Subtle bright glossy sheen band across upper table
	var sheen := [
		i[7].lerp(i[0], 0.35),
		i[0].lerp(i[1], 0.85),
		i[1].lerp(i[2], 0.6),
		i[7].lerp(i[6], 0.45),
	]
	_poly(ci, sheen, Color(1.0, 1.0, 1.0, 0.24 * a))

	# Crisp inner facet rim (white top-left highlight, deep shadow bottom-right)
	var rim_w := maxf(1.2, w * 0.022)
	ci.draw_polyline(PackedVector2Array([i[6], i[7], i[0], i[1], i[2]]),
		Color(1.0, 1.0, 1.0, 0.55 * a), rim_w, true)
	ci.draw_polyline(PackedVector2Array([i[2], i[3], i[4], i[5], i[6]]),
		Color(color.darkened(0.55), 0.45 * a), rim_w, true)

	# Outer gem edge outline
	var outer_loop := PackedVector2Array([o[0], o[1], o[2], o[3], o[4], o[5], o[6], o[7], o[0]])
	ci.draw_polyline(outer_loop, Color(color.darkened(0.55), 0.9 * a), maxf(1.5, w * 0.028), true)

	# Crisp 4-point star sparkle glint on top-left corner of the table
	var c: Vector2 = i[0].lerp(i[7], 0.45) + Vector2(w * 0.02, w * 0.02)
	var r := w * 0.12
	var thin := r * 0.22
	_poly(ci, [c + Vector2(0, -r), c + Vector2(thin, 0), c + Vector2(0, r), c + Vector2(-thin, 0)],
		Color(1.0, 1.0, 1.0, 0.92 * a))
	_poly(ci, [c + Vector2(-r, 0), c + Vector2(0, -thin), c + Vector2(r, 0), c + Vector2(0, thin)],
		Color(1.0, 1.0, 1.0, 0.92 * a))
	ci.draw_circle(c, r * 0.2, Color(1.0, 1.0, 1.0, 0.95 * a))


# --- helpers -----------------------------------------------------------------

static func _poly(ci: CanvasItem, points: Array, color: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array(points), color)


static func _new_style(bg: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	return s


static func _store(key: int, s: StyleBoxFlat) -> void:
	if _styles.size() > 1500:
		_styles.clear()
	_styles[key] = s
