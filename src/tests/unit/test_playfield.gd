## VOLTRIS — Playfield grid tests.
extends GutTest


var _field: Playfield


func before_each() -> void:
	_field = Playfield.new()


func test_new_playfield_is_empty() -> void:
	for y in Playfield.HEIGHT:
		for x in Playfield.WIDTH:
			assert_eq(_field.get_cell(x, y), Playfield.EMPTY,
				"new playfield cell (%d,%d) should be empty" % [x, y])


func test_out_of_bounds_is_blocked() -> void:
	assert_true(_field.is_blocked(-1, 0),  "left edge blocks")
	assert_true(_field.is_blocked(Playfield.WIDTH, 0), "right edge blocks")
	assert_true(_field.is_blocked(0, Playfield.HEIGHT), "bottom edge blocks")
	assert_false(_field.is_blocked(0, -1),
		"above the field is NOT blocked (spawn area)")


func test_can_fit_open_cells() -> void:
	var cells: Array = [
		Vector2i(4, 0), Vector2i(5, 0), Vector2i(4, 1), Vector2i(5, 1)]
	assert_true(_field.can_fit(cells))


func test_can_fit_rejects_occupied() -> void:
	_field.lock_cells([Vector2i(4, 5)], 0)
	assert_false(_field.can_fit([Vector2i(4, 5)]))


func test_lock_cells_marks_grid() -> void:
	_field.lock_cells([Vector2i(0, 0), Vector2i(9, 19)], Piece.TYPE_T)
	assert_eq(_field.get_cell(0, 0), Piece.TYPE_T)
	assert_eq(_field.get_cell(9, 19), Piece.TYPE_T)


func test_find_full_rows_returns_empty_when_none() -> void:
	assert_eq(_field.find_full_rows().size(), 0)


func test_find_full_rows_detects_full() -> void:
	# Fill the bottom row.
	for x in Playfield.WIDTH:
		_field.lock_cells([Vector2i(x, 19)], 0)
	var full: Array = _field.find_full_rows()
	assert_eq(full.size(), 1)
	assert_eq(int(full[0]), 19)


func test_clear_rows_removes_and_drops_above() -> void:
	# Fill row 19 fully and place a single block at (3, 18).
	for x in Playfield.WIDTH:
		_field.lock_cells([Vector2i(x, 19)], 0)
	_field.lock_cells([Vector2i(3, 18)], Piece.TYPE_T)
	var cleared: int = _field.clear_rows([19])
	assert_eq(cleared, 1)
	# Block that was at (3, 18) should now be at (3, 19).
	assert_eq(_field.get_cell(3, 19), Piece.TYPE_T,
		"block above cleared row should fall by 1")
	# (3, 18) should now be empty.
	assert_eq(_field.get_cell(3, 18), Playfield.EMPTY)


func test_clear_rows_handles_tetris() -> void:
	# Fill rows 16-19 fully.
	for y in [16, 17, 18, 19]:
		for x in Playfield.WIDTH:
			_field.lock_cells([Vector2i(x, y)], 0)
	var cleared: int = _field.clear_rows([16, 17, 18, 19])
	assert_eq(cleared, 4, "tetris clears 4 rows")
	# Whole field should be empty now.
	for y in Playfield.HEIGHT:
		for x in Playfield.WIDTH:
			assert_eq(_field.get_cell(x, y), Playfield.EMPTY,
				"after tetris clear, cell (%d,%d) should be empty" % [x, y])


func test_clear_rows_preserves_blocks_below_cleared() -> void:
	# Block at (5, 19), cleared row at 15 (only 15 cleared).
	for x in Playfield.WIDTH:
		_field.lock_cells([Vector2i(x, 15)], 0)
	_field.lock_cells([Vector2i(5, 19)], Piece.TYPE_J)
	_field.clear_rows([15])
	# (5, 19) was below row 15 — should NOT move.
	assert_eq(_field.get_cell(5, 19), Piece.TYPE_J,
		"blocks below the cleared row stay put")


func test_clear_resets_grid() -> void:
	_field.lock_cells([Vector2i(5, 5)], Piece.TYPE_S)
	_field.clear()
	assert_eq(_field.get_cell(5, 5), Playfield.EMPTY)
