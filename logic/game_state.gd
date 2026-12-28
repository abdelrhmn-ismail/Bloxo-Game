class_name GameState
extends RefCounted
## The whole game in one object: board, tray, score, combo.
## The screen only calls try_place() and draws what is here.

const TRAY_SIZE := 3
## The combo stays alive while you clear at least once every N pieces.
const MOVES_TO_KEEP_COMBO := 3
## Score at which the game reaches full difficulty.
const MAX_DIFFICULTY_SCORE := 10000.0
## Board size of saves made before the board became 9x9.
const OLD_BOARD_SIZE := 8

## Max simultaneous x2 Bonus Gems on the board.
const MAX_BONUS_GEMS := 2

var board := Board.new()
var generator: PieceGenerator
var tray: Array = [] # each entry: piece Dictionary or null (already used)
var score := 0
var streak := 0
var moves_since_clear := 0
var game_over := false
var _bonus_rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	generator = PieceGenerator.new(seed_value)
	if seed_value >= 0:
		_bonus_rng.seed = seed_value + 99
	else:
		_bonus_rng.randomize()
	new_game()


## Initializes a deterministic Daily Challenge board with pre-filled jewels.
func setup_daily(challenge: Dictionary) -> void:
	generator = PieceGenerator.new(int(challenge["seed"]))
	_bonus_rng.seed = int(challenge["seed"]) + 99
	board.reset()
	score = 0
	streak = 0
	moves_since_clear = 0
	game_over = false
	for item in challenge["preset_cells"]:
		var p: Vector2i = item["pos"]
		board.set_cell(p.x, p.y, int(item["color"]))
	# Put one x2 Bonus Gem on a preset jewel to make the Daily Challenge extra exciting.
	if not challenge["preset_cells"].is_empty():
		var bp: Vector2i = challenge["preset_cells"][0]["pos"]
		board.set_bonus(bp.x, bp.y, true)
	refill_tray()


func new_game() -> void:
	board.reset()
	score = 0
	streak = 0
	moves_since_clear = 0
	game_over = false
	refill_tray()


func difficulty() -> float:
	return clampf(score / MAX_DIFFICULTY_SCORE, 0.0, 1.0)


func refill_tray() -> void:
	tray = generator.make_tray(board, difficulty(), TRAY_SIZE)


func can_place(slot: int, col: int, row: int) -> bool:
	if slot < 0 or slot >= tray.size() or tray[slot] == null:
		return false
	return board.can_place(tray[slot]["shape"], col, row)


func has_any_move() -> bool:
	for piece in tray:
		if piece != null and board.can_fit_anywhere(piece["shape"]):
			return true
	return false


# --- power-ups --------------------------------------------------------------

## Hammer / bomb: empties the given cells (no points). Returns the removed
## cells as [{"pos", "color"}] (empty cells are skipped).
func remove_cells(cells: Array) -> Array:
	var removed := []
	for pos in cells:
		if board.is_inside(pos.x, pos.y) and board.get_cell(pos.x, pos.y) != Board.EMPTY:
			removed.append({"pos": pos, "color": board.get_cell(pos.x, pos.y)})
			board.set_cell(pos.x, pos.y, Board.EMPTY)
	game_over = not has_any_move()
	return removed


## Shuffle: three brand-new pieces (fair: at least one fits).
func shuffle_tray() -> void:
	refill_tray()
	game_over = not has_any_move()


## Snapshot of the game as plain data (for saving to JSON).
func to_dict() -> Dictionary:
	var tray_data := []
	for piece in tray:
		if piece == null:
			tray_data.append(null)
			continue
		var cells := []
		for p in piece["shape"]:
			cells.append([p.x, p.y])
		tray_data.append({"shape": cells, "color": piece["color"]})
	var bonus_list := []
	for p in board.bonus_cells:
		bonus_list.append([p.x, p.y])
	return {
		"cells": Array(board.cells.duplicate()), # a real copy, not a link to the live board
		"bonus_cells": bonus_list,
		"tray": tray_data,
		"score": score,
		"streak": streak,
		"moves_since_clear": moves_since_clear,
	}


