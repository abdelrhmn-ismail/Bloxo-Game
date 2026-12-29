extends Node
## Comprehensive 16-state visual audit renderer (1080x1920) covering every
## screen, overlay, active animation, streak aura, aim mode, drag ghost,
## tutorial, daily challenge, and Arabic RTL layout.

const OUT_DIR := "/home/abdelrahman-ismail/.gemini/antigravity/brain/9dd64989-a41d-472d-af42-0615e18daa55/scratch/audit"
const SIZE := Vector2i(1080, 1920)

var vp: SubViewport
var root_box: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var backup := _backup_save()

	var holder := SubViewportContainer.new()
	add_child(holder)
	vp = SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	holder.add_child(vp)

	var bg := GradientBackground.new()
	vp.add_child(bg)
	root_box = Node.new()
	vp.add_child(root_box)

	# Seed realistic test stats/progress in memory
	SaveData.best_score = 2480
	SaveData.last_daily_date = Time.get_date_string_from_system()
	SaveData.powerups = {"hammer": 3, "bomb": 2, "shuffle": 4, "undo": 5}
	SaveData.powerup_charge = {"hammer": 640.0, "bomb": 900.0, "shuffle": 450.0, "undo": 300.0}
	SaveData.stats = {
		"games_played": 42,
		"lines_cleared": 318,
		"best_combo": 5,
		"total_score": 28450,
		"daily_wins": 6,
		"best_daily_streak": 4,
	}
	var today := Time.get_date_string_from_system()
	SaveData.daily_completed_dates = [today]
	SaveData.ensure_today_missions()
	var missions := Daily.missions_for_date(today)
	if missions.size() >= 2:
		SaveData.mission_progress[missions[0]["id"]] = missions[0]["goal"]
		SaveData.mission_progress[missions[1]["id"]] = int(missions[1]["goal"] / 2)

	# 1) Splash EN
	_set_lang("en")
	var splash := SplashScreen.new()
	await _mount(splash, 0.7)
	await _snap("01_splash_en.png")

	# 2) Menu EN (with saved_game so Continue + New Game both show)
	SaveData.saved_game = {"dummy": true}
	var menu_en := MenuScreen.new()
	await _mount(menu_en, 0.65)
	await _snap("02_menu_en.png")

	# 3) Menu AR (RTL)
	_set_lang("ar")
	var menu_ar := MenuScreen.new()
	await _mount(menu_ar, 0.65)
	await _snap("03_menu_ar.png")

	# 4) Daily Panel EN
	_set_lang("en")
	var menu_d_en := MenuScreen.new()
	await _mount(menu_d_en, 0.15)
	menu_d_en.open_daily()
	await _wait(0.3)
	await _snap("04_daily_en.png")

	# 5) Daily Panel AR (RTL)
	_set_lang("ar")
	var menu_d_ar := MenuScreen.new()
	await _mount(menu_d_ar, 0.15)
	menu_d_ar.open_daily()
	await _wait(0.3)
	await _snap("05_daily_ar.png")

	# 6) Stats Panel AR (RTL)
	var menu_st_ar := MenuScreen.new()
	await _mount(menu_st_ar, 0.15)
	menu_st_ar.open_stats()
	await _wait(0.3)
	await _snap("06_stats_ar.png")

	# 7) Settings Panel AR (with sound muted to verify red slash)
	SaveData.sound_on = false
	var menu_set_ar := MenuScreen.new()
	await _mount(menu_set_ar, 0.15)
	menu_set_ar.open_settings()
	await _wait(0.3)
	await _snap("07_settings_ar.png")
	SaveData.sound_on = true

	# 8) Active Game with Combo Streak = 3 (verify golden/fiery outer aura WITHOUT yellow board tint!)
	_set_lang("en")
	SaveData.saved_game = {}
	var g_streak := GameScreen.new()
	g_streak.demo_moves = 12
	await _mount(g_streak, 0.45)
	g_streak.state.score = 2250
	g_streak.displayed_score = 2250.0
	g_streak.state.streak = 3
	g_streak._update_best_progress()
	await _wait(0.15)
	await _snap("08_game_streak3.png")

	# 9) Dragging piece with Ghost + Line-Clear Highlight (`lit` cells) + x2 Bonus Gem
	var g_drag := GameScreen.new()
	await _mount(g_drag, 0.4)
	g_drag.state.board.reset()
	for c in range(0, 7):
		g_drag.state.board.set_cell(c, 4, (c % 6))
	g_drag.state.board.set_bonus(3, 4, true)
	g_drag.state.tray[1] = {"shape": Shapes.parse("XX"), "color": 3}
	g_drag.drag_slot = 1
	g_drag.drag_moved = true
	g_drag.drag_scale = 1.0
	var target_tl := g_drag.board_origin + Vector2(7, 4) * g_drag.cell_size
	g_drag.drag_pos = target_tl + Vector2(1.0, 1.0 + GameScreen.LIFT_CELLS) * g_drag.cell_size
	g_drag._update_ghost()
	await _wait(0.1)
	await _snap("09_game_drag_clear.png")

	# 10) Hammer Aim Mode active + 11) Hammer Aim Cancelled (verifying top_layer clears cleanly!)
	var g_aim := GameScreen.new()
	g_aim.demo_moves = 10
	await _mount(g_aim, 0.4)
	g_aim.state.score = 640
	g_aim.displayed_score = 640.0
	g_aim._on_power_pressed("hammer")
	await _wait(0.15)
	await _snap("10_game_aim_hammer.png")
	g_aim._on_power_pressed("hammer") # tap again to cancel!
	await _wait(0.1)
	await _snap("11_game_aim_cancelled.png")

	# 12) Bomb Detonation + ClearEffect shards + PopupText mid-explosion
	var g_bomb := GameScreen.new()
	g_bomb.demo_moves = 12
	await _mount(g_bomb, 0.4)
	var b_fx := PowerupEffect.new()
	b_fx.setup("bomb", g_bomb._power_button_center("bomb"), g_bomb._cell_rect(4, 4).get_center(), g_bomb.cell_size * 1.85)
	b_fx.elapsed = PowerupEffect.BOMB_IMPACT + 0.08
	b_fx.set_process(false)
	g_bomb.effects.add_child(b_fx)
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var cfx := ClearEffect.new()
			cfx.setup(g_bomb._cell_rect(4 + dx, 4 + dy), Palette.piece_colors[(dx + dy + 4) % 8], 0.0, 3)
			cfx.t = 0.28
			cfx.set_process(false)
			g_bomb.effects.add_child(cfx)
	g_bomb._popup("AWESOME!", g_bomb._board_center() - Vector2(0, 100), 100, Palette.accent)
	await _wait(0.22)
	await _snap("12_game_bomb_blast.png")

	# 13) Hammer Smash mid-impact
	var g_ham := GameScreen.new()
	g_ham.demo_moves = 10
	await _mount(g_ham, 0.4)
	var h_fx := PowerupEffect.new()
	h_fx.setup("hammer", g_ham._power_button_center("hammer"), g_ham._cell_rect(4, 4).get_center(), g_ham.cell_size * 1.15)
	h_fx.elapsed = PowerupEffect.HAMMER_IMPACT + 0.04
	h_fx.set_process(false)
	g_ham.effects.add_child(h_fx)
	await _wait(0.1)
	await _snap("13_game_hammer_smash.png")

	# 14) Daily Challenge HUD in Arabic
	_set_lang("ar")
	var g_daily := GameScreen.new()
	g_daily.daily_mode = true
	await _mount(g_daily, 0.4)
	g_daily.state.score = 420
	g_daily.displayed_score = 420.0
	g_daily._update_best_progress()
	await _wait(0.1)
	await _snap("14_game_daily_hud_ar.png")

	# 15) Tutorial Step 2 in Arabic
	var g_tut := GameScreen.new()
	g_tut.tutorial = true
	await _mount(g_tut, 0.15)
	g_tut._tutorial_setup(2)
	await _wait(0.4)
	await _snap("15_tutorial_ar.png")

	# 16) Game Over (New Best!) in Arabic
	var g_over := GameScreen.new()
	g_over.demo_moves = 12
	await _mount(g_over, 0.2)
	g_over.state.score = 2715
	g_over.displayed_score = 2715.0
	g_over._show_game_over_panel(true)
	await _wait(0.3)
	await _snap("16_gameover_ar.png")

	# 17) Pause Panel in Arabic (verify royal-purple gear button & layout)
	var g_pause := GameScreen.new()
	g_pause.demo_moves = 10
	await _mount(g_pause, 0.2)
	g_pause._open_pause()
	await _wait(0.3)
	await _snap("17_pause_ar.png")

	# 18) Daily Gift Panel in English
	_set_lang("en")
	var m_gift := MenuScreen.new()
	await _mount(m_gift, 0.15)
	m_gift._show_daily_gift()
	await _wait(0.3)
	await _snap("18_gift_en.png")

	# 19) Daily Panel in German (longest translations stress test)
	_set_lang("de")
	var m_de := MenuScreen.new()
	await _mount(m_de, 0.15)
	m_de.open_daily()
	await _wait(0.3)
	await _snap("19_daily_de.png")

	_restore_save(backup)
	print("Visual audit: all 19 screenshots rendered!")
	get_tree().quit()


