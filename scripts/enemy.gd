class_name Enemy
extends CharacterBody3D
# Cursed monsters: humanoid with real hurtboxes (head x2.5), apex bosses, and GHOSTS (float through walls, only magic hurts).
# Hunts at night, repelled by Sonic Sanctuary, affected by genjutsu (confuse / fear / lure).
const L_WORLD := 1; const L_ENEMY := 2; const L_HURT := 4

var hp := 30.0; var max_hp := 30.0; var speed := 3.0; var dmg := 8.0; var xp_value := 20
var is_boss := false; var boss_id := ""; var enemy_name := "Imp-hound"
var nocturnal := true; var dominated := 0.0; var burn := 0.0; var stagger := 0.0
var confused := 0.0; var feared := 0.0; var ghost := false; var scl := 1.0
var player: Node3D; var _cool := 0.0; var _label: Label3D; var _mats: Array[StandardMaterial3D] = []; var _wander := Vector3.ZERO; var _wail_cd := 0.0
var _dead := false
var visual_kind := "capsule"       # capsule | humanoid | mob | robot

const MODEL_PATHS := {"humanoid": "res://assets/models/mannequiny.glb", "mob": "res://assets/models/mob.glb", "robot": "res://assets/models/robot_enemy.glb"}
const MODEL_FIT := {"humanoid": [1.0, 0.0], "mob": [1.1, 0.3], "robot": [1.3, 0.0]}   # [extra scale, y offset] - eyeballed, retune in-editor if a mesh floats/sinks

func setup(nm: String, health: float, spd: float, damage: float, col: Color, s: float, xp: int, boss := false, bid := "", is_ghost := false, kind := "capsule") -> Enemy:
	enemy_name = nm; hp = health; max_hp = health; speed = spd; dmg = damage; xp_value = xp; is_boss = boss; boss_id = bid; ghost = is_ghost; scl = s; visual_kind = kind
	add_to_group("enemy")
	collision_layer = L_ENEMY; collision_mask = 0 if ghost else L_WORLD
	if not ghost and MODEL_PATHS.has(visual_kind): _build_model_visual(col)
	else: _build_body(col)
	var cs := CollisionShape3D.new(); var sh := CapsuleShape3D.new(); sh.radius = 0.35 * scl; sh.height = 1.7 * scl; cs.shape = sh; cs.position.y = 0.85 * scl; add_child(cs)
	_label = Label3D.new(); _label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _label.position.y = 2.3 * scl; _label.font_size = 48; _label.pixel_size = 0.004; add_child(_label); _update_label()
	return self

func _part(nm: String, shape: Shape3D, mesh: Mesh, pos: Vector3, mult: float, col: Color, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.position = pos * scl; mi.rotation_degrees = rot
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 0.8
	if ghost:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.7, 0.9, 1.0, 0.4); m.emission_enabled = true; m.emission = Color(0.4, 0.7, 1.0); m.emission_energy_multiplier = 1.5
	else:
		m.emission_enabled = true; m.emission = col * 0.15
	mi.material_override = m; _mats.append(m); mi.scale = Vector3.ONE * scl; add_child(mi)
	var hb := Hurtbox.new(); hb.enemy = self; hb.mult = mult; hb.part = nm; hb.collision_layer = L_HURT; hb.collision_mask = 0; hb.monitoring = false; hb.monitorable = true
	var cs := CollisionShape3D.new(); cs.shape = shape; hb.add_child(cs); hb.position = pos * scl; hb.rotation_degrees = rot; hb.scale = Vector3.ONE * scl; add_child(hb)

func _build_model_visual(col: Color) -> void:
	var scene: PackedScene = load(MODEL_PATHS[visual_kind])
	var inst := scene.instantiate()
	var fit: Array = MODEL_FIT[visual_kind]
	inst.scale = Vector3.ONE * scl * fit[0]; inst.position.y = fit[1] * scl
	add_child(inst)
	for anim in inst.find_children("*", "AnimationPlayer"):
		if (anim as AnimationPlayer).has_animation("walk"): (anim as AnimationPlayer).play("walk")
		elif (anim as AnimationPlayer).get_animation_list().size() > 0: (anim as AnimationPlayer).play((anim as AnimationPlayer).get_animation_list()[0])
	for sd in [-1, 1]:                                                      # glowing cursed eyes on top of the real mesh too
		var e := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.035 * scl; sm.height = 0.07 * scl; e.mesh = sm
		var em := StandardMaterial3D.new(); em.albedo_color = Color.RED; em.emission_enabled = true; em.emission = Color.RED; em.emission_energy_multiplier = 4.0
		e.material_override = em; e.position = Vector3(sd * 0.07, 1.75, -0.14) * scl; add_child(e)
	_add_hurtboxes_only()

