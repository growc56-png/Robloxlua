--[[
    Roblox FPS QA panel
    One LocalScript. Install in StarterPlayer > StarterPlayerScripts.

    RightControl: show / hide panel
    Render: ESP, names, health, weapons and diagnostics
    Movement: Fly and fly speed
    Settings: keybind information

    ESP is deliberately not team-filtered. Team colors are visual only.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local FLY_SPEED = 55
local MIN_FLY_SPEED = 20
local MAX_FLY_SPEED = 120

local ALLY_COLOR = Color3.fromRGB(80, 165, 255)
local ENEMY_COLOR = Color3.fromRGB(255, 82, 82)
local NEUTRAL_COLOR = Color3.fromRGB(255, 190, 75)
local DEFAULT_ESP_COLOR = Color3.fromRGB(255, 82, 82)

local espEnabled = false
local namesEnabled = true
local healthEnabled = true
local weaponsEnabled = true
local teamColorsEnabled = true
local flyEnabled = false
local records = {}
local worldModelRecords = {}
local flyConnection

local WEAPON_FIELDS = {
    "EquippedWeapon",
    "CurrentWeapon",
    "WeaponName",
    "Weapon",
}

-- Remove a previous copy if the LocalScript was restarted in Studio.
local oldGui = playerGui:FindFirstChild("AntiCheatQAPanel")
if oldGui then
    oldGui:Destroy()
end

--// GUI ROOT
local gui = Instance.new("ScreenGui")
gui.Name = "AntiCheatQAPanel"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Main"
panel.Size = UDim2.fromOffset(610, 385)
panel.Position = UDim2.new(0.5, -305, 0.5, -192)
panel.BackgroundColor3 = Color3.fromRGB(18, 21, 29)
panel.BorderSizePixel = 0
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(54, 62, 78)
panelStroke.Thickness = 1
panelStroke.Parent = panel

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 48)
topBar.BackgroundColor3 = Color3.fromRGB(23, 27, 37)
topBar.BorderSizePixel = 0
topBar.Parent = panel

local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 12)
topCorner.Parent = topBar

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(18, 0)
title.Size = UDim2.new(1, -36, 1, 0)
title.BackgroundTransparency = 1
title.Text = "R O B L O X   /   QA PANEL"
title.TextColor3 = Color3.fromRGB(240, 243, 250)
title.TextSize = 15
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = topBar

local keyHint = Instance.new("TextLabel")
keyHint.AnchorPoint = Vector2.new(1, 0.5)
keyHint.Position = UDim2.new(1, -16, 0.5, 0)
keyHint.Size = UDim2.fromOffset(105, 22)
keyHint.BackgroundColor3 = Color3.fromRGB(42, 48, 62)
keyHint.Text = "RIGHT CTRL"
keyHint.TextColor3 = Color3.fromRGB(190, 199, 215)
keyHint.TextSize = 10
keyHint.Font = Enum.Font.GothamBold
keyHint.Parent = topBar

local keyHintCorner = Instance.new("UICorner")
keyHintCorner.CornerRadius = UDim.new(0, 5)
keyHintCorner.Parent = keyHint

--// LEFT NAVIGATION
local sidebar = Instance.new("Frame")
sidebar.Position = UDim2.fromOffset(0, 48)
sidebar.Size = UDim2.new(0, 145, 1, -48)
sidebar.BackgroundColor3 = Color3.fromRGB(21, 25, 34)
sidebar.BorderSizePixel = 0
sidebar.Parent = panel

local sideLine = Instance.new("Frame")
sideLine.Position = UDim2.new(1, -1, 0, 0)
sideLine.Size = UDim2.new(0, 1, 1, 0)
sideLine.BackgroundColor3 = Color3.fromRGB(48, 55, 69)
sideLine.BorderSizePixel = 0
sideLine.Parent = sidebar

local navCaption = Instance.new("TextLabel")
navCaption.Position = UDim2.fromOffset(15, 17)
navCaption.Size = UDim2.new(1, -25, 0, 20)
navCaption.BackgroundTransparency = 1
navCaption.Text = "MENU"
navCaption.TextColor3 = Color3.fromRGB(115, 126, 146)
navCaption.TextSize = 10
navCaption.Font = Enum.Font.GothamBold
navCaption.TextXAlignment = Enum.TextXAlignment.Left
navCaption.Parent = sidebar

