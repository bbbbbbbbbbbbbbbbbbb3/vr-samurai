class_name Projectile
extends Area3D
# Generic bolt: fireball, lightning, bullet, kuro wave, cannonball.
var _prev := Vector3.ZERO
var vel := Vector3.ZERO; var damage := 15.0; var kind := "fire"; var life := 4.0; var grav := 0.0; var aoe := 0.0; var pierce := false

static func spawn(parent: Node, pos: Vector3, v: Vector3, dmg: float, k: String, col: Color, size := 0.12, grav := 0.0, area := 0.0, pierces := false) -> Projectile:
	var p := Projectile.new(); p.vel = v; p.damage = dmg; p.kind = k; p.grav = grav; p.aoe = area; p.pierce = pierces
	var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = size; s.height = size * 2.0; m.mesh = s
	var mat := StandardMaterial3D.new(); mat.albedo_color = col; mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 3.0
	m.material_override = mat; p.add_child(m)
	var l := OmniLight3D.new(); l.light_color = col; l.omni_range = 4.0; l.light_energy = 1.5; p.add_child(l)
	p.collision_layer = 0; p.collision_mask = 0; parent.add_child(p); p.global_position = pos; p._prev = pos
	return p


func _explode(at: Vector3, collider: Object) -> void:
	if aoe > 0.0:
		for e in get_tree().get_nodes_in_group("enemy"):
			if (e as Node3D).global_position.distance_to(at) < aoe: e.take_damage(damage, kind)
	elif collider is Hurtbox: (collider as Hurtbox).hit(damage, kind)
	elif collider and collider.has_method("take_damage"): collider.take_damage(damage, kind)

func _physics_process(dt: float) -> void:
	vel.y -= grav * dt
	var nxt := global_position + vel * dt
	# Swept ray so fast bullets never tunnel through thin hurtboxes.
	var q := PhysicsRayQueryParameters3D.create(global_position, nxt, 1 | 4)
	q.collide_with_areas = true; q.collide_with_bodies = true
	var player := get_tree().get_first_node_in_group("player")
	if player: q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		_explode(hit.position, hit.collider)
		if not (pierce and hit.collider is Hurtbox): queue_free(); return
	global_position = nxt; life -= dt
	if life <= 0.0: queue_free()
