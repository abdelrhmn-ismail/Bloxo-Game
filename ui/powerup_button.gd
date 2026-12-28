class_name PowerupButton
extends Button
## In-game jewel-styled power-up button:
##   - Distinct vibrant jewel color per power-up kind
##   - Golden count badge (0..9)
##   - Live play-time charging progress bar + MM:SS countdown timer
##   - Golden flash celebration when +1 charge completes

var kind := ""
var count := 0
var active := false
var charge_ratio := 0.0
var seconds_left := 0
var _flash := 0.0
var _base_color := Color.BLUE


func _init(power_kind: String = "") -> void:
	kind = power_kind
	_base_color = PowerupIcon.color_for(kind)
	custom_minimum_size = Vector2(204, 152)
	size = Vector2(204, 152)
	focus_mode = Control.FOCUS_NONE
	text = ""
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(s, empty)
	pressed.connect(func(): Audio.play("click"))


func set_state(new_count: int, is_active: bool, ratio: float = 0.0, secs_left: int = 0) -> void:
	var changed := (count != new_count or active != is_active
		or not is_equal_approx(charge_ratio, ratio) or seconds_left != secs_left)
	count = new_count
	active = is_active
	charge_ratio = clampf(ratio, 0.0, 1.0)
	seconds_left = maxi(0, secs_left)
	disabled = count <= 0 and not active
	if changed:
		queue_redraw()


func update_charge(ratio: float, secs_left: int) -> void:
	var r := clampf(ratio, 0.0, 1.0)
	var s := maxi(0, secs_left)
	if absf(r - charge_ratio) >= 0.005 or s != seconds_left:
		charge_ratio = r
		seconds_left = s
		queue_redraw()


## Brief golden glow pulse when play-time charging grants +1.
func flash_earned() -> void:
	_flash = 1.0
	var tw := create_tween()
	tw.tween_method(func(v: float):
		_flash = v
		queue_redraw(), 1.0, 0.0, 0.75)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var ready := count > 0 or active
	var bg_col := _base_color.darkened(0.32 if ready else 0.72)
	var edge_col := Palette.accent if active else (_base_color.lightened(0.22) if ready else _base_color.darkened(0.25))

	# Outer card with 3D jewel bottom bevel
	var card := StyleBoxFlat.new()
	card.bg_color = bg_col
	card.set_corner_radius_all(26)
	card.border_width_top = 3
	card.border_width_left = 3
	card.border_width_right = 3
	card.border_width_bottom = 8
	card.border_color = edge_col
	card.shadow_color = Color(_base_color if not active else Palette.accent, 0.45 if ready else 0.18)
	card.shadow_size = 12 if ready else 6
	card.shadow_offset = Vector2(0, 4)
	card.anti_aliasing = true
	draw_style_box(card, Rect2(Vector2.ZERO, size))

	# Subtle top glossy highlight band
	var shine := StyleBoxFlat.new()
	shine.bg_color = Color(1.0, 1.0, 1.0, 0.14 if ready else 0.06)
	shine.set_corner_radius_all(20)
	draw_style_box(shine, Rect2(Vector2(10, 6), Vector2(w - 20, h * 0.34)))

	# Power-up icon
	var icon_col := Palette.accent if active else (Color.WHITE if ready else Color(0.82, 0.78, 0.92, 0.72))
	PowerupIcon.draw_icon(self, kind, Vector2(w * 0.41, h * 0.37), h * 0.44, icon_col)

	# Golden count badge (top-right)
	var badge := Vector2(w - 34, 30)
	var badge_bg := Palette.accent if count > 0 else Color("#3A246B")
	var badge_txt := Palette.outline if count > 0 else Color("#C8B8F0")
	draw_circle(badge, 23, badge_bg)
	draw_arc(badge, 23, 0, TAU, 24, Palette.outline if count > 0 else _base_color.darkened(0.1), 3.0, true)
	var num_font := UIKit.number_font()
	if num_font == null:
		num_font = get_theme_default_font()
	draw_string(num_font, badge + Vector2(-23, 10), str(count), HORIZONTAL_ALIGNMENT_CENTER, 46, 27, badge_txt)

	# Live charging progress bar + countdown timer along the bottom
	var bar_rect := Rect2(Vector2(16, h - 48), Vector2(w - 32, 30))
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#10042A")
	track.set_corner_radius_all(12)
	track.set_border_width_all(2)
	track.border_color = Color(Palette.accent if charge_ratio > 0.0 else _base_color, 0.55)
	track.anti_aliasing = true
	draw_style_box(track, bar_rect)

	if charge_ratio > 0.01:
		var fill_w := maxf(16.0, (bar_rect.size.x - 4.0) * charge_ratio)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("#00E05A") if count >= Rewards.MAX_EACH else Color("#FFB800")
		fill.set_corner_radius_all(10)
		fill.anti_aliasing = true
		draw_style_box(fill, Rect2(bar_rect.position + Vector2(2, 2), Vector2(fill_w, bar_rect.size.y - 4.0)))

	var timer_text := "MAX" if count >= Rewards.MAX_EACH else Rewards.format_time(seconds_left)
	var text_pos := Vector2(bar_rect.position.x, bar_rect.position.y + 23)
	draw_string_outline(num_font, text_pos, timer_text, HORIZONTAL_ALIGNMENT_CENTER, bar_rect.size.x, 22, 5, Palette.outline)
	draw_string(num_font, text_pos, timer_text, HORIZONTAL_ALIGNMENT_CENTER, bar_rect.size.x, 22, Color.WHITE)

	# Golden celebration flash when +1 is earned
	if _flash > 0.01:
		var glow := StyleBoxFlat.new()
		glow.bg_color = Color(Palette.accent, 0.45 * _flash)
		glow.set_corner_radius_all(26)
		glow.set_border_width_all(5)
		glow.border_color = Color(1.0, 0.96, 0.7, _flash)
		draw_style_box(glow, Rect2(Vector2.ZERO, size))
