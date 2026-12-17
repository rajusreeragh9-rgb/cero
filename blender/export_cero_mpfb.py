# CERO MPFB BASE — Blender 5.x
# Use after creating a Human with MPFB.
# Select the MPFB human mesh (and its armature, if present), then run this script.
# Fits the selected character to 1.80 m and exports assets/cero_human.glb.
# This is a base export step; it does not create photo-accurate likeness or clothing.

import bpy
import os
from mathutils import Vector

TARGET_HEIGHT = 1.80
OUTPUT_NAME = "cero_human.glb"

# Locate the selected mesh belonging to the MPFB human.
selected_meshes = [o for o in bpy.context.selected_objects if o.type == "MESH"]
if not selected_meshes:
    raise RuntimeError(
        "Select the MPFB Human mesh first. In Object Mode, click the human body, "
        "then run this script again."
    )

# Include selected meshes and their parent armatures; do not clear the scene.
character_objects = set()
for mesh in selected_meshes:
    character_objects.add(mesh)
    parent = mesh.parent
    while parent:
        character_objects.add(parent)
        parent = parent.parent
    for modifier in mesh.modifiers:
        if modifier.type == "ARMATURE" and modifier.object:
            character_objects.add(modifier.object)

# Calculate world-space bounds for all selected human meshes.
depsgraph = bpy.context.evaluated_depsgraph_get()
points = []
for obj in selected_meshes:
    evaluated = obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    try:
        points.extend(obj.matrix_world @ vertex.co for vertex in mesh.vertices)
    finally:
        evaluated.to_mesh_clear()

if not points:
    raise RuntimeError("Could not read the selected human mesh bounds.")

min_z = min(p.z for p in points)
max_z = max(p.z for p in points)
current_height = max_z - min_z
if current_height <= 0.001:
    raise RuntimeError("The selected human has invalid height.")

# Scale the whole selected character around its feet to 1.80 m.
scale_factor = TARGET_HEIGHT / current_height
origin = Vector((0.0, 0.0, min_z))
for obj in character_objects:
    obj.location = origin + (obj.location - origin) * scale_factor
    obj.scale = obj.scale * scale_factor

bpy.context.view_layer.update()

# Recalculate bounds and place the feet at Z=0.
depsgraph = bpy.context.evaluated_depsgraph_get()
points = []
for obj in selected_meshes:
    evaluated = obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    try:
        points.extend(obj.matrix_world @ vertex.co for vertex in mesh.vertices)
    finally:
        evaluated.to_mesh_clear()

new_min_z = min(p.z for p in points)
for obj in character_objects:
    obj.location.z -= new_min_z

# Set a neutral warm skin tone on existing body materials without replacing
# texture maps or changing clothing/hair materials.
for obj in selected_meshes:
    for slot in obj.material_slots:
        material = slot.material
        if not material:
            continue
        name = material.name.lower()
        if any(word in name for word in ("skin", "body", "face", "human")):
            material.diffuse_color = (0.36, 0.19, 0.12, 1.0)
            if material.use_nodes and material.node_tree:
                shader = next(
                    (n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED"),
                    None
                )
                if shader:
                    shader.inputs["Base Color"].default_value = (0.36, 0.19, 0.12, 1.0)

# Resolve repository root from this saved script's location.
text_block = bpy.data.texts.get("export_cero_mpfb.py")
script_path = bpy.path.abspath(text_block.filepath) if text_block and text_block.filepath else ""
if script_path and os.path.isfile(script_path):
    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(script_path)))
elif bpy.data.filepath:
    blend_folder = os.path.dirname(os.path.abspath(bpy.data.filepath))
    repo_root = os.path.dirname(blend_folder) if os.path.basename(blend_folder).lower() == "blender" else blend_folder
else:
    raise RuntimeError(
        "Save this .blend file inside the cero repository, or open this script "
        "from the repository's blender folder."
    )

export_dir = os.path.join(repo_root, "assets")
os.makedirs(export_dir, exist_ok=True)
export_path = os.path.join(export_dir, OUTPUT_NAME)

# Select only the character hierarchy for export.
bpy.ops.object.select_all(action="DESELECT")
for obj in character_objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = selected_meshes[0]

bpy.ops.export_scene.gltf(
    filepath=export_path,
    export_format="GLB",
    use_selection=True,
    export_apply=True
)

print("CERO MPFB base exported:", export_path)
print("Target height:", TARGET_HEIGHT, "m")
print("Note: face likeness, outfit tailoring, and animation validation remain to do.")