local navButtons = {}
local pages = {}

local function makeNavButton(name, text, y)
    local button = Instance.new("TextButton")
    button.Name = name .. "Tab"
    button.Position = UDim2.fromOffset(10, y)
    button.Size = UDim2.new(1, -20, 0, 39)
    button.BackgroundColor3 = Color3.fromRGB(21, 25, 34)
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(155, 164, 181)
    button.TextSize = 13
    button.Font = Enum.Font.GothamSemibold
    button.TextXAlignment = Enum.TextXAlignment.Left
    button.AutoButtonColor = false
    button.Parent = sidebar

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 12)
    pad.Parent = button

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = button

    navButtons[name] = button
    return button
end

makeNavButton("Render", "◈   Render", 48)
makeNavButton("Movement", "↗   Movement", 94)
makeNavButton("Settings", "⚙   Settings", 140)

local sideFooter = Instance.new("TextLabel")
sideFooter.AnchorPoint = Vector2.new(0, 1)
sideFooter.Position = UDim2.new(0, 14, 1, -14)
sideFooter.Size = UDim2.new(1, -25, 0, 32)
sideFooter.BackgroundTransparency = 1
sideFooter.Text = "LOCAL QA BUILD"
sideFooter.TextColor3 = Color3.fromRGB(87, 98, 117)
sideFooter.TextSize = 9
sideFooter.Font = Enum.Font.GothamBold
sideFooter.TextXAlignment = Enum.TextXAlignment.Left
sideFooter.Parent = sidebar

--// RIGHT CONTENT
local content = Instance.new("Frame")
content.Position = UDim2.fromOffset(145, 48)
content.Size = UDim2.new(1, -145, 1, -48)
content.BackgroundTransparency = 1
content.Parent = panel

local function makePage(name)
    local page = Instance.new("Frame")
    page.Name = name .. "Page"
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Parent = content
    pages[name] = page
    return page
end

local function makePageHeader(parent, heading, description)
    local headingLabel = Instance.new("TextLabel")
    headingLabel.Position = UDim2.fromOffset(22, 16)
    headingLabel.Size = UDim2.new(1, -44, 0, 27)
    headingLabel.BackgroundTransparency = 1
    headingLabel.Text = heading
    headingLabel.TextColor3 = Color3.fromRGB(242, 245, 251)
    headingLabel.TextSize = 20
    headingLabel.Font = Enum.Font.GothamBold
    headingLabel.TextXAlignment = Enum.TextXAlignment.Left
    headingLabel.Parent = parent

    local desc = Instance.new("TextLabel")
    desc.Position = UDim2.fromOffset(22, 44)
    desc.Size = UDim2.new(1, -44, 0, 25)
    desc.BackgroundTransparency = 1
    desc.Text = description
    desc.TextColor3 = Color3.fromRGB(135, 146, 165)
    desc.TextSize = 11
    desc.Font = Enum.Font.Gotham
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.Parent = parent
end

local renderPage = makePage("Render")
local movementPage = makePage("Movement")
local settingsPage = makePage("Settings")

makePageHeader(renderPage, "Render", "Player overlays and visual information")
makePageHeader(movementPage, "Movement", "Movement tools for Studio testing")
makePageHeader(settingsPage, "Settings", "Panel and diagnostic settings")

