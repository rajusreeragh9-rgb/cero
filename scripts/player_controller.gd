extends CharacterBody3D

const WALK_SPEED := 4.8
const RUN_SPEED := 7.4
const JUMP_VELOCITY := 4.8
const MOUSE_SENSITIVITY := 0.0022
const CAMERA_ZOOM_MIN := 2.2
const CAMERA_ZOOM_MAX := 7.0
const CAMERA_ZOOM_STEP := 0.45

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var animation_player: AnimationPlayer
var animation_names: PackedStringArray = PackedStringArray()
var current_animation: String = ""
var was_on_floor := true

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var players := find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		animation_player = players[0] as AnimationPlayer
		animation_names = animation_player.get_animation_list()
		_play_matching_animation(["idle", "stand", "breath"])

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-48.0), deg_to_rad(30.0))
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.position.z = maxf(CAMERA_ZOOM_MIN, camera.position.z - CAMERA_ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.position.z = minf(CAMERA_ZOOM_MAX, camera.position.z + CAMERA_ZOOM_STEP)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_x := float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	var input_z := float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	var input_vector := Vector2(input_x, input_z).normalized()
	var forward := -camera_pivot.global_basis.z
	var right := camera_pivot.global_basis.x
	var move_direction := right * input_vector.x + forward * input_vector.y
	move_direction.y = 0.0
	move_direction = move_direction.normalized()

	var moving := move_direction.length() > 0.01
	var running := Input.is_key_pressed(KEY_SHIFT)
	var current_speed := RUN_SPEED if running else WALK_SPEED
	if moving:
		velocity.x = move_direction.x * current_speed
		velocity.z = move_direction.z * current_speed
		var target_angle := atan2(move_direction.x, move_direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, delta * 9.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, RUN_SPEED * delta * 4.0)
		velocity.z = move_toward(velocity.z, 0.0, RUN_SPEED * delta * 4.0)

	move_and_slide()
	var grounded := is_on_floor()
	if not grounded:
		_play_matching_animation(["jump", "fall", "air"])
	elif moving and running:
		_play_matching_animation(["run", "sprint", "jog"])
	elif moving:
		_play_matching_animation(["walk", "move"])
	else:
		_play_matching_animation(["idle", "stand", "breath"])
	was_on_floor = grounded

func _play_matching_animation(keywords: Array[String]) -> void:
	if animation_player == null:
		return
	for keyword in keywords:
		for animation_name in animation_names:
			if String(animation_name).to_lower().contains(keyword):
				if current_animation != animation_name:
					animation_player.play(StringName(animation_name))
					current_animation = animation_name
				return
