"""Prepara os modelos baixados do Sketchfab para o Roblox.

Cada arquivo de build/monstros/original (ver NAMES) vira uma malha só, com uma textura só e poucas
faces, em build/monstros/pronto, com fotos de frente e de lado. Todos os prontos saem juntos em
build/monstros/Monsters.glb, para uma única importação no Studio.

Com nomes depois de "--", refaz só esses e junta com os outros já prontos;
"juntar" só junta.

Uso: blender --background --factory-startup --python-exit-code 1 --python tools/monsters/prepare.py [-- Manager Queue]
"""
import math
import sys
import tempfile
import zipfile
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
ONLY = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
FOLDER = ROOT / "build" / "monstros"
READY = FOLDER / "pronto"
SOURCE = FOLDER / "original"
OUTPUT = FOLDER / "Monsters.glb"

# Nome no jogo (ver src/server/Data/CreatureMeshes.luau) e palavras do nome do arquivo baixado.
NAMES = {
    "Manager": ("zombie", "hitman"),
    "WatcherFace": ("blind", "creature"),
    "WatcherBody": ("hooded", "woman"),
    "StockerBody": ("man", "hybrid"),
    "ImpostorHead": ("burned", "face"),
    "ManagerBody": ("zombie", "hitman"),
    "Employee": ("horror", "mask"),
        "Crawler": ("shadow", "stalker"),
    "Cargo": ("head", "spider"),
    "Queue": ("baby", "mutant"),
}
# Só as partes com estes materiais ficam: do Gerente, interessa a cabeça.
KEEP = {
    "Manager": ("Std_Tongue", "Std_Skin_Head", "Eye_", "Teeth", "Mouth"),
    # Sem o cabelo, os cílios e o brilho dos olhos: dependem de transparência, que a textura única não tem.
    "ManagerBody": ("Std_Tongue", "Std_Skin_Head", "Std_Skin_Body", "Eye_", "Teeth", "Mouth", "Open_collar", "Scrub_Pants", "Shoe", "Sole", "Laces", "White_gloves"),
}
# Corta o que fica abaixo desta fração da altura.
CUT = {"Manager": 0.2}
# Graus em volta do eixo vertical, para os que não vieram de frente.
TURN = {"WatcherFace": -90, "Crawler": -90}
# O Roblox aceita até 20 mil triângulos por malha; menos que isso pesa menos no celular.
TRIANGLES = 9000
TEXTURE = 1024
# A cor sai limpa com poucas amostras; a sombra das dobras precisa de mais.
COLOR_SAMPLES, SHADE_SAMPLES = 4, 20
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


def join(name, keep=False):
    """Junta tudo o que foi importado em uma malha parada, na pose em que veio."""
    graph = bpy.context.evaluated_depsgraph_get()
    new = list(bpy.data.objects)
    copies = []
    for item in new:
        # O importador de glTF cria uma esfera só para desenhar os ossos.
        if item.type != "MESH" or item.hide_get() or not item.visible_get():
            continue
        evaluated = item.evaluated_get(graph)
        mesh = bpy.data.meshes.new_from_object(evaluated, preserve_all_data_layers=True, depsgraph=graph)
        mesh.transform(item.matrix_world)
        if mesh.uv_layers:
            # Com nomes iguais, os mapas não se separam ao juntar.
            active = next((layer for layer in mesh.uv_layers if layer.active_render), mesh.uv_layers[0]).name
            for other in [layer.name for layer in mesh.uv_layers if layer.name != active]:
                mesh.uv_layers.remove(mesh.uv_layers[other])
            mesh.uv_layers[0].name = "Source"
        # O Roblox multiplica a textura pela cor dos pontos; e, ao juntar, quem não a tem fica preto.
        for color in list(mesh.color_attributes):
            mesh.color_attributes.remove(color)
        copy = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(copy)
        # Quais ossos movem cada ponto; só importa para quem tem esqueleto (ver rig.py).
        for group in item.vertex_groups if not copy.vertex_groups else ():
            copy.vertex_groups.new(name=group.name)
        copies.append(copy)
    if not copies:
        raise RuntimeError("o arquivo não tem nenhuma malha visível")
    for item in [] if keep else new:
        bpy.data.objects.remove(item)
    bpy.ops.object.select_all(action="DESELECT")
    for copy in copies:
        copy.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    if len(copies) > 1:
        bpy.ops.object.join()
    return copies[0]


def normalize(item):
    """Altura 1, com o centro na origem. Devolve a transformação."""
    points = np.empty(len(item.data.vertices) * 3)
    item.data.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)
    low, high = points.min(axis=0), points.max(axis=0)
    fit = Matrix.Scale(1 / max(high[2] - low[2], 1e-6), 4) @ Matrix.Translation(-Vector((low + high) / 2))
    item.data.transform(fit)
    return fit


def count(item):
    item.data.calc_loop_triangles()
    return len(item.data.loop_triangles)


