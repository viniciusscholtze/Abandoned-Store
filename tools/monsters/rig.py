"""Prepara os monstros de corpo inteiro com esqueleto, para se mexerem no jogo.

Usa os mesmos passos do prepare.py (malha, textura e tamanho) e ainda:
- junta os ossos miúdos (dedos, pontas) aos vizinhos, e dá nomes simples aos que ficam;
- grava as animações que vieram no arquivo em src/shared/Modules/CreatureClips.luau;
- junta tudo em build/monstros/MonstersRigged.glb, para importar no Studio de uma vez.

Os que não trazem animação (Rastejante, Carga e Repositor) são animados por conta no CreatureRig. O
Repositor nem esqueleto traz: os ossos saem de Joints, medidos no modelo.

Uso: blender --background --factory-startup --python-exit-code 1 --python tools/monsters/rig.py
     [-- Queue Cargo | juntar | juntar WatcherBody StockerBody]
"""
import json
import re
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import prepare  # noqa: E402

OUTPUT = prepare.FOLDER / "MonstersRigged.glb"
CLIPS = prepare.ROOT / "src" / "shared" / "Modules" / "CreatureClips.luau"
FRAMES = 16

SIDES = ("L", "R")


def person(spine, neck, prefix=""):
    """Esqueletos no padrão Mixamo. spine: os três ossos do tronco, de baixo para cima."""
    keep = {"Hips": "Pelvis", neck: "Neck1", "Head": "Head"} | dict(zip(spine, ("Spine1", "Spine2", "Chest")))
    parts = {"Shoulder": "Shoulder", "Arm": "Arm1", "ForeArm": "Arm2", "Hand": "Hand", "UpLeg": "Leg1", "Leg": "Leg2", "Foot": "Foot"}
    keep |= {f"{word}{old}": f"{new}{side}" for word, side in (("Left", "L"), ("Right", "R")) for old, new in parts.items()}
    return {prefix + old: new for old, new in keep.items()}


def both(joints):
    """Repete do lado direito as juntas do esquerdo (as que terminam em L)."""
    mirrored = {name[:-1] + "R": ((-at[0], *at[1:]), parent[:-1] + "R" if parent.endswith("L") else parent) for name, (at, parent) in joints.items() if name.endswith("L")}
    return joints | mirrored


def mutant():
    keep = {name: name for name in ("Pelvis", "Spine1", "Spine2", "Spine3", "Neck1", "Head", "Tongue1")}
    parts = {"Shoulder": "Shoulder", "Arm1": "Arm1", "Arm2": "Arm2", "Hand": "Hand", "Leg1": "Leg1", "Leg2": "Leg2", "Leg3": "Leg3", "Foot1": "Foot"}
    return keep | {f"{old}.{side}": f"{new}{side}" for side in SIDES for old, new in parts.items()}


def chains(root, groups):
    """{"ArmL": (20, 22)} vira Bone.020 -> ArmL1 e Bone.022 -> ArmL2."""
    return root | {f"Bone.{number:03}": f"{name}{index}" for name, numbers in groups.items() for index, number in enumerate(numbers, 1)}


def character(prefix="CC_Base_"):
    """Esqueletos do Character Creator."""
    keep = {"Hip": "Pelvis", "Waist": "Spine1", "Spine01": "Spine2", "Spine02": "Chest", "NeckTwist01": "Neck1", "Head": "Head"}
    parts = {"Clavicle": "Shoulder", "Upperarm": "Arm1", "Forearm": "Arm2", "Hand": "Hand", "Thigh": "Leg1", "Calf": "Leg2", "Foot": "Foot"}
    keep |= {f"{side}_{old}": f"{new}{side}" for side in SIDES for old, new in parts.items()}
    return {prefix + old: new for old, new in keep.items()}


LEGS = ("Pelvis", "Leg1L", "Leg1R", "Leg2L", "Leg2R")

