extends Control

const LEVEL_SETTINGS: Dictionary = {
	1: {"map": "Level1", "plants": "PLevel1", "npcs": "NLevel1", "buildings": "BLevel1", "title": "LOW WATER"},
	2: {"map": "LevelTwo", "plants": "PLevel2", "npcs": "NLevel2", "buildings": "BLevel2", "title": "HIGH WATER"},
	3: {"map": "LevelThree", "plants": "Plevel3", "npcs": "NLevel3", "buildings": "BLevel3", "title": "STORM"},
}

const DEFAULT_MISSIONS: Array[Dictionary] = [
	{"id": "longhouse_1", "destination": "Sarikei Longhouse", "package": "Medicine"},
	{"id": "longhouse_2", "destination": "Longhouse 2", "package": "Food"},
	{"id": "longhouse_3", "destination": "Longhouse 3", "package": "Supplies"},
]

@onready var player_boat: CharacterBody2D = $PlayerBoat
@onready var mission_hud = $NavigationMissionHUD

var current_level: int = 1
var missions_by_level: Dictionary = {
	1: DEFAULT_MISSIONS.duplicate(true),
	2: DEFAULT_MISSIONS.duplicate(true),
	3: DEFAULT_MISSIONS.duplicate(true),
}


func _ready() -> void:
	_set_active_level(current_level)
	mission_hud.next_level_requested.connect(_on_next_level_requested)
	_bind_boat_and_hud()
	if player_boat.has_signal("fuel_changed"):
		player_boat.connect("fuel_changed", Callable(mission_hud, "set_fuel_percent"))
	if player_boat.has_signal("delivery_completed"):
		player_boat.connect("delivery_completed", _on_delivery_completed)


func _bind_boat_and_hud() -> void:
	var layer := get_node_or_null(str(LEVEL_SETTINGS[current_level]["map"])) as TileMapLayer
	if layer != null:
		mission_hud.bind_boat_tracking(player_boat, _get_world_bounds(layer))
		_apply_camera_limits(layer)
	mission_hud.set_level_data(
		current_level,
		str(LEVEL_SETTINGS[current_level]["title"]),
		get_missions_for_level(current_level)
	)
	mission_hud.set_fuel_percent(100.0)


func get_missions_for_level(level_number: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var source: Array = missions_by_level.get(level_number, DEFAULT_MISSIONS)
	for mission in source:
		if mission is Dictionary:
			result.append(mission.duplicate(true))
	return result


func set_missions_for_level(level_number: int, missions: Array[Dictionary]) -> void:
	missions_by_level[level_number] = missions.duplicate(true)
	if level_number == current_level:
		mission_hud.set_level_data(current_level, str(LEVEL_SETTINGS[current_level]["title"]), get_missions_for_level(current_level))


func complete_delivery(destination_id: String) -> bool:
	return mission_hud.complete_delivery(destination_id)


func _on_delivery_completed(destination_id: String) -> void:
	complete_delivery(destination_id)


func _on_next_level_requested(level_number: int) -> void:
	if level_number < 1 or level_number > 3:
		return
	current_level = level_number
	_set_active_level(current_level)
	_bind_boat_and_hud()


func _set_active_level(level_number: int) -> void:
	var setting: Dictionary = LEVEL_SETTINGS[level_number]
	for map_name in ["Level1", "LevelTwo", "LevelThree"]:
		var map_layer := get_node_or_null(map_name) as CanvasItem
		if map_layer != null:
			map_layer.visible = map_name == str(setting["map"])
	for pair in [["Plants", str(setting["plants"])], ["NPCs", str(setting["npcs"])], ["Buildings", str(setting["buildings"])]]:
		var parent := get_node_or_null(str(pair[0]))
		if parent == null:
			continue
		for child in parent.get_children():
			if child is CanvasItem:
				child.visible = child.name == str(pair[1])


func _apply_camera_limits(layer: TileMapLayer) -> void:
	var camera := player_boat.get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return

	var bounds := _get_world_bounds(layer)
	camera.limit_left = floori(bounds.position.x)
	camera.limit_top = floori(bounds.position.y)
	camera.limit_right = ceili(bounds.end.x)
	camera.limit_bottom = ceili(bounds.end.y)


func _get_world_bounds(layer: TileMapLayer) -> Rect2:
	var used_rect: Rect2i = layer.get_used_rect()
	if used_rect.size.x <= 0 or used_rect.size.y <= 0:
		return Rect2(Vector2.ZERO, Vector2(640.0, 360.0))
	var start: Vector2 = layer.to_global(layer.map_to_local(used_rect.position))
	var end: Vector2 = layer.to_global(layer.map_to_local(used_rect.position + used_rect.size))
	return Rect2(start, end - start).abs()
