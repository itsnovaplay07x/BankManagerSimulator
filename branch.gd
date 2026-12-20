extends Node3D

# Dimensions in metres. +Z faces the lobby from the teller counter.
const Door = preload("res://branch/door.gd")
const PALETTE = {
	"wall":"eeeae1", "paper":"f9f8f2", "slate":"415262", "steel":"9daab0",
	"ink":"172532", "black":"10171e", "jade":"064c4e", "gold":"d9a961",
	"oak":"ffffff", "stone":"ecebe9", "road":"ffffff", "glass":"85c8ce32",
	"lamp":"fff6df", "pixel":"7fe1d7", "light":"dceff0", "blue":"0a3851",
	"sofa":"285455", "rug":"536572", "shadow":"ffffff", "leaf":"44764c",
	"sprout":"779348", "clay":"c88b68", "cream":"efe4c8", "linen":"cecbc1",
	"bluegrey":"7892aa", "sand":"bbada1", "rubber":"32404a", "mint":"89b3ad"
}
const TILES = {
	"oak":["walnut",0.72], "stone":["porcelain",0.8], "road":["grit",0.5],
	"sofa":["weave",2.5], "rug":["weave",1.7], "shadow":["shadow",1.0]
}

var frame := Transform3D.IDENTITY
var solid: StaticBody3D
var batches := {}
var materials := {}
var assets := {}
var random := RandomNumberGenerator.new()

func _ready():
	random.seed = 82
	_lighting()
	_surfaces()
	solid = StaticBody3D.new()
	add_child(solid)
	_shell()
	_facade()
	_service_rooms()
	_lobby()
	_parking()
	_flush()

func _lighting():
	var world = WorldEnvironment.new()
	var env = Environment.new()
	var sky = Sky.new()
	var shader = ProceduralSkyMaterial.new()
	shader.sky_top_color = Color("5e92bd")
	shader.sky_horizon_color = Color("e6f1f4")
	shader.ground_horizon_color = Color("c8cfcb")
	shader.ground_bottom_color = Color("99a8af")
	sky.sky_material = shader
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f6f8ff")
	env.ambient_light_energy = 0.78
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	world.environment = env
	add_child(world)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54, -33, 0)
	sun.light_color = Color("ffedcf")
	sun.light_energy = 0.74
	sun.directional_shadow_max_distance = 28.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.add_to_group("sun")
	add_child(sun)

func _surfaces():
	assets.box = BoxMesh.new()
	var cylinder = CylinderMesh.new()
	cylinder.radial_segments = 16
	cylinder.rings = 1
	cylinder.height = 1
	assets.tube = cylinder
	var ball = SphereMesh.new()
	ball.height = 1
	ball.radial_segments = 10
	ball.rings = 5
	assets.ball = ball
	assets.plane = PlaneMesh.new()
	assets.plane.size = Vector2.ONE
	for id in PALETTE:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(PALETTE[id])
		mat.roughness = 0.82
		if id in TILES:
			mat.albedo_texture = load("res://branch/" + TILES[id][0] + ".png")
			if id != "shadow":
				mat.uv1_triplanar = true
				mat.uv1_world_triplanar = true
				mat.uv1_scale = Vector3.ONE * TILES[id][1]
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if id in ["glass","shadow"]:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if id in ["lamp","pixel","shadow"]:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if id in ["steel","gold","stone"]:
			mat.roughness = 0.39
		materials[id] = mat

func _at(x: float, z: float, angle := 0.0):
	frame = Transform3D(Basis(Vector3.UP,angle), Vector3(x,0,z))

func _pose(x,y,z,w,h,d,rot := Vector3.ZERO) -> Transform3D:
	return frame * Transform3D(Basis.from_euler(rot).scaled_local(Vector3(w,h,d)), Vector3(x,y,z))

func _draw(shape, id, pose: Transform3D):
	# One draw per material and shape, separated into cullable zones.
	var zone := Vector2i(floor((pose.origin.x+6)/12),floor((pose.origin.z+6)/12))
	var key = [shape,id,zone]
	if not batches.has(key):
		batches[key] = []
	batches[key].append(pose)

