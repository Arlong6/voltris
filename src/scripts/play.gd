## VOLTRIS — main play scene. Standard Tetris with 7-bag randomizer, hold,
## 5-deep next queue, ghost piece, lock delay, level-based gravity.
extends Node2D

const VIEWPORT_W: int = 384
const VIEWPORT_H: int = 216

# ---------------------------------------------------------------------------
# Layout (px)
# ---------------------------------------------------------------------------

const BLOCK_SIZE: int = 9
const FIELD_W: int = Playfield.WIDTH * BLOCK_SIZE   # 90
const FIELD_H: int = Playfield.HEIGHT * BLOCK_SIZE  # 180
const FIELD_X: int = (VIEWPORT_W - FIELD_W) / 2     # 147
const FIELD_Y: int = (VIEWPORT_H - FIELD_H) / 2     # 18

const HOLD_X: int = 16
const HOLD_Y: int = 28
const HOLD_BOX_W: int = 56
const HOLD_BOX_H: int = 44
const NEXT_X: int = VIEWPORT_W - 16 - 56
const NEXT_Y: int = 28
const NEXT_BOX_W: int = 56
const NEXT_BOX_H: int = 160  # holds up to 4 next pieces stacked

const NEXT_PREVIEW_COUNT: int = 4

# ---------------------------------------------------------------------------
# Colors
# ---------------------------------------------------------------------------

const COLOR_BG: Color = Color("#0a0418")
const COLOR_SCANLINE: Color = Color(1.0, 1.0, 1.0, 0.03)
const COLOR_FIELD_BG: Color = Color("#1a0c2e")
const COLOR_FIELD_BORDER: Color = Color("#c060ff")
const COLOR_FIELD_GRID: Color = Color(1.0, 1.0, 1.0, 0.05)
const COLOR_GHOST: Color = Color(1.0, 1.0, 1.0, 0.20)
const COLOR_PANEL_BG: Color = Color("#160826")
const COLOR_PANEL_BORDER: Color = Color("#3a1a5a")
const COLOR_HUD_LABEL: Color = Color("#807a98")
const COLOR_HUD_VALUE: Color = Color("#e0e0f0")
const COLOR_HUD_ACCENT: Color = Color("#ffd24a")
const COLOR_PAUSE: Color = Color("#ffd24a")
const COLOR_GAMEOVER: Color = Color("#ff4488")

const HUD_FONT_SIZE: int = 10
const HUD_LABEL_FONT_SIZE: int = 8
const HUD_SCORE_FONT_SIZE: int = 12
const PAUSE_FONT_SIZE: int = 18
const GAMEOVER_FONT_SIZE: int = 18

# ---------------------------------------------------------------------------
# Timing
# ---------------------------------------------------------------------------

const SPAWN_X: int = 3
const SPAWN_Y: int = -1
const LOCK_DELAY: float = 0.45  # grace before a grounded piece locks
const DAS_DELAY: float = 0.15   # delayed auto-shift before repeat
const DAS_INTERVAL: float = 0.05

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

var _playfield: Playfield
var _current: Piece
var _hold: int = -1
var _can_hold: bool = true
var _queue: Array[int] = []
var _bag: Array[int] = []
var _gravity_accum: float = 0.0
var _lock_accum: float = 0.0
var _on_ground: bool = false

var _das_left: float = 0.0
var _das_right: float = 0.0
var _das_soft: float = 0.0

var _paused: bool = false
var _game_over: bool = false
var _transitioning: bool = false
var _flash_lines: Array = []
var _flash_timer: float = 0.0


func _ready() -> void:
	Game.reset_run()
	_playfield = Playfield.new()
	_refill_queue()
	_spawn_next()
	Music.play("play")
	set_process(true)
	set_process_input(true)


