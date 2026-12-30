extends Node
## Saves the best score, settings and the unfinished game to the phone
## (user://save.json).

const PATH := "user://save.json"

var best_score := 0
var sound_on := true
var music_on := true
var vibration_on := true
var hints_on := true
## Set once the player finished or skipped the first-time tutorial.
var tutorial_done := false
## Theme id from logic/themes.gd ("" = default theme).
var theme := ""
## Language code from logic/strings.gd ("" = follow the phone's language).
var language := ""
## Power-up counts, e.g. {"hammer": 2, "bomb": 0, ...}.
var powerups := Rewards.STARTER.duplicate()
## Accumulated active play-time (seconds) toward the next +1 of each power-up.
var powerup_charge := Rewards.default_charge()
var _charge_save_accum := 0.0
## Local date ("2026-11-12") of the last daily gift claimed.
var last_daily_date := ""
## Unix time of the last hourly gift claimed (0 = never).
var last_hourly_time := 0.0
## Snapshot from GameState.to_dict(), or {} when there is no game to resume.
var saved_game := {}
## Lifetime player statistics.
var stats := {
	"games_played": 0,
	"lines_cleared": 0,
	"best_combo": 0,
	"total_score": 0,
	"daily_wins": 0,
	"best_daily_streak": 0,
}
## Completed Daily Challenge dates ("YYYY-MM-DD").
var daily_completed_dates: Array[String] = []
## Daily Missions tracking (reset each local day).
var mission_date := ""
var mission_progress := {"lines": 0, "combo": 0, "score": 0, "blocks": 0}
var mission_claimed: Array[String] = []
var _write_pending := false
var _write_delay := 0.0


func _ready() -> void:
	set_process(false)
	load_data()


func _process(delta: float) -> void:
	if not _write_pending:
		set_process(false)
		return
	_write_delay -= delta
	if _write_delay <= 0.0:
		write()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_PREDELETE]:
		if _write_pending:
			write()


func _exit_tree() -> void:
	if _write_pending:
		write()


## Schedules a disk write 0.3s later so placing/clearing blocks never hitches
## on Android flash I/O; flushed immediately if the app pauses or exits.
func write_soon(delay: float = 0.3) -> void:
	_write_pending = true
	_write_delay = delay
	set_process(true)


func has_saved_game() -> bool:
	return not saved_game.is_empty()


func load_data() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	best_score = int(data.get("best_score", 0))
	sound_on = bool(data.get("sound_on", true))
	music_on = bool(data.get("music_on", true))
	vibration_on = bool(data.get("vibration_on", true))
	hints_on = bool(data.get("hints_on", true))
	tutorial_done = bool(data.get("tutorial_done", false))
	theme = str(data.get("theme", ""))
	language = str(data.get("language", ""))
	var saved_powerups = data.get("powerups", Rewards.STARTER)
	if typeof(saved_powerups) == TYPE_DICTIONARY:
		for kind in Rewards.KINDS:
			powerups[kind] = clampi(int(saved_powerups.get(kind, 0)), 0, Rewards.MAX_EACH)
	var saved_charge = data.get("powerup_charge", {})
	if typeof(saved_charge) == TYPE_DICTIONARY:
		for kind in Rewards.KINDS:
			var interval := Rewards.charge_duration(kind)
			powerup_charge[kind] = clampf(float(saved_charge.get(kind, 0.0)), 0.0, maxf(0.0, interval - 0.1))
	last_daily_date = str(data.get("last_daily_date", ""))
	last_hourly_time = float(data.get("last_hourly_time", 0.0))
	var game = data.get("saved_game", {})
	saved_game = game if typeof(game) == TYPE_DICTIONARY else {}
	var saved_stats = data.get("stats", {})
	if typeof(saved_stats) == TYPE_DICTIONARY:
		for k in stats.keys():
			stats[k] = maxi(0, int(saved_stats.get(k, 0)))
	daily_completed_dates.clear()
	var saved_dates = data.get("daily_completed_dates", [])
	if typeof(saved_dates) == TYPE_ARRAY:
		for d in saved_dates:
			var ds := str(d)
			if ds != "" and not daily_completed_dates.has(ds):
				daily_completed_dates.append(ds)
	mission_date = str(data.get("mission_date", ""))
	var saved_mp = data.get("mission_progress", {})
	if typeof(saved_mp) == TYPE_DICTIONARY:
		for k in mission_progress.keys():
			mission_progress[k] = maxi(0, int(saved_mp.get(k, 0)))
	mission_claimed.clear()
	var saved_mc = data.get("mission_claimed", [])
	if typeof(saved_mc) == TYPE_ARRAY:
		for id in saved_mc:
			mission_claimed.append(str(id))
	ensure_today_missions()


## Writes to a temporary file first and then swaps it in, so if the phone
## kills the app halfway through a save the old save.json stays intact.
func write() -> void:
	_write_pending = false
	set_process(false)
	var tmp_path := PATH + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save data: %s" % FileAccess.get_open_error())
		return
	file.store_string(_to_json())
	file.close()
	var err := DirAccess.rename_absolute(tmp_path, PATH)
	if err != OK:
		# Rename not possible here: fall back to writing the file directly.
		var direct := FileAccess.open(PATH, FileAccess.WRITE)
		if direct == null:
			push_warning("Could not save data: %s" % FileAccess.get_open_error())
			return
		direct.store_string(_to_json())


