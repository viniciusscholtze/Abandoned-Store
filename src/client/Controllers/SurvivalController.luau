--!strict
--[[
	Cair e morrer, do ponto de vista deste jogador: a contagem de quem está caído, o aviso sobre os
	colegas que precisam de ajuda e a câmera que acompanha os outros depois da morte.
	O estado vem do servidor em Player.State (ver SurvivalService).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)

local SurvivalController = {}

-- Distância da câmera ao colega acompanhado.
local WATCH_MIN, WATCH_MAX = 9, 14
local NEXT_KEYS = { Enum.KeyCode.Q, Enum.KeyCode.ButtonR1 }

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local ownMinZoom, ownMaxZoom = localPlayer.CameraMinZoomDistance, localPlayer.CameraMaxZoomDistance

local panel: Frame
local title: TextLabel
local detail: TextLabel
local nextButton: TextButton
local watched: Player? = nil

local function createPanel()
	local function line(order: number, font: Font, size: number, color: Color3): TextLabel
		return Create("TextLabel", {
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, size + 6),
			BackgroundTransparency = 1,
			FontFace = font,
			TextSize = size,
			TextColor3 = color,
			Text = "",
		})
	end
	title = line(1, Theme.Bold, 34, Theme.Warning)
	detail = line(2, Theme.Regular, 20, Theme.Light)
	nextButton = Create("TextButton", {
		LayoutOrder = 3,
		Size = UDim2.fromOffset(170, 40),
		BackgroundColor3 = Theme.Paper,
		FontFace = Theme.Bold,
		TextSize = 18,
		TextColor3 = Theme.Ink,
		Text = `{Text.get("dead.next")}  [Q]`,
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	panel = Create("Frame", {
		Name = "Survival",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.16, 0),
		Size = UDim2.fromOffset(460, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		Visible = false,
		Parent = playerGui:WaitForChild("MainHUD"),
	}, {
		Create("UICorner", { CornerRadius = Theme.Corner }),
		Create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12) }),
		Create("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		title,
		detail,
		nextButton,
	})
	ScreenScale.attach(panel)
end

-- Quem ainda dá para acompanhar, em ordem fixa.
local function getWatchable(): { Player }
	local result: { Player } = {}
	for _, player in Players:GetPlayers() do
		if player ~= localPlayer and player:GetAttribute("State") ~= "Dead" and player.Character then
			table.insert(result, player :: Player)
		end
	end
	table.sort(result, function(a: Player, b: Player)
		return a.UserId < b.UserId
	end)
	return result
end

local function watch(player: Player?)
	watched = player
	detail.Text = if player then Text.get("dead.watching", { name = player.DisplayName }) else Text.get("dead.alone")
	local humanoid = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		localPlayer.CameraMode = Enum.CameraMode.Classic
		localPlayer.CameraMaxZoomDistance = WATCH_MAX
		localPlayer.CameraMinZoomDistance = WATCH_MIN
		workspace.CurrentCamera.CameraSubject = humanoid
	end
end

local function watchNext()
	local options = getWatchable()
	local index = if watched then table.find(options, watched) or 0 else 0
	nextButton.Visible = #options > 1
	watch(options[index % math.max(1, #options) + 1])
end

-- De volta à primeira pessoa, no próprio corpo.
local function stopWatching()
	if not watched then
		return
	end
	watched = nil
	localPlayer.CameraMinZoomDistance = ownMinZoom
	localPlayer.CameraMaxZoomDistance = ownMaxZoom
	localPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		workspace.CurrentCamera.CameraSubject = humanoid
	end
end

local function showCountdown()
	while localPlayer:GetAttribute("State") == "Downed" do
		local left = (localPlayer:GetAttribute("DownedUntil") or 0) :: number - workspace:GetServerTimeNow()
		local canRecover = localPlayer:GetAttribute("CanRecover") == true
		local hasTeam = false
		for _, player in Players:GetPlayers() do
			hasTeam = hasTeam or (player ~= localPlayer and player:GetAttribute("State") == "Active")
		end
		detail.Text = if canRecover
			then Text.get("downed.recover")
			elseif hasTeam then Text.get("downed.wait", { seconds = math.max(0, math.ceil(left)) })
			else Text.get("downed.last")
		task.wait(0.2)
	end
end

local function update()
	local state = localPlayer:GetAttribute("State")
	panel.Visible = state == "Downed" or state == "Dead"
	nextButton.Visible = false
	if state == "Downed" then
		title.Text = Text.get("downed.title")
		task.spawn(showCountdown)
	elseif state == "Dead" then
		title.Text = Text.get("dead.title")
		watchNext()
	else
		stopWatching()
	end
end

-- Aviso que atravessa paredes sobre quem precisa de ajuda.
local function addMarker(point: Instance)
	local owner = Players:GetPlayerByUserId((point:GetAttribute("OwnerId") or 0) :: number)
	if not owner or owner == localPlayer then
		return
	end
	local label = Create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		FontFace = Theme.Bold,
		TextSize = 17,
		TextColor3 = Theme.Warning,
		Text = Text.get("downed.marker", { name = owner.DisplayName }),
	}, { Create("UICorner", { CornerRadius = Theme.Corner }) })
	Create("BillboardGui", {
		Name = "RescueMarker",
		AlwaysOnTop = true,
		Size = UDim2.fromOffset(190, 30),
		StudsOffsetWorldSpace = Vector3.new(0, 3, 0),
		Parent = point,
	}, { label })
end

function SurvivalController.Start()
	createPanel()
	nextButton.Activated:Connect(watchNext)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if localPlayer:GetAttribute("State") == "Dead" and table.find(NEXT_KEYS, input.KeyCode) then
			watchNext()
		end
	end)
	localPlayer:GetAttributeChangedSignal("State"):Connect(update)
	update()

	-- O colega acompanhado também pode morrer ou sair.
	local function refresh()
		if localPlayer:GetAttribute("State") == "Dead" and not (watched and table.find(getWatchable(), watched)) then
			watchNext()
		end
	end
	local function track(player: Player)
		player:GetAttributeChangedSignal("State"):Connect(refresh)
	end
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(function()
		task.defer(refresh)
	end)
	for _, player in Players:GetPlayers() do
		track(player)
	end

	local folder = workspace:WaitForChild("Downed", 30)
	if folder then
		folder.ChildAdded:Connect(addMarker)
		for _, point in folder:GetChildren() do
			addMarker(point)
		end
	end
end

return SurvivalController
