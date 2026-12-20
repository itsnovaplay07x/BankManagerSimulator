extends RefCounted

var folder = "user://"
const DEFAULTS = {
	"Quality":0, "FPS":0, "Resolution":1, "Shadows":0,
	"Master":8, "Music":4, "Effects":8, "Sensitivity":5, "Camera":0
}
const LIMITS = [2,1,2,2,10,10,10,10,1]
var prefs = DEFAULTS.duplicate()

func write(slot, data):
	var path = folder + slot
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify({"version":1, "data":data}))
	file.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK

func read(slot):
	var file = FileAccess.open(folder + slot, FileAccess.READ)
	if not file or file.get_length() > 65536:
		return {}
	var obj = JSON.parse_string(file.get_as_text())
	if obj is Dictionary and obj.get("version") == 1 and obj.get("data") is Dictionary:
		return obj.data
	return {}

func load_settings():
	var data = read("settings")
	for i in DEFAULTS.size():
		var key = DEFAULTS.keys()[i]
		if data.get(key) is float and data[key] >= 0 and data[key] <= LIMITS[i]:
			prefs[key] = int(data[key])

func game():
	var d = read("branch")
	if not (d.get("doors") is Array and d.get("completed") is Array and d.get("first") is bool):
		return {}
	for flag in d.doors:
		if not flag is bool:
			return {}
	for obj in d.completed:
		if not obj is String:
			return {}
	for key in ["x","y","z","yaw","pitch","heading","balance","time"]:
		if not d.get(key) is float or not is_finite(d[key]):
			return {}
	if abs(d.x)>16 or d.z < -14 or d.z>19 or d.y < -0.1 or d.y>3 or abs(d.pitch)>1.58:
		return {}
	if d.time<0 or d.time>3e9 or d.balance<0 or d.balance>1e12:
		return {}
	return d
