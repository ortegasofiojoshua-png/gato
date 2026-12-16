
extends Area2D

signal portal_entered

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var is_activated := false
var player_nearby := false
var is_opening := false
var has_been_used := false


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	animated_sprite.animation_finished.connect(_on_animation_finished)

	# Portal starts closed.
	animated_sprite.play("close portal")


# ==========================================
# ACTIVATE PORTAL
# ==========================================

func activate_portal() -> void:
	if is_activated:
		return

	is_activated = true
	is_opening = true

	# Start the opening sequence.
	animated_sprite.play("activated portal")


# ==========================================
# ANIMATION FINISHED
# ==========================================

func _on_animation_finished() -> void:

	# Activation animation has finished.
	if animated_sprite.animation == "activated portal":

		is_opening = false

		# Portal is now fully open.
		animated_sprite.play("open portal")


# ==========================================
# PLAYER ENTERS PORTAL AREA
# ==========================================

func _on_body_entered(body: Node2D) -> void:
	if body.name == "CharacterBody2D":
		player_nearby = true


# ==========================================
# PLAYER LEAVES PORTAL AREA
# ==========================================

func _on_body_exited(body: Node2D) -> void:
	if body.name == "CharacterBody2D":
		player_nearby = false


# ==========================================
# PLAYER INTERACTION
# ==========================================

func _process(_delta: float) -> void:

	if not is_activated:
		return

	if is_opening:
		return

	if not player_nearby:
		return

	if has_been_used:
		return

	if Input.is_action_just_pressed("ui_accept"):
		enter_portal()


# ==========================================
# ENTER PORTAL
# ==========================================

func enter_portal() -> void:
	if not is_activated or is_opening or has_been_used:
		return

	has_been_used = true

	# Notify the encounter controller.
	portal_entered.emit()
