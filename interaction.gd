extends RefCounted
## A usable body supplies a "prompt" and either toggle() or a "detail".
## Resolve both what the player sees and what the player can physically reach.

const REACH := 2.65
var target: CollisionObject3D
var _ray := PhysicsRayQueryParameters3D.new()


func configure(body: CharacterBody3D) -> void:
	_ray.exclude = [body.get_rid()]
	_ray.collision_mask = body.collision_mask


func focus(camera: Camera3D, eye: Vector3) -> String:
	target = null
	var space := camera.get_world_3d().direct_space_state
	var forward := -camera.global_basis.z
	_ray.from = camera.global_position
	_ray.to = _ray.from + forward * (_ray.from.distance_to(eye) + REACH)
	var hit := space.intersect_ray(_ray)
	if hit.is_empty() or not hit.collider.has_meta("prompt"):
		return ""
	if eye.distance_to(hit.position) > REACH:
		return ""
	# The offset camera must not allow interactions around a corner.
	if not _ray.from.is_equal_approx(eye):
		_ray.from = eye
		_ray.to = hit.position + (hit.position - eye).normalized() * 0.02
		var obstruction := space.intersect_ray(_ray)
		if not obstruction.is_empty() and obstruction.collider != hit.collider:
			return ""
	target = hit.collider
	return str(target.get_meta("prompt"))


func use(player: CharacterBody3D) -> void:
	if not is_instance_valid(target):
		return
	if target.has_method("toggle"):
		target.call("toggle")
		player.sound.emit("door")
	elif target.has_meta("detail"):
		player.inspected.emit(str(target.get_meta("detail")), bool(target.get_meta("manager", false)))
