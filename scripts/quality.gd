extends Node
# Autoload `Quality`: Quest standalone (Android, mobile GPU) vs PC VR tiers.
var is_quest := false
var terrain_res := 192
var enemy_count := 24
var tree_count := 600
var rock_count := 120
var shadows := true
var fancy_env := true          # SDFGI/SSAO/SSR/volumetric fog (PC only)
var render_scale := 1.0

func _ready() -> void:
	is_quest = OS.has_feature("android") or OS.has_feature("quest")
	var rendering_method: String = ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus")
	var has_rendering_device := RenderingServer.get_rendering_device() != null
	if rendering_method != "forward_plus" or not has_rendering_device:
		fancy_env = false                                    # Mobile/Compatibility lack SDFGI, SSAO, SSR, volumetric fog
		if rendering_method == "gl_compatibility" or not has_rendering_device:
			terrain_res = 128; tree_count = 300; rock_count = 60; enemy_count = 16
	if is_quest:
		terrain_res = 96; enemy_count = 12; tree_count = 220; rock_count = 50; shadows = true; fancy_env = false; render_scale = 0.9
