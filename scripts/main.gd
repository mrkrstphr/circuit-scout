extends Control

const Puzzle = preload("res://scripts/puzzle.gd")
const Board = preload("res://scripts/board.gd")
const SAVE_PATH = "user://progress.json"
# Original ten sectors, mapped into the expanded campaign (zero-based).
const LEGACY_SECTORS = [1, 3, 7, 11, 14, 17, 20, 23, 6, 26]
const MINT = Color("#99edc9")
const INK = Color("#0c1522")
const MUTED = Color("#91a9b5")
var campaign: Array
var puzzle = Puzzle.new()
var level_index := 0
var progress := {"campaign_version": 2, "unlocked": 0, "current": 0, "best": {}, "sound": true, "reduced_motion": false}
var root: MarginContainer
var content: VBoxContainer
var board: Control
var chips_label: Label
var moves_label: Label
var inventory_label: Label
var status_label: Label
var undo_button: Button
var screen := ""
var overlay: ColorRect
var held := Vector2i.ZERO
var hold_elapsed := 0.0
var hold_delay := 0.30
var auto_elapsed := 0.0
var auto_steps := 0
var gesture_start := Vector2.ZERO
var gesture_id := -2
var audio: AudioStreamPlayer
var last_remaining := 0

func _ready() -> void:
	campaign = JSON.parse_string(FileAccess.get_file_as_string("res://levels/campaign.json"))
	_load_progress()
	_setup_theme()
	audio = AudioStreamPlayer.new()
	audio.volume_db = -20
	add_child(audio)
	get_tree().auto_accept_quit = false
	resized.connect(_safe_margins)
	home()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(overlay):
			_close_overlay()
		elif screen == "game":
			_pause()
		else:
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_input()
		_save_progress()
		if screen == "game" and not is_instance_valid(overlay):
			_pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_progress()
		get_tree().quit()

func _setup_theme() -> void:
	var ui = Theme.new()
	ui.default_font_size = 16
	ui.set_color("font_color", "Label", Color("#e0ebe5"))
	ui.set_color("font_color", "Button", Color("#e0ebe5"))
	ui.set_color("font_hover_color", "Button", MINT)
	ui.set_color("font_pressed_color", "Button", INK)
	ui.set_color("font_disabled_color", "Button", Color("#5d7484"))
	ui.set_stylebox("normal", "Button", _style(Color("#1a2c3d"), Color("#355063"), 10))
	ui.set_stylebox("hover", "Button", _style(Color("#263e4d"), Color("#6ca692"), 10))
	ui.set_stylebox("pressed", "Button", _style(MINT, MINT, 10))
	ui.set_stylebox("disabled", "Button", _style(Color("#132332"), Color("#263b4b"), 10))
	ui.set_stylebox("focus", "Button", _style(Color.TRANSPARENT, MINT, 10, 2))
	ui.set_constant("outline_size", "Button", 0)
	ui.set_constant("h_separation", "GridContainer", 8)
	ui.set_constant("v_separation", "GridContainer", 8)
	theme = ui

func _style(bg: Color, border: Color, radius: int = 12, border_width: int = 1) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func _clear(next_screen: String) -> void:
	_release_input()
	if is_instance_valid(overlay):
		overlay.queue_free()
		overlay = null
	if is_instance_valid(root):
		remove_child(root)
		root.queue_free()
	screen = next_screen
	board = null
	root = MarginContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 24)
	root.add_theme_constant_override("margin_right", 24)
	root.add_theme_constant_override("margin_top", 22)
	root.add_theme_constant_override("margin_bottom", 18)
	add_child(root)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	root.add_child(content)
	_safe_margins.call_deferred()

func _safe_margins() -> void:
	if not is_instance_valid(root):
		return
	var top := 22
	var bottom := 18
	if OS.has_feature("android"):
		var safe = DisplayServer.get_display_safe_area()
		var display_size = DisplayServer.screen_get_size()
		var ratio = size.y / maxf(display_size.y, 1)
		top = maxi(top, int(safe.position.y * ratio) + 10)
		bottom = maxi(bottom, int((display_size.y - safe.end.y) * ratio) + 10)
	root.add_theme_constant_override("margin_top", top)
	root.add_theme_constant_override("margin_bottom", bottom)

