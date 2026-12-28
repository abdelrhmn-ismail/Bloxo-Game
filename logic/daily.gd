class_name Daily
extends RefCounted
## Pure offline logic for:
##   - Deterministic Daily Challenge (unique puzzle + target score per date)
##   - Daily Streak & monthly calendar helpers
##   - 3 Daily Missions per day with power-up rewards
##   - Player Ranks based on lifetime total score

const RANKS := [
	{"key": "RANK_BRONZE", "min_score": 0, "color": "#CD7F32"},
	{"key": "RANK_SILVER", "min_score": 5000, "color": "#C8D8F0"},
	{"key": "RANK_GOLD", "min_score": 15000, "color": "#FFD700"},
	{"key": "RANK_DIAMOND", "min_score": 40000, "color": "#38E8FF"},
	{"key": "RANK_KING", "min_score": 100000, "color": "#FF6BF0"},
]

const MISSION_POOL := [
	{"id": "lines", "text_key": "MISSION_LINES", "goal": 8, "reward": "hammer"},
	{"id": "combo", "text_key": "MISSION_COMBO", "goal": 2, "reward": "shuffle"},
	{"id": "score", "text_key": "MISSION_SCORE", "goal": 900, "reward": "bomb"},
	{"id": "blocks", "text_key": "MISSION_BLOCKS", "goal": 30, "reward": "undo"},
]


## Deterministic positive integer seed from "YYYY-MM-DD".
static func date_seed(date_str: String) -> int:
	var parts := date_str.split("-")
	if parts.size() == 3:
		return int(parts[0]) * 10000 + int(parts[1]) * 100 + int(parts[2])
	return 20260101


## Returns {"seed": int, "target_score": int, "preset_cells": Array[{"pos", "color"}]}.
## Guarantees no pre-filled row or column is already full.
static func challenge_for_date(date_str: String) -> Dictionary:
	var seed_val := date_seed(date_str)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val * 2654435761 % 2147483647
	var target_score := 700 + rng.randi_range(0, 4) * 100 # 700..1100

	var board := Board.new()
	var preset: Array = []
	var pairs := rng.randi_range(6, 9) # 12..18 symmetric jewel blocks
	var attempts := 0
	while preset.size() < pairs * 2 and attempts < 80:
		attempts += 1
		var col := rng.randi_range(1, 4)
		var row := rng.randi_range(1, Board.SIZE - 2)
		var mirror_col := Board.SIZE - 1 - col
		if board.get_cell(col, row) != Board.EMPTY:
			continue
		var color := rng.randi_range(0, PieceGenerator.COLOR_COUNT - 1)
		board.set_cell(col, row, color)
		if mirror_col != col:
			board.set_cell(mirror_col, row, color)
		# Never pre-fill a complete row or column.
		var full := board.find_full_lines()
		if not full["rows"].is_empty() or not full["cols"].is_empty():
			board.set_cell(col, row, Board.EMPTY)
			if mirror_col != col:
				board.set_cell(mirror_col, row, Board.EMPTY)
			continue
		preset.append({"pos": Vector2i(col, row), "color": color})
		if mirror_col != col:
			preset.append({"pos": Vector2i(mirror_col, row), "color": color})

	return {
		"date": date_str,
		"seed": seed_val,
		"target_score": target_score,
		"preset_cells": preset,
	}


## Picks 3 distinct Daily Missions deterministically for `date_str`.
static func missions_for_date(date_str: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = date_seed(date_str) * 31 + 7
	var pool := MISSION_POOL.duplicate(true)
	var picked := []
	for i in 3:
		var idx := rng.randi_range(0, pool.size() - 1)
		picked.append(pool[idx])
		pool.remove_at(idx)
	return picked


## Current consecutive daily streak ending on `today` (or yesterday if today is not yet done).
static func compute_streak(completed_dates: Array, today: String) -> int:
	if completed_dates.is_empty():
		return 0
	var date_set := {}
	for d in completed_dates:
		date_set[str(d)] = true
	var cursor := today
	if not date_set.has(cursor):
		cursor = prev_date(cursor)
	var streak := 0
	while date_set.has(cursor):
		streak += 1
		cursor = prev_date(cursor)
	return streak


## Returns "YYYY-MM-DD" for the day before `date_str`.
static func prev_date(date_str: String) -> String:
	var unix := Time.get_unix_time_from_datetime_string(date_str + "T12:00:00")
	if unix <= 0:
		return ""
	var prev_dict := Time.get_datetime_dict_from_unix_time(unix - 86400)
	return "%04d-%02d-%02d" % [prev_dict["year"], prev_dict["month"], prev_dict["day"]]


## Number of days in the given month (1..12).
static func days_in_month(year: int, month: int) -> int:
	match month:
		1, 3, 5, 7, 8, 10, 12:
			return 31
		4, 6, 9, 11:
			return 30
		2:
			var leap := (year % 4 == 0 and year % 100 != 0) or (year % 400 == 0)
			return 29 if leap else 28
		_:
			return 30


static func rank_for_score(total_score: int) -> Dictionary:
	var current: Dictionary = RANKS[0]
	for r in RANKS:
		if total_score >= int(r["min_score"]):
			current = r
	return current


static func next_rank_for_score(total_score: int) -> Dictionary:
	for r in RANKS:
		if total_score < int(r["min_score"]):
			return r
	return {}
