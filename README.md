# Tides of the Night Butchers - Godot 4.3+ (native OpenXR VR)
Runs on PC VR (Quest Link / SteamVR) and as a **standalone Meta Quest APK**. Gameplay props and audio are generated in code; the environment also uses licensed low-poly 3D assets.

## Run on PC VR
Open the folder in Godot 4.3+, start your headset runtime, press F5.

## Build for Quest standalone
1. Godot 4.3+ -> Editor > Manage Export Templates -> install. Install Android SDK + JDK 17, set paths in Editor Settings > Export > Android.
2. AssetLib -> install **"Godot OpenXR Vendors"** plugin (Meta). Project > Project Settings > Plugins -> enable it.
3. Project > Install Android Build Template (gradle build).
4. Project > Export > "Meta Quest (standalone)" (already configured) -> set your keystore -> Export APK.
5. Quest: enable Developer Mode, `adb install build/TidesOfTheNightButchers.apk`.
The game auto-detects Android and uses the Quest tier (Mobile renderer, 96x96 terrain, fewer trees/enemies, 72 Hz, no SDFGI/volumetric fog).
PC keeps the high tier (SDFGI, SSAO, SSR, volumetric fog, 4-split shadows).

## Controls
- Left stick move / right stick snap-turn; grip = grab & climb any surface; right trigger = interact / use item
- Right B = cycle item; or grip at a holster: right hip = flintlock, left hip = katana, back = cutlass, chest = conch/wand
- **Backpack**: reach over your right shoulder + grip = use next item (potion, meat, stick for fetch, dog whistle)
- Left Y = cycle spell; left trigger = cast; grip + slam down = stone barrier
- Genjutsu (in spell cycle): Mind Maze (confuse), Shadow Clones (decoys), Nightmare Gaze (fear), Veil of Shadows (cloak)
- Right stick click = spend skill point; left stick click = shapeshift totem; Left X = next island (debug)
- Start: you spawn inside the village. Creator: right stick click = skin tone, both grips = confirm.

## What's in it
21 unique islands (heightmap terrain with triplanar PBR rock shading, animated ocean, textured wind-swaying tree species and instanced rock formations), villages (safe zone), 
4 mentors, hurtbox hit regions (headshot x2.5, limbs less), ghosts (float through walls, steel does 15%, magic/sonic hurts),
Sonic Sanctuary, blades/katana/iaido, flintlock reload, wand + Kuro Magic, genjutsu, dogs, totems, ships, 6 skill trees, endings, save/load.

## Free 3D assets
The project combines licensed assets from **github.com/godotengine/godot-demo-projects** and Quaternius's
Ultimate Stylized Nature pack (Godot prefab adaptation pinned to a public GitHub revision). License and
attribution details are in `assets/credits/THIRD_PARTY_LICENSES.md`; keep that file when redistributing:
- **Real rigged humanoid mesh** (`mannequiny.glb`, CC BY 4.0 by GDQuest) - used for all village NPCs and for
  "Cursed Islander" / humanoid-type enemies and bosses, replacing the old capsule-and-sphere placeholder body.
- **Creature mesh** (`mob.glb`, MIT) - used for crabs/imp-hounds/bog-crawlers.
- **Robot/construct mesh** (`robot_enemy.glb`, MIT) - used for the mechanical enemies on Ironmaw, Ashen Wastes
  and Voidmarrow.
- **Real photographed PBR rock + sand textures** (albedo/AO/roughness/metal/height, MIT) - terrain shader now
  blends these onto cliffs and beaches instead of flat vertex colour, with the per-island palette kept as a tint.
- **A real lamp-post model** (CC BY 4.0 by RitiWox/Sketchfab) - four now stand in every village and glow at night.
- **Quaternius stylized nature models** (CC0 1.0) - textured normal, birch, pine, dead, and palm trees plus rock formations. These render as MultiMesh batches for VR-friendly draw-call counts; leaves use alpha-cutout wind shading.
Hitboxes on model-based enemies are positioned to approximate head/torso/limb regions; since this wasn't verified
against the real mesh in an editor, nudge the Hurtbox offsets in `enemy.gd` if a hit region looks off on a given model.
Godot's own volumetric-cloud sky shader from that repo was evaluated but left out - it's expensive raymarching not
meant for standalone/mobile, so the lightweight ProceduralSkyMaterial was kept for Quest performance.

## Status
Validated with Godot 4.3: assets import and scripts parse, and the project starts under a virtual display using the Compatibility renderer without script or shader errors. Native OpenXR headset rendering and Quest APK export were not tested. The visual target is stylized low-poly fantasy, not photorealistic AAA.

## Troubleshooting
- "Failed to create XR instance [-2]" = no OpenXR runtime is active. Start your headset software first (Meta Quest Link / Air Link
  / SteamVR / Windows MR), make it the *active OpenXR runtime* (Oculus app > Settings > General, or SteamVR > Settings > OpenXR),
  then run again. Without a headset the game now starts in DESKTOP MODE (WASD, mouse, LMB use, RMB grip/climb, F cast, E item, Q spell, Space jump).
- "D3D12CreateDevice failed" / "drivers do not support Direct3D 12 or Vulkan" = update your GPU drivers. The project requests Vulkan;
  if that is unavailable Godot drops to the OpenGL Compatibility renderer, where the game runs with reduced effects but VR may not work.
- Quest standalone needs the "Godot OpenXR Vendors" plugin (see above).
