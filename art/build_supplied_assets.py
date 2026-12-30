"""Adapt user-supplied source assets for Godot with Blender 5.2.

Run from the repository root:
blender -b -t 2 -P art/build_supplied_assets.py -- character|smg|rifle|shotgun|crate|medbox
Sources stay outside the repository in G:/JuegoMiniDayz/asset-prep and modelos/.
"""
import bpy
import math
import json
import struct
import os
import bmesh
import sys
from pathlib import Path
from mathutils import Matrix, Quaternion, Vector

ROOT = Path(__file__).resolve().parents[1]
PREP = Path(os.environ.get("ZC_ASSET_PREP", "G:/JuegoMiniDayz/asset-prep"))
PACK = Path(os.environ.get("ZC_WEAPON_PACK", "G:/JuegoMiniDayz/modelos/rifles-snipers-shotguns-pack-glb-fbx/GLB"))
OUT = ROOT / "models" / "supplied"
OUT.mkdir(parents=True, exist_ok=True)
kind = sys.argv[-1]

KEEP = {
    "Idle-loop", "Walk-loop", "Run-loop", "Walk backwards-loop",
    "Strafe left-loop", "Strafe right-loop", "Crouch idle-loop",
    "Crouch walk (aiming)-loop", "Jump", "Jump (in air)-loop",
    "Vault over obstacle", "Climb up ledge", "Lie down", "Sleep-loop",
    "Get up (from front)", "Prone idle-loop", "Prone crawl-loop",
    "Pistol idle (low ready)-loop", "Pistol aim-loop", "Pistol walk-loop",
    "Pistol run-loop", "Pistol sprint-loop", "Pistol strafe left-loop",
    "Pistol strafe right-loop", "Pistol fire", "Rifle idle (low ready)-loop",
    "Rifle aim idle-loop", "Rifle walk (aiming)-loop", "Rifle run-loop",
    "Rifle sprint-loop", "Rifle walk back (aiming)-loop",
    "Rifle strafe left (aiming)-loop", "Rifle strafe right (aiming)-loop",
    "Rifle fire (single)", "Rifle reload",
    "Crouch aim idle-loop", "Rifle death (fall forward)",
}

LOCOMOTION = {
    "Walk-loop", "Run-loop", "Walk backwards-loop", "Strafe left-loop",
    "Strafe right-loop", "Crouch walk (aiming)-loop", "Pistol walk-loop",
    "Pistol run-loop", "Pistol sprint-loop", "Pistol strafe left-loop",
    "Pistol strafe right-loop", "Rifle walk (aiming)-loop", "Rifle run-loop",
    "Rifle sprint-loop", "Rifle walk back (aiming)-loop",
    "Rifle strafe left (aiming)-loop", "Rifle strafe right (aiming)-loop",
}


def remove_locomotion_root_motion(gltf, data, binary_start):
    """The simulation owns horizontal movement; keep the clip's vertical pose."""
    for animation in gltf["animations"]:
        if animation["name"] not in LOCOMOTION | {"Get up (from front)", "Prone idle-loop", "Prone crawl-loop", "Jump", "Vault over obstacle", "Climb up ledge"}:
            continue
        for channel in animation["channels"]:
            target = channel["target"]
            if target["path"] != "translation" or gltf["nodes"][target["node"]]["name"] != "root":
                continue
            sampler = animation["samplers"][channel["sampler"]]
            accessor = gltf["accessors"][sampler["output"]]
            view = gltf["bufferViews"][accessor["bufferView"]]
            offset = binary_start + view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
            stride = view.get("byteStride", 12)
            origin_x, _, origin_z = struct.unpack_from("<3f", data, offset)
            if animation["name"] not in LOCOMOTION:
                origin_x, origin_z = 0.0, -0.051214
            for index in range(accessor["count"]):
                key_offset = offset + index * stride
                _, height, _ = struct.unpack_from("<3f", data, key_offset)
                struct.pack_into("<3f", data, key_offset, origin_x, height, origin_z)