# De cada monstro: a altura no jogo (a mesma de CreatureMeshes), os ossos que ficam e as animações.
# FromRest: a pele sai da pose de repouso, e não do primeiro quadro. Clothes: a cor e os ossos de cada
# peça de roupa, pintada por cima da pele.
RIGS = {
    "WatcherBody": {"Height": 8.8, "Bones": person(("Spine02", "Spine01", "Spine"), "neck"), "Clips": {"Run": "RunFast"}, "FromRest": True},
    "ManagerBody": {
        "Height": 9,
        "Bones": character(),
        "FromRest": True,
        # Estes ossos vêm com a junta no chão; quem está no lugar certo é o primeiro osso de torção de cada um.
        "Pivots": {"Pelvis": "CC_Base_Pelvis"}
        | {f"{new}{side}": f"CC_Base_{side}_{old}Twist01" for side in SIDES for new, old in (("Arm1", "Upperarm"), ("Arm2", "Forearm"), ("Leg1", "Thigh"), ("Leg2", "Calf"))},
        # Começo do nome do material e o que fazer com ele (ver repaint).
        "Materials": {"Std_Skin": "Pale", "Open_collar": "Suit", "Scrub_Pants": (0.012, 0.012, 0.015), "Sole": (0.006, 0.006, 0.006), "Shoe": (0.01, 0.01, 0.01), "Laces": (0.006, 0.006, 0.006)},
    },
    "StockerBody": {
        "Height": 8.4,
        # Onde fica cada junta no arquivo, e de qual osso ela sai.
        "Joints": both({
            "Pelvis": ((0, 0.05, 0.93), ""),
            "Spine1": ((0, 0.07, 1.06), "Pelvis"),
            "Chest": ((0, 0.06, 1.25), "Spine1"),
            "Neck1": ((0, 0.06, 1.52), "Chest"),
            "Head": ((0, 0.03, 1.61), "Neck1"),
            "Arm1L": ((0.2, 0.11, 1.44), "Chest"),
            "Arm2L": ((0.42, 0.1, 1.22), "Arm1L"),
            "HandL": ((0.6, -0.02, 1.04), "Arm2L"),
            "Leg1L": ((0.11, 0.03, 0.86), "Pelvis"),
            "Leg2L": ((0.17, 0.1, 0.57), "Leg1L"),
            "FootL": ((0.17, 0.12, -0.2), "Leg2L"),
        }),
        "Ends": both({"HandL": ((0.68, -0.06, 0.9), ""), "FootL": ((0.18, 0.08, -0.33), "")}) | {"Head": ((0, 0.03, 1.78), "")},
        "Clothes": {"Calça": ((0.02, 0.02, 0.024), LEGS), "Colete": ((0.006, 0.034, 0.015), ("Spine1", "Chest"))},
    },
    "Queue": {"Height": 9.5, "Bones": mutant(), "Clips": {"Idle": "IdleComplete", "Walk": "Walk_InPlace", "Run": "Run_InPlace"}},
    "Crawler": {
        "Height": 3.2,
        "Bones": chains(
            {"_rootJoint": "Root", "Bone": "Head", "Bone.005": "Neck", "Bone.007": "Chest", "Bone.008": "Back", "Bone.009": "Waist", "Bone.010": "Hips"},
            {"ArmL": (20, 22, 24), "ArmR": (52, 54, 56), "LegL": (13, 14, 16), "LegR": (76, 77, 79)},
        ),
    },
    "Cargo": {
        "Height": 3.6,
        "Bones": chains(
            {"Bone": "Head"},
            {f"Leg{index + 1}_": range(2 + index * 4, 6 + index * 4) for index in range(5)} | {"Tongue": (22, 23)},
        ),
    },
}
# Do Blender para o Roblox, depois de importado: de frente para -Z.
AXES = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))


def plain_name(name):
    """Tira o prefixo e o número que o Sketchfab põe em cada osso."""
    return re.sub(r"_\d+$", "", name.removeprefix("Base "))


def pick_bones(armature, wanted):
    """Nome novo de cada osso; os que saem ficam com o antepassado mais próximo que fica."""
    kept = {bone.name: wanted[plain_name(bone.name)] for bone in armature.data.bones if plain_name(bone.name) in wanted}
    if len(kept) != len(wanted):
        raise RuntimeError(f"faltam ossos: {sorted(set(wanted) - {plain_name(name) for name in kept})}")
    first = next(bone.name for bone in armature.data.bones if bone.name in kept)
    owner = {}
    for bone in armature.data.bones:
        above = bone
        while above and above.name not in kept:
            above = above.parent
        owner[bone.name] = kept[above.name if above else first]
    parents = {}
    for name, new in kept.items():
        above = armature.data.bones[name].parent
        parents[new] = owner[above.name] if above and any(up.name in kept for up in [above, *above.parent_recursive]) else None
    return kept, owner, parents


