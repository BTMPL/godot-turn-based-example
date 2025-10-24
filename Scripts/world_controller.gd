extends Node

var WorldTile = load("res://Scripts/Classes/WorldTile.gd")

var tile_size:float = 1
var tile_safe_space:float = 0.2
var tile_elevation = 0.01
var collision_layer_nr:int = 13
var max_elevation_difference = 0.6

var debug: bool = false

var tile_actual_size = tile_size - tile_safe_space

var world_tiles = {};
var models: Array[MeshInstance3D] = []


var textures = {
	"DEBUG": ImageTexture.create_from_image(Image.load_from_file("res://Assets/Tiles/debug.png")),
	"MOVE": ImageTexture.create_from_image(Image.load_from_file("res://Assets/Tiles/accessable.png")),
	"ATTACK": ImageTexture.create_from_image(Image.load_from_file("res://Assets/Tiles/attack.png"))
}

var uvs = PackedVector2Array([
	Vector2(0.0, 0.0),
	Vector2(1.0, 0.0), 
	Vector2(0.0, 1.0), 
	Vector2(1.0, 1.0) 
])	
var normals = PackedVector3Array([
	Vector3(0, 1, 0),
	Vector3(0, 1, 0),
	Vector3(0, 1, 0),
	Vector3(0, 1, 0)
]);

func _ready() -> void:		
	pass
	
func render():
	for key in world_tiles:
		if not world_tiles[key].mesh:
			_render_tile(key)
	
func connect_body(model: MeshInstance3D, staticBody: StaticBody3D):
	var cb = func _on_static_body_3d_input_event(camera: Node, event: InputEvent, event_position: Vector3, normal: Vector3, shape_idx: int) -> void:
		var x = (event_position.x - model.position.x) / model.scale.x
		var z = (event_position.z - model.position.z) / model.scale.z
		var y = (event_position.y - model.position.y) / model.scale.y
		_reset_mesh_color()
		
		var tile = highlight_tile(model, get_tile_at(model, Vector3(x, y, z)))
		if tile:
			for d in ['N','S','E','W']:
				var next = get_adjacent_tile(model, tile, d);
				if next:
					highlight_tile(model, next, Color(0, 1, 0, 0.25))
	
	staticBody.input_event.connect(cb)
	
func get_tile_at(model, at):

	var _tile_size = Vector3(tile_size, tile_size, tile_size) / model.scale
	
	for i in world_tiles:
		var tile = world_tiles[i]
		var tile_coords = (tile.corners[0] as Vector3)		
		if tile.model == model and \
			(tile_coords.x < at.x and tile_coords.x + _tile_size.x > at.x) and \
			(tile_coords.z < at.z and tile_coords.z + _tile_size.z > at.z):
			return tile	
	
func highlight_tile(model, tile, color = Color(1, 0, 0, 1)):
	if tile:
		var mesh = (tile.mesh as MeshInstance3D)
		var arr_mesh = (mesh.mesh as ArrayMesh)
		var mat2 = arr_mesh.surface_get_material(0)
		(mat2 as StandardMaterial3D).albedo_color = color
		return tile
	
func get_adjacent_tile(model, to, direction: String):
	var offsetX = 0;
	var offsetZ = 0;
	
	if direction.contains("N"):
		offsetZ = -tile_size
	if direction.contains("S"):
		offsetZ = tile_size
	if direction.contains("W"):
		offsetX = -tile_size
	if direction.contains("E"):
		offsetX = tile_size		

	var x = to.corners[0].x + (tile_size / 2 / model.scale.x) + offsetX / model.scale.x
	var z = to.corners[0].z + (tile_size / 2 / model.scale.z) + offsetZ / model.scale.z
	var y = to.z
	
	var tile = get_tile_at(model, Vector3(x, y, z))
	if tile and \
		(abs(to.elevation - tile.elevation) <= max_elevation_difference):
		return tile
	else:
		# fixme
		# - check if there's a tile at X/Z
		# - if no, check if there's a tile on the other models
		var toGlobal = model.to_global(Vector3(x, 0, z))
		for otherModel in models.filter(func (i): return i != model):
			var coords = otherModel.to_local(toGlobal)
			var tileOnOtherModel = get_tile_at(otherModel, coords)
			if tileOnOtherModel and \
				(abs(to.elevation - tileOnOtherModel.elevation) <= max_elevation_difference):
				return tileOnOtherModel
	
func _render_tile(index, color = null):
	if not world_tiles[index]:
		return
	
	var tile = world_tiles[index]
	
	if not tile.corners or tile.corners.size() < 4:
		return
	
	var p1 = tile.corners[0]
	var p2 = tile.corners[1]
	var p3 = tile.corners[2]
	var p4 = tile.corners[3]
	 
	var m = MeshInstance3D.new()
	world_tiles[index].mesh = m
	m.position = Vector3.ZERO;

	var vertices = PackedVector3Array([p1, p2, p4, p3])
	

	var arr_mesh = ArrayMesh.new()
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	
	if color:
		var colors = PackedColorArray([color, color, color, color]);
		arrays[Mesh.ARRAY_COLOR] = colors

	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = textures.MOVE
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA	

	arr_mesh.surface_set_material(0, mat)
	
	m.mesh = arr_mesh;	
	tile.model.add_child(m)
	
func create_model_grid(model: MeshInstance3D, space_state: PhysicsDirectSpaceState3D):
	if models.find(model) == -1:
		models.append(model)
		
	var size = model.get_aabb().size * model.scale;
	assert(fmod(size.x, tile_size) == 0.0 and fmod(size.z, tile_size) == 0.0, "The object X and Z size needs to be divisible by tile_size without remainder")
	
	var tilesX = floor(size.x / tile_size)
	var tilesZ = floor(size.z / tile_size)
	
		
	var index = world_tiles.size()
	for x in tilesX:
		for z in tilesZ:
			
			var emitterHeight = 1000
			var corners = [
				Vector3(x, emitterHeight, z) / model.scale,
				Vector3(x + 1, emitterHeight, z) / model.scale,
				Vector3(x + 1, emitterHeight, z + 1) / model.scale,
				Vector3(x, emitterHeight, z + 1) / model.scale,
			]
			
			
			var offset = model.scale / 2;
			offset.y = 0
			
			var world_corners: Array[Vector3] = [];
			for corner in corners:
				var from = corner;
				var to = corner - Vector3(0, 2000, 0);
				
				var result = space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 << (collision_layer_nr - 1)));
				
				if result:
					var world_corner = (corner - offset / model.scale);
					world_corner.y = result.position.y + tile_elevation
					world_corners.append(world_corner)
			
			if world_corners.size() == 4:
				var miny = min.callv(world_corners.map(func (item): return model.to_global(item).y))				
				var maxy = max.callv(world_corners.map(func (item): return model.to_global(item).y))				
				var tile = {
					'x': x,
					'z': z,
					'elevation': miny + (maxy - miny) / 2,
					'corners': world_corners,
					'model': model,
					'mesh': null
				}
				world_tiles[index] = tile
			
			index += 1

	pass

func _reset_mesh_color():
	for i in world_tiles:
		var tile = world_tiles[i]
		var mesh = (tile.mesh as MeshInstance3D)
		var arr_mesh = (mesh.mesh as ArrayMesh)
		var mat2 = arr_mesh.surface_get_material(0)
		(mat2 as StandardMaterial3D).albedo_color = Color(1, 1, 1, 1)
