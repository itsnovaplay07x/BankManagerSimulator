extends Camera3D
## A swept volume keeps the near plane clear of furniture and partitions.
## The arm contracts immediately and extends more slowly when space returns.

const EYE := Vector3(0, 1.60, 0)
const ARM := Vector3(0.40, 0.25, 2.65)
var _sweep := PhysicsShapeQueryParameters3D.new()
var _reach := ARM.length()


func configure(body: CharacterBody3D) -> void:
	top_level = true
	near = 0.045
	far = 100.0
	fov = 62.0
	var volume := SphereShape3D.new()
	volume.radius = 0.16
	_sweep.shape = volume
	_sweep.margin = 0.02
	_sweep.exclude = [body.get_rid()]
	_sweep.collision_mask = body.collision_mask
	current = true


func follow(feet: Vector3, yaw: float, pitch: float, first: bool, delta: float) -> bool:
	var eye := feet + EYE
	var view := Basis.from_euler(Vector3(pitch, yaw, 0))
	if first:
		_reach = 0.0
		global_transform = Transform3D(view, eye)
		return false

	_sweep.transform = Transform3D(Basis.IDENTITY, eye)
	_sweep.motion = view * ARM
	var fractions := get_world_3d().direct_space_state.cast_motion(_sweep)
	var limit := fractions[0] * ARM.length()
	_reach = minf(limit, _reach + 7.5 * delta)
	# Hide the entire model when the camera is pushed inside its silhouette.
	var visible_body := _reach > 0.72
	var offset := _sweep.motion.normalized() * _reach if visible_body else Vector3.ZERO
	global_transform = Transform3D(view, eye + offset)
	return visible_body
