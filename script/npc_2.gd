
extends CharacterBody2D

# ==========================================
# NODE REFERENCES
# ==========================================

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


# ==========================================
# MOVEMENT SETTINGS
# ==========================================

@export var hop_speed: float = 45.0
@export var hop_duration_min: float = 0.8
@export var hop_duration_max: float = 1.8

@export var idle_duration_min: float = 1.0
@export var idle_duration_max: float = 2.5

@export var wander_radius: float = 120.0


# ==========================================
# MOVEMENT VARIABLES
# ==========================================

var starting_position: Vector2
var target_position: Vector2

var is_hopping := false
var movement_timer := 0.0


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	randomize()

	starting_position = global_position

	animated_sprite.play("idle")


# ==========================================
# MOVEMENT
# ==========================================

func _physics_process(delta: float) -> void:

	if is_hopping:

		hop_toward_target(delta)

	else:

		velocity = Vector2.ZERO

		movement_timer -= delta

		if movement_timer <= 0.0:
			start_hopping()


# ==========================================
# START HOPPING
# ==========================================

func start_hopping() -> void:

	var random_angle := randf_range(0.0, TAU)

	var random_distance := randf_range(
		wander_radius * 0.3,
		wander_radius
	)

	var random_direction := Vector2(
		cos(random_angle),
		sin(random_angle)
	)

	target_position = starting_position + (
		random_direction * random_distance
	)

	is_hopping = true

	movement_timer = randf_range(
		hop_duration_min,
		hop_duration_max
	)

	animated_sprite.flip_h = random_direction.x < 0

	animated_sprite.play("hop")


# ==========================================
# MOVE TOWARD TARGET
# ==========================================

func hop_toward_target(delta: float) -> void:

	var direction := global_position.direction_to(
		target_position
	)

	velocity = direction * hop_speed

	move_and_slide()

	movement_timer -= delta

	if global_position.distance_to(target_position) < 8.0:
		stop_hopping()
		return

	if movement_timer <= 0.0:
		stop_hopping()
		return

	if is_on_wall():
		stop_hopping()


# ==========================================
# STOP HOPPING
# ==========================================

func stop_hopping() -> void:

	is_hopping = false

	velocity = Vector2.ZERO

	movement_timer = randf_range(
		idle_duration_min,
		idle_duration_max
	)

	animated_sprite.play("idle")
