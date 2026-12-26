# Model & Placement Editing Workflow

This project is set up so you can edit **models in Blender** and **placements in Godot** without losing changes or breaking NPCs/collisions.

---

## 1. Editing Prop Placements (Godot Editor)
All **268 gameplay props** live directly inside `res://scenes/village_level.tscn` under `GameplayProps`.

- **Move / Rotate / Scale / Delete**: Select any prop under `GameplayProps` in the 3D viewport, edit it, and press **`Ctrl+S`**.
- **Add New Instances**:
  - **Fastest**: Select an existing prop (e.g. `Barrel`, `Bench`, `Torch_Metal`, `Crate_Wooden`) and press **`Ctrl+D`** to duplicate it (keeps its `[E]` interaction metadata and collider).
  - **From Asset Library**: Drag any `.gltf`/`.glb` from `res://assets/props/` into `GameplayProps`. At game start, `village_props_manager.gd` automatically adds a `StaticBody3D` collider if one isn't present.
- **Snap Props to Ground / Castle Plinth / Pier**:
  1. Select one or more props in the 3D viewport.
  2. Open `res://scripts/editor_tools/snap_selected_to_ground.gd` in Godot's Script Editor.
  3. Press **`Ctrl+Shift+X`** (`File → Run`) to snap them cleanly to the surface below (`Ctrl+Z` undoes).

---

## 2. Editing Prop Models (Blender → Godot)
Prop meshes live in:
- `GodotProject/assets/props/fantasy_megakit/`
- `GodotProject/assets/props/kaykit_tools/`
- `GodotProject/assets/props/kaykit_dungeon/`
- `GodotProject/assets/props/medieval_village/`

**Workflow**:
1. In Blender: `File → Import → glTF 2.0 (.glb/.gltf)` and pick the prop file.
2. Edit geometry, UVs, or materials (keep the object origin at the base center `(0, 0, 0)` so ground snapping stays accurate).
3. `File → Export → glTF 2.0` and **overwrite the same `.glb`/`.gltf` file**.
4. Switch back to Godot — **all instances** in `village_level.tscn` update automatically while keeping their positions, rotations, scales, and `[E]` interactions.

---

## 3. Editing Buildings & Map Layout
Buildings, walls, and nature are split into modular layer scenes inside `res://scenes/village_layers/`:
- `VillageHouses.tscn`
- `VillageWalls.scn` (binary for fast saving/loading)
- `VillageNature.tscn`

**To move/rotate/scale/delete buildings**:
- Open `res://scenes/village_layers/VillageHouses.tscn` directly in Godot (or right-click `MedievalVillageMap/VillageHouses` in `village_level.tscn` → **Editable Children**), edit any building, and press **`Ctrl+S`**.

**To edit a building's 3D mesh in Blender**:
- Source blend file: `3d_models/Medieval_City_Map.blend`.
- Export individual modified buildings as `.glb` (with **Apply Modifiers** enabled, origin at base) into `GodotProject/assets/` and drop them into `VillageHouses.tscn`.

---

## 4. Editing Character Models (Blender → Godot)
- Source `.blend` files are in `3d_models/chataters/`.
- Edit meshes/colors/outfits in Blender **without renaming the Armature bones**, then re-export `.glb` overwriting the target character `.glb` so all Mixamo/prop animations continue to work.

---

## 5. Updating the NavMesh After Big Layout Changes
If you move buildings or place large obstacles across paths:
1. Run the game (`F5` in Godot).
2. Open the debug/nav controls (`F5` toggles NavMesh overlay; click **`Rebake NavMesh`** in the HUD).
3. It bakes the updated walkable ground (automatically stripping roofs) and saves `res://terrain_data/village_navmesh.tres`.
