class_name MagicHand
extends Node3D
# Left-hand magic: hand-gesture spells + KURO MAGIC (needs unlocked scrolls). Y cycles spell, trigger casts.
const SPELLS := ["fireball","lightning","stone_barrier","genjutsu_confuse","genjutsu_decoys","genjutsu_terror","genjutsu_cloak","abyssal_flame","void_rift","blade_infusion","beast_domination"]
const KURO := ["abyssal_flame","void_rift","blade_infusion","beast_domination"]
var idx := 0; var hand: XRController3D; var player: VRPlayer; var _label: Label3D
var _prev := Vector3.ZERO; var vel := Vector3.ZERO; var _grip := false; var _cd := 0.0; var _kuro_night_casts := 0.0

func setup(h: XRController3D, p: VRPlayer) -> void:
	hand = h; player = p; h.add_child(self)
	_label = Label3D.new(); _label.position = Vector3(0, 0.12, 0); _label.font_size = 36; _label.pixel_size = 0.002; _label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.modulate = Color(0.7, 0.4, 1.0); add_child(_label)
	h.button_pressed.connect(func(n: String):
		if n == "by_button": idx = (idx + 1) % SPELLS.size()
		elif n == "trigger_click": cast()
		elif n == "grip_click": _grip = true)
	h.button_released.connect(func(n: String):
		if n == "grip_click": _grip = false)

func available(s: String) -> bool: return not (s in KURO) or (Game.kuro_unlocked and (Game.scrolls.has(s) or s == "abyssal_flame"))

func _physics_process(dt: float) -> void:
	vel = (hand.global_position - _prev) / maxf(dt, 0.001); _prev = hand.global_position; _cd -= dt
	_kuro_night_casts = maxf(0.0, _kuro_night_casts - dt * 0.15)
	player.kuro_mana = minf(player.max_kuro, player.kuro_mana + 1.5 * dt * Game.bonus("kuro", "Kuro mana pool", 0.05))
	var s: String = SPELLS[idx]
	_label.text = s.capitalize().replace("_", " ") + ("" if available(s) else " (locked)")
	if _grip and vel.y < -3.0 and _cd <= 0.0: _stone_barrier()     # clench fist and slam the ground

func _forward() -> Vector3: return -hand.global_basis.z
func _world() -> Node: return player.get_parent()

func cast() -> void:
	var s: String = SPELLS[idx]
	if _cd > 0.0 or not available(s): return
	var potency: float = Game.bonus("kuro", "Spell potency", 0.1)
	match s:
		"fireball":
			if player.stamina < 8.0: return
			player.stamina -= 8.0; _cd = 0.5
			Projectile.spawn(_world(), hand.global_position + _forward() * 0.3, _forward() * 28.0, 25.0 * potency, "fire", Color(1, 0.45, 0.1), 0.18, 0.0, 3.0)
			Synth.play(player, Synth.whoosh(), hand.global_position)
		"lightning":
			if player.stamina < 12.0: return
			player.stamina -= 12.0; _cd = 0.8
			var target := _ray_enemy(40.0)
			if target:
				target.take_damage(35.0 * potency, "lightning")
				for e in get_tree().get_nodes_in_group("enemy"):                  # chain
					if e != target and (e as Node3D).global_position.distance_to(target.global_position) < 6.0: e.take_damage(15.0 * potency, "lightning")
			Synth.play(player, Synth.noise_burst(0.2, 18.0), hand.global_position)
		"stone_barrier": _stone_barrier()
		"genjutsu_confuse":
			if _mana(15.0): _genjutsu_confuse()
		"genjutsu_decoys":
			if _mana(20.0): _genjutsu_decoys()
		"genjutsu_terror":
			if _mana(25.0): _genjutsu_terror()
		"genjutsu_cloak":
			if _mana(18.0):
				player.cloak = 10.0 * Game.bonus("genjutsu", "Illusion duration", 0.15)
				Game.message.emit("Genjutsu: Veil of Shadows - monsters lose track of you")
		"abyssal_flame":
			if _kuro(20.0): _abyssal_flame()
		"void_rift":
			if _kuro(35.0): _void_rift()
		"blade_infusion":
			if _kuro(25.0):
				player.blade_infused = 20.0 * Game.bonus("kuro", "Shapeshift duration", 0.1)
		"beast_domination":
			if _kuro(40.0):
				var t := _ray_enemy(40.0)
				if t:
					t.dominated = 15.0
					Game.message.emit("Beast dominated: " + t.enemy_name)

func _kuro(cost: float) -> bool:
	if player.kuro_mana < cost: return false
	player.kuro_mana -= cost; _cd = 1.0
	if get_tree().root.get_node("Main").is_night():                          # dark beacon attracts elites if reckless
		_kuro_night_casts += 1.0
		if _kuro_night_casts > 3.0: get_tree().root.get_node("Main").spawn_elite_near(player.global_position)
	return true

func _ray_enemy(rng: float) -> Enemy:
	var best: Enemy = null; var bd := 0.9
	for e in get_tree().get_nodes_in_group("enemy"):
		var to: Vector3 = (e as Node3D).global_position + Vector3.UP - hand.global_position
		if to.length() > rng: continue
		var a: float = to.normalized().dot(_forward())
		if a > 0.96 and (1.0 - a) < bd: bd = 1.0 - a; best = e
	return best

