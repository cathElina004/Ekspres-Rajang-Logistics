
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

const LEVEL_NAMES: Dictionary = {
	1: "LOW WATER",
	2: "HIGH WATER",
	3: "STORM"
}

var active_index: int = 0
var current_level: int = 1
var missions: Array[Dictionary] = DEFAULT_MISSIONS.duplicate(true)
var level_names: Dictionary = LEVEL_NAMES.duplicate(true)
var tracked_boat: Node2D
var tracked_world_bounds: Rect2 = Rect2()
var completion_pending: bool = false

# LEVEL UNLOCK SYSTEM
# Level 1 is unlocked at the beginning.
var highest_unlocked_level: int = 1

# Buttons shown only after all three levels are completed.
var final_completion_actions: HBoxContainer
var original_completion_panel_anchors: Vector4
var original_completion_panel_offsets: Vector4
var original_completion_label_anchors: Vector4
var original_completion_label_offsets: Vector4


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

	# Apply level locks when the game starts.
	_refresh_level_locks()
	_store_original_completion_layout()
	_setup_final_completion_buttons()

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
	_restore_completion_layout()
	if is_instance_valid(final_completion_actions):
		final_completion_actions.hide()

	missions = level_missions.duplicate(true) if not level_missions.is_empty() else DEFAULT_MISSIONS.duplicate(true)

	_apply_mission_map_positions()
	mission_panel.hide()
	_refresh_display()

	delivery_progress_changed.emit(0, missions.size())
	_emit_active_destination()


func set_level_data(
	level_number: int,
	level_name: String,
	level_missions: Array[Dictionary],
	route_points: PackedVector2Array = PackedVector2Array()
) -> void:
	level_names[level_number] = level_name
	set_level(level_number, level_missions)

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


# --------------------------------------------------
# DELIVERY SYSTEM
# --------------------------------------------------

func complete_delivery(destination_id: String) -> bool:
	if completion_pending or active_index >= missions.size() or destination_id != get_active_destination_id():
		return false

	active_index += 1
	_refresh_display()

	delivery_progress_changed.emit(mini(active_index, missions.size()), missions.size())

	if active_index >= missions.size():
		completion_pending = true

		if current_level < 3:
			highest_unlocked_level = maxi(highest_unlocked_level, current_level + 1)
			_refresh_level_locks()

		if current_level < 3:
			completion_label.text = "CONGRATULATIONS!\nENTERING LEVEL %d" % (current_level + 1)
		else:
			completion_label.text = "ALL LEVELS COMPLETE!\nGreat work, captain!"

		if current_level == 3:
			_apply_final_completion_layout()
			final_completion_actions.show()
		else:
			_restore_completion_layout()
			final_completion_actions.hide()

		completion_panel.show()
		all_deliveries_completed.emit()
		level_completed.emit(current_level)

		if current_level == 1:
			get_tree().create_timer(1.8).timeout.connect(
				func():
					get_tree().change_scene_to_file("res://story_after_level_1.tscn")
			)
		elif current_level == 2:
			get_tree().create_timer(1.8).timeout.connect(
				func():
					get_tree().change_scene_to_file("res://story_after_level_2.tscn")
			)

	else:
		_emit_active_destination()

	return true

func reset_progress() -> void:
	active_index = 0
	completion_pending = false

	completion_panel.hide()
	_restore_completion_layout()
	if is_instance_valid(final_completion_actions):
		final_completion_actions.hide()

	_refresh_display()

	delivery_progress_changed.emit(0, missions.size())
	_emit_active_destination()


# --------------------------------------------------
# LEVEL UNLOCK SYSTEM
# --------------------------------------------------

func _refresh_level_locks() -> void:
	var popup := level_selector.get_popup()

	# Level 1 is always unlocked.
	popup.set_item_disabled(0, false)

	# Level 2 requires Level 1 completion.
	popup.set_item_disabled(1, highest_unlocked_level < 2)

	# Level 3 requires Level 2 completion.
	popup.set_item_disabled(2, highest_unlocked_level < 3)


