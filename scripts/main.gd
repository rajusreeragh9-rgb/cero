extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player_controller.gd")

func _ready() -> void:
	_create_environment()
	_create_ground()
	_create_road()
	_create_buildings()
	_create_player()
	_create_hud()

func _create_environment() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.22, 0.34)
	sky_material.sky_horizon_color = Color(0.72, 0.68, 0.58)
	sky_material.ground_bottom_color = Color(0.10, 0.12, 0.11)
	sky_material.ground_horizon_color = Color(0.38, 0.39, 0.34)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _create_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var mesh_instance := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(300.0, 300.0)
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20, 0.25, 0.19)
	material.roughness = 1.0
	mesh_instance.material_override = material
	ground.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(300.0, 0.2, 300.0)
	collision.shape = shape
	collision.position.y = -0.1
	ground.add_child(collision)
	add_child(ground)

func _create_road() -> void:
	_add_box("MainRoad", Vector3(10.0, 0.08, 180.0), Vector3(0.0, 0.02, -35.0), Color(0.075, 0.085, 0.09))
	for z in range(-120, 55, 12):
		_add_box("RoadMarking", Vector3(0.16, 0.025, 5.0), Vector3(0.0, 0.075, float(z)), Color(0.82, 0.78, 0.62))
	for side in [-1.0, 1.0]:
		_add_box("RoadEdge", Vector3(0.18, 0.12, 180.0), Vector3(side * 5.15, 0.07, -35.0), Color(0.48, 0.47, 0.40))

func _create_buildings() -> void:
	var building_colors := [Color(0.36, 0.34, 0.30), Color(0.43, 0.40, 0.34), Color(0.30, 0.34, 0.35), Color(0.48, 0.43, 0.36)]
	for i in range(12):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -105.0 + float(i) * 13.0
		var width := 7.0 + float(i % 3) * 1.5
		var height := 5.0 + float((i * 7) % 5) * 1.2
		var depth := 8.0 + float(i % 2) * 2.0
		var color: Color = building_colors[i % building_colors.size()]
		_add_box("Building_%02d" % i, Vector3(width, height, depth), Vector3(side * 12.0, height * 0.5, z), color)
		_add_box("Roof_%02d" % i, Vector3(width + 0.3, 0.25, depth + 0.3), Vector3(side * 12.0, height + 0.12, z), Color(0.16, 0.17, 0.17))

func _add_box(node_name: String, box_size: Vector3, world_position: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = world_position
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _create_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0.0, 0.08, 5.0)
	player.set_script(PLAYER_SCRIPT)
	# Add the player to the active scene before reading imported model global transforms.
	add_child(player)

	# Load the rigged human model from the GLB asset.
	var character_scene := load("res://assets/cero_human.glb") as PackedScene
	if character_scene != null:
		var character_visual := character_scene.instantiate() as Node3D
		if character_visual != null:
			character_visual.name = "CharacterVisual"
			player.add_child(character_visual)
			_fit_character_model(character_visual)
		else:
			push_error("CERO human GLB root is not a Node3D.")
	else:
		push_error("Could not load res://assets/cero_human.glb")

	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.34
	capsule_shape.height = 1.82
	collision.shape = capsule_shape
	collision.position.y = 0.91
	player.add_child(collision)

	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 1.48
	player.add_child(pivot)

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0.0, 0.55, 4.6)
	camera.rotation_degrees.x = -8.0
	camera.current = true
	camera.fov = 68.0
	pivot.add_child(camera)



func _fit_character_model(character_visual: Node3D) -> void:
	# Calculate bounds using local transforms only; imported GLB nodes may not have entered the tree yet.
	var mesh_bounds: Array[AABB] = []
	_collect_character_bounds(character_visual, Transform3D.IDENTITY, mesh_bounds)
	if mesh_bounds.is_empty():
		push_warning("CERO GLB loaded, but no MeshInstance3D was found inside it.")
		return

	var combined := mesh_bounds[0]
	for i in range(1, mesh_bounds.size()):
		combined = combined.merge(mesh_bounds[i])

	if combined.size.y <= 0.001:
		push_warning("CERO GLB has invalid model bounds.")
		return

	var fit_scale := 1.72 / combined.size.y
	character_visual.scale = Vector3.ONE * fit_scale
	character_visual.position.y = -combined.position.y * fit_scale
	print("CERO human model fitted. Height: ", combined.size.y, " Scale: ", fit_scale)


func _collect_character_bounds(node: Node, parent_transform: Transform3D, results: Array[AABB]) -> void:
	var current_transform := parent_transform
	if node is Node3D:
		current_transform = parent_transform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		results.append(mesh_node.get_aabb() * current_transform)
	for child in node.get_children():
		_collect_character_bounds(child, current_transform, results)


func _add_character_capsule(parent: Node3D, node_name: String, local_position: Vector3, dimensions: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = dimensions.x
	mesh.height = dimensions.y
	part.mesh = mesh
	part.position = local_position
	part.material_override = material
	parent.add_child(part)


func _add_character_sphere(parent: Node3D, node_name: String, local_position: Vector3, dimensions: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = dimensions.x
	mesh.height = dimensions.y * 2.0
	part.mesh = mesh
	part.position = local_position
	part.material_override = material
	parent.add_child(part)


func _add_character_box(parent: Node3D, node_name: String, box_size: Vector3, local_position: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = box_size
	part.mesh = mesh
	part.position = local_position
	part.material_override = material
	parent.add_child(part)

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	var label := Label.new()
	label.text = "CERO  |  PROTOTYPE\nWASD: Move    Mouse: Look    Space: Jump    Esc: Release mouse"
	label.position = Vector2(22.0, 18.0)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.91))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(label)
	add_child(layer)
