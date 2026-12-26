class_name BuildingObstacle

extends Area2D

@export var move_speed: float = 180.0

signal hit

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	position.x -= move_speed * delta
	if position.x < -300:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		hit.emit()
