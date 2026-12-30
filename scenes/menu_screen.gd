class_name MenuScreen
extends Control
## Start screen: logo, best score, Continue / Play, power-ups and gifts.
## Settings open from the gear icon. Main rebuilds the menu when the theme
## or language changes (and re-opens Settings if it was open).

## resume = true when the player picked "Continue".
signal play_pressed(resume: bool)
signal daily_play_pressed
signal how_to_play_pressed

var inventory_icons := {} # kind -> PowerupIcon
var gift_button: Button
var ad_gift_button: Button
var settings_panel: SettingsPanel
var settings_open := false
var daily_panel: DailyPanel
var stats_panel: StatsPanel
var exit_panel: OverlayPanel # "Leave the game?" (Android Back on the menu)
var _gear_btn: IconButton
var _trophy_btn: IconButton
var _last_gift_left := -2


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)

	var logo := NeonLogo.new(600.0)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(logo)
	logo.play_intro(0.55)
	box.add_child(UIKit.label(Lang.t("BLOCK_PUZZLE"), 38, Palette.text_dim))
	var rank := Daily.rank_for_score(int(SaveData.stats.get("total_score", 0)))
	box.add_child(UIKit.number_label("%s  %d   •   %s" % [
		Lang.t("BEST"), SaveData.best_score, Lang.t(rank["key"])], 44, Color(rank["color"])))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	box.add_child(spacer)

	if SaveData.has_saved_game():
		box.add_child(_big_button(Lang.t("CONTINUE"), Palette.button_primary, true))
		box.add_child(_big_button(Lang.t("NEW_GAME"), Palette.button, false))
	else:
		box.add_child(_big_button(Lang.t("PLAY"), Palette.button_primary, false))

	# Daily Challenge & Missions button
	var daily_title := Lang.t("DAILY_CHALLENGE")
	if SaveData.has_claimable_mission():
		daily_title += "  ★"
	var daily_btn := _wide_button(daily_title, Color("#8E2BFF"))
	daily_btn.pressed.connect(open_daily)
	box.add_child(daily_btn)

	# Power-ups you own + the hourly free gift.
	var inventory := HBoxContainer.new()
	inventory.alignment = BoxContainer.ALIGNMENT_CENTER
	inventory.add_theme_constant_override("separation", 30)
	box.add_child(inventory)
	for kind in Rewards.KINDS:
		var icon := PowerupIcon.new(kind, "", 90.0)
		inventory.add_child(icon)
		inventory_icons[kind] = icon
	gift_button = _wide_button(Lang.t("FREE_GIFT"), Color("#F09800"))
	gift_button.pressed.connect(_claim_hourly_gift)
	box.add_child(gift_button)
	ad_gift_button = _wide_button(Lang.t("WATCH_AD_GIFT"), Color("#00B84C"))
	ad_gift_button.pressed.connect(_watch_ad_for_gift)
	ad_gift_button.visible = false
	box.add_child(ad_gift_button)
	_refresh_gifts()
	Ads.rewarded_ready_changed.connect(_on_rewarded_ready_changed)
	Ads.set_banner_visible(false)

	# Everything else (sound, theme, language, hints, how to play) lives
	# in Settings, behind the gear in the top corner.
	_gear_btn = IconButton.new("gear", 130.0, Color("#6C35DE"))
	_gear_btn.pressed.connect(open_settings)
	add_child(_gear_btn)
	_trophy_btn = IconButton.new("trophy", 130.0, Color("#D98A00"))
	_trophy_btn.pressed.connect(open_stats)
	add_child(_trophy_btn)
	_layout_corners()
	get_viewport().size_changed.connect(_layout_corners)

	Audio.play_music()
	if SaveData.daily_gift_ready():
		_show_daily_gift.call_deferred()


func _exit_tree() -> void:
	if Ads.rewarded_ready_changed.is_connected(_on_rewarded_ready_changed):
		Ads.rewarded_ready_changed.disconnect(_on_rewarded_ready_changed)


func _on_rewarded_ready_changed() -> void:
	_last_gift_left = -2
	_refresh_gift_button()


func _process(_delta: float) -> void:
	_refresh_gift_button()


# --- settings -------------------------------------------------------------

func open_settings() -> void:
	if settings_open:
		return
	settings_open = true
	settings_panel = SettingsPanel.new()
	settings_panel.setup(true)
	settings_panel.back_pressed.connect(close_settings)
	settings_panel.how_to_play_pressed.connect(func(): how_to_play_pressed.emit())
	add_child(settings_panel)


# --- exit confirmation ------------------------------------------------------

func is_exit_open() -> bool:
	return exit_panel != null