func _flush():
	for key in batches:
		var multi = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = assets[key[0]]
		multi.instance_count = batches[key].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i,batches[key][i])
		var item = MultiMeshInstance3D.new()
		item.multimesh = multi
		item.material_override = materials[key[1]]
		if key[1] in ["glass","lamp","shadow","wall","linen","stone"]:
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key[1] == "shadow":
			item.visibility_range_end = 16.0
		add_child(item)
	batches.clear()

func _shape(body: StaticBody3D, pose: Transform3D):
	var collider = CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = pose.basis.get_scale()
	body.add_child(collider)
	collider.transform = body.transform.affine_inverse() * pose.orthonormalized()

func _block(x,y,z,w,h,d,id,collide := false):
	var pose = _pose(x,y,z,w,h,d)
	_draw("box",id,pose)
	if collide:
		_shape(solid,pose)

func _device(x,y,z,w,h,d,prompt,detail) -> StaticBody3D:
	var body = StaticBody3D.new()
	body.set_meta("prompt",prompt)
	body.set_meta("detail",detail)
	add_child(body)
	_shape(body,_pose(x,y,z,w,h,d))
	return body

func _shade(x,z,width,depth):
	_draw("plane","shadow",_pose(x,.014,z,width,1,depth))

func _text(text,x,y,z,size,ink := "lamp",reverse := false):
	var node = Label3D.new()
	node.text = text
	node.font_size = 64
	node.pixel_size = size/48.0
	node.outline_size = 0
	node.modulate = Color(PALETTE[ink])
	node.double_sided = false
	node.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	node.visibility_range_end = 24 if size > .09 else 10
	node.transform = frame * Transform3D(Basis(Vector3.UP,PI if reverse else 0),Vector3(x,y,z))
	add_child(node)

func _shell():
	_block(0,-.12,-2.5,30,.24,23,"stone",true)
	_block(0,3.7,-2.5,30.2,.2,23.2,"linen",true)
	for side in [-1,1]:
		_block(15*side,1.8,-2.5,.22,3.6,23,"wall",true)
		for z in [-3,3]:
			_block(12*side,1.8,z,6,3.6,.16,"wall",true)
			_block(12*side,.075,z,6,.15,.21,"slate")
		_block(side*5,1.8,-11.5,.16,3.6,5,"wall",true)
	_block(0,1.8,-14,30,3.6,.18,"wall",true)
	_block(0,.08,-13.88,30,.16,.07,"slate")
	for x in range(-14,15,2):
		_block(x,3.591,-2.5,.019,.015,23,"sand")
	for z in range(-13,10,2):
		_block(0,3.591,z,30,.015,.019,"sand")
	for x in range(-12,13,4):
		for z in range(-12,9,4):
			_block(x,3.56,z,1.59,.055,.44,"steel")
			_block(x,3.523,z,1.51,.025,.36,"lamp")
	for x in [-8.8,8.8]:
		_block(x,3.35,0,.44,.5,18,"oak")
		_block(x,3.33,0,.47,.055,18,"lamp")

