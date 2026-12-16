
extends Node2D

signal batch_wait_finished
signal wave_cleared

const SPAWN_SCENE = preload("res://scenes/spawns.tscn")

# ==========================================
# NODE REFERENCES
# ==========================================

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var villain: CharacterBody2D = $villain
@onready var encounter_zone: Area2D = $EncounterZone
@onready var spawn_points: Node2D = $EncounterZone/SpawnPoints
@onready var portal: Area2D = $portal

# FOREST GUIDE NPC
@onready var forest_guide = $ForestGuide
@onready var dialogue_ui = $DialogueUI

# GAME OVER SCREEN
@onready var game_over_screen = $GameOver


# ==========================================
# WAVE SETTINGS
# ==========================================

const WAVE_SIZES: Array[int] = [5, 8, 12]
const BATCH_SIZES: Array[int] = [1, 2, 3]


# ==========================================
# FOREST WORDS
# ==========================================

const FOREST_WORDS: Array[String] = [
	"cat", "sun", "tree", "leaf", "frog",
	"bird", "fish", "bug", "ant", "bee",
	"fox", "log", "mud", "fern", "nest",
	"rain", "wind", "seed", "root", "bark",
	"moss", "deer", "duck", "owl", "rock"
]


# ==========================================
# ENEMY SETTINGS
# ==========================================

const ENEMY_SPEED: float = 30.0
const ENEMY_DAMAGE: int = 3
const SUMMON_INTERVAL: float = 8.0


# ==========================================
# ENCOUNTER VARIABLES
# ==========================================

var encounter_started := false
var encounter_finished := false
var encounter_finishing := false
var game_over := false

var current_target = null
var current_wave := 0
var word_index := 0
var spawn_point_index := 0

var active_enemy_count := 0
var wave_remaining := 0
var wave_total := 0

var waiting_for_batch := false
var batch_wait_id := 0

var portal_transition_started := false


# ==========================================
# UI VARIABLES
# ==========================================

var status_label: Label
var wave_label: Label
var enemy_count_label: Label
var wave_progress_bar: ProgressBar

var typing_panel: PanelContainer
var typing_status_label: Label
var target_word_label: RichTextLabel


# ==========================================
# TYPING FEEDBACK
# ==========================================

var typing_feedback_tween: Tween
var word_completion_feedback_active := false

const CORRECT_FLASH_COLOR := Color("#B9F5A8")
const WRONG_FLASH_COLOR := Color("#FF7777")
const COMPLETE_FLASH_COLOR := Color("#FFD76A")

const FEEDBACK_FLASH_DURATION := 0.13


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	if not forest_guide.dialogue_requested.is_connected(
		_on_forest_guide_dialogue_requested
	):
		forest_guide.dialogue_requested.connect(
			_on_forest_guide_dialogue_requested
		)

	if not dialogue_ui.dialogue_finished.is_connected(
		_on_dialogue_finished
	):
		dialogue_ui.dialogue_finished.connect(
			_on_dialogue_finished
		)

	_create_status_ui()

	encounter_zone.body_entered.connect(
		_on_player_entered_zone
	)

	player.died.connect(_on_player_died)

	portal.portal_entered.connect(
		_on_portal_entered
	)

	villain.visible = false

	portal.visible = true
	portal.set_process(false)
	portal.set_physics_process(false)


# ==========================================
# FOREST GUIDE DIALOGUE
# ==========================================

func _on_forest_guide_dialogue_requested() -> void:

	if game_over or encounter_started:
		return

	player.set_dialogue_locked(true)
	dialogue_ui.start_dialogue()


func _on_dialogue_finished() -> void:

	player.set_dialogue_locked(false)
	forest_guide.finish_dialogue()


# ==========================================
# CREATE HUD
# ==========================================

