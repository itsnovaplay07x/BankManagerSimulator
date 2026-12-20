extends Node

var store = preload("res://storage.gd").new()
var ui = preload("res://ui/screen.gd").new()
var audio = preload("res://audio.gd").new()
var branch = preload("res://branch.gd").new()
var lobby = Camera3D.new()
var portrait = preload("res://character.gd").new()
var player
var balance = 1000000
var elapsed = 0.0
var completed = []
var save_timer = 0.0
const CHOICES = {
	"Quality":["Low","Medium","High"],"FPS":["30","60"],
	"Resolution":["65%","80%","100%"],"Shadows":["Off","Low","High"],
	"Camera":["Third person","First person"]
}

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	branch.process_mode = PROCESS_MODE_PAUSABLE
	if "--regression" in OS.get_cmdline_user_args():
		store.folder = "user://regression/"
		DirAccess.make_dir_recursive_absolute(store.folder)
	store.load_settings()
	add_child(branch)
	add_child(audio)
	add_child(lobby)
	lobby.position = Vector3(0,1.52,6)
	lobby.fov = 50
	lobby.rotation.x = -0.12
	add_child(portrait)
	portrait.position = Vector3(0.67,0,4.28)
	portrait.rotation.y = PI-0.62
	add_child(ui)
	ui.setup(self)
	apply_settings()
	home()
	if "--regression" in OS.get_cmdline_user_args():
		load("res://regression.gd").new().run(self)

func setting_text(key):
	var v = store.prefs[key]
	if CHOICES.has(key):
		return CHOICES[key][v]
	return ("%0.1fx" % (0.25+v*0.15)) if key=="Sensitivity" else str(v*10)+"%"

func adjust(key,amount):
	var idx = store.DEFAULTS.keys().find(key)
	var p = store.prefs
	p[key] = wrapi(p[key]+amount,0,store.LIMITS[idx]+1)
	if key=="Quality":
		p.Shadows = p.Quality
		p.Resolution = p.Quality
	apply_settings()
	store.write("settings",p)
	if key=="Camera" and not player:
		var d = store.game()
		if d:
			d.first = p.Camera==1
			store.write("branch",d)
	ui.queue_redraw()

func apply_settings():
	var p = store.prefs
	Engine.max_fps = 30 if p.FPS==0 else 60
	get_viewport().scaling_3d_scale = [0.65,0.8,1.0][p.Resolution]
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][p.Quality]
	for sun in get_tree().get_nodes_in_group("sun"):
		sun.shadow_enabled = p.Shadows>0
		sun.directional_shadow_max_distance = 16 if p.Shadows==1 else 38
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if p.Shadows==1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	audio.levels(p.Master/10.0,p.Music/10.0,p.Effects/10.0)
	if player:
		player.sensitivity = 0.25+p.Sensitivity*0.15
		player.first_person = p.Camera==1

func home():
	if player:
		save()
		player.queue_free()
		player = null
	portrait.show()
	lobby.current = true
	get_tree().paused = true
	ui.show_page("home")

func new_game():
	start({})

func restore():
	var data = store.game()
	if data:
		start(data)
	else:
		ui.rebuild()

func start(data):
	portrait.hide()
	player = preload("res://player.gd").new()
	player.process_mode = PROCESS_MODE_PAUSABLE
	player.position = Vector3(data.get("x",0),data.get("y",0),data.get("z",6))
	player.yaw = data.get("yaw",0)
	player.pitch = data.get("pitch",-0.19)
	player.rotation.y = data.get("heading",0)
	player.sound.connect(audio.play)
	player.inspected.connect(inspect_item)
	add_child(player)
	var doors = get_tree().get_nodes_in_group("doors")
	var states = data.get("doors",[])
	for i in doors.size():
		doors[i].restore(i<states.size() and states[i])
	balance = int(data.get("balance",1000000))
	elapsed = data.get("time",0)
	completed = data.get("completed",[])
	if data:
		store.prefs.Camera = int(data.first)
	apply_settings()
	ui.expiry = 0
	resume()
	save()

func inspect_item(detail,manager):
	ui.notice = detail
	ui.expiry = Time.get_ticks_msec()+4200
	if manager and not "explore" in completed:
		completed.append("explore")
		save()

func objective():
	return "Branch explored" if completed else "Explore your bank branch."

func money():
	var digits = str(balance)
	var result = digits.right(3)
	var prefix = digits.left(maxi(0,digits.length()-3))
	while prefix.length()>0:
		result = prefix.right(2)+","+result
		prefix = prefix.left(maxi(0,prefix.length()-2))
	return "₹"+result

func clock_text():
	var dt = Time.get_datetime_dict_from_unix_time(1767258000+int(elapsed))
	return "%02d / %02d / %04d    %02d:%02d" % [dt.day,dt.month,dt.year,dt.hour,dt.minute]

func save():
	if not player:
		return
	var doors = []
	for door in get_tree().get_nodes_in_group("doors"):
		doors.append(door.opened)
	var pos = player.position
	if not store.write("branch",{"x":pos.x,"y":pos.y,"z":pos.z,"yaw":player.yaw,
		"heading":player.rotation.y,"pitch":player.pitch,"first":player.first_person,
		"time":elapsed,"balance":balance,"completed":completed,"doors":doors}):
		ui.notice = "Could not save. Check device storage."
		ui.expiry = Time.get_ticks_msec()+5000
	save_timer = 0

func _process(delta):
	if ui.mode!="hud":
		return
	elapsed += delta*30
	save_timer += delta
	if save_timer>25:
		save()
	ui.queue_redraw()

func pause_game():
	get_tree().paused = true
	ui.show_page("pause")
	save()

func resume():
	get_tree().paused = false
	ui.show_page("hud")

func switch_camera():
	adjust("Camera",1)

func exit_game():
	save()
	audio.silence()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func back():
	match ui.mode:
		"home": exit_game()
		"hud": pause_game()
		"pause": resume()
		_: ui.show_page("pause" if player else "home")

func _notification(what):
	if not is_node_ready():
		return
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		back()
	elif what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if ui.mode=="hud":
			pause_game()
		else:
			save()
	elif what==NOTIFICATION_WM_CLOSE_REQUEST:
		save()

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			back()
		elif ui.mode=="hud":
			match e.keycode:
				KEY_E: player.interact()
				KEY_C: switch_camera()
	elif ui.mode=="hud":
		ui.touch(e)
