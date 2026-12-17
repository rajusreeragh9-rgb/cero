# CERO — Main Character Design Brief

## Locked design
- Character name: Cero Devid
- Target height: 1.80 m
- Build: athletic, visibly muscular but proportionate (not bodybuilder-sized)
- Face reference: user's supplied full-body photo; preserve recognizable facial proportions and natural appearance
- Hair: normal, short black hairstyle based on the reference photo
- Facial hair: retain the reference moustache; keep beard natural/subtle unless revised
- Outfit: same casual outfit as the reference photo — brown button-up shirt with sleeves rolled to the forearms, dark blue jeans, and olive/neutral casual clogs/shoes
- Visual style: optimized semi-realistic 3D suitable for Android mid-range devices
- Character must remain visually consistent across gameplay and cutscenes

## Development order
1. Inspect the existing `assets/cero_human.glb` in Blender before replacing it.
2. Confirm its mesh, materials, skeleton/armature, and available animations.
3. Adjust proportions and materials to match this brief while preserving a usable rig where possible.
4. Export as glTF Binary (`.glb`) for Godot.
5. Import into Godot and verify the character's in-game height is 1.80 m.
6. Only after the base character is approved, implement movement animations (idle, walk, run, jump, sit, lie down, stand up).

## Important
Do not claim the model is complete until the edited GLB has been exported and visually checked in Blender and Godot. The supplied photo is a visual reference, not a texture to paste onto the model.
