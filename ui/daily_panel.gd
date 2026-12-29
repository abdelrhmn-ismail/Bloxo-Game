class_name DailyPanel
extends OverlayPanel
## Daily Challenge + monthly completion calendar + 3 claimable Daily Missions.

signal play_daily_pressed
signal back_pressed
signal mission_claimed


func setup() -> void:
	SaveData.ensure_today_missions()
	var today := Time.get_date_string_from_system()
	var challenge := Daily.challenge_for_date(today)
	var done_today := SaveData.is_daily_completed(today)
	var streak := SaveData.current_daily_streak()

	box.add_theme_constant_override("separation", 16)
	panel.custom_minimum_size = Vector2(860, 0)

	add_text(Lang.t("DAILY_CHALLENGE"), 64, Palette.accent)
	add_text(Lang.t("DAILY_STREAK") % streak, 34, Palette.text_dim)

	# Compact monthly calendar showing completed daily challenges
	box.add_child(_build_calendar(today))

	# Play Daily Challenge button
	var play_label := Lang.t("DAILY_DONE") if done_today else ("%s  (%s)" % [Lang.t("PLAY"), Lang.t("DAILY_GOAL") % challenge["target_score"]])
	var play_btn := UIKit.button(play_label, Vector2(720, 108), 38,
		Color("#6C35DE") if done_today else Palette.button_primary)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.pressed.connect(func(): play_daily_pressed.emit())
	box.add_child(play_btn)

	# Daily Missions section
	var sep := Control.new()
	sep.custom_minimum_size = Vector2(0, 6)
	box.add_child(sep)
	add_text(Lang.t("DAILY_MISSIONS"), 40, Palette.text)

	for m in Daily.missions_for_date(today):
		box.add_child(_build_mission_row(m))

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	box.add_child(gap)
	var back := UIKit.button(Lang.t("BACK"), Vector2(560, 100), 42, Palette.button)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): back_pressed.emit())
	box.add_child(back)


func _build_calendar(today: String) -> Control:
	var parts := today.split("-")
	var year := int(parts[0]) if parts.size() == 3 else 2026
	var month := int(parts[1]) if parts.size() == 3 else 1
	var day_now := int(parts[2]) if parts.size() == 3 else 1
	var total_days := Daily.days_in_month(year, month)

	var done_set := {}
	for d in SaveData.daily_completed_dates:
		done_set[d] = true

	var wrap := CenterContainer.new()
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	wrap.add_child(grid)

	for day in range(1, total_days + 1):
		var ds := "%04d-%02d-%02d" % [year, month, day]
		var is_done := done_set.has(ds)
		var is_today := day == day_now
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(78, 52)
		var bg := Color("#FFB800") if is_done else Color("#240E59")
		var edge := Color("#FFF3A6") if is_today else (Color("#FFD700") if is_done else Color("#4A2694"))
		var st := UIKit.panel_style(bg, 12, 0)
		st.set_border_width_all(3 if is_today else 1)
		st.border_color = edge
		cell.add_theme_stylebox_override("panel", st)
		var lbl := UIKit.number_label(str(day), 24, Palette.outline if is_done else Palette.text)
		lbl.add_theme_constant_override("outline_size", 0 if is_done else 3)
		cell.add_child(lbl)
		grid.add_child(cell)
	return wrap


func _build_mission_row(m: Dictionary) -> Control:
	var id: String = m["id"]
	var goal: int = m["goal"]
	var reward: String = m["reward"]
	var prog := mini(goal, int(SaveData.mission_progress.get(id, 0)))
	var claimed := SaveData.mission_claimed.has(id)
	var ready := not claimed and prog >= goal

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 96)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st := UIKit.panel_style(Color("#230D54"), 20, 14)
	st.set_border_width_all(2)
	st.border_color = Palette.accent if ready else Color("#4A2694")
	card.add_theme_stylebox_override("panel", st)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)

	var icon := PowerupIcon.new(reward, "", 62.0)
	icon.custom_minimum_size = Vector2(62, 62)
	h.add_child(icon)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 4)
	h.add_child(text_col)

	var title := UIKit.label(Lang.t(m["text_key"]) % goal, 28, Palette.text)
	title.layout_direction = Control.LAYOUT_DIRECTION_LTR
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if Lang.is_rtl() else HORIZONTAL_ALIGNMENT_LEFT
	text_col.add_child(title)

	var prog_lbl := UIKit.number_label("%d / %d" % [prog, goal], 24, Palette.accent if ready else Palette.text_dim)
	prog_lbl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	prog_lbl.text_direction = Control.TEXT_DIRECTION_LTR
	prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if Lang.is_rtl() else HORIZONTAL_ALIGNMENT_LEFT
	text_col.add_child(prog_lbl)

	var btn_text := Lang.t("CLAIMED") if claimed else (Lang.t("CLAIM") if ready else "+1")
	var btn_col := Color("#3B2570") if claimed else (Palette.button_primary if ready else Color("#351F66"))
	var btn := UIKit.button(btn_text, Vector2(150, 68), 28, btn_col)
	if btn_text == "+1":
		btn.text_direction = Control.TEXT_DIRECTION_LTR
	btn.disabled = not ready
	btn.modulate.a = 1.0 if ready else 0.55
	btn.pressed.connect(func():
		if SaveData.claim_mission(id, goal, reward):
			Audio.play("new_best")
			mission_claimed.emit())
	h.add_child(btn)
	return card
