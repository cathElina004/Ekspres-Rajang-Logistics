extends CanvasLayer

signal active_destination_changed(destination_id: String)
signal delivery_progress_changed(completed_count: int, total_count: int)
signal all_deliveries_completed
signal level_completed(level_number: int)
signal next_level_requested(level_number: int)
signal refuel_requested

const DEFAULT_MISSIONS: Array[Dictionary] = [
	{"id": "longhouse_1", "destination": "Sarikei", "package": "Medicine", "map_position": Vector2(0.57, 0.72)},
	{"id": "longhouse_2", "destination": "Bintangor", "package": "Food", "map_position": Vector2(0.68, 0.49)},
	{"id": "longhouse_3", "destination": "Sibu", "package": "Supplies", "map_position": Vector2(0.89, 0.34)},
]
const LEVEL_NAMES: Dictionary = {1: "LOW WATER", 2: "HIGH WATER", 3: "STORM"}

var active_index: int = 0
var current_level: int = 1
var missions: Array[Dictionary] = DEFAULT_MISSIONS.duplicate(true)
var level_names: Dictionary = LEVEL_NAMES.duplicate(true)
var tracked_boat: Node2D
var tracked_world_bounds: Rect2 = Rect2()
var completion_pending: bool = false

@onready var objective_label: Label = $Overlay/ObjectivePanel/ObjectiveLabel
@onready var hearts_label: Label = $Overlay/TopBar/HeartsLabel
@onready var fuel_bar: ProgressBar = $Overlay/TopBar/FuelBar
@onready var progress_label: Label = $Overlay/TopBar/ProgressLabel
@onready var level_selector: OptionButton = $Overlay/TopBar/LevelSelector
@onready var mission_panel: Panel = $Overlay/MissionPanel
@onready var route_map_modal: Control = $Overlay/RouteMapModal
@onready var mini_map: Control = $Overlay/MiniMapPanel/RiverMapRect
@onready var big_map: Control = $Overlay/RouteMapModal/MapFrame/BigMapRect
@onready var completion_panel: Panel = $Overlay/LevelCompletePanel
@onready var completion_label: Label = $Overlay/LevelCompletePanel/CompletionLabel
@onready var refuel_button: Button = $Overlay/ActionButtons/RefuelButton
@onready var task_checks: Array[CheckBox] = [
	$Overlay/MissionPanel/MissionList/Longhouse1Task,
	$Overlay/MissionPanel/MissionList/Longhouse2Task,
	$Overlay/MissionPanel/MissionList/Longhouse3Task,
]


func _ready() -> void:
	level_selector.add_item("LEVEL 1 — LOW WATER", 1)
	level_selector.add_item("LEVEL 2 — HIGH WATER", 2)
	level_selector.add_item("LEVEL 3 — STORM", 3)
	level_selector.item_selected.connect(_on_level_selected)
	refuel_button.pressed.connect(_on_refuel_pressed)
	completion_panel.hide()
	_refresh_display()
	_emit_active_destination()


func _process(_delta: float) -> void:
	if not is_instance_valid(tracked_boat):
		return
	if tracked_world_bounds.size.x <= 0.0 or tracked_world_bounds.size.y <= 0.0:
		return
	var boat_position := tracked_boat.global_position
	var normalized_position := Vector2(
		(boat_position.x - tracked_world_bounds.position.x) / tracked_world_bounds.size.x,
		(boat_position.y - tracked_world_bounds.position.y) / tracked_world_bounds.size.y
	)
	set_boat_map_position(normalized_position)


func get_active_destination_id() -> String:
	if active_index >= missions.size():
		return ""
	return str(missions[active_index].get("id", ""))


func get_progress() -> Vector2i:
	return Vector2i(mini(active_index, missions.size()), missions.size())


func set_level(level_number: int, level_missions: Array[Dictionary] = []) -> void:
	current_level = clampi(level_number, 1, 3)
	active_index = 0
	completion_pending = false
	completion_panel.hide()
	missions = level_missions.duplicate(true) if not level_missions.is_empty() else DEFAULT_MISSIONS.duplicate(true)
	_apply_mission_map_positions()
	mission_panel.hide()
	_refresh_display()
	delivery_progress_changed.emit(0, missions.size())
	_emit_active_destination()


func set_level_data(level_number: int, level_name: String, level_missions: Array[Dictionary], route_points: PackedVector2Array = PackedVector2Array()) -> void:
	level_names[level_number] = level_name
	set_level(level_number, level_missions)
	if route_points.size() >= 2:
		mini_map.set_route_points(route_points)
		big_map.set_route_points(route_points)