def make_prone_clips(armature):
    """Author ground-level breathing and alternating crawl from the front get-up pose."""
    ad = armature.animation_data
    source = next(t.strips[0] for t in ad.nla_tracks if t.name == "Get up (from front)")
    ad.use_nla = False
    ad.action = source.action
    ad.action_slot = source.action_slot
    bpy.context.scene.frame_set(int(source.action.frame_range[0]))
    bpy.context.view_layer.update()
    pose = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy(), b.matrix.to_quaternion()) for b in armature.pose.bones}
    ad.action = None
    for name, crawl in [("Prone idle-loop", False), ("Prone crawl-loop", True)]:
        action = bpy.data.actions.new(name)
        ad.action = action
        for frame in range(1, 50, 6):
            phase = (frame - 1) / 48 * math.tau
            for bone in armature.pose.bones:
                loc, rotation, scale, _ = pose[bone.name]
                bone.location = loc
                bone.rotation_quaternion = rotation
                bone.scale = scale
            # An arm reaches while the opposite knee advances. All changes
            # are small to keep elbows, chest and boots close to the ground.
            def rotate(name, axis, angle):
                bone = armature.pose.bones.get(name)
                if bone is None:
                    return
                local_axis = pose[name][3].inverted() @ Vector(axis)
                bone.rotation_quaternion = bone.rotation_quaternion @ Quaternion(local_axis, angle)
            rotate("head", (1, 0, 0), -0.18)
            rotate("spine02", (1, 0, 0), .018 * math.sin(phase))
            if crawl:
                for side, sign in [("L", 1), ("R", -1)]:
                    swing = sign * math.sin(phase)
                    rotate("upperarm01." + side, (0, 0, 1), sign * .12 + .17 * swing)
                    rotate("lowerarm01." + side, (1, 0, 0), .19 * swing)
                    rotate("upperleg01." + side, (0, 0, 1), .13 * swing)
                    rotate("lowerleg01." + side, (1, 0, 0), .23 * max(0.0, swing))
            for bone in armature.pose.bones:
                bone.keyframe_insert("location", frame=frame, group=bone.name)
                bone.keyframe_insert("rotation_quaternion", frame=frame, group=bone.name)
                bone.keyframe_insert("scale", frame=frame, group=bone.name)
        ad.action = None
        track = ad.nla_tracks.new()
        track.name = name
        track.strips.new(name, 1, action)
    ad.use_nla = True

def export(name):
    path = OUT / name
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB",
                              export_animations=True,
                              export_animation_mode="NLA_TRACKS")
    if name == "athletic_man.glb":
        data = bytearray(path.read_bytes())
        json_size = struct.unpack_from("<I", data, 12)[0]
        old_end = 20 + json_size
        gltf = json.loads(data[20:old_end])
        gltf["animations"] = [a for a in gltf["animations"] if a["name"] in KEEP]
        remove_locomotion_root_motion(gltf, data, old_end + 8)
        encoded = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        encoded += b" " * ((-len(encoded)) % 4)
        chunks = struct.pack("<I4s", len(encoded), b"JSON") + encoded + data[old_end:]
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + len(chunks)) + chunks)
    print("EXPORTED", path, path.stat().st_size)

