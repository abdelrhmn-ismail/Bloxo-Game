class_name IconButton
extends Button
## A themed button showing a drawn icon (e.g. gear, sound, music, vibration).
## Icons come from PowerupIcon.draw_icon(). Set `muted = true` for an OFF state.

var icon_kind := ""
var muted := false


func _init(kind: String = "gear", side: float = 120.0, color: Color = Color.TRANSPARENT) -> void:
	icon_kind = kind
	UIKit.style_button(self, Vector2(side, side), 40, color)
	text = ""


func set_muted(is_muted: bool, on_color: Color, off_color: Color) -> void:
	muted = is_muted
	var col := off_color if muted else on_color
	add_theme_stylebox_override("normal", UIKit._solid_style(col, 10))
	add_theme_stylebox_override("hover", UIKit._solid_style(col.lightened(0.08), 10))
	add_theme_stylebox_override("pressed", UIKit._solid_style(col.darkened(0.08), 3))
	add_theme_stylebox_override("disabled", get_theme_stylebox("normal"))
	queue_redraw()


func _draw() -> void:
	var icon_col := Color(0.8, 0.75, 0.92, 0.55) if muted else Color.WHITE
	var s := minf(size.x, size.y) * 0.62
	PowerupIcon.draw_icon(self, icon_kind, size * 0.5, s, icon_col)
	if muted:
		var r := s * 0.44
		var c := size * 0.5
		draw_line(c + Vector2(-r, -r), c + Vector2(r, r), Palette.outline, 12.0, true)
		draw_line(c + Vector2(-r, -r), c + Vector2(r, r), Color("#FF3B5C"), 7.0, true)
