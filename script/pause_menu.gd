
extends CanvasLayer

@onready var panel: Panel = $Panel
@onready var resume_button: Button = $Panel/VBoxContainer/ResumeButton
@onready var main_menu_button: Button = $Panel/VBoxContainer/MainMenuButton

var is_open := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	panel.visible = false

	resume_button.pressed.connect(_on_resume_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if is_open:
			resume_game()
		else:
			open_pause_menu()

		get_viewport().set_input_as_handled()

func open_pause_menu() -> void:
	if is_open:
		return

	is_open = true
	panel.visible = true
	get_tree().paused = true

func resume_game() -> void:
	is_open = false
	panel.visible = false
	get_tree().paused = false

func _on_resume_pressed() -> void:
	resume_game()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	is_open = false
	await SceneTransition.change_scene("res://scenes/main_menu.tscn")
