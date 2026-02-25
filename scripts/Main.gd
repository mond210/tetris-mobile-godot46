extends Node2D

const W := 10
const H := 20
const CELL := 48
const OX := 120
const OY := 120

const FALL_BASE := 0.55

const SHAPES := [
	[[1,1,1,1]],
	[[2,2],[2,2]],
	[[0,3,0],[3,3,3]],
	[[4,0,0],[4,4,4]],
	[[0,0,5],[5,5,5]],
	[[0,6,6],[6,6,0]],
	[[7,7,0],[0,7,7]],
]

const COLORS := {
	1: Color("#22d3ee"),
	2: Color("#fde047"),
	3: Color("#c084fc"),
	4: Color("#60a5fa"),
	5: Color("#fb923c"),
	6: Color("#4ade80"),
	7: Color("#f87171"),
}

var board: Array = []
var piece: Array = []
var px := 0
var py := 0

var score := 0
var game_over := false
var rng := RandomNumberGenerator.new()
var fall_t := 0.0

func _ready() -> void:
	rng.randomize()
	_reset_board()
	_spawn()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	if game_over:
		if Input.is_action_just_pressed("ui_accept"):
			_restart()
		queue_redraw()
		return

	_handle_input()
	fall_t += delta
	if fall_t >= FALL_BASE:
		fall_t = 0.0
		if not _move(0, 1):
			_lock_piece()

	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		var p: Vector2 = event.position
		var vw: float = get_viewport_rect().size.x
		var vh: float = get_viewport_rect().size.y
		if p.y < vh * 0.28:
			_rotate()
		elif p.y > vh * 0.82:
			_drop_fast()
		elif p.x < vw * 0.5:
			_move(-1, 0)
		else:
			_move(1, 0)
		queue_redraw()

func _handle_input() -> void:
	if Input.is_action_just_pressed("ui_left"):
		_move(-1, 0)
	if Input.is_action_just_pressed("ui_right"):
		_move(1, 0)
	if Input.is_action_just_pressed("ui_up"):
		_rotate()
	if Input.is_action_pressed("ui_down"):
		if _move(0,1):
			score += 1
	if Input.is_action_just_pressed("ui_select") or Input.is_key_pressed(KEY_SPACE):
		_drop_fast()

func _reset_board() -> void:
	board.clear()
	for _y in H:
		var row := []
		for _x in W:
			row.append(0)
		board.append(row)

func _spawn() -> void:
	piece = _copy_shape(SHAPES[rng.randi_range(0, SHAPES.size()-1)])
	px = W / 2 - piece[0].size() / 2
	py = 0
	if _collide(px, py, piece):
		game_over = true

func _copy_shape(s: Array) -> Array:
	var out := []
	for r in s:
		out.append((r as Array).duplicate())
	return out

func _collide(nx: int, ny: int, sh: Array) -> bool:
	for y in sh.size():
		for x in sh[y].size():
			var v: int = sh[y][x]
			if v == 0:
				continue
			var bx: int = nx + x
			var by: int = ny + y
			if bx < 0 or bx >= W or by >= H:
				return true
			if by >= 0 and board[by][bx] != 0:
				return true
	return false

func _move(dx: int, dy: int) -> bool:
	var nx := px + dx
	var ny := py + dy
	if _collide(nx, ny, piece):
		return false
	px = nx
	py = ny
	return true

func _rotate() -> void:
	if piece.size() == 0:
		return
	var h: int = piece.size()
	var w: int = piece[0].size()
	var rot := []
	for x in w:
		var row := []
		for y in range(h - 1, -1, -1):
			row.append(piece[y][x])
		rot.append(row)
	var kicks := [0, -1, 1, -2, 2]
	for k in kicks:
		if not _collide(px + k, py, rot):
			px += k
			piece = rot
			return

func _drop_fast() -> void:
	while _move(0,1):
		score += 2
	_lock_piece()

func _lock_piece() -> void:
	for y in piece.size():
		for x in piece[y].size():
			var v: int = piece[y][x]
			if v == 0:
				continue
			var by: int = py + y
			var bx: int = px + x
			if by >= 0 and by < H and bx >= 0 and bx < W:
				board[by][bx] = v
	_clear_lines()
	_spawn()

func _clear_lines() -> void:
	var y := H - 1
	var cleared := 0
	while y >= 0:
		var full := true
		for x in W:
			if board[y][x] == 0:
				full = false
				break
		if full:
			board.remove_at(y)
			var row := []
			for _x in W:
				row.append(0)
			board.insert(0, row)
			cleared += 1
		else:
			y -= 1
	if cleared > 0:
		match cleared:
			1: score += 100
			2: score += 300
			3: score += 500
			4: score += 800

func _restart() -> void:
	score = 0
	game_over = false
	fall_t = 0.0
	_reset_board()
	_spawn()

func _draw() -> void:
	draw_rect(Rect2(0,0,720,1280), Color("#0b1220"), true)
	var br := Rect2(OX, OY, W * CELL, H * CELL)
	draw_rect(br, Color("#020617"), true)
	draw_rect(br, Color("#334155"), false, 2.0)

	for y in H:
		for x in W:
			var r := Rect2(OX + x*CELL, OY + y*CELL, CELL, CELL)
			var v: int = board[y][x]
			if v != 0:
				draw_rect(r.grow(-2), COLORS[v], true)
			draw_rect(r, Color("#1e293b"), false, 1.0)

	for y in piece.size():
		for x in piece[y].size():
			var v: int = piece[y][x]
			if v == 0:
				continue
			var gx: int = px + x
			var gy: int = py + y
			if gy >= 0:
				var r2 := Rect2(OX + gx*CELL, OY + gy*CELL, CELL, CELL)
				draw_rect(r2.grow(-2), COLORS[v], true)

	draw_string(ThemeDB.fallback_font, Vector2(120, 72), "TETRIS", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("#e2e8f0"))
	draw_string(ThemeDB.fallback_font, Vector2(520, 220), "Score: %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#cbd5e1"))
	draw_string(ThemeDB.fallback_font, Vector2(120, 1120), "Tap top=Rotate, left/right=Move, bottom=Drop", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#93c5fd"))

	if game_over:
		draw_rect(br, Color(0,0,0,0.65), true)
		draw_string(ThemeDB.fallback_font, Vector2(220, 560), "GAME OVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Color.WHITE)
		draw_string(ThemeDB.fallback_font, Vector2(220, 610), "Press Enter to restart", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
