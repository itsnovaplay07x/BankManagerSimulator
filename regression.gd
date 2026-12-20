extends Node

var game
var failed = 0

func check(ok, title):
	if ok:
		print("PASS ",title)
	else:
		failed += 1
		push_error(title)

func finger(index,pos,pressed=true):
	var e = InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	game._input(e)

func drag(index,pos,delta):
	var e = InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	e.relative = delta
	game._input(e)

func frames(n):
	for i in n:
		await get_tree().physics_frame

func run(g):
	game = g
	g.add_child(self)
	await get_tree().process_frame
	check(g.ui.mode=="home" and g.ui.get_child_count()==5,"Menu startup")
	g.store.prefs = g.store.DEFAULTS.duplicate()
	g.store.write("branch",{"time":"invalid"})
	check(g.store.game().is_empty(),"Reject invalid save")
	g.ui.get_child(0).pressed.emit()
	await frames(3)
	var p = g.player
	check(g.money()=="₹10,00,000" and p.is_on_floor(),"Spawn and balance")
	check(p.character.animator.current_animation=="Idle","Idle")
	finger(0,Vector2(162,566))
	drag(0,Vector2(162,470),Vector2(0,-96))
	await frames(9)
	check(p.position.z<5.9 and p.character.animator.current_animation=="Walk","Joystick walk")
	finger(1,g.ui.buttons().Run)
	finger(2,Vector2(790,320))
	drag(2,Vector2(820,320),Vector2(30,0))
	await frames(10)
	check(p.sprint and p.yaw<0 and p.character.animator.current_animation=="Run","Simultaneous run, stick and look")
	for i in 3:
		finger(i,Vector2.ZERO,false)
	finger(3,g.ui.buttons().View)
	await frames(2)
	check(p.first_person and not p.character.visible,"First person")
	g.pause_game()
	var pos = p.position
	await frames(3)
	check(g.ui.mode=="pause" and pos==p.position,"Pause")
	g.adjust("Master",-1)
	var other = load("res://storage.gd").new()
	other.folder = g.store.folder
	other.load_settings()
	check(other.prefs.Master==7,"Reload preferences")
	g.resume()
	p.position = Vector3(0,0,8)
	p.velocity = Vector3.ZERO
	p.yaw = PI
	p.pitch = 0
	p.stick = Vector2.UP
	await frames(40)
	check(p.position.z<8.9 and p.prompt.contains("Entrance"),"Closed door collision and ray")
	p.stick = Vector2.ZERO
	p.interact()
	await frames(34)
	var entrance
	for d in get_tree().get_nodes_in_group("doors"):
		if d.title=="Entrance":
			entrance = d
	check(entrance and entrance.opened,"Open entrance")
	p.stick = Vector2.UP
	await frames(50)
	check(p.position.z>9.4,"Cross threshold")
	p.stick = Vector2.ZERO
	p.yaw = 0
	g.inspect_item("Desk",true)
	g.home()
	await frames(2)
	g.restore()
	await frames(2)
	check(g.player.position.z>9.4 and g.player.first_person and g.completed.has("explore") and entrance.opened,"Continue with door and objective state")
	g.switch_camera()
	await frames(12)
	check(g.player.character.visible,"Third person")
	print("Regression failures: ",failed)
	g.audio.silence()
	await frames(12)
	get_tree().quit(int(failed>0))
