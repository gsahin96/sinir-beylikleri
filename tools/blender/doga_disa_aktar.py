"""Doğa seti: lisanslı orman modelinin (assets/nature/KAYNAK.md) ağaçlarını oyuna hazırlar.

blender -b low_poly_assets.blend -P tools/blender/doga_disa_aktar.py -- assets/nature

Her parça: dönüş uygulanır, gövde tabanı (0,0,0)'a gelir, boy 1 olur, gövdenin ayrı ağaç kabuğu dokusu atlasın
kabuk şeridine taşınır (tek malzeme, tek çizim). Malzemesiz nature.glb ve tree_atlas.png yazılır.
"""
import os
import sys

import bpy
from mathutils import Matrix, Vector

PREFIX = "Background_Tree_Atlas.001_Background_Tree_Atlas_0."
SOURCES = {
    "conifer_a": PREFIX + "001",
    "conifer_b": PREFIX + "006",
    "broadleaf_a": PREFIX + "002",
    "broadleaf_b": PREFIX + "003",
    "bush_a": "Background_Tree_Atlas.010_Background_Tree_Atlas_0",
}
# Atlastaki kabuk şeritleri (Blender UV'si: v aşağıdan yukarı): u0, u1, v0, v1.
BARK = {"Trunk_Oak": (0.942, 0.968, 0.02, 0.36), "Trunk_Birch": (0.978, 0.996, 0.13, 0.36)}
ATLAS_IMAGE = "Image_0.001"  # Background_Tree_Atlas malzemesinin renk dokusu (example_forest.blend'dekiyle aynı dosya)


def bark_to_atlas(mesh):
    uv = mesh.uv_layers.active.data
    for index, material in enumerate(mesh.materials):
        if material.name not in BARK:
            continue
        loops = [i for p in mesh.polygons if p.material_index == index for i in p.loop_indices]
        if not loops:
            continue
        u0, u1, v0, v1 = BARK[material.name]
        us, vs = [uv[i].uv.x for i in loops], [uv[i].uv.y for i in loops]
        for i in loops:
            x, y = uv[i].uv
            uv[i].uv = (u0 + (u1 - u0) * (x - min(us)) / max(max(us) - min(us), 1e-6),
                        v0 + (v1 - v0) * (y - min(vs)) / max(max(vs) - min(vs), 1e-6))


def normalize(obj, matrix):
    mesh = obj.data
    mesh.transform(matrix)
    bottom = min(v.co.z for v in mesh.vertices)
    height = max(v.co.z for v in mesh.vertices) - bottom
    foot = [v.co for v in mesh.vertices if v.co.z < bottom + height * 0.02]
    center = sum(foot, Vector()) / len(foot)
    mesh.transform(Matrix.Scale(1.0 / height, 4) @ Matrix.Translation((-center.x, -center.y, -bottom)))


def main():
    out = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
    bpy.context.view_layer.update()
    image = bpy.data.images[ATLAS_IMAGE]
    image.filepath_raw = os.path.join(out, "tree_atlas.png")
    image.file_format = "PNG"
    image.save()

    scene = bpy.data.scenes.new("nature")
    for name, source in SOURCES.items():
        src = bpy.data.objects[source]
        mesh = src.data.copy()
        obj = bpy.data.objects.new(name, mesh)
        scene.collection.objects.link(obj)
        bark_to_atlas(mesh)
        normalize(obj, src.matrix_world)
        mesh.materials.clear()
        mesh.name = name
    bpy.context.window.scene = scene
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, "nature.glb"), export_format="GLB", use_active_scene=True,
                              export_materials="NONE", export_animations=False, export_skins=False,
                              export_morph=False)
    print("OK", image.name, tuple(image.size), {o.name: len(o.data.polygons) for o in scene.objects})


main()