local function makeToggle(parent, y, labelText, description, initialValue, callback)
    local row = Instance.new("Frame")
    row.Position = UDim2.fromOffset(22, y)
    row.Size = UDim2.new(1, -44, 0, 55)
    row.BackgroundColor3 = Color3.fromRGB(27, 32, 43)
    row.BorderSizePixel = 0
    row.Parent = parent

    local rowCorner = Instance.new("UICorner")
    rowCorner.CornerRadius = UDim.new(0, 8)
    rowCorner.Parent = row

    local label = Instance.new("TextLabel")
    label.Position = UDim2.fromOffset(12, 7)
    label.Size = UDim2.new(1, -100, 0, 20)
    label.BackgroundTransparency = 1
    label.Text = labelText
    label.TextColor3 = Color3.fromRGB(231, 235, 244)
    label.TextSize = 13
    label.Font = Enum.Font.GothamSemibold
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row

    local desc = Instance.new("TextLabel")
    desc.Position = UDim2.fromOffset(12, 28)
    desc.Size = UDim2.new(1, -100, 0, 17)
    desc.BackgroundTransparency = 1
    desc.Text = description
    desc.TextColor3 = Color3.fromRGB(128, 139, 158)
    desc.TextSize = 10
    desc.Font = Enum.Font.Gotham
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.Parent = row

    local toggle = Instance.new("TextButton")
    toggle.AnchorPoint = Vector2.new(1, 0.5)
    toggle.Position = UDim2.new(1, -10, 0.5, 0)
    toggle.Size = UDim2.fromOffset(63, 28)
    toggle.BorderSizePixel = 0
    toggle.TextSize = 11
    toggle.Font = Enum.Font.GothamBold
    toggle.Parent = row

    local toggleCorner = Instance.new("UICorner")
    toggleCorner.CornerRadius = UDim.new(0, 6)
    toggleCorner.Parent = toggle

    local value = initialValue

    local function refresh()
        toggle.Text = value and "ON" or "OFF"
        toggle.BackgroundColor3 = value
            and Color3.fromRGB(44, 135, 94)
            or Color3.fromRGB(58, 65, 80)
        toggle.TextColor3 = Color3.fromRGB(245, 248, 252)
    end

    toggle.Activated:Connect(function()
        value = not value
        refresh()
        callback(value)
    end)

    refresh()
    return function(newValue)
        value = newValue
        refresh()
        callback(value)
    end
end

local renderStatus = Instance.new("TextLabel")
renderStatus.Position = UDim2.fromOffset(22, 300)
renderStatus.Size = UDim2.new(1, -44, 0, 34)
renderStatus.BackgroundColor3 = Color3.fromRGB(27, 32, 43)
renderStatus.BorderSizePixel = 0
renderStatus.Text = "Players: checking..."
renderStatus.TextColor3 = Color3.fromRGB(160, 174, 195)
renderStatus.TextSize = 10
renderStatus.Font = Enum.Font.Gotham
renderStatus.TextWrapped = true
renderStatus.TextXAlignment = Enum.TextXAlignment.Left
renderStatus.Parent = renderPage

local statusCorner = Instance.new("UICorner")
statusCorner.CornerRadius = UDim.new(0, 8)
statusCorner.Parent = renderStatus

local statusPadding = Instance.new("UIPadding")
statusPadding.PaddingLeft = UDim.new(0, 12)
statusPadding.PaddingRight = UDim.new(0, 12)
statusPadding.Parent = renderStatus

local flySpeedLabel = Instance.new("TextLabel")
flySpeedLabel.Position = UDim2.fromOffset(22, 95)
flySpeedLabel.Size = UDim2.new(1, -44, 0, 24)
flySpeedLabel.BackgroundTransparency = 1
flySpeedLabel.Text = "Fly speed: " .. tostring(FLY_SPEED)
flySpeedLabel.TextColor3 = Color3.fromRGB(215, 222, 235)
flySpeedLabel.TextSize = 13
flySpeedLabel.Font = Enum.Font.GothamSemibold
flySpeedLabel.TextXAlignment = Enum.TextXAlignment.Left
flySpeedLabel.Parent = movementPage

local function makeSmallButton(parent, text, x)
    local button = Instance.new("TextButton")
    button.Position = UDim2.fromOffset(x, 125)
    button.Size = UDim2.fromOffset(54, 32)
    button.BackgroundColor3 = Color3.fromRGB(48, 56, 72)
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(245, 247, 252)
    button.TextSize = 16
    button.Font = Enum.Font.GothamBold
    button.Parent = parent

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = button
    return button
end

local speedDown = makeSmallButton(movementPage, "-", 22)
local speedUp = makeSmallButton(movementPage, "+", 84)

local movementHint = Instance.new("TextLabel")
movementHint.Position = UDim2.fromOffset(22, 168)
movementHint.Size = UDim2.new(1, -44, 0, 44)
movementHint.BackgroundTransparency = 1
movementHint.Text = "WASD — move   |   Space — up\nLeft Ctrl — down"
movementHint.TextColor3 = Color3.fromRGB(135, 146, 165)
movementHint.TextSize = 11
movementHint.Font = Enum.Font.Gotham
movementHint.TextXAlignment = Enum.TextXAlignment.Left
movementHint.Parent = movementPage

