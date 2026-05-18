## VOLTRIS — results screen shown after game over.
extends Node2D

const VIEWPORT_W: int = 384
const VIEWPORT_H: int = 216

const COLOR_BG: Color = Color("#0a0418")
const COLOR_SCANLINE: Color = Color(1.0, 1.0, 1.0, 0.03)
const COLOR_HEADING: Color = Color("#c0b0e0")
const COLOR_LABEL: Color = Color("#807a98")
const COLOR_VALUE: Color = Color("#e0e0f0")
const COLOR_SCORE: Color = Color("#ffd24a")
const COLOR_SCORE_GLOW: Color = Color("#c060ff")
const COLOR_NEW_BEST: Color = Color("#ffd24a")
const COLOR_PROMPT: Color = Color("#7AC8FF")

const HEADING_FONT_SIZE: int = 12
const SCORE_FONT_SIZE: int = 32
const LABEL_FONT_SIZE: int = 9
const VALUE_FONT_SIZE: int = 12
const NEW_BEST_FONT_SIZE: int = 10
const PROMPT_FONT_SIZE: int = 10

const SCANLINE_STEP: int = 3
const PROMPT_BLINK_HZ: float = 2.5

var _is_new_best: bool = false
var _t: float = 0.0


func _ready() -> void:
	Music.play("results")
	# Game.register_clear() was called by play.gd before transition; here we
	# just check whether the current score equals best to know.
	_is_new_best = Game.score == Game.best_score and Game.score > 0
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm") or event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		Sfx.play("confirm")
		Game.goto_level("title")


func _draw() -> void:
	draw_rect(Rect2(0, 0, VIEWPORT_W, VIEWPORT_H), COLOR_BG)
	var y: int = 0
	while y < VIEWPORT_H:
		draw_line(Vector2(0, y), Vector2(VIEWPORT_W, y), COLOR_SCANLINE, 1.0)
		y += SCANLINE_STEP

	var font: Font = ThemeDB.fallback_font

	_draw_centered(font, "// GAME OVER", 24, HEADING_FONT_SIZE, COLOR_HEADING, 0)

	_draw_centered(font, "%d" % Game.score, 82, SCORE_FONT_SIZE,
		COLOR_SCORE_GLOW, 2)
	_draw_centered(font, "%d" % Game.score, 80, SCORE_FONT_SIZE, COLOR_SCORE, 0)
	_draw_centered(font, "SCORE", 110, LABEL_FONT_SIZE, COLOR_LABEL, 0)

	# Breakdown.
	_draw_row(font, "LINES",  Game.lines, 132)
	_draw_row(font, "LEVEL",  Game.level, 146)
	_draw_row(font, "PIECES", Game.pieces_placed, 160)

	if _is_new_best:
		_draw_centered(font, "// NEW BEST //", 180, NEW_BEST_FONT_SIZE,
			COLOR_NEW_BEST, 0)

	if sin(_t * TAU * PROMPT_BLINK_HZ * 0.5) > 0.0:
		_draw_centered(font, "PRESS  X", 200, PROMPT_FONT_SIZE, COLOR_PROMPT, 0)


func _draw_row(font: Font, label: String, value: int, y: float) -> void:
	var text: String = "%s  %d" % [label, value]
	var size: Vector2 = font.get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FONT_SIZE)
	var x: float = (float(VIEWPORT_W) - size.x) * 0.5
	draw_string(font, Vector2(x, y), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FONT_SIZE, COLOR_VALUE)


func _draw_centered(font: Font, text: String, y: float, size: int,
		color: Color, x_offset: float) -> void:
	var width: float = font.get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x: float = (float(VIEWPORT_W) - width) * 0.5 + x_offset
	draw_string(font, Vector2(x, y), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
