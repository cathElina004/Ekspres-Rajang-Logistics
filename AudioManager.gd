
extends Node

const AUDIO_DIR := "res://assets/audio/"

var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var delivery_player: AudioStreamPlayer
var boat_player: AudioStreamPlayer
var water_player: AudioStreamPlayer


func _ready() -> void:
	music_player = create_player()
	sfx_player = create_player()
	delivery_player = create_player()
	boat_player = create_player()
	water_player = create_player()
	setup_buses()


func create_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	return player


func play_sfx(file_name: String, volume_db: float = 0.0) -> void:
	var path := AUDIO_DIR + file_name
	if not ResourceLoader.exists(path):
		push_warning("Audio not found: " + path)
		return

	sfx_player.volume_db = volume_db
	sfx_player.stream = load(path)
	sfx_player.play()


func play_delivery_sfx() -> void:
	var path := AUDIO_DIR + "UI_Button_Click.mp3"
	if not ResourceLoader.exists(path):
		push_warning("Audio not found: " + path)
		return

	# Give the delivery click priority so a nearby coin/reward sound cannot cover it.
	if is_instance_valid(sfx_player):
		sfx_player.stop()
	delivery_player.volume_db = 12.0
	delivery_player.stream = load(path)
	delivery_player.play()


func play_bgm(file_name: String) -> void:
	var path := AUDIO_DIR + file_name
	if not ResourceLoader.exists(path):
		push_warning("Audio not found: " + path)
		return

	var stream = load(path)
	if stream is AudioStreamMP3:
		stream.loop = true

	music_player.stream = stream
	music_player.play()


func stop_bgm() -> void:
	music_player.stop()


func stop_all_audio() -> void:
	for player in [music_player, sfx_player, delivery_player, boat_player, water_player]:
		if is_instance_valid(player):
			player.stop()


func set_boat_moving(moving: bool) -> void:
	var file_name := "SFX_Boat_Engine.mp3" if moving else "SFX_Boat_Idle..mp3"
	var path := AUDIO_DIR + file_name

	if boat_player.stream == null or boat_player.stream.resource_path != path:
		var stream = load(path)
		if stream is AudioStreamMP3:
			stream.loop = true
		boat_player.stream = stream
		boat_player.play()


func play_boat_start() -> void:
	play_sfx("SFX_Boat_Start.mp3")


func play_boat_water() -> void:
	var stream = load(AUDIO_DIR + "SFX_Boat_Water.mp3")
	if stream is AudioStreamMP3:
		stream.loop = true

	water_player.stream = stream
	water_player.play()


func stop_boat_water() -> void:
	water_player.stop()

func setup_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	for child in get_children():
		if child is AudioStreamPlayer:
			child.bus = "Music" if child == music_player else "SFX"
			
func stop_all_audio() -> void:
	music_player.stop()
	sfx_player.stop()
	boat_player.stop()
	water_player.stop()
