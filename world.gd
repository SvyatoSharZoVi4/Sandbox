extends Node2D

const MAP_W := 40
const MAP_H := 40
const TILE := 24

enum Biome { WATER, GRASS, FOREST, MOUNTAIN }
const BIOME_COLORS := {
	Biome.WATER: Color("2e6fb5"),
	Biome.GRASS: Color("6fb04a"),
	Biome.FOREST: Color("2f7a3a"),
	Biome.MOUNTAIN: Color("8a8a8a"),
}

var grid: Array = []
var units: Array = []  # каждый юнит: {pos: Vector2i, target: Vector2i, selected: bool}
var noise := FastNoiseLite.new()
var move_timer := Timer.new()

func _ready() -> void:
	randomize()
	noise.seed = randi()
	noise.frequency = 0.08
	for y in MAP_H:
		var row := []
		for x in MAP_W:
			var v := noise.get_noise_2d(x, y)
			var b := Biome.MOUNTAIN
			if v < -0.25:
				b = Biome.WATER
			elif v < 0.1:
				b = Biome.GRASS
			elif v < 0.35:
				b = Biome.FOREST
			row.append(b)
		grid.append(row)

	# Стартовые подданные на траве
	while units.size() < 5:
		var p := Vector2i(randi() % MAP_W, randi() % MAP_H)
		if grid[p.y][p.x] == Biome.GRASS:
			units.append({"pos": p, "target": p, "selected": false})

	# Таймер: юниты делают шаг раз в 0.3 секунды
	move_timer.wait_time = 0.3
	move_timer.timeout.connect(_on_move_tick)
	add_child(move_timer)
	move_timer.start()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var tile := Vector2i(event.position / TILE)
		if tile.x < 0 or tile.y < 0 or tile.x >= MAP_W or tile.y >= MAP_H:
			return
		_handle_tap(tile)

func _handle_tap(tile: Vector2i) -> void:
	# Нажали на юнита: выбрать его
	for u in units:
		if u.pos == tile:
			for other in units:
				other.selected = false
			u.selected = true
			queue_redraw()
			return
	# Есть выбранный юнит: отдать приказ идти на клетку
	if grid[tile.y][tile.x] == Biome.WATER:
		return
	for u in units:
		if u.selected:
			u.target = tile
	queue_redraw()

func _on_move_tick() -> void:
	for u in units:
		if u.pos == u.target:
			continue
		var d: Vector2i = u.target - u.pos
		if d.x != 0:
			u.pos.x += sign(d.x)
		else:
			u.pos.y += sign(d.y)
	queue_redraw()

func _draw() -> void:
	for y in MAP_H:
		for x in MAP_W:
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), BIOME_COLORS[grid[y][x]])
	for u in units:
		var center := Vector2(u.pos) * TILE + Vector2(TILE, TILE) / 2.0
		draw_circle(center, TILE * 0.35, Color.WHITE if u.selected else Color.SADDLE_BROWN)
