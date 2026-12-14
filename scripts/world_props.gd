class_name WorldProps
extends RefCounted
# Builds each island's unique landmarks, village, resources, treasure and monsters (all procedural).

static func _mat(c: Color, em := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.85
	if em > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = em
	return m

static func box(parent: Node3D, pos: Vector3, size: Vector3, col: Color, em := 0.0, solid := true, rot := 0.0) -> Node3D:
	var b: Node3D = StaticBody3D.new() if solid else Node3D.new()
	parent.add_child(b); b.position = pos; b.rotation.y = rot
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; m.mesh = bm; m.material_override = _mat(col, em); b.add_child(m)
	if solid:
		var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = size; cs.shape = sh; b.add_child(cs); b.add_to_group("climbable")
	return b

static func cyl(parent: Node3D, pos: Vector3, r: float, h: float, col: Color, em := 0.0, top_r := -1.0) -> Node3D:
	var b := StaticBody3D.new(); parent.add_child(b); b.position = pos
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.bottom_radius = r; cm.top_radius = r if top_r < 0.0 else top_r; cm.height = h; m.mesh = cm
	m.material_override = _mat(col, em); b.add_child(m)
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = r; sh.height = h; cs.shape = sh; b.add_child(cs); b.add_to_group("climbable"); return b

static func ground(t: IslandTerrain, x: float, z: float) -> Vector3: return Vector3(x, t.height_at(x, z), z)

static func village_center(t: IslandTerrain) -> Vector3:
	if not t.has_meta("village"): t.set_meta("village", t.find_land(Vector2.ZERO if t.def.id == "havens_edge" else Vector2(120, -140), 3.0))
	return t.get_meta("village")

static func build_landmarks(t: IslandTerrain) -> void:
	var d := t.def; var rng := RandomNumberGenerator.new(); rng.seed = d.seed
	var root := Node3D.new(); root.name = "Landmarks"; t.add_child(root)
	match d.id:
		"havens_edge":
			_village(t, root, rng, true)
		"kurogane":
			for i in 5:                                                       # torii gate stairway
				var p := ground(t, 60 + i * 40, -20 + i * 5); var red := Color(0.75, 0.1, 0.08)
				cyl(root, p + Vector3(-3, 3, 0), 0.4, 6, red); cyl(root, p + Vector3(3, 3, 0), 0.4, 6, red); box(root, p + Vector3(0, 6.3, 0), Vector3(9, 0.6, 0.8), red)
			var pag := ground(t, 260, 40)
			for lvl in 5:
				box(root, pag + Vector3(0, 3 + lvl * 4.0, 0), Vector3(16 - lvl * 2.5, 3, 16 - lvl * 2.5), Color(0.3, 0.2, 0.15))
				box(root, pag + Vector3(0, 4.8 + lvl * 4.0, 0), Vector3(19 - lvl * 2.5, 0.5, 19 - lvl * 2.5), Color(0.15, 0.15, 0.2))
			for i in 30:
				var p := ground(t, rng.randf_range(-300, 300), rng.randf_range(-300, 300))
				cyl(root, p + Vector3(0, 6, 0), 0.25, 12, Color(0.4, 0.55, 0.25))
		"mirewood":
			for i in 25:
				var p := ground(t, rng.randf_range(-350, 350), rng.randf_range(-350, 350))
				cyl(root, p + Vector3(0, 8, 0), 1.2, 16, Color(0.2, 0.18, 0.1), 0.0, 0.5)
		"saltbone":
			for i in 20:
				var p := ground(t, cos(i * 0.314) * 500, sin(i * 0.314) * 500)
				cyl(root, p + Vector3(0, 4, 0), 3, 10, Color(0.95, 0.92, 0.85), 0.0, 1.0)
		"emberfall":
			for i in 10:
				var p := ground(t, rng.randf_range(-300, 300), rng.randf_range(-300, 300))
				box(root, p + Vector3(0, 1, 0), Vector3(14, 1, 14), Color(1, 0.3, 0.05), 3.0, false)
		"frostveil", "tidebreak":
			for i in 4:
				var p := ground(t, rng.randf_range(-250, 250), rng.randf_range(-250, 250))
				box(root, p + Vector3(0, 6, 0), Vector3(6, 12, 22), Color(0.3, 0.25, 0.2), 0.0, true, rng.randf() * 3.0)
		"sandglass", "glasswake":
			for i in 6:
				var p := ground(t, rng.randf_range(-300, 300), rng.randf_range(-300, 300))
				cyl(root, p + Vector3(0, 7, 0), 2.5, 14, Color(0.85, 0.75, 0.5), 0.0, 1.8)
		"whisperjade", "skyspire", "worldsend":
			for i in 14:
				var p := ground(t, rng.randf_range(-350, 350), rng.randf_range(-350, 350))
				cyl(root, p + Vector3(0, 20, 0), 5, 40, d.hi, 0.0, 3.0)
		"ravencrag": 
			var c := ground(t, 0, 0)
			for i in 8: box(root, c + Vector3(-20 + i * 6, 10, 0), Vector3(5, 20, 5), Color(0.25, 0.25, 0.3))
			box(root, c + Vector3(0, 24, 0), Vector3(50, 4, 14), Color(0.2, 0.2, 0.25))
		"gloamroot":
			for i in 6:
				var p := ground(t, rng.randf_range(-300, 300), rng.randf_range(-300, 300))
				cyl(root, p + Vector3(0, 30, 0), 4, 60, Color(0.25, 0.15, 0.1), 0.0, 2.5); box(root, p + Vector3(0, 62, 0), Vector3(40, 3, 40), Color(0.1, 0.6, 0.25), 1.0, true)
		"hollowthrone", "voidmarrow":
			var c := ground(t, 0, 0); box(root, c + Vector3(0, 12, 0), Vector3(40, 24, 40), Color(0.1, 0.05, 0.15), 0.4); cyl(root, c + Vector3(0, 40, 0), 3, 30, Color(0.4, 0.1, 0.6), 3.0, 0.1)
		_:
			for i in 12:
				var p := ground(t, rng.randf_range(-300, 300), rng.randf_range(-300, 300))
				cyl(root, p + Vector3(0, 8, 0), 1.5, 16, d.mid, 0.0, 0.6)
	if d.id != "havens_edge": _village(t, root, rng, false)
	_resources(t, root, rng)

static func _village(t: IslandTerrain, root: Node3D, rng: RandomNumberGenerator, starter: bool) -> void:
	var c := village_center(t)
	for i in 8:                                                                  # palisade ring + huts
		var a := i / 8.0 * TAU; box(root, c + Vector3(cos(a) * 28, 2.5, sin(a) * 28), Vector3(14, 5, 1), Color(0.4, 0.28, 0.15), 0.0, true, -a + PI * 0.5)
	for i in 5:
		var a := i / 5.0 * TAU + 0.3; var p := c + Vector3(cos(a) * 14, 0, sin(a) * 14)
		box(root, p + Vector3(0, 1.8, 0), Vector3(6, 3.6, 6), Color(0.5, 0.35, 0.2)); box(root, p + Vector3(0, 4.2, 0), Vector3(7.5, 1.2, 7.5), Color(0.3, 0.15, 0.1))
	box(root, c + Vector3(0, 6, 22), Vector3(4, 12, 4), Color(0.35, 0.25, 0.15))                 # watchtower
	var vil := Node3D.new(); vil.name = "Village"; vil.position = c; root.add_child(vil)
	for i in 4: _lamp_post(vil, Vector3(cos(i * 1.57 + 0.4) * 10, 0, sin(i * 1.57 + 0.4) * 10))
	if starter:
		var defs := [["Brannoch","Blacksmith",Color(.4,.2,.1),["Take this rusted sword and flintlock. Swing hard, aim your edge.","Come back with gold and I'll sharpen your blade."]],
			["Lira","Bard",Color(.2,.4,.6),["Play before sundown - the lute, drum, flute or conch builds a Sonic Sanctuary.","Two of you playing in rhythm makes the dome grow."]],
			["Odo","Shipwright",Color(.5,.4,.2),["Gather 3 driftwood, 3 timber and 3 vines off the beach. I'll lash your raft.","A raft will carry you to the next isle."]],
			["Maru","Kennel Master",Color(.3,.5,.3),["Meet your first pup! Pet them with both hands, feed them meat, throw sticks.","Whistle for treasure-sniffing."]]]
		for i in defs.size():
			var n := NPC.new(); root.add_child(n); n.setup(defs[i][0], defs[i][1], defs[i][2], defs[i][3])
			n.global_position = c + Vector3(cos(i * 1.2) * 6, 0, sin(i * 1.2) * 6)
	else:
		var n := NPC.new(); root.add_child(n); n.setup("Wanderer", "Merchant", Color(.6,.5,.2), ["Totems and scrolls for gold! Or loot.", "Beware the night, outlander."]); n.global_position = c + Vector3(3, 0, 3)

static func _lamp_post(parent: Node3D, pos: Vector3) -> void:                   # real lamp model (CC BY 4.0, RitiWox - see assets/credits), lights up at night
	var scene: PackedScene = load("res://assets/models/lamp/scene.gltf")
	var inst := scene.instantiate(); inst.position = pos; parent.add_child(inst)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.85, 0.55); l.omni_range = 9.0; l.light_energy = 0.0; l.position.y = 2.6
	l.add_to_group("village_lamp"); inst.add_child(l)

