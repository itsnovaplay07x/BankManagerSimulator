extends Node3D
## In-place rig shared by the player and future staff. Forward is local -Z.
@export var avatar: PackedScene = preload("res://characters/manager.glb")
@export var walk_stride_speed := 1.40
@export var run_stride_speed := 3.07
var animator: AnimationPlayer


func _ready() -> void:
	var model := avatar.instantiate() as Node3D
	model.rotation.y = PI
	add_child(model)
	animator = model.get_node("AnimationPlayer")
	for clip in [&"Idle", &"Walk", &"Run"]:
		animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animator.play(&"Idle")


func move_speed(speed: float) -> void:
	var clip: StringName = &"Idle"
	var rate := 1.0
	# Separate enter and exit thresholds avoid flickering on glancing collisions.
	if speed > (2.05 if animator.current_animation == &"Run" else 2.4):
		clip = &"Run"
		rate = clampf(speed / run_stride_speed, 0.75, 1.45)
	elif speed > (0.04 if animator.current_animation == &"Walk" else 0.12):
		clip = &"Walk"
		rate = clampf(speed / walk_stride_speed, 0.45, 1.5)
	if animator.current_animation != clip:
		animator.play(clip, 0.16)
	animator.speed_scale = rate
