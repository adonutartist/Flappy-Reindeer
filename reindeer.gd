extends CharacterBody2D

@export_group("Head Bounce")
@export var head_bounce_height: float = 13.0
@export var head_bounce_duration: float = 0.20
@export var head_return_duration: float = 0.38
@export_group("Leg Animation")
@export_range(1, 30, 1) var leg_animation_fps: int = 8
@export var leg_drop_distance: float = 4.0
@export var leg_drop_duration: float = 0.18
@export_range(0, 100, 1) var head_animation_chance: int = 25
@export var head_animation_fps: float = 8.0

@export var gravity: float = 800.0
@export var flap_strength: float = 380.0
@onready var legs: Node2D = $Legs
@onready var idle_legs: Sprite2D = $Legs/IdleLegs
@onready var mid_jump_legs: Sprite2D = $Legs/MidJumpLegs
@onready var full_jump_legs: Sprite2D = $Legs/FullJumpLegs
@onready var body: Sprite2D = $BodySprite
@onready var head: Node2D = $Head
@onready var head1: Sprite2D = $Head/HeadSprite1
@onready var head2: Sprite2D = $Head/HeadSprite2
@onready var head3: Sprite2D = $Head/HeadSprite3

var head_rest_position: Vector2
var head_rest_scale: Vector2
var legs_rest_scale: Vector2
var legs_rest_position: Vector2
var body_rest_scale: Vector2
var head_tween: Tween
var body_tween: Tween
var legs_tween: Tween
var leg_drop_tween: Tween
var was_falling: bool = false
var head_animation_tween: Tween
var glass_sfx: AudioStreamPlayer
var dust_sfx: AudioStreamPlayer
var metalpipe_sfx: AudioStreamPlayer

func _ready() -> void:
	legs.z_index = -1
	body.z_index = 0
	head.z_index = 1
	set_leg_variant(0)
	set_head_variant(0)
	head_rest_position = head.position
	head_rest_scale = head.scale
	legs_rest_position = legs.position
	body_rest_scale = body.scale
	legs_rest_scale = legs.scale
	head.rotation = 0.0
	glass_sfx = AudioStreamPlayer.new()
	glass_sfx.stream = preload("res://glass.mp3")
	add_child(glass_sfx)
	dust_sfx = AudioStreamPlayer.new()
	dust_sfx.stream = preload("res://dust.mp3")
	add_child(dust_sfx)
	metalpipe_sfx = AudioStreamPlayer.new()
	metalpipe_sfx.stream = preload("res://metalpipe.mp3")
	add_child(metalpipe_sfx)

func set_head_variant(index: int) -> void:
	head1.visible = index == 0
	head2.visible = index == 1
	head3.visible = index == 2

func set_leg_variant(index: int) -> void:
	idle_legs.visible = index == 0
	mid_jump_legs.visible = index == 1
	full_jump_legs.visible = index == 2

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			for sprite in [head1, head2, head3]:
				if sprite.visible:
					var mouse_pos = sprite.to_local(get_global_mouse_position())
					if sprite.get_rect().has_point(mouse_pos):
						flap()
						break

func _physics_process(delta: float) -> void:
	velocity.y += gravity * delta
	if Input.is_action_just_pressed("flap"):
		flap()
	if velocity.y > 0 and not was_falling:
		was_falling = true
		animate_falling_legs()
		animate_leg_drop()
	elif velocity.y <= 0:
		was_falling = false
	move_and_slide()

func flap() -> void:
	velocity.y = -flap_strength
	if randi_range(1, 100) <= head_animation_chance:
		animate_head_expression()
	else:
		randomize_head()
	animate_head()
	animate_body()
	animate_legs()

