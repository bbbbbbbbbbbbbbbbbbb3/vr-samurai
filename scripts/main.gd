extends Node3D
# Boots OpenXR, builds islands, runs day/night, hazards, village interactions, dog, ship, shapeshifting, endings, save/load.

var xr: XRInterface
var island: IslandTerrain
var player: VRPlayer
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var current := 0
var tod := 8.0                         # hours
const DAY_SECONDS := 1200.0
var world: Node3D                      # everything belonging to the current island
var ship: Ship; var dog: Dog
var wood := {"driftwood": 0, "timber": 0, "vine": 0}
var toast: Label3D; var journal: Label3D
var _toast_t := 0.0; var _hazard_t := 0.0; var _sel_skill := 0; var _totem_i := 0
var _breed_i := 0; var _ambient: AudioStreamPlayer; var _skills_flat: Array = []
var _creating := true
var _day_sky_top := Color.WHITE; var _day_horizon := Color.WHITE; var _day_fog := Color.WHITE

func _ready() -> void:
	xr = XRServer.find_interface("OpenXR")
	if xr and not xr.is_initialized(): xr.initialize()
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		if Quality.is_quest: xr.render_target_size_multiplier = Quality.render_scale
		if xr.has_method("set_display_refresh_rate"): xr.set_display_refresh_rate(90.0 if not Quality.is_quest else 72.0)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.physics_ticks_per_second = 90
	else:
		push_warning("OpenXR not available - start Quest Link / SteamVR, then rerun.")
	for tree in Game.TREES:
		for s in Game.TREES[tree]: _skills_flat.append([tree, s])
	Game.load_game()
	_make_environment()
	player = VRPlayer.new(); add_child(player)
	if xr == null or not xr.is_initialized():
		player.enable_desktop()
	player.cycle_island.connect(func(): load_island((current + 1) % Islands.list.size()))
	var rh: XRController3D = player.hands["right"]; var lh: XRController3D = player.hands["left"]
	rh.button_pressed.connect(_on_right); lh.button_pressed.connect(_on_left)
	toast = Label3D.new(); toast.position = Vector3(0, -0.15, -1.2); toast.font_size = 40; toast.pixel_size = 0.0015; toast.no_depth_test = true; player.cam.add_child(toast)
	journal = Label3D.new(); journal.position = Vector3(0.0, 0.1, 0.1); journal.rotation_degrees = Vector3(-60, 0, 0); journal.font_size = 28; journal.pixel_size = 0.0007; lh.add_child(journal)
	Game.message.connect(say); Game.boss_down.connect(_on_boss_down); Game.endgame_unlocked.connect(_on_endgame)
	_ambient = AudioStreamPlayer.new(); _ambient.stream = Synth.ambience(); _ambient.volume_db = -14.0; add_child(_ambient); _ambient.play()
	load_island(0)
	say("Creator: right stick click = next skin tone, left grip + right grip = confirm")
	if Game.dog_name != "": _spawn_dog(Game.dog_breed, Game.dog_name)

func is_night() -> bool: return tod >= 19.0 or tod < 5.0
func say(t: String) -> void: toast.text = t; _toast_t = 5.0

func _make_environment() -> void:
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 250.0; add_child(sun)
	sky_mat = ProceduralSkyMaterial.new(); var sky := Sky.new(); sky.sky_material = sky_mat
	env = Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true; env.fog_aerial_perspective = 0.3
	env.adjustment_enabled = true; env.adjustment_contrast = 1.12; env.adjustment_saturation = 1.12
	env.tonemap_exposure = 1.0; env.tonemap_white = 6.0
	env.glow_enabled = true; env.glow_intensity = 0.6; env.glow_bloom = 0.05
	if Quality.fancy_env:                                                      # PC VR only (Mobile renderer lacks these)
		env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.008
		env.ssao_enabled = true; env.ssao_radius = 2.0; env.ssao_intensity = 1.25; env.ssil_enabled = true
		env.ssr_enabled = true; env.sdfgi_enabled = true; env.sdfgi_use_occlusion = true
	sun.shadow_enabled = Quality.shadows
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if Quality.is_quest else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.light_color = Color(1.0, 0.93, 0.78); sun.light_angular_distance = 0.7
	sun.shadow_bias = 0.04
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