func _on_level_selected(index: int) -> void:
	var selected_level := level_selector.get_item_id(index)

	# Prevent entering a locked level.
	if selected_level > highest_unlocked_level:
		level_selector.select(current_level - 1)
		return

	if selected_level != current_level:
		next_level_requested.emit(selected_level)


func _request_next_level() -> void:
	if is_inside_tree() and current_level < 3:
		next_level_requested.emit(current_level + 1)


# --------------------------------------------------
# MAP SYSTEM
# --------------------------------------------------

func set_boat_map_position(normalized_position: Vector2) -> void:
	mini_map.set_boat_position(normalized_position)
	big_map.set_boat_position(normalized_position)


func world_position_to_route(normalized_position: Vector2) -> Vector2:
	return mini_map.world_position_to_route(normalized_position)


func set_world_anchors(
	world_positions: PackedVector2Array,
	map_positions: PackedVector2Array
) -> void:
	mini_map.set_world_anchors(world_positions, map_positions)
	big_map.set_world_anchors(world_positions, map_positions)


func _apply_mission_map_positions() -> void:
	var positions: Dictionary = {}

	for mission in missions:
		if mission.has("id") and mission.has("map_position"):
			positions[str(mission["id"])] = mission["map_position"]

	mini_map.set_destination_positions(positions)
	big_map.set_destination_positions(positions)


# --------------------------------------------------
# HUD DISPLAY
# --------------------------------------------------

func _refresh_display() -> void:
	level_selector.select(current_level - 1)

	var completed: int = mini(active_index, missions.size())

	progress_label.text = "DELIVERIES  %d/%d" % [completed, missions.size()]

	for index in range(task_checks.size()):
		var has_mission := index < missions.size()

		task_checks[index].visible = has_mission

		if has_mission:
			var mission: Dictionary = missions[index]

			task_checks[index].text = "%s — %s" % [
				mission.get("destination", "Longhouse"),
				mission.get("package", "Cargo")
			]

			task_checks[index].button_pressed = index < completed

	if completed >= missions.size():
		objective_label.text = "All deliveries complete!"
	else:
		var mission: Dictionary = missions[active_index]

		objective_label.text = "Deliver %s to %s" % [
			mission.get("package", "Cargo"),
			mission.get("destination", "Longhouse")
		]

	var delivered_ids: Array[String] = []

	for index in range(completed):
		delivered_ids.append(str(missions[index].get("id", "")))

	mini_map.set_mission_markers(get_active_destination_id(), delivered_ids)
	big_map.set_mission_markers(get_active_destination_id(), delivered_ids)


func _emit_active_destination() -> void:
	var destination_id := get_active_destination_id()

	if not destination_id.is_empty():
		active_destination_changed.emit(destination_id)


# --------------------------------------------------
# BUTTONS
# --------------------------------------------------

func _on_toggle_mission_pressed() -> void:
	mission_panel.visible = not mission_panel.visible


func _on_toggle_map_pressed() -> void:
	route_map_modal.visible = not route_map_modal.visible


func _on_expand_map_pressed() -> void:
	route_map_modal.visible = true


func _on_close_map_pressed() -> void:
	route_map_modal.visible = false


# --------------------------------------------------
# FINAL COMPLETION ACTIONS
# --------------------------------------------------

func _store_original_completion_layout() -> void:
	original_completion_panel_anchors = Vector4(
		completion_panel.anchor_left,
		completion_panel.anchor_top,
		completion_panel.anchor_right,
		completion_panel.anchor_bottom
	)
	original_completion_panel_offsets = Vector4(
		completion_panel.offset_left,
		completion_panel.offset_top,
		completion_panel.offset_right,
		completion_panel.offset_bottom
	)
	original_completion_label_anchors = Vector4(
		completion_label.anchor_left,
		completion_label.anchor_top,
		completion_label.anchor_right,
		completion_label.anchor_bottom
	)
	original_completion_label_offsets = Vector4(
		completion_label.offset_left,
		completion_label.offset_top,
		completion_label.offset_right,
		completion_label.offset_bottom
	)


