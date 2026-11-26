extends SceneTree

const Puzzle = preload("res://scripts/puzzle.gd")
var checks := 0
var failures := 0
var p = Puzzle.new()

func _initialize() -> void:
	_rules()
	_campaign()
	print("RULES: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func load_map(rows: Array) -> void:
	p.load_level({"map": rows})

func _rules() -> void:
	load_map(["#######", "#@*..E#", "#######"])
	check(not p.step(Vector2i.UP), "Walls block movement")
	check(p.state.moves == 0 and p.history.is_empty(), "Blocked moves cost no turn or undo")
	check(not p.step(Vector2i(1, 1)), "Diagonal movement rejected")
	p.step(Vector2i.RIGHT)
	check(p.state.remaining == 0, "Circuit collection")
	p.step(Vector2i.RIGHT)
	p.step(Vector2i.RIGHT)
	p.step(Vector2i.RIGHT)
	check(p.state.status == "won", "Portal wins after collecting circuits")
	check(not p.step(Vector2i.LEFT), "Cannot move after winning")
	p.undo()
	check(p.state.status == "playing" and p.state.player == Vector2i(4, 1), "Undo win")
	load_map(["#######", "#@E.*.#", "#######"])
	check(not p.step(Vector2i.RIGHT), "Portal locked until circuits collected")
	check(p.state.player == Vector2i(1, 1), "Locked exit does not move player")
	for key in ["r", "b", "g"]:
		load_map(["########", "#@" + key + key.to_upper() + key.to_upper() + ".E#", "########"])
		p.step(Vector2i.RIGHT)
		check(p.state.keys[key] == 1, key + " key collected")
		p.step(Vector2i.RIGHT)
		check(p.state.keys[key] == 0 and p.tile_at(Vector2i(3, 1)) == ".", key + " key consumed and door removed")
		check(not p.step(Vector2i.RIGHT), key + " second door stays locked")
		p.undo()
		check(p.state.keys[key] == 1 and p.tile_at(Vector2i(3, 1)) == key.to_upper(), key + " door restored on undo")
	load_map(["#######", "#@C~.E#", "#######"])
	p.step(Vector2i.RIGHT)
	check(p.state.crates.is_empty() and p.tile_at(Vector2i(3, 1)) == ".", "Crate fills water")
	p.undo()
	check(p.state.crates == [Vector2i(2, 1)] and p.tile_at(Vector2i(3, 1)) == "~", "Undo restores crate and water")
	load_map(["#######", "#@CC.E#", "#######"])
	check(not p.step(Vector2i.RIGHT), "Cannot push two crates")
	load_map(["#####", "#@C##", "#####"])
	check(not p.step(Vector2i.RIGHT), "Cannot push crate into wall")
	for pair in [["~", "w"], ["!", "f"]]:
		load_map(["######", "#@" + pair[0] + ".E#", "######"])
		p.step(Vector2i.RIGHT)
		check(p.state.status == "dead", pair[0] + " kills without boots")
		check(not p.step(Vector2i.RIGHT), "Cannot move after death")
		p.undo()
		check(p.state.status == "playing", "Undo recovers from death")
		load_map(["#######", "#@" + pair[1] + pair[0] + ".E#", "#######"])
		p.step(Vector2i.RIGHT)
		p.step(Vector2i.RIGHT)
		check(p.state.status == "playing" and pair[1] in p.state.boots, pair[1] + " protects from matching hazard")
	load_map(["#######", "#@w!.E#", "#######"])
	p.step(Vector2i.RIGHT)
	p.step(Vector2i.RIGHT)
	check(p.state.status == "dead", "Water boots do not protect from fire")
	load_map(["#######", "#@f~.E#", "#######"])
	p.step(Vector2i.RIGHT)
	p.step(Vector2i.RIGHT)
	check(p.state.status == "dead", "Heat boots do not protect from water")
	load_map(["########", "#@ii*.E#", "########"])
	p.step(Vector2i.RIGHT)
	check(p.state.forced == Vector2i.RIGHT, "Entering ice starts slide")
	check(not p.step(Vector2i.LEFT), "Manual input cannot steer on ice")
	check(not p.step(Vector2i.LEFT, true), "Forced move cannot change slide direction")
	p.step(Vector2i.RIGHT, true)
	p.step(Vector2i.RIGHT, true)
	check(p.state.remaining == 0 and p.state.forced == Vector2i.ZERO, "Slide stops on dry ground, collecting circuit")
	p.undo()
	check(p.state.player == Vector2i(1, 1) and p.state.remaining == 1, "One undo restores the entire slide")
	load_map(["#####", "#@ii#", "#####"])
	p.step(Vector2i.RIGHT)
	p.step(Vector2i.RIGHT, true)
	check(not p.step(Vector2i.RIGHT, true) and p.state.forced == Vector2i.ZERO, "Wall ends slide without trapping player")
	load_map(["######", "#@>v##", "###.E#", "######"])
	p.step(Vector2i.RIGHT)
	p.step(Vector2i.RIGHT, true)
	check(p.state.forced == Vector2i.DOWN, "Conveyor turns player")
	p.step(Vector2i.DOWN, true)
	check(p.state.player == Vector2i(3, 2) and p.state.forced == Vector2i.ZERO, "Conveyor exits to dry ground")
	load_map(["########", "#@...M.#", "########"])
	p.step(Vector2i.RIGHT)
	check(p.state.enemies[0].pos == Vector2i(6, 1), "Sentry advances once per step")
	p.step(Vector2i.RIGHT)
	check(p.state.enemies[0].pos == Vector2i(5, 1) and p.state.enemies[0].dir == Vector2i.LEFT, "Sentry reverses at wall")
	p.step(Vector2i.RIGHT)
	check(p.state.status == "dead", "Sentry moving onto player kills")
	p.undo()
	check(p.state.status == "playing" and p.state.enemies[0].pos == Vector2i(5, 1), "Undo restores patrol phase")
	load_map(["######", "#@M..#", "######"])
	p.step(Vector2i.RIGHT)
	check(p.state.status == "dead", "Player cannot swap through sentry")
	load_map(["#######", "#@...E#", "#######"])
	for i in 220:
		p.step(Vector2i.RIGHT if i % 2 == 0 else Vector2i.LEFT)
	check(p.history.size() == 200, "Undo history bounded to 200 actions")
	load_map(["#####", "#@.E#", "#####"])
	check(p.history.is_empty() and p.state.moves == 0, "Restart resets state and history")

func _signature(state: Dictionary) -> String:
	var crates: Array = state.crates.duplicate()
	crates.sort()
	return var_to_str([state.tiles, state.player, crates, state.keys, state.boots, state.enemies, state.forced])

func _campaign() -> void:
	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string("res://levels/campaign.json"))
	check(levels.size() == 30, "Thirty original levels")
	# New mechanics follow several sectors of practice, not one-sector tutorials.
	var introductions = {"r": 3, "b": 5, "C": 7, "w": 11, "i": 14, ">": 17, "f": 20, "M": 23, "g": 26}
	for symbol in introductions:
		var first := -1
		for i in levels.size():
			if "".join(levels[i].map).contains(symbol):
				first = i
				break
		check(first == introductions[symbol], "Planned first appearance of " + symbol)
	var solutions: Array = []
	var start = Time.get_ticks_msec()
	for index in levels.size():
		p.load_level(levels[index])
		var rows: Array = levels[index].map
		var starts := 0
		var exits := 0
		var circuits := 0
		for row in rows:
			starts += row.count("@")
			exits += row.count("E")
			circuits += row.count("*")
			for tile in row:
				check(tile in "#.@*ECMrbgRBG~!wfi><^v", "Level %d valid tile" % (index + 1))
			check(row.length() == p.width, "Level %d rectangular" % (index + 1))
		check(starts == 1 and exits == 1, "Level %d has one start and exit" % (index + 1))
		check(circuits > 0, "Level %d has circuits" % (index + 1))
		var queue: Array = [{"state": p.state.duplicate(true), "route": ""}]
		var visited = {_signature(p.state): true}
		var cursor := 0
		var solved := false
		var solution := ""
		while cursor < queue.size() and queue.size() < 120000:
			var entry: Dictionary = queue[cursor]
			cursor += 1
			for d in 4:
				p.state = entry.state.duplicate(true)
				if not p.step(Puzzle.DIRECTIONS[d], false, false):
					continue
				var forced_count := 0
				while p.state.forced != Vector2i.ZERO and p.state.status == "playing" and forced_count < 256:
					p.step(p.state.forced, true, false)
					forced_count += 1
				if p.state.status == "dead" or forced_count >= 256:
					continue
				var route: String = entry.route + "URDL"[d]
				if p.state.status == "won":
					solved = true
					solution = route
					break
				var signature = _signature(p.state)
				if not visited.has(signature):
					visited[signature] = true
					queue.append({"state": p.state.duplicate(true), "route": route})
			if solved:
				break
		check(solved, "Level %02d solvable (%d states searched)" % [index + 1, cursor])
		solutions.append(solution)
		print("Sector %02d: %s, %d manual moves, %d states" % [index + 1, "SOLVED" if solved else "FAILED", solution.length(), cursor])
	var file = FileAccess.open("res://tests/solutions.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(solutions, "  ") + "\n")
	file.close()
	print("Campaign solver: %.2fs" % ((Time.get_ticks_msec() - start) / 1000.0))
