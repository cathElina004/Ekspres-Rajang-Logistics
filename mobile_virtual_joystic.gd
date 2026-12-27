
extends Control

const JOYSTICK_SIZE := Vector2(84, 84)
const BASE_RADIUS := 34.0
const KNOB_RADIUS := 15.0
const MAX_DISTANCE := 20.0
const DEADZONE := 0.18

var center := Vector2.ZERO
var knob_position := Vector2.ZERO
var active_touch := -1
var mouse_dragging := false


func _ready() -> void:
	size = JOYSTICK_SIZE
	custom_minimum_size = JOYSTICK_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP

	if get_parent() is CanvasLayer:
		get_parent().layer = 10

	_update_layout()
	get_viewport().size_changed.connect(_update_layout)


func _update_layout() -> void:
	var viewport_size := get_viewport_rect().size

	size = JOYSTICK_SIZE
	position = Vector2(
		viewport_size.x * 0.02,
		viewport_size.y * 0.58
	)

	center = JOYSTICK_SIZE / 2.0
	knob_position = center
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and active_touch == -1:
			active_touch = event.index
			_move_stick(event.position)
			accept_event()
		elif not event.pressed and event.index == active_touch:
			active_touch = -1
			_reset_stick()
			accept_event()

	elif event is InputEventScreenDrag:
		if event.index == active_touch:
			_move_stick(event.position)
			accept_event()

	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_dragging = true
				_move_stick(event.position)
				accept_event()
			elif mouse_dragging:
				mouse_dragging = false
				_reset_stick()
				accept_event()

	elif event is InputEventMouseMotion and mouse_dragging:
		_move_stick(event.position)
		accept_event()


func _move_stick(touch_position: Vector2) -> void:
	var offset := touch_position - center

	if offset.length() > MAX_DISTANCE:
		offset = offset.normalized() * MAX_DISTANCE

	knob_position = center + offset

	var input_vector := offset / MAX_DISTANCE

	if input_vector.length() < DEADZONE:
		input_vector = Vector2.ZERO

	_apply_input(input_vector)
	queue_redraw()


func _apply_input(value: Vector2) -> void:
	_set_action("boat_left", maxf(-value.x, 0.0))
	_set_action("boat_right", maxf(value.x, 0.0))
	_set_action("boat_forward", maxf(-value.y, 0.0))
	_set_action("boat_reverse", maxf(value.y, 0.0))


func _set_action(action: StringName, strength: float) -> void:
	if strength > 0.05:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _reset_stick() -> void:
	knob_position = center
	_apply_input(Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	draw_circle(
		center,
		BASE_RADIUS,
		Color(0.05, 0.08, 0.12, 0.42)
	)

	draw_arc(
		center,
		BASE_RADIUS,
		0.0,
		TAU,
		64,
		Color(0.8, 0.9, 1.0, 0.65),
		2.0
	)

	draw_circle(
		knob_position,
		KNOB_RADIUS,
		Color(0.35, 0.65, 0.95, 0.85)
	)

	draw_arc(
		knob_position,
		KNOB_RADIUS,
		0.0,
		TAU,
		48,
		Color(1, 1, 1, 0.8),
		2.0
	)


func _exit_tree() -> void:
	_apply_input(Vector2.ZERO)