def read_pose(armature, kept):
    bpy.context.view_layer.update()
    return {new: armature.matrix_world @ armature.pose.bones[name].matrix for name, new in kept.items()}


def sample(armature, kept, wanted):
    data = armature.animation_data
    if data:
        for track in data.nla_tracks:
            track.mute = True
    clips = {}
    for clip, ending in wanted.items():
        action = next(action for action in bpy.data.actions if ending in action.name)
        data.action = action
        if action.slots:
            data.action_slot = action.slots[0]
        start, end = action.frame_range
        poses = []
        for index in range(FRAMES):
            at = start + (end - start) * index / FRAMES
            bpy.context.scene.frame_set(int(at), subframe=at % 1)
            poses.append(read_pose(armature, kept))
        clips[clip] = {"Seconds": (end - start) / bpy.context.scene.render.fps, "Poses": poses}
    return clips


def convert(clip, base, fit, parents, from_rest):
    """Giro de cada osso em relação ao de cima, a partir da pose parada, já nos eixos do Roblox."""
    frames, drift = [], []
    back = {bone: (fit @ matrix).inverted() for bone, matrix in base.items()}
    for pose in clip["Poses"]:
        frames.append({bone: fit @ matrix @ back[bone] for bone, matrix in pose.items()})
    root = next(bone for bone, parent in parents.items() if parent is None)
    head = fit @ base[root].to_translation()
    moves = [frame[root] @ head - head for frame in frames]
    # Um passo inteiro no lugar: tira o avanço constante, que no jogo é a raiz que faz.
    step = (moves[-1] - moves[0]) / (FRAMES - 1)
    moves = [move - Vector((step.x, step.y, 0)) * index for index, move in enumerate(moves)]
    if from_rest:
        # O repouso pode estar em outra altura: o pé mais baixo volta para o chão, e o corpo, para o meio.
        ground = [fit @ base[bone].to_translation() for bone in parents if bone.startswith("Foot")]
        low = min((frame[bone] @ at).z - at.z for frame in frames for bone, at in zip([bone for bone in parents if bone.startswith("Foot")], ground))
        middle = sum(moves, Vector()) / len(moves)
        moves = [move - Vector((middle.x, middle.y, low)) for move in moves]
    axes = AXES.to_quaternion()
    result = {"Seconds": round(clip["Seconds"], 3), "Root": root, "Bones": {}}
    result["Move"] = [[round(value, 3) for value in AXES @ move] for move in moves]
    for bone, parent in parents.items():
        keys = []
        for frame in frames:
            own = frame[bone].to_quaternion()
            if parent:
                own = frame[parent].to_quaternion().inverted() @ own
            turn = axes @ own @ axes.inverted()
            if keys and turn.dot(Quaternion(keys[-1])) < 0:
                turn.negate()
            keys.append([round(value, 4) for value in turn])
        result["Bones"][bone] = keys
        if parent:
            joint = fit @ base[bone].to_translation()
            drift.append(max((frame[parent] @ joint - frame[bone] @ joint).length for frame in frames))
    feet = [bone for bone in parents if bone.startswith("Foot")]
    if feet:
        joint = fit @ base[feet[0]].to_translation()
        reach = [(frame[feet[0]] @ joint).y - step.y * index for index, frame in enumerate(frames)]
        result["Stride"] = round((max(reach) - min(reach)) * 2, 2)
    print(f"[monstros]   {clip['Seconds']:.2f} s, passada {result.get('Stride')}, avanço {step.y * FRAMES:.2f}, juntas esticam até {max(drift):.2f}")
    return result


def merge_weights(item, owner):
    """Passa o peso dos ossos que saem para os que ficam, com até 4 por ponto."""
    names = {group.index: owner[group.name] for group in item.vertex_groups if group.name in owner}
    weights = []
    for vertex in item.data.vertices:
        total = {}
        for element in vertex.groups:
            if element.group in names:
                bone = names[element.group]
                total[bone] = total.get(bone, 0) + element.weight
        best = sorted(total.items(), key=lambda pair: -pair[1])[:4]
        weights.append(best)
    item.vertex_groups.clear()
    groups = {bone: item.vertex_groups.new(name=bone) for bone in dict.fromkeys(owner.values())}
    loose = 0
    for index, best in enumerate(weights):
        amount = sum(weight for _, weight in best)
        if amount <= 0:
            loose += 1
            continue
        for bone, weight in best:
            groups[bone].add([index], weight / amount, "REPLACE")
    if loose:
        print(f"[monstros]   {loose} pontos sem osso")