func _process(delta: float) -> void:
	if _transitioning:
		return
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		queue_redraw()
		return
	if _game_over or _paused:
		queue_redraw()
		return
	_tick_das(delta)
	_tick_gravity(delta)
	_tick_lock(delta)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _transitioning or _flash_timer > 0.0:
		return
	if event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		if _game_over:
			_to_results()
		else:
			_paused = not _paused
			Sfx.play("menu")
		return
	if _game_over:
		if event.is_action_pressed("confirm"):
			get_viewport().set_input_as_handled()
			_to_results()
		return
	if _paused:
		if event.is_action_pressed("confirm"):
			get_viewport().set_input_as_handled()
			_paused = false
			Sfx.play("confirm")
		return
	if event.is_action_pressed("key_left"):
		_try_move(-1, 0)
		_das_left = DAS_DELAY
	elif event.is_action_released("key_left"):
		_das_left = 0.0
	if event.is_action_pressed("key_right"):
		_try_move(1, 0)
		_das_right = DAS_DELAY
	elif event.is_action_released("key_right"):
		_das_right = 0.0
	if event.is_action_pressed("key_soft"):
		_try_soft_drop()
		_das_soft = DAS_INTERVAL
	elif event.is_action_released("key_soft"):
		_das_soft = 0.0
	if event.is_action_pressed("key_rotate"):
		_try_rotate(1)
	if event.is_action_pressed("key_rotate_ccw"):
		_try_rotate(-1)
	if event.is_action_pressed("key_hard"):
		_hard_drop()
	if event.is_action_pressed("key_hold"):
		_swap_hold()


# ---------------------------------------------------------------------------
# Piece spawning + bag
# ---------------------------------------------------------------------------

func _refill_queue() -> void:
	while _queue.size() < NEXT_PREVIEW_COUNT + 1:
		_queue.append(_take_from_bag())


func _take_from_bag() -> int:
	if _bag.is_empty():
		for t in Piece.TYPE_COUNT:
			_bag.append(t)
		_bag.shuffle()
	return _bag.pop_back()


func _spawn_next() -> void:
	_refill_queue()
	var next_type: int = _queue.pop_front()
	_refill_queue()
	_spawn(next_type)


func _spawn(type: int) -> void:
	_current = Piece.new(type, SPAWN_X, SPAWN_Y)
	_can_hold = true
	_gravity_accum = 0.0
	_lock_accum = 0.0
	_on_ground = false
	if not _playfield.can_fit(_current.cells()):
		# Try shifting up one — if still blocked, game over.
		_current.apply(0, -1, 0)
		if not _playfield.can_fit(_current.cells()):
			_trigger_game_over()


# ---------------------------------------------------------------------------
# Input → piece motion
# ---------------------------------------------------------------------------

func _try_move(dx: int, dy: int) -> bool:
	if _current == null:
		return false
	if _playfield.can_fit(_current.cells_after(dx, dy, 0)):
		_current.apply(dx, dy, 0)
		_reset_lock_if_airborne()
		if dx != 0:
			Sfx.play("move")
		return true
	return false


func _try_soft_drop() -> void:
	if _try_move(0, 1):
		Game.add_soft_drop(1)


## SRS wall-kick table for J/L/S/T/Z pieces (Godot y-down convention).
## Indexed by source rotation state for CW rotation (rotation + 1).
const KICKS_JLSTZ: Array = [
	# 0 → 1
	[Vector2i(0,0), Vector2i(-1,0), Vector2i(-1,-1), Vector2i(0,2),  Vector2i(-1,2)],
	# 1 → 2
	[Vector2i(0,0), Vector2i(1,0),  Vector2i(1,1),   Vector2i(0,-2), Vector2i(1,-2)],
	# 2 → 3
	[Vector2i(0,0), Vector2i(1,0),  Vector2i(1,-1),  Vector2i(0,2),  Vector2i(1,2)],
	# 3 → 0
	[Vector2i(0,0), Vector2i(-1,0), Vector2i(-1,1),  Vector2i(0,-2), Vector2i(-1,-2)],
]

