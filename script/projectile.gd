
extends Area2D

signal hit_target(target)

@export var speed: float = 450.0
@export var hit_distance: float = 14.0

var target: Node2D = null
var has_hit := false

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	animated_sprite.play("projectile")


# ==========================================
# LAUNCH PROJECTILE
# ==========================================

func launch(target_node: Node2D) -> void:
	if not is_instance_valid(target_node):
		queue_free()
		return

	target = target_node


# ==========================================
# PROJECTILE MOVEMENT
# ==========================================

func _physics_process(delta: float) -> void:
	if has_hit:
		return

	if not is_instance_valid(target):
		has_hit = true
		hit_target.emit(null)
		queue_free()
		return

	var target_position = target.global_position
	var distance = global_position.distance_to(target_position)

	# Check whether projectile reached target.
	if distance <= hit_distance:
		has_hit = true
		hit_target.emit(target)
		queue_free()
		return

	# Move toward target.
	global_position = global_position.move_toward(
		target_position,
		speed * delta
	)
