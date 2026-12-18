--[[
    SIMPLE PLAYER ESP WITH DISTANCE LIMIT
    For your own Roblox experience only.

    Install as a LocalScript in:
    StarterPlayer > StarterPlayerScripts

    RightControl: hide / show panel
    WH button: enable / disable player highlighting
    - / + buttons: change maximum distance

    Enemies are identified using Player.Team when both players have a Team.
    If your game does not assign Teams, all other players are treated as targets.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

--// CONFIG
local WH_COLOR = Color3.fromRGB(255, 65, 65)
local WH_FILL_TRANSPARENCY = 0.68
local WH_OUTLINE_TRANSPARENCY = 0

local whEnabled = false

local maxDistance = 100
local minDistance = 25
local maxAllowedDistance = 300
local distanceStep = 25

local highlights = {}

--// REMOVE OLD GUI
local oldGui = playerGui:FindFirstChild("SimpleWH")
if oldGui then
    oldGui:Destroy()
end

--// GUI
local gui = Instance.new("ScreenGui")
gui.Name = "SimpleWH"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Main"
panel.Size = UDim2.fromOffset(250, 190)
panel.Position = UDim2.new(0, 24, 0.35, 0)
panel.BackgroundColor3 = Color3.fromRGB(19, 22, 30)
panel.BorderSizePixel = 0
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 11)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(56, 64, 80)
panelStroke.Thickness = 1
panelStroke.Parent = panel

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 45)
topBar.BackgroundColor3 = Color3.fromRGB(27, 32, 43)
topBar.BorderSizePixel = 0
topBar.Parent = panel

local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 11)
topCorner.Parent = topBar

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(13, 3)
title.Size = UDim2.new(1, -26, 0, 22)
title.BackgroundTransparency = 1
title.Text = "PLAYER ESP"
title.TextColor3 = Color3.fromRGB(241, 244, 250)
title.TextSize = 14
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = topBar

local subtitle = Instance.new("TextLabel")
subtitle.Position = UDim2.fromOffset(13, 24)
subtitle.Size = UDim2.new(1, -26, 0, 15)
subtitle.BackgroundTransparency = 1
subtitle.Text = "OWN GAME  /  DEBUG"
subtitle.TextColor3 = Color3.fromRGB(130, 143, 164)
subtitle.TextSize = 9
subtitle.Font = Enum.Font.Gotham
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = topBar

--// WH SWITCH
local toggle = Instance.new("TextButton")
toggle.Name = "ToggleWH"
toggle.Position = UDim2.fromOffset(12, 57)
toggle.Size = UDim2.new(1, -24, 0, 36)
toggle.BackgroundColor3 = Color3.fromRGB(56, 63, 78)
toggle.BorderSizePixel = 0
toggle.Text = "WH  /  OFF"
toggle.TextColor3 = Color3.fromRGB(245, 248, 252)
toggle.TextSize = 13
toggle.Font = Enum.Font.GothamBold
toggle.AutoButtonColor = true
toggle.Parent = panel

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 7)
toggleCorner.Parent = toggle

--// DISTANCE CONTROLS
local distanceTitle = Instance.new("TextLabel")
distanceTitle.Position = UDim2.fromOffset(13, 103)
distanceTitle.Size = UDim2.new(1, -26, 0, 18)
distanceTitle.BackgroundTransparency = 1
distanceTitle.Text = "MAX DISTANCE"
distanceTitle.TextColor3 = Color3.fromRGB(160, 172, 190)
distanceTitle.TextSize = 10
distanceTitle.Font = Enum.Font.GothamBold
distanceTitle.TextXAlignment = Enum.TextXAlignment.Left
distanceTitle.Parent = panel

local distanceValue = Instance.new("TextLabel")
distanceValue.Position = UDim2.fromOffset(13, 124)
distanceValue.Size = UDim2.fromOffset(105, 28)
distanceValue.BackgroundTransparency = 1
distanceValue.TextColor3 = Color3.fromRGB(245, 247, 252)
distanceValue.TextSize = 16
distanceValue.Font = Enum.Font.GothamBold
distanceValue.TextXAlignment = Enum.TextXAlignment.Left
distanceValue.Parent = panel

local function makeSmallButton(name, text, x)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Position = UDim2.fromOffset(x, 122)
    button.Size = UDim2.fromOffset(34, 30)
    button.BackgroundColor3 = Color3.fromRGB(48, 57, 73)
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(245, 247, 252)
    button.TextSize = 17
    button.Font = Enum.Font.GothamBold
    button.Parent = panel

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = button

    return button
end

local minusButton = makeSmallButton("DistanceDown", "-", 160)
local plusButton = makeSmallButton("DistanceUp", "+", 199)

