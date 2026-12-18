-- WH panel for your own Roblox experience.
-- Install this LocalScript in StarterPlayer > StarterPlayerScripts.
-- Highlights other replicated Player.Character models, including through walls.
-- This does not work on characters that the client does not receive/replicate.

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local HIGHLIGHT_NAME = "EnemyWH"
local WH_ENABLED = true

local highlights = {}
local playerConnections = {}

--// GUI
local playerGui = LocalPlayer:WaitForChild("PlayerGui")

local oldGui = playerGui:FindFirstChild("WHPanel")
if oldGui then
    oldGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "WHPanel"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 20
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Main"
panel.Size = UDim2.fromOffset(250, 154)
panel.Position = UDim2.new(0, 24, 0.32, 0)
panel.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
panel.BorderSizePixel = 0
panel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 10)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(75, 85, 105)
panelStroke.Thickness = 1
panelStroke.Parent = panel

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 40)
header.BackgroundColor3 = Color3.fromRGB(35, 40, 51)
header.BorderSizePixel = 0
header.Parent = panel

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 10)
headerCorner.Parent = header

local headerCover = Instance.new("Frame")
headerCover.Size = UDim2.new(1, 0, 0, 10)
headerCover.Position = UDim2.new(0, 0, 1, -10)
headerCover.BackgroundColor3 = header.BackgroundColor3
headerCover.BorderSizePixel = 0
headerCover.Parent = header

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Position = UDim2.fromOffset(13, 0)
title.Size = UDim2.new(1, -26, 1, 0)
title.BackgroundTransparency = 1
title.Text = "WALLHACK"
title.TextColor3 = Color3.fromRGB(245, 247, 250)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local status = Instance.new("TextLabel")
status.Name = "Status"
status.Position = UDim2.fromOffset(14, 49)
status.Size = UDim2.new(1, -28, 0, 21)
status.BackgroundTransparency = 1
status.Text = "WH: ВКЛЮЧЕН"
status.TextColor3 = Color3.fromRGB(95, 220, 135)
status.Font = Enum.Font.GothamSemibold
status.TextSize = 13
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local countLabel = Instance.new("TextLabel")
countLabel.Name = "PlayerCount"
countLabel.Position = UDim2.fromOffset(14, 72)
countLabel.Size = UDim2.new(1, -28, 0, 18)
countLabel.BackgroundTransparency = 1
countLabel.Text = "Подсвечено игроков: 0"
countLabel.TextColor3 = Color3.fromRGB(190, 197, 210)
countLabel.Font = Enum.Font.Gotham
countLabel.TextSize = 12
countLabel.TextXAlignment = Enum.TextXAlignment.Left
countLabel.Parent = panel

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "ToggleWH"
toggleButton.Position = UDim2.fromOffset(13, 103)
toggleButton.Size = UDim2.new(1, -26, 0, 37)
toggleButton.BackgroundColor3 = Color3.fromRGB(170, 45, 50)
toggleButton.BorderSizePixel = 0
toggleButton.Text = "ВЫКЛЮЧИТЬ WH"
toggleButton.TextColor3 = Color3.new(1, 1, 1)
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 12
toggleButton.AutoButtonColor = true
toggleButton.Parent = panel

local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 7)
buttonCorner.Parent = toggleButton

--// WH logic
local function removeESP(player)
    local highlight = highlights[player]
    if highlight then
        highlight:Destroy()
        highlights[player] = nil
    end
end

local function getHighlightCount()
    local count = 0
    for player, highlight in pairs(highlights) do
        if player.Parent == Players and highlight.Parent then
            count += 1
        end
    end
    return count
end

local function refreshGUI()
    if WH_ENABLED then
        status.Text = "WH: ВКЛЮЧЕН"
        status.TextColor3 = Color3.fromRGB(95, 220, 135)
        toggleButton.Text = "ВЫКЛЮЧИТЬ WH"
        toggleButton.BackgroundColor3 = Color3.fromRGB(170, 45, 50)
    else
        status.Text = "WH: ВЫКЛЮЧЕН"
        status.TextColor3 = Color3.fromRGB(235, 105, 105)
        toggleButton.Text = "ВКЛЮЧИТЬ WH"
        toggleButton.BackgroundColor3 = Color3.fromRGB(45, 145, 85)
    end

    countLabel.Text = "Подсвечено игроков: " .. tostring(getHighlightCount())
end

local function applyESP(player, character)
    if not WH_ENABLED or player == LocalPlayer then
        return
    end

    if not character or not character:IsA("Model") then
        return
    end

    removeESP(player)

    local highlight = Instance.new("Highlight")
    highlight.Name = HIGHLIGHT_NAME
    highlight.Adornee = character
    highlight.FillColor = Color3.fromRGB(255, 45, 45)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.65
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = character

    highlights[player] = highlight
    refreshGUI()
end

local function setupPlayer(player)
    if player == LocalPlayer or playerConnections[player] then
        return
    end

    local addedConnection = player.CharacterAdded:Connect(function(character)
        task.defer(applyESP, player, character)
    end)

    local removingConnection = player.CharacterRemoving:Connect(function(character)
        local highlight = highlights[player]
        if highlight and highlight.Adornee == character then
            removeESP(player)
            refreshGUI()
        end
    end)

    playerConnections[player] = {
        added = addedConnection,
        removing = removingConnection,
    }

    if player.Character then
        task.defer(applyESP, player, player.Character)
    end
end

local function setWHEnabled(enabled)
    WH_ENABLED = enabled

    if WH_ENABLED then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                applyESP(player, player.Character)
            end
        end
    else
        for player in pairs(highlights) do
            removeESP(player)
        end
    end

    refreshGUI()
end

toggleButton.Activated:Connect(function()
    setWHEnabled(not WH_ENABLED)
end)

for _, player in ipairs(Players:GetPlayers()) do
    setupPlayer(player)
end

Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(player)
    removeESP(player)

    local connections = playerConnections[player]
    if connections then
        connections.added:Disconnect()
        connections.removing:Disconnect()
        playerConnections[player] = nil
    end

    refreshGUI()
end)

refreshGUI()
