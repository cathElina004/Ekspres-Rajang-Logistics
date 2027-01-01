extends Control

const GAME_WORLD_PATH := "res://GameWorld.tscn"

@onready var level_buttons: Array[Button] = [
	$Level1Button,
	$Level2Button,
	$Level3Button,
]

func _ready() -> void:
	_refresh_level_buttons()
	# Load the gameplay scene in the background while the player chooses a level.
	ResourceLoader.load_threaded_request(GAME_WORLD_PATH, "PackedScene", true)

func _refresh_level_buttons() -> void:
	for index in range(level_buttons.size()):
		var level_number := index + 1
		level_buttons[index].disabled = not GameSession.is_level_unlocked(level_number)
		if level_number > GameSession.highest_unlocked_level:
			level_buttons[index].text = "LEVEL %s\nLOCKED" % ["ONE", "TWO", "THREE"][index]
		else:
			level_buttons[index].text = "LEVEL %s" % ["ONE", "TWO", "THREE"][index]

func _on_level_pressed(level_number: int) -> void:
	if not GameSession.is_level_unlocked(level_number):
		return
	AudioManager.play_sfx("UI_Button_Click.mp3")
	GameSession.selected_level = level_number
	var load_status := ResourceLoader.load_threaded_get_status(GAME_WORLD_PATH)
	while load_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		load_status = ResourceLoader.load_threaded_get_status(GAME_WORLD_PATH)

	if load_status == ResourceLoader.THREAD_LOAD_LOADED:
		var game_world := ResourceLoader.load_threaded_get(GAME_WORLD_PATH) as PackedScene
		if game_world != null:
			get_tree().change_scene_to_packed(game_world)
			return

	get_tree().change_scene_to_file(GAME_WORLD_PATH)

func _on_level_1_pressed() -> void:
	_on_level_pressed(1)

func _on_level_2_pressed() -> void:
	_on_level_pressed(2)

func _on_level_3_pressed() -> void:
	_on_level_pressed(3)

func _on_back_pressed() -> void:
	AudioManager.play_sfx("UI_Button_Click.mp3")
	get_tree().change_scene_to_file("res://MainMenu.tscn")
