class_name RoundKey
extends Control
## A round button at the edge of the screen in the style of the kit: a dark outline, a ring in a colour, a face that
## sinks under a finger, a big picture and a small word. It is painted anew only when it looks different; growing and
## fading cost nothing. Fingers are handled by TouchControls.

const LINE := Color(0.27, 0.13, 0.10)
const FACE := Color(0.08, 0.31, 0.36)
const CREAM := Color(1.0, 0.96, 0.84)

var badge := "" ## a small picture at its lower right
var _r := 60.0 ## as big as it is painted
var _look := [] ## ring, picture, word, how much there is to do with it, sunk, face


func _init(radius: float) -> void:
	_r = radius
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## c: its middle, r: how big it is now. on: 0 to 1, how much there is to do with it; without anything it is dim.
func put(c: Vector2, r: float, ring: Color, pic: String, word := "", on := 1.0, sunk := false, face := FACE) -> void:
	visible = true
	position = c
	scale = Vector2.ONE * (r / _r)
	var look := [ring, pic, word, snappedf(on, 0.125), sunk, face]
	if look != _look:
		_look = look
		queue_redraw()


func _draw() -> void:
	if _look.is_empty():
		return
	paint(self, Vector2.ZERO, _r, _look[0], _look[1], _look[2], _look[3], _look[4], _look[5])
	if badge != "":
		PicRow.badge(self, badge, Vector2(_r, _r) * 0.69, _r * 0.76)


# --- For drawing one into something else ----------------------------------------------------------

## The layers in assets/ui/keys.svg. All of them are one picture, so a whole button is one step for the phone.
enum { BASE, RING, INNER, TOP, PRESSED, GLEAM, CROSS, DISC, PAD }
const CELL := 280.0
static var _sheet: Texture2D


static func layer(ci: CanvasItem, n: int, c: Vector2, r: float, col := Color.WHITE) -> void:
	if _sheet == null:
		_sheet = load("res://assets/ui/keys.svg")
	var v := Vector2(r, r) * (70.0 / 60.0)
	ci.draw_texture_rect_region(_sheet, Rect2(c - v, v * 2.0), Rect2(n % 3 * CELL, n / 3 * CELL, CELL, CELL), col)


static func body(ci: CanvasItem, c: Vector2, r: float, ring: Color, on := 1.0, sunk := false, face := FACE) -> void:
	var a := lerpf(0.42, 1.0, on)
	layer(ci, BASE, c, r, Color(1, 1, 1, a))
	layer(ci, RING, c, r, Color(ring, a))
	layer(ci, INNER, c, r, Color(1, 1, 1, a))
	layer(ci, PRESSED if sunk else TOP, c, r, Color(face, a))
	if not sunk:
		layer(ci, GLEAM, c, r, Color(1, 1, 1, a))


static func paint(ci: CanvasItem, c: Vector2, r: float, ring: Color, pic: String, word := "", on := 1.0, sunk := false, face := FACE) -> void:
	body(ci, c, r, ring, on, sunk, face)
	var a := lerpf(0.5, 1.0, on)
	var down := r * 0.04 if sunk else 0.0
	if pic == "":
		return
	if word == "":
		Icons.draw(ci, pic, c + Vector2(0, down - r * 0.02), r * 1.06, Color(1, 1, 1, a))
		return
	Icons.draw(ci, pic, c + Vector2(0, down - r * 0.17), r * 0.98, Color(1, 1, 1, a))
	UI.write(ci, word, Rect2(c + Vector2(-r * 0.55, r * 0.33 + down), Vector2(r * 1.10, r * 0.36)), int(r * 0.25), Color(CREAM, a), Color(0, 0, 0, 0.5 * a))


## A plain round spot.
static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void: layer(ci, DISC, c, r, col)


## The sign for "tap to close".
static func cross(ci: CanvasItem, c: Vector2, r: float, fill: Color, a := 1.0) -> void:
	disc(ci, c, r * 1.12, Color(fill.darkened(0.55), a))
	disc(ci, c, r * 0.94, Color(fill, a))
	layer(ci, CROSS, c, r, Color(CREAM, a))


## A ring that runs outwards: look here.
static func wave(ci: CanvasItem, c: Vector2, r: float, col: Color, k: float) -> void:
	ci.draw_arc(c, r + 26.0 * (1.0 - k), 0, TAU, 56, Color(col, k * 0.85), 4.5, true)