## Restores a snapshot made by to_dict(). Returns false if the data is
## broken (then the state is left as a fresh game).
func from_dict(data: Dictionary) -> bool:
	var cells = data.get("cells")
	var tray_data = data.get("tray")
	if typeof(cells) == TYPE_ARRAY:
		cells = _resize_cells(cells)
	if typeof(cells) != TYPE_ARRAY or cells.size() != Board.SIZE * Board.SIZE:
		return false
	if typeof(tray_data) != TYPE_ARRAY or tray_data.size() != TRAY_SIZE:
		return false

	var new_tray := []
	for item in tray_data:
		if item == null:
			new_tray.append(null)
			continue
		if typeof(item) != TYPE_DICTIONARY or typeof(item.get("shape")) != TYPE_ARRAY:
			return false
		var shape: Array[Vector2i] = []
		for pair in item["shape"]:
			if typeof(pair) != TYPE_ARRAY or pair.size() != 2:
				return false
			var p := Vector2i(int(pair[0]), int(pair[1]))
			if p.x < 0 or p.y < 0 or p.x >= Board.SIZE or p.y >= Board.SIZE:
				return false
			shape.append(p)
		if shape.is_empty():
			return false
		var color := clampi(int(item.get("color", 0)), 0, PieceGenerator.COLOR_COUNT - 1)
		new_tray.append({"shape": shape, "color": color})

	board.bonus_cells.clear()
	for i in cells.size():
		board.cells[i] = clampi(int(cells[i]), Board.EMPTY, PieceGenerator.COLOR_COUNT - 1)
	var saved_bonus = data.get("bonus_cells", [])
	if typeof(saved_bonus) == TYPE_ARRAY:
		for pair in saved_bonus:
			if typeof(pair) == TYPE_ARRAY and pair.size() == 2:
				board.set_bonus(int(pair[0]), int(pair[1]), true)
	tray = new_tray
	score = int(data.get("score", 0))
	streak = int(data.get("streak", 0))
	moves_since_clear = int(data.get("moves_since_clear", 0))
	if tray.all(func(p): return p == null):
		refill_tray()
	game_over = not has_any_move()
	return true


## Tries to put the piece from tray[slot] at (col, row).
## Returns {"ok": false} or a Dictionary describing what happened.
func try_place(slot: int, col: int, row: int) -> Dictionary:
	if game_over or not can_place(slot, col, row):
		return {"ok": false}

	var piece: Dictionary = tray[slot]
	board.place(piece["shape"], col, row, piece["color"])
	tray[slot] = null

	var lines := board.find_full_lines()
	var line_count: int = lines["rows"].size() + lines["cols"].size()
	var cleared := board.clear_lines(lines)
	var bonus_x2 := false
	for item in cleared:
		if item.get("bonus", false):
			bonus_x2 = true

	if line_count > 0:
		streak += 1
		moves_since_clear = 0
	else:
		moves_since_clear += 1
		if moves_since_clear >= MOVES_TO_KEEP_COMBO:
			streak = 0
		# Occasionally bless one newly placed jewel as a radiant x2 Bonus Gem.
		if board.bonus_cells.size() < MAX_BONUS_GEMS and _bonus_rng.randf() < 0.14:
			var p: Vector2i = piece["shape"][_bonus_rng.randi_range(0, piece["shape"].size() - 1)]
			board.set_bonus(col + p.x, row + p.y, true)

	var points := Scoring.place_points(piece["shape"].size())
	var clear_pts := Scoring.clear_points(cleared.size(), line_count, streak)
	if bonus_x2:
		clear_pts *= 2
	points += clear_pts
	var board_cleared := line_count > 0 and board.is_empty()
	if board_cleared:
		points += Scoring.BOARD_CLEAR_BONUS
	score += points

	var refilled := false
	if tray.all(func(p): return p == null):
		refill_tray()
		refilled = true

	game_over = not has_any_move()

	return {
		"ok": true,
		"piece": piece,
		"col": col,
		"row": row,
		"lines": lines,
		"line_count": line_count,
		"cleared": cleared,
		"bonus_x2": bonus_x2,
		"points": points,
		"streak": streak,
		"board_cleared": board_cleared,
		"refilled": refilled,
		"game_over": game_over,
	}


## A game saved on the old 8x8 board keeps its blocks in the top-left
## corner; the new row and column start empty. Anything else is returned
## unchanged (from_dict then accepts or rejects it as usual).
static func _resize_cells(cells: Array) -> Array:
	var old_size := OLD_BOARD_SIZE
	if cells.size() != old_size * old_size or old_size >= Board.SIZE:
		return cells
	var result := []
	result.resize(Board.SIZE * Board.SIZE)
	result.fill(Board.EMPTY)
	for row in old_size:
		for col in old_size:
			result[row * Board.SIZE + col] = cells[row * old_size + col]
	return result