func _create_status_ui() -> void:

	var canvas := CanvasLayer.new()
	add_child(canvas)

	status_label = Label.new()
	canvas.add_child(status_label)

	status_label.position = Vector2(24, 24)
	status_label.size = Vector2(600, 40)

	status_label.add_theme_font_size_override("font_size", 22)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	status_label.add_theme_color_override("font_outline_color", Color.BLACK)
	status_label.add_theme_constant_override("outline_size", 5)

	status_label.text = ""

	wave_label = Label.new()
	canvas.add_child(wave_label)

	wave_label.position = Vector2(24, 75)
	wave_label.size = Vector2(320, 30)

	wave_label.add_theme_font_size_override("font_size", 20)
	wave_label.add_theme_color_override("font_color", Color.WHITE)
	wave_label.add_theme_color_override("font_outline_color", Color.BLACK)
	wave_label.add_theme_constant_override("outline_size", 4)

	wave_label.text = "WAVE 1 / 3"

	enemy_count_label = Label.new()
	canvas.add_child(enemy_count_label)

	enemy_count_label.position = Vector2(24, 108)
	enemy_count_label.size = Vector2(320, 25)

	enemy_count_label.add_theme_font_size_override("font_size", 16)
	enemy_count_label.add_theme_color_override("font_color", Color.WHITE)
	enemy_count_label.add_theme_color_override("font_outline_color", Color.BLACK)
	enemy_count_label.add_theme_constant_override("outline_size", 4)

	enemy_count_label.text = "Enemies remaining: 0 / 0"

	wave_progress_bar = ProgressBar.new()
	canvas.add_child(wave_progress_bar)

	wave_progress_bar.position = Vector2(24, 140)
	wave_progress_bar.size = Vector2(300, 14)

	wave_progress_bar.min_value = 0
	wave_progress_bar.max_value = 1
	wave_progress_bar.value = 0
	wave_progress_bar.show_percentage = false

	var background_style := StyleBoxFlat.new()
	background_style.bg_color = Color("#303030")
	background_style.set_corner_radius_all(5)

	wave_progress_bar.add_theme_stylebox_override(
		"background",
		background_style
	)

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color("#36C76A")
	fill_style.set_corner_radius_all(5)

	wave_progress_bar.add_theme_stylebox_override(
		"fill",
		fill_style
	)

	wave_label.visible = false
	enemy_count_label.visible = false
	wave_progress_bar.visible = false

	create_typing_hud(canvas)


# ==========================================
# TYPING HUD
# ==========================================

func create_typing_hud(canvas: CanvasLayer) -> void:

	typing_panel = PanelContainer.new()
	canvas.add_child(typing_panel)

	typing_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)

	typing_panel.offset_left = -290
	typing_panel.offset_top = -165
	typing_panel.offset_right = 290
	typing_panel.offset_bottom = -22

	typing_panel.custom_minimum_size = Vector2(580, 143)
	typing_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#172B22")
	panel_style.border_color = Color("#9BCB78")
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(16)

	panel_style.content_margin_left = 24
	panel_style.content_margin_right = 24
	panel_style.content_margin_top = 15
	panel_style.content_margin_bottom = 15

	panel_style.shadow_color = Color(0, 0, 0, 0.55)
	panel_style.shadow_size = 10
	panel_style.shadow_offset = Vector2(0, 4)

	typing_panel.add_theme_stylebox_override(
		"panel",
		panel_style
	)

	var layout := VBoxContainer.new()
	typing_panel.add_child(layout)

	layout.add_theme_constant_override("separation", 8)

	typing_status_label = Label.new()
	layout.add_child(typing_status_label)

	typing_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	typing_status_label.add_theme_font_size_override(
		"font_size",
		17
	)

	typing_status_label.add_theme_color_override(
		"font_color",
		Color("#C7E8B0")
	)

	typing_status_label.add_theme_color_override(
		"font_outline_color",
		Color("#101018")
	)

	typing_status_label.add_theme_constant_override(
		"outline_size",
		3
	)

	typing_status_label.text = "✦  CURRENT TARGET  ✦"

	target_word_label = RichTextLabel.new()
	layout.add_child(target_word_label)

	target_word_label.bbcode_enabled = true
	target_word_label.fit_content = false
	target_word_label.scroll_active = false
	target_word_label.custom_minimum_size = Vector2(520, 72)

	target_word_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	target_word_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_word_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	target_word_label.add_theme_font_size_override(
		"normal_font_size",
		42
	)

	target_word_label.text = "GET READY!"

	typing_panel.visible = false


# ==========================================
# TYPING FEEDBACK EFFECTS
# ==========================================

func play_typing_feedback(
	flash_color: Color,
	flash_duration: float = FEEDBACK_FLASH_DURATION
) -> void:

	if game_over or not is_instance_valid(typing_panel):
		return

	if typing_feedback_tween and typing_feedback_tween.is_running():
		typing_feedback_tween.kill()

	typing_panel.modulate = Color.WHITE

	typing_feedback_tween = create_tween()

	typing_feedback_tween.tween_property(
		typing_panel,
		"modulate",
		flash_color,
		0.04
	)

	typing_feedback_tween.tween_property(
		typing_panel,
		"modulate",
		Color.WHITE,
		flash_duration
	)


func play_correct_letter_feedback() -> void:

	play_typing_feedback(
		CORRECT_FLASH_COLOR,
		0.10
	)


