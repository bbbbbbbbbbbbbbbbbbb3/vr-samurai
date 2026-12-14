class_name IslandTerrain
extends Node3D
# Builds a unique, climbable, collidable island + ocean from an Islands entry.

@export var island_index := 0
@export var resolution := 192
var def: Dictionary
var _noise := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()

const NATURE_TREES := {
	"normal": "res://ultimate-stylized-nature/prefabs/normal_tree_1.tscn",
	"pine": "res://ultimate-stylized-nature/prefabs/pine_tree_1.tscn",
	"birch": "res://ultimate-stylized-nature/prefabs/birch_tree_1.tscn",
	"dead": "res://ultimate-stylized-nature/prefabs/dead_tree_1.tscn",
	"palm": "res://ultimate-stylized-nature/prefabs/palm_tree_1.tscn",
}
const NATURE_ROCK := "res://ultimate-stylized-nature/prefabs/rock_1.tscn"

func _ready() -> void:
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	def = Islands.list[island_index]
	_noise.seed = def.seed; _noise.frequency = 1.0; _noise.fractal_octaves = 5
	_ridge.seed = def.seed + 17; _ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED; _ridge.fractal_octaves = 5
	var r: float = def.radius * 1.25
	var n: int = mini(resolution, Quality.terrain_res)
	var step := (2.0 * r) / (n - 1)
	var verts := PackedVector3Array(); var cols := PackedColorArray(); var norms := PackedVector3Array(); var idx := PackedInt32Array(); var uvs := PackedVector2Array()
	var hmap := PackedFloat32Array()
	verts.resize(n * n); cols.resize(n * n); norms.resize(n * n); uvs.resize(n * n); hmap.resize(n * n)
	for y in n:
		for x in n:
			var wx := -r + x * step; var wy := -r + y * step
			var h := height_at(wx, wy)
			verts[y * n + x] = Vector3(wx, h, wy); hmap[y * n + x] = h; uvs[y * n + x] = Vector2(x, y) / float(n)
			var t := clampf(h / maxf(def.height * 0.6, 1.0), 0.0, 1.0)
			var col: Color = (def.lo as Color).lerp(def.mid, t * 2.0) if t < 0.5 else (def.mid as Color).lerp(def.hi, (t - 0.5) * 2.0)
			if h < 1.5: col = col.lerp(Color(0.85, 0.8, 0.6), 0.6)                  # beach sand
			cols[y * n + x] = col * (0.9 + 0.2 * _noise.get_noise_2d(wx * 8.0, wy * 8.0))
	for y in n - 1:
		for x in n - 1:
			var a := y * n + x; var b := a + 1; var c := a + n; var d := c + 1
			idx.append_array([a, b, c, b, d, c])
	for y in n:
		for x in n:
			var hl := verts[y * n + maxi(x - 1, 0)].y; var hr := verts[y * n + mini(x + 1, n - 1)].y
			var hd := verts[maxi(y - 1, 0) * n + x].y; var hu := verts[mini(y + 1, n - 1) * n + x].y
			norms[y * n + x] = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts; arr[Mesh.ARRAY_COLOR] = cols; arr[Mesh.ARRAY_NORMAL] = norms; arr[Mesh.ARRAY_INDEX] = idx; arr[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var noise_tex := NoiseTexture2D.new(); noise_tex.noise = FastNoiseLite.new(); noise_tex.width = 512; noise_tex.height = 512; noise_tex.seamless = true
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/terrain.gdshader"); mat.set_shader_parameter("detail_noise", noise_tex)
	mat.set_shader_parameter("rock_albedo", load("res://assets/textures/rock_albedo.jpg"))
	mat.set_shader_parameter("rock_depth", load("res://assets/textures/rock_depth.jpg"))
	mat.set_shader_parameter("rock_ao", load("res://assets/textures/rock_ao.jpg"))
	mat.set_shader_parameter("rock_rough", load("res://assets/textures/rock_rough.jpg"))
	mat.set_shader_parameter("rock_metal", load("res://assets/textures/rock_metal.jpg"))
	mat.set_shader_parameter("sand_albedo", load("res://assets/textures/sand_albedo.jpg"))
	mat.set_shader_parameter("sand_rough", load("res://assets/textures/sand_metal.jpg"))
	mesh.surface_set_material(0, mat)
	var body := StaticBody3D.new(); body.add_to_group("climbable"); body.name = "TerrainBody"; add_child(body)
	var mi := MeshInstance3D.new(); mi.mesh = mesh; body.add_child(mi)
	var cs := CollisionShape3D.new(); var hs := HeightMapShape3D.new(); hs.map_width = n; hs.map_depth = n; hs.map_data = hmap       # smooth, cheap, accurate collision
	cs.shape = hs; cs.scale = Vector3(step, 1.0, step); body.add_child(cs)
	_add_ocean(r); _add_vegetation(r)

func _add_ocean(r: float) -> void:
	var pm := PlaneMesh.new(); pm.size = Vector2(r * 6, r * 6); pm.subdivide_width = 48; pm.subdivide_depth = 48
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("deep_color", (def.sky as Color).darkened(0.6)); m.set_shader_parameter("shallow_color", (def.sky as Color).lerp(Color(0.2, 0.7, 0.7), 0.5))
	var o := MeshInstance3D.new(); o.mesh = pm; o.material_override = m; o.name = "Ocean"; add_child(o)

func slope_at(x: float, z: float) -> float:
	var e := 2.0
	return Vector2(height_at(x + e, z) - height_at(x - e, z), height_at(x, z + e) - height_at(x, z - e)).length() / (2.0 * e)

func find_land(from := Vector2.ZERO, min_h := 2.0) -> Vector3:          # spiral search for dry, flat ground
	for ring in 60:
		for k in 16:
			var a := k / 16.0 * TAU; var p := from + Vector2(cos(a), sin(a)) * ring * 12.0
			var h := height_at(p.x, p.y)
			if h > min_h and slope_at(p.x, p.y) < 0.35: return Vector3(p.x, h, p.y)
	return Vector3(from.x, maxf(height_at(from.x, from.y), 2.0), from.y)

func _add_vegetation(_r: float) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = def.seed + 99
	var style: String = def.style
	var tree_ok := style in ["forest", "jungle", "swamp", "highlands", "tundra", "karst", "volcano", "atoll", "desert"]
	var count: int = Quality.tree_count if tree_ok else int(Quality.tree_count * 0.12)
	if style in ["atoll", "desert"]: count = maxi(4, int(count * 0.16))
	if style == "karst": count = int(count * 0.7)
	var tree_instances := {"normal": [], "pine": [], "birch": [], "dead": [], "palm": []}
	var rocks: Array[Transform3D] = []
	var planted := 0
	for i in count * 4:
		if planted >= count: break
		var x := rng.randf_range(-def.radius, def.radius); var z := rng.randf_range(-def.radius, def.radius); var h := height_at(x, z)
		if h < 2.0 or h > def.height * 0.55 or slope_at(x, z) > 0.55: continue
		var species := _tree_species(style, rng)
		var sc := rng.randf_range(0.75, 1.45) * (1.3 if style == "jungle" else 1.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
		tree_instances[species].append(Transform3D(b, Vector3(x, h, z)))
		planted += 1
	for i in Quality.rock_count * 3:
		if rocks.size() >= Quality.rock_count: break
		var x := rng.randf_range(-def.radius, def.radius); var z := rng.randf_range(-def.radius, def.radius); var h := height_at(x, z)
		if h < 0.5: continue
		var sc := rng.randf_range(1.0, 3.8)
		rocks.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(sc, sc * 0.7, sc)), Vector3(x, h + sc * 0.2, z)))
	for species: String in tree_instances:
		if not tree_instances[species].is_empty():
			_add_model_multimesh(NATURE_TREES[species], tree_instances[species])
	_add_model_multimesh(NATURE_ROCK, rocks)
	_add_rock_colliders(rocks)

