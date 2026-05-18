## VOLTRIS — 10x20 grid that stores locked cells.
##
## Stores a piece type at each filled cell (0-6) or -1 if empty. Provides
## collision tests, piece locking, line clearing, and game-over detection.
class_name Playfield

const WIDTH: int = 10
const HEIGHT: int = 20
const EMPTY: int = -1

var _grid: Array = []


func _init() -> void:
	clear()


func clear() -> void:
	_grid.clear()
	for y in HEIGHT:
		_grid.append(_make_empty_row())


## Returns the piece type at cell, or EMPTY (-1) if empty / out-of-bounds.
func get_cell(x: int, y: int) -> int:
	if x < 0 or x >= WIDTH or y < 0 or y >= HEIGHT:
		return EMPTY
	return _grid[y][x]


## Treats out-of-bounds as occupied so collision queries are safe.
func is_blocked(x: int, y: int) -> bool:
	if x < 0 or x >= WIDTH:
		return true
	if y >= HEIGHT:
		return true
	if y < 0:
		return false  # spawn area above visible field is allowed
	return _grid[y][x] != EMPTY


## True if the piece can occupy these cells (in playfield space).
func can_fit(cells: Array) -> bool:
	for c in cells:
		if is_blocked(c.x, c.y):
			return false
	return true


## Stamps the piece's cells into the grid. Returns false if any cell was
## out of bounds (which means game over for that lock).
func lock_cells(cells: Array, piece_type: int) -> bool:
	var fully_in_bounds: bool = true
	for c in cells:
		if c.y < 0 or c.y >= HEIGHT or c.x < 0 or c.x >= WIDTH:
			fully_in_bounds = false
			continue
		_grid[c.y][c.x] = piece_type
	return fully_in_bounds


## Returns the row indices that are currently full (top-down order).
func find_full_rows() -> Array:
	var result: Array = []
	for y in HEIGHT:
		if _row_is_full(y):
			result.append(y)
	return result


## Removes the given rows and inserts empty rows at the top. Returns the
## number of rows cleared.
func clear_rows(rows: Array) -> int:
	if rows.is_empty():
		return 0
	# Remove bottom-up so earlier-indexed rows aren't shifted before removal.
	var sorted: Array = rows.duplicate()
	sorted.sort()
	sorted.reverse()
	for y in sorted:
		_grid.remove_at(y)
	for i in rows.size():
		_grid.insert(0, _make_empty_row())
	return rows.size()


## Returns true if any cell of `cells` is in the top hidden rows (y < 0)
## OR if the spawn position itself is blocked — both are game-over signals.
func is_top_out(cells: Array) -> bool:
	for c in cells:
		if c.y < 0:
			return false  # above field is allowed initially
		if is_blocked(c.x, c.y):
			return true
	return false


func _row_is_full(y: int) -> bool:
	for x in WIDTH:
		if _grid[y][x] == EMPTY:
			return false
	return true


func _make_empty_row() -> Array:
	var row: Array = []
	for x in WIDTH:
		row.append(EMPTY)
	return row