func play_wrong_letter_feedback() -> void:

	play_typing_feedback(
		WRONG_FLASH_COLOR,
		0.14
	)


func play_word_completion_feedback() -> void:

	if game_over or not is_instance_valid(typing_panel):
		return

	word_completion_feedback_active = true

	if typing_feedback_tween and typing_feedback_tween.is_running():
		typing_feedback_tween.kill()

	typing_panel.visible = true
	typing_panel.modulate = Color.WHITE

	typing_status_label.text = "✦  WORD COMPLETE!  ✦"

	target_word_label.clear()

	target_word_label.append_text(
		"[center][color=#FFD76A]WORD COMPLETE![/color][/center]"
	)

	typing_feedback_tween = create_tween()

	typing_feedback_tween.tween_property(
		typing_panel,
		"modulate",
		COMPLETE_FLASH_COLOR,
		0.06
	)

	typing_feedback_tween.tween_property(
		typing_panel,
		"modulate",
		Color.WHITE,
		0.22
	)

	typing_feedback_tween.finished.connect(
		_on_word_completion_feedback_finished,
		CONNECT_ONE_SHOT
	)


func _on_word_completion_feedback_finished() -> void:

	word_completion_feedback_active = false
	clear_typing_hud()


# ==========================================
# UPDATE TYPING HUD
# ==========================================

func update_typing_hud() -> void:

	if game_over:
		clear_typing_hud()
		return

	if not is_instance_valid(current_target):
		clear_typing_hud()
		return

	if current_target.is_dying:
		clear_typing_hud()
		return

	var word: String = current_target.word
	var progress: int = current_target.progress

	if word.is_empty():
		clear_typing_hud()
		return

	var completed := word.substr(0, progress).to_upper()
	var next_letter := ""
	var remaining := ""

	if progress < word.length():
		next_letter = word.substr(progress, 1).to_upper()

	if progress + 1 < word.length():
		remaining = word.substr(progress + 1).to_upper()

	target_word_label.clear()

	target_word_label.append_text(
		"[color=#79E36D]" + completed + "[/color]"
	)

	target_word_label.append_text(
		"[color=#FFD76A]" + next_letter + "[/color]"
	)

	target_word_label.append_text(
		"[color=#FFF8E8]" + remaining + "[/color]"
	)

	typing_status_label.text = "✦  CURRENT TARGET  ✦"
	typing_panel.visible = true


# ==========================================
# CLEAR TYPING HUD
# ==========================================

func clear_typing_hud() -> void:

	if typing_feedback_tween and typing_feedback_tween.is_running():
		typing_feedback_tween.kill()

	if is_instance_valid(typing_panel):
		typing_panel.visible = false
		typing_panel.modulate = Color.WHITE

	if is_instance_valid(target_word_label):
		target_word_label.clear()

	word_completion_feedback_active = false


# ==========================================
# WAVE HUD
# ==========================================

func update_wave_hud() -> void:

	if game_over or wave_total <= 0:
		return

	var cleared_count := wave_total - wave_remaining

	wave_label.text = "WAVE %d / %d" % [
		current_wave,
		WAVE_SIZES.size()
	]

	enemy_count_label.text = "Enemies remaining: %d / %d" % [
		wave_remaining,
		wave_total
	]

	wave_progress_bar.max_value = wave_total
	wave_progress_bar.value = cleared_count


func show_wave_hud() -> void:

	wave_label.visible = true
	enemy_count_label.visible = true
	wave_progress_bar.visible = true


func hide_wave_hud() -> void:

	wave_label.visible = false
	enemy_count_label.visible = false
	wave_progress_bar.visible = false


# ==========================================
# START ENCOUNTER
# ==========================================

func _on_player_entered_zone(body: Node2D) -> void:

	if body != player:
		return

	if encounter_started or encounter_finished or game_over:
		return

	if dialogue_ui.is_open:
		return

	start_encounter()


func start_encounter() -> void:

	if game_over or dialogue_ui.is_open:
		return

	encounter_started = true

	AudioManager.play_typing_fight_music()

	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	player.show_health_bar()

	var player_sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	player_sprite.play("idle")

	status_label.text = "Something is approaching..."

	villain.visible = true

	var villain_sprite: AnimatedSprite2D = villain.get_node("AnimatedSprite2D")

	await play_animation_once(villain_sprite, "spawn")

	if game_over:
		return

	show_wave_hud()

	await run_waves()


# ==========================================
# WAVES
# ==========================================

