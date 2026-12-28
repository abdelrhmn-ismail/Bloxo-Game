class_name PowerupIcon
extends Control
## A circular jewel-orb power-up medallion with 3D jewel icon sprites and an
## optional count or "+N" label. Also provides shared icon/orb helpers for
## PowerupButton and IconButton.

var kind := ""
var label_text := ""

const KIND_COLORS := {
	"hammer": Color("#FF8A00"),  # Radiant Amber / Gold
	"bomb": Color("#FF1E4B"),    # Vivid Ruby Red
	"shuffle": Color("#A838FF"), # Royal Amethyst Purple
	"undo": Color("#1E88FF"),    # Bright Sapphire Blue
}

const SPRITE_PATHS := {
	"hammer": "res://assets/images/power_hammer.webp",
	"bomb": "res://assets/images/power_bomb.webp",
	"shuffle": "res://assets/images/power_shuffle.webp",
	"undo": "res://assets/images/power_undo.webp",
}

static var _textures := {}


static func color_for(power_kind: String) -> Color:
	return KIND_COLORS.get(power_kind, Palette.button)


static func sprite_for(power_kind: String) -> Texture2D:
	if not SPRITE_PATHS.has(power_kind):
		return null
	if not _textures.has(power_kind):
		var path: String = SPRITE_PATHS[power_kind]
		_textures[power_kind] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[power_kind]


## Draws a glossy circular jewel orb backdrop centred at `c` with radius `r`.
static func draw_jewel_orb(ci: CanvasItem, c: Vector2, r: float, tint: Color, bright: bool = true) -> void:
	# Soft outer aura
	ci.draw_circle(c, r + 5.0, Color(tint, 0.28 if bright else 0.12))
	# Deep jeweled sphere body
	var base := tint.darkened(0.18 if bright else 0.62)
	ci.draw_circle(c, r, base)
	# Richer lower inner core for 3D depth
	ci.draw_circle(c + Vector2(0.0, r * 0.14), r * 0.82, tint.darkened(0.35 if bright else 0.72))
	# Radiant center glow
	ci.draw_circle(c + Vector2(-r * 0.08, -r * 0.1), r * 0.62, Color(tint.lightened(0.28), 0.45 if bright else 0.18))
	# Top glossy specular highlight
	ci.draw_circle(c + Vector2(-r * 0.16, -r * 0.34), r * 0.34, Color(1.0, 1.0, 1.0, 0.28 if bright else 0.10))
	# Crisp metallic inner rim
	ci.draw_arc(c, r - 1.5, 0.0, TAU, 40, tint.lightened(0.38 if bright else 0.05), 3.0, true)


func _init(power_kind: String = "", text: String = "", side: float = 110.0) -> void:
	kind = power_kind
	label_text = text
	custom_minimum_size = Vector2(side, side * 1.32)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var side := size.x
	var center := Vector2(side * 0.5, side * 0.48)
	var r := side * 0.44
	draw_jewel_orb(self, center, r, color_for(kind), true)
	draw_icon(self, kind, center, side * 0.66, Color.WHITE)
	if label_text != "":
		var font := UIKit.number_font()
		if font == null:
			font = get_theme_default_font()
		var fs := int(side * 0.3)
		draw_string_outline(font, Vector2(0, side * 1.24), label_text, HORIZONTAL_ALIGNMENT_CENTER, side, fs, 6, Palette.outline)
		draw_string(font, Vector2(0, side * 1.24), label_text, HORIZONTAL_ALIGNMENT_CENTER, side, fs, Palette.accent)


