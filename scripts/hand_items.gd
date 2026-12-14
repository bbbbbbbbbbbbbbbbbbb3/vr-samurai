class_name HandItem
extends Node3D
# Right-hand equipment: pirate blades, katana (iaido), flintlock with manual reload, instruments, wand.
enum Item { CUTLASS, KATANA, FLINTLOCK, LUTE, DRUM, FLUTE, CONCH, WAND }
const NAMES := ["Cutlass","Katana","Flintlock","Pirate Lute","War Drum","Bamboo Flute","Cursed Conch","Bone Wand"]
var item: int = Item.CUTLASS
var hand: XRController3D; var player: VRPlayer
var _prev_pos := Vector3.ZERO; var speed := 0.0; var vel := Vector3.ZERO
var _blade: Area3D; var _mesh: MeshInstance3D; var _label: Label3D
var _hit_cd := {}; var _note_cd := 0.0
# flintlock: 0 empty, 1 powder, 2 ball, 3 rammed, 4 cocked
var gun_state := 4; var _trig := false; var _grip := false
var _lute_notes := [110.0, 123.5, 138.6, 164.8, 185.0]; var _flute_notes := [293.7, 329.6, 370.0, 440.0, 493.9]

func setup(h: XRController3D, p: VRPlayer) -> void:
	hand = h; player = p; h.add_child(self)
	_mesh = MeshInstance3D.new(); add_child(_mesh)
	_blade = Area3D.new(); _blade.collision_layer = 0; _blade.monitorable = false; var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.1, 0.1, 1.0); cs.shape = bs
	cs.position.z = -0.55; _blade.add_child(cs); add_child(_blade)
	_label = Label3D.new(); _label.position = Vector3(0, 0.15, 0); _label.font_size = 36; _label.pixel_size = 0.002; _label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; add_child(_label)
	h.button_pressed.connect(_on_button); h.button_released.connect(_on_release)
	equip(Item.CUTLASS)

func cycle() -> void: equip((item + 1) % NAMES.size())

func equip(i: int) -> void:
	item = i; _label.text = NAMES[i]
	var col := Color(0.8, 0.8, 0.9); var size := Vector3(0.03, 0.01, 0.9); var off := Vector3(0, 0, -0.5)
	match i:
		Item.KATANA: col = Color(0.9, 0.95, 1.0); size = Vector3(0.025, 0.006, 1.05); off = Vector3(0, 0, -0.55)
		Item.FLINTLOCK: col = Color(0.35, 0.25, 0.15); size = Vector3(0.04, 0.08, 0.3); off = Vector3(0, 0, -0.12)
		Item.LUTE: col = Color(0.55, 0.35, 0.15); size = Vector3(0.18, 0.06, 0.5); off = Vector3(0, 0, -0.2)
		Item.DRUM: col = Color(0.5, 0.15, 0.1); size = Vector3(0.03, 0.03, 0.4); off = Vector3(0, 0, -0.2)
		Item.FLUTE: col = Color(0.8, 0.7, 0.3); size = Vector3(0.025, 0.025, 0.5); off = Vector3(0, 0, -0.25)
		Item.CONCH: col = Color(0.9, 0.75, 0.7); size = Vector3(0.12, 0.1, 0.18); off = Vector3(0, 0, -0.1)
		Item.WAND: col = Color(0.5, 0.2, 0.7); size = Vector3(0.02, 0.02, 0.4); off = Vector3(0, 0, -0.2)
	var bm := BoxMesh.new(); bm.size = size; _mesh.mesh = bm; _mesh.position = off
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.metallic = 0.7 if i <= 1 else 0.1; m.roughness = 0.3; _mesh.material_override = m
	_blade.monitoring = i <= Item.KATANA

func _on_button(name: String) -> void:
	if name == "trigger_click": _trig = true; _use()
	elif name == "grip_click": _grip = true; _grip_action()
	elif name == "by_button": cycle()

func _on_release(name: String) -> void:
	if name == "trigger_click": _trig = false
	elif name == "grip_click": _grip = false

func _physics_process(dt: float) -> void:
	var p := hand.global_position; vel = (p - _prev_pos) / maxf(dt, 0.001); speed = vel.length(); _prev_pos = p
	_note_cd -= dt
	if item <= Item.KATANA: _blade_tick()
	elif item == Item.DRUM and vel.y < -1.6 and _note_cd <= 0.0: _play_drum()
	elif item == Item.LUTE and absf(vel.y) > 1.4 and _note_cd <= 0.0 and _near_chest(): _play_lute()
	elif item == Item.FLUTE and _trig and _near_mouth() and _note_cd <= 0.0: _play_flute()
	if item == Item.FLINTLOCK and gun_state == 2 and vel.y < -1.5 and player.cam.global_position.y - hand.global_position.y < 0.9: gun_state = 3
	if item == Item.FLINTLOCK: _label.text = "Flintlock: " + ["EMPTY - powder horn at hip + trigger","POWDER in - ball pouch at chest + trigger","BALL in - ram DOWN fast","RAMMED - cock with grip","READY - fire!"][gun_state]

