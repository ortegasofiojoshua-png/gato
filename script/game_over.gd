
extends CanvasLayer

@onready var panel: Panel = $Panel
@onready var retry_button: Button = $Panel/VBoxContainer/RetryButton
@onready var main_menu_button: Button = $Panel/VBoxContainer/MainMenuButton

var current_scene_path := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.visible = false

	retry_button.pressed.connect(_on_retry_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)

func show_game_over() -> void:
	current_scene_path = get_tree().current_scene.scene_file_path
	panel.visible = true
	get_tree().paused = true

func _on_retry_pressed() -> void:
	get_tree().paused = false
	await SceneTransition.change_scene(current_scene_path)

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	await SceneTransition.change_scene("res://scenes/main_menu.tscn")