func _door(title,span,finish,entry := false,vault := false):
	var opening = 2.1 if entry or vault else 1.54
	var edge = opening/2
	var wing = (span-opening)/2
	for side in [-1,1]:
		var c = side*(edge+wing/2)
		_block(c,1.8,0,wing,3.6,.18,finish,true)
		_block(c,.095,0,wing,.19,.26,"ink")
		if finish == "glass":
			_block(c,1.27,0,wing,.14,.192,"mint")
			_block(c,1.14,0,wing,.03,.192,"gold")
			for j in range(1,ceili(wing/2.0)):
				_block(side*(edge+2*j),1.8,0,.075,3.6,.205,"slate")
		_block(side*edge,1.245,0,.09,2.49,.3,"ink")
	_block(0,3,0,opening,1.2,.22,"wall",true)
	_block(0,2.63,0,opening+.58,.45,.33,"jade")
	_block(0,2.411,0,opening+.58,.028,.34,"gold")
	_text(title.to_upper(),0,2.64,.174,.137)
	_text(title.to_upper(),0,2.64,-.174,.137,"lamp",true)
	var door = Door.new()
	add_child(door)
	door.transform = frame * Transform3D(Basis.IDENTITY,Vector3(0,1.2,0))
	door.setup(title,opening,vault)
	_shape(door,_pose(0,1.2,0,opening,2.4,.14))
	_shape(door.reader,_pose(edge+.153,1.33,0,.29,.6,.312))
	for s in [-1,1]:
		_block(edge+.153,1.33,.128*s,.19,.36,.08,"black")
		_block(edge+.153,1.41,.171*s,.135,.073,.009,"pixel")
		for j in 3:
			_block(edge+.153,1.31-j*.042,.171*s,.11,.012,.009,"steel")
	_panel(door,0,0,0,opening,2.39,.085,"steel" if vault else ("glass" if entry else "oak"))
	for s in [-1,1]:
		_panel(door,s*(edge-.037),0,0,.073,2.4,.1,"ink")
		_panel(door,0,s*1.145,0,opening,.093,.11,"ink")
		if vault:
			_panel(door,0,0,.064*s,1.77,1.77,.04,"slate",true)
			_panel(door,0,0,.086*s,1.58,1.58,.03,"steel",true)
			_panel(door,0,0,.134*s,.57,.57,.115,"ink",true)
			for i in 4:
				var spoke = _panel(door,0,0,.21*s,.048,.82,.059,"gold")
				spoke.rotation.z = i*PI/4
			_panel(door,0,0,.24*s,.18,.18,.09,"gold",true)
		else:
			_panel(door,edge-.21,0,.068*s,.044,.57,.08,"gold")
			_panel(door,0,.06,.044*s,opening,.09,.006,"mint" if entry else "ink")

func _panel(parent,x,y,z,w,h,d,id,round_face := false):
	var part = MeshInstance3D.new()
	part.mesh = assets.tube if round_face else assets.box
	part.material_override = materials[id]
	part.position = Vector3(x,y,z)
	if round_face:
		part.rotation.x = PI/2
		part.scale = Vector3(w,d,h)
	else:
		part.scale = Vector3(w,h,d)
	parent.add_child(part)
	return part

func _facade():
	_at(0,9)
	_door("Entrance",18,"glass",true)
	for side in [-1,1]:
		_block(12*side,1.8,0,6,3.6,.2,"wall",true)
		_block(12*side,1.8,.12,5.7,3.6,.07,"oak")
	_block(0,3.33,.93,19,.36,2.2,"ink",true)
	_block(0,3.48,2.04,19,.035,.025,"gold")
	_text("M E R I D I A N    B A N K",0,3.32,2.05,.202)
	_block(0,.005,-1.1,4,.01,1.9,"rug")