func bind_boat_tracking(boat: Node2D, world_bounds: Rect2) -> void:
	tracked_boat = boat
	tracked_world_bounds = world_bounds


func set_world_map(layer: TileMapLayer) -> void:
	mini_map.set_world_map(layer)
	big_map.set_world_map(layer)


func set_hearts(current: int, maximum: int = 3) -> void:
	var safe_maximum := maxi(maximum, 0)
	var safe_current := clampi(current, 0, safe_maximum)
	var hearts_text := ""
	for index in range(safe_maximum):
		if index > 0:
			hearts_text += " "
		hearts_text += "♥" if index < safe_current else "♡"
	hearts_label.text = hearts_text


func set_health(current_health: float, maximum_health: float) -> void:
	if maximum_health <= 0.0:
		set_hearts(0, 3)
		return
	var health_ratio := clampf(current_health / maximum_health, 0.0, 1.0)
	var remaining_hearts := clampi(ceili(health_ratio * 3.0), 0, 3)
	set_hearts(remaining_hearts, 3)


func set_fuel_percent(percent: float) -> void:
	fuel_bar.value = clampf(percent, 0.0, 100.0)
	refuel_button.disabled = percent >= 100.0


func _on_refuel_pressed() -> void:
	refuel_requested.emit()


func complete_delivery(destination_id: String) -> bool:
	if completion_pending or active_index >= missions.size() or destination_id != get_active_destination_id():
		return false
	active_index += 1
	_refresh_display()
	delivery_progress_changed.emit(mini(active_index, missions.size()), missions.size())
	if active_index >= missions.size():
		completion_pending = true
		if current_level < 3:
			completion_label.text = "CONGRATULATIONS!\nENTERING LEVEL %d" % (current_level + 1)
		else:
			completion_label.text = "ALL LEVELS COMPLETE!\nGreat work, captain!"
		completion_panel.show()
		all_deliveries_completed.emit()
		level_completed.emit(current_level)
		if current_level < 3:
			get_tree().create_timer(1.8).timeout.connect(_request_next_level)
	else:
		_emit_active_destination()
	return true


func reset_progress() -> void:
	active_index = 0
	completion_pending = false
	completion_panel.hide()
	_refresh_display()
	delivery_progress_changed.emit(0, missions.size())
	_emit_active_destination()


func set_boat_map_position(normalized_position: Vector2) -> void:
	mini_map.set_boat_position(normalized_position)
	big_map.set_boat_position(normalized_position)


func world_position_to_route(normalized_position: Vector2) -> Vector2:
	return mini_map.world_position_to_route(normalized_position)


func set_world_anchors(world_positions: PackedVector2Array, map_positions: PackedVector2Array) -> void:
	mini_map.set_world_anchors(world_positions, map_positions)
	big_map.set_world_anchors(world_positions, map_positions)


func _request_next_level() -> void:
	if is_inside_tree() and current_level < 3:
		next_level_requested.emit(current_level + 1)


func _on_level_selected(index: int) -> void:
	var selected_level := level_selector.get_item_id(index)
	if selected_level != current_level:
		next_level_requested.emit(selected_level)


func _apply_mission_map_positions() -> void:
	var positions: Dictionary = {}
	for mission in missions:
		if mission.has("id") and mission.has("map_position"):
			positions[str(mission["id"])] = mission["map_position"]
	mini_map.set_destination_positions(positions)
	big_map.set_destination_positions(positions)


func _refresh_display() -> void:
	level_selector.select(current_level - 1)
	var completed: int = mini(active_index, missions.size())
	progress_label.text = "DELIVERIES  %d/%d" % [completed, missions.size()]
	for index in range(task_checks.size()):
		var has_mission := index < missions.size()
		task_checks[index].visible = has_mission
		if has_mission:
			var mission: Dictionary = missions[index]
			task_checks[index].text = "%s — %s" % [mission.get("destination", "Longhouse"), mission.get("package", "Cargo")]
			task_checks[index].button_pressed = index < completed
	if completed >= missions.size():
		objective_label.text = "All deliveries complete!"
	else:
		var mission: Dictionary = missions[active_index]
		objective_label.text = "Deliver %s to %s" % [mission.get("package", "Cargo"), mission.get("destination", "Longhouse")]
	var delivered_ids: Array[String] = []
	for index in range(completed):
		delivered_ids.append(str(missions[index].get("id", "")))
	mini_map.set_mission_markers(get_active_destination_id(), delivered_ids)
	big_map.set_mission_markers(get_active_destination_id(), delivered_ids)


func _emit_active_destination() -> void:
	var destination_id := get_active_destination_id()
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