func load_island(i: int) -> void:
	current = i
	if world: world.queue_free()
	world = Node3D.new(); add_child(world)
	island = IslandTerrain.new(); island.island_index = i; world.add_child(island)
	var d: Dictionary = Islands.list[i]
	_day_sky_top = d.sky; _day_horizon = d.fog; _day_fog = d.fog
	env.fog_light_color = _day_fog; env.fog_density = d.fog_density * 0.6
	sky_mat.sky_top_color = _day_sky_top; sky_mat.sky_horizon_color = _day_horizon; sky_mat.ground_horizon_color = _day_horizon
	WorldProps.build_landmarks(island); WorldProps.spawn_enemies(island, world)
	var vc := WorldProps.village_center(island)                      # always spawn inside the village
	player.global_position = vc + Vector3(0, 1.5, 3); player.velocity = Vector3.ZERO
	if dog: dog.global_position = vc + Vector3(2, 1.5, 3)
	if ship: ship.queue_free(); ship = null
	say("%s - boss: %s%s" % [d.name, d.boss, "" if d.mandatory else " (endgame)"])
	Game.save_game()

func respawn() -> void: load_island(0); player.health = player.max_health

func spawn_elite_near(pos: Vector3) -> void:
	var e := Enemy.new(); world.add_child(e); e.setup("Elite Night Butcher", 200.0, 5.0, 30.0, Color(0.3, 0.0, 0.1), 1.8, 120)
	e.global_position = pos + Vector3(14, 2, 0); say("The dark beacon draws an elite!")

# ---------------- input ----------------
func _on_right(name: String) -> void:
	if name == "trigger_click": _interact()
	elif name == "primary_click":
		if _creating:
			_cycle_skin()
		else:
			var s: Array = _skills_flat[_sel_skill % _skills_flat.size()]
			if Game.spend(s[0], s[1]): say("Learned %s (rank %d)" % [s[1], Game.rank(s[0], s[1])])
			_sel_skill += 1
	elif name == "grip_click" and (player.hands["left"] as XRController3D).is_button_pressed("grip_click") and _creating:
		_creating = false; say("Welcome aboard, Night Butcher.")

func _on_left(name: String) -> void:
	if name == "primary_click": _next_totem()

func _cycle_skin() -> void:
	var tones := [Color(0.95, 0.8, 0.7), Color(0.85, 0.65, 0.5), Color(0.6, 0.42, 0.3), Color(0.35, 0.24, 0.18), Color(0.6, 0.8, 0.5), Color(0.5, 0.5, 0.9), Color(0.9, 0.3, 0.3)]
	var i := (tones.find(Game.skin_color) + 1) % tones.size(); Game.skin_color = tones[i]
	for h in player.hands.values():
		for c in h.get_children():
			if c is MeshInstance3D:
				var m := StandardMaterial3D.new(); m.albedo_color = Game.skin_color; c.material_override = m
	say("Skin tone %d/%d" % [i + 1, tones.size()])

func _next_totem() -> void:
	var keys: Array = []
	for t in ["raven", "golem", "wolf", "disguise"]:
		if Game.totems.has(t): keys.append(t)
	if keys.is_empty():
		say("No totems yet - defeat apex bosses to earn them.")
		return
	if player.morph != "": player.end_morph(); return
	var k: String = keys[_totem_i % keys.size()]; _totem_i += 1
	player.start_morph(k, 60.0)
	if k == "disguise": say("Disguised as a Royal Guard.")