local settingsInfo = Instance.new("TextLabel")
settingsInfo.Position = UDim2.fromOffset(22, 95)
settingsInfo.Size = UDim2.new(1, -44, 0, 90)
settingsInfo.BackgroundColor3 = Color3.fromRGB(27, 32, 43)
settingsInfo.BorderSizePixel = 0
settingsInfo.Text = "Panel key: Right Ctrl\n\nESP can only show characters replicated to this client. A LocalScript cannot change Workspace.StreamingEnabled or ModelStreamingMode. Configure streaming in Studio/server settings if distant characters are missing."
settingsInfo.TextColor3 = Color3.fromRGB(175, 185, 202)
settingsInfo.TextSize = 11
settingsInfo.Font = Enum.Font.Gotham
settingsInfo.TextWrapped = true
settingsInfo.TextXAlignment = Enum.TextXAlignment.Left
settingsInfo.TextYAlignment = Enum.TextYAlignment.Top
settingsInfo.Parent = settingsPage

local settingsInfoCorner = Instance.new("UICorner")
settingsInfoCorner.CornerRadius = UDim.new(0, 8)
settingsInfoCorner.Parent = settingsInfo

local settingsInfoPadding = Instance.new("UIPadding")
settingsInfoPadding.PaddingTop = UDim.new(0, 12)
settingsInfoPadding.PaddingLeft = UDim.new(0, 12)
settingsInfoPadding.PaddingRight = UDim.new(0, 12)
settingsInfo.Parent = settingsPage

--// ESP HELPERS
local function getTeamStyle(target)
    if teamColorsEnabled and localPlayer.Team and target.Team then
        if localPlayer.Team == target.Team then
            return "ALLY", ALLY_COLOR
        end
        return "ENEMY", ENEMY_COLOR
    end
    return "PLAYER", DEFAULT_ESP_COLOR
end

local function getWeaponName(target, character)
    local tool = character and character:FindFirstChildOfClass("Tool")
    if tool then
        return tool.Name
    end

    for _, container in ipairs({character, target}) do
        if container then
            for _, fieldName in ipairs(WEAPON_FIELDS) do
                local attribute = container:GetAttribute(fieldName)
                if typeof(attribute) == "string" and attribute ~= "" then
                    return attribute
                end

                local value = container:FindFirstChild(fieldName)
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

    return "Not replicated"
end

local function disconnectList(list)
    for _, connection in ipairs(list) do
        connection:Disconnect()
    end
    table.clear(list)
end


--// FALLBACK FOR CUSTOM MATCH RIGS IN WORKSPACE
-- Covers FPS systems where the visible match rig is not Player.Character.
-- Humanoid NPCs/dummies may also be detected by this fallback.

local function findModelOwner(model)
    local directOwner = Players:GetPlayerFromCharacter(model)
    if directOwner then return directOwner end

    for _, key in ipairs({"UserId", "PlayerUserId", "OwnerUserId", "OwnerId"}) do
        local id = model:GetAttribute(key)
        if typeof(id) == "number" then
            local ok, owner = pcall(function()
                return Players:GetPlayerByUserId(math.floor(id))
            end)
            if ok and owner then return owner end
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player.Name == model.Name or player.DisplayName == model.Name then
            return player
        end
    end

    for _, key in ipairs({"PlayerName", "OwnerName", "Username"}) do
        local name = model:GetAttribute(key)
        if typeof(name) == "string" then
            local owner = Players:FindFirstChild(name)
            if owner then return owner end
        end
    end

    return nil
end

local function getRigRoot(model)
    return model:FindFirstChild("HumanoidRootPart", true)
        or model.PrimaryPart
        or model:FindFirstChild("UpperTorso", true)
        or model:FindFirstChild("Torso", true)
        or model:FindFirstChildWhichIsA("BasePart", true)
end

local function getRigWeapon(model, owner)
    local tool = model:FindFirstChildWhichIsA("Tool", true)
    if tool then return tool.Name end

    for _, container in ipairs({model, owner}) do
        if container then
            for _, key in ipairs(WEAPON_FIELDS) do
                local value = container:GetAttribute(key)
                if typeof(value) == "string" and value ~= "" then
                    return value
                end
            end
        end
    end

    return "Not detected"
end

