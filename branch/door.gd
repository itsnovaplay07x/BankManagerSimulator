extends StaticBody3D

# The door and the reader next to it both accept the same Use action.
class Reader extends StaticBody3D:
	var target
	func toggle():
		target.toggle()

var opened := false
var title: String
var reader: Reader
var closed_pose: Transform3D
var slide: Vector3
var motor: Tween
var heavy := false

func setup(label: String, width: float, is_vault: bool):
	title = label
	closed_pose = transform
	slide = basis.x * (-width - 0.08)
	heavy = is_vault
	reader = Reader.new()
	reader.target = self
	get_parent().add_child(reader)
	add_to_group("doors")
	restore(false)

func restore(value: bool):
	if motor:
		motor.kill()
	opened = value
	transform = closed_pose
	if opened:
		position += slide
	_update_prompt()

func _update_prompt():
	var text = ("Close " if opened else "Open ") + title
	set_meta("prompt", text)
	reader.set_meta("prompt", text)

func toggle():
	if motor and motor.is_running():
		return
	if opened and _occupied():
		return
	opened = not opened
	_update_prompt()
	motor = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	motor.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motor.tween_property(self, "position", closed_pose.origin + (slide if opened else Vector3.ZERO),
			1.25 if heavy else 0.46)

func _occupied() -> bool:
	var query = PhysicsShapeQueryParameters3D.new()
	var clearance = BoxShape3D.new()
	clearance.size = Vector3(slide.length(), 1.9, 0.6)
	query.shape = clearance
	query.transform = get_parent_node_3d().global_transform * closed_pose
	for hit in get_world_3d().direct_space_state.intersect_shape(query):
		if hit.collider is CharacterBody3D:
			return true
	return false
