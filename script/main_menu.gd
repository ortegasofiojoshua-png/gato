
extends Control

@onready var play_button: Button = $MenuContainer/PlayButton
@onready var quit_button: Button = $MenuContainer/QuitButton


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)


func _on_play_pressed() -> void:
	play_button.disabled = true

	AudioManager.play_button_sfx()

	await SceneTransition.change_scene("res://scenes/main_forest.tscn")

	AudioManager.play_forest_music()


func _on_quit_pressed() -> void:
	AudioManager.play_button_sfx()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()
