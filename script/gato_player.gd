
extends CharacterBody2D

signal died
signal death_animation_finished

const PROJECTILE_SCENE = preload("res://scenes/projectile.tscn")

@export var max_health: int = 100
@export var animation_speed_multiplier: float = 1.5

@export var regeneration_delay: float = 8.0
@export var regeneration_interval: float = 4.0
@export var regeneration_amount: int = 2

# VISUAL FEEDBACK SETTINGS
const DAMAGE_FLASH_COLOR := Color(1.0, 0.88, 0.88, 1.0)
const HEALING_FLASH_COLOR := Color(1.0, 0.75, 0.15, 1.0)

const DAMAGE_FLASH_DURATION: float = 0.18
const HEALING_FLASH_DURATION: float = 0.3
const HEALTH_BAR_TWEEN_DURATION: float = 0.2

var current_health: int = 100
var is_dead: bool = false
var is_attacking: bool = false
var is_hit: bool = false
var is_dialogue_locked: bool = false

const speed = 100.0
var current_dir = "none"

var projectile_queue: Array[Node2D] = []
var is_processing_projectile_queue = false
var regeneration_timer_id = 0

var feedback_tween: Tween
var health_bar_tween: Tween
var flash_material: ShaderMaterial

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var projectile_marker: Marker2D = $ProjectileMarker
@onready var health_bar: ProgressBar = $HealthBar


func _ready():
	add_to_group("player")

	current_health = max_health

	health_bar.min_value = 0
	health_bar.max_value = max_health
	health_bar.value = current_health
	health_bar.visible = false

	animated_sprite.speed_scale = animation_speed_multiplier

	setup_flash_shader()


# ==========================================
# FLASH SHADER SETUP
# ==========================================

func setup_flash_shader() -> void:

	var flash_shader := Shader.new()

	flash_shader.code = """
shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 original = texture(TEXTURE, UV) * COLOR;

	vec3 flashed_color = mix(
		original.rgb,
		flash_color.rgb,
		flash_amount
	);

	COLOR = vec4(flashed_color, original.a);
}
"""

	flash_material = ShaderMaterial.new()
	flash_material.shader = flash_shader

	flash_material.set_shader_parameter(
		"flash_amount",
		0.0
	)

	animated_sprite.material = flash_material


# ==========================================
# DIALOGUE MOVEMENT LOCK
# ==========================================

func set_dialogue_locked(locked: bool) -> void:

	if is_dead:
		return

	is_dialogue_locked = locked

	if locked:
		velocity = Vector2.ZERO
		projectile_queue.clear()
		AudioManager.stop_player_run_sfx()

	else:
		if not is_attacking and not is_hit:
			animated_sprite.play("idle")


# ==========================================
# MOVEMENT
# ==========================================

func _physics_process(_delta):

	if is_dead or is_attacking or is_hit or is_dialogue_locked:

		velocity = Vector2.ZERO
		AudioManager.stop_player_run_sfx()
		move_and_slide()
		return

	player_movement()


func player_movement():

	if Input.is_action_pressed("ui_right"):

		current_dir = "right"
		play_anim(1)
		velocity.x = speed
		velocity.y = 0

	elif Input.is_action_pressed("ui_left"):

		current_dir = "left"
		play_anim(1)
		velocity.x = -speed
		velocity.y = 0

	elif Input.is_action_pressed("ui_down"):

		current_dir = "down"
		play_anim(1)
		velocity.y = speed
		velocity.x = 0

	elif Input.is_action_pressed("ui_up"):

		current_dir = "up"
		play_anim(1)
		velocity.y = -speed
		velocity.x = 0

	else:

		play_anim(0)
		velocity.x = 0
		velocity.y = 0

	move_and_slide()


func play_anim(movement):

	var dir = current_dir

	if dir == "right":
		animated_sprite.flip_h = false

	elif dir == "left":
		animated_sprite.flip_h = true

	if movement == 1:

		if animated_sprite.sprite_frames.has_animation("run"):
			animated_sprite.play("run")

		AudioManager.play_player_run_sfx()

	else:

		if animated_sprite.sprite_frames.has_animation("idle"):
			animated_sprite.play("idle")

		AudioManager.stop_player_run_sfx()


# ==========================================
# HEALTH BAR
# ==========================================

func show_health_bar():

	health_bar.visible = true
	update_health_bar()


func hide_health_bar():

	health_bar.visible = false


