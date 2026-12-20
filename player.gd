extends CharacterBody3D

signal sound(id: String)
signal inspected(detail: String, manager: bool)

const WALK := 1.75
const RUN := 4.1
const GRAVITY := 18.0

var stick := Vector2.ZERO
var sprint := false
var first_person := false
var sensitivity := 1.0
var yaw := 0.0
var pitch := -0.19
var prompt := ""
var camera := preload("res://follow_camera.gd").new()
var character: Node3D
var _interaction := preload("res://interaction.gd").new()
var _step_distance := 0.0


func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.height = 1.80
	shape.radius = 0.31
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.height * 0.5
	add_child(collider)
	floor_snap_length = 0.18
	character = load("res://character.gd").new()
	add_child(character)
	add_child(camera)
	camera.configure(self)
	camera.global_position = global_position + camera.EYE
	_interaction.configure(self)


func look(delta: Vector2) -> void:
	var gain := 0.0035 * sensitivity
	yaw = wrapf(yaw - delta.x * gain, -PI, PI)
	pitch = clampf(pitch - delta.y * gain, -1.18, 0.98)


func interact() -> void:
	_interaction.use(self)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		look(event.relative)


func _key(primary: Key, alternate: Key) -> float:
	return float(Input.is_physical_key_pressed(primary) or Input.is_key_pressed(alternate))


func _physics_process(delta: float) -> void:
	var keys := Vector2(
		_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT),
		_key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP))
	var axis := (keys + stick).limit_length()
	var running := sprint or Input.is_key_pressed(KEY_SHIFT)
	var direction := Vector3(axis.x, 0, axis.y).rotated(Vector3.UP, yaw)
	var horizontal := Vector3(velocity.x, 0, velocity.z)
	horizontal = horizontal.move_toward(direction * (RUN if running else WALK), delta * 16.0)
	velocity = Vector3(horizontal.x, maxf(velocity.y - GRAVITY * delta, -30.0), horizontal.z)
	if first_person:
		rotation.y = yaw
	elif direction.length_squared() > 0.001:
		var heading := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, heading, 1.0 - exp(-14.0 * delta))
	move_and_slide()
	var displacement := get_position_delta()
	var travel := Vector2(displacement.x, displacement.z).length()
	character.move_speed(travel / delta)
	if is_on_floor() and travel > 0.0001:
		_step_distance += travel
		if _step_distance >= (1.15 if running else 0.78):
			_step_distance = 0.0
			sound.emit("step")
	else:
		_step_distance = 0.0
	character.visible = camera.follow(global_position, yaw, pitch, first_person, delta)
	prompt = _interaction.focus(camera, global_position + camera.EYE)
