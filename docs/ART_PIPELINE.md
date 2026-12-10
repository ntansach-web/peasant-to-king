# Art pipeline: AI 3D models (Tripo3D) into the game

Based on the Tripo test on 2026-12-10 (Runt Rick and the peasant hero). Use this when we make the final character set.

## Before buying anything
- Decide the art style first. Tripo's models are glossy and painterly, while our current soldiers are flat pastel shapes. One detailed hero inside a crowd of simple soldiers looks odd. Either restyle the whole cast or keep everything simple.
- Free-plan models can't be used commercially. Anything we ship needs a paid plan with commercial rights, Pro at about A$30 a month. Buy one month, make the whole set in one go, then cancel.

## What to generate
- **Pose: T-pose or A-pose**, standing straight, arms away from the body, legs slightly apart, facing the camera. No hands on hips and no crossed arms.
- **No weapons or shields in the hands.** Generate them as separate models (sword, club, shield and so on). The game attaches them to the hand and swaps them when the hero equips new gear.
- Same art prompt for every model so they match: "cute chibi, big head, small body, bright pastel colours, soft lighting, low-poly stylised, game asset, T-pose, no weapon".
- One model per hero look (farm boy, captain, king), one per boss, and simple versions of the soldier types (peasant, swordsman, archer, spearman and so on).

## Poly and size budget (phones)

| What | Triangles | Textures | File after compression |
|---|---|---|---|
| Hero, bosses (close-up, 1–2 on screen) | 8–10k | one 1024 px colour map (skip the normal and roughness maps) | about 300–500 KB |
| Soldiers in crowds (hundreds on screen) | 800–1,500 | vertex colours or one shared 256 px atlas | under 100 KB |
| Weapons and shields | 300–1,000 | shared atlas | tiny |

Tripo exports about 480k triangles and 16 MB. Shrink those yourself.

## Shrinking (done here, nothing needed on Nick's computer)
```
npx gltf-transform weld in.glb welded.glb
npx gltf-transform resize welded.glb small_tex.glb --width 1024 --height 1024
npx gltfpack -i small_tex.glb -o game.glb -si 0.016 -noq    # about 480k -> 9k triangles, keeps UV seams
```
Don't use `-sa` (aggressive). It breaks the UV seams and smears the texture.

## Rigging
- **Mixamo (free, Adobe account):** export the shrunk model as FBX (via Blender), upload it, place the chin/wrist/elbow/knee/groin markers, then download "FBX for Unity" with skin. Pick animations for idle, walk, run, attack slash, attack overhead, bow shot, hit, death and cheer, downloaded "without skin". Chibi big-head proportions sometimes need the markers nudged. A T-pose model with weapons not fused to the hand works best.
- **Tripo Pro auto-rig:** easier (one click) and exports a rigged GLB straight away. It worked on the low-poly version in Nick's test.
- **In Godot:** import the GLB with animations, then keep the rigged model only for the hero and bosses. Crowds stay baked into MultiMesh (no skeletons), or use 2–3 baked pose meshes per troop type.

## Checklist per model
1. Generate it in T-pose with no weapon (paid plan).
2. Shrink it to the budget above and check the screenshot side by side with the old model.
3. Rig it (Mixamo or Tripo), check that the walk and attack loops look right, then export the GLB.
4. Put it in `assets/models/` and link it in `ChibiFactory`, keeping the code-built model as a fallback.
5. Bench a 100-a-side battle before and after (`tests/bench.tscn`).
