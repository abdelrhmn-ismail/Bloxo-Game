class_name PowerupIcon
extends Control
## A jewel-styled power-up medallion icon with an optional count or "+N" label.
## draw_icon() and color_for() are also used by PowerupButton.

var kind := ""
var label_text := ""

const KIND_COLORS := {
	"hammer": Color("#FF7A00"),  # Fire Amber / Gold
	"bomb": Color("#FF2352"),    # Ruby Red
	"shuffle": Color("#9C3DFF"), # Amethyst Purple
	"undo": Color("#1E88FF"),    # Sapphire Blue
}


static func color_for(power_kind: String) -> Color:
	return KIND_COLORS.get(power_kind, Palette.button)


func _init(power_kind: String = "", text: String = "", side: float = 110.0) -> void:
	kind = power_kind
	label_text = text
	custom_minimum_size = Vector2(side, side * 1.32)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var side := size.x
	var center := Vector2(side * 0.5, side * 0.48)
	var r := side * 0.44
	var tint := color_for(kind)
	# Jeweled medallion backdrop
	draw_circle(center, r + 4.0, Color(tint, 0.28))
	draw_circle(center, r, tint.darkened(0.45))
	draw_circle(center + Vector2(-r * 0.14, -r * 0.16), r * 0.52, Color(tint.lightened(0.25), 0.35))
	draw_arc(center, r, 0.0, TAU, 32, tint.lightened(0.25), maxf(2.5, side * 0.035), true)
	draw_icon(self, kind, center, side * 0.58, Color.WHITE)
	if label_text != "":
		var font := UIKit.number_font()
		if font == null:
			font = get_theme_default_font()
		var fs := int(side * 0.3)
		draw_string_outline(font, Vector2(0, side * 1.24), label_text, HORIZONTAL_ALIGNMENT_CENTER, side, fs, 6, Palette.outline)
		draw_string(font, Vector2(0, side * 1.24), label_text, HORIZONTAL_ALIGNMENT_CENTER, side, fs, Palette.accent)


