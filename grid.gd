extends MeshInstance3D

@onready var model = $"."
@onready var staticBody = $"StaticBody3D"

@export var tile_size:float = 1
@export var tile_safe_space:float = 0.2
@export var tile_elevation = 0.01
@export var collision_layer_nr:int = 13

@export var debug: bool = false

var tile_actual_size = tile_size - tile_safe_space

var world_tiles = {};

var tilesX: int = 0
var tilesZ: int = 0

var textures = {
	"DEBUG": ImageTexture.create_from_image(Image.load_from_file("res://Assets/Tiles/debug.png")),
	"MOVE": ImageTexture.create_from_image(Image.load_from_file("res://Assets/Tiles/accessable.png")),
	"ATTACK": ImageTexture.create_from_image(Image.load_from_file("res://Assets/Tiles/attack.png"))
}

func _ready() -> void:
	WorldController._create_world_grid(model, get_world_3d().direct_space_state)
	WorldController.connect_body(model, staticBody)
	WorldController.render()
