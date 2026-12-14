class_name Backpack
extends Node3D
# Physical backpack (reach over the RIGHT shoulder + grip) and body holsters (hip/back/chest). All zones follow your head yaw.
var player: VRPlayer; var _label: Label3D; var _sel := 0; var _stick_node: Node3D
const ZONES := {                       # offsets in head-yaw space (x right, y up from head, z back)
	"backpack": Vector3(0.22, -0.05, 0.32),
	"hip_r": Vector3(0.30, -0.85, 0.0),     # flintlock holster
	"hip_l": Vector3(-0.30, -0.85, 0.05),   # katana sheath
	"back": Vector3(-0.15, -0.25, 0.28),    # cutlass on the back
	"chest": Vector3(0.0, -0.40, -0.15),    # conch / wand pouch
}

func setup(p: VRPlayer) -> void:
	player = p; p.add_child(self)
	_label = Label3D.new(); _label.font_size = 30; _label.pixel_size = 0.0012; _label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _label.no_depth_test = true; add_child(_label)
	for side in ["left", "right"]:
		var h: XRController3D = p.hands[side]
		h.button_pressed.connect(_on_button.bind(side))
		h.button_released.connect(_on_release.bind(side))

func zone_pos(zone: String) -> Vector3:
	var yaw := Basis(Vector3.UP, player.cam.global_rotation.y)
	var head := player.cam.global_position
	return head + yaw * ZONES[zone]

func _hand_in(side: String, zone: String, rad := 0.22) -> bool:
	return (player.hands[side] as Node3D).global_position.distance_to(zone_pos(zone)) < rad

func _process(_dt: float) -> void:
	var show := false
	for side in ["left", "right"]:
		if _hand_in(side, "backpack", 0.28): show = true
	if show:
		global_position = zone_pos("backpack") + Vector3(0, 0.25, 0)
		var s := "BACKPACK (grip = use next)\n"; var keys := _keys()
		for i in keys.size(): s += "%s%s x%d\n" % [">" if i == _sel % keys.size() else " ", keys[i], Game.inventory[keys[i]]]
		_label.text = s
	else: _label.text = ""

func _keys() -> Array:
	var k: Array = []
	for name in Game.inventory:
		if Game.inventory[name] > 0: k.append(name)
	if k.is_empty(): k.append("empty")
	return k

func add_item(name: String, n := 1) -> void: Game.inventory[name] = Game.inventory.get(name, 0) + n

func _on_button(name: String, side: String) -> void:
	if name != "grip_click": return
	if _hand_in(side, "backpack", 0.28): _use_next(); return
	if side != "right": return
	var ri: HandItem = player.right_item
	if _hand_in(side, "hip_r"): ri.equip(HandItem.Item.FLINTLOCK)
	elif _hand_in(side, "hip_l"): ri.equip(HandItem.Item.KATANA)
	elif _hand_in(side, "back"): ri.equip(HandItem.Item.CUTLASS)
	elif _hand_in(side, "chest"): ri.equip(HandItem.Item.CONCH if ri.item != HandItem.Item.CONCH else HandItem.Item.WAND)

func _use_next() -> void:
	var keys := _keys()
	if keys[0] == "empty": Game.message.emit("Backpack is empty"); return
	var k: String = keys[_sel % keys.size()]; _sel += 1
	match k:
		"potion":
			player.health = minf(player.max_health, player.health + 45.0); Game.inventory[k] -= 1; Game.message.emit("Healing potion +45")
		"meat":
			var fed := false
			for dg in get_tree().get_nodes_in_group("dog"):
				if (dg as Node3D).global_position.distance_to(player.global_position) < 5.0:
					dg.feed(); fed = true
			if not fed: player.health = minf(player.max_health, player.health + 12.0)
			Game.inventory[k] -= 1; Game.message.emit("Fed the dog" if fed else "Ate cooked meat +12")
		"stick":
			_spawn_stick(); Game.inventory[k] -= 1
		"whistle":
			for dg in get_tree().get_nodes_in_group("dog"): dg.command_track()
			Synth.play(player, Synth.flute(1200.0, 0.5), player.cam.global_position)
		_: Game.message.emit("%s x%d" % [k, Game.inventory[k]])

func _spawn_stick() -> void:                                # fetch: throw with right-hand velocity
	var hand: HandItem = player.right_item; var st := Node3D.new(); get_tree().root.get_node("Main").add_child(st)
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.02; cm.bottom_radius = 0.03; cm.height = 0.5; m.mesh = cm; m.rotation_degrees.z = 90; st.add_child(m)
	st.global_position = (player.hands["right"] as Node3D).global_position
	var v: Vector3 = hand.vel * 1.2 + Vector3.UP * 3.0; var t := get_tree().create_tween()
	var land := st.global_position + Vector3(v.x, 0, v.z) * 0.9
	var gh: float = (get_tree().root.get_node("Main").island as IslandTerrain).height_at(land.x, land.z)
	t.tween_property(st, "global_position", Vector3(land.x, maxf(gh, 0.3) + 0.1, land.z), 0.9).set_trans(Tween.TRANS_QUAD)
	for dg in get_tree().get_nodes_in_group("dog"): dg.throw_stick(st); break

func _on_release(_name: String, _side: String) -> void: pass
