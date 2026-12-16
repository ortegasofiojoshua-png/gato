
extends CharacterBody2D

signal dialogue_requested

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var interaction_prompt: Label = $InteractionPrompt

var player_nearby := false
var dialogue_open := false
var interaction_playing := false


func _ready() -> void:
	interaction_prompt.visible = false

	interaction_area.body_entered.connect(_on_player_entered)
	interaction_area.body_exited.connect(_on_player_exited)

	animated_sprite.animation_finished.connect(_on_animation_finished)

	animated_sprite.play("idle")


func _process(_delta: float) -> void:
	if not player_nearby:
		return

	if dialogue_open or interaction_playing:
		return

	if Input.is_action_just_pressed("interact"):
		start_dialogue()


func _on_player_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_nearby = true
		interaction_prompt.visible = true


func _on_player_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_nearby = false
		interaction_prompt.visible = false


func start_dialogue() -> void:
	interaction_playing = true
	dialogue_open = true

	interaction_prompt.visible = false

	animated_sprite.play("interact")


func _on_animation_finished() -> void:
	if animated_sprite.animation != "interact":
		return

	interaction_playing = false

	dialogue_requested.emit()


func finish_dialogue() -> void:
	dialogue_open = false

	animated_sprite.play("idle")

	if player_nearby:
		interaction_prompt.visible = true