func animate_head() -> void:
	if head_tween and head_tween.is_running():
		head_tween.kill()
	head_tween = create_tween()
	head_tween.tween_property(
		head, "position:y",
		head_rest_position.y - head_bounce_height,
		head_bounce_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	head_tween.parallel().tween_property(
		head, "scale",
		head_rest_scale * Vector2(0.94, 1.09),
		head_bounce_duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	head_tween.tween_property(
		head, "position",
		head_rest_position,
		head_return_duration
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	head_tween.parallel().tween_property(
		head, "scale",
		head_rest_scale,
		head_return_duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func animate_body() -> void:
	if body_tween and body_tween.is_running():
		body_tween.kill()
	body_tween = create_tween()
	body_tween.tween_property(
		body, "scale",
		body_rest_scale * Vector2(1.07, 0.91), 0.16
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	body_tween.tween_property(
		body, "scale",
		body_rest_scale * Vector2(0.96, 1.06), 0.24
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	body_tween.tween_property(
		body, "scale",
		body_rest_scale, 0.38
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func animate_legs() -> void:
	if legs_tween and legs_tween.is_running():
		legs_tween.kill()
	legs.position = legs_rest_position
	var frame_time = 1.0 / float(leg_animation_fps)
	legs_tween = create_tween()
	legs_tween.tween_callback(set_leg_variant.bind(0))
	legs_tween.tween_interval(frame_time)
	legs_tween.tween_callback(set_leg_variant.bind(1))
	legs_tween.tween_interval(frame_time)
	legs_tween.tween_callback(set_leg_variant.bind(2))

func animate_leg_drop() -> void:
	if leg_drop_tween and leg_drop_tween.is_running():
		leg_drop_tween.kill()
	leg_drop_tween = create_tween()
	leg_drop_tween.tween_property(
		legs, "position",
		legs_rest_position + Vector2(0, leg_drop_distance),
		leg_drop_duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	leg_drop_tween.tween_property(
		legs, "position",
		legs_rest_position,
		leg_drop_duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func animate_falling_legs() -> void:
	if legs_tween and legs_tween.is_running():
		legs_tween.kill()
	var frame_time = 1.0 / float(leg_animation_fps)
	legs_tween = create_tween()
	legs_tween.tween_callback(set_leg_variant.bind(2))
	legs_tween.tween_interval(frame_time)
	legs_tween.tween_callback(set_leg_variant.bind(1))
	legs_tween.tween_interval(frame_time)
	legs_tween.tween_callback(set_leg_variant.bind(0))

func animate_head_expression() -> void:
	if head_animation_tween and head_animation_tween.is_running():
		head_animation_tween.kill()
	var frame_time = 1.0 / maxf(head_animation_fps, 1.0)
	head_animation_tween = create_tween()
	head_animation_tween.tween_callback(set_head_variant.bind(0))
	head_animation_tween.tween_interval(frame_time)
	head_animation_tween.tween_callback(set_head_variant.bind(1))
	head_animation_tween.tween_interval(frame_time)
	head_animation_tween.tween_callback(set_head_variant.bind(2))
	head_animation_tween.tween_interval(frame_time)
	head_animation_tween.tween_callback(set_head_variant.bind(0))

func randomize_head() -> void:
	var current_head = 0 if head1.visible else (1 if head2.visible else 2)
	var next_head = randi_range(0, 1)
	if next_head >= current_head:
		next_head += 1
	set_head_variant(next_head)

func play_game_over_explosion() -> Tween:
	set_physics_process(false)
	set_process_unhandled_input(false)
	$CollisionShape2D.set_deferred("disabled", true)
	metalpipe_sfx.play()
	var pieces: Array[Node2D] = [head, body, legs]
	var explosion = create_tween()
	explosion.set_parallel(true)
	for piece in pieces:
		var direction = Vector2(randf_range(-1.0, 1.0),randf_range(-1.4, -0.7)).normalized()
		var distance = randf_range(100.0, 190.0)
		var start_position = piece.position
		var burst_position = start_position + direction * distance
		var fall_position = burst_position + Vector2(randf_range(-35.0, 35.0),randf_range(150.0, 230.0))
		var movement = create_tween()
		movement.tween_property(piece, "position",burst_position,0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		movement.tween_property(piece, "position",fall_position,1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		explosion.tween_property(piece, "rotation",randf_range(-5.0, 5.0),2.25)
		explosion.tween_property(piece, "modulate:a",0.0,2.25)
		explosion.tween_property(piece, "scale",piece.scale * 0.75,2.25)
		explosion.tween_subtween(movement)
	return explosion

func play_game_over_shatter() -> Tween:
	set_physics_process(false)
	set_process_unhandled_input(false)
	$CollisionShape2D.set_deferred("disabled", true)
	glass_sfx.play()
	var parent = get_parent()
	var sprites: Array[Sprite2D] = []
	for sprite in [head1, head2, head3, body, idle_legs, mid_jump_legs, full_jump_legs]:
		if sprite.visible:
			sprites.append(sprite)
	var animation = create_tween()
	animation.set_parallel(true)
	var count = randi_range(4, 6)
	for i in range(count):
		var source = sprites[i % sprites.size()]
		var rect = source.get_rect()
		var center = Vector2(randf_range(rect.position.x, rect.end.x), randf_range(rect.position.y, rect.end.y))
		var size = randf_range(20.0, 35.0)
		var points = PackedVector2Array([center + Vector2(-size, -size * 0.6), center + Vector2(size, -size * 0.3), center + Vector2(randf_range(-size, size), size)])
		var uvs = PackedVector2Array()
		for point in points:
			uvs.append(point - rect.position)
		var shard = Polygon2D.new()
		shard.polygon = PackedVector2Array([parent.to_local(source.to_global(points[0])), parent.to_local(source.to_global(points[1])), parent.to_local(source.to_global(points[2]))])
		shard.uv = uvs
		shard.texture = source.texture
		shard.color = source.modulate
		shard.z_index = 2
		parent.add_child(shard)
		var fall = shard.position + Vector2(0, randf_range(180.0, 280.0))
		var movement = shard.create_tween()
		movement.tween_property(shard, "position", fall, 0.8).set_trans(Tween.TRANS_LINEAR)
		animation.tween_subtween(movement)
	for sprite in sprites:
		sprite.visible = false
	return animation

func play_game_over_dissolve() -> Tween:
	set_physics_process(false)
	set_process_unhandled_input(false)
	$CollisionShape2D.set_deferred("disabled", true)
	dust_sfx.play()
	var particles = CPUParticles2D.new()
	particles.position = position
	particles.amount = 220
	particles.lifetime = 1.8
	particles.one_shot = true
	particles.explosiveness = 0.85
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(55, 65)
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.initial_velocity_min = 35.0
	particles.initial_velocity_max = 130.0
	particles.gravity = Vector2(0, -20)
	particles.scale_amount_min = 1.0
	particles.scale_amount_max = 3.0
	particles.color = Color(0.8, 0.9, 1.0, 0.8)
	var particle_image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for x in range(8):
		for y in range(8):
			var distance = Vector2(x, y).distance_to(Vector2(3.5, 3.5))
			var alpha = clampf(1.0 - distance / 4.0, 0.0, 1.0)
			particle_image.set_pixel(x, y, Color(1, 1, 1, alpha))
	particles.texture = ImageTexture.create_from_image(particle_image)
	get_parent().add_child(particles)
	particles.emitting = true
	var animation = create_tween()
	animation.tween_property(self, "modulate:a", 0.0, 0.8)
	animation.tween_callback(func(): visible = false)
	animation.tween_interval(1.0)
	return animation
