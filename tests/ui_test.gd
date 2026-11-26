extends SceneTree
## Native, rendered integration tests. Run using xvfb-run, not --headless.
const MainScene = preload("res://main.tscn")
var app: Control
var failures := 0
var checks := 0
var original_save: PackedByteArray
var had_save := false
var save_path: String

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func frames(count: int = 3) -> void:
	for i in count:
		await process_frame

func find_button(node: Node, text: String) -> Button:
	if node is Button and (node.text == text or node.name == text):
		return node
	for child in node.get_children():
		var found = find_button(child, text)
		if found:
			return found
	return null

func click(text: String) -> void:
	var button = find_button(app, text)
	check(button != null, "Button exists: " + text)
	if button == null:
		return
	var point = button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(2)

func screenshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	var err = image.save_png("res://docs/" + name + ".png")
	check(err == OK, "Screenshot saved: " + name)

func tap_key(code: Key) -> void:
	for pressed in [true, false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(2)

func _run() -> void:
	save_path = ProjectSettings.globalize_path("user://progress.json")
	had_save = FileAccess.file_exists(save_path)
	if had_save:
		original_save = FileAccess.get_file_as_bytes(save_path)
		DirAccess.remove_absolute(save_path)
	app = MainScene.instantiate()
	root.add_child(app)
	await frames(5)
	check(app.screen == "home", "Real scene starts at home")
	await screenshot("home")
	await click("Start expedition  >")
	check(app.screen == "game" and app.level_index == 0, "Start button launches first level")
	await frames()
	await screenshot("gameplay")
	var start: Vector2i = app.puzzle.state.player
	# Deliver actual screen-touch events on the board through Godot's input path.
	var center: Vector2 = app.board.get_global_rect().get_center()
	var touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.position = center
	touch.pressed = true
	Input.parse_input_event(touch)
	await frames()
	touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.position = center + Vector2(70, 0)
	touch.pressed = false
	Input.parse_input_event(touch)
	await frames()
	check(app.puzzle.state.player == start + Vector2i.RIGHT, "Touch swipe moves exactly one tile")
	await click("Undo")
	check(app.puzzle.state.player == start, "Undo button restores swipe")
	await click("Pad Down")
	check(app.puzzle.state.player == start + Vector2i.DOWN, "Direction pad steps once")
	await click("Undo")
	# A touch, not just a mouse click, must operate the actual UI button.
	var down = find_button(app, "Pad Down")
	for pressed in [true, false]:
		var tap = InputEventScreenTouch.new()
		tap.index = 1
		tap.position = down.get_global_rect().get_center()
		tap.pressed = pressed
		Input.parse_input_event(tap)
		await frames(2)
	check(app.puzzle.state.player == start + Vector2i.DOWN, "Touch taps operate direction pad")
	await click("Undo")
	await tap_key(KEY_RIGHT)
	check(app.puzzle.state.player == start + Vector2i.RIGHT, "Keyboard works after clicking an action button")
	await click("Undo")
	var right = find_button(app, "Pad Right")
	var hold = InputEventMouseButton.new()
	hold.button_index = MOUSE_BUTTON_LEFT
	hold.position = right.get_global_rect().get_center()
	hold.pressed = true
	Input.parse_input_event(hold)
	await create_timer(0.38).timeout
	check(app.puzzle.state.player == start + Vector2i.RIGHT * 2, "Holding direction pad repeats after delay")
	hold = InputEventMouseButton.new()
	hold.button_index = MOUSE_BUTTON_LEFT
	hold.position = right.get_global_rect().get_center()
	hold.pressed = false
	Input.parse_input_event(hold)
	var stopped_at: int = app.puzzle.state.moves
	await create_timer(0.2).timeout
	check(app.puzzle.state.moves == stopped_at and app.held == Vector2i.ZERO, "Releasing direction pad stops walking")
	app.start_level(0)
	await frames()
	await click("II")
	var before: Vector2i = app.puzzle.state.player
	app._begin_hold(Vector2i.RIGHT)
	await create_timer(0.35).timeout
	check(app.puzzle.state.player == before, "Pause prevents movement")
	await click("Resume")
	check(not is_instance_valid(app.overlay), "Resume closes pause")
	await click("?")
	check(is_instance_valid(app.overlay), "Hint opens")
	await click("Got it")
	await click("Restart")
	await click("Keep exploring")
	check(app.puzzle.state.moves == 0, "Cancel restart preserves game")
	await click("Restart")
	await click("Restart sector")
	check(app.puzzle.state.moves == 0, "Confirm restart resets game")
	await click("II")
	await click("Settings")
	check(find_button(app, "Done") != null, "Settings opens from pause")
	await click("Reduced motion")
	check(app.progress.reduced_motion and app.board.reduced_motion, "Reduced motion setting applies")
	await click("Done")
	app.start_level(30)
	await frames()
	for direction in [Vector2i.DOWN, Vector2i.DOWN, Vector2i.DOWN, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.RIGHT]:
		app._move(direction)
	await frames()
	check(app.puzzle.state.switches.A and app.inventory_label.text.contains("A ON"), "Switch activates through game handler and updates HUD")
	await click("Undo")
	check(not app.puzzle.state.switches.A and app.inventory_label.text.contains("A OFF"), "Undo refreshes bank HUD")
	await click("Restart")
	await click("Restart sector")
	check(not app.puzzle.state.switches.A, "Restart resets relay bank")
	await screenshot("switches")
	app.start_level(14)
	await frames()
	app.puzzle.state.player = Vector2i(3, 2)
	app.board.refresh(false)
	app._move(Vector2i.RIGHT)
	app._pause()
	await create_timer(0.3).timeout
	check(app.puzzle.state.player == Vector2i(4, 2), "Pause freezes an in-progress ice slide")
	await click("Resume")
	await create_timer(0.55).timeout
	check(app.puzzle.state.player == Vector2i(7, 2) and app.puzzle.state.remaining == 2, "Slide resumes on timer and collects circuit")
	await click("Undo")
	check(app.puzzle.state.player == Vector2i(3, 2) and app.puzzle.state.remaining == 3, "Undo restores a completed timed slide")
	# Replay all independently searched solutions through the actual game entry point.
	var solutions: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions.json"))
	for i in app.campaign.size():
		app.start_level(i)
		await frames(2)
		for symbol in solutions[i]:
			var direction: Vector2i = {"U": Vector2i.UP, "R": Vector2i.RIGHT, "D": Vector2i.DOWN, "L": Vector2i.LEFT}[symbol]
			app._move(direction)
			var steps := 0
			while app.puzzle.state.forced != Vector2i.ZERO and app.puzzle.state.status == "playing" and steps < 256:
				app._move(app.puzzle.state.forced, true)
				steps += 1
		check(app.puzzle.state.status == "won", "Campaign UI replay wins sector %d" % (i + 1))
		check(is_instance_valid(app.overlay), "Win sheet opens sector %d" % (i + 1))
		if i == app.campaign.size() - 1:
			await screenshot("complete")
	check(app.progress.best.size() == app.campaign.size() and app.progress.unlocked == app.campaign.size() - 1, "Completion unlocks and records all sectors")
	var expected_best: Dictionary = app.progress.best.duplicate()
	app.queue_free()
	await frames()
	app = MainScene.instantiate()
	root.add_child(app)
	await frames()
	check(app.progress.best == expected_best and app.progress.unlocked == app.campaign.size() - 1, "Progress survives a new game instance")
	check(app.progress.reduced_motion, "Settings survive a new game instance")
	app.start_level(7)
	await frames()
	app._move(Vector2i.RIGHT)
	await frames()
	check(app.puzzle.state.crates.is_empty(), "Crate bridge through real UI entry point")
	await click("Undo")
	check(app.puzzle.state.crates.size() == 1, "Undo restores crate through UI")
	# Hazard recovery: reach exposed water in a minimal level using the real movement handler.
	app.puzzle.load_level({"map": ["#####", "#@~E#", "#####"]})
	app.board.refresh(false)
	app._move(Vector2i.RIGHT)
	await frames()
	check(app.puzzle.state.status == "dead" and is_instance_valid(app.overlay), "Death opens recovery sheet")
	await click("Undo last move")
	check(app.puzzle.state.status == "playing" and not is_instance_valid(app.overlay), "Death can be undone from recovery sheet")
	# Verify main controls remain within the canvas on short phones and tablets.
	for dimensions in [Vector2i(360, 640), Vector2i(412, 915), Vector2i(768, 1024), Vector2i(480, 900)]:
		root.size = dimensions
		await frames(5)
		check(root.size == dimensions, "Window really resized to %s" % dimensions)
		app.start_level(0)
		await frames(4)
		var canvas = Rect2(Vector2.ZERO, app.size)
		check(canvas.encloses(find_button(app, "Restart").get_global_rect()), "Restart fits %s" % dimensions)
		check(canvas.encloses(find_button(app, "Pad Down").get_global_rect()), "Direction pad fits %s" % dimensions)
		check(app.board.size.y >= 200, "Board fits %s" % dimensions)
		var rendered_target: Vector2 = find_button(app, "Pad Down").size * Vector2(root.size) / app.size
		check(rendered_target.x >= 48 and rendered_target.y >= 48, "Touch target at least 48px at %s" % dimensions)
		if dimensions == Vector2i(360, 640):
			await screenshot("compact-phone")
	app.home()
	await frames()
	await click("Choose sector")
	check(find_button(app, "36  Switchboard summit  /  %d steps" % expected_best["35"]) != null, "Level picker displays saved score")
	await screenshot("sectors")
	# Completing the old finale unlocks the new chapter without replaying sector 30.
	var old_best := {}
	for i in 30:
		old_best[str(i)] = expected_best[str(i)]
	var expanded_file = FileAccess.open(save_path, FileAccess.WRITE)
	expanded_file.store_string(JSON.stringify({"campaign_version": 2, "unlocked": 29, "current": 29, "best": old_best, "sound": false, "reduced_motion": true}))
	expanded_file.close()
	app.queue_free()
	await frames()
	app = MainScene.instantiate()
	root.add_child(app)
	await frames()
	check(app.progress.best == old_best and app.progress.unlocked == 30 and app.progress.current == 30, "Completed thirty-sector save unlocks relay chapter and retains scores")
	await click("Continue expedition  >")
	check(app.level_index == 30, "Returning player continues into first relay sector")
	# All old resume points and scores must keep their original level identity.
	var legacy_map = [1, 3, 7, 11, 14, 17, 20, 23, 6, 26]
	for unlocked in 10:
		for current in unlocked + 1:
			var legacy = {"unlocked": unlocked, "current": current, "best": {}, "sound": false, "reduced_motion": true}
			var furthest := 0
			for i in unlocked + 1:
				furthest = maxi(furthest, legacy_map[i])
				if i < unlocked:
					legacy.best[str(i)] = 100 + i
			var migrated: Dictionary = app._migrate_progress(legacy)
			check(migrated.current == legacy_map[current] and migrated.unlocked == furthest, "Legacy resume and unlocks %d/%d" % [current, unlocked])
			check(migrated.best.size() == unlocked, "Legacy completion count preserved")
			for i in unlocked:
				check(migrated.best[str(legacy_map[i])] == 100 + i, "Legacy best score follows original sector")
			check(app._migrate_progress(migrated) == migrated, "Migration is idempotent")
	var legacy_best := {}
	for i in 10:
		legacy_best[str(i)] = 100 + i
	var legacy_file = FileAccess.open(save_path, FileAccess.WRITE)
	legacy_file.store_string(JSON.stringify({"unlocked": 9, "current": 8, "best": legacy_best, "sound": false, "reduced_motion": true}))
	legacy_file.close()
	app.queue_free()
	await frames()
	app = MainScene.instantiate()
	root.add_child(app)
	await frames()
	check(app.progress.current == 6 and app.progress.unlocked == 26 and app.progress.best.size() == 10, "Actual legacy save loads at the correct sector")
	check(not app.progress.sound and app.progress.reduced_motion, "Legacy settings preserved")
	await click("Continue expedition  >")
	check(app.campaign[app.level_index].name == "Double encryption", "Continue resumes original sector after migration")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	check(saved.campaign_version == 2, "Migrated save persists campaign version")
	var migrated_best: Dictionary = app.progress.best.duplicate()
	app.queue_free()
	await frames()
	app = MainScene.instantiate()
	root.add_child(app)
	await frames()
	check(app.progress.current == 6 and app.progress.best == migrated_best, "Reload does not migrate expanded progress twice")
	app.queue_free()
	await frames()
	if had_save:
		var file = FileAccess.open(save_path, FileAccess.WRITE)
		file.store_buffer(original_save)
		file.close()
	else:
		DirAccess.remove_absolute(save_path)
	print("NATIVE UI: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
