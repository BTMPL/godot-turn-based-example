extends Node3D



var tile_size:float = 1.0
var tile_safe_space:float = 0.2
var tile_elevation = 0.01
var collision_layer_nr:int = 13
var max_elevation_difference = 0.6

var debug: bool = false

var tile_actual_size = tile_size - tile_safe_space

var world_tiles: Array[WorldTile] = []
var characters: Array[CharacterBody3D] = []

var models: Array[MeshInstance3D] = []
var bodies: Array[StaticBody3D] = []


var textures = {
	"DEBUG": load("res://Assets/Tiles/debug.png"),
	"MOVE": load("res://Assets/Tiles/accessable.png"),
	"ATTACK": load("res://Assets/Tiles/attack.png")
}

var uvs = PackedVector2Array([
	Vector2(0.0, 0.0),
	Vector2(1.0, 0.0), 
	Vector2(0.0, 1.0), 
	Vector2(1.0, 1.0) 
])	
var normals = PackedVector3Array([
	Vector3.UP,
	Vector3.UP,
	Vector3.UP,
	Vector3.UP
]);

func _ready() -> void:		
	pass
	
func render():
	for tile in world_tiles:
		if not tile.mesh:
			_render_tile(tile)
			
func register_npc(body: CharacterBody3D):
	characters.append(body)
	pass
	
