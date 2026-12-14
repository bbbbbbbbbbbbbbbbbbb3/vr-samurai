class_name VRPlayer
extends CharacterBody3D
# Native OpenXR player: smooth/snap locomotion, grab-and-climb any surface, grapple gun, diegetic wrist vitals.

signal cycle_island

@export var walk_speed := 3.2
@export var snap_turn := true
@export var snap_angle := 30.0
@export var smooth_turn_speed := 90.0
@export var grapple_speed := 22.0
@export var grapple_range := 80.0

var health := 100.0; var max_health := 100.0
var stamina := 100.0; var max_stamina := 100.0
var kuro_mana := 50.0; var max_kuro := 50.0

var origin: XROrigin3D; var cam: XRCamera3D
var hands := {}                      # "left"/"right" -> XRController3D
var _grip := {"left": false, "right": false}
var _climb := {"left": false, "right": false}
var _grab_local := {"left": Vector3.ZERO, "right": Vector3.ZERO}
var _stick := Vector2.ZERO; var _turn := 0.0; var _snap_ready := true
var _grapple_target := Vector3.ZERO; var _grappling := false
var _hud_bars := {}                  # name -> MeshInstance3D
var blade_infused := 0.0
var cloak := 0.0
var right_item: HandItem; var left_magic: MagicHand; var backpack: Backpack
var desktop := false; var _dcam: Camera3D; var _pitch := 0.0
var morph := "" ; var _morph_t := 0.0; var _base_speed := 3.2

func _ready() -> void:
	var cap := CollisionShape3D.new(); var cs := CapsuleShape3D.new(); cs.radius = 0.3; cs.height = 1.7
	cap.shape = cs; cap.position.y = 0.85; add_child(cap)
	origin = XROrigin3D.new(); add_child(origin)
	cam = XRCamera3D.new(); origin.add_child(cam)
	for side in ["left", "right"]:
		var c := XRController3D.new(); c.tracker = "%s_hand" % side; c.name = side.capitalize() + "Hand"
		origin.add_child(c); hands[side] = c
		var vis := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.05, 0.05, 0.14); vis.mesh = bm
		c.add_child(vis)
		c.button_pressed.connect(_on_button.bind(side, true))
		c.button_released.connect(_on_button.bind(side, false))
		c.input_vector2_changed.connect(_on_vec2.bind(side))
	_build_wrist_hud(hands["left"])
	add_to_group("player")
	right_item = HandItem.new(); right_item.setup(hands["right"], self)
	left_magic = MagicHand.new(); left_magic.setup(hands["left"], self)
	backpack = Backpack.new(); backpack.setup(self)
	_base_speed = walk_speed
	max_health *= Game.bonus("survivalist", "Max health", 0.1); health = max_health

func _build_wrist_hud(hand: Node3D) -> void:
	var specs := {"health": [Color(0.1, 1, 0.3), 0.0], "stamina": [Color(1, 0.8, 0.1), 0.012], "kuro": [Color(0.6, 0.1, 1), 0.024]}
	for k in specs:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.1, 0.006, 0.006); m.mesh = bm
		var mat := StandardMaterial3D.new(); mat.albedo_color = specs[k][0]; mat.emission_enabled = true
		mat.emission = specs[k][0]; mat.emission_energy_multiplier = 2.5; m.material_override = mat
		m.position = Vector3(0, 0.04, 0.06 + specs[k][1]); hand.add_child(m); _hud_bars[k] = m

func take_damage(amount: float, _kind := "") -> void:
	health -= amount
	if health <= 0.0:
		health = max_health; Game.message.emit("You were cut down... respawning at Haven's Edge")
		var main := get_tree().root.get_node_or_null("Main")
		if main and main.has_method("respawn"): main.respawn()

func offhand_near_hip() -> bool: return (hands["left"] as Node3D).global_position.distance_to(cam.global_position + Vector3(-0.3, -0.85, 0)) < 0.35
func offhand_near_chest() -> bool: return (hands["left"] as Node3D).global_position.distance_to(cam.global_position + Vector3(0, -0.4, 0)) < 0.4

func _on_button(name: String, side: String, pressed: bool) -> void:
	if name == "grip_click":
		_grip[side] = pressed
		if pressed: _try_grab(side)
		else:
			_climb[side] = false
	elif name == "trigger_click" and pressed:
		_fire_grapple(side)
	elif name == "trigger_click":
		_grappling = false
	elif name == "ax_button" and pressed and side == "right":
		velocity.y = 5.5 if is_on_floor() else velocity.y        # jump
	elif name == "ax_button" and pressed and side == "left":
		cycle_island.emit()

func _on_vec2(name: String, value: Vector2, side: String) -> void:
	if name != "primary": return
	if side == "left": _stick = value
	else: _turn = value.x

func _try_grab(side: String) -> void:
	var hand: XRController3D = hands[side]
	var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = 0.14; q.shape = s
	q.transform = Transform3D(Basis(), hand.global_position); q.collision_mask = 1; q.exclude = [get_rid()]
	if get_world_3d().direct_space_state.intersect_shape(q, 1).size() > 0 and stamina > 5.0:
		_climb[side] = true; _grab_local[side] = origin.to_local(hand.global_position); velocity = Vector3.ZERO

func _fire_grapple(side: String) -> void:
	var hand: XRController3D = hands[side]
	var from := hand.global_position; var to := from - hand.global_basis.z * grapple_range
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, [get_rid()]))
	if hit: _grapple_target = hit.position; _grappling = true

