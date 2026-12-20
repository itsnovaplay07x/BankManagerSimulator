extends Control

const WHITE = Color("f6fafc")
const GOLD = Color("efca8e")
const MUTED = Color("b3cbd4")
const NAVY = Color("08202e")
const PANEL = Color("082536ed")
const LINE = Color("81b3c25a")
const BOLD = preload("res://ui/NotoSans-Bold.ttf")
const REG = preload("res://ui/NotoSans-Regular.ttf")
const LOGO = preload("res://ui/logo.svg")
var game
var mode = ""
var touches = {}
var stick_center = Vector2.ZERO
var notice = ""
var expiry = 0
var styles = {}
var tex = GradientTexture1D.new()

func setup(owner_node):
	game = owner_node
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(rebuild)

func show_page(page):
	mode = page
	touches.clear()
	if game.player:
		game.player.stick = Vector2.ZERO
		game.player.sprint = false
	rebuild()
	modulate.a = 0.6
	create_tween().tween_property(self,"modulate:a",1.0,0.16)

func style(color, border=Color.TRANSPARENT,r=10):
	var key = [color,border,r]
	if not styles.has(key):
		var box = StyleBoxFlat.new()
		box.bg_color = color
		box.set_corner_radius_all(r)
		box.border_color = border
		box.set_border_width_all(1)
		styles[key] = box
	return styles[key]

func btn(title, pos, width, action, primary=false, disabled=false):
	var b = Button.new()
	b.text = title
	b.position = pos
	b.size = Vector2(width,56)
	b.disabled = disabled
	b.focus_mode = FOCUS_NONE
	b.add_theme_font_override("font", BOLD)
	b.add_theme_font_size_override("font_size",19)
	for state in ["normal","hover","pressed","disabled","hover_pressed"]:
		var fill = GOLD if primary else Color("153647ee")
		if state == "hover":
			fill = fill.lightened(0.12)
		if state.contains("pressed"):
			fill = Color("62b9b2")
		b.add_theme_stylebox_override(state, style(fill,LINE))
		b.add_theme_color_override("font_"+state+"_color",NAVY if primary else WHITE)
	b.add_theme_color_override("font_color", NAVY if primary else WHITE)
	b.add_theme_color_override("font_disabled_color",Color("81919a"))
	b.pressed.connect(func():
		game.audio.play("click")
		action.call())
	add_child(b)

func rebuild():
	for c in get_children():
		remove_child(c)
		c.queue_free()
	queue_redraw()
	if not game:
		return
	var base = center_panel()
	match mode:
		"home","pause":
			var p = menu_origin()+Vector2(0,253)
			var paused = mode=="pause"
			btn("Resume" if paused else "New Game",p,360,game.resume if paused else game.new_game,true)
			if paused:
				btn("Save & return to menu",p+Vector2(0,68),360,game.home)
			else:
				btn("Continue",p+Vector2(0,68),360,game.restore,false,game.store.game().is_empty())
			btn("Settings",p+Vector2(0,136),360,show_page.bind("settings"))
			btn("Credits",p+Vector2(0,204),174,show_page.bind("credits"))
			btn("Exit",p+Vector2(186,204),174,game.exit_game)
		"settings":
			for i in game.store.DEFAULTS.size():
				var key = game.store.DEFAULTS.keys()[i]
				var pos = base+Vector2(40+(i%2)*424,122+floori(i/2.0)*90)
				btn("−",pos,62,game.adjust.bind(key,-1))
				btn("+",pos+Vector2(314,0),62,game.adjust.bind(key,1))
			btn("Done",base+Vector2(464,482),376,game.back,true)
		"credits":
			btn("Back",base+Vector2(40,482),376,game.back,true)

func menu_origin():
	return Vector2(round(size.x*0.075),round(size.y/2-301))

func center_panel():
	return (size-Vector2(880,580))/2

