
extends CharacterBody2D

enum RabbitState {
	IDLE,
	HOPPING,
	FLEEING
}

@export_group("Movement")
@export var hop_speed: float = 35.0
@export var run_speed: float = 90.0
@export var wander_radius: float = 100.0

@export_group("Behavior")
@export var idle_min: float = 2.0
@export var idle_max: float = 5.0
@export var flee_distance: float = 160.0

@export_group("Collision Recovery")
@export var stuck_time: float = 0.6
@export var escape_attempts: int = 8

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = $DetectionArea

var state: RabbitState = RabbitState.IDLE

var home_position: Vector2
var target_position: Vector2
var player: Node2D = null

var timer: float = 0.0
var facing_left: bool = false
var blocked_timer: float = 0.0
var escape_direction: Vector2 = Vector2.ZERO


func _ready() -> void:
	randomize()

	home_position = global_position

	detection_area.body_entered.connect(_on_body_entered)
	detection_area.body_exited.connect(_on_body_exited)

	start_idle()


func _physics_process(delta: float) -> void:
	timer -= delta

	match state:
		RabbitState.IDLE:
			velocity = Vector2.ZERO

			if timer <= 0.0:
				choose_destination()

		RabbitState.HOPPING:
			move_towards_destination()

		RabbitState.FLEEING:
			escape_player()

	move_and_slide()
	check_if_stuck(delta)
	update_animation()


# -------------------------
# IDLE
# -------------------------

func start_idle() -> void:
	state = RabbitState.IDLE
	velocity = Vector2.ZERO
	blocked_timer = 0.0
	timer = randf_range(idle_min, idle_max)


# -------------------------
# WANDERING
# -------------------------

func choose_destination() -> void:
	for i in range(escape_attempts):
		var offset = Vector2(
			randf_range(-wander_radius, wander_radius),
			randf_range(-wander_radius, wander_radius)
		)

		var candidate = home_position + offset

		if not test_move(
			global_transform,
			candidate - global_position
		):
			target_position = candidate
			state = RabbitState.HOPPING
			blocked_timer = 0.0
			return

	start_idle()


func move_towards_destination() -> void:
	var direction = global_position.direction_to(target_position)

	velocity = direction * hop_speed
	update_facing(direction)

	if global_position.distance_to(target_position) < 5.0:
		start_idle()


# -------------------------
# FLEEING
# -------------------------

func escape_player() -> void:
	if not is_instance_valid(player):
		player = null
		start_idle()
		return

	var direction = player.global_position.direction_to(global_position)

	if direction.length_squared() < 0.01:
		direction = Vector2.RIGHT

	if escape_direction == Vector2.ZERO:
		escape_direction = direction.normalized()

	velocity = escape_direction * run_speed
	update_facing(escape_direction)

	if global_position.distance_to(player.global_position) >= flee_distance:
		player = null
		escape_direction = Vector2.ZERO
		start_idle()


# -------------------------
# COLLISION RECOVERY
# -------------------------

func check_if_stuck(delta: float) -> void:
	if state == RabbitState.IDLE:
		blocked_timer = 0.0
		return

	if get_slide_collision_count() > 0:
		blocked_timer += delta
	else:
		blocked_timer = 0.0

	if blocked_timer >= stuck_time:
		blocked_timer = 0.0

		if state == RabbitState.HOPPING:
			choose_destination()

		elif state == RabbitState.FLEEING:
			find_escape_direction()


func find_escape_direction() -> void:
	if not is_instance_valid(player):
		player = null
		start_idle()
		return

	var away_direction = player.global_position.direction_to(global_position).normalized()

	var directions = [
		away_direction,
		away_direction.rotated(PI / 4),
		away_direction.rotated(-PI / 4),
		away_direction.rotated(PI / 2),
		away_direction.rotated(-PI / 2),
		away_direction.rotated(3 * PI / 4),
		away_direction.rotated(-3 * PI / 4),
		-away_direction
	]

	directions.shuffle()

	for direction in directions:
		var test_offset = direction * 35.0

		if not test_move(global_transform, test_offset):
			escape_direction = direction
			return

	# No clear direction found.
	# Try again after a short delay.
	escape_direction = Vector2.ZERO
	timer = 0.5


# -------------------------
# DIRECTION
# -------------------------

func update_facing(direction: Vector2) -> void:
	if direction.x < -0.1:
		facing_left = true
	elif direction.x > 0.1:
		facing_left = false


# -------------------------
# ANIMATIONS
# -------------------------

func update_animation() -> void:
	if state == RabbitState.FLEEING:
		if facing_left:
			sprite.play("run left")
		else:
			sprite.play("run right")

	elif state == RabbitState.HOPPING:
		if facing_left:
			sprite.play("walk left")
		else:
			sprite.play("walk right")

	else:
		if facing_left:
			sprite.play("idle left")
		else:
			sprite.play("idle right")


# -------------------------
# PLAYER DETECTION
# -------------------------

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body
		escape_direction = Vector2.ZERO
		state = RabbitState.FLEEING


func _on_body_exited(body: Node2D) -> void:
	if body == player:
		player = null
		escape_direction = Vector2.ZERO

		if state == RabbitState.FLEEING:
			start_idle()
