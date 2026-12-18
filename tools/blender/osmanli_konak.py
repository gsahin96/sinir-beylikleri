"""Osmanlı Merkez Konak (1–3. aşama) .glb modellerini Blender 5.3+ ile üretir.

Referanslar:
  - assets/buildings/osmanli/konak_1.png (tek katlı taş subasman + sıvalı ev)
  - assets/buildings/osmanli/konak_2.png (iki katlı taş zemin + sağ cumbalı çatkılı kat)
  - assets/buildings/osmanli/konak_3.png (üç katlı avlulu, İznik çinili, çift cumbalı konak)

Çıktılar (gömülü PNG olmadan, paylaşımlı doku adlarıyla hafif .glb):
  - assets/models/osmanli/konak_1.glb
  - assets/models/osmanli/konak_2.glb
  - assets/models/osmanli/konak_3.glb

Özel Godot işaretçi düğümleri (GlbBuildingModel tarafından okunur):
  - Chimney_1, Chimney_2 (baca dumanı noktaları)
  - NightLight_1 (giriş önü gece ışığı noktası)

Çalıştırma:
  blender --background --python tools/blender/osmanli_konak.py
"""

import math
import os
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "models", "osmanli")


def srgb_to_linear(r: float, g: float, b: float) -> tuple[float, float, float]:
    def conv(c: float) -> float:
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return (conv(r), conv(g), conv(b))


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for col in list(bpy.data.collections):
        bpy.data.collections.remove(col)