local status = Instance.new("TextLabel")
status.Position = UDim2.fromOffset(13, 158)
status.Size = UDim2.new(1, -26, 0, 20)
status.BackgroundTransparency = 1
status.Text = "ESP is off"
status.TextColor3 = Color3.fromRGB(132, 145, 165)
status.TextSize = 10
status.Font = Enum.Font.Gotham
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

--// DRAG WINDOW
local dragging = false
local dragStart = nil
local startPosition = nil

topBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPosition = panel.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

--// PLAYER HELPERS
local function getRoot(character)
    if not character then
        return nil
    end

    return character:FindFirstChild("HumanoidRootPart")
        or character:FindFirstChild("UpperTorso")
        or character:FindFirstChild("Torso")
end

local function isOpponent(player)
    if player == localPlayer then
        return false
    end

    -- When both teams are assigned, only show the opposing team.
    if localPlayer.Team and player.Team then
        return player.Team ~= localPlayer.Team
    end

    -- If the experience does not use Roblox Teams, treat other players
    -- as targets. Replace this function if your game uses custom team data.
    return true
end

local function removeHighlight(player)
    local highlight = highlights[player]
    if highlight then
        highlight:Destroy()
        highlights[player] = nil
    end
end

local function createHighlight(player, character)
    if not whEnabled or not character then
        return
    end

    local existing = highlights[player]
    if existing and existing.Adornee == character and existing.Parent then
        return
    end

    removeHighlight(player)

    local highlight = Instance.new("Highlight")
    highlight.Name = "SimpleWH_" .. player.UserId
    highlight.Adornee = character
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.FillColor = WH_COLOR
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = WH_FILL_TRANSPARENCY
    highlight.OutlineTransparency = WH_OUTLINE_TRANSPARENCY
    highlight.Enabled = true
    highlight.Parent = workspace

    highlights[player] = highlight
end

local function getLocalRoot()
    return getRoot(localPlayer.Character)
end

local function updateOnePlayer(player, localRoot)
    if not whEnabled or not isOpponent(player) then
        removeHighlight(player)
        return false
    end

    local character = player.Character
    local root = getRoot(character)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    if not character or not root or not humanoid or humanoid.Health <= 0 then
        removeHighlight(player)
        return false
    end

    if not localRoot then
        removeHighlight(player)
        return false
    end

    local distance = (root.Position - localRoot.Position).Magnitude

    if distance > maxDistance then
        removeHighlight(player)
        return false
    end

    createHighlight(player, character)
    return true
end

local function updateDistanceText()
    distanceValue.Text = tostring(maxDistance) .. " studs"
end

local function updateToggle()
    if whEnabled then
        toggle.Text = "WH  /  ON"
        toggle.BackgroundColor3 = Color3.fromRGB(139, 49, 58)
        status.Text = "Scanning nearby opponents..."
        status.TextColor3 = Color3.fromRGB(235, 125, 125)
    else
        toggle.Text = "WH  /  OFF"
        toggle.BackgroundColor3 = Color3.fromRGB(56, 63, 78)
        status.Text = "ESP is off"
        status.TextColor3 = Color3.fromRGB(132, 145, 165)
    end
end

local function setWH(enabled)
    whEnabled = enabled

    if not whEnabled then
        local playersToClear = {}
        for player in pairs(highlights) do
            table.insert(playersToClear, player)
        end

        for _, player in ipairs(playersToClear) do
            removeHighlight(player)
        end
    end

    updateToggle()
end

toggle.Activated:Connect(function()
    setWH(not whEnabled)
end)

minusButton.Activated:Connect(function()
    maxDistance = math.max(minDistance, maxDistance - distanceStep)
    updateDistanceText()
end)

plusButton.Activated:Connect(function()
    maxDistance = math.min(maxAllowedDistance, maxDistance + distanceStep)
    updateDistanceText()
end)

--// PLAYER LIFECYCLE
Players.PlayerRemoving:Connect(function(player)
    removeHighlight(player)
end)

Players.PlayerAdded:Connect(function()
    -- The range loop below will pick up the player after their character spawns.
end)

--// RANGE CHECK
task.spawn(function()
    while gui.Parent do
        local localRoot = getLocalRoot()
        local visibleCount = 0

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= localPlayer then
                if updateOnePlayer(player, localRoot) then
                    visibleCount += 1
                end
            end
        end

        if whEnabled then
            status.Text = string.format("Opponents in range: %d", visibleCount)
        end

        task.wait(0.2)
    end
end)

--// HOTKEY
UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightControl then
        panel.Visible = not panel.Visible
    end
end)

updateDistanceText()
updateToggle()

print("[SimpleWH] Loaded. Range: " .. tostring(maxDistance) .. " studs.")
