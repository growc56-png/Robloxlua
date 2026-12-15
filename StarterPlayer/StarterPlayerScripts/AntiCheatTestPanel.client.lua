--[[
    Anti-cheat QA panel for your own Roblox Studio experience.
    Place this LocalScript in StarterPlayer/StarterPlayerScripts.
    RightControl toggles the panel.
    ESP: highlights other players through walls.
    Fly: local movement test using WASD, Space and LeftControl.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local ESP_COLOR = Color3.fromRGB(255, 75, 75)
local FLY_SPEED = 55

local espEnabled = false
local flyEnabled = false
local highlights = {}
local characterAddedConnections = {}
local flyConnection

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "AntiCheatQAPanel"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(245, 205)
panel.Position = UDim2.new(0, 24, 0.38, 0)
panel.BackgroundColor3 = Color3.fromRGB(24, 27, 35)
panel.BorderSizePixel = 0
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(65, 72, 90)
stroke.Thickness = 1
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 0, 42)
title.Position = UDim2.fromOffset(10, 4)
title.BackgroundTransparency = 1
title.Text = "ANTICHEAT QA"
title.TextColor3 = Color3.fromRGB(245, 247, 255)
title.TextSize = 17
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -20, 0, 20)
subtitle.Position = UDim2.fromOffset(10, 39)
subtitle.BackgroundTransparency = 1
subtitle.Text = "Own experience • Studio testing"
subtitle.TextColor3 = Color3.fromRGB(145, 153, 170)
subtitle.TextSize = 10
subtitle.Font = Enum.Font.Gotham
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = panel

local function makeButton(name, y)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.new(1, -20, 0, 42)
    button.Position = UDim2.fromOffset(10, y)
    button.BackgroundColor3 = Color3.fromRGB(47, 53, 67)
    button.BorderSizePixel = 0
    button.TextColor3 = Color3.fromRGB(240, 243, 250)
    button.TextSize = 14
    button.Font = Enum.Font.GothamSemibold
    button.AutoButtonColor = true
    button.Parent = panel

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = button

    return button
end

local espButton = makeButton("ESPButton", 68)
local flyButton = makeButton("FlyButton", 117)

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, -20, 0, 24)
hint.Position = UDim2.fromOffset(10, 165)
hint.BackgroundTransparency = 1
hint.Text = "RightCtrl: panel  |  Fly: WASD / Space / Ctrl"
hint.TextColor3 = Color3.fromRGB(145, 153, 170)
hint.TextSize = 9
hint.Font = Enum.Font.Gotham
hint.Parent = panel

local function refreshButtons()
    espButton.Text = espEnabled and "ESP: ON" or "ESP: OFF"
    espButton.BackgroundColor3 = espEnabled
        and Color3.fromRGB(120, 48, 55)
        or Color3.fromRGB(47, 53, 67)

    flyButton.Text = flyEnabled and "FLY: ON" or "FLY: OFF"
    flyButton.BackgroundColor3 = flyEnabled
        and Color3.fromRGB(42, 105, 83)
        or Color3.fromRGB(47, 53, 67)
end

-- ESP
local function removeHighlight(player)
    local highlight = highlights[player]
    if highlight then
        highlight:Destroy()
        highlights[player] = nil
    end
end

local function applyHighlight(player, character)
    removeHighlight(player)
    if not espEnabled or player == localPlayer or not character then
        return
    end

    local highlight = Instance.new("Highlight")
    highlight.Name = "QA_ESP_Highlight"
    highlight.Adornee = character
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.FillColor = ESP_COLOR
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.55
    highlight.OutlineTransparency = 0
    highlight.Parent = gui

    highlights[player] = highlight
end

local function watchPlayer(player)
    if player == localPlayer or characterAddedConnections[player] then
        return
    end

    characterAddedConnections[player] = player.CharacterAdded:Connect(function(character)
        applyHighlight(player, character)
    end)

    if player.Character then
        applyHighlight(player, player.Character)
    end
end

local function unwatchPlayer(player)
    removeHighlight(player)

    if characterAddedConnections[player] then
        characterAddedConnections[player]:Disconnect()
        characterAddedConnections[player] = nil
    end
end

local function setESP(enabled)
    espEnabled = enabled

    if espEnabled then
        for _, player in ipairs(Players:GetPlayers()) do
            watchPlayer(player)
        end
    else
        for player in pairs(characterAddedConnections) do
            unwatchPlayer(player)
        end
    end

    refreshButtons()
end

Players.PlayerAdded:Connect(function(player)
    if espEnabled then
        watchPlayer(player)
    end
end)

Players.PlayerRemoving:Connect(unwatchPlayer)

-- Fly
local function stopFly()
    if flyConnection then
        flyConnection:Disconnect()
        flyConnection = nil
    end

    local character = localPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if root then
        root.AssemblyLinearVelocity = Vector3.zero
    end

    if humanoid then
        humanoid.PlatformStand = false
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
end

local function startFly()
    local character = localPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if not humanoid or not root then
        flyEnabled = false
        refreshButtons()
        return
    end

    humanoid.PlatformStand = true

    flyConnection = RunService.RenderStepped:Connect(function()
        if not root.Parent or not flyEnabled then
            stopFly()
            return
        end

        local camera = workspace.CurrentCamera
        local direction = Vector3.zero

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then
            direction += camera.CFrame.LookVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then
            direction -= camera.CFrame.LookVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then
            direction += camera.CFrame.RightVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then
            direction -= camera.CFrame.RightVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
            direction += Vector3.yAxis
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
            direction -= Vector3.yAxis
        end

        root.AssemblyLinearVelocity = direction.Magnitude > 0
            and direction.Unit * FLY_SPEED
            or Vector3.zero
    end)
end

local function setFly(enabled)
    flyEnabled = enabled

    if flyEnabled then
        startFly()
    else
        stopFly()
    end

    refreshButtons()
end

espButton.Activated:Connect(function()
    setESP(not espEnabled)
end)

flyButton.Activated:Connect(function()
    setFly(not flyEnabled)
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then
        return
    end

    if input.KeyCode == Enum.KeyCode.RightControl then
        panel.Visible = not panel.Visible
    end
end)

localPlayer.CharacterAdded:Connect(function()
    if flyEnabled then
        setFly(false)
    end
end)

refreshButtons()