func _interact() -> void:
	var hp: Vector3 = (player.hands["right"] as Node3D).global_position
	for n in get_tree().get_nodes_in_group("npc"):
		if (n as Node3D).global_position.distance_to(hp) < 3.5: _talk(n); return
	for r in get_tree().get_nodes_in_group("resource"):
		if (r as Node3D).global_position.distance_to(hp) < 1.2:
			wood[r.get_meta("kind")] += 1; r.queue_free(); say("Gathered %s (%d/3 each)" % [r.get_meta("kind"), wood[r.get_meta("kind")]]); return
	for t in get_tree().get_nodes_in_group("treasure"):
		if (t as Node3D).global_position.distance_to(hp) < 1.5:
			var g := randi_range(50, 200); Game.gold += g; Game.loot.append("Chest"); t.queue_free(); say("Treasure! +%d gold" % g); return
	for dg in get_tree().get_nodes_in_group("dog"):
		if (dg as Node3D).global_position.distance_to(hp) < 1.5: dg.pet(); say("Good boy!"); return
	if dog and Game.dog_name != "": dog.command_track()

func _talk(n: NPC) -> void:
	say(n.talk())
	match n.role:
		"Blacksmith":
			if Game.gold >= 50 and Game.rank("buccaneer", "Swordsmanship") < 5:
				Game.gold -= 50; Game.skills["buccaneer/Swordsmanship"] = Game.rank("buccaneer", "Swordsmanship") + 1; say("Sharpened! -50 gold")
		"Shipwright":
			if ship == null and wood.driftwood >= 3 and wood.timber >= 3 and wood.vine >= 3:
				wood = {"driftwood": 0, "timber": 0, "vine": 0}; _spawn_ship(0); say("Raft lashed together! Board it and head to the helm.")
			elif ship != null and Game.gold >= 500 * (ship.stage + 1) and ship.stage < 3 and Game.mandatory_cleared() >= (ship.stage + 1) * 2:
				Game.gold -= 500 * (ship.stage + 1); ship.build(ship.stage + 1); say("Upgraded to " + Ship.STAGES[ship.stage].name)
		"Kennel Master":
			if Game.dog_name == "":
				var breeds: Array = Dog.BREEDS.keys()
				_spawn_dog(breeds[_breed_i % breeds.size()], ["Kuma", "Rex", "Hachi", "Bran"][_breed_i % 4])
				_breed_i += 1
			elif Game.gold >= 10:
				Game.gold -= 10
				dog.feed()
				say("Fed " + Game.dog_name)
		"Bard":
			say("Instruments are on your right hand (B cycles): lute, drum, flute, conch.")
		"King":
			Game.choose_ending("pardon" if (player.hands["right"] as Node3D).global_position.x < n.global_position.x else "empire")
		"Merchant":
			if Game.gold >= 300 and not Game.totems.has("wolf"):
				Game.gold -= 300
				Game.totems["wolf"] = true
				say("Bought a Dire Wolf totem.")

func _spawn_ship(stage: int) -> void:
	ship = Ship.new(); world.add_child(ship); ship.player = player; ship.build(stage)
	ship.global_position = Vector3(island.def.radius * 1.15, 0, 0)
	if Game.mandatory_cleared() >= 8: ship.kuro_cannons = true

func _spawn_dog(breed: String, nm: String) -> void:
	if dog: dog.queue_free()
	dog = Dog.new(); add_child(dog); dog.setup(breed, nm, player); dog.global_position = player.global_position + Vector3(2, 1, 0)
	Game.dog_name = nm; Game.dog_breed = breed; dog.loyalty = Game.dog_loyalty; say("%s the %s joins you!" % [nm, breed])

func _on_boss_down(id: String) -> void:
	var gifts := {"frostveil": "wolf", "sandglass": "golem", "ravencrag": "raven", "kurogane": "", "hollowthrone": "disguise"}
	if gifts.has(id) and gifts[id] != "": Game.totems[gifts[id]] = true; say("Totem gained: " + gifts[id])
	var scrolls := {"kurogane": "abyssal_flame", "voidmarrow": "void_rift", "tidebreak": "blade_infusion", "thornheart": "beast_domination", "bloodtide": "void_rift", "ashen": "abyssal_flame"}
	if scrolls.has(id): Game.scrolls[scrolls[id]] = true

