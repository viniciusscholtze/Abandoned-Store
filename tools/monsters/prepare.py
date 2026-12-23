"""Prepara os modelos baixados do Sketchfab para o Roblox.

Cada arquivo de build/monstros/original (ver NAMES) vira uma malha só, com uma textura só e poucas
faces. Todos saem juntos em build/monstros/Monsters.glb, para uma única importação no Studio.

Uso: blender --background --factory-startup --python-exit-code 1 --python tools/monsters/prepare.py [-- pasta]
"""
import math
import sys
import tempfile
import zipfile
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
# Outra pasta pode vir depois de "--".
FOLDER = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else ROOT / "build" / "monstros"
SOURCE = FOLDER / "original"
OUTPUT = FOLDER / "Monsters.glb"

# Nome no jogo (ver src/server/Data/CreatureMeshes.luau) e palavras do nome do arquivo baixado.
NAMES = {
    "Manager": ("zombie", "hitman"),
    "WatcherFace": ("blind", "creature"),
    "WatcherBody": ("manthing",),
    "Employee": ("horror", "mask"),
    "Stocker": ("burned", "face"),
    "Crawler": ("shadow", "stalker"),
    "Cargo": ("head", "spider"),
    "Queue": ("baby", "mutant"),
}
# O Roblox aceita até 20 mil triângulos por malha; menos que isso pesa menos no celular.
TRIANGLES = 9000
TEXTURE = 1024
SAMPLES = 24
TYPES = {".glb", ".gltf", ".fbx", ".obj"}


def plain(text):
    return "".join(letter for letter in text.lower() if letter.isalnum())


def find_file(words):
    for path in sorted(SOURCE.iterdir()):
        if path.suffix.lower() in TYPES | {".zip"} and all(word in plain(path.stem) for word in words):
            return path
    return None


def unpack(path, folder):
    """Extrai um .zip em uma pasta vazia e devolve o modelo que estava dentro dele."""
    with zipfile.ZipFile(path) as archive:
        archive.extractall(folder)  # extractall descarta caminhos absolutos e "..".
    for inner in Path(folder).rglob("*.zip"):
        with zipfile.ZipFile(inner) as archive:
            archive.extractall(inner.with_suffix(""))
    found = [item for item in Path(folder).rglob("*") if item.suffix.lower() in TYPES]
    if not found:
        raise RuntimeError(f"nenhum modelo dentro de {path.name}")
    order = [".glb", ".gltf", ".fbx", ".obj"]
    return min(found, key=lambda item: order.index(item.suffix.lower()))


def load(path):
    kind = path.suffix.lower()
    if kind in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=str(path))
    elif kind == ".fbx":
        bpy.ops.import_scene.fbx(filepath=str(path))
    else:
        bpy.ops.wm.obj_import(filepath=str(path))


def join(name, before):
    """Junta tudo o que foi importado em uma malha parada, na pose em que veio."""
    graph = bpy.context.evaluated_depsgraph_get()
    new = [item for item in bpy.data.objects if item not in before]
    copies = []
    for item in new:
        # O importador de glTF cria uma esfera só para desenhar os ossos.
        if item.type != "MESH" or item.hide_get() or not item.visible_get():
            continue
        mesh = bpy.data.meshes.new_from_object(item.evaluated_get(graph), depsgraph=graph)
        mesh.transform(item.matrix_world)
        if mesh.uv_layers:
            # Com nomes iguais, os mapas não se separam ao juntar.
            active = next((layer for layer in mesh.uv_layers if layer.active_render), mesh.uv_layers[0]).name
            for other in [layer.name for layer in mesh.uv_layers if layer.name != active]:
                mesh.uv_layers.remove(mesh.uv_layers[other])
            mesh.uv_layers[0].name = "Source"
        copy = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(copy)
        copies.append(copy)
    if not copies:
        raise RuntimeError("o arquivo não tem nenhuma malha visível")
    for item in new:
        bpy.data.objects.remove(item)
    bpy.ops.object.select_all(action="DESELECT")
    for copy in copies:
        copy.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    if len(copies) > 1:
        bpy.ops.object.join()
    return copies[0]


def normalize(item):
    """Altura 1, com o centro na origem."""
    points = np.empty(len(item.data.vertices) * 3)
    item.data.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)
    low, high = points.min(axis=0), points.max(axis=0)
    size = Matrix.Scale(1 / max(high[2] - low[2], 1e-6), 4)
    item.data.transform(size @ Matrix.Translation(-Vector((low + high) / 2)))


def count(item):
    item.data.calc_loop_triangles()
    return len(item.data.loop_triangles)


def reduce(item):
    # Os arquivos trazem faces soltas umas das outras; sem soldar, a redução abre buracos.
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.00005)
    bpy.ops.object.mode_set(mode="OBJECT")
    total = count(item)
    if total > TRIANGLES:
        modifier = item.modifiers.new("Menos faces", "DECIMATE")
        modifier.ratio = TRIANGLES / total
        modifier.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    return total