def make_mat(
    name: str,
    srgb: tuple[float, float, float],
    roughness: float = 0.88,
    metallic: float = 0.0,
) -> bpy.types.Material:
    """Paylaşımlı doku bağlamaya hazır hafif Principled BSDF malzemesi (PNG gömmez)."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    lin = srgb_to_linear(*srgb)
    bsdf.inputs["Base Color"].default_value = (lin[0], lin[1], lin[2], 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.25
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def create_material_palette() -> dict[str, bpy.types.Material]:
    return {
        "stone": make_mat("StoneWall", (0.82, 0.74, 0.59), roughness=0.90),
        "cobble": make_mat("Cobble", (0.76, 0.70, 0.58), roughness=0.92),
        "plaster": make_mat("Plaster", (0.94, 0.90, 0.82), roughness=0.92),
        "timber": make_mat("Timber", (0.40, 0.27, 0.16), roughness=0.85),
        "iznik": make_mat("IznikTile", (0.18, 0.40, 0.68), roughness=0.42),
        "roof": make_mat("RoofTile", (0.73, 0.36, 0.22), roughness=0.84),
        "ridge": make_mat("RoofRidge", (0.62, 0.27, 0.15), roughness=0.82),
        "glass": make_mat("WindowGlass", (0.20, 0.27, 0.34), roughness=0.18, metallic=0.08),
        "iron": make_mat("DarkIron", (0.18, 0.19, 0.21), roughness=0.45, metallic=0.72),
        "lead": make_mat("LeadChimney", (0.50, 0.54, 0.58), roughness=0.52, metallic=0.45),
        "leaf": make_mat("CourtyardLeaf", (0.29, 0.48, 0.23), roughness=0.88),
        "berry": make_mat("CourtyardBerry", (0.74, 0.29, 0.18), roughness=0.75),
    }


def create_bmeshes(mat_palette: dict[str, bpy.types.Material]) -> dict[str, bmesh.types.BMesh]:
    return {key: bmesh.new() for key in mat_palette}


def new_mesh_obj(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def add_empty(name: str, loc: Vector) -> None:
    empty = bpy.data.objects.new(name, None)
    empty.empty_display_type = "PLAIN_AXES"
    empty.empty_display_size = 0.15
    empty.location = loc
    bpy.context.collection.objects.link(empty)


def copy_bm(src: bmesh.types.BMesh, dst: bmesh.types.BMesh) -> None:
    src_uv = src.loops.layers.uv.active
    dst_uv = dst.loops.layers.uv.verify()
    vmap = {v: dst.verts.new(v.co) for v in src.verts}
    for f in src.faces:
        try:
            nf = dst.faces.new([vmap[v] for v in f.verts])
        except ValueError:
            continue
        if src_uv is not None:
            for l_src, l_dst in zip(f.loops, nf.loops):
                l_dst[dst_uv].uv = l_src[src_uv].uv


def add_box(
    bm: bmesh.types.BMesh,
    center: Vector,
    size: Vector,
    bevel_amt: float = 0.0,
    uv_scale: float = 1.0,
    bevel_segs: int = 1,
) -> None:
    work = bmesh.new() if bevel_amt > 0.0 else bm
    res = bmesh.ops.create_cube(work, size=1.0)
    verts = res["verts"]
    for v in verts:
        v.co.x = v.co.x * size.x + center.x
        v.co.y = v.co.y * size.y + center.y
        v.co.z = v.co.z * size.z + center.z
    faces = list({f for v in verts for f in v.link_faces})
    if bevel_amt > 0.0:
        edges = list({e for f in faces for e in f.edges})
        bmesh.ops.bevel(
            work,
            geom=edges,
            offset=bevel_amt,
            segments=bevel_segs,
            profile=0.5,
            affect="EDGES",
            clamp_overlap=True,
        )
        faces = list(work.faces)
    uv_layer = work.loops.layers.uv.verify()
    for f in faces:
        if not f.is_valid:
            continue
        f.normal_update()
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * uv_scale, co.y * uv_scale
            elif ax >= ay:
                u, v = co.y * uv_scale, co.z * uv_scale
            else:
                u, v = co.x * uv_scale, co.z * uv_scale
            loop[uv_layer].uv = (u, v)
    if bevel_amt > 0.0:
        copy_bm(work, bm)
        work.free()


def add_oriented_box(
    bm: bmesh.types.BMesh,
    center: Vector,
    size: Vector,
    rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
    bevel_amt: float = 0.0,
    uv_scale: float = 1.0,
) -> None:
    tmp = bmesh.new()
    add_box(tmp, Vector((0, 0, 0)), size, bevel_amt=bevel_amt, uv_scale=uv_scale)
    rot_m = Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    bmesh.ops.transform(tmp, matrix=Matrix.Translation(center) @ rot_m, verts=tmp.verts)
    copy_bm(tmp, bm)
    tmp.free()


def add_pyramid_cap(
    bm: bmesh.types.BMesh,
    base_center: Vector,
    w: float,
    d: float,
    h: float,
    uv_scale: float = 1.0,
) -> None:
    hw, hd = w * 0.5, d * 0.5
    v0 = bm.verts.new(base_center + Vector((-hw, -hd, 0)))
    v1 = bm.verts.new(base_center + Vector((hw, -hd, 0)))
    v2 = bm.verts.new(base_center + Vector((hw, hd, 0)))
    v3 = bm.verts.new(base_center + Vector((-hw, hd, 0)))
    vt = bm.verts.new(base_center + Vector((0, 0, h)))
    uv_layer = bm.loops.layers.uv.verify()
    for pts in [(v3, v2, v1, v0), (v0, v1, vt), (v1, v2, vt), (v2, v3, vt), (v3, v0, vt)]:
        f = bm.faces.new(pts)
        for loop in f.loops:
            co = loop.vert.co
            loop[uv_layer].uv = ((co.x + co.y) * uv_scale, co.z * uv_scale)


def add_slope_quad(
    bm: bmesh.types.BMesh,
    p0: Vector,
    p1: Vector,
    p2: Vector,
    p3: Vector,
    u_scale: float = 0.95,
    v_scale: float = 0.95,
) -> None:
    pts = [p0, p1, p2] if (p2 - p3).length < 1e-5 else [p0, p1, p2, p3]
    verts = [bm.verts.new(p) for p in pts]
    f = bm.faces.new(verts)
    uv_layer = bm.loops.layers.uv.verify()
    eave_dir = (p1 - p0).normalized()
    up_dir = (p3 + p2) * 0.5 - (p0 + p1) * 0.5
    up_dir = (up_dir - eave_dir * up_dir.dot(eave_dir)).normalized()
    for loop in f.loops:
        rel = loop.vert.co - p0
        loop[uv_layer].uv = (rel.dot(eave_dir) * u_scale, rel.dot(up_dir) * v_scale)


def add_window(
    bm_timber: bmesh.types.BMesh,
    bm_glass: bmesh.types.BMesh,
    center: Vector,
    normal: Vector,
    w: float,
    h: float,
    panes_x: int = 2,
    panes_y: int = 2,
    shutters: bool = False,
) -> None:
    up = Vector((0, 0, 1))
    right = up.cross(normal).normalized()
    yaw = math.atan2(normal.y, normal.x)

    def place(bm: bmesh.types.BMesh, off_n: float, off_r: float, off_z: float, sx: float, sy: float, sz: float) -> None:
        pos = center + normal * off_n + right * off_r + up * off_z
        add_oriented_box(bm, pos, Vector((sx, sy, sz)), rot_euler=(0.0, 0.0, yaw), bevel_amt=0.0, uv_scale=1.5)

    frame_t = 0.032
    frame_d = 0.045
    place(bm_timber, 0.006, -(w * 0.5 - frame_t * 0.5), 0.0, frame_d, frame_t, h)
    place(bm_timber, 0.006, (w * 0.5 - frame_t * 0.5), 0.0, frame_d, frame_t, h)
    place(bm_timber, 0.006, 0.0, (h * 0.5 - frame_t * 0.5), frame_d, w, frame_t)
    place(bm_timber, 0.012, 0.0, -(h * 0.5 - frame_t * 0.5), frame_d + 0.015, w + 0.03, frame_t)
    bar_t = 0.016
    for i in range(1, panes_x):
        ry = -w * 0.5 + w * (i / panes_x)
        place(bm_timber, 0.004, ry, 0.0, 0.025, bar_t, h - frame_t)
    for j in range(1, panes_y):
        rz = -h * 0.5 + h * (j / panes_y)
        place(bm_timber, 0.004, 0.0, rz, 0.025, w - frame_t, bar_t)
    place(bm_glass, -0.004, 0.0, 0.0, 0.015, w - frame_t * 1.4, h - frame_t * 1.4)

    if shutters:
        sh_w = w * 0.44
        for sgn in (-1.0, 1.0):
            sr = sgn * (w * 0.5 + sh_w * 0.5 + 0.015)
            place(bm_timber, 0.012, sr, 0.0, 0.026, sh_w, h - 0.01)
            # Ahşap kepenk çıtaları (yatay kuşaklar)
            for kz in (-h * 0.28, h * 0.28):
                place(bm_timber, 0.020, sr, kz, 0.018, sh_w + 0.01, 0.024)


def add_stone_window(
    bm_stone: bmesh.types.BMesh,
    bm_iron: bmesh.types.BMesh,
    bm_glass: bmesh.types.BMesh,
    center: Vector,
    normal: Vector,
    w: float = 0.24,
    h: float = 0.34,
) -> None:
    up = Vector((0, 0, 1))
    right = up.cross(normal).normalized()
    yaw = math.atan2(normal.y, normal.x)

    def place(bm: bmesh.types.BMesh, off_n: float, off_r: float, off_z: float, sx: float, sy: float, sz: float) -> None:
        pos = center + normal * off_n + right * off_r + up * off_z
        add_oriented_box(bm, pos, Vector((sx, sy, sz)), rot_euler=(0.0, 0.0, yaw), bevel_amt=0.0, uv_scale=0.9)

    place(bm_stone, 0.015, 0.0, -(h * 0.5 + 0.025), 0.07, w + 0.12, 0.05)
    place(bm_stone, 0.012, 0.0, (h * 0.5 + 0.03), 0.06, w + 0.10, 0.06)
    place(bm_stone, 0.006, -(w * 0.5 + 0.02), 0.0, 0.04, 0.04, h)
    place(bm_stone, 0.006, (w * 0.5 + 0.02), 0.0, 0.04, 0.04, h)
    place(bm_glass, -0.002, 0.0, 0.0, 0.02, w, h)
    for rx in (-0.055, 0.055):
        place(bm_iron, 0.012, rx, 0.0, 0.012, 0.012, h)
    place(bm_iron, 0.012, 0.0, 0.0, 0.012, w, 0.012)


def add_arched_stone_door(
    bm_stone: bmesh.types.BMesh,
    bm_timber: bmesh.types.BMesh,
    bm_iron: bmesh.types.BMesh,
    face_x: float,
    door_y: float,
    z0: float,
    door_w: float = 0.46,
    door_h: float = 0.62,
) -> None:
    arch_r = door_w * 0.5 + 0.06
    arch_cz = z0 + door_h
    add_box(bm_stone, Vector((face_x + 0.025, door_y - door_w * 0.5 - 0.045, z0 + door_h * 0.5)), Vector((0.08, 0.09, door_h)), bevel_amt=0.01, uv_scale=0.9)
    add_box(bm_stone, Vector((face_x + 0.025, door_y + door_w * 0.5 + 0.045, z0 + door_h * 0.5)), Vector((0.08, 0.09, door_h)), bevel_amt=0.01, uv_scale=0.9)
    n_vous = 9
    for i in range(n_vous):
        ang = math.pi * ((i + 0.5) / n_vous)
        vy = door_y + math.cos(ang) * arch_r
        vz = arch_cz + math.sin(ang) * arch_r
        add_oriented_box(
            bm_stone,
            Vector((face_x + 0.028, vy, vz)),
            Vector((0.085, 0.11, 0.12)),
            rot_euler=(ang - math.pi * 0.5, 0.0, 0.0),
            bevel_amt=0.008,
            uv_scale=0.9,
        )
    add_box(bm_timber, Vector((face_x + 0.005, door_y, z0 + door_h * 0.5)), Vector((0.03, door_w, door_h)), bevel_amt=0.004, uv_scale=1.5)
    for i in range(5):
        ang = math.pi * ((i + 0.5) / 5.0)
        r_in = arch_r - 0.07
        add_oriented_box(
            bm_timber,
            Vector((face_x + 0.004, door_y + math.cos(ang) * r_in * 0.5, arch_cz + math.sin(ang) * r_in * 0.5)),
            Vector((0.028, r_in * 1.15, r_in * 1.05)),
            rot_euler=(ang, 0.0, 0.0),
            uv_scale=1.5,
        )
    add_box(bm_iron, Vector((face_x + 0.022, door_y, z0 + door_h * 0.55)), Vector((0.012, 0.014, door_h * 0.95)))
    add_box(bm_iron, Vector((face_x + 0.026, door_y - 0.06, z0 + 0.40)), Vector((0.018, 0.042, 0.045)), bevel_amt=0.004)
    add_box(bm_iron, Vector((face_x + 0.026, door_y + 0.06, z0 + 0.40)), Vector((0.018, 0.042, 0.045)), bevel_amt=0.004)


def add_corner_quoins(
    bm_stone: bmesh.types.BMesh,
    cx: float,
    cy: float,
    w: float,
    d: float,
    z0: float,
    h: float,
) -> None:
    rows = max(4, int(h / 0.21))
    step_z = h / rows
    for sx in (-1, 1):
        for sy in (-1, 1):
            for row in range(rows):
                rz = z0 + (row + 0.5) * step_z
                qw = 0.26 if row % 2 == 0 else 0.18
                qd = 0.18 if row % 2 == 0 else 0.26
                px = cx + sx * (w * 0.5 - qw * 0.5 + 0.018)
                py = cy + sy * (d * 0.5 - qd * 0.5 + 0.018)
                add_box(bm_stone, Vector((px, py, rz)), Vector((qw, qd, step_z * 0.88)), bevel_amt=0.0, uv_scale=0.58)


def add_corbel(
    bm_timber: bmesh.types.BMesh,
    top_attach: Vector,
    normal: Vector,
    width: float = 0.055,
    reach: float = 0.28,
    drop: float = 0.34,
) -> None:
    up = Vector((0, 0, 1))
    right = up.cross(normal).normalized()
    pts_2d = [
        (0.0, 0.0),
        (reach, 0.0),
        (reach, -0.055),
        (reach * 0.62, -drop * 0.26),
        (reach * 0.30, -drop * 0.58),
        (0.06, -drop * 0.88),
        (0.0, -drop),
    ]
    hw = width * 0.5
    v_left = [bm_timber.verts.new(top_attach + normal * p[0] + up * p[1] - right * hw) for p in pts_2d]
    v_right = [bm_timber.verts.new(top_attach + normal * p[0] + up * p[1] + right * hw) for p in pts_2d]
    uv_layer = bm_timber.loops.layers.uv.verify()
    f1 = bm_timber.faces.new(v_left)
    f2 = bm_timber.faces.new(list(reversed(v_right)))
    side_faces = [f1, f2]
    n = len(pts_2d)
    for i in range(n):
        j = (i + 1) % n
        side_faces.append(bm_timber.faces.new([v_left[i], v_left[j], v_right[j], v_right[i]]))
    for f in side_faces:
        for loop in f.loops:
            co = loop.vert.co
            loop[uv_layer].uv = ((co.x + co.y) * 1.4, co.z * 1.4)


def add_bush(bm_leaf: bmesh.types.BMesh, bm_berry: bmesh.types.BMesh, center: Vector, radii: Vector, seed: int) -> None:
    rng_b = (seed * 9301 + 49297) % 233280
    for i, off in enumerate([
        Vector((0.0, 0.0, 0.0)),
        Vector((radii.x * 0.45, radii.y * 0.25, -radii.z * 0.15)),
        Vector((-radii.x * 0.42, -radii.y * 0.20, -radii.z * 0.12)),
        Vector((0.05, -radii.y * 0.38, -radii.z * 0.22)),
    ]):
        scale = 1.0 if i == 0 else 0.72
        tmp = bmesh.new()
        bmesh.ops.create_icosphere(tmp, subdivisions=1, radius=1.0)
        for v in tmp.verts:
            jitter = 0.88 + 0.24 * (((int((v.co.x * 13 + v.co.y * 7 + i + rng_b) * 100) % 100)) / 100.0)
            v.co.x = v.co.x * radii.x * scale * jitter + center.x + off.x
            v.co.y = v.co.y * radii.y * scale * jitter + center.y + off.y
            v.co.z = max(center.z - radii.z * 0.4, v.co.z * radii.z * scale * jitter + center.z + off.z)
        copy_bm(tmp, bm_leaf)
        tmp.free()
    # Küçük çiçek/meyve vurguları (konak_3.png'deki avlu çalısı gibi)
    for j, b_off in enumerate([(0.06, -0.05, 0.08), (-0.05, 0.06, 0.06), (0.01, 0.02, 0.10)]):
        tmp = bmesh.new()
        bmesh.ops.create_icosphere(tmp, subdivisions=1, radius=0.024)
        for v in tmp.verts:
            v.co += center + Vector((b_off[0] + (j % 2) * 0.02, b_off[1], b_off[2]))
        copy_bm(tmp, bm_berry)
        tmp.free()


def add_cap_beam(bm_ridge: bmesh.types.BMesh, a: Vector, b: Vector, width: float = 0.075, height: float = 0.065) -> None:
    dv = b - a
    length = dv.length
    if length < 0.01:
        return
    mid = (a + b) * 0.5 + Vector((0, 0, height * 0.25))
    yaw = math.atan2(dv.y, dv.x)
    horiz = math.hypot(dv.x, dv.y)
    pitch = -math.atan2(dv.z, horiz)
    tmp = bmesh.new()
    add_box(tmp, Vector((0, 0, 0)), Vector((length + 0.04, width, height)), bevel_amt=0.0, uv_scale=1.0)
    rot_m = Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(pitch, 4, "Y")
    bmesh.ops.transform(tmp, matrix=Matrix.Translation(mid) @ rot_m, verts=tmp.verts)
    copy_bm(tmp, bm_ridge)
    tmp.free()


def build_roof_solid_hip(
    bm_roof: bmesh.types.BMesh,
    bm_ridge: bmesh.types.BMesh,
    bm_timber: bmesh.types.BMesh,
    cx: float,
    cy: float,
    w: float,
    d: float,
    z_eave: float,
    z_ridge: float,
    ridge_len: float = 0.44,
) -> None:
    hw, hd = w * 0.5, d * 0.5
    hr = ridge_len * 0.5
    c00 = Vector((cx - hw, cy - hd, z_eave))
    c10 = Vector((cx + hw, cy - hd, z_eave))
    c11 = Vector((cx + hw, cy + hd, z_eave))
    c01 = Vector((cx - hw, cy + hd, z_eave))
    r0 = Vector((cx, cy - hr, z_ridge))
    r1 = Vector((cx, cy + hr, z_ridge))

    add_slope_quad(bm_roof, c00, c10, r0, r0, 0.95, 0.95)
    add_slope_quad(bm_roof, c10, c11, r1, r0, 0.95, 0.95)
    add_slope_quad(bm_roof, c11, c01, r1, r1, 0.95, 0.95)
    add_slope_quad(bm_roof, c01, c00, r0, r1, 0.95, 0.95)

    eave_h = 0.075
    add_box(bm_timber, Vector((cx, cy, z_eave - eave_h * 0.5)), Vector((w + 0.02, d + 0.02, eave_h)), uv_scale=1.2)
    for rx in [cx - hw + 0.25 + i * 0.44 for i in range(int((w - 0.3) / 0.44) + 1)]:
        add_box(bm_timber, Vector((rx, cy - hd + 0.05, z_eave - eave_h - 0.02)), Vector((0.045, 0.14, 0.045)), uv_scale=1.5)
        add_box(bm_timber, Vector((rx, cy + hd - 0.05, z_eave - eave_h - 0.02)), Vector((0.045, 0.14, 0.045)), uv_scale=1.5)
    for ry in [cy - hd + 0.25 + i * 0.44 for i in range(int((d - 0.3) / 0.44) + 1)]:
        add_box(bm_timber, Vector((cx + hw - 0.05, ry, z_eave - eave_h - 0.02)), Vector((0.14, 0.045, 0.045)), uv_scale=1.5)
        add_box(bm_timber, Vector((cx - hw + 0.05, ry, z_eave - eave_h - 0.02)), Vector((0.14, 0.045, 0.045)), uv_scale=1.5)

    add_cap_beam(bm_ridge, r0, r1, 0.09, 0.08)
    add_cap_beam(bm_ridge, c00, r0)
    add_cap_beam(bm_ridge, c10, r0)
    add_cap_beam(bm_ridge, c11, r1)
    add_cap_beam(bm_ridge, c01, r1)


def add_cumba_gable_roof(
    bm_roof: bmesh.types.BMesh,
    bm_ridge: bmesh.types.BMesh,
    bm_timber: bmesh.types.BMesh,
    bm_plaster: bmesh.types.BMesh,
    front_center: Vector,
    normal: Vector,
    width: float,
    depth_into_main: float,
    z_eave: float,
    ridge_height: float,
) -> None:
    up = Vector((0, 0, 1))
    right = up.cross(normal).normalized()
    hw = width * 0.5
    eave_overhang = 0.16

    def pt(n_val: float, r_val: float, z_val: float) -> Vector:
        return Vector((front_center.x, front_center.y, 0.0)) + normal * n_val + right * r_val + Vector((0, 0, z_val))

    f_l = pt(eave_overhang, -(hw + eave_overhang), z_eave)
    f_r = pt(eave_overhang, (hw + eave_overhang), z_eave)
    f_top = pt(eave_overhang, 0.0, z_eave + ridge_height)

    b_l = pt(-depth_into_main, -(hw + eave_overhang), z_eave)
    b_r = pt(-depth_into_main, (hw + eave_overhang), z_eave)
    b_top = pt(-depth_into_main - 0.15, 0.0, z_eave + ridge_height)

    add_slope_quad(bm_roof, f_l, b_l, b_top, f_top, 0.95, 0.95)
    add_slope_quad(bm_roof, b_r, f_r, f_top, b_top, 0.95, 0.95)

    dv = b_top - f_top
    yaw = math.atan2(dv.y, dv.x)
    tmp = bmesh.new()
    add_box(tmp, Vector((0, 0, 0)), Vector((dv.length + 0.04, 0.075, 0.065)), uv_scale=1.0)
    bmesh.ops.transform(tmp, matrix=Matrix.Translation((f_top + b_top) * 0.5 + Vector((0, 0, 0.015))) @ Matrix.Rotation(yaw, 4, "Z"), verts=tmp.verts)
    copy_bm(tmp, bm_ridge)
    tmp.free()

    yaw_n = math.atan2(normal.y, normal.x)
    add_oriented_box(
        bm_timber,
        pt(eave_overhang * 0.5 - 0.15, 0.0, z_eave - 0.025),
        Vector((eave_overhang + 0.35, width + eave_overhang * 2.0, 0.05)),
        rot_euler=(0, 0, yaw_n),
        uv_scale=1.2,
    )

    g_l = pt(0.0, -hw, z_eave)
    g_r = pt(0.0, hw, z_eave)
    g_t = pt(0.0, 0.0, z_eave + ridge_height - 0.03)
    g_back_off = -normal * 0.10
    vl, vr, vt = bm_plaster.verts.new(g_l), bm_plaster.verts.new(g_r), bm_plaster.verts.new(g_t)
    vl2, vr2, vt2 = bm_plaster.verts.new(g_l + g_back_off), bm_plaster.verts.new(g_r + g_back_off), bm_plaster.verts.new(g_t + g_back_off)
    uv_layer = bm_plaster.loops.layers.uv.verify()
    for pts in [(vl, vr, vt), (vr2, vl2, vt2), (vl, vl2, vr2, vr)]:
        f = bm_plaster.faces.new(pts)
        for loop in f.loops:
            loop[uv_layer].uv = ((loop.vert.co.x + loop.vert.co.y) * 0.8, loop.vert.co.z * 0.8)

    for end_pt in (f_l, f_r):
        seg = f_top - end_pt
        yaw_b = math.atan2(seg.y, seg.x)
        horiz = math.hypot(seg.x, seg.y)
        pitch = -math.atan2(seg.z, horiz)
        tbm = bmesh.new()
        add_box(tbm, Vector((0, 0, 0)), Vector((seg.length + 0.05, 0.055, 0.065)), bevel_amt=0.008, uv_scale=1.2)
        bmesh.ops.transform(
            tbm,
            matrix=Matrix.Translation((f_top + end_pt) * 0.5 - Vector((0, 0, 0.02))) @ Matrix.Rotation(yaw_b, 4, "Z") @ Matrix.Rotation(pitch, 4, "Y"),
            verts=tbm.verts,
        )
        copy_bm(tbm, bm_timber)
        tbm.free()

    add_oriented_box(bm_timber, pt(0.02, 0.0, z_eave), Vector((0.08, width + 0.06, 0.065)), rot_euler=(0, 0, yaw_n), bevel_amt=0.006, uv_scale=1.4)
    add_oriented_box(bm_timber, pt(0.015, 0.0, z_eave + ridge_height * 0.45), Vector((0.05, 0.055, ridge_height * 0.85)), rot_euler=(0, 0, yaw_n), bevel_amt=0.004, uv_scale=1.4)


def add_vented_chimney(
    bm_shaft: bmesh.types.BMesh,
    bm_dark: bmesh.types.BMesh,
    bm_cap: bmesh.types.BMesh,
    pos: Vector,
    base_z: float,
    top_z: float,
    name: str,
    width: float = 0.24,
    cap_style: str = "pyramid",
) -> None:
    h = top_z - base_z
    add_box(bm_shaft, Vector((pos.x, pos.y, base_z + h * 0.5)), Vector((width, width, h)), bevel_amt=0.01, uv_scale=1.0)
    add_box(bm_shaft, Vector((pos.x, pos.y, top_z + 0.025)), Vector((width + 0.06, width + 0.06, 0.05)), bevel_amt=0.008, uv_scale=1.0)
    add_box(bm_dark, Vector((pos.x, pos.y, top_z + 0.11)), Vector((width * 0.66, width * 0.66, 0.13)), uv_scale=1.0)
    off = width * 0.39
    for sx in (-off, off):
        for sy in (-off, off):
            add_box(bm_shaft, Vector((pos.x + sx, pos.y + sy, top_z + 0.115)), Vector((0.052, 0.052, 0.14)), bevel_amt=0.004, uv_scale=1.0)
    add_box(bm_shaft, Vector((pos.x, pos.y, top_z + 0.20)), Vector((width + 0.06, width + 0.06, 0.04)), bevel_amt=0.006, uv_scale=1.0)
    if cap_style == "saddle":
        cw, cd, ch = width + 0.14, width + 0.12, 0.12
        hw, hd = cw * 0.5, cd * 0.5
        cz = top_z + 0.22
        l0 = Vector((pos.x - hw, pos.y - hd, cz))
        l1 = Vector((pos.x - hw, pos.y + hd, cz))
        r0 = Vector((pos.x + hw, pos.y - hd, cz))
        r1 = Vector((pos.x + hw, pos.y + hd, cz))
        t0 = Vector((pos.x, pos.y - hd, cz + ch))
        t1 = Vector((pos.x, pos.y + hd, cz + ch))
        add_slope_quad(bm_cap, l1, l0, t0, t1, 1.5, 1.5)
        add_slope_quad(bm_cap, r0, r1, t1, t0, 1.5, 1.5)
        add_cap_beam(bm_cap, t0, t1, 0.05, 0.04)
    else:
        add_pyramid_cap(bm_cap, Vector((pos.x, pos.y, top_z + 0.22)), width + 0.07, width + 0.07, 0.14, uv_scale=1.0)

    add_empty(name, Vector((pos.x, pos.y, top_z + 0.14)))


def bake_vertex_ao(objs: list[bpy.types.Object], samples: int = 12) -> None:
    """Godot SSAO ile çift karartma yapmayacak yumuşak köşe AO'su (0.90 .. 1.0)."""
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    dirs = []
    golden = math.pi * (3.0 - math.sqrt(5.0))
    for i in range(samples):
        z = (i + 0.5) / samples
        r = math.sqrt(max(0.0, 1.0 - z * z))
        theta = golden * i
        dirs.append(Vector((math.cos(theta) * r, math.sin(theta) * r, z)))

    scene = bpy.context.scene
    for obj in objs:
        if obj.type != "MESH":
            continue
        mesh = obj.data
        mat_w = obj.matrix_world
        rot_w = mat_w.to_3x3()
        v_ao = [1.0] * len(mesh.vertices)

        for idx, v in enumerate(mesh.vertices):
            wp = mat_w @ v.co
            wn = (rot_w @ v.normal).normalized()
            if wn.length < 1e-4:
                wn = Vector((0, 0, 1))
            up = Vector((0, 0, 1)) if abs(wn.z) < 0.92 else Vector((1, 0, 0))
            tx = up.cross(wn).normalized()
            ty = wn.cross(tx).normalized()

            hits = 0
            for d_local in dirs:
                ray_dir = (tx * d_local.x + ty * d_local.y + wn * d_local.z).normalized()
                origin = wp + wn * 0.015 + ray_dir * 0.01
                hit, loc, _hn, _fi, _ho, _hm = scene.ray_cast(deps, origin, ray_dir, distance=0.80)
                if hit and (loc - wp).length < 0.80:
                    hits += 1
            raw = 1.0 - (hits / samples)
            v_ao[idx] = 0.90 + 0.10 * (raw ** 0.75)

        attr = mesh.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
        for poly in mesh.polygons:
            for li in poly.loop_indices:
                vi = mesh.loops[li].vertex_index
                c = v_ao[vi]
                attr.data[li].color = (c, c, c, 1.0)
        mesh.color_attributes.active_color = attr


