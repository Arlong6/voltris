## VOLTRIS — Piece (tetromino) tests.
extends GutTest


func test_all_pieces_have_4_cells_in_every_rotation() -> void:
	for t in Piece.TYPE_COUNT:
		for r in 4:
			assert_eq(Piece.SHAPES[t][r].size(), 4,
				"piece %s rotation %d should have 4 cells"
				% [Piece.TYPE_NAMES[t], r])


func test_o_piece_identical_across_rotations() -> void:
	for r in 4:
		assert_eq(Piece.SHAPES[Piece.TYPE_O][r],
			Piece.SHAPES[Piece.TYPE_O][0],
			"O piece must be identical in all 4 rotations")


func test_piece_apply_moves_position() -> void:
	var p: Piece = Piece.new(Piece.TYPE_T, 3, 0)
	p.apply(1, 2, 0)
	assert_eq(p.x, 4)
	assert_eq(p.y, 2)
	assert_eq(p.rotation, 0)


func test_piece_apply_rotates_with_wrap() -> void:
	var p: Piece = Piece.new(Piece.TYPE_T)
	p.apply(0, 0, 1)
	assert_eq(p.rotation, 1)
	p.apply(0, 0, 1)
	p.apply(0, 0, 1)
	p.apply(0, 0, 1)
	assert_eq(p.rotation, 0, "4 rotations should wrap back to 0")


func test_piece_cells_after_does_not_mutate() -> void:
	var p: Piece = Piece.new(Piece.TYPE_J, 3, 0)
	var original_x: int = p.x
	var original_y: int = p.y
	var original_rot: int = p.rotation
	p.cells_after(2, 3, 1)
	assert_eq(p.x, original_x)
	assert_eq(p.y, original_y)
	assert_eq(p.rotation, original_rot)


func test_piece_cells_returns_absolute_positions() -> void:
	var p: Piece = Piece.new(Piece.TYPE_O, 4, 5)
	var cells: Array = p.cells()
	# O piece shape is (1,0)(2,0)(1,1)(2,1); offset by (4,5)
	assert_true(Vector2i(5, 5) in cells)
	assert_true(Vector2i(6, 5) in cells)
	assert_true(Vector2i(5, 6) in cells)
	assert_true(Vector2i(6, 6) in cells)


func test_each_piece_has_distinct_color() -> void:
	var seen: Array[Color] = []
	for t in Piece.TYPE_COUNT:
		var c: Color = Piece.COLORS[t]
		assert_false(c in seen,
			"colors must be distinct; %s duplicates" % Piece.TYPE_NAMES[t])
		seen.append(c)