func _label(text: String, font_size: int = 16, color: Color = Color("#e0ebe5")) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _wrapped(text: String, font_size: int = 16, color: Color = MUTED) -> Label:
	var l = _label(text, font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _button(text: String, callback: Callable, height: int = 48) -> Button:
	var b = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	# At the compact 360×640 test size, 68 canvas units render as 48 pixels.
	b.custom_minimum_size = Vector2(68, maxi(height, 68))
	b.pressed.connect(callback)
	return b

func _primary(text: String, callback: Callable) -> Button:
	var b = _button(text, callback, 56)
	b.add_theme_stylebox_override("normal", _style(MINT, MINT))
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", MINT)
	return b

func _row() -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	return row

func _spacer(parent: Node, expand: bool = true, height: float = 0) -> Control:
	var c = Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size.y = height
	if expand:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(c)
	return c

func home() -> void:
	_clear("home")
	var top = _row()
	content.add_child(top)
	top.add_child(_label("CS  /  FIELD OPERATIONS", 12, MINT))
	_spacer(top)
	top.add_child(_label("VOL. 01", 12, MUTED))
	_spacer(content, false, 8)
	var title = _label("CIRCUIT SCOUT", 38)
	content.add_child(title)
	content.add_child(_wrapped("Small steps. Clever escapes.", 18, MUTED))
	var badge = _label("%d ORIGINAL SECTORS   /   NO ADS   /   OFFLINE" % campaign.size(), 11, MINT)
	content.add_child(badge)
	puzzle.load_level(campaign[0])
	board = Board.new()
	board.puzzle = puzzle
	board.reduced_motion = progress.reduced_motion
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.custom_minimum_size.y = 220
	content.add_child(board)
	board.refresh(false)
	content.add_child(_wrapped("A little explorer. A lost signal. Collect every circuit and find your way home.", 16))
	_spacer(content, false, 2)
	var completed: int = progress.best.size()
	content.add_child(_label("%02d / %02d SECTORS RESTORED" % [completed, campaign.size()], 12, MINT))
	content.add_child(_primary("Continue expedition  >" if completed > 0 else "Start expedition  >", func(): start_level(progress.current)))
	var row = _row()
	content.add_child(row)
	var levels_btn = _button("Choose sector", _level_picker)
	levels_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(levels_btn)
	var guide_btn = _button("Field guide", _guide)
	guide_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(guide_btn)
	var footer = _row()
	content.add_child(footer)
	var options = _button("Settings", _settings, 44)
	footer.add_child(options)
	_spacer(footer)
	footer.add_child(_label("MADE FOR YOUR POCKET", 10, MUTED))

func start_level(index: int) -> void:
	level_index = clampi(index, 0, campaign.size() - 1)
	progress.current = level_index
	_save_progress()
	puzzle.load_level(campaign[level_index])
	auto_steps = 0
	auto_elapsed = 0
	_clear("game")
	var nav = _row()
	content.add_child(nav)
	nav.add_child(_button("II", _pause, 44))
	var heading = VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_constant_override("separation", 0)
	nav.add_child(heading)
	heading.add_child(_label("CIRCUIT SCOUT", 12, MINT))
	heading.add_child(_label("SECTOR %02d / %02d" % [level_index + 1, campaign.size()], 11, MUTED))
	nav.add_child(_button("?", _hint, 44))
	content.add_child(_label(campaign[level_index].name, 27))
	content.add_child(_label(campaign[level_index].area, 10, MUTED))
	var stats = _row()
	content.add_child(stats)
	chips_label = _stat(stats)
	moves_label = _stat(stats)
	board = Board.new()
	board.puzzle = puzzle
	board.reduced_motion = progress.reduced_motion
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.custom_minimum_size.y = 200
	content.add_child(board)
	board.refresh(false)
	inventory_label = _label("", 13, MINT)
	content.add_child(inventory_label)
	status_label = _wrapped("", 13)
	status_label.custom_minimum_size.y = 38
	content.add_child(status_label)
	var controls = _row()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(controls)
	var actions = VBoxContainer.new()
	actions.custom_minimum_size.x = 94
	actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	controls.add_child(actions)
	undo_button = _button("Undo", _undo)
	actions.add_child(undo_button)
	actions.add_child(_button("Restart", _restart_prompt))
	_spacer(controls)
	var pad = GridContainer.new()
	pad.columns = 3
	pad.add_theme_constant_override("h_separation", 5)
	pad.add_theme_constant_override("v_separation", 5)
	controls.add_child(pad)
	for direction in [Vector2i.ZERO, Vector2i.UP, Vector2i.ZERO, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
		if direction == Vector2i.ZERO:
			_spacer(pad, false)
		else:
			var label: String = {Vector2i.UP: "Up", Vector2i.DOWN: "Down", Vector2i.LEFT: "Left", Vector2i.RIGHT: "Right"}[direction]
			var b = _button("", func(): pass, 58)
			b.name = "Pad " + label
			b.tooltip_text = "Move " + label.to_lower()
			b.icon = load("res://assets/pad_%s.svg" % label.to_lower())
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.add_theme_color_override("icon_normal_color", Color("#e0ebe5"))
			b.add_theme_color_override("icon_hover_color", MINT)
			b.add_theme_color_override("icon_pressed_color", INK)
			b.custom_minimum_size.x = 68
			b.focus_mode = Control.FOCUS_NONE
			b.button_down.connect(_begin_hold.bind(direction))
			b.button_up.connect(_end_hold.bind(direction))
			pad.add_child(b)
	var footer = _label("SWIPE TO STEP  ·  HOLD PAD TO WALK", 10, MUTED)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(footer)
	last_remaining = puzzle.state.remaining
	_update_hud()

func _stat(parent: Node) -> Label:
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(Color("#132333"), Color("#2a4051"), 8))
	parent.add_child(panel)
	var label = _label("", 14)
	panel.add_child(label)
	return label

func _update_hud() -> void:
	chips_label.text = "CIRCUITS   %02d" % puzzle.state.remaining
	chips_label.add_theme_color_override("font_color", MINT if puzzle.state.remaining == 0 else Color("#ffcf83"))
	moves_label.text = "STEPS   %03d" % puzzle.state.moves
	var items: Array[String] = []
	for key in ["r", "b", "g"]:
		if puzzle.state.keys[key] > 0:
			items.append("%s KEY x%d" % [key.to_upper(), puzzle.state.keys[key]])
	if "w" in puzzle.state.boots:
		items.append("WATER BOOTS")
	if "f" in puzzle.state.boots:
		items.append("HEAT BOOTS")
	for bank in ["A", "B"]:
		if puzzle.SWITCHES.find_key(bank) in puzzle.state.tiles:
			items.append("%s %s" % [bank, "ON" if puzzle.state.switches[bank] else "OFF"])
	inventory_label.text = "PACK  /  " + ("empty" if items.is_empty() else "  ·  ".join(items))
	status_label.text = puzzle.state.message if not puzzle.state.message.is_empty() else "Find every circuit, then enter the green portal."
	undo_button.disabled = puzzle.history.is_empty()

func _begin_hold(direction: Vector2i) -> void:
	if screen != "game" or is_instance_valid(overlay):
		return
	held = direction
	hold_elapsed = 0
	hold_delay = 0.30
	_move(direction)

func _end_hold(direction: Vector2i) -> void:
	if held == direction:
		held = Vector2i.ZERO

func _release_input() -> void:
	held = Vector2i.ZERO
	gesture_id = -2
	hold_elapsed = 0

func _process(delta: float) -> void:
	if screen != "game" or is_instance_valid(overlay) or puzzle.state.status != "playing":
		return
	if puzzle.state.forced != Vector2i.ZERO:
		auto_elapsed += delta
		if auto_elapsed >= 0.13:
			auto_elapsed = 0
			auto_steps += 1
			_move(puzzle.state.forced, true)
			# A malformed custom conveyor loop remains escapable with Undo/Restart.
			if auto_steps > 256:
				puzzle.state.forced = Vector2i.ZERO
				puzzle.state.message = "Conveyor loop paused. Undo or choose another direction."
				_update_hud()
	elif held != Vector2i.ZERO:
		hold_elapsed += delta
		if hold_elapsed >= hold_delay:
			hold_elapsed = 0
			hold_delay = 0.15
			_move(held)

func _move(direction: Vector2i, automatic: bool = false) -> void:
	if is_instance_valid(overlay) or screen != "game":
		return
	if not automatic:
		auto_elapsed = 0
		auto_steps = 0
	var moved = puzzle.step(direction, automatic)
	board.refresh(moved)
	_update_hud()
	if not moved:
		return
	if puzzle.state.remaining < last_remaining:
		_tone(880)
	last_remaining = puzzle.state.remaining
	if puzzle.state.status == "won":
		_release_input()
		_complete()
	elif puzzle.state.status == "dead":
		_release_input()
		_tone(150)
		_failure()

func _undo() -> void:
	_release_input()
	if puzzle.undo():
		_close_overlay()
		board.refresh(false)
		last_remaining = puzzle.state.remaining
		_update_hud()

func _input(event: InputEvent) -> void:
	if screen != "game" or is_instance_valid(overlay):
		return
	if event is InputEventScreenTouch:
		if event.canceled and gesture_id == event.index:
			gesture_id = -2
		elif event.pressed and gesture_id == -2 and board.get_global_rect().has_point(event.position):
			gesture_start = event.position
			gesture_id = event.index
		elif not event.pressed and gesture_id == event.index:
			_swipe(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1:
		if event.pressed and board.get_global_rect().has_point(event.position):
			gesture_start = event.position
			gesture_id = -1
		elif not event.pressed and gesture_id == -1:
			_swipe(event.position)

func _swipe(end: Vector2) -> void:
	var displacement = end - gesture_start
	gesture_id = -2
	if displacement.length() < 22:
		return
	var direction: Vector2i
	if absf(displacement.x) > absf(displacement.y):
		direction = Vector2i.RIGHT if displacement.x > 0 else Vector2i.LEFT
	else:
		direction = Vector2i.DOWN if displacement.y > 0 else Vector2i.UP
	_move(direction)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or event.echo:
		return
	if event.pressed and event.keycode == KEY_ESCAPE:
		if is_instance_valid(overlay):
			_close_overlay()
		elif screen == "game":
			_pause()
		return
	if screen != "game" or is_instance_valid(overlay):
		return
	var direction: Vector2i = {
		KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
		KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT
	}.get(event.keycode, Vector2i.ZERO)
	if direction != Vector2i.ZERO:
		if event.pressed:
			_begin_hold(direction)
		else:
			_end_hold(direction)
	elif event.pressed:
		match event.keycode:
			KEY_Z: _undo()
			KEY_R: _restart_prompt()
			KEY_H: _hint()

func _modal(title: String, message: String = "") -> VBoxContainer:
	_release_input()
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
	overlay = ColorRect.new()
	overlay.color = Color(0.02, 0.04, 0.07, 0.93)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var margins = MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right"]:
		margins.add_theme_constant_override("margin_" + edge, 30)
	for edge in ["top", "bottom"]:
		margins.add_theme_constant_override("margin_" + edge, 36)
	overlay.add_child(margins)
	var center = CenterContainer.new()
	margins.add_child(center)
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(Color("#142433"), Color("#46645f"), 14))
	center.add_child(panel)
	# Width follows the available viewport, including narrow phones.
	panel.custom_minimum_size.x = maxf(200, size.x - 64)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = minf(600, size.y - 100)
	panel.add_child(scroll)
	var body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)
	body.add_child(_label("FIELD NOTES  /  CIRCUIT SCOUT", 10, MINT))
	body.add_child(_wrapped(title, 28, Color("#edf2df")))
	if not message.is_empty():
		body.add_child(_wrapped(message, 16))
	return body

