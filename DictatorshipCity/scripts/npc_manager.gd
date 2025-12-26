extends Node3D

const Constants = preload("res://scripts/constants.gd")

var npcs: Array = []
var npc_scene: PackedScene

func _ready():
	pass

func spawn_npcs(world_generator):
	clear_npcs()
	
	for npc_type in Constants.NPC_COUNTS.keys():
		var count = Constants.NPC_COUNTS[npc_type]
		for i in range(count):
			spawn_npc(npc_type, world_generator)

func clear_npcs():
	for npc in npcs:
		if is_instance_valid(npc["node"]):
			npc["node"].queue_free()
	npcs.clear()

func spawn_npc(npc_type: Constants.NPCType, world_generator):
	var npc = Node3D.new()
	npc.name = "NPC_" + str(npcs.size())
	
	var position = get_random_spawn_position()
	npc.position = position
	
	var mesh_instance = create_npc_mesh(npc_type)
	npc.add_child(mesh_instance)
	
	var npc_data = {
		"node": npc,
		"type": npc_type,
		"position": position,
		"target_position": position,
		"speed": randf_range(3, 5),
		"state": "idle",
		"route_timer": 0.0,
		"route_change_interval": randf_range(5, 15)
	}
	
	npcs.append(npc_data)
	add_child(npc)

func create_npc_mesh(npc_type: Constants.NPCType) -> MeshInstance3D:
	var capsule_mesh = CapsuleMesh.new()
	capsule_mesh.height = 2.0
	capsule_mesh.radius = 0.4
	
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = capsule_mesh
	mesh_instance.position.y = 1.0
	
	var material = StandardMaterial3D.new()
	
	match npc_type:
		Constants.NPCType.CITIZEN:
			material.albedo_color = Constants.COLORS["main_gray"]
		Constants.NPCType.PATROL:
			material.albedo_color = Color(0.1, 0.1, 0.1)
		Constants.NPCType.TRADER:
			material.albedo_color = Color(0.6, 0.4, 0.2)
		Constants.NPCType.QUEST_GIVER:
			material.albedo_color = Color(0.3, 0.5, 0.7)
	
	mesh_instance.set_surface_override_material(0, material)
	
	return mesh_instance

func get_random_spawn_position() -> Vector3:
	var grid_size = Constants.WORLD_SIZE
	var block_size = Constants.BLOCK_SIZE
	
	var x = randf_range(-grid_size * block_size / 2 + 50, grid_size * block_size / 2 - 50)
	var z = randf_range(-grid_size * block_size / 2 + 50, grid_size * block_size / 2 - 50)
	
	return Vector3(x, 0, z)

func _process(delta):
	update_npcs(delta)

func update_npcs(delta):
	for npc_data in npcs:
		if not is_instance_valid(npc_data["node"]):
			continue
		
		npc_data["route_timer"] += delta
		
		if npc_data["route_timer"] >= npc_data["route_change_interval"]:
			npc_data["route_timer"] = 0.0
			npc_data["target_position"] = get_random_spawn_position()
			npc_data["state"] = "walking"
		
		if npc_data["state"] == "walking":
			move_npc_to_target(npc_data, delta)
		
		update_npc_behavior(npc_data, delta)

func move_npc_to_target(npc_data: Dictionary, delta):
	var npc = npc_data["node"]
	var current_pos = npc.position
	var target_pos = npc_data["target_position"]
	
	var direction = (target_pos - current_pos).normalized()
	var distance = current_pos.distance_to(target_pos)
	
	if distance > 1.0:
		var movement = direction * npc_data["speed"] * delta
		npc.position += movement
		
		if direction.length() > 0:
			npc.look_at(target_pos, Vector3.UP)
	else:
		npc_data["state"] = "idle"

func update_npc_behavior(npc_data: Dictionary, delta):
	if not GameState:
		return
	
	match npc_data["type"]:
		Constants.NPCType.PATROL:
			update_patrol_behavior(npc_data, delta)
		Constants.NPCType.CITIZEN:
			update_citizen_behavior(npc_data, delta)

func update_patrol_behavior(npc_data: Dictionary, delta):
	if not GameState:
		return
	
	var is_night = GameState.current_hour >= Constants.NIGHT_START or GameState.current_hour < Constants.DAY_START
	
	if is_night:
		npc_data["speed"] = randf_range(4, 6)
	else:
		npc_data["speed"] = randf_range(3, 5)
	
	if GameState.wanted_level != Constants.WantedLevel.NONE:
		check_player_detection(npc_data)

func update_citizen_behavior(npc_data: Dictionary, delta):
	if not GameState:
		return
	
	var is_night = GameState.current_hour >= Constants.NIGHT_START or GameState.current_hour < Constants.DAY_START
	
	if is_night:
		npc_data["state"] = "sleeping"
		npc_data["speed"] = 0

func check_player_detection(npc_data: Dictionary):
	if not GameState:
		return
	
	var npc_pos = npc_data["node"].position
	var player_pos = GameState.player_position
	var distance = npc_pos.distance_to(player_pos)
	
	var detection_range = 8 * Constants.BLOCK_SIZE
	
	if distance < detection_range and GameState.wanted_level >= Constants.WantedLevel.WANTED:
		npc_data["target_position"] = player_pos
		npc_data["speed"] = randf_range(6, 8)
		npc_data["state"] = "chasing"
		
		if distance < 3:
			GameState.go_to_jail(2)

func get_nearest_npc(position: Vector3, npc_type: Constants.NPCType = -1) -> Dictionary:
	var nearest = null
	var min_distance = INF
	
	for npc_data in npcs:
		if npc_type != -1 and npc_data["type"] != npc_type:
			continue
		
		if not is_instance_valid(npc_data["node"]):
			continue
		
		var distance = position.distance_to(npc_data["node"].position)
		if distance < min_distance:
			min_distance = distance
			nearest = npc_data
	
	return nearest if nearest else {}

func get_npcs_by_type(npc_type: Constants.NPCType) -> Array:
	var result = []
	for npc_data in npcs:
		if npc_data["type"] == npc_type and is_instance_valid(npc_data["node"]):
			result.append(npc_data)
	return result

func get_npcs_in_radius(position: Vector3, radius: float) -> Array:
	var result = []
	for npc_data in npcs:
		if not is_instance_valid(npc_data["node"]):
			continue
		
		var distance = position.distance_to(npc_data["node"].position)
		if distance <= radius:
			result.append(npc_data)
	
	return result