func _tree_species(style: String, rng: RandomNumberGenerator) -> String:
	match style:
		"tundra": return "pine"
		"swamp", "volcano", "crater", "badlands": return "dead"
		"highlands": return "pine" if rng.randf() < 0.55 else "birch"
		"desert", "atoll": return "palm"
		"jungle": return "palm" if rng.randf() < 0.45 else "normal"
		"forest", "karst": return "birch" if rng.randf() < 0.5 else "normal"
		_: return "normal"

func _add_model_multimesh(scene_path: String, transforms: Array) -> void:
	if transforms.is_empty(): return
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("Missing vegetation scene: " + scene_path)
		return
	var root := packed.instantiate()
	var mesh_node := root as MeshInstance3D
	if mesh_node == null:
		var nodes := root.find_children("*", "MeshInstance3D", true, false)
		if nodes.is_empty():
			root.free()
			push_error("Vegetation scene has no mesh: " + scene_path)
			return
		mesh_node = nodes[0] as MeshInstance3D
	if mesh_node.mesh == null:
		root.free()
		push_error("Vegetation scene has an empty mesh: " + scene_path)
		return
	var mesh: Mesh = mesh_node.mesh.duplicate()
	if mesh is ArrayMesh:
		var array_mesh := mesh as ArrayMesh
		for surface in array_mesh.get_surface_count():
			var source_material := mesh_node.get_active_material(surface)
			if surface > 0 and source_material is StandardMaterial3D and source_material.albedo_texture:
				var leaves := ShaderMaterial.new()
				leaves.shader = load("res://shaders/foliage.gdshader")
				leaves.set_shader_parameter("leaf_texture", source_material.albedo_texture)
				leaves.set_shader_parameter("tint", source_material.albedo_color)
				array_mesh.surface_set_material(surface, leaves)
			else:
				array_mesh.surface_set_material(surface, source_material)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i] * mesh_node.transform)
	var instances := MultiMeshInstance3D.new()
	instances.multimesh = multimesh
	instances.visibility_range_end = 450.0
	add_child(instances)
	root.free()