static func _resources(t: IslandTerrain, root: Node3D, rng: RandomNumberGenerator) -> void:
	for kind in ["driftwood", "timber", "vine"]:
		for i in 4:
			var p := ground(t, rng.randf_range(-250, 250), rng.randf_range(-250, 250)); var n := box(root, p + Vector3(0, 0.3, 0), Vector3(0.9, 0.3, 0.3), Color(0.5, 0.35, 0.2) if kind != "vine" else Color(0.2, 0.6, 0.2), 0.3, false)
			n.add_to_group("resource"); n.set_meta("kind", kind)
	for i in 6:                                                                  # buried treasure
		var p := ground(t, rng.randf_range(-300, 300), rng.randf_range(-300, 300)); var c := box(root, p + Vector3(0, 0.3, 0), Vector3(0.6, 0.4, 0.4), Color(1, 0.8, 0.2), 1.0, false)
		c.add_to_group("treasure")

static func spawn_enemies(t: IslandTerrain, parent: Node3D, count := 24) -> void:
	var d := t.def; var rng := RandomNumberGenerator.new(); rng.seed = d.seed + 5
	var names := ["Cursed Crab", "Imp-hound", "Bog Crawler", "Cursed Islander"]
	var kinds := ["mob", "mob", "mob", "humanoid"]                              # crab/hound/crawler use the creature mesh, islander the humanoid mesh
	var mechanical: bool = d.id in ["ironmaw", "ashen", "voidmarrow"]            # constructs/automatons get the robot mesh instead
	var vc := village_center(t); count = mini(count, Quality.enemy_count)
	for i in count:
		var p := ground(t, rng.randf_range(-380, 380), rng.randf_range(-380, 380))
		if p.y < 0.5 or Vector2(p.x - vc.x, p.z - vc.z).length() < 70.0: continue          # village is a safe zone
		var k: String = "robot" if (mechanical and i % 3 == 0) else kinds[i % 4]
		var e := Enemy.new(); parent.add_child(e); e.setup(names[i % 4], 25.0 + d.index * 12.0, 3.0 + d.index * 0.2, 6.0 + d.index * 2.0, Color(0.3, 0.1, 0.15).lerp(d.hi, 0.2), 1.0, 15 + d.index * 5, false, "", false, k)
		e.global_position = p + Vector3(0, 1, 0)
	var haunted: bool = d.id in ["mirewood", "lanternmoor", "hollowthrone", "voidmarrow", "whisperjade", "worldsend", "thornheart"]
	var ghosts := (3 if Quality.is_quest else 5) + (4 if haunted else 0)
	for i in ghosts:
		var gp := ground(t, rng.randf_range(-350, 350), rng.randf_range(-350, 350))
		if gp.y < 0.5 or Vector2(gp.x - vc.x, gp.z - vc.z).length() < 70.0: continue
		var g := Enemy.new(); parent.add_child(g); g.setup("Restless Spirit", 40.0 + d.index * 10.0, 2.5, 8.0 + d.index, Color(0.6, 0.8, 1.0), 1.0, 40 + d.index * 6, false, "", true)
		g.global_position = gp + Vector3(0, 1.5, 0)
	var boss := Enemy.new(); parent.add_child(boss)
	boss.setup(d.boss, 400.0 + d.index * 160.0, 3.5, 25.0 + d.index * 5.0, d.mid.darkened(0.3), 3.0, 400, true, d.id, false, "robot" if mechanical else "humanoid")
	boss.nocturnal = false; var bp := t.find_land(Vector2(150, 150), 3.0); boss.global_position = bp + Vector3(0, 2, 0)
