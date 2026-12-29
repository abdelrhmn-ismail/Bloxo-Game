class_name StatsPanel
extends OverlayPanel
## Player rank badge + lifetime statistics modal.

signal back_pressed


func setup() -> void:
	box.add_theme_constant_override("separation", 18)
	panel.custom_minimum_size = Vector2(820, 0)

	add_text(Lang.t("STATS"), 72, Palette.text)

	var total_score := int(SaveData.stats.get("total_score", 0))
	var rank := Daily.rank_for_score(total_score)
	var next_rank := Daily.next_rank_for_score(total_score)
	var rank_color := Color(rank["color"])

	# Rank highlight card
	var rank_card := PanelContainer.new()
	rank_card.custom_minimum_size = Vector2(680, 130)
	rank_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st := UIKit.neon_panel_style(Color("#240E59"), rank_color, 26, 18, 3, 14)
	rank_card.add_theme_stylebox_override("panel", st)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rank_card.add_child(rv)
	rv.add_child(UIKit.label("%s: %s" % [Lang.t("RANK"), Lang.t(rank["key"])], 42, rank_color))
	if not next_rank.is_empty():
		var prev_min := int(rank["min_score"])
		var next_min := int(next_rank["min_score"])
		var ratio := clampf(float(total_score - prev_min) / float(maxi(1, next_min - prev_min)), 0.0, 1.0)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(560, 18)
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = ratio * 100.0
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", UIKit.panel_style(Color("#120430"), 9, 0))
		bar.add_theme_stylebox_override("fill", UIKit.panel_style(rank_color, 9, 0))
		rv.add_child(bar)
	box.add_child(rank_card)

	# Stats rows
	var rows := [
		[Lang.t("BEST"), str(SaveData.best_score)],
		[Lang.t("STAT_TOTAL_SCORE"), str(total_score)],
		[Lang.t("STAT_GAMES"), str(int(SaveData.stats.get("games_played", 0)))],
		[Lang.t("STAT_LINES"), str(int(SaveData.stats.get("lines_cleared", 0)))],
		[Lang.t("STAT_BEST_COMBO"), "x%d" % int(SaveData.stats.get("best_combo", 0))],
		[Lang.t("STAT_DAILY_WINS"), str(int(SaveData.stats.get("daily_wins", 0)))],
		[Lang.t("DAILY_STREAK") % SaveData.current_daily_streak(), "★"],
	]
	for item in rows:
		box.add_child(_stat_row(item[0], item[1]))

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	box.add_child(gap)
	var back := UIKit.button(Lang.t("BACK"), Vector2(560, 108), 44, Palette.button_primary)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): back_pressed.emit())
	box.add_child(back)


func _stat_row(label_text: String, value_text: String) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680, 68)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", UIKit.panel_style(Color("#200C4F"), 16, 12))
	var h := HBoxContainer.new()
	card.add_child(h)
	var l := UIKit.label(label_text, 30, Palette.text_dim)
	l.layout_direction = Control.LAYOUT_DIRECTION_LTR
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if Lang.is_rtl() else HORIZONTAL_ALIGNMENT_LEFT
	h.add_child(l)
	var v := UIKit.number_label(value_text, 34, Palette.accent)
	h.add_child(v)
	return card
