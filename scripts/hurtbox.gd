class_name Hurtbox
extends Area3D
# Body-part hit region. Layer 3 (bit 4). Blades, bullets and spells find these, not the movement capsule.
var enemy: Node
var mult := 1.0
var part := "torso"

func hit(amount: float, kind: String) -> void:
	if enemy and enemy.has_method("take_damage"): enemy.take_damage(amount * mult, kind, part)