func _close_overlay() -> void:
	_release_input()
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		overlay = null
	# Closing a result sheet must not leave the player stuck without recovery.
	if screen == "game" and puzzle.state.status == "dead":
		_failure()
	elif screen == "game" and puzzle.state.status == "won":
		_complete(false)

func _pause() -> void:
	var body = _modal("Take a breath.", "The expedition can wait. Your completed sectors are saved on this device.")
	body.add_child(_primary("Resume", _close_overlay))
	body.add_child(_button("Field guide", _guide))
	body.add_child(_button("Settings", _settings))
	body.add_child(_button("Choose sector", _level_picker))
	body.add_child(_button("Back to base", home))

func _hint() -> void:
	var body = _modal(campaign[level_index].name, campaign[level_index].hint)
	body.add_child(_primary("Got it", _close_overlay))
	body.add_child(_button("Full field guide", _guide))

func _restart_prompt() -> void:
	var body = _modal("Start fresh?", "Restart this sector from the beginning. Your completed sectors and best scores stay safe.")
	body.add_child(_primary("Restart sector", func(): start_level(level_index)))
	body.add_child(_button("Keep exploring", _close_overlay))

func _failure() -> void:
	var body = _modal("A small setback.", puzzle.state.message)
	body.add_child(_primary("Undo last move", _undo))
	body.add_child(_button("Restart sector", func(): start_level(level_index)))
	body.add_child(_button("Back to base", home))

