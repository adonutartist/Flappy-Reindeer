extends Node2D

@export var spawn_interval: float = 2.5
@export var building_speed: float = 180.0
@export var ground_y: float = 580.0
@export var parallax_scale: float = 3.0
@export var parallax_speed: float = 60.0
@export var parallax_opacity: float = 0.45
@export var parallax_spawn_interval: float = 4.5

const BUILDINGS: Array[PackedScene] = [
	preload("res://B1.tscn"),
	preload("res://B2.tscn"),
	preload("res://B3.tscn"),
	preload("res://B4.tscn"),
	preload("res://B5.tscn"),
	preload("res://B6.tscn")
]
const PARALLAX_TEXTURES: Array[Texture2D] = [
	preload("res://B1p.png"),
	preload("res://B2p.png"),
	preload("res://B3p.png"),
	preload("res://B4p.png"),
	preload("res://B5p.png"),
	preload("res://B6p.png")
]

@onready var reindeer: CharacterBody2D = $Reindeer

var spawn_timer: float = 0.0
var game_over: bool = false
var previous_building_index: int = -1
var parallax_layer: Node2D
var parallax_timer: float = 0.0
var parallax_buildings: Array[Sprite2D] = []

func _ready() -> void:
	reindeer.position = Vector2(180, get_viewport_rect().size.y / 2.0)
	parallax_layer = Node2D.new()
	parallax_layer.z_index = -1
	add_child(parallax_layer)
	var screen_width = get_viewport_rect().size.x
	for x in [-120.0, screen_width * 0.25, screen_width * 0.60, screen_width * 0.95]:
		spawn_parallax_building(x)
	spawn_building()

func _process(delta: float) -> void:
	if game_over:
		return
	check_viewport_bounds()
	if game_over:
		return
	update_parallax(delta)
	spawn_timer += delta
	if spawn_timer >= spawn_interval:
		spawn_timer = 0.0
		spawn_building()

func spawn_building() -> void:
	var building_index = randi_range(0, BUILDINGS.size() - 1)
	while building_index == previous_building_index:
		building_index = randi_range(0, BUILDINGS.size() - 1)
	previous_building_index = building_index
	var building: Area2D = BUILDINGS[building_index].instantiate()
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

func check_viewport_bounds() -> void:
	var screen_height = get_viewport_rect().size.y
	var reindeer_height = reindeer.get_node("BodySprite").texture.get_height() * reindeer.get_node("BodySprite").scale.y
	if reindeer.position.y - reindeer_height / 2.0 <= 0:
		_on_player_hit()
	elif reindeer.position.y + reindeer_height / 2.0 >= screen_height:
		_on_player_hit()

func spawn_parallax_building(spawn_x: float = -1.0) -> void:
	var texture = PARALLAX_TEXTURES.pick_random()
	var sprite = Sprite2D.new()
	sprite.texture = texture
	sprite.scale = Vector2.ONE * parallax_scale
	sprite.modulate = Color(1, 1, 1, parallax_opacity)
	if spawn_x == -1.0:
		spawn_x = get_viewport_rect().size.x + texture.get_width() * parallax_scale / 2.0
	var image = texture.get_image()
	var bottom_pixel = image.get_height() - 1
	for y in range(image.get_height() - 1, -1, -1):
		var found = false
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.1:
				bottom_pixel = y
				found = true
				break
		if found:
			break
	var visible_bottom = bottom_pixel + 0.5 - image.get_height() / 2.0
	sprite.position = Vector2(spawn_x, ground_y - visible_bottom * parallax_scale + 100)
	parallax_layer.add_child(sprite)
	parallax_buildings.append(sprite)

func update_parallax(delta: float) -> void:
	for i in range(parallax_buildings.size() - 1, -1, -1):
		var sprite = parallax_buildings[i]
		sprite.position.x -= parallax_speed * delta
		if sprite.position.x + sprite.texture.get_width() * sprite.scale.x / 2.0 < 0:
			sprite.queue_free()
			parallax_buildings.remove_at(i)
	parallax_timer += delta
	if parallax_timer >= parallax_spawn_interval:
		parallax_timer = 0.0
		spawn_parallax_building()
