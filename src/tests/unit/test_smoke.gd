## VOLTRIS — smoke test. Ensures autoloads + core classes are sane.
extends GutTest


func test_game_autoload_exists() -> void:
	assert_not_null(Game)
	assert_true(Game.has_method("add_lines_cleared"))


func test_music_autoload_has_tracks() -> void:
	assert_true(Music.get_track_loop_duration("title") > 0.0)
	assert_true(Music.get_track_loop_duration("play") > 0.0)
	assert_true(Music.get_track_loop_duration("results") > 0.0)


func test_playfield_dimensions() -> void:
	assert_eq(Playfield.WIDTH, 10)
	assert_eq(Playfield.HEIGHT, 20)


func test_seven_piece_types_exist() -> void:
	assert_eq(Piece.TYPE_COUNT, 7)
	assert_eq(Piece.SHAPES.size(), 7)
	assert_eq(Piece.COLORS.size(), 7)
	assert_eq(Piece.TYPE_NAMES.size(), 7)
