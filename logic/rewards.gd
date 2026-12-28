class_name Rewards
extends RefCounted
## Power-ups and free gifts (no ads):
##   - Play-time charging: each power-up charges independently while playing
##     (longer intervals for stronger power-ups) and grants +1 on completion.
##   - Daily gift and hourly free gift on the menu.
## Pure functions so they can be tested; SaveData stores the state.

const KINDS := ["hammer", "bomb", "shuffle", "undo"]
const MAX_EACH := 9
## Every new player starts with one of each.
const STARTER := {"hammer": 1, "bomb": 1, "shuffle": 1, "undo": 1}
## Gift for the first visit of each (local) day.
const DAILY_GIFT := {"hammer": 1, "bomb": 1, "shuffle": 1, "undo": 1}
## Seconds between free hourly gifts (one random power-up each).
const HOURLY_SECONDS := 3600
## Active in-game play-time (seconds) required to earn +1 of each power-up,
## scaled by tactical power:
##   undo (10m) < shuffle (15m) < hammer (20m) < bomb (30m).
const CHARGE_SECONDS := {
	"undo": 600,
	"shuffle": 900,
	"hammer": 1200,
	"bomb": 1800,
}


static func default_charge() -> Dictionary:
	var d := {}
	for kind in KINDS:
		d[kind] = 0.0
	return d


static func charge_duration(kind: String) -> float:
	return float(CHARGE_SECONDS.get(kind, 900))


## Advances active play-time charge for every power-up by `delta` seconds.
## Grants +1 (up to MAX_EACH) whenever a power-up completes its interval.
## Returns an array of power-up kinds earned during this tick.
static func advance_charges(inventory: Dictionary, charge: Dictionary, delta: float) -> Array[String]:
	var earned: Array[String] = []
	if delta <= 0.0:
		return earned
	for kind in KINDS:
		var count := int(inventory.get(kind, 0))
		if count >= MAX_EACH:
			charge[kind] = 0.0
			continue
		var interval := charge_duration(kind)
		var elapsed := maxf(0.0, float(charge.get(kind, 0.0))) + delta
		while elapsed >= interval and count < MAX_EACH:
			elapsed -= interval
			count += 1
			inventory[kind] = count
			earned.append(kind)
		charge[kind] = 0.0 if count >= MAX_EACH else elapsed
	return earned


## Normalized charge progress in 0.0..1.0 (1.0 when already at MAX_EACH).
static func charge_ratio(inventory: Dictionary, charge: Dictionary, kind: String) -> float:
	if int(inventory.get(kind, 0)) >= MAX_EACH:
		return 1.0
	var interval := charge_duration(kind)
	if interval <= 0.0:
		return 1.0
	return clampf(float(charge.get(kind, 0.0)) / interval, 0.0, 1.0)


## Whole seconds remaining until the next +1 of `kind` (0 when at MAX_EACH).
static func charge_seconds_left(inventory: Dictionary, charge: Dictionary, kind: String) -> int:
	if int(inventory.get(kind, 0)) >= MAX_EACH:
		return 0
	var interval := charge_duration(kind)
	var remaining := interval - float(charge.get(kind, 0.0))
	return maxi(1, ceili(remaining))


static func daily_available(last_claim_date: String, today: String) -> bool:
	return last_claim_date != today


## Seconds until the hourly gift is ready (0 = ready now).
## If the clock went backwards, the gift is simply available.
static func hourly_seconds_left(last_claim_time: float, now: float) -> int:
	if last_claim_time <= 0.0 or now < last_claim_time:
		return 0
	return maxi(0, ceili(HOURLY_SECONDS - (now - last_claim_time)))


## Adds to an inventory dictionary, capped at MAX_EACH. Returns the new count.
static func add(inventory: Dictionary, kind: String, amount: int) -> int:
	var value := clampi(int(inventory.get(kind, 0)) + amount, 0, MAX_EACH)
	inventory[kind] = value
	return value


static func random_kind(rng: RandomNumberGenerator) -> String:
	return KINDS[rng.randi_range(0, KINDS.size() - 1)]


## "42:07" style countdown.
static func format_time(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]


## The 3x3 block of cells centred on `center` (clipped to the board).
static func bomb_area(center: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c := center + Vector2i(dx, dy)
			if c.x >= 0 and c.y >= 0 and c.x < Board.SIZE and c.y < Board.SIZE:
				cells.append(c)
	return cells
