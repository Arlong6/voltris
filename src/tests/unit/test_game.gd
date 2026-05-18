## VOLTRIS — Game autoload tests.
extends GutTest


func before_each() -> void:
	Game.test_mode = true
	Game.reset_run()
	Game.best_score = 0
	Game.best_lines = 0
	Game.best_level = Game.START_LEVEL
	Game._last_goto_target = ""


func after_each() -> void:
	Game.test_mode = false


func test_reset_run_zeroes_state() -> void:
	Game.score = 9999
	Game.lines = 50
	Game.level = 10
	Game.pieces_placed = 99
	Game.reset_run()
	assert_eq(Game.score, 0)
	assert_eq(Game.lines, 0)
	assert_eq(Game.level, Game.START_LEVEL)
	assert_eq(Game.pieces_placed, 0)


func test_single_line_scores_100_x_level() -> void:
	Game.level = 1
	var delta: int = Game.add_lines_cleared(1)
	assert_eq(delta, 100)
	assert_eq(Game.score, 100)
	assert_eq(Game.lines, 1)


func test_tetris_clear_scores_800_x_level() -> void:
	Game.level = 3
	var delta: int = Game.add_lines_cleared(4)
	assert_eq(delta, Game.SCORE_TETRIS * 3,
		"tetris (4 lines) at level 3 = 800 * 3 = 2400")


func test_level_increments_every_10_lines() -> void:
	Game.add_lines_cleared(4)
	Game.add_lines_cleared(4)
	Game.add_lines_cleared(2)
	# 10 total lines → level 2
	assert_eq(Game.lines, 10)
	assert_eq(Game.level, 2)


func test_level_caps_at_max_level() -> void:
	for i in 30:
		Game.add_lines_cleared(4)
	# 120 lines → would be level 13 if uncapped, but capped at MAX_LEVEL.
	assert_lte(Game.level, Game.MAX_LEVEL)


func test_gravity_decreases_with_level() -> void:
	var g1: float = Game.current_gravity_for_level(1)
	var g5: float = Game.current_gravity_for_level(5)
	var g15: float = Game.current_gravity_for_level(15)
	assert_gt(g1, g5, "higher level should fall faster")
	assert_gt(g5, g15)
	assert_gte(g15, Game.GRAVITY_MIN, "gravity must clamp to GRAVITY_MIN")


func test_hard_drop_score_uses_2_per_cell() -> void:
	Game.add_hard_drop(5)
	assert_eq(Game.score, 10)


func test_soft_drop_score_uses_1_per_cell() -> void:
	Game.add_soft_drop(5)
	assert_eq(Game.score, 5)


func test_register_clear_updates_best_when_higher() -> void:
	Game.score = 5000
	Game.lines = 12
	var new_best: bool = Game.register_clear()
	assert_true(new_best)
	assert_eq(Game.best_score, 5000)
	assert_eq(Game.best_lines, 12)


func test_register_clear_does_not_overwrite_lower() -> void:
	Game.best_score = 10000
	Game.score = 2000
	var new_best: bool = Game.register_clear()
	assert_false(new_best)
	assert_eq(Game.best_score, 10000, "best score must not regress")


func test_goto_level_in_test_mode_records_target() -> void:
	Game.goto_level("play")
	assert_eq(Game._last_goto_target, "play")


func test_goto_level_unknown_target_warns() -> void:
	# Should not crash on unknown target.
	Game.goto_level("nonexistent")
	assert_eq(Game._last_goto_target, "")