## SRS wall-kick table for I-piece (different geometry, has its own table).
const KICKS_I: Array = [
	# 0 → 1
	[Vector2i(0,0), Vector2i(-2,0), Vector2i(1,0),   Vector2i(-2,1), Vector2i(1,-2)],
	# 1 → 2
	[Vector2i(0,0), Vector2i(-1,0), Vector2i(2,0),   Vector2i(-1,-2), Vector2i(2,1)],
	# 2 → 3
	[Vector2i(0,0), Vector2i(2,0),  Vector2i(-1,0),  Vector2i(2,-1),  Vector2i(-1,2)],
	# 3 → 0
	[Vector2i(0,0), Vector2i(1,0),  Vector2i(-2,0),  Vector2i(1,2),   Vector2i(-2,-1)],
]

## SRS counter-clockwise kicks. Indexed by source rotation state for CCW
## rotation (rotation - 1 mod 4).
const KICKS_JLSTZ_CCW: Array = [
	# 0 → 3
	[Vector2i(0,0), Vector2i(1,0),  Vector2i(1,-1),  Vector2i(0,2),  Vector2i(1,2)],
	# 1 → 0
	[Vector2i(0,0), Vector2i(1,0),  Vector2i(1,1),   Vector2i(0,-2), Vector2i(1,-2)],
	# 2 → 1
	[Vector2i(0,0), Vector2i(-1,0), Vector2i(-1,-1), Vector2i(0,2),  Vector2i(-1,2)],
	# 3 → 2
	[Vector2i(0,0), Vector2i(-1,0), Vector2i(-1,1),  Vector2i(0,-2), Vector2i(-1,-2)],
]

const KICKS_I_CCW: Array = [
	# 0 → 3
	[Vector2i(0,0), Vector2i(-1,0), Vector2i(2,0),   Vector2i(-1,-2), Vector2i(2,1)],
	# 1 → 0
	[Vector2i(0,0), Vector2i(2,0),  Vector2i(-1,0),  Vector2i(2,-1),  Vector2i(-1,2)],
	# 2 → 1
	[Vector2i(0,0), Vector2i(1,0),  Vector2i(-2,0),  Vector2i(1,2),   Vector2i(-2,-1)],
	# 3 → 2
	[Vector2i(0,0), Vector2i(-2,0), Vector2i(1,0),   Vector2i(-2,1),  Vector2i(1,-2)],
]


func _try_rotate(direction: int = 1) -> void:
	if _current == null:
		return
	# O piece doesn't visibly rotate; skip the kick test.
	if _current.type == Piece.TYPE_O:
		return
	var table: Array
	if direction > 0:
		table = KICKS_I if _current.type == Piece.TYPE_I else KICKS_JLSTZ
	else:
		table = KICKS_I_CCW if _current.type == Piece.TYPE_I else KICKS_JLSTZ_CCW
	var kicks: Array = table[_current.rotation]
	for kick in kicks:
		if _playfield.can_fit(_current.cells_after(kick.x, kick.y, direction)):
			_current.apply(kick.x, kick.y, direction)
			_reset_lock_if_airborne()
			Sfx.play("rotate")
			return


func _hard_drop() -> void:
	if _current == null:
		return
	var drop: int = 0
	while _playfield.can_fit(_current.cells_after(0, 1, 0)):
		_current.apply(0, 1, 0)
		drop += 1
	if drop > 0:
		Game.add_hard_drop(drop)
	Sfx.play("hard")
	_lock_piece()


func _swap_hold() -> void:
	if not _can_hold or _current == null:
		return
	var stored: int = _hold
	_hold = _current.type
	_can_hold = false
	if stored == -1:
		_spawn_next()
	else:
		_spawn(stored)
	Sfx.play("hold")


# ---------------------------------------------------------------------------
# Gravity + lock delay
# ---------------------------------------------------------------------------

func _tick_das(delta: float) -> void:
	if _current == null:
		return
	if _das_left > 0.0 and Input.is_action_pressed("key_left"):
		_das_left -= delta
		while _das_left <= 0.0:
			_try_move(-1, 0)
			_das_left += DAS_INTERVAL
	if _das_right > 0.0 and Input.is_action_pressed("key_right"):
		_das_right -= delta
		while _das_right <= 0.0:
			_try_move(1, 0)
			_das_right += DAS_INTERVAL
	if _das_soft > 0.0 and Input.is_action_pressed("key_soft"):
		_das_soft -= delta
		while _das_soft <= 0.0:
			_try_soft_drop()
			_das_soft += DAS_INTERVAL