func _service_rooms():
	for i in 6:
		var side = -1 if i<3 else 1
		var z = -6+(i%3)*6
		_at(side*9,z,-side*PI/2)
		if i == 2:
			_block(0,3,0,6,1.2,.2,"jade",true)
			_text("SELF SERVICE     /     ATM",0,2.85,.115,.201)
			for dx in [-1.55,0,1.55]:
				_at(-13.85,z+dx,PI/2)
				_atm()
			continue
		_door(["Manager","Loans","ATM","Security","Staff room","Restroom"][i],6,
				"glass" if i in [0,1,4] else "wall")
		_at(side*12.3,z,-side*PI/2)
		_block(0,.003,0,5,.006,4.45,"rug" if i != 5 else "stone")
		match i:
			0,1,3:
				_desk(i == 0)
				_chair(0,-.97,0,true)
				for s in [-1,1]:
					_chair(.72*s,1.11,PI)
				_cabinet(-1.73,-2.24)
				_plant(1.94,-1.96)
				_block(0,1.8,-2.54,2.33,3.6,.065,"jade")
				if i == 3:
					for x in [-.51,.51]:
						for y in [1.45,2.11]:
							_monitor(x,y,-2.42,.95)
					_device(0,1.8,-2.41,2,1.3,.21,"Inspect CCTV","Security feeds  •  Four cameras online")
				else:
					_logo(0,2.12,-2.48,.85)
			4:
				_block(0,.77,0,2.5,.08,1.1,"oak")
				_shape(solid,_pose(0,.4,0,2.5,.8,1.1))
				for s in [-1,1]:
					_block(.86*s,.37,0,.1,.74,.87,"ink")
					_chair(.61*s,.97,PI)
					_chair(.61*s,-.97,0)
				_block(0,.48,-2.15,4.5,.96,.75,"oak",true)
				_block(0,.98,-2.15,4.6,.044,.8,"cream")
				_block(.2,1.26,-2.14,.52,.53,.46,"black")
				_block(.2,1.36,-1.89,.46,.21,.06,"steel")
				_device(.2,1.26,-2.14,.52,.53,.46,"Inspect coffee machine","Coffee machine  •  Ready")
			5:
				for s in [-1,1]:
					_block(s*1.41,.44,-2.28,1.47,.88,.6,"wall",true)
					_block(s*1.41,1.62,-2.51,1.41,1.11,.04,"bluegrey")
					_draw("tube","paper",_pose(s*1.41,.92,-2.21,.68,.14,.44))
					_block(s*1.41,1.04,-2.4,.048,.25,.05,"steel")
					_block(s*1.41,1.14,-2.34,.05,.05,.15,"steel")
					_block(2.68,.65,.85*s,.31,.94,.45,"paper",true)
					_draw("ball","paper",_pose(2.34,.33,.85*s,.82,.42,.52))
					_draw("tube","linen",_pose(2.34,.53,.85*s,.76,.06,.46))
					_shape(solid,_pose(2.34,.26,.85*s,.8,.52,.5))
				_block(2.09,1,0,1.61,2,.085,"steel",true)
	_at(-10,-9)
	_door("Workstations",10,"glass")
	for x in [-13,-10,-7]:
		_at(x,-11.61)
		_desk()
		_chair(0,-1.08,0,true)
	_at(10,-9)
	_door("Cash storage",10,"wall")
	for x in [6.33,8.16,10,11.84,13.67]:
		_at(x,-13.33)
		_lockers()
	_at(0,-9)
	_door("Vault",10,"slate",false,true)
	for x in [-3.68,-1.84,0,1.84,3.68]:
		_at(x,-13.45)
		_lockers()
	for s in [-1,1]:
		_at(s*4.45,-11.66,-s*PI/2)
		_lockers()

func _lockers():
	_block(0,1.2,0,1.78,2.4,.62,"ink")
	_device(0,1.2,0,1.78,2.4,.72,"Inspect deposit boxes","Safe deposit boxes  •  Locked")
	for x in [-.66,-.22,.22,.66]:
		for i in 7:
			var y = .22+i*.327
			_block(x,y,.32,.425,.31,.046,"steel")
			_block(x+.13,y,.36,.075,.042,.031,"ink")
			_block(x-.09,y,.349,.134,.058,.012,"gold")

func _cabinet(x,z):
	_block(x,.91,z,1.02,1.82,.56,"oak",true)
	for i in 4:
		_block(x,.27+i*.42,z+.29,.97,.39,.03,"linen")
		_block(x,.36+i*.42,z+.32,.34,.029,.05,"steel")

func _atm():
	_block(0,1,0,1.25,2,.88,"ink")
	_block(0,1.41,.43,1.15,1.14,.07,"steel")
	_block(0,1.84,.47,1.15,.26,.07,"jade")
	_text("ATM",0,1.84,.512,.127)
	_monitor(-.105,1.38,.52,.68)
	_block(.37,1.36,.53,.19,.071,.065,"black")
	_block(.37,1.36,.57,.15,.015,.016,"pixel")
	_block(0,.99,.59,1.12,.066,.32,"steel")
	_block(0,.73,.46,.6,.11,.055,"slate")
	_block(0,.73,.496,.53,.03,.024,"black")
	_device(0,1,0,1.25,2,1.22,"Inspect ATM","Self-service terminal  •  Online")
	_shade(0,.1,2.6,1.77)

func _chair(x,z,yaw,office := false):
	var old = frame
	frame = frame * Transform3D(Basis(Vector3.UP,yaw),Vector3(x,0,z))
	_shade(0,0,1.39,1.26)
	_shape(solid,_pose(0,.45,0,.6,.9,.61))
	_block(0,.451,0,.59,.115,.54,"sofa")
	_draw("box","sofa",_pose(0,.73,-.253,.59,.66 if office else .5,.098,Vector3(-.11,0,0)))
	if office:
		_draw("tube","steel",_pose(0,.238,0,.085,.34,.085))
		for i in 3:
			_draw("box","ink",_pose(0,.062,0,.072,.057,.65,Vector3(0,i*PI/3,0)))
	else:
		for a in [-.24,.24]:
			for b in [-.22,.22]:
				_block(a,.201,b,.032,.402,.032,"steel")
	for s in [-1,1]:
		_block(s*.286,.64,0,.045,.043,.46,"ink")
		_block(s*.286,.55,.19,.036,.17,.04,"steel")
	frame = old

