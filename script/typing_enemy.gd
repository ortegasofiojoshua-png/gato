
extends CharacterBody2D

signal defeated

# ==========================================
# ENEMY SETTINGS
# ==========================================

@export var chase_speed: float = 55.0
@export var contact_distance: float = 30.0
@export var damage_amount: int = 2

# ==========================================
# ENEMY VARIABLES
# ==========================================

var word := ""
var progress := 0

var is_dying := false
var is_spawning := true

var target_player: CharacterBody2D = null

@onready var animated_sprite: AnimatedSprite2D = (
	$AnimatedSprite2D
)

var word_label: Label


# ==========================================
# INITIALIZATION
# ==========================================

func _ready():

	add_to_group("typing_enemies")

	create_word_label()

	# Play spawn animation first
	if animated_sprite.sprite_frames.has_animation("spawn"):

		animated_sprite.play("spawn")

		var duration = get_animation_duration("spawn")

		await get_tree().create_timer(duration).timeout

	# Begin chasing after spawn animation
	if not is_dying:

		is_spawning = false

		if animated_sprite.sprite_frames.has_animation("run"):
			animated_sprite.play("run")


# ==========================================
# SET ENEMY WORD AND PLAYER TARGET
# ==========================================

func configure(new_word: String, player_target: CharacterBody2D):

	word = new_word.to_lower()
	progress = 0
	target_player = player_target

	update_word_label()


# ==========================================
# CREATE WORD LABEL
# ==========================================

func create_word_label():

	word_label = Label.new()

	add_child(word_label)

	word_label.position = Vector2(-55, -70)
	word_label.size = Vector2(110, 30)

	word_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	word_label.add_theme_font_size_override(
		"font_size", 20
	)

	word_label.add_theme_color_override(
		"font_color", Color.WHITE
	)

	word_label.add_theme_color_override(
		"font_outline_color", Color.BLACK
	)

	word_label.add_theme_constant_override(
		"outline_size", 5
	)

	word_label.z_index = 10


# ==========================================
# ENEMY CHASE MOVEMENT
# ==========================================

func _physics_process(delta):

	if is_dying or is_spawning:
		return

	if not is_instance_valid(target_player):
		velocity = Vector2.ZERO
		return

	# Check distance from Gato
	var distance = global_position.distance_to(
		target_player.global_position
	)

	# Enemy reached the player
	if distance <= contact_distance:

		reach_player()
		return

	# Move toward Gato
	var direction = (
		target_player.global_position - global_position
	).normalized()

	velocity = direction * chase_speed

	# Face movement direction
	if direction.x < 0:
		animated_sprite.flip_h = true
	elif direction.x > 0:
		animated_sprite.flip_h = false

	# Run animation
	if animated_sprite.sprite_frames.has_animation("run"):
		if animated_sprite.animation != "run":
			animated_sprite.play("run")

	move_and_slide()


# ==========================================
# ENEMY REACHES PLAYER
# ==========================================

func reach_player():

	if is_dying:
		return

	if not is_instance_valid(target_player):
		return

	is_dying = true

	velocity = Vector2.ZERO

	# Deal 2 damage to Gato
	target_player.take_damage(damage_amount)

	print("Enemy reached Gato! Damage: ", damage_amount)

	# Remove enemy after attack
	await remove_enemy()


# ==========================================
# GET NEXT REQUIRED LETTER
# ==========================================

func get_next_letter() -> String:

	if progress >= word.length():
		return ""

	return word.substr(progress, 1)


# ==========================================
# PROCESS PLAYER TYPING
# ==========================================

func type_letter(letter: String):

	if is_dying or word.is_empty():
		return

	var expected_letter = get_next_letter()

	if letter == expected_letter:

		progress += 1

	else:

		progress = 0

	update_word_label()

	# Word completed
	if progress >= word.length():

		defeat_enemy()


# ==========================================
# UPDATE WORD DISPLAY
# ==========================================

func update_word_label():

	if not is_instance_valid(word_label):
		return

	var completed = word.substr(
		0, progress
	).to_upper()

	var remaining = word.substr(
		progress
	)

	word_label.text = completed + remaining


# ==========================================
# ENEMY DEFEATED BY TYPING
# ==========================================

func defeat_enemy():

	if is_dying:
		return

	is_dying = true

	remove_from_group("typing_enemies")

	velocity = Vector2.ZERO

	remove_enemy()


# ==========================================
# REMOVE ENEMY
# ==========================================

func remove_enemy():

	if not is_inside_tree():
		return

	var collision = get_node_or_null("CollisionShape2D")

	if collision:
		collision.set_deferred("disabled", true)

	if animated_sprite.sprite_frames.has_animation("death"):

		animated_sprite.play("death")

		await get_tree().create_timer(
			get_animation_duration("death")
		).timeout

	defeated.emit()

	queue_free()


# ==========================================
# GET ANIMATION DURATION
# ==========================================

func get_animation_duration(animation_name: String) -> float:

	var frames = animated_sprite.sprite_frames

	var total_duration := 0.0

	for i in range(
		frames.get_frame_count(animation_name)
	):

		total_duration += frames.get_frame_duration(
			animation_name, i
		)

	var fps = frames.get_animation_speed(
		animation_name
	)

	return total_duration / maxf(
		fps * absf(animated_sprite.speed_scale),
		0.01
	)
	
