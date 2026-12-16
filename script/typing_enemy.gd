
extends CharacterBody2D

signal defeated

# ==========================================
# ENEMY SETTINGS
# ==========================================

@export var chase_speed: float = 28.0
@export var contact_distance: float = 20.0
@export var damage_amount: int = 2
@export var animation_speed_multiplier: float = 1.5

const PROJECTILE_RETRY_TIMEOUT: float = 3.0

# WORD LABEL SETTINGS
const WORD_FONT_SIZE: int = 10
const WORD_LABEL_HEIGHT: float = 20.0
const WORD_MIN_WIDTH: float = 80.0
const WORD_WIDTH_PER_LETTER: float = 8.0
const WORD_PANEL_HEIGHT: float = 25.0
const WORD_VERTICAL_OFFSET: float = -55.0

# WORD COLORS
const COMPLETED_COLOR := "#36C76A"
const NEXT_LETTER_COLOR := "#FFD166"
const REMAINING_COLOR := "#FFFFFF"
const ERROR_COLOR := "#FF4545"

# WORD PANEL COLORS
const PANEL_COLOR := "#18212B"
const PANEL_BORDER_COLOR := "#D9B86C"


# ==========================================
# ENEMY VARIABLES
# ==========================================

var word := ""
var progress := 0

var is_dying := false
var is_spawning := true
var defeated_emitted := false
var death_animation_started := false

var target_player: CharacterBody2D = null

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var word_label: RichTextLabel
var word_panel: Panel

var error_display_id := 0


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	add_to_group("typing_enemies")

	animated_sprite.speed_scale = animation_speed_multiplier

	create_word_label()
	update_word_label()

	if animated_sprite.sprite_frames.has_animation("spawn"):

		animated_sprite.play("spawn")

		await get_tree().create_timer(
			get_animation_duration("spawn")
		).timeout

	if not is_inside_tree() or is_dying:
		return

	is_spawning = false

	if animated_sprite.sprite_frames.has_animation("run"):
		animated_sprite.play("run")


func configure(new_word: String, player_target: CharacterBody2D) -> void:

	word = new_word.to_lower()
	progress = 0
	target_player = player_target

	if is_node_ready():
		update_word_label()


# ==========================================
# WORD LABEL CREATION
# ==========================================

func create_word_label() -> void:

	word_panel = Panel.new()
	add_child(word_panel)

	word_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel_style := StyleBoxFlat.new()

	panel_style.bg_color = Color(PANEL_COLOR)
	panel_style.border_color = Color(PANEL_BORDER_COLOR)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(5)

	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	panel_style.shadow_size = 2
	panel_style.shadow_offset = Vector2(0, 1)

	word_panel.add_theme_stylebox_override(
		"panel",
		panel_style
	)

	word_panel.size = Vector2(
		WORD_MIN_WIDTH,
		WORD_PANEL_HEIGHT
	)

	word_panel.position = Vector2(
		-WORD_MIN_WIDTH / 2.0,
		WORD_VERTICAL_OFFSET
	)

	word_panel.z_index = 10

	word_label = RichTextLabel.new()
	word_panel.add_child(word_label)

	word_label.position = Vector2(3, 2)

	word_label.size = Vector2(
		WORD_MIN_WIDTH - 6,
		WORD_LABEL_HEIGHT
	)

	word_label.bbcode_enabled = true
	word_label.fit_content = false
	word_label.scroll_active = false
	word_label.autowrap_mode = TextServer.AUTOWRAP_OFF

	word_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	word_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	word_label.add_theme_font_size_override(
		"normal_font_size",
		WORD_FONT_SIZE
	)

	word_label.add_theme_color_override(
		"default_color",
		Color(REMAINING_COLOR)
	)

	word_label.add_theme_color_override(
		"font_outline_color",
		Color("#101820")
	)

	word_label.add_theme_constant_override(
		"outline_size",
		2
	)


# ==========================================
# WORD LABEL POSITION AND WIDTH
# ==========================================

func adjust_word_label_width() -> void:

	if not is_instance_valid(word_label):
		return

	if not is_instance_valid(word_panel):
		return

	var required_width = maxf(
		WORD_MIN_WIDTH,
		word.length() * WORD_WIDTH_PER_LETTER + 16.0
	)

	word_panel.size = Vector2(
		required_width,
		WORD_PANEL_HEIGHT
	)

	word_panel.position = Vector2(
		-required_width / 2.0,
		WORD_VERTICAL_OFFSET
	)

	word_label.size = Vector2(
		required_width - 6,
		WORD_LABEL_HEIGHT
	)


# ==========================================
# UPDATE WORD DISPLAY
# ==========================================

func update_word_label() -> void:

	if not is_instance_valid(word_label):
		return

	if word.is_empty():
		return

	adjust_word_label_width()

	var completed = word.substr(0, progress).to_upper()

	var next_letter := ""

	if progress < word.length():
		next_letter = word.substr(progress, 1).to_upper()

	var remaining := ""

	if progress + 1 < word.length():
		remaining = word.substr(progress + 1).to_upper()

	word_label.clear()

	if completed != "":
		word_label.append_text(
			"[color=" + COMPLETED_COLOR + "]" +
			completed +
			"[/color]"
		)

	if next_letter != "":
		word_label.append_text(
			"[color=" + NEXT_LETTER_COLOR + "]" +
			next_letter +
			"[/color]"
		)

	if remaining != "":
		word_label.append_text(
			"[color=" + REMAINING_COLOR + "]" +
			remaining +
			"[/color]"
		)


# ==========================================
# ENEMY MOVEMENT
# ==========================================