func _add_rock_colliders(rocks: Array[Transform3D]) -> void:
	if rocks.is_empty(): return
	var body := StaticBody3D.new()
	body.add_to_group("climbable")
	add_child(body)
	for transform in rocks:
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = transform.basis.get_scale().x * 0.5
		shape.shape = sphere
		shape.position = transform.origin
		body.add_child(shape)

func height_at(x: float, z: float) -> float:
	var R: float = def.radius
	var nx := x / R; var nz := z / R
	var dist := sqrt(nx * nx + nz * nz)
	var warp := _noise.get_noise_2d(nx * 2.0 + 5.0, nz * 2.0 + 5.0) * 0.35
	var mask := smoothstep(0.0, 1.0, clampf(1.0 - (dist + warp - 0.15) / 0.85, 0.0, 1.0))
	var u := nx * 3.0; var v := nz * 3.0          # noise lattice units (FastNoiseLite freq = 1)
	var n01 := _noise.get_noise_2d(u, v) * 0.5 + 0.5
	var rd := _ridge.get_noise_2d(u * 0.8, v * 0.8) * 0.5 + 0.5
	var h := 0.0
	match def.style:
		"volcano":
			h = pow(mask, 1.6) * (1.0 + 0.25 * rd)
			if dist < 0.12: h -= (0.12 - dist) * 4.0
		"atoll":
			h = exp(-pow((dist - 0.72) / 0.12, 2.0)) * (0.4 + 0.2 * n01); mask = 1.0
		"canyon":
			h = mask * (0.5 + 0.5 * rd) * (1.0 if n01 > 0.5 else 0.35)
		"swamp":
			h = mask * (0.08 + 0.1 * n01)
		"tundra":
			h = mask * (0.3 * n01 + 0.7 * rd * rd)
		"desert":
			h = mask * (0.15 + 0.35 * absf(sin((u + n01 * 2.0) * 4.0)) * n01)
		"karst", "pillars":
			var cell := _noise.get_noise_2d(u * 2.2, v * 2.2) * 0.5 + 0.5
			h = mask * (lerpf(0.6, 1.0, (cell - 0.58) / 0.42) if cell > 0.58 else 0.1 * cell)
		"highlands":
			h = mask * (0.2 + 0.8 * rd)
		"crater":
			h = mask * (exp(-pow((dist - 0.55) / 0.18, 2.0)) + 0.1 * n01)
		"jungle":
			h = mask * (0.25 + 0.5 * n01)
		"badlands":
			h = mask * roundf((0.2 + 0.8 * rd) * 6.0) / 6.0
		_:
			h = mask * (0.15 + 0.6 * n01)
	return maxf(h, 0.0) * def.height - 1.0