def crop(item, name):
    """Tira o que não interessa e vira o modelo de frente. Devolve o giro."""
    names = [material.name if material else "" for material in item.data.materials]
    dropped = {index for index, text in enumerate(names) if name in KEEP and not text.startswith(KEEP[name])}
    mesh = bmesh.new()
    mesh.from_mesh(item.data)
    bmesh.ops.delete(mesh, geom=[face for face in mesh.faces if face.material_index in dropped], context="FACES")
    if name in CUT:
        heights = [vertex.co.z for vertex in mesh.verts]
        floor = min(heights) + (max(heights) - min(heights)) * CUT[name]
        everything = mesh.verts[:] + mesh.edges[:] + mesh.faces[:]
        bmesh.ops.bisect_plane(mesh, geom=everything, plane_co=(0, 0, floor), plane_no=(0, 0, 1), clear_inner=True)
    mesh.to_mesh(item.data)
    mesh.free()
    turn = Matrix.Rotation(math.radians(TURN.get(name, 0)), 4, "Z")
    item.data.transform(turn)
    return turn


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


# Quanto o rosto ganha de textura, em relação ao corpo: é ele que enche a tela no susto.
HEAD_SHARE = 0.6


def unwrap(item):
    """Abre a malha no mapa ativo. Com esqueleto, a cabeça ganha mais espaço que o resto."""
    mesh = item.data
    group = item.vertex_groups.get("Head")
    in_head = np.zeros(len(mesh.vertices), dtype=bool)
    if group:
        for vertex in mesh.vertices:
            in_head[vertex.index] = any(element.group == group.index and element.weight > 0.6 for element in vertex.groups)
    head = [all(in_head[index] for index in face.vertices) for face in mesh.polygons]
    bpy.context.tool_settings.mesh_select_mode = (False, False, True)
    for wanted in (True, False) if any(head) else (False,):
        for face, is_head in zip(mesh.polygons, head):
            face.select = is_head == wanted
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
        bpy.ops.object.mode_set(mode="OBJECT")
    if any(head):
        layer = mesh.uv_layers.active.data
        for face, is_head in zip(mesh.polygons, head):
            for loop in face.loop_indices if is_head else ():
                layer[loop].uv = layer[loop].uv * HEAD_SHARE
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(rotate=False, margin=0.004)
        bpy.ops.object.mode_set(mode="OBJECT")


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
    unwrap(item)
    mesh.uv_layers["Source"].active_render = True

    image = bpy.data.images.new(name, TEXTURE, TEXTURE)
    cycles = bpy.context.scene.cycles
    cycles.samples = COLOR_SAMPLES
    color = bake(item, "DIFFUSE", image, pass_filter={"COLOR"})
    glow = bake(item, "EMIT", image)
    cycles.samples = SHADE_SAMPLES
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
    scene.world = bpy.data.worlds.new("Mundo")


def photograph(item):
    """De frente e de lado, para conferir direção, textura e recorte."""
    scene = bpy.context.scene
    camera = bpy.data.objects.new("Câmera", bpy.data.cameras.new("Câmera"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(item.dimensions) * 1.1
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "FLAT"
    scene.display.shading.color_type = "TEXTURE"
    scene.render.resolution_x = scene.render.resolution_y = 512
    # O glTF olha para -Y no Blender.
    for view, turn in (("frente", 0), ("lado", math.pi / 2)):
        facing = Matrix.Rotation(turn, 4, "Z")
        camera.matrix_world = facing @ Matrix.Translation((0, -10, 0)) @ Matrix.Rotation(math.pi / 2, 4, "X")
        scene.render.filepath = str(READY / f"{item.name}-{view}.png")
        bpy.ops.render.render(write_still=True)


def export(path):
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, export_animations=False)


def prepare(name, path):
    prepare_scene()
    with tempfile.TemporaryDirectory(prefix="monstro-", ignore_cleanup_errors=True) as folder:
        load(unpack(path, folder) if path.suffix.lower() == ".zip" else path)
        bpy.context.view_layer.update()
        item = join(name)
        crop(item, name)
        normalize(item)
        total = reduce(item)
        paint(item, name)
    item.name = item.data.name = name
    bpy.context.view_layer.update()
    export(READY / f"{name}.glb")
    photograph(item)
    size = tuple(round(side, 2) for side in item.dimensions)
    print(f"[monstros] {name}: {path.name}, {total} -> {count(item)} triângulos, medidas {size}", flush=True)


def merge():
    prepare_scene()
    ready = [name for name in NAMES if (READY / f"{name}.glb").exists()]
    for index, name in enumerate(ready):
        bpy.ops.import_scene.gltf(filepath=str(READY / f"{name}.glb"))
        bpy.context.selected_objects[0].location = (index * 3, 0, 0)
    bpy.ops.object.select_all(action="SELECT")
    export(OUTPUT)
    missing = [name for name in NAMES if name not in ready and not name.endswith("Body")]
    print(f"[monstros] {OUTPUT}: {len(ready)} modelos, {OUTPUT.stat().st_size // 1024} KB")
    print(f"[monstros] faltam: {', '.join(missing) or 'nenhum'}")


def main():
    if not SOURCE.is_dir():
        sys.exit(f"Falta a pasta {SOURCE}")
    READY.mkdir(exist_ok=True)
    for name in [] if ONLY == ["juntar"] else ONLY or NAMES:
        path = find_file(NAMES[name])
        if path:
            prepare(name, path)
    merge()


if __name__ == "__main__":
    main()