func _on_endgame() -> void:
	var cap := Node3D.new(); world.add_child(cap); cap.global_position = Vector3(-80, island.height_at(-80, 0) + 1, 0)
	var k := NPC.new(); cap.add_child(k); k.setup("The King", "King", Color(0.7, 0.5, 0.1), ["Surrender the loot (stand left) for a ROYAL PARDON, or defy me (stand right) and take my throne!"])
	say("The Royal Capital has appeared. Talk to the King.")

func _process(dt: float) -> void:
	tod = fmod(tod + dt * 24.0 / DAY_SECONDS, 24.0)
	var night := is_night()
	var daylight := clampf(sin((tod - 6.0) / 12.0 * PI), 0.0, 1.0)
	sun.rotation_degrees = Vector3(-(tod / 24.0 * 360.0 - 90.0), 40, 0)
	sun.light_energy = lerpf(0.06, 1.2, daylight)
	sun.light_color = Color(0.31, 0.39, 0.72).lerp(Color(1.0, 0.94, 0.82), daylight)
	sky_mat.sky_top_color = _day_sky_top.lerp(Color(0.012, 0.018, 0.065), 1.0 - daylight)
	sky_mat.sky_horizon_color = _day_horizon.lerp(Color(0.09, 0.045, 0.12), 1.0 - daylight)
	sky_mat.ground_horizon_color = _day_horizon.lerp(Color(0.02, 0.024, 0.05), 1.0 - daylight)
	env.fog_light_color = _day_fog.lerp(Color(0.035, 0.04, 0.085), 1.0 - daylight)
	env.ambient_light_energy = lerpf(0.28, 0.9, daylight)
	for l in get_tree().get_nodes_in_group("village_lamp"): (l as OmniLight3D).light_energy = 2.0 if night else 0.0
	var fd: float = Islands.list[current].fog_density * (3.0 if night else 1.0)
	env.fog_density = fd * 0.6
	if Quality.fancy_env: env.volumetric_fog_density = fd
	_toast_t -= dt
	if _toast_t <= 0.0: toast.text = ""
	var next_s: Array = _skills_flat[_sel_skill % _skills_flat.size()]
	journal.text = "Lv %d  XP %d/%d  SP %d  Gold %d\nBosses %d/11  %s %s\nSelect: %s / %s\nWood %d/%d/%d  %s" % [Game.level, Game.xp, Game.xp_needed(), Game.skill_points, Game.gold, Game.mandatory_cleared(),
		"NIGHT" if night else "DAY", "%02d:00" % int(tod), next_s[0], next_s[1], wood.driftwood, wood.timber, wood.vine, "MORPH: " + player.morph if player.morph != "" else ""]
	_hazards(dt)
	_check_sailing_out()

func _hazards(dt: float) -> void:
	_hazard_t += dt
	if _hazard_t < 4.0: return
	_hazard_t = 0.0
	match Islands.list[current].hazard:
		"spores": player.take_damage(2.0)
		"blizzard": player.stamina = maxf(0.0, player.stamina - 25.0)
		"lava", "ash":
			if player.global_position.y < island.height_at(player.global_position.x, player.global_position.z) + 0.5: player.take_damage(4.0)
		"lightning":
			if randf() < 0.3: say("Lightning strikes nearby!"); player.take_damage(10.0)
		"sandstorm": player.stamina = maxf(0.0, player.stamina - 15.0)
		"mist":
			if is_night(): player.take_damage(1.0)

func _check_sailing_out() -> void:
	if ship == null or not is_instance_valid(ship): return
	if ship.global_position.length() > island.def.radius * 1.9:
		var nxt := current + 1
		while nxt < Islands.list.size() and not _island_open(nxt): nxt += 1
		if nxt >= Islands.list.size(): nxt = 0
		var st := ship.stage; var carry_dog := dog != null
		load_island(nxt); _spawn_ship(st); player.global_position = ship.global_position + Vector3(0, 2, 0)
		if carry_dog: dog.global_position = player.global_position + Vector3(1, 0, 0)

func _island_open(i: int) -> bool:
	var d: Dictionary = Islands.list[i]
	if d.mandatory: return i <= Game.mandatory_cleared() + 1 or i == 0
	return Game.mandatory_cleared() >= 11
