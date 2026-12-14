class_name NPC
extends Node3D
# Village NPC with a diegetic speech label. Interact by pressing right trigger within 2.5m (handled in Main).
var npc_name := "Villager"; var role := "villager"; var lines: Array = []; var _i := 0; var _label: Label3D

func setup(nm: String, r: String, col: Color, l: Array) -> NPC:
	npc_name = nm; role = r; lines = l; add_to_group("npc")
	var scene: PackedScene = load("res://assets/models/mannequiny.glb")       # real rigged villager mesh (CC BY 4.0, GDQuest - see assets/credits)
	var inst := scene.instantiate(); add_child(inst)
	for anim in inst.find_children("*", "AnimationPlayer"):
		var list: PackedStringArray = (anim as AnimationPlayer).get_animation_list()
		if list.size() > 0: (anim as AnimationPlayer).play(list[0])
	var sash := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.22; cm.bottom_radius = 0.2; cm.height = 0.35; sash.mesh = cm
	var m := StandardMaterial3D.new(); m.albedo_color = col; sash.material_override = m; sash.position.y = 1.3; add_child(sash)       # role-colour sash over the real body
	_label = Label3D.new(); _label.text = "%s (%s)" % [nm, r]; _label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _label.position.y = 2.3; _label.font_size = 40; _label.pixel_size = 0.003; add_child(_label)
	return self

func talk() -> String:
	var t: String = lines[_i % lines.size()]; _i += 1; _label.text = "%s: %s" % [npc_name, t]; return t