def build_armature(item, name, base, fit, parents):
    data = bpy.data.armatures.new(f"{name}Rig")
    armature = bpy.data.objects.new(f"{name}Rig", data)
    bpy.context.collection.objects.link(armature)
    bpy.ops.object.select_all(action="DESELECT")
    armature.select_set(True)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    for bone in parents:
        edit = data.edit_bones.new(bone)
        edit.head = fit @ base[bone].to_translation()
        # Todos no mesmo sentido: os eixos ficam iguais, e os giros, simples.
        edit.tail = edit.head + Vector((0, 0, 0.2))
    for bone, parent in parents.items():
        if parent:
            data.edit_bones[bone].parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    item.parent = armature
    modifier = item.modifiers.new("Esqueleto", "ARMATURE")
    modifier.object = armature
    return armature


def rest(armature):
    if armature.animation_data:
        armature.animation_data.action = None
        for track in armature.animation_data.nla_tracks:
            track.mute = True
    for bone in armature.pose.bones:
        bone.matrix_basis = Matrix()
    bpy.context.view_layer.update()


def weigh(item, joints, ends):
    """Peso de cada ponto pela distância aos ossos; joints e ends já no tamanho da malha."""
    points = np.empty(len(item.data.vertices) * 3)
    item.data.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)
    names, distances = [], []
    for name, (at, _) in joints.items():
        targets = [other for other, parent in joints.values() if parent == name] + ([ends[name][0]] if name in ends else [])
        near = np.full(len(points), np.inf)
        for target in targets:
            start, along = np.array(at), np.array(target) - np.array(at)
            amount = np.clip((points - start) @ along / max(along @ along, 1e-9), 0, 1)
            near = np.minimum(near, np.linalg.norm(points - start - amount[:, None] * along, axis=1))
        names.append(name)
        distances.append(near)
    power = 1 / np.maximum(np.array(distances), 0.02) ** 7
    item.vertex_groups.clear()
    groups = [item.vertex_groups.new(name=name) for name in names]
    for index, column in enumerate(power.T):
        best = np.argsort(-column)[:4]
        total = column[best].sum()
        for which in best:
            if column[which] / total > 0.02:
                groups[which].add([index], float(column[which] / total), "REPLACE")


def repaint(item, changes):
    """Troca a cor de materiais inteiros. Pale tira o vermelho da pele; Suit é um terno com camisa e gravata."""
    for material in item.data.materials:
        change = next((change for start, change in changes.items() if material and material.name.startswith(start)), None)
        if change is None:
            continue
        nodes, links = material.node_tree.nodes, material.node_tree.links
        shader = next(node for node in nodes if node.type == "BSDF_PRINCIPLED")
        color = shader.inputs["Base Color"]

        def math_node(kind, first, second):
            node = nodes.new("ShaderNodeMath")
            node.operation = kind
            for slot, value in enumerate((first, second)):
                if isinstance(value, (int, float)):
                    node.inputs[slot].default_value = value
                elif value is not None:
                    links.new(value, node.inputs[slot])
            return node.outputs[0]

        def mix(amount, below, above):
            node = nodes.new("ShaderNodeMix")
            node.data_type = "RGBA"
            links.new(amount, node.inputs[0])
            for slot, value in ((6, below), (7, above)):
                if isinstance(value, tuple):
                    node.inputs[slot].default_value = (*value, 1)
                else:
                    links.new(value, node.inputs[slot])
            return node.outputs[2]

        if change == "Pale":
            # Sangue e feridas viram manchas escuras em pele de cera: o Roblox não aceita o resto.
            grey = nodes.new("ShaderNodeHueSaturation")
            grey.inputs["Saturation"].default_value = 0.22
            grey.inputs["Value"].default_value = 1.5
            links.new(color.links[0].from_socket, grey.inputs["Color"])
            links.new(grey.outputs[0], color)
        elif change == "Suit":
            place = nodes.new("ShaderNodeSeparateXYZ")
            links.new(nodes.new("ShaderNodeNewGeometry").outputs["Position"], place.inputs[0])
            side, front, up = math_node("ABSOLUTE", place.outputs[0], None), math_node("LESS_THAN", place.outputs[1], 0.6), place.outputs[2]
            # O decote abre para cima, em V, do botão ao colarinho.
            opening = math_node("MINIMUM", math_node("MULTIPLY", math_node("SUBTRACT", up, 1.3), 0.3), 0.55)
            shirt = math_node("MULTIPLY", math_node("LESS_THAN", side, opening), front)
            tie = math_node("MULTIPLY", math_node("LESS_THAN", side, 0.12), shirt)
            links.new(mix(tie, mix(shirt, (0.014, 0.014, 0.018), (0.5, 0.48, 0.42)), (0.16, 0.008, 0.012)), color)
        else:
            for link in list(color.links):
                links.remove(link)
            color.default_value = (*change, 1)


