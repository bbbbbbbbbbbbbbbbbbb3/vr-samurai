class_name Sanctuary
extends Node3D
# Sonic Sanctuary dome: repels & burns monsters. Grows with more instruments played in rhythm (co-op band synergy).
var radius := 6.0; var burn_dps := 6.0; var life := 20.0; var _mesh: MeshInstance3D; var _mat: StandardMaterial3D
var players := {}                      # instrument -> last time played

func _ready() -> void:
	add_to_group("sanctuary")
	_mesh = MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; _mesh.mesh = sm
	_mat = StandardMaterial3D.new(); _mat.albedo_color = Color(1, 0.8, 0.3, 0.18); _mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.emission_enabled = true; _mat.emission = Color(1, 0.7, 0.2); _mat.emission_energy_multiplier = 1.2; _mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh.material_override = _mat; add_child(_mesh)
	var l := OmniLight3D.new(); l.light_color = Color(1, 0.75, 0.3); l.omni_range = 12.0; add_child(l)

func pulse(instrument: String, base_radius: float, dps: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0; players[instrument] = now
	var active := 0
	for k in players:
		if now - players[k] < 4.0: active += 1
	radius = base_radius * (1.0 + 0.6 * (active - 1))                # band synergy
	burn_dps = dps * active; life = 20.0
	if active >= 2:                                                  # heal crewmates
		var p := get_tree().get_first_node_in_group("player")
		if p and p.global_position.distance_to(global_position) < radius:
			p.health = minf(p.max_health, p.health + 1.5)

func _process(dt: float) -> void:
	life -= dt
	_mesh.scale = _mesh.scale.lerp(Vector3.ONE * radius, 4.0 * dt)
	_mat.albedo_color.a = clampf(life / 20.0, 0.0, 1.0) * 0.18
	if life <= 0.0: queue_free()