func open_exit_confirm() -> void:
	if exit_panel:
		return
	exit_panel = OverlayPanel.new()
	exit_panel.add_text(Lang.t("EXIT_TITLE"), 72, Palette.text)
	exit_panel.add_button(Lang.t("STAY"), close_exit_confirm, Palette.button_primary)
	exit_panel.add_button(Lang.t("EXIT"), func(): get_tree().quit(), Palette.button)
	add_child(exit_panel)


func close_exit_confirm() -> void:
	if exit_panel:
		exit_panel.queue_free()
		exit_panel = null


func close_settings() -> void:
	settings_open = false
	if settings_panel:
		settings_panel.queue_free()
		settings_panel = null


func open_daily() -> void:
	if daily_panel != null:
		return
	daily_panel = DailyPanel.new()
	daily_panel.setup()
	daily_panel.back_pressed.connect(close_daily)
	daily_panel.play_daily_pressed.connect(func():
		close_daily()
		daily_play_pressed.emit())
	daily_panel.mission_claimed.connect(func():
		close_daily()
		_refresh_gifts()
		open_daily())
	add_child(daily_panel)


func close_daily() -> void:
	if daily_panel:
		daily_panel.queue_free()
		daily_panel = null


func open_stats() -> void:
	if stats_panel != null:
		return
	stats_panel = StatsPanel.new()
	stats_panel.setup()
	stats_panel.back_pressed.connect(close_stats)
	add_child(stats_panel)


func close_stats() -> void:
	if stats_panel:
		stats_panel.queue_free()
		stats_panel = null


# --- gifts --------------------------------------------------------------------

func _refresh_gifts() -> void:
	for kind in inventory_icons:
		var icon: PowerupIcon = inventory_icons[kind]
		icon.label_text = "x%d" % SaveData.powerup_count(kind)
		icon.queue_redraw()
	_refresh_gift_button()


func _layout_corners() -> void:
	if _gear_btn == null or _trophy_btn == null:
		return
	var insets := UIKit.safe_insets(get_viewport())
	var view := get_viewport_rect().size
	_gear_btn.position = Vector2(50 if Lang.is_rtl() else view.x - 180, 60 + insets.x)
	_trophy_btn.position = Vector2(view.x - 180 if Lang.is_rtl() else 50, 60 + insets.x)


func _refresh_gift_button() -> void:
	if gift_button == null:
		return
	var left := SaveData.hourly_gift_seconds_left()
	if left == _last_gift_left:
		return
	_last_gift_left = left
	gift_button.disabled = left > 0
	gift_button.modulate.a = 0.6 if left > 0 else 1.0
	var text := Lang.t("FREE_GIFT") if left == 0 else Lang.t("NEXT_GIFT") % Rewards.format_time(left)
	gift_button.text = text.to_upper()
	if ad_gift_button != null:
		ad_gift_button.visible = left > 0 and Ads.is_rewarded_ready()


func _watch_ad_for_gift() -> void:
	if not UIKit.accept_action():
		return
	Ads.show_rewarded(func():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var kind := Rewards.random_kind(rng)
		SaveData.add_powerup(kind, 1)
		Audio.play("new_best")
		_show_gift_panel(Lang.t("YOU_GOT"), {kind: 1}))


func _claim_hourly_gift() -> void:
	if not UIKit.accept_action():
		return
	var kind := SaveData.claim_hourly_gift()
	if kind == "":
		return
	Audio.play("new_best")
	_show_gift_panel(Lang.t("YOU_GOT"), {kind: 1})


func _show_daily_gift() -> void:
	var panel := _gift_panel(Lang.t("DAILY_GIFT"), Rewards.DAILY_GIFT, Lang.t("CLAIM"))
	panel.closed.connect(func():
		SaveData.claim_daily_gift()
		Audio.play("new_best")
		_refresh_gifts())


func _show_gift_panel(title: String, gift: Dictionary) -> void:
	_gift_panel(title, gift, "OK")
	_refresh_gifts()


## A pop-up listing power-ups with "+N" under each icon.
func _gift_panel(title: String, gift: Dictionary, button_text: String) -> GiftPanel:
	var panel := GiftPanel.new()
	panel.add_text(title, 80, Palette.accent)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	panel.box.add_child(row)
	for kind in gift:
		row.add_child(PowerupIcon.new(kind, "+%d" % gift[kind], 140.0))
	panel.add_button(button_text, panel.close, Palette.button_primary)
	add_child(panel)
	return panel


func _big_button(text: String, color: Color, resume: bool) -> Button:
	var b := UIKit.button(text, Vector2(620, 170), 68, color)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): play_pressed.emit(resume))
	return b


func _wide_button(text: String, color: Color) -> Button:
	var b := UIKit.button(text.to_upper(), Vector2(700, 110), 40, color)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return b
