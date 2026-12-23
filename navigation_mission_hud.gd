extends CanvasLayer

signal active_destination_changed(destination_id: String)
signal delivery_progress_changed(completed_count: int, total_count: int)
signal all_deliveries_completed

# Provisional mapping from the current game concept. Confirm with the group.
const MISSIONS: Array[Dictionary] = [
	{"id": "longhouse_1", "destination": "Longhouse 1", "package": "Medicine"},
	{"id": "longhouse_2", "destination": "Longhouse 2", "package": "Food"},
	{"id": "longhouse_3", "destination": "Longhouse 3", "package": "Supplies"},
]

const LEVEL_NAMES: Dictionary = {
	1: "LOW WATER",
	2: "HIGH WATER",
	3: "STORM",
}

var active_index: int = 0
var current_level: int = 1

@onready var objective_label: Label = $Overlay/ObjectivePanel/ObjectiveLabel
@onready var hearts_label: Label = $Overlay/TopBar/HeartsLabel
@onready var fuel_bar: ProgressBar = $Overlay/TopBar/FuelBar
@onready var progress_label: Label = $Overlay/TopBar/ProgressLabel
@onready var level_label: Label = $Overlay/TopBar/LevelLabel
@onready var mission_panel: Panel = $Overlay/MissionPanel
@onready var route_map_modal: Control = $Overlay/RouteMapModal
@onready var mini_map: Control = $Overlay/MiniMapPanel/RiverMapRect
@onready var big_map: Control = $Overlay/RouteMapModal/MapFrame/BigMapRect
@onready var task_checks: Array[CheckBox] = [
	$Overlay/MissionPanel/MissionList/Longhouse1Task,
	$Overlay/MissionPanel/MissionList/Longhouse2Task,
	$Overlay/MissionPanel/MissionList/Longhouse3Task,
]


func _ready() -> void:
	_refresh_display()
	_emit_active_destination()


func get_active_destination_id() -> String:
	if active_index >= MISSIONS.size():
		return ""
	return str(MISSIONS[active_index]["id"])


func get_progress() -> Vector2i:
	return Vector2i(mini(active_index, MISSIONS.size()), MISSIONS.size())


func set_level(level_number: int) -> void:
	current_level = clampi(level_number, 1, 3)
	active_index = 0
	mission_panel.hide()
	_refresh_display()
	delivery_progress_changed.emit(0, MISSIONS.size())
	_emit_active_destination()


func set_hearts(current: int, maximum: int = 3) -> void:
	var safe_maximum := maxi(maximum, 0)
	var safe_current := clampi(current, 0, safe_maximum)
	var hearts_text := ""
	for index in range(safe_maximum):
		if index > 0:
			hearts_text += " "
		hearts_text += "♥" if index < safe_current else "♡"
	hearts_label.text = hearts_text


func set_fuel_percent(percent: float) -> void:
	fuel_bar.value = clampf(percent, 0.0, 100.0)


func complete_delivery(destination_id: String) -> bool:
	# Call after the boat reaches the active dock and the player presses Deliver.
	if active_index >= MISSIONS.size() or destination_id != get_active_destination_id():
		return false

	active_index += 1
	_refresh_display()
	delivery_progress_changed.emit(mini(active_index, MISSIONS.size()), MISSIONS.size())

	if active_index >= MISSIONS.size():
		all_deliveries_completed.emit()
	else:
		_emit_active_destination()
	return true


func reset_progress() -> void:
	active_index = 0
	_refresh_display()
	delivery_progress_changed.emit(0, MISSIONS.size())
	_emit_active_destination()


func set_boat_map_position(normalized_position: Vector2) -> void:
	# World integration should convert the boat's GameWorld position to 0..1.
	mini_map.set_boat_position(normalized_position)
	big_map.set_boat_position(normalized_position)


func _refresh_display() -> void:
	var level_name: String = str(LEVEL_NAMES.get(current_level, "LOW WATER"))
	level_label.text = "LEVEL %d — %s" % [current_level, level_name]
	var completed: int = mini(active_index, MISSIONS.size())
	progress_label.text = "DELIVERIES  %d/3" % completed
	for index in range(task_checks.size()):
		task_checks[index].button_pressed = index < completed

	if completed >= MISSIONS.size():
		objective_label.text = "All deliveries complete!"
	else:
		var mission: Dictionary = MISSIONS[active_index]
		objective_label.text = "Deliver %s to %s" % [mission["package"], mission["destination"]]

	var delivered_ids: Array[String] = []
	for index in range(completed):
		delivered_ids.append(str(MISSIONS[index]["id"]))
	mini_map.set_mission_markers(get_active_destination_id(), delivered_ids)
	big_map.set_mission_markers(get_active_destination_id(), delivered_ids)


func _emit_active_destination() -> void:
	var destination_id: String = get_active_destination_id()
	if not destination_id.is_empty():
		active_destination_changed.emit(destination_id)


func _on_toggle_mission_pressed() -> void:
	mission_panel.visible = not mission_panel.visible


func _on_toggle_map_pressed() -> void:
	route_map_modal.visible = not route_map_modal.visible


func _on_expand_map_pressed() -> void:
	route_map_modal.visible = true


func _on_close_map_pressed() -> void:
	route_map_modal.visible = false
