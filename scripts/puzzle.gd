class_name ScoutPuzzle
extends RefCounted
## Deterministic, turn-based rules. No rendering, timers, or filesystem access.

const DIRECTIONS = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const BELTS = {">": Vector2i.RIGHT, "<": Vector2i.LEFT, "^": Vector2i.UP, "v": Vector2i.DOWN}
const SWITCHES = {"a": "A", "s": "B"}
const GATES = {"X": ["A", true], "x": ["A", false], "Y": ["B", true], "y": ["B", false]}
var state: Dictionary
var history: Array[Dictionary] = []
var width: int
var height: int

func load_level(level: Dictionary) -> void:
	var rows: Array = level["map"]
	height = rows.size()
	width = rows[0].length()
	state = {
		"tiles": [], "player": Vector2i.ZERO, "crates": [], "enemies": [],
		"keys": {"r": 0, "b": 0, "g": 0}, "boots": [],
		"switches": {"A": false, "B": false},
		"remaining": 0, "moves": 0, "status": "playing",
		"forced": Vector2i.ZERO, "message": "", "facing": Vector2i.DOWN
	}
	for y in height:
		assert(rows[y].length() == width, "Nonrectangular map")
		for x in width:
			var tile: String = rows[y][x]
			var pos = Vector2i(x, y)
			match tile:
				"@":
					state.player = pos
					tile = "."
				"C":
					state.crates.append(pos)
					tile = "."
				"M":
					state.enemies.append({"pos": pos, "dir": Vector2i.RIGHT})
					tile = "."
				"*":
					state.remaining += 1
			state.tiles.append(tile)
	history.clear()

func tile_at(pos: Vector2i) -> String:
	if pos.x < 0 or pos.y < 0 or pos.x >= width or pos.y >= height:
		return "#"
	return state.tiles[pos.y * width + pos.x]

func set_tile(pos: Vector2i, tile: String) -> void:
	state.tiles[pos.y * width + pos.x] = tile

func gate_open(tile: String) -> bool:
	return GATES.has(tile) and state.switches[GATES[tile][0]] == GATES[tile][1]

func step(direction: Vector2i, automatic: bool = false, remember: bool = true) -> bool:
	if state.status != "playing" or not DIRECTIONS.has(direction):
		return false
	if automatic:
		if state.forced == Vector2i.ZERO or direction != state.forced:
			return false
	elif state.forced != Vector2i.ZERO:
		return false
	var before: Dictionary = state.duplicate(true)
	var target: Vector2i = state.player + direction
	var tile = tile_at(target)
	state.message = ""
	if GATES.has(tile) and not gate_open(tile):
		var gate: Array = GATES[tile]
		state.message = "Gate %s%s needs bank %s %s." % [gate[0], "+" if gate[1] else "-", gate[0], "ON" if gate[1] else "OFF"]
		return _blocked(automatic)
	if tile == "#" or (tile in ["R", "B", "G"] and state.keys[tile.to_lower()] == 0):
		return _blocked(automatic)
	if tile == "E" and state.remaining > 0:
		state.message = "Find every circuit before entering the portal."
		return _blocked(automatic)
	if target in state.crates:
		var beyond = target + direction
		var beyond_tile = tile_at(beyond)
		if beyond in state.crates or _enemy_at(beyond) or beyond_tile not in [".", "~"]:
			return _blocked(automatic)
		state.crates.erase(target)
		if beyond_tile == "~":
			set_tile(beyond, ".")
			state.message = "A bridge! Crates fill one water tile."
		else:
			state.crates.append(beyond)
	if not automatic and remember:
		history.append(before)
		if history.size() > 200:
			history.pop_front()
	state.player = target
	state.facing = direction
	state.moves += 1
	state.forced = Vector2i.ZERO
	match tile:
		"a", "s":
			var bank: String = SWITCHES[tile]
			state.switches[bank] = not state.switches[bank]
			state.message = "Bank %s %s. %s+ gates %s; %s- gates %s." % [bank, "ON" if state.switches[bank] else "OFF", bank, "open" if state.switches[bank] else "closed", bank, "closed" if state.switches[bank] else "open"]
		"*":
			set_tile(target, ".")
			state.remaining -= 1
			state.message = "All circuits found. Head for the portal!" if state.remaining == 0 else "Circuit collected."
		"r", "b", "g":
			state.keys[tile] += 1
			set_tile(target, ".")
		"R", "B", "G":
			state.keys[tile.to_lower()] -= 1
			set_tile(target, ".")
		"w", "f":
			if tile not in state.boots:
				state.boots.append(tile)
			set_tile(target, ".")
			state.message = "Water boots equipped." if tile == "w" else "Heat boots equipped."
		"~":
			if "w" not in state.boots:
				_die("Deep water! Find water boots or push in a crate.")
		"!":
			if "f" not in state.boots:
				_die("Too hot! Heat boots let you cross the embers.")
		"E":
			state.status = "won"
			state.message = "Sector restored."
	if _enemy_at(target):
		_die("A sentry caught you. Watch its patrol, then try again.")
	if state.status == "playing":
		_move_enemies()
		if tile == "i":
			state.forced = direction
		elif BELTS.has(tile):
			state.forced = BELTS[tile]
	return true

func _blocked(automatic: bool) -> bool:
	if automatic:
		state.forced = Vector2i.ZERO
	return false

func _enemy_at(pos: Vector2i) -> bool:
	for enemy in state.enemies:
		if enemy.pos == pos:
			return true
	return false

func _move_enemies() -> void:
	for enemy in state.enemies:
		var target: Vector2i = enemy.pos + enemy.dir
		if not _enemy_can_enter(target):
			enemy.dir = -enemy.dir
			target = enemy.pos + enemy.dir
		if _enemy_can_enter(target):
			enemy.pos = target
		if enemy.pos == state.player:
			_die("A sentry caught you. Watch its patrol, then try again.")

func _enemy_can_enter(pos: Vector2i) -> bool:
	var tile = tile_at(pos)
	return (tile in [".", "*", "i", ">", "<", "^", "v"] or gate_open(tile)) and pos not in state.crates and not _enemy_at(pos)

func _die(message: String) -> void:
	state.status = "dead"
	state.forced = Vector2i.ZERO
	state.message = message

func undo() -> bool:
	if history.is_empty():
		return false
	state = history.pop_back()
	return true