func update_health_bar():

	if not is_instance_valid(health_bar):
		return

	if health_bar_tween and health_bar_tween.is_running():
		health_bar_tween.kill()

	health_bar_tween = create_tween()

	health_bar_tween.tween_property(
		health_bar,
		"value",
		current_health,
		HEALTH_BAR_TWEEN_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


# ==========================================
# DAMAGE AND HEALING VISUAL EFFECTS
# ==========================================

func play_damage_flash() -> void:

	if is_dead or not is_instance_valid(animated_sprite):
		return

	if feedback_tween and feedback_tween.is_running():
		feedback_tween.kill()

	flash_material.set_shader_parameter(
		"flash_color",
		DAMAGE_FLASH_COLOR
	)

	flash_material.set_shader_parameter(
		"flash_amount",
		0.0
	)

	feedback_tween = create_tween()

	feedback_tween.tween_method(
		set_flash_amount,
		0.0,
		0.9,
		0.04
	)

	feedback_tween.tween_method(
		set_flash_amount,
		0.9,
		0.0,
		DAMAGE_FLASH_DURATION
	)


func play_healing_flash() -> void:

	if is_dead or not is_instance_valid(animated_sprite):
		return

	if feedback_tween and feedback_tween.is_running():
		feedback_tween.kill()

	flash_material.set_shader_parameter(
		"flash_color",
		HEALING_FLASH_COLOR
	)

	flash_material.set_shader_parameter(
		"flash_amount",
		0.0
	)

	feedback_tween = create_tween()

	feedback_tween.tween_method(
		set_flash_amount,
		0.0,
		0.85,
		0.08
	)

	feedback_tween.tween_method(
		set_flash_amount,
		0.85,
		0.0,
		HEALING_FLASH_DURATION
	)


func set_flash_amount(amount: float) -> void:

	if is_instance_valid(flash_material):
		flash_material.set_shader_parameter(
			"flash_amount",
			amount
		)


# ==========================================
# HEALTH REGENERATION
# ==========================================

func reset_regeneration_timer():

	if is_dead:
		return

	regeneration_timer_id += 1

	var current_timer_id = regeneration_timer_id

	start_regeneration_timer(
		current_timer_id,
		regeneration_delay
	)


func start_regeneration_timer(timer_id: int, wait_time: float):

	await get_tree().create_timer(wait_time).timeout

	if timer_id != regeneration_timer_id or is_dead:
		return

	if current_health >= max_health:
		return

	var previous_health = current_health

	current_health = mini(
		current_health + regeneration_amount,
		max_health
	)

	update_health_bar()

	if current_health > previous_health:
		play_healing_flash()

	print("Gato regenerated health: ", current_health)

	if current_health < max_health:

		start_regeneration_timer(
			timer_id,
			regeneration_interval
		)


# ==========================================
# ATTACK SYSTEM
# ==========================================

func attack_target(target: Node2D):

	if is_dead or is_dialogue_locked or not is_instance_valid(target):
		return

	projectile_queue.append(target)

	if not is_processing_projectile_queue:
		call_deferred("_process_projectile_queue")


func _process_projectile_queue():

	if is_processing_projectile_queue or is_dead or is_dialogue_locked:
		return

	is_processing_projectile_queue = true

	while projectile_queue.size() > 0:

		if is_dead or is_dialogue_locked:
			projectile_queue.clear()
			break

		var target = projectile_queue.pop_front()

		if not is_instance_valid(target):
			continue

		velocity = Vector2.ZERO

		AudioManager.stop_player_run_sfx()

		if target.global_position.x > global_position.x:
			animated_sprite.flip_h = false
		else:
			animated_sprite.flip_h = true

		if animated_sprite.sprite_frames.has_animation("attack"):

			is_attacking = true
			animated_sprite.play("attack")

			AudioManager.play_player_attack_sfx()

			await get_animation_duration("attack")

			is_attacking = false

		if is_dead or is_dialogue_locked:
			projectile_queue.clear()
			break

		if not is_instance_valid(target):
			continue

		var projectile = PROJECTILE_SCENE.instantiate()

		get_parent().add_child(projectile)

		projectile.global_position = projectile_marker.global_position

		projectile.hit_target.connect(
			target.receive_projectile_hit
		)

		projectile.launch(target)

	is_attacking = false
	is_processing_projectile_queue = false

	if not is_dead and not is_hit and not is_dialogue_locked:
		animated_sprite.play("idle")


# ==========================================
# TAKE DAMAGE
# ==========================================

func take_damage(amount: int):

	if is_dead or amount <= 0:
		return

	reset_regeneration_timer()

	current_health = maxi(
		0,
		current_health - amount
	)

	update_health_bar()

	print("Gato health: ", current_health)

	AudioManager.play_player_hit_sfx()

	play_damage_flash()

	if current_health <= 0:
		player_death()
		return

	if not is_attacking:
		play_hit_animation()


func play_hit_animation():

	if is_dead or is_attacking or is_hit or is_dialogue_locked:
		return

	if not animated_sprite.sprite_frames.has_animation("hit"):
		return

	is_hit = true
	animated_sprite.play("hit")

	await get_animation_duration("hit")

	is_hit = false

	if not is_dead and not is_attacking:
		animated_sprite.play("idle")


# ==========================================
# PLAYER DEATH
# ==========================================

func player_death():

	if is_dead:
		return

	is_dead = true
	is_dialogue_locked = false

	regeneration_timer_id += 1

	velocity = Vector2.ZERO

	is_attacking = false
	is_hit = false

	projectile_queue.clear()

	AudioManager.stop_player_run_sfx()

	if feedback_tween and feedback_tween.is_running():
		feedback_tween.kill()

	if health_bar_tween and health_bar_tween.is_running():
		health_bar_tween.kill()

	set_flash_amount(0.0)

	set_physics_process(false)

	died.emit()

	var collision_shape = get_node_or_null("CollisionShape2D")

	if collision_shape:
		collision_shape.set_deferred("disabled", true)

	if animated_sprite.sprite_frames.has_animation("death"):

		animated_sprite.play("death")

		await get_animation_duration("death")

	animated_sprite.visible = false
	health_bar.visible = false

	death_animation_finished.emit()


# ==========================================
# ANIMATION DURATION
# ==========================================

func get_animation_duration(animation_name: String):

	if not animated_sprite.sprite_frames.has_animation(animation_name):
		return

	var frames = animated_sprite.sprite_frames
	var duration := 0.0

	for i in range(frames.get_frame_count(animation_name)):

		duration += frames.get_frame_duration(
			animation_name,
			i
		)

	var fps = frames.get_animation_speed(animation_name)
	var speed_scale = absf(animated_sprite.speed_scale)

	var total_time = duration / maxf(
		fps * speed_scale,
		0.01
	)

	await get_tree().create_timer(
		maxf(total_time, 0.1)
	).timeout


# ==========================================
# DEBUG DAMAGE
# ==========================================

func _input(event):

	# Press F9 to make Gato take 10 damage for testing.
	if event is InputEventKey and event.pressed and not event.echo:

		if event.keycode == KEY_F9:
			take_damage(10)
