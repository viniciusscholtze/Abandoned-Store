--!strict
--[[
	Move os ossos dos monstros esculpidos de corpo inteiro (peça Sculpt com Bones). O Vigia e A Fila
	usam as animações que vieram com o modelo (Modules/CreatureClips); o Rastejante e a Carga, e as
	poses paradas, são calculados aqui. Quem chama é o CreatureController, a cada quadro.

	Todo giro é em relação ao osso de cima e nos eixos da criatura: X para a direita, Y para cima e
	-Z para a frente. O nome de cada osso vem de tools/monsters/rig.py.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureClips = require(ReplicatedStorage.Modules.CreatureClips)

local CreatureRig = {}

type Joint = { Bone: Bone, Axes: CFrame, At: Vector3 }
type Track = { Seconds: number, Stride: number, Root: string, Turns: { [string]: { CFrame } }, Moves: { Vector3 } }
type Pose = { [string]: CFrame }
export type Rig = {
	Name: string, -- da criatura
	Joints: { [string]: Joint },
	Tracks: { [string]: Track },
	Phase: number, -- da passada, em ciclos
	Speed: number, -- suavizada
	Seed: number, -- para duas iguais não se moverem juntas
	Sculpt: BasePart,
	HeadTurn: CFrame?, -- quanto o osso da cabeça girou, em volta do lugar dele
}

-- Studs andados por ciclo, dos que não têm animação gravada.
local STRIDES = { Crawler = 6, Cargo = 4.5 } :: { [string]: number }
local CARGO_LEGS = 5
local RUN_SPEED = 13 -- a partir daqui A Fila corre
local SPEED_RESPONSE = 9

local function pitch(angle: number): CFrame
	return CFrame.Angles(angle, 0, 0)
end

local function yaw(angle: number): CFrame
	return CFrame.Angles(0, angle, 0)
end

local function roll(angle: number): CFrame
	return CFrame.Angles(0, 0, angle)
end

-- As animações viram CFrames uma vez só.
local function loadTracks(sculptOf: string): { [string]: Track }
	local tracks: { [string]: Track } = {}
	for name, clip in CreatureClips[sculptOf] or {} do
		local turns = {}
		for bone, keys in clip.Bones do
			local frames = {}
			for index, key in keys do
				frames[index] = CFrame.new(0, 0, 0, key[2], key[3], key[4], key[1])
			end
			turns[bone] = frames
		end
		local moves = {}
		for index, move in clip.Move do
			moves[index] = Vector3.new(move[1], move[2], move[3])
		end
		tracks[name] = { Seconds = clip.Seconds, Stride = clip.Stride or 1, Root = clip.Root, Turns = turns, Moves = moves }
	end
	return tracks
end
local TRACKS = { Watcher = loadTracks("WatcherBody"), Queue = loadTracks("Queue") } :: { [string]: { [string]: Track } }

-- nil se a criatura não tem ossos.
function CreatureRig.new(model: Model): Rig?
	local sculpt = model:FindFirstChild("Sculpt", true)
	if not (sculpt and sculpt:IsA("BasePart")) or not sculpt:FindFirstChildWhichIsA("Bone", true) then
		return nil
	end
	local joints: { [string]: Joint } = {}
	local function visit(parent: Instance, rest: CFrame)
		for _, child in parent:GetChildren() do
			if child:IsA("Bone") then
				local own = rest * child.CFrame
				local name = child.Name:gsub("^%a+_", "") -- "Queue_Head"
				joints[name] = { Bone = child, Axes = own.Rotation, At = own.Position }
				visit(child, own)
			end
		end
	end
	visit(sculpt, CFrame.identity)
	return {
		Name = model.Name,
		Joints = joints,
		Tracks = TRACKS[model.Name] or {},
		Phase = math.random(),
		Speed = 0,
		Seed = math.random() * 100,
		Sculpt = sculpt,
		HeadTurn = nil,
	}
end

local function turn(rig: Rig, name: string, rotation: CFrame, move: Vector3?)
	local joint = rig.Joints[name]
	if joint then
		local back = joint.Axes:Inverse()
		joint.Bone.Transform = back * (rotation + (move or Vector3.zero)) * joint.Axes
	end
end

local function sampleTrack(track: Track, phase: number, into: Pose, weight: number): Vector3
	local count = #track.Moves
	local at = phase % 1 * count
	local index = math.floor(at)
	local alpha = at - index
	local from, to = index % count + 1, (index + 1) % count + 1
	for bone, frames in track.Turns do
		local own = frames[from]:Lerp(frames[to], alpha)
		into[bone] = (into[bone] or CFrame.identity):Lerp(own, weight)
	end
	return track.Moves[from]:Lerp(track.Moves[to], alpha) * weight
end

local function add(pose: Pose, bone: string, rotation: CFrame)
	pose[bone] = (pose[bone] or CFrame.identity) * rotation
end

-- Um solavanco curto de vez em quando: 0 quase sempre, até 1.
local function jerk(time: number, rate: number): number
	local wave = math.sin(time * rate) * math.sin(time * rate * 0.37 + 1.3)
	return if wave > 0.82 then (wave - 0.82) / 0.18 * math.sin(time * 47) else 0
end

local function poseWatcher(rig: Rig, pose: Pose, time: number, moving: number): Vector3
	local still = 1 - moving
	local move = sampleTrack(rig.Tracks.Walk, rig.Phase, pose, moving)
	-- Parado, respira fundo, balança e a cabeça tomba de um lado para o outro, aos trancos.
	local breath = math.sin(time * 1.7)
	add(pose, "Spine1", pitch(0.05 * breath * still) * roll(0.05 * math.sin(time * 0.8)))
	add(pose, "Chest", pitch(0.05 * breath) * yaw(0.1 * math.sin(time * 0.6) * still))
	local tilt = math.sin(time * 0.55) + 0.5 * math.sin(time * 1.31)
	for index = 1, 4 do
		add(pose, `Neck{index}`, roll(0.13 * tilt) * pitch(0.05 * math.sin(time * 0.9 + index)) * yaw(0.12 * jerk(time, 1.9)))
	end
	add(pose, "Head", roll(0.2 * tilt + 0.4 * jerk(time + 4, 1.4)))
	-- Quanto mais rápido vem, mais os braços se esticam para a pessoa.
	local reach = math.clamp((rig.Speed - 7) / 6, 0, 1)
	for _, side in { "L", "R" } do
		local offset = if side == "L" then 0 else 2.1
		local sway = 0.09 * math.sin(time * 1.1 + offset) * still + 0.12 * jerk(time + offset, 1.1)
		add(pose, "Arm1" .. side, pitch(reach * 1.25 + sway))
		add(pose, "Arm2" .. side, pitch(reach * 0.2 + 0.16 * still * (1 + math.sin(time * 0.9 + offset))))
		add(pose, "Hand" .. side, pitch(0.25 * math.sin(time * 2.3 + offset)))
	end
	return move
end

local function poseQueue(rig: Rig, pose: Pose, time: number, moving: number): Vector3
	local idle, walk, run = rig.Tracks.Idle, rig.Tracks.Walk, rig.Tracks.Run
	sampleTrack(idle, time / idle.Seconds, pose, 1)
	local move = sampleTrack(if rig.Speed > RUN_SPEED then run else walk, rig.Phase, pose, moving)
	add(pose, "Head", roll(0.25 * jerk(time, 1.6)) * yaw(0.18 * math.sin(time * 0.9)))
	add(pose, "Tongue1", pitch(0.2 * math.sin(time * 6)))
	return move
end

-- Quem anda são as patas de aranha (ver SpiderLegs). Os braços de gente ficam erguidos, tentando
-- pegar alguém, e as pernas vão encolhidas sob o abdômen.
local function poseCrawler(rig: Rig, pose: Pose, time: number, moving: number): Vector3
	local still = 1 - moving
	for _, side in { "L", "R" } do
		local offset = if side == "L" then 0 else 1.9
		local grab = 0.5 + 0.5 * math.sin(time * (5 + moving * 9) + offset)
		add(pose, "Arm" .. side .. "1", pitch(0.75 + 0.3 * grab + 0.2 * jerk(time + offset, 2.1)))
		add(pose, "Arm" .. side .. "2", pitch(0.45 * grab))
		add(pose, "Arm" .. side .. "3", pitch(0.5 * (1 - grab)))
		add(pose, "Leg" .. side .. "1", pitch(-1.05 + 0.06 * math.sin(time * 2.2 + offset)))
	end
	local wave = rig.Phase * math.pi * 2
	add(pose, "Back", yaw(0.1 * math.sin(wave) * moving) * pitch(0.04 * math.sin(time * 1.6)))
	add(pose, "Waist", yaw(-0.14 * math.sin(wave + 0.8) * moving) * pitch(0.04 * math.sin(time * 1.6 + 0.7)))
	-- A cabeça gira demais, para e volta de uma vez.
	local twist = math.clamp(math.sin(time * 0.7) * 1.8, -1, 1)
	add(pose, "Head", roll(0.55 * twist * still + 0.35 * jerk(time, 2.3)) * yaw(0.2 * math.sin(time * 1.1)))
	return Vector3.zero
end

-- Cinco patas em roda, cada uma um pouco depois da vizinha.
local function poseCargo(rig: Rig, pose: Pose, time: number, moving: number): Vector3
	local still = 1 - moving
	for index = 1, CARGO_LEGS do
		local hip, knee = rig.Joints[`Leg{index}_1`], rig.Joints[`Leg{index}_3`]
		if hip and knee then
			local outward = Vector3.new(knee.At.X - hip.At.X, 0, knee.At.Z - hip.At.Z)
			local axis = (if outward.Magnitude > 0.05 then outward.Unit else Vector3.xAxis):Cross(Vector3.yAxis)
			local angle = (rig.Phase + index * 0.4) * math.pi * 2
			local lift = math.max(0, math.cos(angle)) * moving
			-- Parada, tamborila: uma pata de cada vez se ergue e bate.
			local tap = math.max(0, math.sin(time * 1.5 + index * 1.9)) ^ 8 * still
			add(pose, `Leg{index}_1`, yaw(math.sin(angle) * 0.4 * moving) * CFrame.fromAxisAngle(axis, lift * 0.35 + tap * 0.22))
			add(pose, `Leg{index}_3`, CFrame.fromAxisAngle(axis, lift * 0.3 + tap * 0.25 + 0.05 * math.sin(time * 1.3 + index)))
		end
	end
	add(pose, "Tongue1", pitch(0.35 * math.sin(time * 3.1)) * roll(0.3 * math.sin(time * 2.2)))
	add(pose, "Tongue2", pitch(0.45 * math.sin(time * 3.1 - 0.9)))
	return Vector3.new(0, 0.1 * math.sin(time * 1.5) * still + 0.16 * math.abs(math.sin(rig.Phase * math.pi * 4)) * moving, 0)
end

local POSES = { Watcher = poseWatcher, Queue = poseQueue, Crawler = poseCrawler, Cargo = poseCargo }
local ROOTS = { Watcher = "Pelvis", Queue = "Pelvis", Crawler = "Root", Cargo = "Head" } :: { [string]: string }

local function getStride(rig: Rig): number
	local name = if rig.Speed > RUN_SPEED and rig.Tracks["Run"] ~= nil then "Run" else "Walk"
	local track: Track? = rig.Tracks[name]
	return if track ~= nil then track.Stride else STRIDES[rig.Name] or 5
end

-- speed: studs por segundo que a criatura anda agora.
function CreatureRig.update(rig: Rig, speed: number, dt: number)
	local getPose = POSES[rig.Name]
	if not getPose then
		return
	end
	rig.Speed += (speed - rig.Speed) * math.min(1, dt * SPEED_RESPONSE)
	rig.Phase = (rig.Phase + rig.Speed * dt / getStride(rig)) % 1
	local pose: Pose = {}
	local move = getPose(rig, pose, os.clock() + rig.Seed, math.clamp(rig.Speed / 1.2, 0, 1))
	local head = rig.Joints["Head"]
	local headPose: CFrame? = pose["Head"]
	if head and headPose then
		rig.HeadTurn = CFrame.new(head.At) * (headPose :: CFrame) * CFrame.new(-head.At)
	end
	local root = ROOTS[rig.Name]
	pose[root] = pose[root] or CFrame.identity
	for bone, rotation in pose do
		turn(rig, bone, rotation, if bone == root then move else nil)
	end
end

-- Leva o que está preso ao rosto (olhos e presas do Rastejante) junto com o osso da cabeça.
function CreatureRig.followHead(rig: Rig, limb: Model)
	if rig.HeadTurn and rig.Name == "Crawler" then
		local frame = rig.Sculpt.CFrame
		limb:PivotTo(frame * rig.HeadTurn * frame:ToObjectSpace(limb:GetPivot()))
	end
end

return CreatureRig
