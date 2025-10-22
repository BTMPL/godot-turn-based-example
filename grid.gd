extends MeshInstance3D

@onready var model = $"."

@export var tile_size:float = 1
@export var tile_safe_space:float = 0.2
@export var tile_elevation = 0.01
@export var collision_layer_nr:int = 13

@export var debug: bool = false

var tile_actual_size = tile_size - tile_safe_space

var world_tiles = {};

var textures = {
	"DEBUG": ImageTexture.create_from_image(Image.load_from_file("res://Assets/Tiles/debug.png")),
	"MOVE": ImageTexture.create_from_image(Image.load_from_file("res://Assets/Tiles/accessable.png")),
	"ATTACK": ImageTexture.create_from_image(Image.load_from_file("res://Assets/Tiles/attack.png"))
}

func _ready() -> void:
	_create_world_grid()
	
	for key in world_tiles:		
		_render_tile(key)
	pass
	
func _render_tile(index, color = null):
	if not world_tiles[index]:
		return
	
	var tile = world_tiles[index]
	
	var p1 = tile.corners[0]
	var p2 = tile.corners[1]
	var p3 = tile.corners[2]
	var p4 = tile.corners[3]
	
	var m = MeshInstance3D.new()
	m.position = Vector3.ZERO;

	var vertices = PackedVector3Array()
	
	vertices.push_back(p1)
	vertices.push_back(p2)
	vertices.push_back(p4)
	vertices.push_back(p3)
	
	var uvs = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0), 
		Vector2(0.0, 1.0), 
		Vector2(1.0, 1.0) 
	])	
		
	var normals = PackedVector3Array();
	normals.push_back(Vector3(0, 1, 0))
	normals.push_back(Vector3(0, 1, 0))
	normals.push_back(Vector3(0, 1, 0))
	normals.push_back(Vector3(0, 1, 0))
	

	var arr_mesh = ArrayMesh.new()
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	
	if color:
		var colors = PackedColorArray();
		colors.push_back(color)
		colors.push_back(color)
		colors.push_back(color)
		colors.push_back(color)		
		arrays[Mesh.ARRAY_COLOR] = colors

	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true		
	m.mesh = arr_mesh;	
	mat.albedo_texture = textures.MOVE
	
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	arr_mesh.surface_set_material(0, mat)
	
	model.add_child(m)
	
func _create_world_grid():
	var size = model.get_aabb().size * model.scale;
	var tilesX: int = floor(size.x / tile_size)
	var tilesZ: int = floor(size.z / tile_size)
	
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		
	var index = 0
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
				
				#print("x: ", x, " z: ", z, " corner: ", corner)
				if result:
					#print(result)
					#print("hit")
					var world_corner = (corner - offset / scale);
					world_corner.y = result.position.y + tile_elevation
					world_corners.append(world_corner)
					
					if debug:
						var tmpMesh = MeshInstance3D.new()
						var tmpBox = BoxMesh.new()
						tmpMesh.mesh = tmpBox;
						tmpMesh.position = world_corner
						tmpBox.size = Vector3(0.01, 0.01, 0.01)
						model.add_child(tmpMesh)
			
			var tile = {
				'x': x,
				'z': z,
				'heights': [],
				'corners': world_corners
			}
	
			world_tiles[index] = tile
			
			index += 1
	
	pass