func _physics_process(_delta: float) -> void:

	if is_dying or is_spawning:
		return

	if not is_instance_valid(target_player):
		velocity = Vector2.ZERO
		return

	var distance = global_position.distance_to(
		target_player.global_position
	)

	if distance <= contact_distance:
		reach_player()
		return

	var direction = (
		target_player.global_position - global_position
	).normalized()

	velocity = direction * chase_speed

	animated_sprite.flip_h = direction.x < 0

	if animated_sprite.sprite_frames.has_animation("run"):
		if animated_sprite.animation != "run":
			animated_sprite.play("run")

	move_and_slide()


# ==========================================
# PLAYER CONTACT
# ==========================================

func reach_player() -> void:

	if is_dying:
		return

	if not is_instance_valid(target_player):
		return

	is_dying = true
	remove_from_group("typing_enemies")

	velocity = Vector2.ZERO

	var collision = get_node_or_null("CollisionShape2D")

	if collision:
		collision.set_deferred("disabled", true)

	animated_sprite.flip_h = (
		target_player.global_position.x < global_position.x
	)

	if animated_sprite.sprite_frames.has_animation("attack"):

		animated_sprite.play("attack")

		AudioManager.play_enemy_attack_sfx()

		await get_tree().create_timer(
			get_animation_duration("attack")
		).timeout

	if not is_inside_tree():
		return

	if is_instance_valid(target_player):
		target_player.take_damage(damage_amount)
		print("Pawn attacked Gato! Damage: ", damage_amount)

	emit_defeated_once()
	queue_free()


# ==========================================
# TYPING SYSTEM
# ==========================================

func get_next_letter() -> String:

	if progress >= word.length():
		return ""

	return word.substr(progress, 1)


func type_letter(letter: String) -> void:

	if is_dying or word.is_empty():
		return

	var expected_letter = get_next_letter()

	if letter == expected_letter:
		progress += 1
		update_word_label()
	else:
		show_typing_error()

	if progress >= word.length():
		defeat_enemy()


func show_typing_error() -> void:

	if not is_instance_valid(word_label):
		return

	AudioManager.play_wrong_letter_sfx()

	error_display_id += 1

	var current_error_id = error_display_id

	word_label.clear()

	word_label.append_text(
		"[color=" + ERROR_COLOR + "]" +
		word.to_upper() +
		"[/color]"
	)

	await get_tree().create_timer(0.2).timeout

	if not is_inside_tree():
		return

	if current_error_id != error_display_id:
		return

	if is_dying:
		return

	update_word_label()


# ==========================================
# ENEMY DEFEAT
# ==========================================

func defeat_enemy() -> void:

	if is_dying:
		return

	is_dying = true
	remove_from_group("typing_enemies")

	velocity = Vector2.ZERO

	var collision = get_node_or_null("CollisionShape2D")

	if collision:
		collision.set_deferred("disabled", true)

	print("Word completed! Requesting projectile attack.")

	if is_instance_valid(target_player):

		if target_player.has_method("attack_target"):
			target_player.attack_target(self)
			projectile_retry_fallback()

		else:
			await remove_enemy()

	else:
		await remove_enemy()


# ==========================================
# PROJECTILE RETRY FALLBACK
# ==========================================

func projectile_retry_fallback() -> void:

	await get_tree().create_timer(PROJECTILE_RETRY_TIMEOUT).timeout

	if not is_inside_tree():
		return

	if death_animation_started:
		return

	if not is_dying:
		return

	print("Projectile missed! Restoring pawn.")

	is_dying = false
	add_to_group("typing_enemies")

	var collision = get_node_or_null("CollisionShape2D")

	if collision:
		collision.set_deferred("disabled", false)

	progress = maxi(0, word.length() - 1)

	update_word_label()

	if animated_sprite.sprite_frames.has_animation("run"):
		animated_sprite.play("run")


# ==========================================
# PROJECTILE HIT
# ==========================================

func receive_projectile_hit(hit_enemy: Node2D) -> void:

	if hit_enemy != self:
		return

	if not is_inside_tree():
		return

	if death_animation_started:
		return

	is_dying = true

	remove_from_group("typing_enemies")

	velocity = Vector2.ZERO

	var collision = get_node_or_null("CollisionShape2D")

	if collision:
		collision.set_deferred("disabled", true)

	death_animation_started = true

	AudioManager.play_projectile_hit_sfx()

	print("Projectile successfully hit pawn: ", name)

	await remove_enemy()


# ==========================================
# REMOVE ENEMY
# ==========================================

func remove_enemy() -> void:

	if not is_inside_tree():
		return

	if death_animation_started and not is_dying:
		return

	death_animation_started = true
	is_dying = true

	remove_from_group("typing_enemies")

	velocity = Vector2.ZERO

	var collision = get_node_or_null("CollisionShape2D")

	if collision:
		collision.set_deferred("disabled", true)

	if animated_sprite.sprite_frames.has_animation("death"):

		animated_sprite.play("death")

		await get_tree().create_timer(
			get_animation_duration("death")
		).timeout

	if not is_inside_tree():
		return

	emit_defeated_once()
	queue_free()


# ==========================================
# DEFEATED SIGNAL
# ==========================================

func emit_defeated_once() -> void:

	if defeated_emitted:
		return

	defeated_emitted = true
	defeated.emit()


# ==========================================
# ANIMATION DURATION
# ==========================================

func get_animation_duration(animation_name: String) -> float:

	var frames = animated_sprite.sprite_frames
	var total_duration := 0.0

	for i in range(frames.get_frame_count(animation_name)):

		total_duration += frames.get_frame_duration(
			animation_name,
			i
		)

	var fps = frames.get_animation_speed(animation_name)

	return total_duration / maxf(
		fps * absf(animated_sprite.speed_scale),
		0.01
	)
