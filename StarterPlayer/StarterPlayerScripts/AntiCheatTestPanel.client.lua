--[[
    Anti-cheat QA panel for your own Roblox Studio experience.
    Place this LocalScript in StarterPlayer/StarterPlayerScripts.

    RightControl: show/hide panel
    ESP: highlights ALL replicated players, regardless of team.
    Labels: player name, health and currently equipped weapon.
    Fly: WASD, Space and LeftControl (local Studio test only).

    Weapon detection supports equipped Tools, common weapon attributes,
    and StringValue/ObjectValue fields. Adapt getWeaponName() if your
    game's weapon system stores the equipped weapon differently.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local ESP_ENEMY_COLOR = Color3.fromRGB(255, 75, 75)
local ESP_ALLY_COLOR = Color3.fromRGB(75, 160, 255)
local ESP_NEUTRAL_COLOR = Color3.fromRGB(255, 195, 75)
local FLY_SPEED = 55

local espEnabled = false
local flyEnabled = false
local playerRecords = {}
local flyConnection

local WEAPON_FIELD_NAMES = {
    "EquippedWeapon",
    "CurrentWeapon",
    "WeaponName",
    "Weapon",
}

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

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(65, 72, 90)
panelStroke.Thickness = 1
panelStroke.Parent = panel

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
hint.Text = "RightCtrl: panel | Fly: WASD / Space / Ctrl"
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

-- Player labels and team colors.
-- IMPORTANT: team membership changes only the color/label.
-- It never filters a player out of ESP.
local function getPlayerRelation(targetPlayer)
    if localPlayer.Team ~= nil and targetPlayer.Team ~= nil then
        if targetPlayer.Team == localPlayer.Team then
            return "ALLY", ESP_ALLY_COLOR
        end

        return "ENEMY", ESP_ENEMY_COLOR
    end

    return "PLAYER", ESP_NEUTRAL_COLOR
end

local function readWeaponField(container)
    if not container then
        return nil
    end

    for _, fieldName in ipairs(WEAPON_FIELD_NAMES) do
        local attribute = container:GetAttribute(fieldName)

        if typeof(attribute) == "string" and attribute ~= "" then
            return attribute
        elseif typeof(attribute) == "Instance" and attribute then
            return attribute.Name
        end

        local valueObject = container:FindFirstChild(fieldName)

        if valueObject then
            if valueObject:IsA("StringValue") and valueObject.Value ~= "" then
                return valueObject.Value
            elseif valueObject:IsA("ObjectValue") and valueObject.Value then
                return valueObject.Value.Name
            elseif valueObject:IsA("Tool") or valueObject:IsA("Model") then
                return valueObject.Name
            end
        end
    end

    return nil
end

local function getWeaponName(targetPlayer, character)
    -- Standard Roblox setup: the equipped weapon is a Tool parented to Character.
    local equippedTool = character and character:FindFirstChildOfClass("Tool")
    if equippedTool then
        return equippedTool.Name
    end

    -- Support common custom weapon-system fields.
    local characterWeapon = readWeaponField(character)
    if characterWeapon then
        return characterWeapon
    end

    local playerWeapon = readWeaponField(targetPlayer)
    if playerWeapon then
        return playerWeapon
    end

    -- Some games attach a weapon Model and mark it with an IsWeapon attribute.
    if character then
        for _, child in ipairs(character:GetChildren()) do
            if child:GetAttribute("IsWeapon") == true then
                return child.Name
            end
        end
    end

    return "Unknown"
end

local function makeCorner(instance, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = instance
    return corner
end

local function disconnectList(connectionList)
    for _, connection in ipairs(connectionList) do
        connection:Disconnect()
    end
    table.clear(connectionList)
end

local function removeCharacterVisuals(record)
    disconnectList(record.characterConnections)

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

local function updatePlayerStyle(targetPlayer, record)
    if not record or not record.highlight or not record.nameLabel then
        return
    end

    local relation, color = getPlayerRelation(targetPlayer)
    record.highlight.FillColor = color
    record.highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    record.nameLabel.Text = string.format(
        "%s  |  %s",
        relation,
        targetPlayer.DisplayName
    )
    record.nameLabel.TextColor3 = color
end

local function updatePlayerInfo(targetPlayer, record)
    if not record or not record.character or not record.humanoid then
        return
    end

    local humanoid = record.humanoid
    local maxHealth = math.max(humanoid.MaxHealth, 1)
    local health = math.clamp(humanoid.Health, 0, maxHealth)
    local healthRatio = health / maxHealth

    record.healthLabel.Text = string.format(
        "HP: %d / %d",
        math.floor(health + 0.5),
        math.floor(maxHealth + 0.5)
    )

    record.healthFill.Size = UDim2.new(healthRatio, 0, 1, 0)
    record.healthFill.BackgroundColor3 =
        Color3.fromHSV(healthRatio * 0.33, 0.9, 1)

    local weaponName = getWeaponName(targetPlayer, record.character)
    record.weaponLabel.Text = "Weapon: " .. weaponName
end

local function createPlayerBillboard(targetPlayer, record, character, humanoid, rootPart)
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "QA_PlayerInfo"
    billboard.Adornee = character:FindFirstChild("Head") or rootPart
    billboard.Size = UDim2.fromOffset(190, 76)
    billboard.StudsOffset = Vector3.new(0, 3.25, 0)
    billboard.AlwaysOnTop = true
    billboard.LightInfluence = 0
    billboard.ResetOnSpawn = false
    billboard.Parent = playerGui

    local background = Instance.new("Frame")
    background.Name = "Background"
    background.Size = UDim2.fromScale(1, 1)
    background.BackgroundColor3 = Color3.fromRGB(18, 21, 28)
    background.BackgroundTransparency = 0.18
    background.BorderSizePixel = 0
    background.Parent = billboard
    makeCorner(background, 7)

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "PlayerName"
    nameLabel.Position = UDim2.fromOffset(7, 3)
    nameLabel.Size = UDim2.new(1, -14, 0, 20)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextSize = 13
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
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
    weaponLabel.TextTruncate = Enum.TextTruncate.AtEnd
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

    local healthTrack = Instance.new("Frame")
    healthTrack.Name = "HealthTrack"
    healthTrack.Position = UDim2.fromOffset(7, 61)
    healthTrack.Size = UDim2.new(1, -14, 0, 8)
    healthTrack.BackgroundColor3 = Color3.fromRGB(65, 68, 77)
    healthTrack.BorderSizePixel = 0
    healthTrack.Parent = background
    makeCorner(healthTrack, 4)

    local healthFill = Instance.new("Frame")
    healthFill.Name = "HealthFill"
    healthFill.Size = UDim2.fromScale(1, 1)
    healthFill.BackgroundColor3 = Color3.fromRGB(70, 220, 100)
    healthFill.BorderSizePixel = 0
    healthFill.Parent = healthTrack
    makeCorner(healthFill, 4)

    record.billboard = billboard
    record.nameLabel = nameLabel
    record.weaponLabel = weaponLabel
    record.healthLabel = healthLabel
    record.healthFill = healthFill
    record.humanoid = humanoid

    -- Keep health and weapon information current.
    table.insert(record.characterConnections, humanoid.HealthChanged:Connect(function()
        updatePlayerInfo(targetPlayer, record)
    end))

    table.insert(record.characterConnections,
        humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function()
            updatePlayerInfo(targetPlayer, record)
        end)
    )

    local function refreshWeapon()
        updatePlayerInfo(targetPlayer, record)
    end

    table.insert(record.characterConnections, character.ChildAdded:Connect(refreshWeapon))
    table.insert(record.characterConnections, character.ChildRemoved:Connect(refreshWeapon))
    table.insert(record.characterConnections, character.DescendantAdded:Connect(function(descendant)
        if descendant:IsA("Tool") then
            refreshWeapon()
        end
    end))

    for _, fieldName in ipairs(WEAPON_FIELD_NAMES) do
        table.insert(record.characterConnections,
            character:GetAttributeChangedSignal(fieldName):Connect(refreshWeapon)
        )
        table.insert(record.characterConnections,
            targetPlayer:GetAttributeChangedSignal(fieldName):Connect(refreshWeapon)
        )
    end

    updatePlayerStyle(targetPlayer, record)
    updatePlayerInfo(targetPlayer, record)
end

local function bindCharacter(targetPlayer, character, record)
    removeCharacterVisuals(record)
    record.character = character

    if not espEnabled or targetPlayer == localPlayer then
        return
    end

    task.spawn(function()
        local humanoid = character:WaitForChild("Humanoid", 10)
        local rootPart = character:WaitForChild("HumanoidRootPart", 10)

        if not humanoid or not rootPart then
            return
        end

        if not espEnabled
            or targetPlayer.Character ~= character
            or record.character ~= character
        then
            return
        end

        -- No team check here: every other replicated player is included.
        local highlight = Instance.new("Highlight")
        highlight.Name = "QA_ESP_Highlight"
        highlight.Adornee = character
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.FillTransparency = 0.62
        highlight.OutlineTransparency = 0
        highlight.Parent = character
        record.highlight = highlight

        createPlayerBillboard(targetPlayer, record, character, humanoid, rootPart)
    end)
end

local function cleanupPlayer(targetPlayer)
    local record = playerRecords[targetPlayer]
    if not record then
        return
    end

    disconnectList(record.connections)
    removeCharacterVisuals(record)
    playerRecords[targetPlayer] = nil
end

local function watchPlayer(targetPlayer)
    if targetPlayer == localPlayer or playerRecords[targetPlayer] then
        return
    end

    local record = {
        connections = {},
        characterConnections = {},
    }
    playerRecords[targetPlayer] = record

    table.insert(record.connections, targetPlayer.CharacterAdded:Connect(function(character)
        bindCharacter(targetPlayer, character, record)
    end))

    table.insert(record.connections, targetPlayer.CharacterRemoving:Connect(function()
        removeCharacterVisuals(record)
    end))

    table.insert(record.connections, targetPlayer:GetPropertyChangedSignal("Team"):Connect(function()
        updatePlayerStyle(targetPlayer, record)
    end))

    if targetPlayer.Character then
        bindCharacter(targetPlayer, targetPlayer.Character, record)
    end
end

local function refreshAllPlayerStyles()
    for targetPlayer, record in pairs(playerRecords) do
        updatePlayerStyle(targetPlayer, record)
    end
end

local function setESP(enabled)
    espEnabled = enabled

    if espEnabled then
        -- GetPlayers includes every connected player, not just teammates.
        for _, targetPlayer in ipairs(Players:GetPlayers()) do
            watchPlayer(targetPlayer)
        end
    else
        local playersToClean = {}
        for targetPlayer in pairs(playerRecords) do
            table.insert(playersToClean, targetPlayer)
        end

        for _, targetPlayer in ipairs(playersToClean) do
            cleanupPlayer(targetPlayer)
        end
    end

    refreshButtons()
end

Players.PlayerAdded:Connect(function(targetPlayer)
    if espEnabled then
        watchPlayer(targetPlayer)
    end
end)

Players.PlayerRemoving:Connect(cleanupPlayer)

localPlayer:GetPropertyChangedSignal("Team"):Connect(refreshAllPlayerStyles)

-- Reconcile occasionally in case ESP was enabled while a character was streaming in.
task.spawn(function()
    while gui.Parent do
        if espEnabled then
            for _, targetPlayer in ipairs(Players:GetPlayers()) do
                if targetPlayer ~= localPlayer then
                    watchPlayer(targetPlayer)

                    local record = playerRecords[targetPlayer]
                    if record and targetPlayer.Character
                        and record.character ~= targetPlayer.Character
                    then
                        bindCharacter(targetPlayer, targetPlayer.Character, record)
                    end
                end
            end
        end

        task.wait(1)
    end
end)

-- Fly: local movement test for your own Studio experience.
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
