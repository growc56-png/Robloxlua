-- Anti-cheat QA panel for your own Roblox Studio FPS.
-- Place as a LocalScript in StarterPlayer > StarterPlayerScripts.
-- RightControl: show/hide. ESP: all replicated players, no team filter.
-- Fly: WASD, Space up, LeftControl down.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local FLY_SPEED = 55
local ALLY_COLOR = Color3.fromRGB(75, 160, 255)
local ENEMY_COLOR = Color3.fromRGB(255, 75, 75)
local NEUTRAL_COLOR = Color3.fromRGB(255, 195, 75)

local espEnabled = false
local flyEnabled = false
local records = {}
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
subtitle.Text = "All players • Studio testing"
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
hint.Text = "RightCtrl: panel | Fly: WASD / Space / Ctrl"
hint.TextColor3 = Color3.fromRGB(145, 153, 170)
hint.TextSize = 9
hint.Font = Enum.Font.Gotham
hint.Parent = panel

local function refreshButtons()
    espButton.Text = espEnabled and "ESP: ON" or "ESP: OFF"
    espButton.BackgroundColor3 = espEnabled
        and Color3.fromRGB(120, 48, 55) or Color3.fromRGB(47, 53, 67)

    flyButton.Text = flyEnabled and "FLY: ON" or "FLY: OFF"
    flyButton.BackgroundColor3 = flyEnabled
        and Color3.fromRGB(42, 105, 83) or Color3.fromRGB(47, 53, 67)
end

-- Teams change colors only; they never filter players out.
local function relationColor(target)
    if localPlayer.Team and target.Team then
        if localPlayer.Team == target.Team then
            return "ALLY", ALLY_COLOR
        end
        return "ENEMY", ENEMY_COLOR
    end
    return "PLAYER", NEUTRAL_COLOR
end

-- Supports standard equipped Tools and common weapon attributes / values.
local WEAPON_FIELDS = {"EquippedWeapon", "CurrentWeapon", "WeaponName", "Weapon"}

local function getWeaponName(target, character)
    local tool = character and character:FindFirstChildOfClass("Tool")
    if tool then
        return tool.Name
    end

    for _, container in ipairs({character, target}) do
        if container then
            for _, field in ipairs(WEAPON_FIELDS) do
                local attribute = container:GetAttribute(field)
                if typeof(attribute) == "string" and attribute ~= "" then
                    return attribute
                end

                local value = container:FindFirstChild(field)
                if value and value:IsA("StringValue") and value.Value ~= "" then
                    return value.Value
                elseif value and value:IsA("ObjectValue") and value.Value then
                    return value.Value.Name
                end
            end
        end
    end

    if character then
        for _, child in ipairs(character:GetChildren()) do
            if child:GetAttribute("IsWeapon") == true then
                return child.Name
            end
        end
    end

    return "Not detected"
end

local function disconnectAll(list)
    for _, connection in ipairs(list) do
        connection:Disconnect()
    end
    table.clear(list)
end

local function clearVisuals(record)
    disconnectAll(record.characterConnections)

    if record.highlight then
        record.highlight:Destroy()
        record.highlight = nil
    end
    if record.billboard then
        record.billboard:Destroy()
        record.billboard = nil
    end

    record.character = nil
    record.humanoid = nil
    record.nameLabel = nil
    record.weaponLabel = nil
    record.healthLabel = nil
    record.healthFill = nil
end