def dress(item, clothes):
    """Pinta a roupa nas faces dos ossos dados e a afasta um pouco da pele."""
    mesh = item.data
    names = {group.index: group.name for group in item.vertex_groups}
    owner = [names[max(vertex.groups, key=lambda element: element.weight).group] if vertex.groups else "" for vertex in mesh.vertices]
    if not mesh.materials:
        mesh.materials.append(bpy.data.materials.new("Pele"))
    for label, (color, bones) in clothes.items():
        material = bpy.data.materials.new(label)
        material.use_nodes = True
        nodes, links = material.node_tree.nodes, material.node_tree.links
        noise, ramp = nodes.new("ShaderNodeTexNoise"), nodes.new("ShaderNodeValToRGB")
        noise.inputs["Scale"].default_value = 3
        noise.inputs["Detail"].default_value = 8
        # Pano gasto e manchado.
        ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.35, 0.65
        ramp.color_ramp.elements[0].color = (*(part * 0.35 for part in color), 1)
        ramp.color_ramp.elements[1].color = (*(part * 1.5 for part in color), 1)
        links.new(noise.outputs[0], ramp.inputs[0])
        links.new(ramp.outputs[0], next(node for node in nodes if node.type == "BSDF_PRINCIPLED").inputs["Base Color"])
        mesh.materials.append(material)
        slot = len(mesh.materials) - 1
        inside, outside = set(), set()
        for face in mesh.polygons:
            if all(owner[index] in bones for index in face.vertices):
                face.material_index = slot
                inside.update(face.vertices)
            else:
                outside.update(face.vertices)
        for index in inside - outside:
            vertex = mesh.vertices[index]
            vertex.co += vertex.normal * 0.06


def prepare_rig(name, rig):
    prepare.prepare_scene()
    prepare.load(prepare.find_file(prepare.NAMES[name]))
    bpy.context.view_layer.update()
    joints = rig.get("Joints")
    from_rest = rig.get("FromRest", False)
    source = list(bpy.data.objects)
    if joints:
        base = {bone: Matrix.Translation(at) for bone, (at, _) in joints.items()}
        parents = {bone: parent or None for bone, (_, parent) in joints.items()}
        item = prepare.join(name, keep=True)
        clips = {}
    else:
        armature = next(item for item in bpy.data.objects if item.type == "ARMATURE")
        kept, owner, parents = pick_bones(armature, rig["Bones"])
        if from_rest:
            rest(armature)
        base = read_pose(armature, kept)
        places = {plain_name(bone.name): armature.matrix_world @ bone.matrix for bone in armature.pose.bones}
        base |= {bone: places[source] for bone, source in rig.get("Pivots", {}).items()}
        # A malha é copiada na pose parada antes de percorrer as animações.
        item = prepare.join(name, keep=True)
        clips = sample(armature, kept, rig.get("Clips", {}))
    for old in source:
        bpy.data.objects.remove(old)
    turn = prepare.crop(item, name)
    fit = Matrix.Scale(rig["Height"], 4) @ prepare.normalize(item) @ turn
    item.data.transform(Matrix.Scale(rig["Height"], 4))
    total = prepare.reduce(item)
    if joints:
        place = lambda table: {bone: (tuple(fit @ Vector(at)), parent) for bone, (at, parent) in table.items()}
        weigh(item, place(joints), place(rig["Ends"]))
    else:
        merge_weights(item, owner)
    dress(item, rig.get("Clothes", {}))
    repaint(item, rig.get("Materials", {}))
    prepare.paint(item, name)
    item.name = item.data.name = name
    print(f"[monstros] {name}: {total} -> {prepare.count(item)} triângulos, {len(parents)} ossos", flush=True)
    result = {clip: convert(data, base, fit, parents, from_rest) for clip, data in clips.items()}
    (prepare.READY / f"{name}-clips.json").write_text(json.dumps(result), encoding="utf-8")
    armature = build_armature(item, name, base, fit, parents)
    bpy.ops.object.select_all(action="DESELECT")
    item.select_set(True)
    armature.select_set(True)
    prepare.export(prepare.READY / f"{name}-rig.glb")
    test_bend(item, armature, name)