func _set_lang(code: String) -> void:
	SaveData.language = code
	Lang.apply(code)


func _mount(node: Node, wait_sec: float) -> void:
	for c in root_box.get_children():
		c.queue_free()
	await get_tree().process_frame
	root_box.add_child(node)
	await _wait(wait_sec)


func _wait(sec: float) -> void:
	var left := sec
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
	await RenderingServer.frame_post_draw


func _snap(filename: String) -> void:
	var img := vp.get_texture().get_image()
	img.save_png(OUT_DIR + "/" + filename)
	print("  saved ", filename)


func _backup_save() -> Dictionary:
	return {
		"best_score": SaveData.best_score,
		"sound_on": SaveData.sound_on,
		"language": SaveData.language,
		"powerups": SaveData.powerups.duplicate(true),
		"powerup_charge": SaveData.powerup_charge.duplicate(true),
		"saved_game": SaveData.saved_game.duplicate(true),
		"stats": SaveData.stats.duplicate(true),
		"daily_completed_dates": SaveData.daily_completed_dates.duplicate(),
		"mission_progress": SaveData.mission_progress.duplicate(true),
		"mission_claimed": SaveData.mission_claimed.duplicate(),
		"last_daily_date": SaveData.last_daily_date,
	}


func _restore_save(b: Dictionary) -> void:
	SaveData.best_score = b["best_score"]
	SaveData.sound_on = b["sound_on"]
	SaveData.language = b["language"]
	SaveData.powerups = b["powerups"]
	SaveData.powerup_charge = b["powerup_charge"]
	SaveData.saved_game = b["saved_game"]
	SaveData.stats = b["stats"]
	SaveData.daily_completed_dates = b["daily_completed_dates"]
	SaveData.mission_progress = b["mission_progress"]
	SaveData.mission_claimed = b["mission_claimed"]
	SaveData.last_daily_date = b["last_daily_date"]
	SaveData._write_pending = false
	SaveData.set_process(false)
