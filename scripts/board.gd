extends Control
## Pixel art stays on integer tile boundaries at normal phone sizes.
const ATLAS = preload("res://assets/tiles.svg")
const TILE_INDEX = {
	".": 0, "#": 1, "*": 2, "E": 3, "C": 4, "~": 5, "i": 6, "!": 7,
	">": 8, "<": 9, "^": 10, "v": 11, "r": 12, "b": 13, "g": 14,
	"R": 15, "B": 16, "G": 17, "w": 18, "f": 19, "@": 20, "M": 21
}
var puzzle: ScoutPuzzle
var tile_size: float = 32
var origin := Vector2.ZERO
var visual_player := Vector2.ZERO
var player_tween: Tween
var reduced_motion := false
var phase: float = 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)

func refresh(animate: bool = true) -> void:
	if not puzzle:
		return
	if player_tween:
		player_tween.kill()
	if animate and not reduced_motion:
		player_tween = create_tween()
		player_tween.tween_property(self, "visual_player", Vector2(puzzle.state.player), 0.075)
	else:
		visual_player = Vector2(puzzle.state.player)
	queue_redraw()

func _process(delta: float) -> void:
	phase += delta
	if (player_tween and player_tween.is_running()) or (puzzle and puzzle.state.status == "won" and not reduced_motion):
		queue_redraw()

func draw_tile(tile: String, pos: Vector2, tint: Color = Color.WHITE) -> void:
	var index: int = TILE_INDEX.get(tile, 0)
	draw_texture_rect_region(ATLAS, Rect2(pos, Vector2.ONE * tile_size), Rect2(index * 16, 0, 16, 16), tint)

func _draw() -> void:
	if not puzzle:
		return
	tile_size = floorf(minf((size.x - 12) / puzzle.width, (size.y - 12) / puzzle.height))
	tile_size = maxf(tile_size, 1)
	var extent = Vector2(puzzle.width, puzzle.height) * tile_size
	origin = ((size - extent) / 2).floor()
	draw_style_box(_frame(), Rect2(origin - Vector2(5, 5), extent + Vector2(10, 10)))
	for y in puzzle.height:
		for x in puzzle.width:
			var tile = puzzle.tile_at(Vector2i(x, y))
			var pos = origin + Vector2(x, y) * tile_size
			if puzzle.SWITCHES.has(tile) or puzzle.GATES.has(tile):
				var is_switch: bool = puzzle.SWITCHES.has(tile)
				var bank: String = puzzle.SWITCHES[tile] if is_switch else puzzle.GATES[tile][0]
				var active: bool = puzzle.state.switches[bank] if is_switch else puzzle.gate_open(tile)
				var index = (22 if is_switch else 26) + (2 if bank == "B" else 0) + (1 if active else 0)
				draw_texture_rect_region(ATLAS, Rect2(pos, Vector2.ONE * tile_size), Rect2(index * 16, 0, 16, 16))
				var text = bank if is_switch else bank + ("+" if puzzle.GATES[tile][1] else "-")
				draw_string(ThemeDB.fallback_font, pos + Vector2(tile_size * 0.12, tile_size * 0.68), text, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(9, int(tile_size * 0.40)), Color.WHITE)
			else:
				draw_tile(tile, pos)
			if tile == "E" and puzzle.state.remaining > 0:
				draw_rect(Rect2(pos, Vector2.ONE * tile_size), Color(0.03, 0.08, 0.12, 0.48))
			if tile in ["R", "B", "G"]:
				draw_string(ThemeDB.fallback_font, pos + Vector2(tile_size * 0.32, tile_size * 0.72), tile, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(10, int(tile_size * 0.38)), Color("#ffffff"))
	for crate in puzzle.state.crates:
		draw_tile("C", origin + Vector2(crate) * tile_size)
	for enemy in puzzle.state.enemies:
		draw_tile("M", origin + Vector2(enemy.pos) * tile_size)
	var tint = Color("#ff9d9d") if puzzle.state.status == "dead" else Color.WHITE
	var bob = 0.0 if reduced_motion or puzzle.state.status != "won" else sin(phase * 5) * 2
	draw_tile("@", origin + visual_player * tile_size + Vector2(0, bob), tint)

func _frame() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#10232e")
	style.border_color = Color("#47665e")
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	return style