func _tick_gravity(delta: float) -> void:
	if _current == null:
		return
	# Sit on the ground? Don't accumulate; lock-delay handles it.
	if not _playfield.can_fit(_current.cells_after(0, 1, 0)):
		_on_ground = true
		return
	_on_ground = false
	_gravity_accum += delta
	var step: float = Game.gravity_seconds()
	while _gravity_accum >= step:
		_gravity_accum -= step
		if _playfield.can_fit(_current.cells_after(0, 1, 0)):
			_current.apply(0, 1, 0)
		else:
			break


func _tick_lock(delta: float) -> void:
	if _current == null or not _on_ground:
		_lock_accum = 0.0
		return
	_lock_accum += delta
	if _lock_accum >= LOCK_DELAY:
		_lock_piece()


func _reset_lock_if_airborne() -> void:
	if _current == null:
		_on_ground = false
		_lock_accum = 0.0
		return
	if _playfield.can_fit(_current.cells_after(0, 1, 0)):
		_on_ground = false
		_lock_accum = 0.0
	else:
		# Allow lock-delay reset on movement while grounded (limited).
		_lock_accum = 0.0


func _lock_piece() -> void:
	if _current == null:
		return
	# Lock-out rule: a piece that locks ENTIRELY above the visible field is
	# a game over. Otherwise locking near the top is fine.
	var fully_above: bool = true
	for c in _current.cells():
		if c.y >= 0:
			fully_above = false
			break
	_playfield.lock_cells(_current.cells(), _current.type)
	Game.pieces_placed += 1
	Sfx.play("lock")
	if fully_above:
		_trigger_game_over()
		return
	var full: Array = _playfield.find_full_rows()
	if full.is_empty():
		_spawn_next()
		return
	# Animate line flash before clearing.
	_flash_lines = full
	_flash_timer = 0.12


func _post_flash_clear() -> void:
	var count: int = _flash_lines.size()
	var prev_level: int = Game.level
	_playfield.clear_rows(_flash_lines)
	Game.add_lines_cleared(count)
	if count >= 4:
		Sfx.play("tetris")
	else:
		Sfx.play("clear")
	if Game.level > prev_level:
		Sfx.play("levelup")
	_flash_lines = []
	_spawn_next()


func _trigger_game_over() -> void:
	if _game_over:
		return
	_game_over = true
	Music.stop()
	Sfx.play("gameover")


func _to_results() -> void:
	_transitioning = true
	Music.stop()
	Game.register_clear()
	Game.goto_level("results")


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _draw() -> void:
	# If flash just elapsed, finalize the clear before drawing.
	if not _flash_lines.is_empty() and _flash_timer <= 0.0:
		_post_flash_clear()

	draw_rect(Rect2(0, 0, VIEWPORT_W, VIEWPORT_H), COLOR_BG)
	_draw_scanlines()
	_draw_playfield_frame()
	_draw_locked_blocks()
	_draw_flash_lines()
	if _current != null and not _game_over:
		_draw_ghost()
		_draw_active_piece()
	_draw_hold_panel()
	_draw_next_panel()
	_draw_hud()
	if _paused:
		_draw_pause()
	if _game_over:
		_draw_game_over()


func _draw_scanlines() -> void:
	var y: int = 0
	while y < VIEWPORT_H:
		draw_line(Vector2(0, y), Vector2(VIEWPORT_W, y), COLOR_SCANLINE, 1.0)
		y += 3


func _draw_playfield_frame() -> void:
	draw_rect(Rect2(FIELD_X, FIELD_Y, FIELD_W, FIELD_H), COLOR_FIELD_BG)
	draw_rect(Rect2(FIELD_X - 1, FIELD_Y - 1, FIELD_W + 2, FIELD_H + 2),
		COLOR_FIELD_BORDER, false, 1.0)
	for gx in range(1, Playfield.WIDTH):
		var x: float = FIELD_X + gx * BLOCK_SIZE
		draw_line(Vector2(x, FIELD_Y), Vector2(x, FIELD_Y + FIELD_H),
			COLOR_FIELD_GRID, 1.0)
	for gy in range(1, Playfield.HEIGHT):
		var yy: float = FIELD_Y + gy * BLOCK_SIZE
		draw_line(Vector2(FIELD_X, yy), Vector2(FIELD_X + FIELD_W, yy),
			COLOR_FIELD_GRID, 1.0)