bpy.ops.wm.read_factory_settings(use_empty=True)
if kind == "character":
    bpy.ops.import_scene.gltf(filepath=str(PREP / "character/Athletic_man/Athletic_man.glb"))
    for obj in list(bpy.data.objects):
        if obj.type in {"CAMERA", "LIGHT"} or (obj.type == "MESH" and not obj.name.startswith("Athletic_man")):
            bpy.data.objects.remove(obj, do_unlink=True)
    armature = next(obj for obj in bpy.data.objects if obj.type == "ARMATURE")
    body = next(obj for obj in bpy.data.objects if obj.type == "MESH")
    shirt = body.copy()
    shirt.data = body.data.copy()
    shirt.name = "Athletic_shirt"
    bpy.context.collection.objects.link(shirt)
    mesh = bmesh.new()
    mesh.from_mesh(shirt.data)
    remove = []
    for face in mesh.faces:
        center = face.calc_center_median()
        if not (.82 <= center.z <= 1.33 and abs(center.x) < .28 and abs(center.y) < .31):
            remove.append(face)
    bmesh.ops.delete(mesh, geom=remove, context="FACES")
    mesh.to_mesh(shirt.data)
    mesh.free()
    fabric = bpy.data.materials.new("Shirt_navy")
    fabric.diffuse_color = (.045, .075, .105, 1.0)
    fabric.use_nodes = True
    fabric.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = fabric.diffuse_color
    fabric.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .94
    shirt.data.materials.clear()
    shirt.data.materials.append(fabric)
    for polygon in shirt.data.polygons:
        polygon.material_index = 0
    solidify = shirt.modifiers.new("Shirt thickness", "SOLIDIFY")
    solidify.thickness = .005
    solidify.offset = 1.0
    make_prone_clips(armature)
    for track in list(armature.animation_data.nla_tracks):
        if track.name not in KEEP:
            armature.animation_data.nla_tracks.remove(track)
    armature.animation_data.action = None
    for action in list(bpy.data.actions):
        if action.name not in KEEP:
            bpy.data.actions.remove(action, do_unlink=True)
    export("athletic_man.glb")
elif kind in {"smg", "rifle", "shotgun"}:
    source = {"smg": "submachine_gun.glb", "rifle": "military_rifle.glb",
              "shotgun": "combat_shotgun.glb"}[kind]
    bpy.ops.import_scene.gltf(filepath=str(PACK / source))
    scale = {"smg": .32, "rifle": .96, "shotgun": .96}[kind]
    shift = {"smg": .03, "rifle": .18, "shotgun": .18}[kind]
    for obj in bpy.data.objects:
        if obj.type == "MESH":
            obj.rotation_euler.z = math.pi / 2
            obj.scale = (scale, scale, scale)
            obj.location.x = shift
    # Measured on the side profiles of the three installed meshes in metres.
    # The old exports pointed along -Z in Godot. Rebase to +Z and to the grip.
    anchors = {
        "smg": {"Grip": (.03, .105, .075), "Support": (.03, .105, .065), "Muzzle": (.03, .158, -.16)},
        "rifle": {"Grip": (.18, .17, .15), "Support": (.18, .215, -.060), "Muzzle": (.18, .268, -.48)},
        "shotgun": {"Grip": (.18, .128, .045), "Support": (.18, .205, -.155), "Muzzle": (.18, .263, -.469)},
    }[kind]
    def blender_point(point):
        return Vector((point[0], -point[2], point[1]))
    bpy.context.view_layer.update()
    rebase = Matrix.Rotation(math.pi, 4, 'Z') @ Matrix.Translation(-blender_point(anchors["Grip"]))
    for obj in bpy.data.objects:
        if obj.type == "MESH":
            obj.matrix_world = rebase @ obj.matrix_world
            if kind == "shotgun":
                # The pack's telescoping stock was extended beyond this
                # character's arm span. Compress the stock behind the receiver.
                bpy.context.view_layer.update()
                inverse = obj.matrix_world.inverted()
                for vertex in obj.data.vertices:
                    point = obj.matrix_world @ vertex.co
                    if point.y > .12:
                        point.y = .12 + (point.y - .12) * .48
                        vertex.co = inverse @ point
    for name, point in anchors.items():
        marker = bpy.data.objects.new(name, None)
        marker.empty_display_size = .025
        bpy.context.collection.objects.link(marker)
        marker.location = rebase @ blender_point(point)
    export("held_%s.glb" % kind)
elif kind == "crate":
    bpy.ops.wm.open_mainfile(filepath=str(PREP / "crate/wooden_military_crate_4k.blend"))
    for obj in list(bpy.data.objects):
        if obj.type != "MESH": bpy.data.objects.remove(obj, do_unlink=True)
    for image in bpy.data.images:
        if image.source == "FILE" and image.size[0] > 1024:
            image.scale(1024, 1024)
    export("military_crate.glb")
else:
    raise SystemExit("Unknown asset: " + kind)