func _complete(record: bool = true) -> void:
	if record:
		var key = str(level_index)
		progress.best[key] = mini(int(progress.best.get(key, 999999)), puzzle.state.moves)
		progress.unlocked = maxi(progress.unlocked, mini(level_index + 1, campaign.size() - 1))
		progress.current = mini(level_index + 1, campaign.size() - 1)
		_save_progress()
		_tone(1174)
	var final_sector = level_index == campaign.size() - 1
	var body = _modal("Signal restored!" if final_sector else "Sector restored.", "All %d sectors are back online. Thanks for exploring!" % campaign.size() if final_sector else "One more little corner of the world is glowing again.")
	body.add_child(_label("%03d STEPS  /  BEST %03d" % [puzzle.state.moves, int(progress.best.get(str(level_index), puzzle.state.moves))], 16, MINT))
	if not final_sector:
		body.add_child(_primary("Next sector  >", func(): start_level(level_index + 1)))
	else:
		body.add_child(_primary("Back to base", home))
	body.add_child(_button("Explore again", func(): start_level(level_index)))
	body.add_child(_button("Choose sector", _level_picker))

func _level_picker() -> void:
	var body = _modal("The expedition", "Restore sectors in order. Return to any completed sector to improve your step count.")
	for i in campaign.size():
		var locked: bool = i > progress.unlocked
		var score = "  /  %d steps" % int(progress.best[str(i)]) if progress.best.has(str(i)) else ""
		var text: String = "%02d  %s%s" % [i + 1, campaign[i].name, score]
		if locked:
			text = "%02d  /  Unexplored" % (i + 1)
		var b = _button(text, start_level.bind(i))
		b.disabled = locked
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.add_child(b)
	body.add_child(_button("Back", _close_overlay))

