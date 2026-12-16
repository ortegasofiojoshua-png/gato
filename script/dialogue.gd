
extends CanvasLayer

signal dialogue_finished

@onready var panel: Panel = $Panel
@onready var npc_name: Label = $Panel/VBoxContainer/NPCName
@onready var dialogue_text: Label = $Panel/VBoxContainer/DialogueText
@onready var continue_button: Button = $Panel/VBoxContainer/ContinueButton

var dialogue_lines: Array[String] = [
	"Welcome, Gato! Our forest has become dangerous lately.",
	"Strange creatures have appeared throughout the forest.",
	"Always follow the path. Use your typing skills to defeat them!",
	"Be careful. The Winter Land ahead is even more dangerous."
]

var current_line := 0
var is_open := false


func _ready() -> void:
	panel.visible = false
	continue_button.pressed.connect(_on_continue_pressed)


func start_dialogue() -> void:
	if is_open:
		return

	is_open = true
	current_line = 0

	npc_name.text = "Forest Guide"
	panel.visible = true

	show_current_line()


func show_current_line() -> void:
	dialogue_text.text = dialogue_lines[current_line]

	if current_line == dialogue_lines.size() - 1:
		continue_button.text = "Close"
	else:
		continue_button.text = "Continue"


func _on_continue_pressed() -> void:
	current_line += 1

	if current_line >= dialogue_lines.size():
		close_dialogue()
		return

	show_current_line()


func close_dialogue() -> void:
	panel.visible = false
	is_open = false

	dialogue_finished.emit()
