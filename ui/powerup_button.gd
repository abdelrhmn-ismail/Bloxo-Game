class_name PowerupButton
extends Button
## In-game circular jewel-orb power-up button:
##   - Glossy circular jewel orb with 3D jewel icon sprite
##   - Smooth glowing golden radial progress ring sweeping clockwise from 12:00
##   - Golden count badge tucked at top-right edge of the orb
##   - Clean rounded dark-purple pill countdown timer (MM:SS or MAX) at bottom
##   - Golden celebration flash when +1 charge completes

var kind := ""
var count := 0
var active := false
var can_watch_ad := false
var charge_ratio := 0.0
var seconds_left := 0
var _flash := 0.0
var _base_color := Color.BLUE
var _pill_ready: StyleBoxFlat
var _pill_dim: StyleBoxFlat


func _init(power_kind: String = "") -> void:
	kind = power_kind
	_base_color = PowerupIcon.color_for(kind)
	_pill_ready = _make_pill(Color(Palette.accent, 0.75))
	_pill_dim = _make_pill(Color(_base_color, 0.75))
	custom_minimum_size = Vector2(204, 184)
	size = Vector2(204, 184)
	focus_mode = Control.FOCUS_NONE
	text = ""
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(s, empty)
	pressed.connect(func(): Audio.play("click"))


func set_state(new_count: int, is_active: bool, ratio: float = 0.0, secs_left: int = 0, watch_ad: bool = false) -> void:
	var changed := (count != new_count or active != is_active or can_watch_ad != watch_ad
		or not is_equal_approx(charge_ratio, ratio) or seconds_left != secs_left)
	count = new_count
	active = is_active
	can_watch_ad = watch_ad
	charge_ratio = clampf(ratio, 0.0, 1.0)
	seconds_left = maxi(0, secs_left)
	disabled = count <= 0 and not active and not can_watch_ad
	if changed:
		queue_redraw()


func update_charge(ratio: float, secs_left: int) -> void:
	var r := clampf(ratio, 0.0, 1.0)
	var s := maxi(0, secs_left)
	if absf(r - charge_ratio) >= 0.004 or s != seconds_left:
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
	var center := Vector2(w * 0.5, h * 0.45)
	var orb_r := 62.0
	var ring_r := orb_r + 8.0

	# 1) Dark royal-purple circular socket & progress track
	draw_circle(center, ring_r + 8.0, Color(_base_color if not active else Palette.accent, 0.22 if ready else 0.10))
	draw_circle(center, ring_r + 5.0, Color("#120430"))
	draw_arc(center, ring_r, 0.0, TAU, 48, Color("#331B6B"), 8.0, true)

	# 2) Smooth glowing golden radial progress ring (clockwise from 12 o'clock)
	var start_ang := -PI * 0.5
	var sweep := charge_ratio * TAU
	if sweep > 0.02:
		var ring_col := Color("#00E65A") if count >= Rewards.MAX_EACH else Color("#FFD028")
		var segs := maxi(8, int(48.0 * charge_ratio))
		draw_arc(center, ring_r, start_ang, start_ang + sweep, segs, Color(ring_col, 0.35), 14.0, true)
		draw_arc(center, ring_r, start_ang, start_ang + sweep, segs, ring_col, 8.0, true)
		draw_arc(center, ring_r, start_ang, start_ang + sweep, segs, Color("#FFF7C2", 0.75), 2.5, true)

	# 3) Circular jewel orb
	PowerupIcon.draw_jewel_orb(self, center, orb_r, _base_color, ready)
	if active:
		draw_arc(center, orb_r + 1.0, 0.0, TAU, 48, Palette.accent, 5.0, true)

	# 4) 3D jewel icon sprite centred inside the orb
	var icon_tint := Color.WHITE if ready else Color(0.82, 0.78, 0.94, 0.62)
	PowerupIcon.draw_icon(self, kind, center, orb_r * 1.45, icon_tint)

	# 5) Golden count badge tucked neatly at top-right of the orb
	var num_font := UIKit.number_font()
	if num_font == null:
		num_font = get_theme_default_font()
	var badge := center + Vector2(ring_r * 0.76, -ring_r * 0.74)
	var badge_r := 23.0
	var show_ad_badge := count <= 0 and can_watch_ad
	var badge_bg := Color("#00C853") if show_ad_badge else (Color("#FFC814") if count > 0 else Color("#3A246B"))
	var badge_edge := Color("#B9FFD2") if show_ad_badge else (Color("#FFF3A6") if count > 0 else Color("#7B5CC4"))
	var badge_txt := Color("#FFFFFF") if show_ad_badge else (Color("#160536") if count > 0 else Color("#D8CCFA"))
	draw_circle(badge + Vector2(0, 2), badge_r + 2.0, Color(0, 0, 0, 0.45))
	draw_circle(badge, badge_r, badge_bg)
	draw_arc(badge, badge_r, 0.0, TAU, 24, badge_edge, 3.0, true)
	if show_ad_badge:
		# Crisp small play triangle inside the green badge to signal "+1 via Rewarded Ad"
		var tri := PackedVector2Array([
			badge + Vector2(-6.0, -9.0),
			badge + Vector2(9.0, 0.0),
			badge + Vector2(-6.0, 9.0),
		])
		draw_colored_polygon(tri, badge_txt)
	else:
		draw_string(num_font, badge + Vector2(-badge_r, 10), str(count), HORIZONTAL_ALIGNMENT_CENTER, badge_r * 2.0, 28, badge_txt)

	# 6) Clean dark-purple pill countdown timer at bottom of the orb
	var timer_text := "MAX" if count >= Rewards.MAX_EACH else Rewards.format_time(seconds_left)
	var pill_w := 118.0
	var pill_h := 32.0
	var pill_rect := Rect2(Vector2(center.x - pill_w * 0.5, center.y + orb_r - 4.0), Vector2(pill_w, pill_h))
	draw_style_box(_pill_ready if ready else _pill_dim, pill_rect)
	var text_pos := Vector2(pill_rect.position.x, pill_rect.position.y + 24)
	draw_string_outline(num_font, text_pos, timer_text, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 23, 4, Palette.outline)
	draw_string(num_font, text_pos, timer_text, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 23, Color.WHITE)

	# 7) Golden celebration flash when +1 is earned
	if _flash > 0.01:
		draw_circle(center, ring_r + 10.0, Color(Palette.accent, 0.42 * _flash))
		draw_arc(center, ring_r + 6.0, 0.0, TAU, 48, Color(1.0, 0.96, 0.75, _flash), 6.0, true)


func _make_pill(border_col: Color) -> StyleBoxFlat:
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color("#18073DF0")
	pill.set_corner_radius_all(16)
	pill.set_border_width_all(2)
	pill.border_color = border_col
	pill.shadow_color = Color(0, 0, 0, 0.45)
	pill.shadow_size = 5
	pill.shadow_offset = Vector2(0, 2)
	pill.anti_aliasing = true
	return pill