func _desk(manager := false):
	_shade(0,0,4,2.5)
	_block(0,.77,0,2.34,.084,.9,"oak")
	_block(0,.405,.34,2.16,.68,.06,"jade")
	for s in [-1,1]:
		_block(s*1.05,.375,0,.104,.75,.81,"oak")
	if manager:
		var desk = _device(0,.41,0,2.34,.82,.9,"Use manager's desk","Manager's desk  •  Branch overview")
		desk.set_meta("manager",true)
	else:
		_shape(solid,_pose(0,.41,0,2.34,.82,.9))
	_computer(-.44,.82,0)
	_block(.71,.832,.044,.34,.04,.41,"blue")
	_block(.71,.858,.044,.31,.014,.38,"paper")

func _computer(x,y,z):
	_block(x,y+.023,z,.31,.04,.19,"steel")
	_block(x,y+.119,z,.086,.2,.062,"slate")
	_block(x,y+.027,z-.298,.432,.032,.152,"ink")
	_block(x+.29,y+.022,z-.298,.068,.034,.103,"black")
	_monitor(x,y+.35,z,.66,true)
	_device(x,y+.296,z,.69,.59,.266,"Use bank computer","Meridian OS  •  Secure workstation ready")

func _monitor(x,y,z,w,back := false):
	var f = -1 if back else 1
	_block(x,y,z,w,w*.61,.068,"black")
	_block(x,y,z+.037*f,w*.94,w*.54,.009,"blue")
	_block(x,y+.2*w,z+.043*f,w*.93,w*.078,.006,"jade")
	for i in 4:
		_block(x-.19*w,y+(.088-i*.079)*w,z+.045*f,w*.39,w*.023,.005,"light")
		_block(x+(.09+.08*i)*w,y+(.028*i-.091)*w,z+.045*f,w*.046,w*(.09+.056*i),.005,"pixel")

func _plant(x,z):
	_shade(x,z,1.35,1.35)
	_shape(solid,_pose(x,.51,z,.53,1.02,.53))
	_draw("tube","cream",_pose(x,.31,z,.52,.62,.52))
	_draw("tube","gold",_pose(x,.55,z,.527,.034,.527))
	_draw("tube","ink",_pose(x,.621,z,.47,.01,.47))
	for i in 18:
		var a = TAU*i/18
		var rot = Vector3(random.randf_range(.14,1.11),a,0)
		var p = Vector3(x,.61,z) + Basis.from_euler(rot).y * random.randf_range(.31,.56)
		_draw("ball","leaf" if i%3 else "sprout",_pose(p.x,p.y,p.z,.164,.93,.057,rot))

func _logo(x,y,z,size):
	for side in [-1,1]:
		_draw("box","gold",_pose(x+side*size*.247,y+.25*size,z,size*.614,size*.115,.047,Vector3(0,0,-side*.548)))
		for col in [.112,.37]:
			_block(x+side*col*size,y-size*.112,z,.131*size,(.688-col*.65)*size,.042,"gold")