func _physics_process(dt: float) -> void:
	if desktop: _desktop_tick()
	# Keep capsule under the headset (room-scale).
	var head := origin.to_local(cam.global_position)
	var climbing: bool = _climb.left or _climb.right
	if climbing:
		for side in ["left", "right"]:
			if _climb[side]:
				var cur := origin.to_local((hands[side] as Node3D).global_position)
				global_position += origin.global_basis * (_grab_local[side] - cur)
		stamina = maxf(0.0, stamina - 4.0 * dt)
		if stamina <= 0.0: _climb.left = false; _climb.right = false
		velocity = Vector3.ZERO
	elif _grappling:
		var d := _grapple_target - global_position
		if d.length() < 2.0: _grappling = false
		else: velocity = d.normalized() * grapple_speed
		move_and_slide()
	elif morph == "raven" and _grip.left and _grip.right:
		velocity = -cam.global_basis.z * 14.0 + Vector3.UP * 2.0
		move_and_slide()
	else:
		var yaw := Basis(Vector3.UP, cam.global_rotation.y)
		var dir := yaw * Vector3(_stick.x, 0, -_stick.y)
		velocity.x = dir.x * walk_speed; velocity.z = dir.z * walk_speed
		velocity.y -= 9.8 * dt if not is_on_floor() else 0.0
		move_and_slide()
		stamina = minf(max_stamina, stamina + 15.0 * dt)
	# Turning
	if snap_turn:
		if absf(_turn) > 0.7 and _snap_ready:
			rotate_y(deg_to_rad(-snap_angle * signf(_turn))); _snap_ready = false
		elif absf(_turn) < 0.3: _snap_ready = true
	else:
		rotate_y(deg_to_rad(-_turn * smooth_turn_speed * dt))
	blade_infused = maxf(0.0, blade_infused - dt)
	cloak = maxf(0.0, cloak - dt)
	health = minf(max_health, health + 0.5 * dt)
	if _morph_t > 0.0:
		_morph_t -= dt
		if _morph_t <= 0.0: end_morph()
	# Wrist tattoo / veins
	_set_bar("health", health / max_health); _set_bar("stamina", stamina / max_stamina); _set_bar("kuro", kuro_mana / max_kuro)
	(_hud_bars["health"].material_override as StandardMaterial3D).albedo_color = Color(1, 0.1, 0.1).lerp(Color(0.1, 1, 0.3), health / max_health)

func _set_bar(k: String, f: float) -> void:
	(_hud_bars[k] as MeshInstance3D).scale.x = maxf(f, 0.02)

# Shapeshifting totems (called by Shapeshift script / main)
func start_morph(kind: String, duration: float) -> void:
	end_morph(); morph = kind; _morph_t = duration * Game.bonus("kuro", "Shapeshift duration", 0.15)
	match kind:
		"wolf": walk_speed = _base_speed * 3.0
		"golem": scale = Vector3.ONE * 2.5
		"raven": pass
	Game.message.emit("Morphed: " + kind)

func end_morph() -> void:
	morph = ""; walk_speed = _base_speed; scale = Vector3.ONE

# ---------- Desktop fallback (no headset / OpenXR failed): WASD + mouse for testing ----------
func enable_desktop() -> void:
	desktop = true
	_dcam = Camera3D.new(); _dcam.position = Vector3(0, 1.7, 0); add_child(_dcam); _dcam.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.message.emit("DESKTOP MODE: WASD move, mouse look, LMB use/interact, RMB grip/climb, F cast, E item, Q spell, Space jump")

func _unhandled_input(e: InputEvent) -> void:
	if not desktop: return
	var rh: XRController3D = hands["right"]; var lh: XRController3D = hands["left"]
	if e is InputEventMouseMotion:
		rotate_y(-e.relative.x * 0.003); _pitch = clampf(_pitch - e.relative.y * 0.003, -1.4, 1.4); _dcam.rotation.x = _pitch
	elif e is InputEventMouseButton:
		var sig := "trigger_click" if e.button_index == MOUSE_BUTTON_LEFT else "grip_click"
		if e.button_index == MOUSE_BUTTON_LEFT or e.button_index == MOUSE_BUTTON_RIGHT:
			if e.pressed: rh.button_pressed.emit(sig)
			else: rh.button_released.emit(sig)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E: rh.button_pressed.emit("by_button")
			KEY_Q: lh.button_pressed.emit("by_button")
			KEY_F: lh.button_pressed.emit("trigger_click")
			KEY_X: lh.button_pressed.emit("ax_button")
			KEY_SPACE:
				if is_on_floor(): velocity.y = 5.5

func _desktop_tick() -> void:
	_stick = Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_down", "ui_up"))
	if Input.is_physical_key_pressed(KEY_A): _stick.x = -1.0
	if Input.is_physical_key_pressed(KEY_D): _stick.x = 1.0
	if Input.is_physical_key_pressed(KEY_W): _stick.y = 1.0
	if Input.is_physical_key_pressed(KEY_S): _stick.y = -1.0
	cam.global_transform = _dcam.global_transform                        # head = desktop camera (zones, yaw, etc.)
	(hands["right"] as Node3D).global_transform = _dcam.global_transform * Transform3D(Basis(), Vector3(0.25, -0.25, -0.55))
	(hands["left"] as Node3D).global_transform = _dcam.global_transform * Transform3D(Basis(), Vector3(-0.25, -0.25, -0.55))
