"""Prepara os monstros de corpo inteiro com esqueleto, para se mexerem no jogo.

Usa os mesmos passos do prepare.py (malha, textura e tamanho) e ainda:
- junta os ossos miúdos (dedos, pontas) aos vizinhos, e dá nomes simples aos que ficam;
- grava as animações que vieram no arquivo em src/shared/Modules/CreatureClips.luau;
- junta tudo em build/monstros/MonstersRigged.glb, para importar no Studio de uma vez.

Os que não trazem animação (Rastejante e Carga) são animados por conta no CreatureRig.

Uso: blender --background --factory-startup --python-exit-code 1 --python tools/monsters/rig.py
     [-- Queue Cargo | juntar]
"""
import json
import re
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Quaternion, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import prepare  # noqa: E402

OUTPUT = prepare.FOLDER / "MonstersRigged.glb"
CLIPS = prepare.ROOT / "src" / "shared" / "Modules" / "CreatureClips.luau"
FRAMES = 16

SIDES = ("L", "R")


def human():
    keep = {"HumanPelvis": "Pelvis", "HumanSpine1": "Spine1", "HumanSpine2": "Spine2", "HumanSpine3": "Spine3"}
    keep |= {"HumanRibcage": "Chest", "HumanHead": "Head"} | {f"HumanNeck{index}": f"Neck{index}" for index in range(1, 5)}
    parts = {"Thigh": "Leg1", "Calf": "Leg2", "Foot": "Foot", "Collarbone": "Shoulder", "Upperarm1": "Arm1", "Forearm1": "Arm2", "Palm": "Hand"}
    return keep | {f"Human{side}{old}": f"{new}{side}" for side in SIDES for old, new in parts.items()}


def mutant():
    keep = {name: name for name in ("Pelvis", "Spine1", "Spine2", "Spine3", "Neck1", "Head", "Tongue1")}
    parts = {"Shoulder": "Shoulder", "Arm1": "Arm1", "Arm2": "Arm2", "Hand": "Hand", "Leg1": "Leg1", "Leg2": "Leg2", "Leg3": "Leg3", "Foot1": "Foot"}
    return keep | {f"{old}.{side}": f"{new}{side}" for side in SIDES for old, new in parts.items()}


def chains(root, groups):
    """{"ArmL": (20, 22)} vira Bone.020 -> ArmL1 e Bone.022 -> ArmL2."""
    return root | {f"Bone.{number:03}": f"{name}{index}" for name, numbers in groups.items() for index, number in enumerate(numbers, 1)}


# De cada monstro: a altura no jogo (a mesma de CreatureMeshes), os ossos que ficam e as animações.
RIGS = {
    "WatcherBody": {"Height": 9.2, "Bones": human(), "Clips": {"Walk": "Walk"}},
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


def convert(clip, base, fit, parents):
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


def prepare_rig(name, rig):
    prepare.prepare_scene()
    prepare.load(prepare.find_file(prepare.NAMES[name]))
    bpy.context.view_layer.update()
    armature = next(item for item in bpy.data.objects if item.type == "ARMATURE")
    kept, owner, parents = pick_bones(armature, rig["Bones"])
    base = read_pose(armature, kept)
    # A malha é copiada na pose parada antes de percorrer as animações.
    source = list(bpy.data.objects)
    item = prepare.join(name, keep=True)
    clips = sample(armature, kept, rig.get("Clips", {}))
    for old in source:
        bpy.data.objects.remove(old)
    turn = prepare.crop(item, name)
    fit = Matrix.Scale(rig["Height"], 4) @ prepare.normalize(item) @ turn
    item.data.transform(Matrix.Scale(rig["Height"], 4))
    total = prepare.reduce(item)
    merge_weights(item, owner)
    prepare.paint(item, name)
    item.name = item.data.name = name
    print(f"[monstros] {name}: {total} -> {prepare.count(item)} triângulos, {len(parents)} ossos", flush=True)
    result = {clip: convert(data, base, fit, parents) for clip, data in clips.items()}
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

    for name in RIGS:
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


def merge():
    prepare.prepare_scene()
    for name in RIGS:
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
    only = prepare.ONLY
    if only != ["juntar"]:
        for name in only or RIGS:
            prepare_rig(name, RIGS[name])
    if not only or only == ["juntar"]:
        merge()
