## VOLTRIS — tetromino piece data + helpers.
##
## Each piece type has 4 rotation states (O is identical in all). Cells are
## stored as Vector2i offsets relative to the piece's 4x4 bounding box.
class_name Piece

const TYPE_I: int = 0
const TYPE_O: int = 1
const TYPE_T: int = 2
const TYPE_S: int = 3
const TYPE_Z: int = 4
const TYPE_J: int = 5
const TYPE_L: int = 6
const TYPE_COUNT: int = 7

# Colors picked to match VOLTRIS purple/cyan/yellow palette where it makes
# sense. S/Z/J/L keep recognizable Tetris hues so players can read pieces.
const COLORS: Array[Color] = [
	Color("#5AF0FF"),  # I — bright cyan
	Color("#FFD24A"),  # O — bright yellow
	Color("#C060FF"),  # T — bright purple (signature)
	Color("#66FF88"),  # S — green
	Color("#FF66AA"),  # Z — pink
	Color("#6699FF"),  # J — blue
	Color("#FF9B3B"),  # L — orange
]

const TYPE_NAMES: Array[String] = ["I", "O", "T", "S", "Z", "J", "L"]

# SHAPES[type][rotation] = Array[Vector2i] of 4 cell offsets.
# All pieces fit in a 4x4 bounding box.
const SHAPES: Array = [
	# I — long bar
	[
		[Vector2i(0,1), Vector2i(1,1), Vector2i(2,1), Vector2i(3,1)],
		[Vector2i(2,0), Vector2i(2,1), Vector2i(2,2), Vector2i(2,3)],
		[Vector2i(0,2), Vector2i(1,2), Vector2i(2,2), Vector2i(3,2)],
		[Vector2i(1,0), Vector2i(1,1), Vector2i(1,2), Vector2i(1,3)],
	],
	# O — square (identical in all rotations)
	[
		[Vector2i(1,0), Vector2i(2,0), Vector2i(1,1), Vector2i(2,1)],
		[Vector2i(1,0), Vector2i(2,0), Vector2i(1,1), Vector2i(2,1)],
		[Vector2i(1,0), Vector2i(2,0), Vector2i(1,1), Vector2i(2,1)],
		[Vector2i(1,0), Vector2i(2,0), Vector2i(1,1), Vector2i(2,1)],
	],
	# T
	[
		[Vector2i(1,0), Vector2i(0,1), Vector2i(1,1), Vector2i(2,1)],
		[Vector2i(1,0), Vector2i(1,1), Vector2i(2,1), Vector2i(1,2)],
		[Vector2i(0,1), Vector2i(1,1), Vector2i(2,1), Vector2i(1,2)],
		[Vector2i(1,0), Vector2i(0,1), Vector2i(1,1), Vector2i(1,2)],
	],
	# S
	[
		[Vector2i(1,0), Vector2i(2,0), Vector2i(0,1), Vector2i(1,1)],
		[Vector2i(1,0), Vector2i(1,1), Vector2i(2,1), Vector2i(2,2)],
		[Vector2i(1,1), Vector2i(2,1), Vector2i(0,2), Vector2i(1,2)],
		[Vector2i(0,0), Vector2i(0,1), Vector2i(1,1), Vector2i(1,2)],
	],
	# Z
	[
		[Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(2,1)],
		[Vector2i(2,0), Vector2i(1,1), Vector2i(2,1), Vector2i(1,2)],
		[Vector2i(0,1), Vector2i(1,1), Vector2i(1,2), Vector2i(2,2)],
		[Vector2i(1,0), Vector2i(0,1), Vector2i(1,1), Vector2i(0,2)],
	],
	# J
	[
		[Vector2i(0,0), Vector2i(0,1), Vector2i(1,1), Vector2i(2,1)],
		[Vector2i(1,0), Vector2i(2,0), Vector2i(1,1), Vector2i(1,2)],
		[Vector2i(0,1), Vector2i(1,1), Vector2i(2,1), Vector2i(2,2)],
		[Vector2i(1,0), Vector2i(1,1), Vector2i(0,2), Vector2i(1,2)],
	],
	# L
	[
		[Vector2i(2,0), Vector2i(0,1), Vector2i(1,1), Vector2i(2,1)],
		[Vector2i(1,0), Vector2i(1,1), Vector2i(1,2), Vector2i(2,2)],
		[Vector2i(0,1), Vector2i(1,1), Vector2i(2,1), Vector2i(0,2)],
		[Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(1,2)],
	],
]


var type: int
var rotation: int
var x: int  # column of top-left of bounding box on the playfield
var y: int  # row of top-left of bounding box on the playfield


func _init(piece_type: int, spawn_x: int = 3, spawn_y: int = -1) -> void:
	type = piece_type
	rotation = 0
	x = spawn_x
	y = spawn_y


## Returns the absolute grid positions of this piece's 4 cells.
func cells() -> Array:
	var result: Array = []
	for cell in SHAPES[type][rotation]:
		result.append(Vector2i(x + cell.x, y + cell.y))
	return result


## Returns the absolute cells the piece would occupy if shifted (dx, dy)
## and rotated by dr (modulo 4), without mutating the piece.
func cells_after(dx: int, dy: int, dr: int) -> Array:
	var new_rot: int = ((rotation + dr) % 4 + 4) % 4
	var result: Array = []
	for cell in SHAPES[type][new_rot]:
		result.append(Vector2i(x + cell.x + dx, y + cell.y + dy))
	return result


## Mutates the piece: shifts and rotates in place.
func apply(dx: int, dy: int, dr: int) -> void:
	x += dx
	y += dy
	rotation = ((rotation + dr) % 4 + 4) % 4


func color() -> Color:
	return COLORS[type]


func name() -> String:
	return TYPE_NAMES[type]
