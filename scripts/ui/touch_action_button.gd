class_name TouchActionButton
extends Control

## Multi-touch circular superhero action button supporting simultaneous press/hold/release.

signal pressed
signal released

@export var label_text: String = "ACT"
@export var accent_color: Color = Color(0.2, 0.88, 1.0)
@export var hold_mode: bool = false

var is_down: bool = false
var _touch_index: int = -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event as InputEventScreenTouch
		if te.pressed and _touch_index == -1:
			_touch_index = te.index
			is_down = true
			pressed.emit()
			queue_redraw()
			accept_event()
		elif not te.pressed and te.index == _touch_index:
			_touch_index = -1
			is_down = false
			released.emit()
			queue_redraw()
			accept_event()

func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.46
	var bg: Color = Color(accent_color.r, accent_color.g, accent_color.b, 0.55 if is_down else 0.24)
	draw_circle(c, r, bg)
	draw_arc(c, r, 0.0, TAU, 32, accent_color if not is_down else Color(1, 1, 1), 3.0)
	var font: Font = ThemeDB.fallback_font
	var fsize: int = maxi(12, int(r * 0.34))
	var ts: Vector2 = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
	draw_string(font, Vector2(c.x - ts.x * 0.5, c.y + fsize * 0.34), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.96, 0.99, 1.0))