func _restore_completion_layout() -> void:
	completion_panel.anchor_left = original_completion_panel_anchors.x
	completion_panel.anchor_top = original_completion_panel_anchors.y
	completion_panel.anchor_right = original_completion_panel_anchors.z
	completion_panel.anchor_bottom = original_completion_panel_anchors.w
	completion_panel.offset_left = original_completion_panel_offsets.x
	completion_panel.offset_top = original_completion_panel_offsets.y
	completion_panel.offset_right = original_completion_panel_offsets.z
	completion_panel.offset_bottom = original_completion_panel_offsets.w

	completion_label.anchor_left = original_completion_label_anchors.x
	completion_label.anchor_top = original_completion_label_anchors.y
	completion_label.anchor_right = original_completion_label_anchors.z
	completion_label.anchor_bottom = original_completion_label_anchors.w
	completion_label.offset_left = original_completion_label_offsets.x
	completion_label.offset_top = original_completion_label_offsets.y
	completion_label.offset_right = original_completion_label_offsets.z
	completion_label.offset_bottom = original_completion_label_offsets.w


func _apply_final_completion_layout() -> void:
	completion_panel.set_anchors_preset(Control.PRESET_CENTER)
	completion_panel.offset_left = -180.0
	completion_panel.offset_top = -82.0
	completion_panel.offset_right = 180.0
	completion_panel.offset_bottom = 82.0

	completion_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	completion_label.offset_left = 12.0
	completion_label.offset_top = 8.0
	completion_label.offset_right = -12.0
	completion_label.offset_bottom = 100.0
	completion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _setup_final_completion_buttons() -> void:
	final_completion_actions = HBoxContainer.new()
	final_completion_actions.name = "FinalCompletionActions"
	final_completion_actions.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	final_completion_actions.offset_left = 18.0
	final_completion_actions.offset_top = -58.0
	final_completion_actions.offset_right = -18.0
	final_completion_actions.offset_bottom = -12.0
	final_completion_actions.add_theme_constant_override("separation", 12)
	final_completion_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	completion_panel.add_child(final_completion_actions)

	var replay_button := Button.new()
	replay_button.name = "ReplayButton"
	replay_button.text = "REPLAY"
	replay_button.custom_minimum_size = Vector2(145.0, 38.0)
	replay_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay_button.pressed.connect(_on_replay_pressed)
	final_completion_actions.add_child(replay_button)

	var main_menu_button := Button.new()
	main_menu_button.name = "MainMenuButton"
	main_menu_button.text = "CONTINUE"
	main_menu_button.custom_minimum_size = Vector2(145.0, 38.0)
	main_menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_menu_button.pressed.connect(_on_ending_story_pressed)
	final_completion_actions.add_child(main_menu_button)

	final_completion_actions.hide()


func _on_replay_pressed() -> void:
	# Restart the game from Level 1.
	GameSession.selected_level = 1
	get_tree().reload_current_scene()


func _on_main_menu_pressed() -> void:
	# Support both the current scenes folder and the older root-level scene path.
	var main_menu_paths: Array[String] = [
		"res://scenes/MainMenu.tscn",
		"res://MainMenu.tscn"
	]

	for scene_path in main_menu_paths:
		if ResourceLoader.exists(scene_path):
			get_tree().change_scene_to_file(scene_path)
			return

	push_error("Main Menu scene not found. Checked: " + str(main_menu_paths))
	
func _on_ending_story_pressed() -> void:
		get_tree().change_scene_to_file("res://EndingScreen.tscn")
