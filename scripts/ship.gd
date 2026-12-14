class_name Ship
extends Node3D
# Raft -> Sloop -> Brigantine -> Galleon. Helm steers (left stick), sail trim (right stick), cannons (trigger at broadside), carries player/dog.
const STAGES := [
	{"name":"Raft","len":4.0,"wid":2.5,"speed":3.5,"cannons":0,"masts":0,"hp":60},
	{"name":"Pirate Sloop","len":9.0,"wid":3.2,"speed":9.0,"cannons":2,"masts":1,"hp":150},
	{"name":"Heavy Brigantine","len":15.0,"wid":4.6,"speed":11.0,"cannons":6,"masts":2,"hp":320},
	{"name":"Legendary War Galleon","len":24.0,"wid":6.5,"speed":14.0,"cannons":10,"masts":3,"hp":700},
]
var stage := 0; var heading := 0.0; var sail := 0.0; var wind_dir := Vector3(1, 0, 0.3).normalized(); var hp := 60.0
var player: VRPlayer; var speed_now := 0.0; var _bob_t := 0.0; var _cannon_cd := 0.0; var helm: Node3D; var crew_ok := false
var wind := 1.0; var _prev_pos := Vector3.ZERO; var kuro_cannons := false

func build(st: int) -> void:
	stage = st; var d: Dictionary = STAGES[st]; hp = d.hp
	for c in get_children(): c.queue_free()
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color(0.35, 0.22, 0.12) if st < 3 else Color(0.2, 0.2, 0.25); wood.roughness = 0.9
	var hull := MeshInstance3D.new(); var hm := BoxMesh.new(); hm.size = Vector3(d.wid, 0.9, d.len); hull.mesh = hm; hull.material_override = wood; hull.position.y = 0.1; add_child(hull)
	var deck := StaticBody3D.new(); var dc := CollisionShape3D.new(); var ds := BoxShape3D.new(); ds.size = Vector3(d.wid, 0.4, d.len); dc.shape = ds; deck.add_child(dc)
	deck.position.y = 0.6; add_child(deck); deck.add_to_group("climbable")
	var sailmat := StandardMaterial3D.new(); sailmat.albedo_color = Color(0.9, 0.85, 0.75); sailmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in d.masts:
		var z: float = (-d.len * 0.25 + i * d.len * 0.3) if d.masts > 1 else 0.0
		var mast := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.1; cm.bottom_radius = 0.15; cm.height = 7.0 + d.len * 0.25; mast.mesh = cm
		mast.material_override = wood; mast.position = Vector3(0, cm.height * 0.5 + 0.6, z); add_child(mast)
		var sl := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(d.wid * 1.4, cm.height * 0.6); sl.mesh = qm; sl.material_override = sailmat
		sl.position = Vector3(0, cm.height * 0.6 + 0.6, z); add_child(sl); mast.add_to_group("climbable")
	helm = Node3D.new(); helm.position = Vector3(0, 1.0, d.len * 0.4); add_child(helm)
	var wheel := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.25; tm.outer_radius = 0.4; wheel.mesh = tm; wheel.rotation_degrees.x = 90; wheel.material_override = wood; helm.add_child(wheel)
	for i in d.cannons:                                         # broadside cannons
		var side := 1.0 if i % 2 == 0 else -1.0; var c := MeshInstance3D.new(); var cc := CylinderMesh.new(); cc.top_radius = 0.1; cc.bottom_radius = 0.16; cc.height = 1.1; c.mesh = cc
		var cm2 := StandardMaterial3D.new(); cm2.albedo_color = Color(0.1, 0.1, 0.12) if not kuro_cannons else Color(0.3, 0.05, 0.5); c.material_override = cm2
		c.rotation_degrees.z = 90.0; c.position = Vector3(side * d.wid * 0.55, 0.9, -d.len * 0.35 + (i / 2) * d.len * 0.2); c.set_meta("side", side); c.add_to_group("cannon"); add_child(c)
	if st >= 2:
		var stage_p := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(d.wid * 0.7, 0.3, 2.5); stage_p.mesh = bx; stage_p.position = Vector3(0, 0.95, -d.len * 0.15); stage_p.material_override = wood; add_child(stage_p)

func _ready() -> void:
	add_to_group("ship")

func at_helm() -> bool: return player != null and helm != null and player.global_position.distance_to(helm.global_position) < 2.0
func on_deck() -> bool:
	if player == null: return false
	var d: Dictionary = STAGES[stage]; var l := to_local(player.global_position)
	return absf(l.x) < d.wid * 0.5 and absf(l.z) < d.len * 0.5 and l.y > -0.5 and l.y < 3.0

func fire_cannons(side: float) -> void:
	if _cannon_cd > 0.0 or stage == 0: return
	_cannon_cd = 2.0
	for c in get_tree().get_nodes_in_group("cannon"):
		if c.get_parent() != self or float(c.get_meta("side")) != side: continue
		var dir: Vector3 = global_basis.x * side
		var col := Color(0.4, 0.1, 0.8) if kuro_cannons else Color(0.15, 0.15, 0.15)
		Projectile.spawn(get_parent(), (c as Node3D).global_position + dir * 1.0, dir * 55.0 + Vector3.UP * 4.0, 60.0, "kuro" if kuro_cannons else "cannon", col, 0.2, 9.8, 4.0)
	Synth.play(self, Synth.noise_burst(0.5, 6.0, true), global_position, 6.0)

func _physics_process(dt: float) -> void:
	if player == null: return
	_cannon_cd -= dt; _bob_t += dt
	var d: Dictionary = STAGES[stage]
	if at_helm():
		player.walk_speed = 0.0
		heading -= player._stick.x * dt * 0.6 * Game.bonus("survivalist", "Sailing speed", 0.05)
		sail = clampf(sail + player._turn * dt * 0.7, 0.0, 1.0)
	elif player.walk_speed == 0.0 and player.morph == "": player.walk_speed = player._base_speed
	rotation.y = heading
	var fwd := -global_basis.z; var windfac: float = clampf(0.4 + 0.6 * maxf(0.0, fwd.dot(wind_dir) * 0.5 + 0.5), 0.2, 1.0)
	var target_speed: float = d.speed * sail * windfac * wind * Game.bonus("survivalist", "Sailing speed", 0.05)
	speed_now = lerpf(speed_now, target_speed, dt * 0.6)
	var before := global_position
	global_position += fwd * speed_now * dt
	global_position.y = sin(_bob_t * 1.1) * 0.25 + sin(_bob_t * 0.7) * 0.15              # wave buoyancy
	rotation.z = sin(_bob_t * 0.9) * 0.04; rotation.x = sin(_bob_t * 0.7) * 0.03
	var delta := global_position - before
	if on_deck():                                                                      # carry crew & dogs
		player.global_position += Vector3(delta.x, 0, delta.z)
		for dog in get_tree().get_nodes_in_group("dog"): (dog as Node3D).global_position += Vector3(delta.x, 0, delta.z)
	# cannons: hold trigger at broadside
	if player.right_item and at_helm():
		if player.right_item._trig: fire_cannons(1.0)          # right trigger = starboard
		elif player.right_item._grip: fire_cannons(-1.0)       # right grip = port
	_prev_pos = global_position

func take_damage(a: float, _k := "") -> void:
	hp -= a
	if hp <= 0.0:
		hp = 0.0
		Game.message.emit("Your ship is sinking! Swim to shore.")
		queue_free()
