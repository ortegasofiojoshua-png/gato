extends Area2D

signal portal_entered

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var is_activated := false
var player_nearby := false
var is_opening := false
var has_been_used := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	animated_sprite.animation_finished.connect(_on_animation_finished)
	animated_sprite.play("close portal")


func is_gato(body: Node2D) -> bool:
	return body.name == "CharacterBody2D" or body.is_in_group("player")


func activate_portal() -> void:
	if is_activated:
		return

	is_activated = true
	is_opening = true
	has_been_used = false
	animated_sprite.play("activated portal")


func _on_animation_finished() -> void:
	if animated_sprite.animation == "activated portal":
		is_opening = false
		animated_sprite.play("open portal")


func _on_body_entered(body: Node2D) -> void:
	if is_gato(body):
		player_nearby = true


func _on_body_exited(body: Node2D) -> void:
	if is_gato(body):
		player_nearby = false


func _process(_delta: float) -> void:
	if not is_activated or is_opening:
		return

	if not player_nearby or has_been_used:
		return

	if Input.is_action_just_pressed("ui_accept"):
		enter_portal()


func enter_portal() -> void:
	if not is_activated or is_opening or has_been_used:
		return

	if not player_nearby:
		return

	has_been_used = true
	set_process(false)
	portal_entered.emit()