func _near_chest() -> bool:
	var c := player.cam.global_position + Vector3(0, -0.4, 0); return hand.global_position.distance_to(c) < 0.45
func _near_mouth() -> bool: return hand.global_position.distance_to(player.cam.global_position + Vector3(0, -0.12, 0)) < 0.25
func _near_hip() -> bool: return hand.global_position.distance_to(player.cam.global_position + Vector3(0.3, -0.85, 0)) < 0.35

func _blade_tick() -> void:
	var bonus: float = Game.bonus("buccaneer", "Swordsmanship" if item == Item.CUTLASS else "Katana mastery", 0.12)
	_blade.collision_mask = 4                      # hurtbox layer
	for hb in _blade.get_overlapping_areas():
		if not (hb is Hurtbox) or speed < 2.0: continue
		var b: Node = (hb as Hurtbox).enemy
		var id: int = b.get_instance_id(); var now := Time.get_ticks_msec()
		if _hit_cd.get(id, 0) > now: continue
		_hit_cd[id] = now + 450
		var dmg := speed * (7.0 if item == Item.CUTLASS else 5.5) * bonus      # weight & momentum
		if item == Item.KATANA:
			var edge := absf(vel.normalized().dot(hand.global_basis.y))            # clean cut needs edge alignment
			dmg *= lerpf(0.5, 1.7, edge)
			if hand.global_position.y < player.cam.global_position.y - 0.6 and _grip: dmg *= 1.8   # iaido quick-draw
		if player.blade_infused > 0.0:
			dmg *= 1.5; Projectile.spawn(player.get_parent(), hand.global_position, -hand.global_basis.z * 25.0, dmg * 0.6, "kuro", Color(0.4, 0.1, 0.8), 0.25, 0.0, 0.0, true)
		(hb as Hurtbox).hit(dmg, "blade"); Synth.play(player, Synth.noise_burst(0.12, 25.0), hand.global_position)
		hand.trigger_haptic_pulse("haptic", 0.0, 0.8, 0.12, 0.0)

func _grip_action() -> void:
	if item == Item.FLINTLOCK and gun_state == 3: gun_state = 4

func _use() -> void:
	match item:
		Item.FLINTLOCK: _gun_trigger()
		Item.CONCH: _blow_conch()
		Item.WAND: Projectile.spawn(player.get_parent(), hand.global_position - hand.global_basis.z * 0.5, -hand.global_basis.z * (18.0 + speed * 2.0), 18.0 * Game.bonus("kuro", "Spell potency"), "fire", Color(1, 0.5, 0.1), 0.1)

func _gun_trigger() -> void:
	match gun_state:
		0:
			if player.offhand_near_hip(): gun_state = 1
		1:
			if player.offhand_near_chest(): gun_state = 2
		4:
			gun_state = 0
			Projectile.spawn(player.get_parent(), hand.global_position - hand.global_basis.z * 0.4, -hand.global_basis.z * 90.0, 40.0, "bullet", Color(0.9, 0.9, 0.9), 0.03, 2.0)
			Synth.play(player, Synth.noise_burst(0.3, 9.0), hand.global_position, 4.0)
			hand.trigger_haptic_pulse("haptic", 0.0, 1.0, 0.2, 0.0)

func _spawn_or_get_sanctuary() -> Sanctuary:
	for s in get_tree().get_nodes_in_group("sanctuary"):
		if (s as Node3D).global_position.distance_to(player.global_position) < 4.0: return s
	var s := Sanctuary.new(); player.get_parent().add_child(s); s.global_position = player.global_position; return s

func _sanct(inst: String) -> void:
	var rad: float = 6.0 * Game.bonus("bardic", "Aura radius", 0.1); var dps: float = 6.0 * Game.bonus("bardic", "Sonic damage", 0.12)
	_spawn_or_get_sanctuary().pulse(inst, rad, dps)

func _play_lute() -> void:
	_note_cd = 0.25; var idx := clampi(int((player.hands["left"].global_position.y - player.global_position.y) * 3.0), 0, 4)
	Synth.play(player, Synth.pluck(_lute_notes[idx]), hand.global_position); _sanct("lute")
func _play_drum() -> void:
	_note_cd = 0.3; Synth.play(player, Synth.drum(), hand.global_position, 3.0); _sanct("drum")
func _play_flute() -> void:
	_note_cd = 0.9; var idx := clampi(int((player.hands["left"].global_position.y - player.global_position.y) * 3.0), 0, 4)
	Synth.play(player, Synth.flute(_flute_notes[idx]), hand.global_position); _sanct("flute")
func _blow_conch() -> void:
	if not _near_mouth(): return
	Synth.play(player, Synth.conch(), hand.global_position, 4.0)
	var fwd := -player.cam.global_basis.z
	for e in get_tree().get_nodes_in_group("enemy"):
		var d := (e as Node3D).global_position - player.global_position
		if d.length() < 14.0 and d.normalized().dot(fwd) > 0.6: e.take_damage(10.0, "sonic"); e.stagger = 2.0