def test_bend(item, armature, name):
    """Foto com um osso dobrado, para ver se a pele acompanha."""
    bone = next(bone for bone in armature.pose.bones if bone.name in ("Arm1L", "ArmL1", "Leg1_1"))
    bone.rotation_mode = "XYZ"
    bone.rotation_euler = (0.7, 0, 0.5)
    bpy.context.view_layer.update()
    item.name = f"{name}-dobrado"
    prepare.photograph(item)


def write_clips():
    lines = [
        "--!strict",
        "-- Gerado por tools/monsters/rig.py: não edite. Giros (w, x, y, z) de cada osso em relação ao de cima,",
        "-- e o deslocamento da raiz, em studs. Stride é quanto se anda em um ciclo, para o pé não escorregar.",
        "export type Clip = {",
        "\tSeconds: number,",
        "\tStride: number?,",
        "\tRoot: string,",
        "\tMove: { { number } },",
        "\tBones: { [string]: { { number } } },",
        "}",
        "",
        "local Clips: { [string]: { [string]: Clip } } = {",
    ]

    def table(rows):
        return "{ " + ", ".join("{ " + ", ".join(f"{value:g}" for value in row) + " }" for row in rows) + " }"

    # Person é a caminhada do ManThing, que foi o corpo do Vigia: serve às pernas de quem não trouxe uma.
    for name in ["Person", *RIGS]:
        path = prepare.READY / f"{name}-clips.json"
        clips = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
        if not clips:
            continue
        lines.append(f"\t{name} = {{")
        for clip, data in clips.items():
            lines.append(f"\t\t{clip} = {{")
            lines.append(f"\t\t\tSeconds = {data['Seconds']}, Stride = {data.get('Stride') or 'nil'}, Root = \"{data['Root']}\",")
            lines.append(f"\t\t\tMove = {table(data['Move'])},")
            lines.append("\t\t\tBones = {")
            for bone, keys in data["Bones"].items():
                lines.append(f"\t\t\t\t{bone} = {table(keys)},")
            lines.append("\t\t\t},")
            lines.append("\t\t},")
        lines.append("\t},")
    lines += ["}", "", "return table.freeze(Clips)", ""]
    CLIPS.write_text("\n".join(lines), encoding="utf-8", newline="\n")


def merge(names):
    prepare.prepare_scene()
    for name in names:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(prepare.READY / f"{name}-rig.glb"))
        for item in set(bpy.data.objects) - before:
            if item.type == "ARMATURE":
                # O Studio confunde ossos de mesmo nome entre modelos; o CreatureRig ignora o prefixo.
                for bone in item.data.bones:
                    bone.name = f"{name}_{bone.name}"
            elif item.type == "MESH" and item.parent is None:
                bpy.data.objects.remove(item)
    bpy.ops.object.select_all(action="DESELECT")
    for item in bpy.data.objects:
        if item.type == "ARMATURE" or item.parent:
            item.select_set(True)
    prepare.export(OUTPUT)
    write_clips()
    print(f"[monstros] {OUTPUT}: {OUTPUT.stat().st_size // 1024} KB; {CLIPS.name}: {CLIPS.stat().st_size // 1024} KB")


if __name__ == "__main__":
    only = [name for name in prepare.ONLY if name != "juntar"]
    if "juntar" not in prepare.ONLY:
        for name in only or RIGS:
            prepare_rig(name, RIGS[name])
    if not only or "juntar" in prepare.ONLY:
        merge(only or RIGS)
