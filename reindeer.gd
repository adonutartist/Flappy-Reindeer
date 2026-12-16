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
