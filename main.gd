extends Node2D

@export var spawn_interval: float = 2.5
@export var building_speed: float = 180.0
@export var ground_y: float = 580.0
@export var parallax_scale: float = 3.0
@export var parallax_speed: float = 60.0
@export var parallax_opacity: float = 0.45
@export var parallax_spawn_interval: float = 4.5
@export var speed_increase_per_milestone: float = 20.0
@export var milestone_interval: int = 5
@export var max_building_speed: float = 360.0
@export var min_spawn_interval: float = 1.0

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
const HIGH_SCORE_PATH = "user://high_score.cfg"

@onready var reindeer: CharacterBody2D = $Reindeer

var spawn_timer: float = 0.0
var game_over: bool = false
var previous_building_index: int = -1
var parallax_layer: Node2D
var parallax_timer: float = 0.0
var parallax_buildings: Array[Sprite2D] = []
var score: int = 0
var high_score: int = 0
var score_timer: float = 0.0
var score_label: Label
var high_score_label: Label
var current_milestone: int = 0
var background_music: AudioStreamPlayer

func _ready() -> void:
	reindeer.position = Vector2(180, get_viewport_rect().size.y / 2.0)
	var background = Polygon2D.new()
	background.polygon = PackedVector2Array([Vector2.ZERO, Vector2(get_viewport_rect().size.x, 0), get_viewport_rect().size, Vector2(0, get_viewport_rect().size.y)])
	background.color = Color(0.0, 0.16, 0.274, 1.0)
	background.z_index = -5
	add_child(background)
	parallax_layer = Node2D.new()
	parallax_layer.z_index = -4
	add_child(parallax_layer)
	var screen_width = get_viewport_rect().size.x
	for x in [-120.0, screen_width * 0.25, screen_width * 0.60, screen_width * 0.95]:
		spawn_parallax_building(x)
	spawn_building()
	create_snowfall()
	load_high_score()
	create_score_ui()
	background_music = AudioStreamPlayer.new()
	background_music.stream = preload("res://Calming Music.mp3")
	background_music.stream.loop = true
	background_music.volume_db = -18.0
	add_child(background_music)
	background_music.play()
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if game_over:
		return
	check_viewport_bounds()
	if game_over:
		return
	score_timer += delta
	if score_timer >= 1.0:
		var gained = int(score_timer)
		score += gained
		score_timer -= gained
		update_score_ui()
	var new_milestone = int(score / milestone_interval)
	if new_milestone > current_milestone:
		current_milestone = new_milestone
		building_speed = minf(180.0 + current_milestone * speed_increase_per_milestone, max_building_speed)
		spawn_interval = maxf(2.5 - current_milestone * 0.12, min_spawn_interval)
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
	building.z_index = -3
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
	for child in get_children():
		if child is Area2D:
			child.set_process(false)
			child.set_physics_process(false)
	if score > high_score:
		high_score = score
		save_high_score()
		update_score_ui()
	var effect: Tween
	match randi_range(0, 2):
		0:effect = reindeer.play_game_over_explosion()
		1:effect = reindeer.play_game_over_shatter()
		2:effect = reindeer.play_game_over_dissolve()
	await effect.finished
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
	sprite.modulate = Color(0.22, 0.38, 0.62, parallax_opacity)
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

func create_snowfall() -> void:
	var viewport_size = get_viewport_rect().size
	var snow = GPUParticles2D.new()
	var snow_material = ParticleProcessMaterial.new()
	var snow_image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for x in range(8):
		for y in range(8):
			var distance = Vector2(x, y).distance_to(Vector2(3.5, 3.5))
			var alpha = clampf(1.0 - distance / 4.0, 0.0, 1.0)
			snow_image.set_pixel(x, y, Color(1, 1, 1, alpha))
	snow.texture = ImageTexture.create_from_image(snow_image)
	snow.amount = 300
	snow.lifetime = 5.0
	snow.preprocess = 5.0
	snow.randomness = 1.0
	snow.position = viewport_size / 2.0
	snow.z_index = 3
	snow.visibility_rect = Rect2(-viewport_size / 2.0 - Vector2(100, 100), viewport_size + Vector2(200, 200))
	snow_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	snow_material.emission_box_extents = Vector3(viewport_size.x / 2.0 + 100, viewport_size.y / 2.0 + 100, 0)
	snow_material.direction = Vector3(-0.7, 1, 0)
	snow_material.spread = 28.0
	snow_material.initial_velocity_min = 70.0
	snow_material.initial_velocity_max = 150.0
	snow_material.gravity = Vector3(-35, 65, 0)
	snow_material.scale_min = 0.5
	snow_material.scale_max = 1.8
	snow_material.color = Color(1, 1, 1, 0.9)
	snow.process_material = snow_material
	add_child(snow)

func load_high_score() -> void:
	var config = ConfigFile.new()
	if config.load(HIGH_SCORE_PATH) == OK:
		high_score = config.get_value("scores", "high_score", 0)

func save_high_score() -> void:
	var config = ConfigFile.new()
	config.set_value("scores", "high_score", high_score)
	config.save(HIGH_SCORE_PATH)

func create_score_ui() -> void:
	var ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	score_label = Label.new()
	score_label.position = Vector2(24, 18)
	score_label.add_theme_font_size_override("font_size", 26)
	score_label.add_theme_color_override("font_color", Color(0.12, 0.22, 0.38))
	ui.add_child(score_label)
	high_score_label = Label.new()
	high_score_label.position = Vector2(24, 52)
	high_score_label.add_theme_font_size_override("font_size", 19)
	high_score_label.add_theme_color_override("font_color", Color(0.22, 0.34, 0.50))
	ui.add_child(high_score_label)
	update_score_ui()

func update_score_ui() -> void:
	score_label.text = "Score: " + str(score)
	high_score_label.text = "High Score: " + str(high_score)

func _unhandled_input(event: InputEvent) -> void:
	if not game_over:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_tree().paused = false
		get_tree().reload_current_scene()
