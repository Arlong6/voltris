## VOLTRIS — global game state autoload.
##
## Owns per-run scoring + persists best score + lines + level.
extends Node

const VIEWPORT_W: int = 384
const VIEWPORT_H: int = 216

# Tetris guideline scoring.
const SCORE_SINGLE:  int = 100
const SCORE_DOUBLE:  int = 300
const SCORE_TRIPLE:  int = 500
const SCORE_TETRIS:  int = 800
const SCORE_HARD_DROP_PER_CELL: int = 2
const SCORE_SOFT_DROP_PER_CELL: int = 1

# Every 10 lines bumps the level.
const LINES_PER_LEVEL: int = 10
const MAX_LEVEL: int = 15
const START_LEVEL: int = 1

# Gravity (seconds per row drop). Falls fast at high level.
const GRAVITY_BASE: float = 1.0
const GRAVITY_STEP: float = 0.075
const GRAVITY_MIN: float = 0.06

const SAVE_PATH: String = "user://voltris_save.cfg"

# True inside GUT runs; lets autoloads short-circuit side effects.
var test_mode: bool = false
var _last_goto_target: String = ""

var score: int = 0
var lines: int = 0
var level: int = START_LEVEL
var pieces_placed: int = 0
var best_score: int = 0
var best_lines: int = 0
var best_level: int = START_LEVEL

const LEVEL_PATHS: Dictionary[String, String] = {
	"title":   "res://scenes/title.tscn",
	"play":    "res://scenes/play.tscn",
	"results": "res://scenes/results.tscn",
}


func reset_run() -> void:
	score = 0
	lines = 0
	level = START_LEVEL
	pieces_placed = 0


## Adds clear-line score and updates level if line thresholds crossed.
## Returns the score delta so the play scene can show a popup.
func add_lines_cleared(count: int) -> int:
	if count <= 0:
		return 0
	var base: int = 0
	match count:
		1: base = SCORE_SINGLE
		2: base = SCORE_DOUBLE
		3: base = SCORE_TRIPLE
		_: base = SCORE_TETRIS  # 4+ -> tetris bonus
	var delta: int = base * level
	score += delta
	lines += count
	level = clampi(START_LEVEL + lines / LINES_PER_LEVEL, START_LEVEL, MAX_LEVEL)
	return delta


func add_hard_drop(cells: int) -> int:
	var delta: int = SCORE_HARD_DROP_PER_CELL * maxi(0, cells)
	score += delta
	return delta


func add_soft_drop(cells: int) -> int:
	var delta: int = SCORE_SOFT_DROP_PER_CELL * maxi(0, cells)
	score += delta
	return delta


## Gravity in seconds per row at the current level.
func gravity_seconds() -> float:
	return current_gravity_for_level(level)


func current_gravity_for_level(lv: int) -> float:
	return maxf(GRAVITY_MIN, GRAVITY_BASE - float(lv - 1) * GRAVITY_STEP)


## Returns true if this run beats the previous best score.
func register_clear() -> bool:
	var is_new_best: bool = score > best_score
	if score > best_score:
		best_score = score
	if lines > best_lines:
		best_lines = lines
	if level > best_level:
		best_level = level
	if is_new_best:
		save_to_file()
	return is_new_best


func goto_level(key: String) -> void:
	if not LEVEL_PATHS.has(key):
		push_warning("goto_level: unknown key '%s'" % key)
		return
	if test_mode:
		_last_goto_target = key
		return
	get_tree().change_scene_to_file(LEVEL_PATHS[key])


func save_to_file() -> void:
	if test_mode:
		return
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("game", "best_score", best_score)
	cfg.set_value("game", "best_lines", best_lines)
	cfg.set_value("game", "best_level", best_level)
	cfg.save(SAVE_PATH)


func load_from_file() -> void:
	if test_mode:
		return
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	best_score = int(cfg.get_value("game", "best_score", 0))
	best_lines = int(cfg.get_value("game", "best_lines", 0))
	best_level = int(cfg.get_value("game", "best_level", START_LEVEL))
