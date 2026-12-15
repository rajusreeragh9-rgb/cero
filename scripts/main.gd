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
	player.position = Vector3(0.0, 1.0, 5.0)
	player.set_script(PLAYER_SCRIPT)

	var dark_cloth := StandardMaterial3D.new()
	dark_cloth.albedo_color = Color(0.075, 0.105, 0.14)
	dark_cloth.roughness = 0.82
	var pants_material := StandardMaterial3D.new()
	pants_material.albedo_color = Color(0.045, 0.055, 0.065)
	pants_material.roughness = 0.9
	var skin_material := StandardMaterial3D.new()
	skin_material.albedo_color = Color(0.48, 0.31, 0.22)
	skin_material.roughness = 0.78

	var hair_material := StandardMaterial3D.new()
	hair_material.albedo_color = Color(0.025, 0.022, 0.02)
	hair_material.roughness = 0.92
	var beard_material := StandardMaterial3D.new()
	beard_material.albedo_color = Color(0.045, 0.035, 0.03)
	beard_material.roughness = 0.95
	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color(0.035, 0.025, 0.02)
	var shoe_material := StandardMaterial3D.new()
	shoe_material.albedo_color = Color(0.018, 0.02, 0.024)
	shoe_material.roughness = 0.95

	# Normal human outfit: black shirt, dark trousers and black shoes.
	_add_character_capsule(player, "BodyMesh", Vector3(0.0, 1.12, 0.0), Vector3(0.30, 0.72, 0.30), dark_cloth)
	_add_character_capsule(player, "Neck", Vector3(0.0, 1.48, 0.0), Vector3(0.105, 0.18, 0.105), skin_material)
	_add_character_sphere(player, "Head", Vector3(0.0, 1.72, 0.0), Vector3(0.23, 0.25, 0.23), skin_material)
	_add_character_sphere(player, "Hair", Vector3(0.0, 1.91, 0.015), Vector3(0.235, 0.14, 0.235), hair_material)
	_add_character_sphere(player, "FrontHair", Vector3(0.0, 1.86, -0.155), Vector3(0.19, 0.075, 0.105), hair_material)
	_add_character_sphere(player, "Beard", Vector3(0.0, 1.57, -0.155), Vector3(0.16, 0.095, 0.105), beard_material)
	_add_character_sphere(player, "LeftEye", Vector3(-0.082, 1.75, -0.205), Vector3(0.027, 0.027, 0.018), eye_material)
	_add_character_sphere(player, "RightEye", Vector3(0.082, 1.75, -0.205), Vector3(0.027, 0.027, 0.018), eye_material)
	_add_character_sphere(player, "Nose", Vector3(0.0, 1.69, -0.235), Vector3(0.035, 0.045, 0.04), skin_material)
	_add_character_sphere(player, "LeftEar", Vector3(-0.225, 1.71, 0.0), Vector3(0.045, 0.07, 0.045), skin_material)
	_add_character_sphere(player, "RightEar", Vector3(0.225, 1.71, 0.0), Vector3(0.045, 0.07, 0.045), skin_material)
	_add_character_capsule(player, "LeftArm", Vector3(-0.34, 1.12, 0.0), Vector3(0.15, 0.52, 0.15), dark_cloth)
	_add_character_capsule(player, "RightArm", Vector3(0.34, 1.12, 0.0), Vector3(0.15, 0.52, 0.15), dark_cloth)
	_add_character_sphere(player, "LeftHand", Vector3(-0.34, 0.82, 0.0), Vector3(0.105, 0.11, 0.105), skin_material)
	_add_character_sphere(player, "RightHand", Vector3(0.34, 0.82, 0.0), Vector3(0.105, 0.11, 0.105), skin_material)
	_add_character_capsule(player, "LeftLeg", Vector3(-0.14, 0.48, 0.0), Vector3(0.17, 0.55, 0.17), pants_material)
	_add_character_capsule(player, "RightLeg", Vector3(0.14, 0.48, 0.0), Vector3(0.17, 0.55, 0.17), pants_material)
	_add_character_box(player, "LeftShoe", Vector3(0.22, 0.13, 0.34), Vector3(-0.14, 0.12, -0.07), shoe_material)
	_add_character_box(player, "RightShoe", Vector3(0.22, 0.13, 0.34), Vector3(0.14, 0.12, -0.07), shoe_material)

	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.36
	capsule_shape.height = 1.8
	collision.shape = capsule_shape
	collision.position.y = 0.9
	player.add_child(collision)

	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 1.45
	player.add_child(pivot)

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0.0, 2.0, 6.5)
	camera.rotation_degrees.x = -12.0
	camera.current = true
	pivot.add_child(camera)
	add_child(player)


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
