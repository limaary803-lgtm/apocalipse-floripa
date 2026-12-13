extends Node3D

var player: CharacterBody3D
var camera: Camera3D
var sun: DirectionalLight3D
var status: Label
var loot: Array[Node3D] = []
var enemies: Array[CharacterBody3D] = []
var food := 0
var health := 100.0
var clock := 0.0
var rescued := false
var mobile_direction := Vector2.ZERO
var motion_clock := 0.0
var survivor: Node3D
var rng := RandomNumberGenerator.new()
var materials := {}

func material(color: Color, kind: String) -> StandardMaterial3D:
	var key := str(color) + kind
	if materials.has(key):
		return materials[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in range(64):
		for x in range(64):
			var noise := rng.randf_range(-0.065, 0.065)
			var edge := 0.0
			if kind == "brick" and (y % 16 == 0 or (x + int(y / 16.0) % 2 * 16) % 32 == 0):
				edge = -0.18
			if kind == "wood" and y % 8 == 0:
				edge = -0.16
			img.set_pixel(x, y, color.lightened(maxf(0, noise + edge)) if noise + edge > 0 else color.darkened(absf(noise + edge)))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.95
	materials[key] = m
	return m

func block(parent: Node3D, pos: Vector3, size: Vector3, color: Color, kind := "plain", solid := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	mesh.material_override = material(color, kind)
	parent.add_child(mesh)
	mesh.position = pos
	if solid:
		var body := StaticBody3D.new()
		mesh.add_child(body)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
	return mesh

func actor(pos: Vector3, shirt: Color, skin: Color) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	add_child(body)
	body.position = pos
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.65
	capsule.radius = 0.30
	collider.shape = capsule
	collider.position.y = 0.83
	body.add_child(collider)
	var visual := Node3D.new()
	body.add_child(visual)
	block(visual, Vector3(0,0.92,0), Vector3(.48,.55,.30), shirt)
	block(visual, Vector3(0,1.48,0), Vector3(.51,.48,.47), skin)
	block(visual, Vector3(0,1.73,0), Vector3(.54,.13,.49), Color("#372d25"))
	var limbs: Array[Node3D] = []
	for side in [-1,1]:
		block(visual, Vector3(side*.12,1.52,.24), Vector3(.065,.07,.025), Color("#292d29"))
		block(visual, Vector3(side*.12,1.61,.24), Vector3(.11,.035,.025), Color("#392b25"))
		var leg := Node3D.new()
		visual.add_child(leg)
		leg.position = Vector3(side*.15,.63,0)
		block(leg, Vector3(0,-.25,0), Vector3(.20,.49,.23), Color("#343b40"), "cloth")
		block(leg, Vector3(0,-.54,.05), Vector3(.22,.16,.33), Color("#282a29"))
		limbs.append(leg)
		var arm := Node3D.new()
		visual.add_child(arm)
		arm.position = Vector3(side*.33,1.15,0)
		block(arm, Vector3(0,-.12,0), Vector3(.17,.28,.19), shirt,"cloth")
		block(arm, Vector3(0,-.35,0), Vector3(.15,.20,.17), skin)
		limbs.append(arm)
	body.set_meta("limbs", limbs)
	block(visual,Vector3(0,1.46,.25),Vector3(.065,.065,.06),skin)
	block(visual,Vector3(0,1.36,.24),Vector3(.12,.025,.025),Color("#634a3b"))
	block(visual, Vector3(0,1.0,-.22), Vector3(.34,.42,.18), Color("#66523d"), "wood")
	body.set_meta("visual",visual)
	return body

func room(center: Vector3, tint: Color):
	block(self,center+Vector3(0,.03,0),Vector3(12,.06,10),Color("#aca28b"),"wood")
	for pair in [[Vector3(0,1.3,-5),Vector3(12,2.6,.3)],[Vector3(-6,1.3,0),Vector3(.3,2.6,10)],[Vector3(6,1.3,0),Vector3(.3,2.6,10)],[Vector3(-4,1.3,5),Vector3(4,2.6,.3)],[Vector3(4,1.3,5),Vector3(4,2.6,.3)]]:
		block(self,center+pair[0],pair[1],tint,"brick",true)
	for i in range(3):
		block(self,center+Vector3(-4+i*4,.55,-3.5),Vector3(2.6,1.1,1.1),Color("#67574a"),"wood",true)
		block(self,center+Vector3(-4+i*4,1.15,-3.5),Vector3(2.7,.1,1.2),Color("#b7a78e"),"wood")
		
func sign_at(pos: Vector3, text: String):
	var label := Label3D.new()
	label.text = text
	label.font_size = 52
	label.pixel_size = .015
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	label.position = pos

func _ready():
	rng.seed = 2026
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#7e8d8c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#a9b4b9")
	e.ambient_light_energy = .65
	env.environment = e
	add_child(env)
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-55,-35,0)
	sun.shadow_enabled = true
	sun.light_energy = 1.15
	block(self,Vector3(0,-.35,0),Vector3(100,.7,100),Color("#68725a"),"grass",true)
	for i in range(-40,41,20):
		block(self,Vector3(i,.01,0),Vector3(7,.02,100),Color("#555957"),"asphalt")
		block(self,Vector3(0,.015,i),Vector3(100,.02,7),Color("#555957"),"asphalt")
		for j in range(-45,46,5):
			block(self,Vector3(i,.035,j),Vector3(.12,.015,2),Color("#b9ad87"))
	room(Vector3(0,0,0),Color("#a6a39b"))
	room(Vector3(-20,0,-20),Color("#c8a173"))
	room(Vector3(20,0,-20),Color("#9aada7"))
	sign_at(Vector3(0,3.2,0),"RODOVIÁRIA RITA MARIA")
	sign_at(Vector3(-20,3.2,-20),"MERCADO PÚBLICO")
	sign_at(Vector3(20,3.2,-20),"POSTO MÉDICO")
	for i in range(8):
		var x := -40.0+i*11
		block(self,Vector3(x,.5,12),Vector3(2.1,.8,4),Color("#777970"),"metal",true)
		block(self,Vector3(x,1.08,11.8),Vector3(1.85,.45,2),Color("#454e50"))
		for a in [-1,1]:
			for b in [-1,1]:
				block(self,Vector3(x+a, .35,12+b*1.3),Vector3(.3,.65,.65),Color("#27292a"))
	for i in range(3):
		var item := block(self,Vector3(-3+i*3,.35,1),Vector3(.65,.65,.65),Color("#d0a54e"),"wood")
		loot.append(item)
	player = actor(Vector3(0,.1,3),Color("#53776c"),Color("#b98c69"))
	sign_at(Vector3(0,0,0),"")
	survivor = actor(Vector3(-20,.1,-18),Color("#bd8150"),Color("#a97555"))
	for i in range(16):
		var angle := i*2.399
		var radius := 13.0+i*1.5
		enemies.append(actor(Vector3(cos(angle)*radius,.1,sin(angle)*radius),Color("#677052"),Color("#9ca98a")))
	camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 17
	camera.current = true
	var ui := CanvasLayer.new()
	add_child(ui)
	status = Label.new()
	ui.add_child(status)
	status.position = Vector2(18,18)
	status.add_theme_font_size_override("font_size",20)
	status.text = "APOCALIPSE FLORIPA 2.0"
	add_mobile_controls(ui)

func add_mobile_controls(ui: CanvasLayer):
	var pad := Control.new()
	ui.add_child(pad)
	pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	pad.position += Vector2(20,-155)
	for entry in [["▲",Vector2(48,0),Vector2(0,-1)],["◀",Vector2(0,48),Vector2(-1,0)],["▼",Vector2(48,48),Vector2(0,1)],["▶",Vector2(96,48),Vector2(1,0)]]:
		var button := Button.new()
		pad.add_child(button)
		button.text = entry[0]
		button.position = entry[1]
		button.size = Vector2(46,46)
		var vector: Vector2 = entry[2]
		button.button_down.connect(func(): mobile_direction = vector)
		button.button_up.connect(func(): mobile_direction = Vector2.ZERO)

func animate_actor(body: CharacterBody3D, moving: bool):
	var limbs: Array = body.get_meta("limbs", [])
	for i in range(limbs.size()):
		var limb := limbs[i] as Node3D
		var sign_value := 1.0 if i == 0 or i == 3 else -1.0
		limb.rotation.x = lerpf(limb.rotation.x, sin(motion_clock)*.55*sign_value if moving else 0.0, .25)

func _physics_process(delta: float):
	if health <= 0:
		return
	motion_clock += delta*10.0
	var input := (Input.get_vector("ui_left","ui_right","ui_up","ui_down")+mobile_direction).limit_length(1.0)
	var direction := Vector3(input.x+input.y,0,input.y-input.x).normalized()
	player.velocity = direction*4.5
	player.velocity.y = -1.0
	player.move_and_slide()
	animate_actor(player,direction.length()>.1)
	if direction.length() > .1:
		player.rotation.y = atan2(direction.x,direction.z)
	for item in loot.duplicate():
		if player.position.distance_to(item.position) < 1.25:
			loot.erase(item)
			item.queue_free()
			food += 1
	var safe := absf(player.position.x)<6 and absf(player.position.z)<5
	for enemy in enemies:
		var diff := player.position-enemy.position
		enemy.velocity = Vector3.ZERO
		if not safe and diff.length()<13 and diff.length()> .8:
			enemy.velocity = Vector3(diff.x,0,diff.z).normalized()*1.65
			enemy.rotation.y = atan2(diff.x,diff.z)
		enemy.velocity.y = -1
		enemy.move_and_slide()
		animate_actor(enemy,Vector2(enemy.velocity.x,enemy.velocity.z).length()>.1)
		if not safe and diff.length()<1.1:
			health -= delta*9
	if food>=3 and player.position.distance_to(survivor.position)<2:
		rescued = true
	if rescued and survivor is CharacterBody3D:
		var ally := survivor as CharacterBody3D
		var diff := player.position-ally.position
		ally.velocity = Vector3(diff.x,0,diff.z).normalized()*3.5 if diff.length()>1.8 else Vector3.ZERO
		ally.velocity.y = -1
		ally.move_and_slide()
	clock += delta*.025
	sun.light_energy = .35 + .8*(sin(clock)+1)/2
	camera.position = player.position+Vector3(14,20,14)
	camera.look_at(player.position+Vector3(0,.5,0))
	var mission := "Recolha 3 caixas na rodoviária"
	if food>=3:
		mission = "Resgate o sobrevivente no Mercado Público"
	if rescued:
		mission = "Volte à rodoviária com o sobrevivente"
	if rescued and safe and survivor.position.distance_to(player.position)<3:
		mission = "Resgate concluído!"
	status.text = "APOCALIPSE FLORIPA 2.0  |  Vida: %d  |  Caixas: %d/3\n%s\nSetas: movimentação" % [maxi(0,int(health)),food,mission]
	if health<=0:
		status.text += "\nVocê não sobreviveu. Reinicie a cena."
