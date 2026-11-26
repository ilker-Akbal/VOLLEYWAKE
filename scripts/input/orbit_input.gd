class_name OrbitInput
extends RefCounted

enum Action { NONE, HOLD, MOVE, RELEASE, CANCEL }
const FREE := -2
const MOUSE := -1
var owner: int = FREE

func reset() -> void:
	owner = FREE

func read(event: InputEvent) -> Action:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return Action.NONE
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.canceled:
			if owner != touch.index: return Action.NONE
			reset()
			return Action.CANCEL
		return _button(touch.index, touch.pressed)
	if event is InputEventScreenDrag:
		return Action.MOVE if owner == (event as InputEventScreenDrag).index else Action.NONE
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.canceled and owner == MOUSE:
				reset()
				return Action.CANCEL
			return _button(MOUSE, button.pressed)
	if event is InputEventMouseMotion and owner == MOUSE:
		return Action.MOVE
	return Action.NONE

func _button(id: int, down: bool) -> Action:
	if down and owner == FREE:
		owner = id
		return Action.HOLD
	if not down and owner == id:
		reset()
		return Action.RELEASE
	return Action.NONE

static func point(event: InputEvent) -> Vector2:
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).position
	if event is InputEventScreenDrag:
		return (event as InputEventScreenDrag).position
	if event is InputEventMouse:
		return (event as InputEventMouse).position
	return Vector2.ZERO
