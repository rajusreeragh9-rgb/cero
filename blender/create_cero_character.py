# CERO — procedural character blockout
# Run in Blender: Scripting workspace > Open > Run Script.
# Creates a 1.80 m stylized, Android-friendly character and exports assets/cero_prototype.glb
import bpy
import math
from mathutils import Vector

# Clear scene
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials):
    pass

def mat(name, color, roughness=0.78, metallic=0.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1.0)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1.0)
    bs.inputs["Roughness"].default_value = roughness
    bs.inputs["Metallic"].default_value = metallic
    return m

skin = mat("Cero | warm medium-brown skin", (0.36, 0.19, 0.12))
shirt = mat("Cero | brown casual shirt", (0.22, 0.105, 0.055))
shirt_light = mat("Cero | shirt details", (0.34, 0.19, 0.11))
jeans = mat("Cero | dark blue denim", (0.025, 0.055, 0.12))
shoe = mat("Cero | olive casual shoes", (0.12, 0.13, 0.075))
hair = mat("Cero | black hair", (0.012, 0.009, 0.008))
beard = mat("Cero | dark facial hair", (0.025, 0.016, 0.012))
eyes = mat("Cero | dark eyes", (0.018, 0.012, 0.009))
white = mat("Cero | eye highlights", (0.82, 0.72, 0.58))

def uv(name, loc, scale, material, segments=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(material)
    for p in o.data.polygons: p.use_smooth = True
    return o

def capsule_between(name, a, b, radius, material, vertices=16):
    a, b = Vector(a), Vector(b)
    d = b-a
    mid = (a+b)/2
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=d.length, location=mid)
    o = bpy.context.object
    o.name = name
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = d.to_track_quat('Z','Y')
    o.data.materials.append(material)
    bevel = o.modifiers.new("Soft edges", 'BEVEL')
    bevel.width = min(radius*0.35, 0.045)
    bevel.segments = 3
    o.modifiers.new("Weighted corner normals", 'WEIGHTED_NORMAL')
    return o

def cube(name, loc, scale, material, bevel=0.04):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o=bpy.context.object; o.name=name; o.dimensions=scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(material)
    if bevel:
        mod=o.modifiers.new("Rounded fabric edges",'BEVEL'); mod.width=bevel; mod.segments=3
        o.modifiers.new("Weighted normals",'WEIGHTED_NORMAL')
    return o

# Coordinate convention: character faces -Y; floor at Z=0; total height 1.80 m.
# Shoes and legs
for side, label in [(-1,"L"),(1,"R")]:
    x=side*0.105
    uv("Shoe_"+label,(x,-0.055,0.075),(0.095,0.17,0.075),shoe)
    capsule_between("Lower leg_"+label,(x,0,0.16),(x,0,0.53),0.072,jeans)
    uv("Knee_"+label,(x,-0.002,0.54),(0.078,0.082,0.085),jeans)
    capsule_between("Thigh_"+label,(x,0,0.58),(x*0.88,0,0.94),0.105,jeans)

# Pelvis and torso, athletic but proportionate
uv("Pelvis",(0,0,0.94),(0.205,0.125,0.16),jeans)
uv("Shirt torso",(0,0,1.24),(0.265,0.145,0.31),shirt)
uv("Chest",(0,-0.008,1.43),(0.275,0.15,0.16),shirt)
uv("Shoulder_L",(-0.29,0,1.43),(0.12,0.13,0.13),shirt)
uv("Shoulder_R",(0.29,0,1.43),(0.12,0.13,0.13),shirt)

# Shirt collar and placket
cube("Shirt placket",(0,-0.149,1.34),(0.035,0.012,0.28),shirt_light,0.008)
for z in (1.42,1.34,1.26):
    uv("Shirt button",(0,-0.16,z),(0.009,0.006,0.009),white,12,8)
# Rolled sleeves and arms
for side,label in [(-1,"L"),(1,"R")]:
    shoulder=(side*0.31,0,1.42)
    elbow=(side*0.39,-0.005,1.19)
    wrist=(side*0.405,-0.025,0.99)
    capsule_between("Upper sleeve_"+label,shoulder,elbow,0.095,shirt)
    capsule_between("Forearm_"+label,elbow,wrist,0.063,skin)
    uv("Hand_"+label,(side*0.405,-0.035,0.94),(0.052,0.045,0.075),skin)
    # visible rolled cuff
    capsule_between("Rolled cuff_"+label,(side*0.39,-0.005,1.20),(side*0.40,-0.01,1.16),0.083,shirt_light)