local function updateWorldRig(model, record)
    if not model.Parent or not record.humanoid then return end

    local owner = findModelOwner(model)
    local relation = "MODEL"
    local color = DEFAULT_ESP_COLOR
    if owner then
        relation, color = getTeamStyle(owner)
    end

    local displayName = model:GetAttribute("PlayerName")
    if typeof(displayName) ~= "string" or displayName == "" then
        displayName = owner and owner.DisplayName or model.Name
    end

    local hp = math.max(0, record.humanoid.Health)
    local maxHp = math.max(1, record.humanoid.MaxHealth)

    record.highlight.FillColor = color
    record.infoLabel.Visible = namesEnabled or healthEnabled or weaponsEnabled

    local lines = {}
    if namesEnabled then
        table.insert(lines, relation .. " | " .. displayName)
    end
    if healthEnabled then
        table.insert(lines, string.format("HP: %d / %d",
            math.floor(hp + 0.5), math.floor(maxHp + 0.5)))
    end
    if weaponsEnabled then
        table.insert(lines, "Weapon: " .. getRigWeapon(model, owner))
    end

    record.infoLabel.Text = table.concat(lines, "\n")
    record.infoLabel.TextColor3 = Color3.fromRGB(245, 247, 252)
end

local function removeWorldRig(model)
    local record = worldModelRecords[model]
    if not record then return end

    disconnectList(record.connections)
    if record.highlight then record.highlight:Destroy() end
    if record.billboard then record.billboard:Destroy() end
    worldModelRecords[model] = nil
end

local function attachWorldRig(model)
    if not espEnabled or not model:IsA("Model") or worldModelRecords[model] then return end
    if model == localPlayer.Character or not model:IsDescendantOf(workspace) then return end

    local humanoid = model:FindFirstChildWhichIsA("Humanoid", true)
    local root = getRigRoot(model)
    if not humanoid or not root then return end

    local owner = findModelOwner(model)
    -- Standard player characters already have the normal Player watcher.
    if owner and owner.Character == model then return end

    local record = {connections = {}, humanoid = humanoid}
    worldModelRecords[model] = record

    local highlight = Instance.new("Highlight")
    highlight.Name = "QA_CustomRig_ESP"
    highlight.Adornee = model
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.FillTransparency = 0.82
    highlight.OutlineTransparency = 0
    highlight.Parent = workspace
    record.highlight = highlight

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "QA_CustomRig_Info"
    billboard.Adornee = model:FindFirstChild("Head", true) or root
    billboard.Size = UDim2.fromOffset(205, 62)
    billboard.StudsOffset = Vector3.new(0, 2.8, 0)
    billboard.AlwaysOnTop = true
    billboard.LightInfluence = 0
    billboard.Parent = playerGui
    record.billboard = billboard

    local label = Instance.new("TextLabel")
    label.Name = "Info"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundColor3 = Color3.fromRGB(16, 19, 26)
    label.BackgroundTransparency = 0.12
    label.BorderSizePixel = 0
    label.Font = Enum.Font.GothamBold
    label.TextSize = 11
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.Parent = billboard
    record.infoLabel = label

    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 8)
    padding.PaddingRight = UDim.new(0, 8)
    padding.Parent = label

    local function refresh()
        if worldModelRecords[model] then
            updateWorldRig(model, record)
        end
    end

    table.insert(record.connections, humanoid.HealthChanged:Connect(refresh))
    table.insert(record.connections,
        humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(refresh))
    table.insert(record.connections, model.ChildAdded:Connect(refresh))
    table.insert(record.connections, model.ChildRemoved:Connect(refresh))
    updateWorldRig(model, record)

    print("[QA ESP] Custom Workspace rig attached: " .. model:GetFullName())
end

local function scanWorkspaceRigs()
    if not espEnabled then return end
    for _, item in ipairs(workspace:GetDescendants()) do
        if item:IsA("Model") then
            attachWorldRig(item)
        end
    end
end

workspace.DescendantAdded:Connect(function(item)
    if not espEnabled then return end
    task.defer(function()
        local current = item
        while current and current ~= workspace do
            if current:IsA("Model") then
                attachWorldRig(current)
            end
            current = current.Parent
        end
    end)
end)

workspace.DescendantRemoving:Connect(function(item)
    if item:IsA("Model") then
        removeWorldRig(item)
    end
end)