func label(text,pos,px=20,color=WHITE,bold=false,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(BOLD if bold else REG,pos,text,align,width,px,color)

func _draw():
	if not game:
		return
	if mode=="hud":
		hud()
		return
	if mode in ["home","pause"]:
		var grad = Gradient.new()
		grad.offsets = PackedFloat32Array([0,0.29,0.62,1])
		grad.colors = PackedColorArray([Color("041724"),Color("061c2af8"),Color("05203052"),Color("05182612")])
		tex.gradient = grad
		draw_texture_rect(tex,Rect2(Vector2.ZERO,size),false)
		var p = menu_origin()
		draw_texture_rect(LOGO,Rect2(p,Vector2(52,52)),false)
		label("M E R I D I A N   B A N K",p+Vector2(66,34),18,GOLD,true)
		label("Bank Manager",p+Vector2(-3,136),57,WHITE,true)
		label("Simulator",p+Vector2(-3,199),57,GOLD,true)
		draw_line(p+Vector2(0,227),p+Vector2(360,227),LINE,2)
		label("GAME PAUSED" if mode=="pause" else "RIVERSIDE BRANCH",p+Vector2(0,573),15,MUTED,true)
		label("v0.1.0",p+Vector2(300,573),16,MUTED)
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("041421bb"))
	var pos = center_panel()
	draw_style_box(style(NAVY,LINE,20),Rect2(pos,Vector2(880,580)))
	label(mode.capitalize(),pos+Vector2(40,62),34,GOLD,true)
	if mode == "settings":
		for i in game.store.DEFAULTS.size():
			var k = game.store.DEFAULTS.keys()[i]
			var pt = pos+Vector2(40+(i%2)*424,122+floori(i/2.0)*90)
			label(k,pt+Vector2(0,-6),16,MUTED)
			label(game.setting_text(k),pt+Vector2(0,36),20,WHITE,true,376,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var lines = ["Bank Manager Simulator   /   Phase 1","Built with Godot Engine • godotengine.org/license","Microsoft Rocketbox © 2020 Microsoft • MIT","Noto Sans © Google • SIL Open Font License","Original branch and audio • Meridian Bank is fictional.","","Move with the left stick. Drag on the right to look.","Aim at doors, desks and equipment, then press Use.","Desktop   WASD   /   Shift   /   RMB   /   E   /   C   /   Esc"]
		for i in lines.size():
			label(lines[i],pos+Vector2(40,121+i*38),20,WHITE,i==0)

func buttons():
	return {"Run":size-Vector2(263,106),"Use":size-Vector2(104,145),"View":Vector2(size.x-94,174),"II":Vector2(size.x-77,55)}

func hud():
	draw_style_box(style(PANEL,LINE),Rect2(30,24,368,84))
	draw_texture_rect(LOGO,Rect2(42,35,62,62),false)
	label("MERIDIAN BANK",Vector2(119,57),16,MUTED,true)
	label(game.money(),Vector2(119,91),26,GOLD,true)
	draw_style_box(style(PANEL,LINE),Rect2(size.x-412,24,268,62))
	label(game.clock_text(),Vector2(size.x-412,63),19,WHITE,true,268,HORIZONTAL_ALIGNMENT_CENTER)
	draw_style_box(style(PANEL),Rect2(30,118,368,48))
	label("◆",Vector2(46,150),19,GOLD)
	label(game.objective(),Vector2(75,150),18)
	var center = size/2
	draw_circle(center,5,NAVY)
	draw_circle(center,3,WHITE)
	var hint = notice if Time.get_ticks_msec()<expiry else game.player.prompt
	if hint:
		var w = clampf(REG.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+50,250,size.x-640)
		draw_style_box(style(PANEL,LINE),Rect2((size.x-w)/2,size.y-178,w,104))
		draw_multiline_string(REG,Vector2((size.x-w)/2+12,size.y-137),hint,HORIZONTAL_ALIGNMENT_CENTER,w-24,19,3,GOLD)
	var pad = stick_center if "move" in touches.values() else Vector2(162,size.y-154)
	draw_circle(pad,100,Color("06203088"))
	draw_circle(pad,100,Color("ffffff99"),false,2,true)
	draw_circle(pad+game.player.stick*65,39,Color("f9ffffc0"),true,-1,true)
	var controls = buttons()
	for k in controls:
		var pt = controls[k]
		var active = k in touches.values() or (k=="Use" and game.player.prompt!="")
		var radius = 42 if k in ["View","II"] else 58
		draw_circle(pt,radius,GOLD if active else Color("082536bf"),true,-1,true)
		draw_circle(pt,radius,Color("ffffff99"),false,2,true)
		label(k,pt+Vector2(-60,8),21,NAVY if active else WHITE,true,120,HORIZONTAL_ALIGNMENT_CENTER)

func touch(e):
	if e is InputEventScreenTouch:
		if not e.pressed:
			match touches.get(e.index):
				"move": game.player.stick = Vector2.ZERO
				"Run": game.player.sprint = false
			touches.erase(e.index)
			return
		var controls = buttons()
		for key in controls:
			if e.position.distance_to(controls[key])<= (50 if key in ["View","II"] else 67):
				touches[e.index] = key
				match key:
					"II": game.pause_game()
					"View": game.switch_camera()
					"Use": game.player.interact()
					"Run": game.player.sprint = true
				return
		if e.position.x<size.x*0.45 and not "move" in touches.values():
			touches[e.index] = "move"
			stick_center = e.position
		elif not "look" in touches.values():
			touches[e.index] = "look"
	elif e is InputEventScreenDrag:
		match touches.get(e.index):
			"move": game.player.stick = ((e.position-stick_center)/65.0).limit_length()
			"look": game.player.look(e.relative)