func _to_json() -> String:
	return JSON.stringify({
		"best_score": best_score,
		"sound_on": sound_on,
		"music_on": music_on,
		"vibration_on": vibration_on,
		"hints_on": hints_on,
		"tutorial_done": tutorial_done,
		"theme": theme,
		"language": language,
		"powerups": powerups,
		"powerup_charge": powerup_charge,
		"last_daily_date": last_daily_date,
		"last_hourly_time": last_hourly_time,
		"saved_game": saved_game,
		"stats": stats,
		"daily_completed_dates": daily_completed_dates,
		"mission_date": mission_date,
		"mission_progress": mission_progress,
		"mission_claimed": mission_claimed,
	})


# --- power-ups & gifts ------------------------------------------------------

func powerup_count(kind: String) -> int:
	return int(powerups.get(kind, 0))


## Spends one power-up. Returns false if there was none.
func use_powerup(kind: String) -> bool:
	if powerup_count(kind) <= 0:
		return false
	powerups[kind] = powerup_count(kind) - 1
	write()
	return true


## Adds `amount` of `kind` (capped at Rewards.MAX_EACH) and saves.
func add_powerup(kind: String, amount: int = 1) -> int:
	var count := Rewards.add(powerups, kind, amount)
	write()
	return count


## Advances active play-time charging for all power-ups. Saves immediately
## when a power-up is earned, or periodically every ~15s of play.
func advance_powerup_charges(delta: float) -> Array[String]:
	var earned := Rewards.advance_charges(powerups, powerup_charge, delta)
	_charge_save_accum += delta
	if not earned.is_empty() or _charge_save_accum >= 15.0:
		_charge_save_accum = 0.0
		write()
	return earned


func powerup_charge_ratio(kind: String) -> float:
	return Rewards.charge_ratio(powerups, powerup_charge, kind)


func powerup_charge_seconds_left(kind: String) -> int:
	return Rewards.charge_seconds_left(powerups, powerup_charge, kind)


func daily_gift_ready() -> bool:
	return Rewards.daily_available(last_daily_date, Time.get_date_string_from_system())


## Gives today's gift once. Returns what was given ({} if already claimed).
func claim_daily_gift() -> Dictionary:
	if not daily_gift_ready():
		return {}
	for kind in Rewards.DAILY_GIFT:
		Rewards.add(powerups, kind, Rewards.DAILY_GIFT[kind])
	last_daily_date = Time.get_date_string_from_system()
	write()
	return Rewards.DAILY_GIFT


func hourly_gift_seconds_left() -> int:
	return Rewards.hourly_seconds_left(last_hourly_time, Time.get_unix_time_from_system())


## Gives one random power-up if the hourly gift is ready. Returns its
## kind, or "" if it is not ready yet.
func claim_hourly_gift() -> String:
	if hourly_gift_seconds_left() > 0:
		return ""
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var kind := Rewards.random_kind(rng)
	Rewards.add(powerups, kind, 1)
	last_hourly_time = Time.get_unix_time_from_system()
	write()
	return kind


# --- daily challenge, missions & stats --------------------------------------

func ensure_today_missions() -> void:
	var today := Time.get_date_string_from_system()
	if mission_date != today:
		mission_date = today
		mission_progress = {"lines": 0, "combo": 0, "score": 0, "blocks": 0}
		mission_claimed.clear()


func record_game_started() -> void:
	stats["games_played"] = int(stats["games_played"]) + 1
	write()


func record_move_stats(lines: int, combo: int, points: int, blocks: int) -> void:
	ensure_today_missions()
	stats["lines_cleared"] = int(stats["lines_cleared"]) + maxi(0, lines)
	stats["total_score"] = int(stats["total_score"]) + maxi(0, points)
	if combo > int(stats["best_combo"]):
		stats["best_combo"] = combo
	mission_progress["lines"] = int(mission_progress["lines"]) + maxi(0, lines)
	mission_progress["score"] = int(mission_progress["score"]) + maxi(0, points)
	mission_progress["blocks"] = int(mission_progress["blocks"]) + maxi(0, blocks)
	if combo > int(mission_progress["combo"]):
		mission_progress["combo"] = combo


func is_daily_completed(date_str: String = "") -> bool:
	var d := date_str if date_str != "" else Time.get_date_string_from_system()
	return daily_completed_dates.has(d)


func current_daily_streak() -> int:
	return Daily.compute_streak(daily_completed_dates, Time.get_date_string_from_system())


## Marks today's Daily Challenge completed once and grants +1 bonus power-up.
func complete_daily_challenge(date_str: String = "") -> String:
	var d := date_str if date_str != "" else Time.get_date_string_from_system()
	if daily_completed_dates.has(d):
		return ""
	daily_completed_dates.append(d)
	daily_completed_dates.sort()
	if daily_completed_dates.size() > 90:
		daily_completed_dates = daily_completed_dates.slice(daily_completed_dates.size() - 90)
	stats["daily_wins"] = int(stats["daily_wins"]) + 1
	var s := Daily.compute_streak(daily_completed_dates, d)
	if s > int(stats["best_daily_streak"]):
		stats["best_daily_streak"] = s
	var rng := RandomNumberGenerator.new()
	rng.seed = Daily.date_seed(d)
	var reward := Rewards.random_kind(rng)
	Rewards.add(powerups, reward, 1)
	write()
	return reward


func claim_mission(mission_id: String, goal: int, reward_kind: String) -> bool:
	ensure_today_missions()
	if mission_claimed.has(mission_id):
		return false
	if int(mission_progress.get(mission_id, 0)) < goal:
		return false
	mission_claimed.append(mission_id)
	Rewards.add(powerups, reward_kind, 1)
	write()
	return true


func has_claimable_mission() -> bool:
	ensure_today_missions()
	for m in Daily.missions_for_date(mission_date):
		var id: String = m["id"]
		if not mission_claimed.has(id) and int(mission_progress.get(id, 0)) >= int(m["goal"]):
			return true
	return false
