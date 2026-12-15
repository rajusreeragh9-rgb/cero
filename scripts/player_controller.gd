extends CharacterBody3D

const WALK_SPEED := 4.8
const RUN_SPEED := 7.4
const JUMP_VELOCITY := 4.8
const MOUSE_SENSITIVITY := 0.0022

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var left_arm: MeshInstance3D = $LeftArm
@onready var right_arm: MeshInstance3D = $RightArm
@onready var left_leg: MeshInstance3D = $LeftLeg
@onready var right_leg: MeshInstance3D = $RightLeg

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var animation_clock := 0.0
var landing_bounce := 0.0
var was_on_floor := true

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-48.0), deg_to_rad(30.0))
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	var on_floor_before_move := is_on_floor()
	if not on_floor_before_move:
		velocity.y -= gravity * delta
	if Input.is_key_pressed(KEY_SPACE) and on_floor_before_move:
		velocity.y = JUMP_VELOCITY

	var input_x := float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	var input_z := float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	var input_vector := Vector2(input_x, input_z).normalized()
	var forward := -camera_pivot.global_basis.z
	var right := camera_pivot.global_basis.x
	var move_direction := right * input_vector.x + forward * input_vector.y
	move_direction.y = 0.0
	move_direction = move_direction.normalized()

	var is_running := Input.is_key_pressed(KEY_SHIFT)
	var current_speed := RUN_SPEED if is_running else WALK_SPEED
	if move_direction.length() > 0.01:
		velocity.x = move_direction.x * current_speed
		velocity.z = move_direction.z * current_speed
		var target_angle := atan2(move_direction.x, move_direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, delta * 9.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, RUN_SPEED * delta * 4.0)
		velocity.z = move_toward(velocity.z, 0.0, RUN_SPEED * delta * 4.0)

	move_and_slide()
	var on_floor_now := is_on_floor()
	if on_floor_now and not was_on_floor:
		landing_bounce = 1.0
	was_on_floor = on_floor_now
	_update_character_animation(delta, move_direction.length() > 0.01, is_running, on_floor_now)

func _update_character_animation(delta: float, moving: bool, running: bool, grounded: bool) -> void:
	animation_clock += delta * (10.5 if running else 7.0)
	landing_bounce = move_toward(landing_bounce, 0.0, delta * 4.5)

	if not grounded:
		var air_pose := -0.22 if velocity.y > 0.0 else 0.18
		left_arm.rotation.x = lerp(left_arm.rotation.x, air_pose, delta * 8.0)
		right_arm.rotation.x = lerp(right_arm.rotation.x, air_pose, delta * 8.0)
		left_leg.rotation.x = lerp(left_leg.rotation.x, -0.12, delta * 6.0)
		right_leg.rotation.x = lerp(right_leg.rotation.x, 0.12, delta * 6.0)
		body_mesh.rotation.x = lerp(body_mesh.rotation.x, -0.08, delta * 6.0)
	else:
		var stride := sin(animation_clock) if moving else 0.0
		var arm_swing := stride * (0.62 if running else 0.42)
		left_leg.rotation.x = lerp(left_leg.rotation.x, stride * 0.58, delta * 12.0)
		right_leg.rotation.x = lerp(right_leg.rotation.x, -stride * 0.58, delta * 12.0)
		left_arm.rotation.x = lerp(left_arm.rotation.x, -arm_swing, delta * 12.0)
		right_arm.rotation.x = lerp(right_arm.rotation.x, arm_swing, delta * 12.0)
		body_mesh.rotation.x = lerp(body_mesh.rotation.x, 0.0, delta * 8.0)

	var idle_breath := sin(Time.get_ticks_msec() * 0.0018) * 0.012
	var movement_bob := absf(sin(animation_clock * 2.0)) * (0.055 if running else 0.032) if moving and grounded else 0.0
	body_mesh.position.y = lerp(body_mesh.position.y, 1.12 + idle_breath + movement_bob - landing_bounce * 0.08, delta * 12.0)
	camera.position.y = lerp(camera.position.y, 2.0 + movement_bob * 0.8, delta * 5.0)