func _guide() -> void:
	var body = _modal("Your field guide")
	for entry in [
		["THE MISSION", "Find every golden circuit, then reach the green portal. No timer. Take your time."],
		["ON YOUR PHONE", "Swipe on the board to step one tile. Tap the direction pad to step, or hold it to walk. Portrait play, either hand."],
		["KEYS & CRATES", "R, B and G mark colored doors. Matching keys open one door each. Push crates into water to make permanent bridges. Crates cannot be pulled."],
		["WATCH YOUR STEP", "Water and embers are dangerous without the matching boots. Ice slides in a straight line. Conveyors follow their arrows."],
		["SENTRIES", "Pink sentries patrol horizontally and reverse at obstacles. They move one tile for every step you take, even on ice or conveyors. Moving into one is dangerous."],
		["SWITCH BANKS", "Step onto an A or B switch to toggle that bank. Step off and back on to toggle again. Both start OFF. A+ / B+ gates open when their bank is ON; A- / B- gates open when it is OFF. Labels work without color. Switches stay put, and Undo restores both banks. Crates cannot cover switches or gates; sentries can cross open gates but never activate switches."],
		["SECOND CHANCES", "Undo restores your last manual move, including a whole slide, keys, crates and patrols. Restart gives you a clean slate. Up to 200 moves are kept."],
		["ON A KEYBOARD", "Arrow keys or WASD to move. Z to undo. R to restart. H for a hint. Escape to pause."],
		["CREDITS & LICENSES", "Original game, levels and pixel art. Code: MIT. Art: CC0 1.0, free to reuse commercially. Godot Engine is available under the MIT license: https://godotengine.org/license (includes third-party notices). Not affiliated with Chip's Challenge or its creators."]
	]:
		body.add_child(_label(entry[0], 12, MINT))
		body.add_child(_wrapped(entry[1], 15))
	body.add_child(_primary("Ready to explore", _close_overlay))