var _prev_target_tile: WorldTile = null
func connect_body(model: MeshInstance3D, staticBody: StaticBody3D):
	var cb = func _on_static_body_3d_input_event(_camera: Node, _event: InputEvent, event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
		var x = (event_position.x - model.position.x) / model.scale.x
		var z = (event_position.z - model.position.z) / model.scale.z
		var y = (event_position.y - model.position.y) / model.scale.y		
		
		var tile = highlight_tile(get_tile_at(model, Vector3(x, y, z)))
		if _event is InputEventMouseButton:
			if _event.pressed && _event.button_index == 1:
				var _position = _prev_target_tile.model.to_global(Vector3(_prev_target_tile.x, _prev_target_tile.y, _prev_target_tile.z))
				characters[0].is_moving = true
				characters[0].target_position = _position + Vector3(0, tile_size / 2 / model.scale.y, 0)
				pass
		if tile:
			# prevent flicker when hovering over side faces of an object that would
			# result in the same tile being selected, also some small optimisation
			# on perfromance to not calculate things
			
			# this causes a bug, where moving the cursor fast would leave the target
			# tile de-selected but neighbours still selected; ideally we'd implement
			# this is temporary because we're going to implement hilighting on click anyway ...
			if _prev_target_tile != tile:
				_prev_target_tile = tile
				_reset_mesh_color()
			else:
				return

			for d in ['N','S','E','W']:
				var next = get_adjacent_tile(model, tile, d);
				if next:
					highlight_tile(next, Color(0, 1, 0, 0.25))
	
	staticBody.input_event.connect(cb)
	
func get_tile_at(model, at):

	var _tile_size = Vector3(tile_size, tile_size, tile_size) / model.scale
	
	for tile in world_tiles:
		var tile_coords = (tile.corners[0] as Vector3)		
		if tile.model == model and \
			(tile_coords.x < at.x and tile_coords.x + _tile_size.x > at.x) and \
			(tile_coords.z < at.z and tile_coords.z + _tile_size.z > at.z):
			return tile	
	
func highlight_tile(tile, color = Color(1, 0, 0, 1)):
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

	var toVector = Vector3(to.x, to.y, to.z) + Vector3(offsetX / model.scale.x, 1, offsetZ / model.scale.z)

	# fixme this is lazy
	# to avoid situation where we have a 3x3 square and on top of it we have 1x1 square, moving the cursor
	# on to the 3x3 would cause the 1x1 not to be hilighted (as a "step up"), but moving it onto the 1x1
	# would hilight the parts on the 3x3 one (as a "step down") we're first checking if the location is
	# on other models, and if so, we're using that; this is wasteful
	var toGlobal = model.to_global(toVector * Vector3(1, 0, 1))
	for otherModel in models.filter(func (i): return i != model):
		var coords = otherModel.to_local(toGlobal)
		var tileOnOtherModel = get_tile_at(otherModel, coords)
		if tileOnOtherModel and \
			(abs(to.y - tileOnOtherModel.y) <= max_elevation_difference):
			return tileOnOtherModel	
			
	var tile = get_tile_at(model, toVector)
	if tile and \
		(abs(to.y - tile.y) <= max_elevation_difference):
		return tile

	
func _render_tile(tile, color = null):	
	if not tile.corners or tile.corners.size() < 4:
		return
	
	var p1 = tile.corners[0]
	var p2 = tile.corners[1]
	var p3 = tile.corners[2]
	var p4 = tile.corners[3]
	 
	var m = MeshInstance3D.new()
	tile.mesh = m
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
	
func create_model_grid(model: MeshInstance3D, body: StaticBody3D):
	if models.find(model) == -1:
		models.append(model)
	if bodies.find(body) == -1:
		bodies.append(body)
		
		
	var size = model.get_aabb().size * model.scale;
	#assert(fmod(size.x, tile_size) == 0.0 and fmod(size.z, tile_size) == 0.0, "The object X and Z size needs to be divisible by tile_size without remainder")
	
	var tilesX = floor(size.x / tile_size)
	var tilesZ = floor(size.z / tile_size)
	
	for x in tilesX:
		for z in tilesZ:
			
			var offset = model.scale / 2;
			offset.y = 0					
			var emitterHeight = 1000
			var corners = [
				Vector3(x, emitterHeight, z),
				Vector3(x + 1, emitterHeight, z),
				Vector3(x + 1, emitterHeight, z + 1) ,
				Vector3(x, emitterHeight, z + 1),
			].map(func (node): return (node) / model.scale + model.global_position - offset / model.scale)
			
			

			var world_corners: Array[Vector3] = [];
			for corner in corners:
				var from = corner;
				var to = corner - Vector3(0, 2000, 0);
				var exclude = bodies.filter(func (_body): return _body != body).map(func (_body): return _body.get_rid())
				
				var result
				var safety = 3
				# if there are 2 object that are close to each other, the ray collision might hit another model
				# is there way to do a ray intersect only on specific object? if no, we're doing the inverse
				# figure out which objects NOT to hit, if we hit any other then ourself, just add it to the list
				# and try again; add a breaker just in case to not infinite loop ...
				while true:
					var ray = PhysicsRayQueryParameters3D.create(from, to, 1 << (collision_layer_nr - 1), exclude);
					ray.hit_back_faces = false					
					result = get_world_3d().direct_space_state.intersect_ray(ray);					
					
					safety -= 1
					if safety == 0:
						break
					if not result or result.rid == body.get_rid():
						break
						
					exclude.append(result.rid)
				
				if result:
					var world_corner = (corner) - model.global_position;
					world_corner.y = result.position.y + tile_elevation - model.global_position.y
					world_corners.append(world_corner)

			if world_corners.size() == 4:
				var miny = min.callv(world_corners.map(func (item): return model.to_global(item).y))
				var maxy = max.callv(world_corners.map(func (item): return model.to_global(item).y))

				world_tiles.append(WorldTile.new({
					'x': world_corners[0].x + (tile_size / 2 / model.scale.x),
					'z': world_corners[1].z + (tile_size / 2 / model.scale.z),
					'y': miny + (maxy - miny) / 2,
					'corners': world_corners,
					'model': model,
					'mesh': null
				}))
				print("hit")
			else:
				print("miss")
	
	pass

func _reset_mesh_color():
	for tile in world_tiles:
		var mesh = (tile.mesh as MeshInstance3D)
		var arr_mesh = (mesh.mesh as ArrayMesh)
		var mat2 = arr_mesh.surface_get_material(0)
		(mat2 as StandardMaterial3D).albedo_color = Color(1, 1, 1, 1)