func run_waves() -> void:

	for wave_index in range(WAVE_SIZES.size()):

		if game_over:
			return

		current_wave = wave_index + 1

		var enemies_in_wave: int = WAVE_SIZES[wave_index]
		var batch_size: int = BATCH_SIZES[wave_index]

		wave_total = enemies_in_wave
		wave_remaining = enemies_in_wave

		update_wave_hud()

		status_label.text = "Wave %d / 3 - Prepare yourself!" % current_wave

		await get_tree().create_timer(1.0).timeout

		if game_over:
			return

		await spawn_wave(enemies_in_wave, batch_size)

		if game_over:
			return

		update_wave_hud()

		status_label.text = "Wave %d cleared!" % current_wave

		await get_tree().create_timer(1.5).timeout

		if game_over:
			return

	if game_over:
		return

	await finish_encounter()


# ==========================================
# SPAWNING ENEMY BATCHES
# ==========================================

func spawn_wave(enemy_count: int, batch_size: int) -> void:

	if game_over:
		return

	if spawn_points.get_child_count() <= 0:
		push_error("No enemy spawn points found!")
		return

	var spawned_count := 0

	while spawned_count < enemy_count:

		if game_over:
			return

		if word_index >= FOREST_WORDS.size():
			push_error("Not enough Forest words!")
			return

		var current_batch_size := mini(
			batch_size,
			enemy_count - spawned_count
		)

		status_label.text = "Wave %d / 3 | Villain is summoning..." % current_wave

		var villain_sprite: AnimatedSprite2D = villain.get_node("AnimatedSprite2D")

		await play_animation_once(villain_sprite, "summoning")

		if game_over:
			return

		villain_sprite.play("idle")

		for i in range(current_batch_size):

			if game_over:
				return

			var marker_index: int = spawn_point_index % spawn_points.get_child_count()
			var marker = spawn_points.get_child(marker_index)

			var enemy = SPAWN_SCENE.instantiate()

			enemy.chase_speed = ENEMY_SPEED
			enemy.damage_amount = ENEMY_DAMAGE

			enemy.defeated.connect(
				_on_enemy_defeated.bind(enemy)
			)

			add_child(enemy)

			enemy.global_position = marker.global_position
			enemy.configure(FOREST_WORDS[word_index], player)

			word_index += 1
			spawn_point_index += 1

			active_enemy_count += 1
			spawned_count += 1

		status_label.text = "Wave %d / 3 | Spawned %d / %d" % [
			current_wave,
			spawned_count,
			enemy_count
		]

		if spawned_count < enemy_count:

			if active_enemy_count > 0:

				waiting_for_batch = true
				batch_wait_id += 1

				var current_wait_id := batch_wait_id
				var timer := get_tree().create_timer(SUMMON_INTERVAL)

				timer.timeout.connect(
					_on_batch_timer_timeout.bind(current_wait_id),
					CONNECT_ONE_SHOT
				)

				await batch_wait_finished

				if game_over:
					return

				waiting_for_batch = false
				batch_wait_id += 1

	if wave_remaining > 0:

		await wave_cleared

		if game_over:
			return


# ==========================================
# ENEMY DEFEATED
# ==========================================

func _on_enemy_defeated(enemy: Node) -> void:

	if game_over:
		return

	active_enemy_count = maxi(0, active_enemy_count - 1)
	wave_remaining = maxi(0, wave_remaining - 1)

	if current_target == enemy:
		current_target = null
		clear_typing_hud()

	print("Enemy defeated!")
	print("Active enemies: ", active_enemy_count)
	print("Enemies remaining: ", wave_remaining)

	update_wave_hud()

	if active_enemy_count == 0 and waiting_for_batch:
		batch_wait_finished.emit()

	if wave_remaining == 0:
		wave_cleared.emit()


# ==========================================
# SUMMON TIMER
# ==========================================

func _on_batch_timer_timeout(wait_id: int) -> void:

	if game_over:
		return

	if not waiting_for_batch:
		return

	if wait_id != batch_wait_id:
		return

	batch_wait_finished.emit()


# ==========================================
# TYPING SYSTEM
# ==========================================

func _unhandled_key_input(event: InputEvent) -> void:

	if not encounter_started:
		return

	if encounter_finishing or game_over:
		return

	if word_completion_feedback_active:
		return

	if player.is_hit or player.is_dead:
		return

	if player.is_dialogue_locked:
		return

	if event is InputEventKey:

		if not event.pressed or event.echo:
			return

		if event.unicode <= 0:
			return

		var typed_character := char(event.unicode).to_lower()

		if typed_character < "a" or typed_character > "z":
			return

		handle_typing(typed_character)


