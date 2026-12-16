
extends CanvasLayer

@onready var panel: Panel = $Panel
@onready var play_again_button: Button = $Panel/VBoxContainer/PlayAgainButton
@onready var main_menu_button: Button = $Panel/VBoxContainer/MainMenuButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	panel.visible = false

	play_again_button.pressed.connect(_on_play_again_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)


func show_victory() -> void:
	panel.visible = true
	get_tree().paused = true


func _on_play_again_pressed() -> void:
	get_tree().paused = false
	await SceneTransition.change_scene("res://scenes/main_forest.tscn")


func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	await SceneTransition.change_scene("res://scenes/main_menu.tscn")
