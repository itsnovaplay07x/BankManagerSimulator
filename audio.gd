extends Node

const MUSIC := preload("res://audio/ledger.ogg")
const ROOM := preload("res://audio/office.ogg")
const CLIPS := {
	"click": preload("res://audio/click.ogg"),
	"door": preload("res://audio/door.ogg"),
	"step": preload("res://audio/step0.ogg"),
	"step1": preload("res://audio/step1.ogg"),
	"step2": preload("res://audio/step2.ogg"),
	"step3": preload("res://audio/step3.ogg"),
}

var _music := AudioStreamPlayer.new()
var _room := AudioStreamPlayer.new()
var _effects := {}
var _stride := 0
var _gain := Vector2(.48, .8)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in CLIPS:
		var source := AudioStreamPlayer.new()
		source.stream = CLIPS[id]
		source.max_polyphony = 3
		add_child(source)
		_effects[id] = source
	for player in [_music, _room]:
		var clip: AudioStreamOggVorbis = MUSIC if player == _music else ROOM
		clip.loop = true
		player.stream = clip
		add_child(player)
	_apply()
	_music.play()
	_room.play()


func levels(master: float, music: float, effects: float) -> void:
	_gain = Vector2(music, effects).clamp(Vector2.ZERO, Vector2.ONE) * clampf(master, 0, 1)
	_apply()


func _apply() -> void:
	_music.volume_linear = _gain.x * .51
	_room.volume_linear = _gain.y * .41
	for id in _effects:
		_effects[id].volume_linear = _gain.y * (.62 if id == "door" else .43)


func play(id: String) -> void:
	if id == "step":
		id = ["step", "step1", "step2", "step3"][_stride]
		_stride = (_stride + 1) % 4
	if _effects.has(id):
		_effects[id].play()

func silence():
	for source in get_children():
		source.stop()
		source.stream = null