def bake(item, kind, image, **options):
    for material in item.data.materials:
        node = material.node_tree.nodes.get("Destino") or material.node_tree.nodes.new("ShaderNodeTexImage")
        node.name, node.image = "Destino", image
        material.node_tree.nodes.active = node
    bpy.ops.object.bake(type=kind, margin=8, **options)
    pixels = np.empty(TEXTURE * TEXTURE * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(-1, 4)


def paint(item, name):
    """Junta as texturas e a sombra das dobras em uma imagem, sobre um mapa novo."""
    mesh = item.data
    if not mesh.materials:
        mesh.materials.append(bpy.data.materials.new(name))
    for index, material in enumerate(mesh.materials):
        if material is None:
            mesh.materials[index] = material = bpy.data.materials.new(name)
        material.use_nodes = True
        for node in material.node_tree.nodes:
            # Metal não tem cor difusa: sairia preto.
            if node.type == "BSDF_PRINCIPLED":
                metal = node.inputs["Metallic"]
                for link in list(metal.links):
                    material.node_tree.links.remove(link)
                metal.default_value = 0
    source = mesh.uv_layers.get("Source") or mesh.uv_layers.new(name="Source")
    source.active_render = True
    target = mesh.uv_layers.new(name="Target")
    mesh.uv_layers.active = target
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh.uv_layers["Source"].active_render = True

    image = bpy.data.images.new(name, TEXTURE, TEXTURE)
    color = bake(item, "DIFFUSE", image, pass_filter={"COLOR"})
    glow = bake(item, "EMIT", image)
    shade = bake(item, "AO", image)
    result = np.maximum(color * (0.35 + 0.65 * shade), glow)
    result[:, 3] = 1
    image.pixels.foreach_set(np.clip(result, 0, 1).ravel())
    image.update()
    image.pack()

    final = bpy.data.materials.new(name)
    final.use_nodes = True
    nodes = final.node_tree.nodes
    picture = nodes.new("ShaderNodeTexImage")
    picture.image = image
    shader = next(node for node in nodes if node.type == "BSDF_PRINCIPLED")
    shader.inputs["Roughness"].default_value = 0.7
    final.node_tree.links.new(picture.outputs["Color"], shader.inputs["Base Color"])
    mesh.materials.clear()
    mesh.materials.append(final)
    mesh.uv_layers.remove(mesh.uv_layers["Source"])


def prepare_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.world = bpy.data.worlds.new("Mundo")


def photograph(items):
    """Uma foto de frente de cada um, para conferir direção, textura e recorte."""
    scene = bpy.context.scene
    camera = bpy.data.objects.new("Câmera", bpy.data.cameras.new("Câmera"))
    camera.data.type = "ORTHO"
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "FLAT"
    scene.display.shading.color_type = "TEXTURE"
    scene.render.resolution_x = scene.render.resolution_y = 512
    for item in items:
        for other in items:
            other.hide_render = other is not item
        camera.data.ortho_scale = max(item.dimensions.x, item.dimensions.z) * 1.1
        # O glTF olha para -Y no Blender.
        camera.matrix_world = Matrix.Translation(item.location + Vector((0, -10, 0))) @ Matrix.Rotation(math.pi / 2, 4, "X")
        scene.render.filepath = str(FOLDER / f"{item.name}.png")
        bpy.ops.render.render(write_still=True)


def main():
    if not SOURCE.is_dir():
        sys.exit(f"Falta a pasta {SOURCE}")
    prepare_scene()
    done, missing = [], []
    for name, words in NAMES.items():
        path = find_file(words)
        if not path:
            missing.append(name)
            continue
        before = set(bpy.data.objects)
        with tempfile.TemporaryDirectory(prefix="monstro-", ignore_cleanup_errors=True) as folder:
            load(unpack(path, folder) if path.suffix.lower() == ".zip" else path)
            bpy.context.view_layer.update()
            item = join(name, before)
            normalize(item)
            total = reduce(item)
            paint(item, name)
        item.name = item.data.name = name
        done.append(item)
        print(f"[monstros] {name}: {path.name}, {total} -> {count(item)} triângulos, medidas {tuple(round(side, 2) for side in item.dimensions)}")
    for index, item in enumerate(done):
        item.location = (index * 3, 0, 0)
    bpy.context.view_layer.update()
    if done:
        bpy.ops.object.select_all(action="DESELECT")
        for item in done:
            item.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(OUTPUT), export_format="GLB", use_selection=True, export_animations=False)
        photograph(done)
        print(f"[monstros] {OUTPUT}: {len(done)} modelos, {OUTPUT.stat().st_size // 1024} KB")
    print(f"[monstros] faltam: {', '.join(missing) or 'nenhum'}")


main()