func _stone_barrier() -> void:
	_cd = 1.5; var wall := StaticBody3D.new(); var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(4, 2.5, 0.6); m.mesh = bm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.4, 0.38, 0.35); m.material_override = mat; wall.add_child(m)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = bm.size; cs.shape = sh; wall.add_child(cs); wall.add_to_group("climbable")
	_world().add_child(wall); var f := -player.cam.global_basis.z; f.y = 0.0
	wall.global_position = player.global_position + f.normalized() * 3.0 + Vector3(0, 1.2, 0); wall.look_at(player.global_position + Vector3(0, 1.2, 0))
	get_tree().create_timer(15.0).timeout.connect(wall.queue_free)

func _abyssal_flame() -> void:
	var a := Area3D.new(); var cs := CollisionShape3D.new(); var sh := SphereShape3D.new(); sh.radius = 3.0; cs.shape = sh; a.add_child(cs)
	var m := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 3.0; sm.height = 6.0; m.mesh = sm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.05, 0, 0.1, 0.6); mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true; mat.emission = Color(0.3, 0, 0.6); m.material_override = mat; a.add_child(m)
	_world().add_child(a); a.global_position = hand.global_position + _forward() * 8.0
	var t := Timer.new(); t.wait_time = 0.3; t.autostart = true; a.add_child(t)
	t.timeout.connect(func():
		for b in a.get_overlapping_bodies():
			if b.is_in_group("enemy"): b.take_damage(10.0, "kuro"))            # unextinguishable - ignores water
	get_tree().create_timer(6.0).timeout.connect(a.queue_free)

func _void_rift() -> void:
	var node := Node3D.new(); _world().add_child(node); node.global_position = hand.global_position + _forward() * 10.0
	var m := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.6; sm.height = 1.2; m.mesh = sm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color.BLACK; mat.emission_enabled = true; mat.emission = Color(0.5, 0.1, 1.0); m.material_override = mat; node.add_child(m)
	var t := Timer.new(); t.wait_time = 0.1; t.autostart = true; node.add_child(t)
	t.timeout.connect(func():
		for e in get_tree().get_nodes_in_group("enemy"):
			var d: Vector3 = node.global_position - (e as Node3D).global_position
			if d.length() < 12.0:
				(e as Node3D).global_position += d.normalized() * 0.6
				if d.length() < 1.5: e.take_damage(12.0, "kuro"))
	get_tree().create_timer(4.0).timeout.connect(node.queue_free)

func _mana(cost: float) -> bool:                       # genjutsu costs mana but does not light the dark beacon
	if player.kuro_mana < cost: return false
	player.kuro_mana -= cost; _cd = 1.0
	return true

func _genjutsu_confuse() -> void:                       # cone of enemies turn on each other
	var dur: float = 8.0 * Game.bonus("genjutsu", "Illusion duration", 0.15)
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		var d: Vector3 = (e as Node3D).global_position - player.cam.global_position
		if d.length() < 22.0 and d.normalized().dot(-player.cam.global_basis.z) > 0.5:
			e.confused = dur; n += 1
	_ring(Color(0.8, 0.2, 0.9))
	Game.message.emit("Genjutsu: Mind Maze - %d enemies confused" % n)

func _genjutsu_decoys() -> void:                        # shadow clones that draw monsters' attention
	var count: int = 2 + int(Game.rank("genjutsu", "Clone count"))
	var dur: float = 10.0 * Game.bonus("genjutsu", "Illusion duration", 0.15)
	for i in count:
		var c := Node3D.new(); c.add_to_group("decoy"); _world().add_child(c)
		var m := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = 0.3; cm.height = 1.75; m.mesh = cm; m.position.y = 0.9
		var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.4, 0.2, 0.8, 0.45); mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true; mat.emission = Color(0.5, 0.2, 1.0); m.material_override = mat; c.add_child(m)
		var ang := TAU * i / count; c.global_position = player.global_position + Vector3(cos(ang), 0, sin(ang)) * 5.0
		get_tree().create_timer(dur).timeout.connect(c.queue_free)
	Game.message.emit("Genjutsu: Shadow Clones x%d" % count)

func _genjutsu_terror() -> void:                        # nightmare: everyone nearby flees and takes mind damage
	var dur: float = 6.0 * Game.bonus("genjutsu", "Fear potency", 0.15)
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Node3D).global_position.distance_to(player.global_position) < 16.0: e.feared = dur
	_ring(Color(0.9, 0.1, 0.2))
	Game.message.emit("Genjutsu: Nightmare Gaze")

func _ring(col: Color) -> void:
	var m := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.9; tm.outer_radius = 1.0; m.mesh = tm
	var mat := StandardMaterial3D.new(); mat.albedo_color = col; mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 3.0; m.material_override = mat
	_world().add_child(m); m.global_position = player.global_position + Vector3(0, 1.0, 0)
	var tw := m.create_tween(); tw.tween_property(m, "scale", Vector3(14, 14, 14), 0.8); tw.tween_callback(m.queue_free)