func handle_typing(letter: String) -> void:

	if game_over or player.is_dialogue_locked:
		return

	if word_completion_feedback_active:
		return

	if not is_instance_valid(current_target):

		current_target = find_enemy(letter)

		if current_target == null:
			clear_typing_hud()
			return

	if current_target.is_dying:
		current_target = null
		clear_typing_hud()
		return

	var target = current_target
	var previous_progress: int = target.progress

	update_typing_hud()

	target.type_letter(letter)

	if not is_instance_valid(target):
		current_target = null
		clear_typing_hud()
		return

	if target.is_dying:

		current_target = null
		play_word_completion_feedback()
		return

	if target.progress > previous_progress:

		current_target = target
		play_correct_letter_feedback()

	else:

		current_target = target
		play_wrong_letter_feedback()

	update_typing_hud()


func find_enemy(letter: String):

	var closest_enemy = null
	var closest_distance := INF

	for enemy in get_tree().get_nodes_in_group("typing_enemies"):

		if not is_instance_valid(enemy):
			continue

		if enemy.is_dying:
			continue

		if enemy.get_next_letter() != letter:
			continue

		var distance: float = player.global_position.distance_to(
			enemy.global_position
		)

		if distance < closest_distance:
			closest_distance = distance
			closest_enemy = enemy

	return closest_enemy


# ==========================================
# PLAYER DEATH
# ==========================================

func _on_player_died() -> void:

	if game_over:
		return

	game_over = true
	encounter_finishing = true

	current_target = null
	clear_typing_hud()

	waiting_for_batch = false
	batch_wait_id += 1

	batch_wait_finished.emit()
	wave_cleared.emit()

	hide_wave_hud()

	status_label.text = "Gato has been defeated..."

	await player.death_animation_finished

	villain.visible = true

	var villain_sprite: AnimatedSprite2D = villain.get_node("AnimatedSprite2D")

	status_label.text = "The villain celebrates..."

	if villain_sprite.sprite_frames.has_animation("celebrate"):

		await play_animation_once(villain_sprite, "celebrate")

	else:

		push_warning("Missing villain animation: celebrate")
		await get_tree().create_timer(2.0).timeout

	status_label.text = "GAME OVER"

	game_over_screen.show_game_over()


# ==========================================
# VICTORY
# ==========================================

func finish_encounter() -> void:

	if game_over or encounter_finishing:
		return

	encounter_finishing = true
	current_target = null

	clear_typing_hud()

	status_label.text = "All three waves defeated!"

	var villain_sprite: AnimatedSprite2D = villain.get_node("AnimatedSprite2D")

	await play_animation_once(villain_sprite, "vanish")

	if game_over:
		return

	villain.visible = false

	player.velocity = Vector2.ZERO
	player.set_physics_process(true)

	player.hide_health_bar()
	hide_wave_hud()

	encounter_started = false
	encounter_finished = true
	encounter_finishing = false

	AudioManager.play_forest_music()

	status_label.text = "FOREST AREA CLEARED!"

	activate_forest_portal()


# ==========================================
# ACTIVATE FOREST PORTAL
# ==========================================

func activate_forest_portal() -> void:

	if game_over:
		return

	if not is_instance_valid(portal):
		push_error("Forest portal node is missing!")
		return

	portal.visible = true
	portal.set_process(true)
	portal.set_physics_process(true)

	portal.activate_portal()

	status_label.text = "The forest portal has awakened! Enter it to continue."


# ==========================================
# PORTAL TRANSITION WITH FADE
# ==========================================

func _on_portal_entered() -> void:

	if game_over or portal_transition_started:
		return

	portal_transition_started = true

	status_label.text = "Entering Winter Land..."

	await SceneTransition.change_scene(
		"res://scenes/winter_land.tscn"
	)


# ==========================================
# ANIMATION HELPER
# ==========================================

func play_animation_once(
	sprite: AnimatedSprite2D,
	animation_name: String
) -> void:

	if not sprite.sprite_frames.has_animation(animation_name):
		push_warning("Missing animation: " + animation_name)
		return

	sprite.play(animation_name)

	if animation_name == "spawn":
		AudioManager.play_villain_spawn_sfx()

	elif animation_name == "summoning":
		AudioManager.play_villain_summon_sfx()

	var frames = sprite.sprite_frames
	var duration := 0.0

	for i in range(frames.get_frame_count(animation_name)):
		duration += frames.get_frame_duration(
			animation_name,
			i
		)

	var fps: float = frames.get_animation_speed(animation_name)
	var speed_scale: float = absf(sprite.speed_scale)

	var total_time: float = duration / maxf(
		fps * speed_scale,
		0.01
	)

	await get_tree().create_timer(
		maxf(total_time, 0.1)
	).timeout