local function updateInfo(target, record)
    if not record.character or not record.humanoid then
        return
    end

    local teamText, teamColor = relationColor(target)
    if record.highlight then
        record.highlight.FillColor = teamColor
    end
    if record.nameLabel then
        record.nameLabel.Text = teamText .. " | " .. target.DisplayName
        record.nameLabel.TextColor3 = teamColor
    end

    local humanoid = record.humanoid
    local maxHealth = math.max(humanoid.MaxHealth, 1)
    local health = math.clamp(humanoid.Health, 0, maxHealth)
    local ratio = health / maxHealth

    if record.healthLabel then
        record.healthLabel.Text = string.format("HP: %d / %d",
            math.floor(health + 0.5), math.floor(maxHealth + 0.5))
    end
    if record.healthFill then
        record.healthFill.Size = UDim2.new(ratio, 0, 1, 0)
        if ratio > 0.6 then
            record.healthFill.BackgroundColor3 = Color3.fromRGB(70, 220, 100)
        elseif ratio > 0.3 then
            record.healthFill.BackgroundColor3 = Color3.fromRGB(245, 190, 60)
        else
            record.healthFill.BackgroundColor3 = Color3.fromRGB(240, 70, 70)
        end
    end
    if record.weaponLabel then
        record.weaponLabel.Text = "Weapon: " .. getWeaponName(target, record.character)
    end
end

local function createBillboard(target, record, character, anchor, humanoid)
    -- Attach directly to Head (or HumanoidRootPart) to keep it simple and reliable.
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "QA_PlayerInfo"
    billboard.Adornee = anchor
    billboard.Size = UDim2.fromOffset(190, 76)
    billboard.StudsOffset = Vector3.new(0, 2.8, 0)
    billboard.AlwaysOnTop = true
    billboard.LightInfluence = 0
    billboard.Parent = anchor

    local background = Instance.new("Frame")
    background.Size = UDim2.fromScale(1, 1)
    background.BackgroundColor3 = Color3.fromRGB(18, 21, 28)
    background.BackgroundTransparency = 0.15
    background.BorderSizePixel = 0
    background.Parent = billboard

    local bgCorner = Instance.new("UICorner")
    bgCorner.CornerRadius = UDim.new(0, 7)
    bgCorner.Parent = background

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "PlayerName"
    nameLabel.Position = UDim2.fromOffset(7, 3)
    nameLabel.Size = UDim2.new(1, -14, 0, 20)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextSize = 13
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.Parent = background

    local weaponLabel = Instance.new("TextLabel")
    weaponLabel.Name = "Weapon"
    weaponLabel.Position = UDim2.fromOffset(7, 24)
    weaponLabel.Size = UDim2.new(1, -14, 0, 17)
    weaponLabel.BackgroundTransparency = 1
    weaponLabel.TextColor3 = Color3.fromRGB(225, 229, 238)
    weaponLabel.Font = Enum.Font.Gotham
    weaponLabel.TextSize = 11
    weaponLabel.TextXAlignment = Enum.TextXAlignment.Left
    weaponLabel.Parent = background

    local healthLabel = Instance.new("TextLabel")
    healthLabel.Name = "Health"
    healthLabel.Position = UDim2.fromOffset(7, 43)
    healthLabel.Size = UDim2.new(1, -14, 0, 13)
    healthLabel.BackgroundTransparency = 1
    healthLabel.TextColor3 = Color3.fromRGB(235, 238, 245)
    healthLabel.Font = Enum.Font.Gotham
    healthLabel.TextSize = 10
    healthLabel.TextXAlignment = Enum.TextXAlignment.Left
    healthLabel.Parent = background

    local track = Instance.new("Frame")
    track.Name = "HealthTrack"
    track.Position = UDim2.fromOffset(7, 61)
    track.Size = UDim2.new(1, -14, 0, 8)
    track.BackgroundColor3 = Color3.fromRGB(65, 68, 77)
    track.BorderSizePixel = 0
    track.Parent = background

    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(0, 4)
    trackCorner.Parent = track

    local fill = Instance.new("Frame")
    fill.Name = "HealthFill"
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = Color3.fromRGB(70, 220, 100)
    fill.BorderSizePixel = 0
    fill.Parent = track

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(0, 4)
    fillCorner.Parent = fill

    record.billboard = billboard
    record.nameLabel = nameLabel
    record.weaponLabel = weaponLabel
    record.healthLabel = healthLabel
    record.healthFill = fill
    record.humanoid = humanoid

    table.insert(record.characterConnections, humanoid.HealthChanged:Connect(function()
        updateInfo(target, record)
    end))
    table.insert(record.characterConnections,
        humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function()
            updateInfo(target, record)
        end))

    local function refreshWeapon()
        updateInfo(target, record)
    end
    table.insert(record.characterConnections, character.ChildAdded:Connect(refreshWeapon))
    table.insert(record.characterConnections, character.ChildRemoved:Connect(refreshWeapon))

    for _, field in ipairs(WEAPON_FIELDS) do
        table.insert(record.characterConnections,
            character:GetAttributeChangedSignal(field):Connect(refreshWeapon))
        table.insert(record.characterConnections,
            target:GetAttributeChangedSignal(field):Connect(refreshWeapon))
    end

    updateInfo(target, record)