func _draw_locked_blocks() -> void:
	for y in Playfield.HEIGHT:
		for x in Playfield.WIDTH:
			var t: int = _playfield.get_cell(x, y)
			if t == Playfield.EMPTY:
				continue
			_draw_cell(x, y, Piece.COLORS[t])


func _draw_active_piece() -> void:
	for c in _current.cells():
		if c.y < 0:
			continue
		_draw_cell(c.x, c.y, _current.color())


func _draw_ghost() -> void:
	var drop: int = 0
	while _playfield.can_fit(_current.cells_after(0, drop + 1, 0)):
		drop += 1
	if drop <= 0:
		return
	for c in _current.cells_after(0, drop, 0):
		if c.y < 0:
			continue
		_draw_cell_outline(c.x, c.y, _current.color())


func _draw_flash_lines() -> void:
	if _flash_lines.is_empty():
		return
	for y in _flash_lines:
		var rect: Rect2 = Rect2(FIELD_X, FIELD_Y + y * BLOCK_SIZE,
			FIELD_W, BLOCK_SIZE)
		var col: Color = Color(1, 1, 1, 0.8)
		if int(_flash_timer * 10.0) % 2 == 0:
			col = Color(1, 1, 1, 0.4)
		draw_rect(rect, col)


func _draw_cell(x: int, y: int, color: Color) -> void:
	var rect: Rect2 = Rect2(FIELD_X + x * BLOCK_SIZE + 1,
		FIELD_Y + y * BLOCK_SIZE + 1,
		BLOCK_SIZE - 1, BLOCK_SIZE - 1)
	draw_rect(rect, color)
	# Bright highlight on top + left for chunky chiptune look.
	draw_line(
		Vector2(rect.position.x, rect.position.y),
		Vector2(rect.position.x + rect.size.x, rect.position.y),
		color.lightened(0.4), 1.0)
	draw_line(
		Vector2(rect.position.x, rect.position.y),
		Vector2(rect.position.x, rect.position.y + rect.size.y),
		color.lightened(0.4), 1.0)


func _draw_cell_outline(x: int, y: int, color: Color) -> void:
	var rect: Rect2 = Rect2(FIELD_X + x * BLOCK_SIZE + 1,
		FIELD_Y + y * BLOCK_SIZE + 1,
		BLOCK_SIZE - 1, BLOCK_SIZE - 1)
	var c: Color = color
	c.a = 0.35
	draw_rect(rect, c, false, 1.0)


# ---------------------------------------------------------------------------
# HUD: hold panel, next queue, score panel
# ---------------------------------------------------------------------------

func _draw_hold_panel() -> void:
	_draw_side_panel(HOLD_X, HOLD_Y, HOLD_BOX_W, HOLD_BOX_H, "HOLD")
	if _hold >= 0:
		_draw_piece_preview(_hold,
			HOLD_X + HOLD_BOX_W / 2,
			HOLD_Y + HOLD_BOX_H / 2 + 6)


func _draw_next_panel() -> void:
	_draw_side_panel(NEXT_X, NEXT_Y, NEXT_BOX_W, NEXT_BOX_H, "NEXT")
	var spacing: int = 36
	for i in mini(NEXT_PREVIEW_COUNT, _queue.size()):
		_draw_piece_preview(_queue[i],
			NEXT_X + NEXT_BOX_W / 2,
			NEXT_Y + 22 + i * spacing)


func _draw_side_panel(x: int, y: int, w: int, h: int, label: String) -> void:
	draw_rect(Rect2(x, y, w, h), COLOR_PANEL_BG)
	draw_rect(Rect2(x, y, w, h), COLOR_PANEL_BORDER, false, 1.0)
	var font: Font = ThemeDB.fallback_font
	var label_size: Vector2 = font.get_string_size(label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_LABEL_FONT_SIZE)
	draw_string(font,
		Vector2(x + (w - label_size.x) * 0.5, y - 4),
		label, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_LABEL_FONT_SIZE,
		COLOR_HUD_LABEL)