func _settings() -> void:
	var body = _modal("Make yourself at home", "Everything stays on this device. No account, ads, analytics or network permissions.")
	var sound = CheckButton.new()
	sound.text = "Sound effects"
	sound.custom_minimum_size.y = 68
	sound.button_pressed = progress.sound
	sound.toggled.connect(func(enabled: bool):
		progress.sound = enabled
		_save_progress()
	)
	body.add_child(sound)
	var motion = CheckButton.new()
	motion.text = "Reduced motion"
	motion.custom_minimum_size.y = 68
	motion.button_pressed = progress.reduced_motion
	motion.toggled.connect(func(enabled: bool):
		progress.reduced_motion = enabled
		if is_instance_valid(board):
			board.reduced_motion = enabled
		_save_progress()
	)
	body.add_child(motion)
	body.add_child(_wrapped("Progress saves after each completed sector. An unfinished sector starts fresh when the app is reopened.", 14))
	body.add_child(_primary("Done", _close_overlay))

func _tone(frequency: float) -> void:
	if not progress.sound:
		return
	var wave = AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var bytes = PackedByteArray()
	var samples = 2205
	bytes.resize(samples * 2)
	for i in samples:
		var envelope = pow(1.0 - float(i) / samples, 2)
		var value = int(sin(TAU * frequency * i / 22050.0) * 10000 * envelope)
		bytes.encode_s16(i * 2, value)
	wave.data = bytes
	audio.stream = wave
	audio.play()

func _load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		return
	parsed = _migrate_progress(parsed)
	if parsed.get("unlocked") is float or parsed.get("unlocked") is int:
		progress.unlocked = clampi(int(parsed.unlocked), 0, campaign.size() - 1)
	if parsed.get("current") is float or parsed.get("current") is int:
		progress.current = clampi(int(parsed.current), 0, progress.unlocked)
	if parsed.get("best") is Dictionary:
		for i in campaign.size():
			var value = parsed.best.get(str(i))
			if (value is float or value is int) and value > 0 and value < 1000000:
				progress.best[str(i)] = int(value)
	for key in ["sound", "reduced_motion"]:
		if parsed.get(key) is bool:
			progress[key] = parsed[key]
	# A completed former finale should lead straight into the appended relay chapter.
	if progress.unlocked == 29 and progress.best.has("29") and campaign.size() > 30:
		progress.unlocked = 30
		if progress.current == 29:
			progress.current = 30

func _migrate_progress(parsed: Dictionary) -> Dictionary:
	if parsed.get("campaign_version", 1) != 1:
		return parsed
	var migrated = parsed.duplicate(true)
	var old_unlocked = parsed.get("unlocked", 0)
	if not (old_unlocked is float or old_unlocked is int):
		old_unlocked = 0
	old_unlocked = clampi(int(old_unlocked), 0, LEGACY_SECTORS.size() - 1)
	var unlocked := 0
	for i in int(old_unlocked) + 1:
		unlocked = maxi(unlocked, LEGACY_SECTORS[i])
	var old_current = parsed.get("current", 0)
	if not (old_current is float or old_current is int):
		old_current = 0
	old_current = clampi(int(old_current), 0, int(old_unlocked))
	migrated.unlocked = unlocked
	migrated.current = LEGACY_SECTORS[int(old_current)]
	migrated.best = {}
	if parsed.get("best") is Dictionary:
		for i in LEGACY_SECTORS.size():
			if parsed.best.has(str(i)):
				migrated.best[str(LEGACY_SECTORS[i])] = parsed.best[str(i)]
	migrated.campaign_version = 2
	return migrated

func _save_progress() -> void:
	# Web builds persist to IndexedDB only for files closed after writing; a rename is never synced.
	var web := OS.has_feature("web")
	var file = FileAccess.open(SAVE_PATH if web else "user://progress.tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Could not save progress.")
		return
	file.store_string(JSON.stringify(progress))
	file.close()
	if web:
		return
	var result = DirAccess.rename_absolute("user://progress.tmp", SAVE_PATH)
	if result != OK:
		push_warning("Could not replace the progress save.")