local function clearCharacterVisuals(record)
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

local function updatePlayerInfo(target, record)
    if not record.character or not record.humanoid then
        return
    end

    local teamText, teamColor = getTeamStyle(target)

    if record.highlight then
        record.highlight.FillColor = teamColor
        record.highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    end

    if record.nameLabel then
        record.nameLabel.Visible = namesEnabled
        record.nameLabel.Text = teamText .. "  |  " .. target.DisplayName
        record.nameLabel.TextColor3 = teamColor
    end

    local maxHealth = math.max(record.humanoid.MaxHealth, 1)
    local health = math.clamp(record.humanoid.Health, 0, maxHealth)
    local ratio = health / maxHealth

    if record.healthLabel then
        record.healthLabel.Visible = healthEnabled
        record.healthLabel.Text = string.format("HP: %d / %d",
            math.floor(health + 0.5), math.floor(maxHealth + 0.5))
    end

    if record.healthFill then
        record.healthFill.Visible = healthEnabled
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
        record.weaponLabel.Visible = weaponsEnabled
        record.weaponLabel.Text = "Weapon: " .. getWeaponName(target, record.character)
    end
end

local function createPlayerBillboard(target, record, character, anchor, humanoid)
    -- BillboardGui lives in PlayerGui and points at the character part.
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "QA_PlayerInfo_" .. target.UserId
    billboard.Adornee = anchor
    billboard.Size = UDim2.fromOffset(205, 79)
    billboard.StudsOffset = Vector3.new(0, 2.8, 0)
    billboard.AlwaysOnTop = true
    billboard.LightInfluence = 0
    billboard.Parent = playerGui

    local background = Instance.new("Frame")
    background.Size = UDim2.fromScale(1, 1)
    background.BackgroundColor3 = Color3.fromRGB(16, 19, 26)
    background.BackgroundTransparency = 0.12
    background.BorderSizePixel = 0
    background.Parent = billboard

    local bgCorner = Instance.new("UICorner")
    bgCorner.CornerRadius = UDim.new(0, 7)
    bgCorner.Parent = background

    local function makeText(name, y, height, size, bold)
        local label = Instance.new("TextLabel")
        label.Name = name
        label.Position = UDim2.fromOffset(8, y)
        label.Size = UDim2.new(1, -16, 0, height)
        label.BackgroundTransparency = 1
        label.TextColor3 = Color3.fromRGB(231, 235, 244)
        label.TextSize = size
        label.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextTruncate = Enum.TextTruncate.AtEnd
        label.Parent = background
        return label
    end

    record.nameLabel = makeText("PlayerName", 3, 19, 12, true)
    record.weaponLabel = makeText("Weapon", 23, 17, 10, false)
    record.healthLabel = makeText("Health", 42, 14, 10, false)

    local healthTrack = Instance.new("Frame")
    healthTrack.Name = "HealthTrack"
    healthTrack.Position = UDim2.fromOffset(8, 61)
    healthTrack.Size = UDim2.new(1, -16, 0, 8)
    healthTrack.BackgroundColor3 = Color3.fromRGB(61, 67, 78)
    healthTrack.BorderSizePixel = 0
    healthTrack.Parent = background

    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(0, 4)
    trackCorner.Parent = healthTrack

    record.healthFill = Instance.new("Frame")
    record.healthFill.Name = "HealthFill"
    record.healthFill.Size = UDim2.fromScale(1, 1)
    record.healthFill.BackgroundColor3 = Color3.fromRGB(70, 220, 100)
    record.healthFill.BorderSizePixel = 0
    record.healthFill.Parent = healthTrack

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(0, 4)
    fillCorner.Parent = record.healthFill

    record.billboard = billboard
    record.humanoid = humanoid

    table.insert(record.characterConnections, humanoid.HealthChanged:Connect(function()
        updatePlayerInfo(target, record)
    end))

    table.insert(record.characterConnections,
        humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function()
            updatePlayerInfo(target, record)
        end))

    local function updateWeapon()
        updatePlayerInfo(target, record)
    end

    table.insert(record.characterConnections, character.ChildAdded:Connect(updateWeapon))
    table.insert(record.characterConnections, character.ChildRemoved:Connect(updateWeapon))

    for _, fieldName in ipairs(WEAPON_FIELDS) do
        table.insert(record.characterConnections,
            character:GetAttributeChangedSignal(fieldName):Connect(updateWeapon))
        table.insert(record.characterConnections,
            target:GetAttributeChangedSignal(fieldName):Connect(updateWeapon))
    end

    updatePlayerInfo(target, record)