def finalize_and_export(bm_map: dict[str, bmesh.types.BMesh], mats: dict[str, bpy.types.Material], glb_path: str) -> None:
    part_names = {
        "stone": "StoneWork",
        "cobble": "CourtyardPaving",
        "plaster": "PlasterWalls",
        "timber": "TimberFraming",
        "iznik": "IznikTileBand",
        "roof": "BarrelRoof",
        "ridge": "RoofRidges",
        "glass": "WindowGlass",
        "iron": "DarkIron",
        "lead": "LeadParts",
        "leaf": "CourtyardGreenery",
        "berry": "CourtyardBlossoms",
    }
    objs = []
    for key, bm in bm_map.items():
        if len(bm.faces) > 0:
            objs.append(new_mesh_obj(part_names[key], bm, mats[key]))
        else:
            bm.free()

    bake_vertex_ao(objs, samples=12)

    tri_total = 0
    min_co = Vector((999, 999, 999))
    max_co = Vector((-999, -999, -999))
    for o in objs:
        for p in o.data.polygons:
            tri_total += max(1, len(p.vertices) - 2)
        for v in o.data.vertices:
            wc = o.matrix_world @ v.co
            min_co.x = min(min_co.x, wc.x)
            min_co.y = min(min_co.y, wc.y)
            min_co.z = min(min_co.z, wc.z)
            max_co.x = max(max_co.x, wc.x)
            max_co.y = max(max_co.y, wc.y)
            max_co.z = max(max_co.z, wc.z)

    os.makedirs(os.path.dirname(glb_path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_tangents=True,
        export_materials="EXPORT",
        export_apply=True,
        export_vertex_color="ACTIVE",
        export_image_format="NONE",
        export_lights=False,
        export_cameras=False,
    )
    size_kb = os.path.getsize(glb_path) / 1024.0
    print(
        f"EXPORTED {os.path.basename(glb_path)} | {size_kb:.1f} KB | "
        f"Tris={tri_total} | Size={max_co.x - min_co.x:.2f}x{max_co.y - min_co.y:.2f}x{max_co.z - min_co.z:.2f} m"
    )


# ---------------------------------------------------------------------------
# AŞAMA 1 — konak_1.png (tek katlı taş subasman + sıvalı Osmanlı evi)
# ---------------------------------------------------------------------------
def build_konak_1(glb_path: str) -> None:
    clear_scene()
    mats = create_material_palette()
    bm = create_bmeshes(mats)

    cx, cy = -0.10, 0.0
    w, d = 2.16, 2.52
    h_plinth = 0.34
    h_wall = 1.24

    # Taş subasman (duvarlardan hafif dışarı taşar) + üst taş pahı
    add_box(bm["stone"], Vector((cx, cy, h_plinth * 0.5)), Vector((w + 0.08, d + 0.08, h_plinth)), bevel_amt=0.01, uv_scale=0.62)
    add_box(bm["stone"], Vector((cx, cy, h_plinth + 0.02)), Vector((w + 0.11, d + 0.11, 0.04)), bevel_amt=0.008, uv_scale=0.62)

    # Sıvalı gövde
    z_wall = h_plinth + 0.02
    add_box(bm["plaster"], Vector((cx, cy, z_wall + h_wall * 0.5)), Vector((w, d, h_wall)), bevel_amt=0.0, uv_scale=0.65)

    # Köşe ahşap dikmeler ve saçak kuşağı
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_box(
                bm["timber"],
                Vector((cx + sx * (w * 0.5 - 0.01), cy + sy * (d * 0.5 - 0.01), z_wall + h_wall * 0.5)),
                Vector((0.085, 0.085, h_wall)),
                uv_scale=1.4,
            )
    add_box(bm["timber"], Vector((cx, cy, z_wall + h_wall - 0.03)), Vector((w + 0.04, d + 0.04, 0.06)), uv_scale=1.4)

    # +X (ön-sağ) cephesi: solda giriş kapısı + 2 taş basamak, sağda kepenkli pencere
    face_x = cx + w * 0.5
    door_y = cy - 0.42
    door_w, door_h = 0.48, 0.98
    # Kapı kasası & lentosu
    add_box(bm["timber"], Vector((face_x + 0.018, door_y - door_w * 0.5 - 0.035, 0.24 + door_h * 0.5)), Vector((0.075, 0.07, door_h)), uv_scale=1.4)
    add_box(bm["timber"], Vector((face_x + 0.018, door_y + door_w * 0.5 + 0.035, 0.24 + door_h * 0.5)), Vector((0.075, 0.07, door_h)), uv_scale=1.4)
    add_box(bm["timber"], Vector((face_x + 0.022, door_y, 0.24 + door_h + 0.04)), Vector((0.09, door_w + 0.16, 0.08)), uv_scale=1.4)
    # Ahşap kapı kanadı + demir halka
    add_box(bm["timber"], Vector((face_x + 0.002, door_y, 0.24 + door_h * 0.5)), Vector((0.035, door_w, door_h)), uv_scale=1.5)
    add_box(bm["iron"], Vector((face_x + 0.022, door_y + 0.12, 0.72)), Vector((0.018, 0.042, 0.045)))
    # Kapı önü 2 kesme taş basamak
    add_box(bm["stone"], Vector((face_x + 0.17, door_y, 0.12)), Vector((0.28, 0.64, 0.24)), bevel_amt=0.01, uv_scale=0.65)
    add_box(bm["stone"], Vector((face_x + 0.35, door_y, 0.06)), Vector((0.20, 0.66, 0.12)), bevel_amt=0.01, uv_scale=0.65)

    win_z = z_wall + 0.74
    add_window(bm["timber"], bm["glass"], Vector((face_x, cy + 0.52, win_z)), Vector((1, 0, 0)), 0.36, 0.48, 2, 2, shutters=True)
    # -Y (ön-sol) cephesi: ortada kepenkli pencere
    add_window(bm["timber"], bm["glass"], Vector((cx, cy - d * 0.5, win_z)), Vector((0, -1, 0)), 0.38, 0.48, 2, 2, shutters=True)
    # Arka yüzler (-X, +Y): döndürmede çıplak kalmasın
    add_window(bm["timber"], bm["glass"], Vector((cx - w * 0.5, cy, win_z)), Vector((-1, 0, 0)), 0.36, 0.48, 2, 2, shutters=True)
    add_window(bm["timber"], bm["glass"], Vector((cx, cy + d * 0.5, win_z)), Vector((0, 1, 0)), 0.36, 0.48, 2, 2, shutters=True)

    # Kırma kiremit çatı
    z_roof = z_wall + h_wall
    build_roof_solid_hip(bm["roof"], bm["ridge"], bm["timber"], cx, cy, w + 0.54, d + 0.54, z_eave=z_roof + 0.02, z_ridge=z_roof + 0.96, ridge_len=0.42)

    # Sıvalı gövdeli, menfezli ve şapkalı baca (sol-arka eğimde)
    add_vented_chimney(bm["plaster"], bm["iron"], bm["ridge"], Vector((cx - 0.52, cy + 0.22, 0.0)), base_z=z_roof + 0.34, top_z=z_roof + 1.05, name="Chimney_1", width=0.26, cap_style="pyramid")

    # Giriş önü gece ışığı
    add_empty("NightLight_1", Vector((face_x + 0.38, door_y, 0.92)))

    finalize_and_export(bm, mats, glb_path)


# ---------------------------------------------------------------------------
# AŞAMA 2 — konak_2.png (iki katlı taş zemin + sağ cumbalı çatkılı üst kat)
# ---------------------------------------------------------------------------
def add_hipped_cumba_wing_roof(
    bm_roof: bmesh.types.BMesh,
    bm_ridge: bmesh.types.BMesh,
    bm_timber: bmesh.types.BMesh,
    x_inner: float,
    x_outer: float,
    cumba_y0: float,
    cumba_y1: float,
    z_eave: float,
    z_wing_ridge: float,
) -> None:
    """konak_2.png'deki gibi sağ yarıdan taşan cumba için L-kesişimli kırma çatı kanadı."""
    ym = (cumba_y0 + cumba_y1) * 0.5
    overhang = 0.24
    y0 = cumba_y0 - overhang
    y1 = cumba_y1 + overhang
    xo = x_outer + overhang
    hip_inset = (y1 - y0) * 0.45
    x_hip = xo - hip_inset

    f_l = Vector((xo, y0, z_eave))
    f_r = Vector((xo, y1, z_eave))
    b_l = Vector((x_inner, y0, z_eave))
    b_r = Vector((x_inner, y1, z_eave))
    t_f = Vector((x_hip, ym, z_wing_ridge))
    t_b = Vector((x_inner, ym, z_wing_ridge))

    # Ön kırma üçgeni (+X), sol eğim (-Y), sağ eğim (+Y)
    add_slope_quad(bm_roof, f_l, f_r, t_f, t_f, 0.95, 0.95)
    add_slope_quad(bm_roof, b_l, f_l, t_f, t_b, 0.95, 0.95)
    add_slope_quad(bm_roof, f_r, b_r, t_b, t_f, 0.95, 0.95)

    add_cap_beam(bm_ridge, t_f, t_b, 0.085, 0.07)
    add_cap_beam(bm_ridge, f_l, t_f)
    add_cap_beam(bm_ridge, f_r, t_f)

    # Saçak altı ahşap alınlık
    add_box(
        bm_timber,
        Vector(((xo + x_inner) * 0.5, ym, z_eave - 0.0375)),
        Vector((xo - x_inner, y1 - y0, 0.075)),
        uv_scale=1.2,
    )


def build_konak_2(glb_path: str) -> None:
    clear_scene()
    mats = create_material_palette()
    bm = create_bmeshes(mats)

    cx, cy = -0.18, 0.0
    w0, d0, h0 = 2.34, 2.74, 1.44

    # 1. Zemin kat: kesme taş + dişli köşe taşları + kemerli çift kanat kapı
    add_box(bm["stone"], Vector((cx, cy, 0.03)), Vector((w0 + 0.08, d0 + 0.08, 0.06)), uv_scale=0.58)
    add_box(bm["stone"], Vector((cx, cy, 0.06 + h0 * 0.5)), Vector((w0, d0, h0)), bevel_amt=0.01, uv_scale=0.58)
    add_corner_quoins(bm["stone"], cx, cy, w0, d0, 0.06, h0)

    face_x = cx + w0 * 0.5
    door_y = cy - 0.08
    add_arched_stone_door(bm["stone"], bm["timber"], bm["iron"], face_x, door_y, 0.06, door_w=0.46, door_h=0.62)

    gw_z = 0.06 + 0.58
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((face_x, cy - 0.84, gw_z)), Vector((1, 0, 0)), 0.24, 0.34)
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((face_x, cy + 0.72, gw_z)), Vector((1, 0, 0)), 0.24, 0.34)
    # Arka taş cephelerde de küçük pencereler
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((cx - w0 * 0.5, cy - 0.55, gw_z)), Vector((-1, 0, 0)), 0.24, 0.34)
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((cx - w0 * 0.5, cy + 0.55, gw_z)), Vector((-1, 0, 0)), 0.24, 0.34)
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((cx, cy + d0 * 0.5, gw_z)), Vector((0, 1, 0)), 0.24, 0.34)

    # 2. Çıkmalı 2. kat + eliböğründe payandalar
    z1 = 0.06 + h0
    w1, d1, h1 = 2.74, 3.16, 1.24
    add_box(bm["timber"], Vector((cx, cy, z1 + 0.04)), Vector((w1 + 0.04, d1 + 0.04, 0.08)), uv_scale=1.3)
    z1_wall = z1 + 0.08
    add_box(bm["plaster"], Vector((cx, cy, z1_wall + h1 * 0.5)), Vector((w1, d1, h1)), uv_scale=0.65)

    # Yatay ahşap kuşaklar ve dikey hımış çerçeveler
    t = 0.058
    add_box(bm["timber"], Vector((cx, cy, z1_wall + 0.028)), Vector((w1 + 0.03, d1 + 0.03, 0.055)), uv_scale=1.4)
    add_box(bm["timber"], Vector((cx, cy, z1_wall + 0.28)), Vector((w1 + 0.025, d1 + 0.025, 0.045)), uv_scale=1.4)
    add_box(bm["timber"], Vector((cx, cy, z1_wall + h1 - 0.028)), Vector((w1 + 0.03, d1 + 0.03, 0.055)), uv_scale=1.4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_box(bm["timber"], Vector((cx + sx * (w1 * 0.5 - 0.01), cy + sy * (d1 * 0.5 - 0.01), z1_wall + h1 * 0.5)), Vector((0.075, 0.075, h1)), uv_scale=1.4)

    # -Y (ön-sol) yüzü: 3 eşit pencere aralığı (konak_2.png)
    for px in (-0.82, -0.26, 0.26, 0.82):
        for sy in (-1, 1):
            add_box(bm["timber"], Vector((cx + px, cy + sy * d1 * 0.5, z1_wall + h1 * 0.5)), Vector((t, 0.04, h1)), uv_scale=1.4)
    # Altına 4 eliböğründe
    for bx in (-0.98, -0.34, 0.34, 0.98):
        add_corbel(bm["timber"], Vector((cx + bx, cy - d0 * 0.5, z1)), Vector((0, -1, 0)), width=0.055, reach=0.22, drop=0.34)
        add_corbel(bm["timber"], Vector((cx + bx, cy + d0 * 0.5, z1)), Vector((0, 1, 0)), width=0.055, reach=0.22, drop=0.34)
    for py in (-0.95, 0.0, 0.95):
        add_box(bm["timber"], Vector((cx - w1 * 0.5, cy + py, z1_wall + h1 * 0.5)), Vector((0.04, t, h1)), uv_scale=1.4)
        add_corbel(bm["timber"], Vector((cx - w0 * 0.5, cy + py, z1)), Vector((-1, 0, 0)), width=0.055, reach=0.22, drop=0.34)

    # +X yüzünün sol bölümü + taşan Sağ Cumba
    # Sağ cumba: y ∈ [cy + 0.06, cy + d1*0.5], +X'e ek +0.36m çıkar
    c_proj = 0.36
    c_y0 = cy + 0.06
    c_y1 = cy + d1 * 0.5
    c_ym = (c_y0 + c_y1) * 0.5
    c_d = c_y1 - c_y0
    c_cx = cx + w1 * 0.5 + c_proj * 0.5

    add_box(bm["timber"], Vector((c_cx, c_ym, z1 + 0.04)), Vector((c_proj + 0.04, c_d + 0.04, 0.08)), uv_scale=1.3)
    add_box(bm["plaster"], Vector((c_cx, c_ym, z1_wall + h1 * 0.5)), Vector((c_proj + 0.02, c_d, h1)), uv_scale=0.65)
    add_box(bm["timber"], Vector((c_cx, c_ym, z1_wall + 0.028)), Vector((c_proj + 0.03, c_d + 0.03, 0.055)), uv_scale=1.4)
    add_box(bm["timber"], Vector((c_cx, c_ym, z1_wall + 0.28)), Vector((c_proj + 0.03, c_d + 0.03, 0.045)), uv_scale=1.4)
    add_box(bm["timber"], Vector((c_cx, c_ym, z1_wall + h1 - 0.028)), Vector((c_proj + 0.03, c_d + 0.03, 0.055)), uv_scale=1.4)
    for py in (c_y0, c_ym, c_y1):
        add_box(bm["timber"], Vector((c_cx + c_proj * 0.5, py, z1_wall + h1 * 0.5)), Vector((0.045, t, h1)), uv_scale=1.4)
    # Sol yarı (+X, c_y0 altı) dikmeleri + payandaları
    for py in (cy - 1.06, cy - 0.48, cy + 0.02):
        add_box(bm["timber"], Vector((cx + w1 * 0.5, py, z1_wall + h1 * 0.5)), Vector((0.04, t, h1)), uv_scale=1.4)
    for py in (cy - 0.96, cy - 0.28):
        add_corbel(bm["timber"], Vector((face_x, py, z1)), Vector((1, 0, 0)), width=0.055, reach=0.22, drop=0.34)
    # Cumba altı kavisli payandalar (zemin taş duvardan dışarı uzanır)
    for py in (c_y0 + 0.14, c_ym, c_y1 - 0.16):
        add_corbel(bm["timber"], Vector((face_x, py, z1)), Vector((1, 0, 0)), width=0.06, reach=c_proj + 0.20, drop=0.40)

    # Üst kat pencereleri
    w1_z = z1_wall + 0.66
    # -Y (ön-sol): 3 pencere
    for wx in (-0.82, 0.0, 0.82):
        add_window(bm["timber"], bm["glass"], Vector((cx + wx, cy - d1 * 0.5, w1_z)), Vector((0, -1, 0)), 0.30, 0.54, 2, 3)
    # +X sol yarı: 2 pencere
    add_window(bm["timber"], bm["glass"], Vector((cx + w1 * 0.5, cy - 0.80, w1_z)), Vector((1, 0, 0)), 0.28, 0.54, 2, 3)
    add_window(bm["timber"], bm["glass"], Vector((cx + w1 * 0.5, cy - 0.24, w1_z)), Vector((1, 0, 0)), 0.28, 0.54, 2, 3)
    # Cumba ön (+X): 2 pencere + iç dönüş (-Y): 1 dar pencere
    cumba_front_x = cx + w1 * 0.5 + c_proj + 0.01
    add_window(bm["timber"], bm["glass"], Vector((cumba_front_x, c_ym - 0.36, w1_z)), Vector((1, 0, 0)), 0.28, 0.54, 2, 3)
    add_window(bm["timber"], bm["glass"], Vector((cumba_front_x, c_ym + 0.36, w1_z)), Vector((1, 0, 0)), 0.28, 0.54, 2, 3)
    add_window(bm["timber"], bm["glass"], Vector((cx + w1 * 0.5 + c_proj * 0.5, c_y0, w1_z)), Vector((0, -1, 0)), 0.16, 0.50, 1, 3)
    # Arka cephe pencereleri (-X ve +Y)
    for wy in (-0.75, 0.0, 0.75):
        add_window(bm["timber"], bm["glass"], Vector((cx - w1 * 0.5, cy + wy, w1_z)), Vector((-1, 0, 0)), 0.28, 0.54, 2, 3)
    for wx in (-0.75, 0.0, 0.75):
        add_window(bm["timber"], bm["glass"], Vector((cx + wx, cy + d1 * 0.5, w1_z)), Vector((0, 1, 0)), 0.28, 0.54, 2, 3)

    # 3. Kırma kiremit çatı + sağ cumba çatı kanadı
    z_roof = z1_wall + h1
    build_roof_solid_hip(bm["roof"], bm["ridge"], bm["timber"], cx, cy, w1 + 0.52, d1 + 0.52, z_eave=z_roof + 0.03, z_ridge=z_roof + 1.10, ridge_len=0.46)
    add_hipped_cumba_wing_roof(
        bm["roof"],
        bm["ridge"],
        bm["timber"],
        x_inner=cx + 0.45,
        x_outer=cx + w1 * 0.5 + c_proj,
        cumba_y0=c_y0,
        cumba_y1=c_y1,
        z_eave=z_roof + 0.03,
        z_wing_ridge=z_roof + 0.62,
    )

    # 4. Taş gövdeli, kiremit şapkalı baca (sol-arka eğim)
    add_vented_chimney(bm["stone"], bm["iron"], bm["roof"], Vector((cx - 0.68, cy + 0.34, 0.0)), base_z=z_roof + 0.38, top_z=z_roof + 1.12, name="Chimney_1", width=0.25, cap_style="saddle")

    # Giriş önü gece ışığı
    add_empty("NightLight_1", Vector((face_x + 0.35, door_y, 1.08)))

    finalize_and_export(bm, mats, glb_path)


# ---------------------------------------------------------------------------
# AŞAMA 3 — konak_3.png (üç katlı avlulu, İznik çinili, çift cumbalı büyük konak)
# ---------------------------------------------------------------------------
def build_konak_3(glb_path: str) -> None:
    clear_scene()
    mats = create_material_palette()
    bm = create_bmeshes(mats)

    cx, cy = -0.22, 0.20

    # 1. Avlu döşemesi ve kemer kapılı bahçe duvarı (3.60 × 3.60 m içi)
    add_box(bm["cobble"], Vector((0.0, 0.0, 0.02)), Vector((3.36, 3.36, 0.04)), uv_scale=0.62)
    door_y = cy - 0.02
    add_box(bm["cobble"], Vector((1.30, door_y, 0.048)), Vector((1.00, 0.56, 0.032)), uv_scale=0.68)

    wall_p = 1.66
    wall_h = 0.46
    cap_h = 0.06
    gate_w = 0.60
    gy0 = door_y - gate_w * 0.5
    gy1 = door_y + gate_w * 0.5

    def wall_run(x0: float, y0: float, x1: float, y1: float) -> None:
        lx, ly = abs(x1 - x0), abs(y1 - y0)
        mx, my = (x0 + x1) * 0.5, (y0 + y1) * 0.5
        sx, sy = max(0.14, lx), max(0.14, ly)
        add_box(bm["stone"], Vector((mx, my, wall_h * 0.5)), Vector((sx, sy, wall_h)), uv_scale=0.58)
        add_box(bm["stone"], Vector((mx, my, wall_h + cap_h * 0.5)), Vector((sx + 0.04, sy + 0.04, cap_h)), bevel_amt=0.01, uv_scale=0.58)

    wall_run(wall_p, -wall_p, wall_p, gy0)
    wall_run(wall_p, gy1, wall_p, wall_p)
    wall_run(-wall_p, -wall_p, wall_p, -wall_p)
    wall_run(-wall_p, -wall_p, -wall_p, wall_p)
    wall_run(-wall_p, wall_p, wall_p, wall_p)

    for px, py in [
        (-wall_p, -wall_p), (wall_p, -wall_p), (wall_p, wall_p), (-wall_p, wall_p),
        (wall_p, gy0), (wall_p, gy1), (0.0, -wall_p), (-wall_p, 0.0), (0.0, wall_p),
    ]:
        add_box(bm["stone"], Vector((px, py, 0.29)), Vector((0.22, 0.22, 0.58)), bevel_amt=0.01, uv_scale=0.58)
        add_box(bm["stone"], Vector((px, py, 0.60)), Vector((0.26, 0.26, 0.045)), uv_scale=0.58)
        add_pyramid_cap(bm["stone"], Vector((px, py, 0.6225)), 0.24, 0.24, 0.075, uv_scale=0.58)

    add_box(bm["timber"], Vector((1.28, 1.06, 0.052)), Vector((0.64, 0.96, 0.025)), uv_scale=1.0)
    add_box(bm["timber"], Vector((1.28, -0.96, 0.052)), Vector((0.64, 0.92, 0.025)), uv_scale=1.0)
    add_bush(bm["leaf"], bm["berry"], Vector((1.26, 0.90, 0.18)), Vector((0.22, 0.32, 0.16)), 11)
    add_bush(bm["leaf"], bm["berry"], Vector((1.34, 1.24, 0.17)), Vector((0.18, 0.24, 0.14)), 23)
    add_bush(bm["leaf"], bm["berry"], Vector((1.30, -0.58, 0.15)), Vector((0.16, 0.20, 0.13)), 37)

    # 2. Zemin taş kat
    w0, d0, h0 = 2.22, 2.32, 1.32
    z0 = 0.06
    add_box(bm["stone"], Vector((cx, cy, 0.03)), Vector((w0 + 0.08, d0 + 0.08, 0.06)), uv_scale=0.58)
    add_box(bm["stone"], Vector((cx, cy, z0 + h0 * 0.5)), Vector((w0, d0, h0)), bevel_amt=0.012, uv_scale=0.58)
    add_corner_quoins(bm["stone"], cx, cy, w0, d0, z0, h0)

    face_x = cx + w0 * 0.5
    add_arched_stone_door(bm["stone"], bm["timber"], bm["iron"], face_x, door_y, z0)

    gw_z = z0 + 0.54
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((face_x, cy - 0.62, gw_z)), Vector((1, 0, 0)))
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((face_x, cy + 0.68, gw_z)), Vector((1, 0, 0)))
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((cx - 0.58, cy - d0 * 0.5, gw_z)), Vector((0, -1, 0)))
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((cx + 0.46, cy - d0 * 0.5, gw_z)), Vector((0, -1, 0)))
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((cx - w0 * 0.5, cy - 0.50, gw_z)), Vector((-1, 0, 0)))
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((cx - w0 * 0.5, cy + 0.50, gw_z)), Vector((-1, 0, 0)))
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((cx - 0.50, cy + d0 * 0.5, gw_z)), Vector((0, 1, 0)))
    add_stone_window(bm["stone"], bm["iron"], bm["glass"], Vector((cx + 0.50, cy + d0 * 0.5, gw_z)), Vector((0, 1, 0)))

    # 3. İznik çinisi kuşağı
    z_band = z0 + h0
    add_box(bm["timber"], Vector((cx, cy, z_band + 0.025)), Vector((w0 + 0.06, d0 + 0.06, 0.05)), bevel_amt=0.008, uv_scale=1.4)
    iz_z0, iz_z1 = z_band + 0.05, z_band + 0.21
    hw_iz, hd_iz = (w0 + 0.02) * 0.5, (d0 + 0.02) * 0.5
    corners_iz = [
        Vector((cx - hw_iz, cy - hd_iz, 0)),
        Vector((cx + hw_iz, cy - hd_iz, 0)),
        Vector((cx + hw_iz, cy + hd_iz, 0)),
        Vector((cx - hw_iz, cy + hd_iz, 0)),
    ]
    uv_iz = bm["iznik"].loops.layers.uv.verify()
    tile_repeat_len = 0.64
    for i in range(4):
        pa, pb = corners_iz[i], corners_iz[(i + 1) % 4]
        seg_len = (pb - pa).length
        f = bm["iznik"].faces.new([
            bm["iznik"].verts.new(Vector((pa.x, pa.y, iz_z0))),
            bm["iznik"].verts.new(Vector((pb.x, pb.y, iz_z0))),
            bm["iznik"].verts.new(Vector((pb.x, pb.y, iz_z1))),
            bm["iznik"].verts.new(Vector((pa.x, pa.y, iz_z1))),
        ])
        u_max = seg_len / tile_repeat_len
        for loop, uv in zip(f.loops, [(0.0, 0.0), (u_max, 0.0), (u_max, 1.0), (0.0, 1.0)]):
            loop[uv_iz].uv = uv
    add_box(bm["timber"], Vector((cx, cy, iz_z1 + 0.025)), Vector((w0 + 0.10, d0 + 0.10, 0.05)), bevel_amt=0.008, uv_scale=1.4)

    # 4. İkinci kat
    z1 = iz_z1 + 0.05
    w1, d1, h1 = 2.38, 2.48, 0.94
    add_box(bm["timber"], Vector((cx, cy, z1 + 0.03)), Vector((w1 + 0.04, d1 + 0.04, 0.06)), uv_scale=1.3)
    z1_wall = z1 + 0.06
    add_box(bm["plaster"], Vector((cx, cy, z1_wall + h1 * 0.5)), Vector((w1, d1, h1)), uv_scale=0.65)

    def frame_floor(z_bot: float, height: float, w: float, d: float, extra_x: list[float], extra_y: list[float]) -> None:
        t = 0.055
        add_box(bm["timber"], Vector((cx, cy, z_bot + 0.028)), Vector((w + 0.035, d + 0.035, 0.055)), uv_scale=1.4)
        add_box(bm["timber"], Vector((cx, cy, z_bot + height - 0.028)), Vector((w + 0.035, d + 0.035, 0.055)), uv_scale=1.4)
        add_box(bm["timber"], Vector((cx, cy, z_bot + 0.25)), Vector((w + 0.025, d + 0.025, 0.042)), uv_scale=1.4)
        for sx in (-1, 1):
            for sy in (-1, 1):
                add_box(bm["timber"], Vector((cx + sx * (w * 0.5 - 0.01), cy + sy * (d * 0.5 - 0.01), z_bot + height * 0.5)), Vector((t + 0.02, t + 0.02, height)), uv_scale=1.4)
        for py in extra_y:
            for sx in (-1, 1):
                add_box(bm["timber"], Vector((cx + sx * w * 0.5, cy + py, z_bot + height * 0.5)), Vector((0.038, t, height)), uv_scale=1.4)
        for px in extra_x:
            for sy in (-1, 1):
                add_box(bm["timber"], Vector((cx + px, cy + sy * d * 0.5, z_bot + height * 0.5)), Vector((t, 0.038, height)), uv_scale=1.4)

    frame_floor(z1_wall, h1, w1, d1, [-0.52, 0.16, 0.65], [-0.52, 0.12, 0.68])
    w1_z = z1_wall + 0.52
    for wy in (-0.78, -0.22, 0.42, 0.88):
        add_window(bm["timber"], bm["glass"], Vector((cx + w1 * 0.5, cy + wy, w1_z)), Vector((1, 0, 0)), 0.25, 0.42)
    for wy in (-0.65, 0.0, 0.65):
        add_window(bm["timber"], bm["glass"], Vector((cx - w1 * 0.5, cy + wy, w1_z)), Vector((-1, 0, 0)), 0.25, 0.42)
    for wx in (-0.76, -0.14, 0.42, 0.84):
        add_window(bm["timber"], bm["glass"], Vector((cx + wx, cy - d1 * 0.5, w1_z)), Vector((0, -1, 0)), 0.25, 0.42)
    for wx in (-0.62, 0.0, 0.62):
        add_window(bm["timber"], bm["glass"], Vector((cx + wx, cy + d1 * 0.5, w1_z)), Vector((0, 1, 0)), 0.25, 0.42)

    # 5. Üçüncü kat + ikiz cumbalar
    z2 = z1_wall + h1
    w2, d2, h2 = 2.52, 2.62, 0.94
    add_box(bm["timber"], Vector((cx, cy, z2 + 0.03)), Vector((w2 + 0.04, d2 + 0.04, 0.06)), uv_scale=1.3)
    z2_wall = z2 + 0.06
    add_box(bm["plaster"], Vector((cx, cy, z2_wall + h2 * 0.5)), Vector((w2, d2, h2)), uv_scale=0.65)
    frame_floor(z2_wall, h2, w2, d2, [-0.55, 0.22], [-0.55, 0.22])

    for px in (-0.82, 0.0, 0.82):
        add_corbel(bm["timber"], Vector((cx + px, cy - d1 * 0.5, z2)), Vector((0, -1, 0)), width=0.045, reach=0.09, drop=0.22)
        add_corbel(bm["timber"], Vector((cx + px, cy + d1 * 0.5, z2)), Vector((0, 1, 0)), width=0.045, reach=0.09, drop=0.22)
    for py in (-0.82, 0.0, 0.82):
        add_corbel(bm["timber"], Vector((cx + w1 * 0.5, cy + py, z2)), Vector((1, 0, 0)), width=0.045, reach=0.09, drop=0.22)
        add_corbel(bm["timber"], Vector((cx - w1 * 0.5, cy + py, z2)), Vector((-1, 0, 0)), width=0.045, reach=0.09, drop=0.22)

    w2_z = z2_wall + 0.52
    add_window(bm["timber"], bm["glass"], Vector((cx + w2 * 0.5, cy - 0.84, w2_z)), Vector((1, 0, 0)), 0.25, 0.42)
    add_window(bm["timber"], bm["glass"], Vector((cx + w2 * 0.5, cy - 0.46, w2_z)), Vector((1, 0, 0)), 0.25, 0.42)
    add_window(bm["timber"], bm["glass"], Vector((cx + 0.48, cy - d2 * 0.5, w2_z)), Vector((0, -1, 0)), 0.25, 0.42)
    add_window(bm["timber"], bm["glass"], Vector((cx + 0.88, cy - d2 * 0.5, w2_z)), Vector((0, -1, 0)), 0.25, 0.42)
    for wy in (-0.65, 0.0, 0.65):
        add_window(bm["timber"], bm["glass"], Vector((cx - w2 * 0.5, cy + wy, w2_z)), Vector((-1, 0, 0)), 0.25, 0.42)
    for wx in (-0.65, 0.0, 0.65):
        add_window(bm["timber"], bm["glass"], Vector((cx + wx, cy + d2 * 0.5, w2_z)), Vector((0, 1, 0)), 0.25, 0.42)

    # Cumba 1 (-Y ön-sol)
    c1_x, c1_w, c1_proj = cx - 0.42, 0.96, 0.34
    c1_cy = cy - d2 * 0.5 - c1_proj * 0.5
    add_box(bm["timber"], Vector((c1_x, c1_cy, z2 + 0.03)), Vector((c1_w + 0.04, c1_proj + 0.06, 0.06)), uv_scale=1.3)
    add_box(bm["plaster"], Vector((c1_x, c1_cy, z2_wall + h2 * 0.5)), Vector((c1_w, c1_proj + 0.02, h2)), uv_scale=0.65)
    add_box(bm["timber"], Vector((c1_x, c1_cy, z2_wall + 0.24)), Vector((c1_w + 0.03, c1_proj + 0.04, 0.04)), uv_scale=1.4)
    add_box(bm["timber"], Vector((c1_x, c1_cy, z2_wall + h2 - 0.025)), Vector((c1_w + 0.03, c1_proj + 0.04, 0.05)), uv_scale=1.4)
    for sx in (-c1_w * 0.5, 0.0, c1_w * 0.5):
        add_box(bm["timber"], Vector((c1_x + sx, c1_cy - c1_proj * 0.5, z2_wall + h2 * 0.5)), Vector((0.05, 0.04, h2)), uv_scale=1.4)
    for bx in (c1_x - 0.36, c1_x, c1_x + 0.36):
        add_corbel(bm["timber"], Vector((bx, cy - d2 * 0.5 + 0.02, z2)), Vector((0, -1, 0)), width=0.055, reach=c1_proj + 0.02, drop=0.38)
    c1_front_y = cy - d2 * 0.5 - c1_proj - 0.01
    add_window(bm["timber"], bm["glass"], Vector((c1_x - 0.22, c1_front_y, w2_z)), Vector((0, -1, 0)), 0.24, 0.44)
    add_window(bm["timber"], bm["glass"], Vector((c1_x + 0.22, c1_front_y, w2_z)), Vector((0, -1, 0)), 0.24, 0.44)
    add_window(bm["timber"], bm["glass"], Vector((c1_x - c1_w * 0.5, c1_cy, w2_z)), Vector((-1, 0, 0)), 0.17, 0.42, panes_x=1, panes_y=2)
    add_window(bm["timber"], bm["glass"], Vector((c1_x + c1_w * 0.5, c1_cy, w2_z)), Vector((1, 0, 0)), 0.17, 0.42, panes_x=1, panes_y=2)

    # Cumba 2 (+X ön-sağ)
    c2_y, c2_w, c2_proj = cy + 0.38, 0.96, 0.34
    c2_cx = cx + w2 * 0.5 + c2_proj * 0.5
    add_box(bm["timber"], Vector((c2_cx, c2_y, z2 + 0.03)), Vector((c2_proj + 0.06, c2_w + 0.04, 0.06)), uv_scale=1.3)
    add_box(bm["plaster"], Vector((c2_cx, c2_y, z2_wall + h2 * 0.5)), Vector((c2_proj + 0.02, c2_w, h2)), uv_scale=0.65)
    add_box(bm["timber"], Vector((c2_cx, c2_y, z2_wall + 0.24)), Vector((c2_proj + 0.04, c2_w + 0.03, 0.04)), uv_scale=1.4)
    add_box(bm["timber"], Vector((c2_cx, c2_y, z2_wall + h2 - 0.025)), Vector((c2_proj + 0.04, c2_w + 0.03, 0.05)), uv_scale=1.4)
    for sy in (-c2_w * 0.5, 0.0, c2_w * 0.5):
        add_box(bm["timber"], Vector((c2_cx + c2_proj * 0.5, c2_y + sy, z2_wall + h2 * 0.5)), Vector((0.04, 0.05, h2)), uv_scale=1.4)
    for by in (c2_y - 0.36, c2_y, c2_y + 0.36):
        add_corbel(bm["timber"], Vector((cx + w2 * 0.5 - 0.02, by, z2)), Vector((1, 0, 0)), width=0.055, reach=c2_proj + 0.02, drop=0.38)
    c2_front_x = cx + w2 * 0.5 + c2_proj + 0.01
    add_window(bm["timber"], bm["glass"], Vector((c2_front_x, c2_y - 0.22, w2_z)), Vector((1, 0, 0)), 0.24, 0.44)
    add_window(bm["timber"], bm["glass"], Vector((c2_front_x, c2_y + 0.22, w2_z)), Vector((1, 0, 0)), 0.24, 0.44)
    add_window(bm["timber"], bm["glass"], Vector((c2_cx, c2_y - c2_w * 0.5, w2_z)), Vector((0, -1, 0)), 0.17, 0.42, panes_x=1, panes_y=2)
    add_window(bm["timber"], bm["glass"], Vector((c2_cx, c2_y + c2_w * 0.5, w2_z)), Vector((0, 1, 0)), 0.17, 0.42, panes_x=1, panes_y=2)

    # 6. Kırma çatı + ikiz cumba beşik çatıları
    z_roof = z2_wall + h2
    build_roof_solid_hip(bm["roof"], bm["ridge"], bm["timber"], cx, cy, w2 + 0.48, d2 + 0.48, z_eave=z_roof + 0.04, z_ridge=z_roof + 1.12, ridge_len=0.46)
    add_cumba_gable_roof(bm["roof"], bm["ridge"], bm["timber"], bm["plaster"], Vector((c1_x, cy - d2 * 0.5 - c1_proj, 0.0)), Vector((0, -1, 0)), c1_w, 0.72, z_roof + 0.04, 0.52)
    add_cumba_gable_roof(bm["roof"], bm["ridge"], bm["timber"], bm["plaster"], Vector((cx + w2 * 0.5 + c2_proj, c2_y, 0.0)), Vector((1, 0, 0)), c2_w, 0.72, z_roof + 0.04, 0.52)

    # 7. Çift kurşun baca
    add_vented_chimney(bm["lead"], bm["iron"], bm["lead"], Vector((cx - 0.58, cy + 0.48, 0.0)), base_z=z_roof + 0.42, top_z=z_roof + 1.24, name="Chimney_1")
    add_vented_chimney(bm["lead"], bm["iron"], bm["lead"], Vector((cx + 0.25, cy + 0.78, 0.0)), base_z=z_roof + 0.42, top_z=z_roof + 1.24, name="Chimney_2")

    add_empty("NightLight_1", Vector((1.35, door_y, 1.05)))

    finalize_and_export(bm, mats, glb_path)


if __name__ == "__main__":
    build_konak_1(os.path.join(OUT_DIR, "konak_1.glb"))
    build_konak_2(os.path.join(OUT_DIR, "konak_2.glb"))
    build_konak_3(os.path.join(OUT_DIR, "konak_3.glb"))
