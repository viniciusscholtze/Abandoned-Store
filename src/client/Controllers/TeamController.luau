--!strict
-- Lista dos colegas e do que cada um está fazendo. Some quando se joga sozinho.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GameConfig = require(ReplicatedStorage.Configs.GameConfig)
local CarriedBoxes = require(ReplicatedStorage.Modules.CarriedBoxes)
local Text = require(ReplicatedStorage.Modules.Text)
local UI = script.Parent.Parent.UI
local Create = require(UI.Create)
local Panel = require(UI.Panel)
local ScreenScale = require(UI.ScreenScale)
local Theme = require(UI.Theme)

local TeamController = {}

local TITLE = { Font = Theme.Bold, Size = 14, Color = Theme.LightMuted }
local NAME = { Font = Theme.Bold, Size = 16, Color = Theme.Light }
local STATUS = { Font = Theme.Regular, Size = 15, Color = Theme.LightMuted }

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local STATES = { Downed = "team.downed", Dead = "team.dead" } :: { [string]: string }

local function getStatus(player: Player): string
	local stateKey = STATES[tostring(player:GetAttribute("State"))]
	if stateKey then
		return Text.get(stateKey)
	elseif player:GetAttribute("Hidden") then
		return Text.get("team.hidden")
	end
	local boxes = CarriedBoxes.decode(player:GetAttribute("CarriedBoxes"))
	if #boxes > 0 then
		return Text.get(if #boxes == 1 then "team.carryingOne" else "team.carrying", { count = #boxes })
	end
	local activity = player:GetAttribute("Activity")
	return if activity then Text.get("team.activity." .. tostring(activity)) else ""
end

local function createRow(player: Player): Frame
	local row, name, status = Panel.splitLine(1, 22, NAME, STATUS)
	row.Name = player.Name
	name.Text = player.DisplayName
	name.Size = UDim2.fromScale(0.55, 1)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local function update()
		status.Text = getStatus(player)
		status.TextColor3 = if player:GetAttribute("State") == "Downed" then Theme.Warning else STATUS.Color
	end
	for _, attribute in { "CarriedBoxes", "Activity", "State", "Hidden" } do
		player:GetAttributeChangedSignal(attribute):Connect(update)
	end
	update()
	return row
end

function TeamController.Start()
	local titleRow, title = Panel.splitLine(0, 20, TITLE, TITLE)
	local panel = Panel.dark("Team", 1, { titleRow })
	local holder = Create("Frame", {
		Name = "TeamHolder",
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.fromOffset(230, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = playerGui:WaitForChild("MainHUD"),
	}, { panel })
	ScreenScale.attach(holder)

	-- No toque, o canto de baixo é do analógico.
	local function place()
		local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		holder.Position = if isTouch then UDim2.new(0, 16, 0.55, 0) else UDim2.new(0, 16, 1, -16)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(place)
	place()

	local rows: { [Player]: Frame } = {}
	local function refresh()
		local count = #Players:GetPlayers()
		title.Text = Text.get("team.title", { count = count, max = GameConfig.MaxPlayers })
		holder.Visible = count > 1
	end
	local function add(player: Player)
		if player ~= localPlayer and not rows[player] then
			rows[player] = createRow(player)
			rows[player].Parent = panel
		end
		refresh()
	end
	Players.PlayerAdded:Connect(add)
	Players.PlayerRemoving:Connect(function(player: Player)
		if rows[player] then
			rows[player]:Destroy()
			rows[player] = nil
		end
		-- Quem sai ainda conta em GetPlayers durante este evento.
		task.defer(refresh)
	end)
	for _, player in Players:GetPlayers() do
		add(player)
	end
end

return TeamController