end

local function bindCharacter(target, character, record)
    clearCharacterVisuals(record)
    record.character = character

    task.spawn(function()
        local humanoid = character:WaitForChild("Humanoid", 12)
        local rootPart = character:WaitForChild("HumanoidRootPart", 12)

        if not humanoid or not rootPart then
            warn("[QA ESP] No Humanoid/RootPart for " .. target.Name)
            return
        end

        if not espEnabled or record.character ~= character
            or target.Character ~= character or not character:IsDescendantOf(workspace) then
            return
        end

        -- Parent to Workspace; AlwaysOnTop makes the highlight visible through geometry.
        local highlight = Instance.new("Highlight")
        highlight.Name = "QA_ESP_" .. target.UserId
        highlight.Adornee = character
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Enabled = true
        highlight.FillTransparency = 0.82
        highlight.OutlineTransparency = 0
        highlight.Parent = workspace
        record.highlight = highlight

        local head = character:FindFirstChild("Head")
        createPlayerBillboard(target, record, character, head or rootPart, humanoid)

        print("[QA ESP] Attached to " .. target.Name)
    end)
end

local function removePlayer(target)
    local record = records[target]
    if not record then
        return
    end

    disconnectList(record.connections)
    clearCharacterVisuals(record)
    records[target] = nil
end

local function watchPlayer(target)
    if target == localPlayer or records[target] then
        return
    end

    local record = {
        connections = {},
        characterConnections = {},
    }
    records[target] = record

    table.insert(record.connections, target.CharacterAdded:Connect(function(character)
        if espEnabled then
            bindCharacter(target, character, record)
        end
    end))

    table.insert(record.connections, target.CharacterRemoving:Connect(function()
        clearCharacterVisuals(record)
    end))

    if target.Character then
        bindCharacter(target, target.Character, record)
    end
end

local function setESP(enabled)
    espEnabled = enabled

    if enabled then
        -- No Team check: every player returned by Players:GetPlayers() is processed.
        for _, target in ipairs(Players:GetPlayers()) do
            watchPlayer(target)
        end
        scanWorkspaceRigs()
    else
        local models = {}
        for model in pairs(worldModelRecords) do
            table.insert(models, model)
        end
        for _, model in ipairs(models) do
            removeWorldRig(model)
        end

        local targets = {}
        for target in pairs(records) do
            table.insert(targets, target)
        end
        for _, target in ipairs(targets) do
            removePlayer(target)
        end
    end
end

local function refreshAllPlayerInfo()
    for target, record in pairs(records) do
        updatePlayerInfo(target, record)
    end
    for model, record in pairs(worldModelRecords) do
        updateWorldRig(model, record)
    end
end

Players.PlayerAdded:Connect(function(target)
    if espEnabled then
        watchPlayer(target)
    end
end)

Players.PlayerRemoving:Connect(removePlayer)

localPlayer:GetPropertyChangedSignal("Team"):Connect(refreshAllPlayerInfo)

--// FLY
local function stopFly()
    if flyConnection then
        flyConnection:Disconnect()
        flyConnection = nil
    end

    local character = localPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")

    if rootPart then
        rootPart.AssemblyLinearVelocity = Vector3.zero
    end

    if humanoid then
        humanoid.PlatformStand = false
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
end

