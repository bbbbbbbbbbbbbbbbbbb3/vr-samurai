class_name Dog
extends CharacterBody3D
# Companion dog: follows, fetches sticks, sniffs buried treasure, barks at monsters in fog, leaps at enemies. Petting raises loyalty.
var breed := "Shiba Inu"; var dog_name := "Pup"; var player: Node3D; var level := 1
var loyalty := 0.0; var _bark_cd := 0.0; var _atk_cd := 0.0; var _stick: Node3D; var _carry := false
var _sniff_cd := 0.0; var _label: Label3D
const BREEDS := {"Mastiff":[Color(.6,.5,.35),1.3,22.0],"Shiba Inu":[Color(.85,.55,.25),0.8,12.0],"Irish Wolfhound":[Color(.5,.5,.5),1.4,16.0],"Ridgeback":[Color(.65,.4,.25),1.1,18.0]}

func setup(b: String, nm: String, p: Node3D) -> Dog:
	breed = b; dog_name = nm; player = p; add_to_group("dog")
	var d: Array = BREEDS[b]; var scl: float = d[1]
	var body := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.35, 0.4, 0.8) * scl; body.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = d[0]; body.material_override = m; body.position.y = 0.4 * scl; add_child(body)
	var head := MeshInstance3D.new(); var hm := BoxMesh.new(); hm.size = Vector3(0.25, 0.25, 0.3) * scl; head.mesh = hm; head.material_override = m
	head.position = Vector3(0, 0.6 * scl, -0.5 * scl); add_child(head)
	var cs := CollisionShape3D.new(); var sh := CapsuleShape3D.new(); sh.radius = 0.25 * scl; sh.height = 0.9 * scl; cs.shape = sh; cs.position.y = 0.45 * scl; add_child(cs)
	_label = Label3D.new(); _label.text = nm; _label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _label.position.y = 1.1 * scl; _label.font_size = 32; _label.pixel_size = 0.003; add_child(_label)
	return self

func pet() -> void:
	loyalty = minf(100.0, loyalty + 2.0); Game.dog_loyalty = loyalty; _label.text = "%s <3 %d" % [dog_name, int(loyalty)]
func feed() -> void: loyalty = minf(100.0, loyalty + 8.0); Game.dog_loyalty = loyalty; level += 1
func throw_stick(stick: Node3D) -> void: _stick = stick; _carry = false

func command_track() -> void:                       # whistle: sniff for buried treasure
	var best: Node3D = null; var bd: float = 60.0 * Game.bonus("beastmaster", "Sniff range", 0.2)
	for t in get_tree().get_nodes_in_group("treasure"):
		var d: float = (t as Node3D).global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = t
	if best:
		_label.text = "%s: treasure %dm that way!" % [dog_name, int(bd)]
		look_at(Vector3(best.global_position.x, global_position.y, best.global_position.z))

func _physics_process(dt: float) -> void:
	if player == null: return
	_bark_cd -= dt; _atk_cd -= dt
	var target := player.global_position; var stop := 2.0
	if _stick and not _carry:
		target = _stick.global_position; stop = 0.6
		if global_position.distance_to(target) < 1.0: _carry = true
	elif _stick and _carry:
		if global_position.distance_to(player.global_position) < 2.0:
			_stick.queue_free()
			_stick = null
			_carry = false
			loyalty = minf(100.0, loyalty + 3.0)
	var to := target - global_position; to.y = 0.0
	var spd := 6.0 + level * 0.3
	var foe := _foe()
	if foe:
		var fd := foe.global_position - global_position
		if fd.length() < 20.0 and _bark_cd <= 0.0:
			_bark_cd = 4.0
			Synth.play(self, Synth.noise_burst(0.15, 14.0), global_position)
		if fd.length() < 12.0 and loyalty > 20.0:
			to = fd; to.y = 0.0; stop = 1.5
			if fd.length() < 2.0 and _atk_cd <= 0.0:
				_atk_cd = 1.0
				foe.take_damage(12.0 * Game.bonus("beastmaster", "Dog damage", 0.15) * level * 0.5 + 6.0, "blade")
	if to.length() > stop:
		velocity.x = to.normalized().x * spd
		velocity.z = to.normalized().z * spd
		look_at(global_position + Vector3(to.x, 0, to.z), Vector3.UP)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	if _carry and _stick: _stick.global_position = global_position + Vector3(0, 0.6, 0)
	if not is_on_floor(): velocity.y -= 9.8 * dt
	if to.length() > 40.0: global_position = player.global_position + Vector3(2, 1, 0)        # catch up
	move_and_slide()

func _foe() -> Enemy:
	var best: Enemy = null; var bd := 25.0
	for e in get_tree().get_nodes_in_group("enemy"):
		var d: float = (e as Node3D).global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = e
	return best
