
extends CanvasLayer

var is_transitioning := false

var fade_rect: ColorRect

const FADE_DURATION := 0.8

const FOREST_SCENE := "res://scenes/main_forest.tscn"
const WINTER_SCENE := "res://scenes/winter_land.tscn"
const FLOWER_FIELDS_SCENE := "res://scenes/flower_fields.tscn"


func _ready() -> void:
	layer = 100

	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.modulate.a = 0.0

	add_child(fade_rect)


func change_scene(target_scene_path: String) -> void:
	if is_transitioning:
		return

	is_transitioning = true

	# FADE OUT SCREEN
	var tween := create_tween()

	tween.tween_property(
		fade_rect,
		"modulate:a",
		1.0,
		FADE_DURATION
	)

	await tween.finished

	# DETERMINE DESTINATION MUSIC
	var destination_music: AudioStream = null

	if target_scene_path == FOREST_SCENE:
		destination_music = AudioManager.FOREST_MUSIC

	elif target_scene_path == WINTER_SCENE:
		destination_music = AudioManager.WINTER_MUSIC

	elif target_scene_path == FLOWER_FIELDS_SCENE:
		destination_music = AudioManager.FLOWER_FIELDS_MUSIC

	# FADE OUT CURRENT MUSIC
	if destination_music != null:
		await AudioManager.fade_out_music()

	# LOAD DESTINATION SCENE
	var error := get_tree().change_scene_to_file(target_scene_path)

	if error != OK:
		push_error("Failed to load scene: " + target_scene_path)
		is_transitioning = false
		return

	await get_tree().process_frame

	# START DESTINATION MUSIC
	if destination_music != null:
		AudioManager.music_player.stream = destination_music
		AudioManager.music_player.volume_db = -40.0
		AudioManager.music_player.play()

		var music_tween := create_tween()

		music_tween.tween_property(
			AudioManager.music_player,
			"volume_db",
			AudioManager.music_volume_db,
			AudioManager.fade_duration
		)

	# FADE IN SCREEN
	var fade_in := create_tween()

	fade_in.tween_property(
		fade_rect,
		"modulate:a",
		0.0,
		FADE_DURATION
	)

	await fade_in.finished

	is_transitioning = false