local function startFly()
    local character = localPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")

    if not humanoid or not rootPart then
        flyEnabled = false
        warn("[QA Fly] Character is not ready")
        return
    end

    humanoid.PlatformStand = true

    flyConnection = RunService.RenderStepped:Connect(function()
        if not flyEnabled or not rootPart.Parent then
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

        rootPart.AssemblyLinearVelocity = direction.Magnitude > 0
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

end

--// TOGGLE CALLBACKS
makeToggle(renderPage, 78, "Player ESP", "Highlight all replicated players through walls", false, setESP)
makeToggle(renderPage, 132, "Names", "Display player names above characters", true, function(value)
    namesEnabled = value
    refreshAllPlayerInfo()
end)
makeToggle(renderPage, 186, "Health", "Display current HP and health bar", true, function(value)
    healthEnabled = value
    refreshAllPlayerInfo()
end)
makeToggle(renderPage, 240, "Weapons", "Display equipped Tool / replicated weapon name", true, function(value)
    weaponsEnabled = value
    refreshAllPlayerInfo()
end)

makeToggle(settingsPage, 205, "Team colors", "Blue = ally, red = enemy; never hides either team", true, function(value)
    teamColorsEnabled = value
    refreshAllPlayerInfo()
end)

local flyToggleSetter = makeToggle(movementPage, 38, "Fly", "WASD, Space and Left Ctrl", false, setFly)

speedDown.Activated:Connect(function()
    FLY_SPEED = math.max(MIN_FLY_SPEED, FLY_SPEED - 5)
    flySpeedLabel.Text = "Fly speed: " .. tostring(FLY_SPEED)
end)

speedUp.Activated:Connect(function()
    FLY_SPEED = math.min(MAX_FLY_SPEED, FLY_SPEED + 5)
    flySpeedLabel.Text = "Fly speed: " .. tostring(FLY_SPEED)
end)

local function showPage(name)
    for pageName, page in pairs(pages) do
        page.Visible = pageName == name
    end

    for buttonName, button in pairs(navButtons) do
        local selected = buttonName == name
        button.BackgroundColor3 = selected
            and Color3.fromRGB(47, 59, 78)
            or Color3.fromRGB(21, 25, 34)
        button.TextColor3 = selected
            and Color3.fromRGB(245, 247, 252)
            or Color3.fromRGB(155, 164, 181)
    end
end

navButtons.Render.Activated:Connect(function()
    showPage("Render")
end)
navButtons.Movement.Activated:Connect(function()
    showPage("Movement")
end)
navButtons.Settings.Activated:Connect(function()
    showPage("Settings")
end)

-- Update the diagnostics even while ESP is disabled.
task.spawn(function()
    while gui.Parent do
        if espEnabled then
            scanWorkspaceRigs()
        end

        local totalPlayers = 0
        local loadedCharacters = 0
        local activeHighlights = 0

        for _, target in ipairs(Players:GetPlayers()) do
            if target ~= localPlayer then
                totalPlayers += 1
                local character = target.Character

                if character and character:IsDescendantOf(workspace)
                    and character:FindFirstChildOfClass("Humanoid")
                    and character:FindFirstChild("HumanoidRootPart") then
                    loadedCharacters += 1
                end

                local record = records[target]
                if record and record.highlight and record.highlight.Parent then
                    activeHighlights += 1
                end
            end
        end

        local message = string.format(
            "Players: %d   |   Characters on client: %d   |   ESP attached: %d",
            totalPlayers, loadedCharacters, activeHighlights
        )

        if loadedCharacters < totalPlayers then
            message ..= "\nSome characters are not replicated to this client. Check Workspace.StreamingEnabled / server-side character streaming settings."
        elseif espEnabled and totalPlayers > 0 and activeHighlights == 0 then
            message ..= "\nNo ESP attached yet. Check Output for [QA ESP] warnings."
        elseif not espEnabled then
            message ..= "\nTurn on Player ESP to test the overlay."
        end

        local customRigCount = 0
        for model in pairs(worldModelRecords) do
            if model.Parent then
                customRigCount += 1
                activeHighlights += 1
            else
                removeWorldRig(model)
            end
        end

        renderStatus.Text = message .. string.format(" | Workspace rigs: %d", customRigCount)

        if espEnabled then
            for _, target in ipairs(Players:GetPlayers()) do
                if target ~= localPlayer then
                    watchPlayer(target)
                    local record = records[target]
                    if record and target.Character and record.character ~= target.Character then
                        bindCharacter(target, target.Character, record)
                    end
                    if record then
                        updatePlayerInfo(target, record)
                    end
                end
            end

            for model, record in pairs(worldModelRecords) do
                updateWorldRig(model, record)
            end
        end

        task.wait(1.0)
    end
end)

UIS.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightControl then
        panel.Visible = not panel.Visible
    end
end)

localPlayer.CharacterAdded:Connect(function()
    if flyEnabled then
        flyToggleSetter(false)
    end
end)

showPage("Render")
print("[QA PANEL] Loaded. Right Ctrl opens/closes the panel.")
