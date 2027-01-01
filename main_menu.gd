extends Control


func _ready() -> void:
	# Play Main Menu Background Music
	AudioManager.play_bgm("Main_Menu.mp3")
	add_sound_settings()

	# Hide Story elements
	for node_name in ["StoryButton", "StoryDimmer", "StoryPanel"]:
		var node = get_node_or_null(node_name)
		if node:
			node.hide()


func _on_start_game_pressed() -> void:
	AudioManager.play_sfx("UI_Button_Click.mp3")

	# Stop Main Menu music before entering the game
	AudioManager.stop_bgm()

	get_tree().change_scene_to_file("res://GameWorld.tscn")


# Keep these handlers to avoid errors from existing signal connections
func _on_story_pressed() -> void:
	pass


func _on_story_back_pressed() -> void:
	pass

func add_sound_settings() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var open_button := Button.new()
	open_button.text = "⚙"
	open_button.add_theme_font_size_override("font_size", 32)
	open_button.position = Vector2(576, 12)
	open_button.size = Vector2(52, 52)
	open_button.flat = true
	open_button.focus_mode = Control.FOCUS_NONE
	layer.add_child(open_button)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.2, 0.28, 0.97)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(20)

	var big_text := Theme.new()
	big_text.default_font_size = 22

	var panel := PanelContainer.new()
	panel.position = Vector2(120, 24)
	panel.custom_minimum_size = Vector2(400, 310)
	panel.theme = big_text
	panel.add_theme_stylebox_override("panel", style)
	panel.hide()
	layer.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Sound Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	for bus_name in ["Music", "SFX"]:
		var label := Label.new()
		label.text = bus_name + " Volume"
		box.add_child(label)
		var bus := AudioServer.get_bus_index(bus_name)
		var slider := HSlider.new()
		slider.custom_minimum_size = Vector2(0, 28)
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = db_to_linear(AudioServer.get_bus_volume_db(bus))
		slider.value_changed.connect(func(v): AudioServer.set_bus_volume_db(bus, linear_to_db(v)))
		box.add_child(slider)

	var mute := CheckButton.new()
	mute.text = "Mute"
	mute.button_pressed = AudioServer.is_bus_mute(0)
	mute.toggled.connect(func(on): AudioServer.set_bus_mute(0, on))
	box.add_child(mute)

	var back := Button.new()
	back.text = "Back"
	box.add_child(back)

	open_button.pressed.connect(panel.show)
	back.pressed.connect(panel.hide)
	open_button.pressed.connect(func(): AudioManager.play_sfx("UI_Button_Click.mp3"))
	back.pressed.connect(func(): AudioManager.play_sfx("UI_Button_Click.mp3"))

	open_button.pivot_offset = Vector2(26, 26)
	var glow := func():
		open_button.modulate = Color(1.6, 1.5, 0.8)
		open_button.scale = Vector2(1.2, 1.2)
	var normal := func():
		open_button.modulate = Color.WHITE
		open_button.scale = Vector2.ONE
	open_button.mouse_entered.connect(glow)
	open_button.mouse_exited.connect(normal)
	open_button.button_down.connect(glow)
	open_button.button_up.connect(normal)