func _add_hurtboxes_only() -> void:                                        # invisible hit regions matching roughly where the real mesh's body parts are
	var cap := func(r: float, h: float) -> Shape3D: var s := CapsuleShape3D.new(); s.radius = r; s.height = h; return s
	var sph := func(r: float) -> Shape3D: var s := SphereShape3D.new(); s.radius = r * 1.1; return s
	_hurtbox_only("torso", cap.call(0.26, 0.75), Vector3(0, 1.15, 0), 1.0)
	_hurtbox_only("head", sph.call(0.17), Vector3(0, 1.72, 0), 2.5)
	_hurtbox_only("arm", cap.call(0.08, 0.6), Vector3(-0.38, 1.15, 0), 0.6)
	_hurtbox_only("arm", cap.call(0.08, 0.6), Vector3(0.38, 1.15, 0), 0.6)
	_hurtbox_only("leg", cap.call(0.11, 0.8), Vector3(-0.14, 0.4, 0), 0.7)
	_hurtbox_only("leg", cap.call(0.11, 0.8), Vector3(0.14, 0.4, 0), 0.7)

func _hurtbox_only(nm: String, shape: Shape3D, pos: Vector3, mult: float) -> void:
	var hb := Hurtbox.new(); hb.enemy = self; hb.mult = mult; hb.part = nm; hb.collision_layer = L_HURT; hb.collision_mask = 0; hb.monitoring = false; hb.monitorable = true
	var cs := CollisionShape3D.new(); cs.shape = shape; hb.add_child(cs); hb.position = pos * scl; hb.scale = Vector3.ONE * scl; add_child(hb)

func _build_body(col: Color) -> void:
	var cap := func(r: float, h: float) -> Array:
		var c := CapsuleMesh.new(); c.radius = r; c.height = h; var s := CapsuleShape3D.new(); s.radius = r; s.height = h; return [c, s]
	var sph := func(r: float) -> Array:
		var c := SphereMesh.new(); c.radius = r; c.height = r * 2.0; var s := SphereShape3D.new(); s.radius = r * 1.1; return [c, s]
	var t: Array = cap.call(0.26, 0.75); _part("torso", t[1], t[0], Vector3(0, 1.15, 0), 1.0, col)
	var h: Array = sph.call(0.17); _part("head", h[1], h[0], Vector3(0, 1.72, 0), 2.5, col.lightened(0.15))
	if not ghost:
		var a: Array = cap.call(0.08, 0.6); _part("arm", a[1], a[0], Vector3(-0.38, 1.15, 0), 0.6, col); _part("arm", a[1], a[0], Vector3(0.38, 1.15, 0), 0.6, col)
		var l: Array = cap.call(0.11, 0.8); _part("leg", l[1], l[0], Vector3(-0.14, 0.4, 0), 0.7, col.darkened(0.2)); _part("leg", l[1], l[0], Vector3(0.14, 0.4, 0), 0.7, col.darkened(0.2))
	else:
		var tail: Array = cap.call(0.18, 0.9); _part("torso", tail[1], tail[0], Vector3(0, 0.55, 0), 0.8, col)       # wispy lower body
	for sd in [-1, 1]:                                                      # glowing eyes
		var e := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.035 * scl; sm.height = 0.07 * scl; e.mesh = sm
		var em := StandardMaterial3D.new(); em.albedo_color = Color.RED if not ghost else Color(0.6, 1, 1); em.emission_enabled = true; em.emission = em.albedo_color; em.emission_energy_multiplier = 4.0
		e.material_override = em; e.position = Vector3(sd * 0.07, 1.75, -0.14) * scl; add_child(e)

func _update_label() -> void:
	if _label: _label.text = "%s%s  %d/%d" % [enemy_name, " (spirit)" if ghost else "", int(hp), int(max_hp)]

func take_damage(amount: float, kind := "blade", part := "torso") -> void:
	if _dead: return
	if ghost:                                                       # spirits: steel barely harms them
		match kind:
			"blade", "bullet", "cannon": amount *= 0.15
			"sonic": amount *= 2.0
	if part == "head" and randf() < 0.15: Game.message.emit("HEADSHOT!")
	hp -= amount
	if kind == "sonic" or amount > 25.0: stagger = 0.4
	if kind == "fire" or kind == "kuro": burn = 3.0
	_update_label()
	if hp <= 0.0: die()