func _draw_piece_preview(type: int, cx: float, cy: float) -> void:
	var cells: Array = Piece.SHAPES[type][0]
	# Compute centroid for centering.
	var min_x: int = 99
	var max_x: int = -99
	var min_y: int = 99
	var max_y: int = -99
	for c in cells:
		min_x = mini(min_x, c.x)
		max_x = maxi(max_x, c.x)
		min_y = mini(min_y, c.y)
		max_y = maxi(max_y, c.y)
	var w: int = max_x - min_x + 1
	var h: int = max_y - min_y + 1
	var size: int = 5
	var color: Color = Piece.COLORS[type]
	for c in cells:
		var x: float = cx + (c.x - min_x - w * 0.5) * size
		var y: float = cy + (c.y - min_y - h * 0.5) * size
		draw_rect(Rect2(x, y, size - 1, size - 1), color)


func _draw_hud() -> void:
	var font: Font = ThemeDB.fallback_font
	var hud_x: int = 16
	var hud_y: int = HOLD_Y + HOLD_BOX_H + 14

	_draw_kv(font, hud_x, hud_y,       "SCORE", "%d" % Game.score, true)
	_draw_kv(font, hud_x, hud_y + 32,  "LINES", "%d" % Game.lines, false)
	_draw_kv(font, hud_x, hud_y + 58,  "LEVEL", "%d" % Game.level, false)
	if Game.best_score > 0:
		_draw_kv(font, hud_x, hud_y + 84,
			"BEST", "%d" % Game.best_score, false)


func _draw_kv(font: Font, x: int, y: int, label: String, value: String,
		accent: bool) -> void:
	draw_string(font, Vector2(x, y), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_LABEL_FONT_SIZE, COLOR_HUD_LABEL)
	var color: Color = COLOR_HUD_ACCENT if accent else COLOR_HUD_VALUE
	var size: int = HUD_SCORE_FONT_SIZE if accent else HUD_FONT_SIZE
	draw_string(font, Vector2(x, y + 14), value,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw_pause() -> void:
	var dim: Color = Color(0, 0, 0, 0.55)
	draw_rect(Rect2(0, 0, VIEWPORT_W, VIEWPORT_H), dim)
	var font: Font = ThemeDB.fallback_font
	var text: String = "PAUSED"
	var sz: Vector2 = font.get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, PAUSE_FONT_SIZE)
	draw_string(font,
		Vector2((VIEWPORT_W - sz.x) * 0.5, VIEWPORT_H * 0.45),
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, PAUSE_FONT_SIZE, COLOR_PAUSE)
	var hint: String = "X RESUME    ESC RESUME"
	var hz: Vector2 = font.get_string_size(hint,
		HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_FONT_SIZE)
	draw_string(font,
		Vector2((VIEWPORT_W - hz.x) * 0.5, VIEWPORT_H * 0.45 + 26),
		hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_FONT_SIZE, COLOR_HUD_LABEL)


func _draw_game_over() -> void:
	var dim: Color = Color(0, 0, 0, 0.7)
	draw_rect(Rect2(0, 0, VIEWPORT_W, VIEWPORT_H), dim)
	var font: Font = ThemeDB.fallback_font
	var text: String = "GAME OVER"
	var sz: Vector2 = font.get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, GAMEOVER_FONT_SIZE)
	draw_string(font,
		Vector2((VIEWPORT_W - sz.x) * 0.5, VIEWPORT_H * 0.45),
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, GAMEOVER_FONT_SIZE, COLOR_GAMEOVER)
	var hint: String = "X CONTINUE"
	var hz: Vector2 = font.get_string_size(hint,
		HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_FONT_SIZE)
	draw_string(font,
		Vector2((VIEWPORT_W - hz.x) * 0.5, VIEWPORT_H * 0.45 + 26),
		hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_FONT_SIZE, COLOR_HUD_LABEL)
