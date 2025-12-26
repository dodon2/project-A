extends Node3D

const Constants = preload("res://scripts/constants.gd")

var buildings: Array = []
var street_lights: Array = []
var world_seed: int = 0

func generate_world(gen_seed: int = 0):
	if gen_seed == 0:
		world_seed = randi()
	else:
		world_seed = gen_seed
	
	seed(world_seed)
	
	clear_world()
	generate_ground()
	generate_buildings()
	generate_walls()
	generate_street_lights()
	
	print("Мир сгенерирован с seed: ", world_seed)

func clear_world():
	for child in get_children():
		child.queue_free()
	buildings.clear()
	street_lights.clear()

func generate_ground():
	var ground_mesh = PlaneMesh.new()
	ground_mesh.size = Vector2(Constants.WORLD_SIZE * Constants.BLOCK_SIZE, Constants.WORLD_SIZE * Constants.BLOCK_SIZE)
	
	var ground = MeshInstance3D.new()
	ground.mesh = ground_mesh
	ground.name = "Ground"
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Constants.COLORS["main_gray"] * 0.3
	ground.set_surface_override_material(0, material)
	
	var static_body = StaticBody3D.new()
	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(Constants.WORLD_SIZE * Constants.BLOCK_SIZE, 0.1, Constants.WORLD_SIZE * Constants.BLOCK_SIZE)
	collision.shape = shape
	static_body.add_child(collision)
	ground.add_child(static_body)
	
	add_child(ground)

func generate_buildings():
	var grid_size = Constants.WORLD_SIZE
	var block_size = Constants.BLOCK_SIZE
	
	for x in range(5, grid_size - 5, 4):
		for z in range(5, grid_size - 5, 4):
			var building_type = get_random_building_type()
			var position = Vector3(
				(x - grid_size / 2) * block_size,
				0,
				(z - grid_size / 2) * block_size
			)
			
			create_building(position, building_type)

func get_random_building_type() -> Constants.BuildingType:
	var rand_val = randf()
	var cumulative = 0.0
	
	for building_type in Constants.BUILDING_PROBABILITIES.keys():
		cumulative += Constants.BUILDING_PROBABILITIES[building_type]
		if rand_val <= cumulative:
			return building_type
	
	return Constants.BuildingType.RESIDENTIAL

func create_building(pos: Vector3, building_type: Constants.BuildingType):
	var building = Node3D.new()
	building.position = pos
	building.name = "Building_" + str(buildings.size())
	
	var height = randf_range(20, 60)
	var width = randf_range(30, 50)
	var depth = randf_range(30, 50)
	
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(width, height, depth)
	
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = box_mesh
	mesh_instance.position.y = height / 2
	
	var material = StandardMaterial3D.new()
	
	match building_type:
		Constants.BuildingType.RESIDENTIAL:
			material.albedo_color = Constants.COLORS["main_gray"] * 0.6
		Constants.BuildingType.FACTORY:
			material.albedo_color = Constants.COLORS["main_gray"] * 0.4
		Constants.BuildingType.SHOP:
			material.albedo_color = Constants.COLORS["main_gray"] * 0.8
		Constants.BuildingType.POLICE_STATION:
			material.albedo_color = Constants.COLORS["danger_red"] * 0.5
		Constants.BuildingType.UNDERGROUND:
			material.albedo_color = Constants.COLORS["main_gray"] * 0.2
		Constants.BuildingType.RUIN:
			material.albedo_color = Constants.COLORS["main_gray"] * 0.3
	
	mesh_instance.set_surface_override_material(0, material)
	
	var static_body = StaticBody3D.new()
	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(width, height, depth)
	collision.shape = shape
	collision.position.y = height / 2
	static_body.add_child(collision)
	
	building.add_child(mesh_instance)
	building.add_child(static_body)
	
	var building_data = {
		"node": building,
		"type": building_type,
		"position": pos
	}
	buildings.append(building_data)
	
	add_child(building)

func generate_walls():
	var grid_size = Constants.WORLD_SIZE
	var block_size = Constants.BLOCK_SIZE
	var world_size = grid_size * block_size
	var wall_height = 100
	var wall_thickness = 10
	
	var walls = [
		{"pos": Vector3(0, wall_height/2, -world_size/2), "size": Vector3(world_size, wall_height, wall_thickness)},
		{"pos": Vector3(0, wall_height/2, world_size/2), "size": Vector3(world_size, wall_height, wall_thickness)},
		{"pos": Vector3(-world_size/2, wall_height/2, 0), "size": Vector3(wall_thickness, wall_height, world_size)},
		{"pos": Vector3(world_size/2, wall_height/2, 0), "size": Vector3(wall_thickness, wall_height, world_size)}
	]
	
	for wall_data in walls:
		var wall = MeshInstance3D.new()
		var box_mesh = BoxMesh.new()
		box_mesh.size = wall_data["size"]
		wall.mesh = box_mesh
		wall.position = wall_data["pos"]
		
		var material = StandardMaterial3D.new()
		material.albedo_color = Constants.COLORS["main_gray"] * 0.2
		wall.set_surface_override_material(0, material)
		
		var static_body = StaticBody3D.new()
		var collision = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = wall_data["size"]
		collision.shape = shape
		static_body.add_child(collision)
		wall.add_child(static_body)
		
		add_child(wall)

func generate_street_lights():
	var grid_size = Constants.WORLD_SIZE
	var block_size = Constants.BLOCK_SIZE
	
	for x in range(10, grid_size - 10, 8):
		for z in range(10, grid_size - 10, 8):
			var position = Vector3(
				(x - grid_size / 2) * block_size,
				10,
				(z - grid_size / 2) * block_size
			)
			
			create_street_light(position)

func create_street_light(pos: Vector3):
	var light_node = Node3D.new()
	light_node.position = pos
	light_node.name = "StreetLight_" + str(street_lights.size())
	
	var pole_mesh = CylinderMesh.new()
	pole_mesh.height = 15
	pole_mesh.top_radius = 0.3
	pole_mesh.bottom_radius = 0.3
	
	var pole = MeshInstance3D.new()
	pole.mesh = pole_mesh
	pole.position.y = 7.5
	
	var pole_material = StandardMaterial3D.new()
	pole_material.albedo_color = Color(0.2, 0.2, 0.2)
	pole.set_surface_override_material(0, pole_material)
	
	var light = OmniLight3D.new()
	light.light_color = Constants.COLORS["light_yellow"]
	light.light_energy = 1.0
	light.omni_range = 30
	light.position.y = 15
	
	light_node.add_child(pole)
	light_node.add_child(light)
	
	street_lights.append(light_node)
	add_child(light_node)

func set_time_of_day(hour: int):
	var is_night = hour >= Constants.NIGHT_START or hour < Constants.DAY_START
	
	for light_node in street_lights:
		for child in light_node.get_children():
			if child is OmniLight3D:
				child.light_energy = 1.5 if is_night else 0.2

func get_nearest_building(position: Vector3) -> Dictionary:
	var nearest = null
	var min_distance = INF
	
	for building_data in buildings:
		var distance = position.distance_to(building_data["position"])
		if distance < min_distance:
			min_distance = distance
			nearest = building_data
	
	return nearest if nearest else {}

func get_buildings_by_type(building_type: Constants.BuildingType) -> Array:
	var result = []
	for building_data in buildings:
		if building_data["type"] == building_type:
			result.append(building_data)
	return result