end

local function bindCharacter(target, character, record)
    clearVisuals(record)
    record.character = character

    task.spawn(function()
        local humanoid = character:WaitForChild("Humanoid", 10)
        local root = character:WaitForChild("HumanoidRootPart", 10)
        if not humanoid or not root then
            warn("[AntiCheat QA] Missing Humanoid / HumanoidRootPart for " .. target.Name)
            return
        end

        if not espEnabled or record.character ~= character
            or target.Character ~= character then
            return
        end

        local highlight = Instance.new("Highlight")
        highlight.Name = "QA_ESP_Highlight"
        highlight.Adornee = character
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.FillTransparency = 0.62
        highlight.OutlineTransparency = 0
        highlight.Parent = character
        record.highlight = highlight

        local anchor = character:FindFirstChild("Head") or root
        createBillboard(target, record, character, anchor, humanoid)
    end)
end

local function removePlayer(target)
    local record = records[target]
    if not record then
        return
    end
    disconnectAll(record.connections)
    clearVisuals(record)
    records[target] = nil
end

local function watchPlayer(target)
    if target == localPlayer or records[target] then
        return
    end

    local record = {connections = {}, characterConnections = {}}
    records[target] = record

    table.insert(record.connections, target.CharacterAdded:Connect(function(character)
        if espEnabled then
            bindCharacter(target, character, record)
        end
    end))
    table.insert(record.connections, target.CharacterRemoving:Connect(function()
        clearVisuals(record)
    end))

    if target.Character then
        bindCharacter(target, target.Character, record)
    end
end

local function setESP(enabled)
    espEnabled = enabled

    if enabled then
        -- Deliberately includes every connected player, regardless of Team.
        for _, target in ipairs(Players:GetPlayers()) do
            watchPlayer(target)
        end
    else
        local toRemove = {}
        for target in pairs(records) do
            table.insert(toRemove, target)
        end
        for _, target in ipairs(toRemove) do
            removePlayer(target)
        end
    end

    refreshButtons()
end

Players.PlayerAdded:Connect(function(target)
    if espEnabled then
        watchPlayer(target)
    end
end)
Players.PlayerRemoving:Connect(removePlayer)

localPlayer:GetPropertyChangedSignal("Team"):Connect(function()
    for target, record in pairs(records) do
        updateInfo(target, record)
    end
end)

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
        warn("[AntiCheat QA] Character not ready; Fly was not started")
        return
    end

    humanoid.PlatformStand = true
    flyConnection = RunService.RenderStepped:Connect(function()
        if not root.Parent or not flyEnabled then
            return
        end

        local camera = workspace.CurrentCamera
        if not camera then
            return
        end

        local direction = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then direction += camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then direction -= camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then direction += camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then direction -= camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then direction -= Vector3.yAxis end

        root.AssemblyLinearVelocity = direction.Magnitude > 0
            and direction.Unit * FLY_SPEED or Vector3.zero
    end)
end

local function setFly(enabled)
    flyEnabled = enabled
    if enabled then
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

UIS.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightControl then
        panel.Visible = not panel.Visible
    end
end)

localPlayer.CharacterAdded:Connect(function()
    if flyEnabled then
        setFly(false)
    end
end)

refreshButtons()
print("[AntiCheat QA] Loaded. RightControl toggles the panel.")