## Draws the icon for `kind` centred at `c`, roughly `s` wide.
static func draw_icon(ci: CanvasItem, power_kind: String, c: Vector2, s: float, color: Color) -> void:
	var w := maxf(2.5, s * 0.1)
	var shadow := Color(0.06, 0.01, 0.16, 0.55)
	var off := Vector2(0.0, maxf(2.0, s * 0.05))
	match power_kind:
		"hammer":
			# handle (shadow + warm gold handle)
			var h0 := c + Vector2(-0.36, 0.38) * s
			var h1 := c + Vector2(0.08, -0.06) * s
			ci.draw_line(h0 + off, h1 + off, shadow, w * 1.45, true)
			ci.draw_line(h0, h1, Color("#FFD060").lerp(color, 0.45), w * 1.25, true)
			# faceted hammer head
			var head_pts := [Vector2(-0.34, -0.16), Vector2(0.34, -0.16), Vector2(0.34, 0.16), Vector2(-0.34, 0.16)]
			var head := PackedVector2Array()
			var head_sh := PackedVector2Array()
			for p in head_pts:
				var pt: Vector2 = c + (p.rotated(PI / 4) + Vector2(0.14, -0.14)) * s
				head.append(pt)
				head_sh.append(pt + off)
			ci.draw_colored_polygon(head_sh, shadow)
			ci.draw_colored_polygon(head, color)
			# crisp specular strip on hammer head
			var shine := PackedVector2Array()
			for p in [Vector2(-0.26, -0.11), Vector2(0.26, -0.11), Vector2(0.26, -0.02), Vector2(-0.26, -0.02)]:
				shine.append(c + (p.rotated(PI / 4) + Vector2(0.14, -0.14)) * s)
			ci.draw_colored_polygon(shine, Color(1, 1, 1, 0.55))
		"bomb":
			var body := c + Vector2(-0.06, 0.1) * s
			ci.draw_circle(body + off, s * 0.32, shadow)
			ci.draw_circle(body, s * 0.31, color)
			ci.draw_circle(body + Vector2(-0.1, -0.1) * s, s * 0.09, Color(1, 1, 1, 0.65))
			# golden fuse collar + fuse + glowing spark
			var cap := body + Vector2(0.18, -0.22) * s
			ci.draw_circle(cap, s * 0.075, Palette.accent)
			ci.draw_line(cap, c + Vector2(0.31, -0.36) * s, Color("#FFE082"), w * 0.9, true)
			_star(ci, c + Vector2(0.35, -0.4) * s, s * 0.15, Palette.accent)
			_star(ci, c + Vector2(0.35, -0.4) * s, s * 0.08, Color.WHITE)
		"shuffle":
			var a1 := c + Vector2(-0.36, -0.22) * s
			var b1 := c + Vector2(0.36, 0.22) * s
			var a2 := c + Vector2(-0.36, 0.22) * s
			var b2 := c + Vector2(0.36, -0.22) * s
			ci.draw_line(a1 + off, b1 + off, shadow, w * 1.15, true)
			ci.draw_line(a2 + off, b2 + off, shadow, w * 1.15, true)
			ci.draw_line(a1, b1, color, w, true)
			ci.draw_line(a2, b2, color, w, true)
			_arrow_head(ci, b1, (b1 - a1).normalized(), s * 0.19, color)
			_arrow_head(ci, b2, (b2 - a2).normalized(), s * 0.19, color)
		"undo":
			var center := c + Vector2(0.04, 0.06) * s
			var r := s * 0.3
			ci.draw_arc(center + off, r, PI * 1.05, PI * 2.25, 24, shadow, w * 1.15, true)
			ci.draw_arc(center, r, PI * 1.05, PI * 2.25, 24, color, w, true)
			var tip := center + Vector2.from_angle(PI * 1.05) * r
			_arrow_head(ci, tip + Vector2(0, 0.02) * s, Vector2(-0.2, 1).normalized(), s * 0.2, color)
		"sound":
			# Speaker body + cone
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
			# Sound waves
			ci.draw_arc(c + Vector2(0.08, 0.0) * s, s * 0.17, -0.75, 0.75, 12, color, w * 0.85, true)
			ci.draw_arc(c + Vector2(0.08, 0.0) * s, s * 0.31, -0.82, 0.82, 14, color, w * 0.85, true)
		"music":
			# Double eighth note (♫)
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
			# Phone body + side vibration waves
			var ph := Rect2(c - Vector2(0.18, 0.30) * s, Vector2(0.36, 0.60) * s)
			var ph_style := StyleBoxFlat.new()
			ph_style.bg_color = color
			ph_style.set_corner_radius_all(maxi(3, int(s * 0.07)))
			ph_style.anti_aliasing = true
			ci.draw_style_box(ph_style, ph)
			var scr := Rect2(ph.position + Vector2(0.05, 0.08) * s, ph.size - Vector2(0.10, 0.18) * s)
			ci.draw_rect(scr, Color(0.12, 0.04, 0.28, 0.55))
			# Left & right vibration arcs
			ci.draw_arc(c + Vector2(-0.22, 0.0) * s, s * 0.14, PI - 0.8, PI + 0.8, 12, color, w * 0.8, true)
			ci.draw_arc(c + Vector2(-0.28, 0.0) * s, s * 0.22, PI - 0.75, PI + 0.75, 12, color, w * 0.75, true)
			ci.draw_arc(c + Vector2(0.22, 0.0) * s, s * 0.14, -0.8, 0.8, 12, color, w * 0.8, true)
			ci.draw_arc(c + Vector2(0.28, 0.0) * s, s * 0.22, -0.75, 0.75, 12, color, w * 0.75, true)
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


static func _arrow_head(ci: CanvasItem, tip: Vector2, dir: Vector2, length: float, color: Color) -> void:
	var side := dir.orthogonal() * length * 0.62
	var back := tip - dir * length
	ci.draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), color)


static func _star(ci: CanvasItem, p: Vector2, r: float, color: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.28, 0), p + Vector2(0, r), p + Vector2(-r * 0.28, 0)]), color)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r, 0), p + Vector2(0, -r * 0.28), p + Vector2(r, 0), p + Vector2(0, r * 0.28)]), color)