func _lobby():
	_at(0,-5.5)
	_block(0,1.8,0,10.8,3.6,.26,"oak",true)
	_block(0,1.8,.16,6.84,3.6,.112,"jade")
	for side in [-1,1]:
		for j in 16:
			_block(side*(3.54+j*.116),1.8,.155,.06,3.6,.112,"sand" if j%3 else "oak")
		_block(side*3.395,1.8,.227,.039,3.6,.042,"lamp")
	_logo(0,2.93,.26,.71)
	_text("M E R I D I A N    B A N K",0,2.17,.239,.29)
	_text("C U S T O M E R    S E R V I C E",0,1.73,.238,.11,"gold")
	_at(0,-3.14)
	_block(0,.491,0,10.72,.961,.97,"oak",true)
	_block(0,1.006,0,10.84,.069,1.06,"cream")
	_block(0,.177,.49,10.72,.18,.028,"ink")
	_block(0,.29,.49,10.72,.026,.039,"lamp")
	_block(0,.93,.49,10.72,.021,.039,"gold")
	_shade(0,.4,17,2.1)
	for i in 4:
		var x = -4.02+2.68*i
		_computer(x-.44,1.04,0)
		_chair(x,-1.04,0,true)
		_block(x,.611,.52,1.6,.52,.049,"jade")
		_text("TELLER    0"+str(i+1),x,.61,.555,.149)
		_block(x+.48,1.14,.27,.49,.2,.051,"ink")
		_text("OPEN",x+.48,1.14,.301,.079,"pixel")
	for x in [-5.36,-2.68,0,2.68,5.36]:
		_block(x,1.41,0,.039,.75,1.04,"glass",true)
		_block(x,1.41,.52,.039,.75,.033,"steel")
		_block(x,1.785,0,.039,.039,1.06,"steel")
	for s in [-1,1]:
		_plant(s*5.91,1.18)
		_plant(s*7.87,10.92)
		_block(s*2.42,.003,5.59,.049,.006,10.66,"gold")
		_block(s*2.53,.003,5.59,.025,.006,10.66,"slate")
	_at(-4.27,3.03,.31)
	_block(0,.51,0,3.4,1.02,1.03,"jade",true)
	_block(0,1.05,0,3.57,.088,1.14,"oak")
	_block(0,.095,0,3.44,.17,1.06,"ink")
	_block(0,.19,0,3.43,.022,1.05,"lamp")
	_logo(-1,.62,.55,.48)
	_text("RECEPTION",.36,.586,.523,.201)
	_computer(-.58,1.1,.03)
	_chair(-.46,-1.11,0,true)
	_plant(1.92,-.69)
	_at(4.98,3.73)
	_block(0,.005,0,3.91,.009,5.4,"rug")
	for s in [-1,1]:
		for i in [-1,0,1]:
			_chair(s*1.23,i*.86,-s*PI/2)
		_draw("tube","ink",_pose(0,.19,s*.6,.29,.38,.29))
		_draw("tube","oak",_pose(0,.405,s*.6,.83,.05,.83))
		_shape(solid,_pose(0,.21,s*.6,.83,.42,.83))
		_block(0,.45,s*.6,.24,.039,.32,"cream")
	_block(0,2.74,0,2.48,.4,.093,"jade")
	for x in [-1,1]:
		_block(x,3.27,0,.03,.66,.03,"steel")
	_text("WAITING AREA",0,2.74,.051,.151)
	_text("WAITING AREA",0,2.74,-.051,.151,"lamp",true)

func _parking():
	_at(0,0)
	_block(0,-.115,14,32,.23,10,"road",true)
	_block(0,.002,10.33,30,.004,2.66,"stone")
	_block(0,.32,19,32,.64,.18,"sand",true)
	_shape(solid,_pose(0,1.84,19,32,3.7,.24))
	for side in [-1,1]:
		_block(side*15.5,1.8,9,1,3.6,.19,"wall",true)
		_block(side*16,.36,14,.24,.72,10,"sand",true)
		_shape(solid,_pose(side*16,1.84,14,.24,3.7,10))
		for i in 6:
			_block(side*(2.17+2.65*i),.009,15.6,.077,.018,5.41,"paper")
			_block(side*(2.17+2.65*i),.066,18,.82,.13,.21,"gold",true)
		for i in 4:
			_plant(side*(4.8+3*i),9.83)
	for x in range(-36,37,8):
		var h = random.randi_range(6,17)
		var z = random.randi_range(30,42)
		_block(x,h*.5,z,7,h,7,"sand" if x%3 else "slate")
		for i in range(2,h,3):
			_block(x,i,z-3.51,5.8,1.51,.06,"bluegrey")
		_draw("ball","leaf",_pose(x,1.04,20,9,2.61,2.4))
		_draw("tube","oak",_pose(x,2.13,21,.34,4.26,.34))
		_draw("ball","sprout",_pose(x,4.55,21,4.71,4.51,4.3))