# Neck and head
capsule_between("Neck",(0,0,1.48),(0,0,1.59),0.072,skin)
uv("Head",(0,-0.005,1.675),(0.115,0.105,0.145),skin,32,24)
# Ears
for side in (-1,1): uv("Ear",(side*0.116,-0.005,1.67),(0.025,0.035,0.045),skin)
# Hair cap + simple swept hair mass
uv("Hair cap",(0,0.004,1.785),(0.119,0.111,0.065),hair,32,16)
uv("Hair fringe",(0,-0.088,1.758),(0.105,0.035,0.035),hair)
# Eyes and brows on front (-Y)
for side in (-1,1):
    uv("Eye white",(side*0.043,-0.101,1.695),(0.019,0.009,0.012),white,16,10)
    uv("Pupil",(side*0.043,-0.109,1.695),(0.008,0.005,0.009),eyes,12,8)
    capsule_between("Eyebrow",(side*0.023,-0.105,1.718),(side*0.065,-0.101,1.72),0.008,hair,12)
# Nose, moustache and short beard hint
uv("Nose",(0,-0.119,1.675),(0.018,0.025,0.032),skin)
uv("Moustache_L",(-0.018,-0.111,1.642),(0.025,0.012,0.009),beard)
uv("Moustache_R",(0.018,-0.111,1.642),(0.025,0.012,0.009),beard)
uv("Short beard",(0,-0.086,1.615),(0.067,0.035,0.035),beard)

# Small shirt hem and belt detail
cube("Belt",(0,-0.128,1.015),(0.37,0.018,0.035),shoe,0.008)
cube("Belt buckle",(0,-0.141,1.015),(0.045,0.012,0.027),shirt_light,0.004)

# Ground plane for preview
groundmat=mat("Preview ground",(0.075,0.09,0.085))
cube("Preview floor",(0,0,-0.055),(200,200,0.1),groundmat,0)

# Lighting and camera
world=bpy.context.scene.world
if world is None:
    world=bpy.data.worlds.new("Cero World"); bpy.context.scene.world=world
world.use_nodes=True
world.node_tree.nodes["Background"].inputs[0].default_value=(0.16,0.18,0.21,1)
world.node_tree.nodes["Background"].inputs[1].default_value=0.45

bpy.ops.object.light_add(type='AREA', location=(3,-4,5))
key=bpy.context.object; key.name="Key Light"; key.data.energy=450; key.data.shape='DISK'; key.data.size=4
key.rotation_euler=(math.radians(25),0,math.radians(35))
bpy.ops.object.camera_add(location=(2.8,-4.8,2.25))
cam=bpy.context.object; cam.name="Cero Preview Camera"
target=Vector((0,0,0.92)); cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.lens=55
scene=bpy.context.scene; scene.camera=cam
scene.render.engine='BLENDER_EEVEE_NEXT' if hasattr(bpy.types, "BLENDER_EEVEE_NEXT") else 'BLENDER_EEVEE'
scene.render.resolution_x=900; scene.render.resolution_y=1100; scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'

# Select character objects only (exclude floor, camera, light)
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.context.scene.objects:
    if o.name not in {"Preview floor","Key Light","Cero Preview Camera"}:
        o.select_set(True)
bpy.context.view_layer.objects.active=bpy.context.selected_objects[0] if bpy.context.selected_objects else None

# Export character only to project assets folder
import os
blend_dir = bpy.path.abspath("//")
export_dir = os.path.join(blend_dir, "assets")
os.makedirs(export_dir, exist_ok=True)
export_path = os.path.join(export_dir, "cero_prototype.glb")
bpy.ops.export_scene.gltf(filepath=export_path, export_format='GLB', use_selection=True)
print("CERO prototype exported:", export_path)
print("NOTE: This is a stylized blockout, not a final likeness-accurate face or production rig.")
