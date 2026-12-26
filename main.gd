extends Node2D

@export var spawn_interval: float = 2.5
@export var building_speed: float = 180.0
@export var ground_y: float = 580.0

const BUILDINGS: Array[PackedScene] = [
	preload("res://B1.tscn"),
	preload("res://B2.tscn"),
	preload("res://B3.tscn"),
	preload("res://B4.tscn"),
	preload("res://B5.tscn"),
	preload("res://B6.tscn")
]

@onready var reindeer: CharacterBody2D = $Reindeer

var spawn_timer: float = 0.0
var game_over: bool = false

func _ready() -> void:
	reindeer.position = Vector2(180, get_viewport_rect().size.y / 2.0)
	spawn_building()

func _process(delta: float) -> void:
	if game_over:
		return
	spawn_timer += delta
	if spawn_timer >= spawn_interval:
		spawn_timer = 0.0
		spawn_building()

func spawn_building() -> void:
	var building: Area2D = BUILDINGS.pick_random().instantiate()
	add_child(building)
	building.set("move_speed", building_speed)
	var sprite: Sprite2D = building.get_node("Sprite2D")
	var height = sprite.texture.get_height() * sprite.scale.y
	building.position = Vector2(get_viewport_rect().size.x + 100, ground_y - height / 2.0)
	building.connect("hit", Callable(self, "_on_player_hit"))

func _on_player_hit() -> void:
	if game_over:
		return
	game_over = true
	get_tree().paused = true
