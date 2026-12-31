class_name VirtualJoystick
extends Control

## Responsive multi-touch virtual joystick for Android.
## Tracks a single finger index cleanly so simultaneous jumping, swinging, and camera panning never conflict.

signal joystick_changed(value: Vector2)

@export var max_radius: float = 68.0
@export var deadzone: float = 0.14

var value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _base_center: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_base_center = size * 0.5

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_base_center = size * 0.5
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event as InputEventScreenTouch
		if te.pressed and _touch_index == -1:
			_touch_index = te.index
			_update_knob(te.position)
			accept_event()
		elif not te.pressed and te.index == _touch_index:
			_release()
			accept_event()
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event as InputEventScreenDrag
		if de.index == _touch_index:
			_update_knob(de.position)
			accept_event()

func _update_knob(local_pos: Vector2) -> void:
	var delta: Vector2 = local_pos - _base_center
	var dist: float = delta.length()
	if dist > max_radius:
		delta = delta.normalized() * max_radius
	_knob_offset = delta
	var raw: Vector2 = delta / maxf(max_radius, 1.0)
	if raw.length() < deadzone:
		value = Vector2.ZERO
	else:
		value = raw
	joystick_changed.emit(value)
	queue_redraw()

func _release() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	value = Vector2.ZERO
	joystick_changed.emit(value)
	queue_redraw()

func _draw() -> void:
	var c: Vector2 = _base_center
	var ring_r: float = minf(max_radius, minf(size.x, size.y) * 0.45)
	draw_circle(c, ring_r, Color(0.06, 0.1, 0.18, 0.48))
	draw_arc(c, ring_r, 0.0, TAU, 36, Color(0.28, 0.9, 1.0, 0.65), 3.0)
	draw_circle(c + _knob_offset, ring_r * 0.4, Color(0.24, 0.88, 1.0, 0.78))
	draw_arc(c + _knob_offset, ring_r * 0.4, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.85), 2.0)