func die() -> void:
	if _dead: return
	_dead = true
	Game.add_xp(xp_value * (2 if ghost else 1))
	if is_boss: Game.defeat_boss(boss_id)
	else: Game.gold += randi_range(2, 12)
	remove_from_group("enemy")
	var tw := create_tween(); tw.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.5); tw.tween_callback(queue_free)
	set_physics_process(false)

func _in_sanctuary() -> Node3D:
	for s in get_tree().get_nodes_in_group("sanctuary"):
		if (s as Node3D).global_position.distance_to(global_position) < s.radius: return s
	return null

func _best_target() -> Node3D:                                       # genjutsu decoys draw aggro
	var best: Node3D = player; var bd := 1.0e9
	for d in get_tree().get_nodes_in_group("decoy"):
		var dist := (d as Node3D).global_position.distance_to(global_position)
		if dist < 30.0 and dist < bd: bd = dist; best = d
	return best

func _physics_process(dt: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player")
	if player == null: return
	_cool -= dt; _wail_cd -= dt
	var main := get_tree().root.get_node_or_null("Main")
	var night: bool = main.is_night() if main else false
	if ghost:                                                         # ghosts fade in at night, drift visibly
		var a: float = (0.55 if night else 0.12) + 0.1 * sin(Time.get_ticks_msec() * 0.003)
		for m in _mats: m.albedo_color.a = a
	if burn > 0.0:
		burn -= dt; hp -= 4.0 * dt; _update_label()
		if hp <= 0.0:
			die()
			return
	if stagger > 0.0:
		stagger -= dt; velocity = Vector3.ZERO; move_and_slide(); return
	var tgt := _best_target()
	var to := tgt.global_position - global_position; to.y = 0.0; var dist := to.length()
	var cloaked: bool = player.get("cloak") != null and player.cloak > 0.0 and tgt == player
	var aggro := ((night and nocturnal and dist < 60.0) or dist < 14.0) and (not cloaked or dist < 3.0)
	var s := _in_sanctuary()
	var dir := Vector3.ZERO
	if dominated > 0.0:
		dominated -= dt
		var foe := _nearest_foe()
		if foe:
			dir = (foe.global_position - global_position).normalized() * speed
			if foe.global_position.distance_to(global_position) < 2.5 and _cool <= 0.0:
				foe.take_damage(dmg * 2.0, "kuro")
				_cool = 1.0
	elif confused > 0.0:                                                # genjutsu: lost - attacks anything nearby
		confused -= dt
		var foe2 := _nearest_foe()
		if foe2 and foe2.global_position.distance_to(global_position) < 12.0:
			dir = (foe2.global_position - global_position).normalized() * speed
			if foe2.global_position.distance_to(global_position) < 2.2 and _cool <= 0.0:
				foe2.take_damage(dmg, "blade")
				_cool = 1.0
		else:
			if randf() < 0.02: _wander = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * speed * 0.5
			dir = _wander
	elif feared > 0.0:                                                  # genjutsu: terror - flee
		feared -= dt; dir = -to.normalized() * speed * 1.4; hp -= 2.0 * dt
		if hp <= 0.0:
			die()
			return
	elif s != null:
		dir = -to.normalized() * speed * 1.2
		take_damage(s.burn_dps * dt, "sonic")
	elif aggro and dist > 1.8:
		dir = to.normalized() * speed
	elif aggro and _cool <= 0.0 and dist <= 1.8:
		if tgt == player:
			player.take_damage(dmg)
			if ghost: player.stamina = maxf(0.0, player.stamina - 20.0)       # spirits drain stamina
		else:
			tgt.queue_free()                                            # decoy dispelled
		_cool = 1.2
	if ghost and aggro and _wail_cd <= 0.0:
		_wail_cd = 6.0; Synth.play(self, Synth.flute(220.0 + randf() * 80.0, 1.2), global_position, -2.0)
	velocity.x = dir.x; velocity.z = dir.z
	if ghost:                                                           # hover, pass through walls
		var ty := (tgt.global_position.y + 1.0) if aggro else global_position.y
		velocity.y = clampf(ty - global_position.y, -2.0, 2.0)
	elif not is_on_floor(): velocity.y -= 9.8 * dt
	if dir.length() > 0.1: look_at(global_position + Vector3(dir.x, 0, dir.z), Vector3.UP)
	move_and_slide()

func _nearest_foe() -> Enemy:
	var best: Enemy = null; var bd := 20.0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e != self:
			var d: float = (e as Node3D).global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = e
	return best