## Draws the icon for `kind` centred at `c`, roughly `s` wide.
## Power-ups use crisp 3D WebP sprites; UI icons (gear, sound, music, vibration)
## are drawn as clean vector shapes.
static func draw_icon(ci: CanvasItem, power_kind: String, c: Vector2, s: float, color: Color) -> void:
	var tex := sprite_for(power_kind)
	if tex != null:
		var rect := Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s))
		ci.draw_texture_rect(tex, rect, false, color)
		return
	var w := maxf(2.5, s * 0.1)
	var shadow := Color(0.06, 0.01, 0.16, 0.55)
	var off := Vector2(0.0, maxf(2.0, s * 0.05))
	match power_kind:
		"sound":
			var spk := PackedVector2Array([
				c + Vector2(-0.34, -0.14) * s, c + Vector2(-0.14, -0.14) * s,
				c + Vector2(0.08, -0.34) * s, c + Vector2(0.08, 0.34) * s,
				c + Vector2(-0.14, 0.14) * s, c + Vector2(-0.34, 0.14) * s,
			])
			var spk_sh := PackedVector2Array()
			for pt in spk:
				spk_sh.append(pt + off)
			ci.draw_colored_polygon(spk_sh, shadow)
			ci.draw_colored_polygon(spk, color)
			ci.draw_arc(c + Vector2(0.08, 0.0) * s, s * 0.17, -0.75, 0.75, 12, color, w * 0.85, true)
			ci.draw_arc(c + Vector2(0.08, 0.0) * s, s * 0.31, -0.82, 0.82, 14, color, w * 0.85, true)
		"music":
			var n1 := c + Vector2(-0.22, 0.24) * s
			var n2 := c + Vector2(0.20, 0.18) * s
			var top1 := c + Vector2(-0.12, -0.28) * s
			var top2 := c + Vector2(0.30, -0.34) * s
			ci.draw_line(n1 + Vector2(0.1, 0) * s, top1, color, w * 0.9, true)
			ci.draw_line(n2 + Vector2(0.1, 0) * s, top2, color, w * 0.9, true)
			ci.draw_line(top1, top2, color, w * 1.4, true)
			ci.draw_circle(n1 + off, s * 0.13, shadow)
			ci.draw_circle(n2 + off, s * 0.13, shadow)
			ci.draw_circle(n1, s * 0.13, color)
			ci.draw_circle(n2, s * 0.13, color)
		"vibration":
			var ph := Rect2(c - Vector2(0.18, 0.30) * s, Vector2(0.36, 0.60) * s)
			var ph_style := StyleBoxFlat.new()
			ph_style.bg_color = color
			ph_style.set_corner_radius_all(maxi(3, int(s * 0.07)))
			ph_style.anti_aliasing = true
			ci.draw_style_box(ph_style, ph)
			var scr := Rect2(ph.position + Vector2(0.05, 0.08) * s, ph.size - Vector2(0.10, 0.18) * s)
			ci.draw_rect(scr, Color(0.12, 0.04, 0.28, 0.55))
			ci.draw_arc(c + Vector2(-0.22, 0.0) * s, s * 0.14, PI - 0.8, PI + 0.8, 12, color, w * 0.8, true)
			ci.draw_arc(c + Vector2(-0.28, 0.0) * s, s * 0.22, PI - 0.75, PI + 0.75, 12, color, w * 0.75, true)
			ci.draw_arc(c + Vector2(0.22, 0.0) * s, s * 0.14, -0.8, 0.8, 12, color, w * 0.8, true)
			ci.draw_arc(c + Vector2(0.28, 0.0) * s, s * 0.22, -0.75, 0.75, 12, color, w * 0.75, true)
		"trophy":
			# Cup body
			var cup := PackedVector2Array([
				c + Vector2(-0.28, -0.34) * s, c + Vector2(0.28, -0.34) * s,
				c + Vector2(0.20, 0.06) * s, c + Vector2(-0.20, 0.06) * s,
			])
			ci.draw_colored_polygon(cup, color)
			# Handles
			ci.draw_arc(c + Vector2(-0.26, -0.18) * s, s * 0.14, PI * 0.5, PI * 1.5, 12, color, w * 0.8, true)
			ci.draw_arc(c + Vector2(0.26, -0.18) * s, s * 0.14, -PI * 0.5, PI * 0.5, 12, color, w * 0.8, true)
			# Stem + base
			ci.draw_line(c + Vector2(0, 0.06) * s, c + Vector2(0, 0.28) * s, color, w * 1.3, true)
			ci.draw_rect(Rect2(c + Vector2(-0.24, 0.26) * s, Vector2(0.48, 0.12) * s), color)
		"gear":
			for i in 8:
				var tooth := PackedVector2Array()
				for p in [Vector2(-0.07, -0.44), Vector2(0.07, -0.44), Vector2(0.09, -0.25), Vector2(-0.09, -0.25)]:
					tooth.append(c + p.rotated(i * TAU / 8.0) * s)
				ci.draw_colored_polygon(tooth, color)
			ci.draw_circle(c, s * 0.3, color)
			ci.draw_circle(c, s * 0.12, Color(0, 0, 0, 0.45))
		_:
			ci.draw_circle(c, s * 0.3, color)
