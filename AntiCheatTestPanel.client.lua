--[[
    ROBLOX FPS QA TOOLKIT
    One LocalScript for YOUR OWN Roblox experience.
    Place in StarterPlayer > StarterPlayerScripts.

    RightControl: show/hide panel
    Render: player ESP, names, HP, equipped weapon
    Aim: mild camera aim assist while holding Right Mouse Button
    Movement: Fly and speed controls

    Aim Assist only targets opposing players and requires line of sight.
    ESP only sees characters replicated to this client.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

--// CONFIG
local FLY_SPEED = 55
local MIN_FLY_SPEED = 20
local MAX_FLY_SPEED = 120

local AIM_STRENGTH = 0.08 -- 0.01 = subtle, 0.25 = stronger
local AIM_FOV = 120       -- pixels from the center of the screen
local MIN_AIM_FOV = 50
local MAX_AIM_FOV = 260

local ALLY_COLOR = Color3.fromRGB(80, 165, 255)
local ENEMY_COLOR = Color3.fromRGB(255, 82, 82)
local DEFAULT_ESP_COLOR = Color3.fromRGB(255, 82, 82)

local espEnabled = false
local namesEnabled = true
local healthEnabled = true
local weaponsEnabled = true
local teamColorsEnabled = true

local aimEnabled = false
local aimHeld = false
local teamCheckEnabled = true
local flyEnabled = false

local playerRecords = {}
local flyConnection

local WEAPON_FIELDS = {
    "EquippedWeapon",
    "CurrentWeapon",
    "WeaponName",
    "Weapon",
}

--// SMALL UI HELPERS
local function corner(instance, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = instance
    return c
end

local function makeLabel(parent, name, position, size, text, fontSize, bold)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Position = position
    label.Size = size
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(232, 236, 245)
    label.TextSize = fontSize
    label.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = parent
    return label
end

--// GUI ROOT
local oldGui = PlayerGui:FindFirstChild("AntiCheatQAPanel")
if oldGui then
    oldGui:Destroy()
end

local Gui = Instance.new("ScreenGui")
Gui.Name = "AntiCheatQAPanel"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 60
Gui.Parent = PlayerGui

local Panel = Instance.new("Frame")
Panel.Name = "Main"
Panel.Size = UDim2.fromOffset(650, 430)
Panel.Position = UDim2.new(0.5, -325, 0.5, -215)
Panel.BackgroundColor3 = Color3.fromRGB(18, 21, 29)
Panel.BorderSizePixel = 0
Panel.Parent = Gui
corner(Panel, 12)

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(54, 62, 78)
panelStroke.Thickness = 1
panelStroke.Parent = Panel

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 50)
TopBar.BackgroundColor3 = Color3.fromRGB(23, 27, 37)
TopBar.BorderSizePixel = 0
TopBar.Parent = Panel
corner(TopBar, 12)

makeLabel(
    TopBar,
    "Title",
    UDim2.fromOffset(18, 0),
    UDim2.new(1, -150, 1, 0),
    "ROBLOX  /  FPS QA TOOLKIT",
    15,
    true
)

local keyBadge = Instance.new("TextLabel")
keyBadge.AnchorPoint = Vector2.new(1, 0.5)
keyBadge.Position = UDim2.new(1, -16, 0.5, 0)
keyBadge.Size = UDim2.fromOffset(112, 24)
keyBadge.BackgroundColor3 = Color3.fromRGB(42, 48, 62)
keyBadge.Text = "RIGHT CTRL"
keyBadge.TextColor3 = Color3.fromRGB(195, 205, 222)
keyBadge.TextSize = 10
keyBadge.Font = Enum.Font.GothamBold
keyBadge.Parent = TopBar
corner(keyBadge, 5)

--// SIDEBAR
local Sidebar = Instance.new("Frame")
Sidebar.Position = UDim2.fromOffset(0, 50)
Sidebar.Size = UDim2.new(0, 150, 1, -50)
Sidebar.BackgroundColor3 = Color3.fromRGB(21, 25, 34)
Sidebar.BorderSizePixel = 0
Sidebar.Parent = Panel

makeLabel(
    Sidebar,
    "MenuCaption",
    UDim2.fromOffset(16, 17),
    UDim2.new(1, -28, 0, 18),
    "MENU",
    10,
    true
).TextColor3 = Color3.fromRGB(115, 126, 146)

local NavButtons = {}
local Pages = {}

local function makeNav(name, caption, y)
    local button = Instance.new("TextButton")
    button.Name = name .. "Tab"
    button.Position = UDim2.fromOffset(10, y)
    button.Size = UDim2.new(1, -20, 0, 40)
    button.BackgroundColor3 = Color3.fromRGB(21, 25, 34)
    button.BorderSizePixel = 0
    button.Text = caption
    button.TextColor3 = Color3.fromRGB(155, 164, 181)
    button.TextSize = 13
    button.Font = Enum.Font.GothamSemibold
    button.TextXAlignment = Enum.TextXAlignment.Left
    button.AutoButtonColor = false
    button.Parent = Sidebar
    corner(button, 7)

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 12)
    pad.Parent = button

    NavButtons[name] = button
    return button
end

makeNav("Render", "◈   Render", 48)
makeNav("Aim", "◎   Aim Assist", 94)
makeNav("Movement", "↗   Movement", 140)
makeNav("Settings", "⚙   Settings", 186)

local sideFooter = makeLabel(
    Sidebar,
    "Footer",
    UDim2.new(0, 14, 1, -40),
    UDim2.new(1, -25, 0, 25),
    "OWN GAME / QA",
    9,
    true
)
sideFooter.TextColor3 = Color3.fromRGB(87, 98, 117)

--// PAGE CONTAINER
local Content = Instance.new("Frame")
Content.Position = UDim2.fromOffset(150, 50)
Content.Size = UDim2.new(1, -150, 1, -50)
Content.BackgroundTransparency = 1
Content.Parent = Panel

local function makePage(name)
    local page = Instance.new("Frame")
    page.Name = name .. "Page"
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Parent = Content
    Pages[name] = page
    return page
end

local function pageHeader(parent, heading, description)
    makeLabel(
        parent,
        "Heading",
        UDim2.fromOffset(22, 16),
        UDim2.new(1, -44, 0, 28),
        heading,
        20,
        true
    )

    local desc = makeLabel(
        parent,
        "Description",
        UDim2.fromOffset(22, 45),
        UDim2.new(1, -44, 0, 22),
        description,
        11,
        false
    )
    desc.TextColor3 = Color3.fromRGB(135, 146, 165)
end

local RenderPage = makePage("Render")
local AimPage = makePage("Aim")
local MovementPage = makePage("Movement")
local SettingsPage = makePage("Settings")

pageHeader(RenderPage, "Render", "Player overlays and match information")
pageHeader(AimPage, "Aim Assist", "Soft camera correction for testing your own game")
pageHeader(MovementPage, "Movement", "Movement tools for Studio QA")
pageHeader(SettingsPage, "Settings", "Panel and test configuration")

--// REUSABLE TOGGLE ROW
local function makeToggle(parent, y, titleText, description, initialValue, callback)
    local row = Instance.new("Frame")
    row.Position = UDim2.fromOffset(22, y)
    row.Size = UDim2.new(1, -44, 0, 53)
    row.BackgroundColor3 = Color3.fromRGB(27, 32, 43)
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row, 8)

    makeLabel(
        row,
        "ToggleTitle",
        UDim2.fromOffset(12, 6),
        UDim2.new(1, -100, 0, 20),
        titleText,
        13,
        true
    )

    local desc = makeLabel(
        row,
        "ToggleDescription",
        UDim2.fromOffset(12, 27),
        UDim2.new(1, -100, 0, 17),
        description,
        10,
        false
    )
    desc.TextColor3 = Color3.fromRGB(128, 139, 158)

    local button = Instance.new("TextButton")
    button.AnchorPoint = Vector2.new(1, 0.5)
    button.Position = UDim2.new(1, -10, 0.5, 0)
    button.Size = UDim2.fromOffset(62, 28)
    button.BorderSizePixel = 0
    button.TextSize = 11
    button.Font = Enum.Font.GothamBold
    button.Parent = row
    corner(button, 6)

    local value = initialValue

    local function refresh()
        button.Text = value and "ON" or "OFF"
        button.BackgroundColor3 = value
            and Color3.fromRGB(44, 135, 94)
            or Color3.fromRGB(58, 65, 80)
        button.TextColor3 = Color3.fromRGB(245, 248, 252)
    end

    button.Activated:Connect(function()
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

--// ADJUSTER ROW
local function makeAdjuster(parent, y, titleText, initialText, stepDown, stepUp)
    local row = Instance.new("Frame")
    row.Position = UDim2.fromOffset(22, y)
    row.Size = UDim2.new(1, -44, 0, 58)
    row.BackgroundColor3 = Color3.fromRGB(27, 32, 43)
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row, 8)

    makeLabel(
        row,
        "AdjusterTitle",
        UDim2.fromOffset(12, 0),
        UDim2.new(1, -180, 1, 0),
        titleText,
        12,
        true
    )

    local valueLabel = Instance.new("TextLabel")
    valueLabel.AnchorPoint = Vector2.new(1, 0.5)
    valueLabel.Position = UDim2.new(1, -82, 0.5, 0)
    valueLabel.Size = UDim2.fromOffset(66, 24)
    valueLabel.BackgroundTransparency = 1
    valueLabel.Text = initialText
    valueLabel.TextColor3 = Color3.fromRGB(215, 222, 235)
    valueLabel.TextSize = 12
    valueLabel.Font = Enum.Font.GothamSemibold
    valueLabel.Parent = row

    local minus = Instance.new("TextButton")
    minus.Position = UDim2.new(1, -65, 0.5, -14)
    minus.Size = UDim2.fromOffset(27, 28)
    minus.BackgroundColor3 = Color3.fromRGB(48, 56, 72)
    minus.BorderSizePixel = 0
    minus.Text = "-"
    minus.TextColor3 = Color3.new(1, 1, 1)
    minus.TextSize = 16
    minus.Font = Enum.Font.GothamBold
    minus.Parent = row
    corner(minus, 6)

    local plus = Instance.new("TextButton")
    plus.Position = UDim2.new(1, -33, 0.5, -14)
    plus.Size = UDim2.fromOffset(27, 28)
    plus.BackgroundColor3 = Color3.fromRGB(48, 56, 72)
    plus.BorderSizePixel = 0
    plus.Text = "+"
    plus.TextColor3 = Color3.new(1, 1, 1)
    plus.TextSize = 16
    plus.Font = Enum.Font.GothamBold
    plus.Parent = row
    corner(plus, 6)

    minus.Activated:Connect(stepDown)
    plus.Activated:Connect(stepUp)

    return function(text)
        valueLabel.Text = text
    end
end

--// RENDER PAGE
local renderStatus = Instance.new("TextLabel")
renderStatus.Position = UDim2.fromOffset(22, 322)
renderStatus.Size = UDim2.new(1, -44, 0, 54)
renderStatus.BackgroundColor3 = Color3.fromRGB(27, 32, 43)
renderStatus.BorderSizePixel = 0
renderStatus.Text = "Players: checking..."
renderStatus.TextColor3 = Color3.fromRGB(160, 174, 195)
renderStatus.TextSize = 10
renderStatus.Font = Enum.Font.Gotham
renderStatus.TextWrapped = true
renderStatus.TextXAlignment = Enum.TextXAlignment.Left
renderStatus.TextYAlignment = Enum.TextYAlignment.Center
renderStatus.Parent = RenderPage
corner(renderStatus, 8)

local statusPad = Instance.new("UIPadding")
statusPad.PaddingLeft = UDim.new(0, 12)
statusPad.PaddingRight = UDim.new(0, 12)
statusPad.Parent = renderStatus

--// AIM PAGE
local aimStatus = makeLabel(
    AimPage,
    "AimStatus",
    UDim2.fromOffset(22, 340),
    UDim2.new(1, -44, 0, 36),
    "Hold Right Mouse Button to activate.",
    10,
    false
)
aimStatus.TextColor3 = Color3.fromRGB(145, 156, 175)

-- FOV ring
local FovCircle = Instance.new("Frame")
FovCircle.Name = "AimFOV"
FovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FovCircle.Position = UDim2.fromScale(0.5, 0.5)
FovCircle.Size = UDim2.fromOffset(AIM_FOV * 2, AIM_FOV * 2)
FovCircle.BackgroundTransparency = 1
FovCircle.Visible = false
FovCircle.ZIndex = 5
FovCircle.Parent = Gui
corner(FovCircle, 999)

local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Color3.fromRGB(95, 190, 255)
fovStroke.Thickness = 1
fovStroke.Transparency = 0.25
fovStroke.Parent = FovCircle

--// MOVEMENT PAGE
local flySpeedLabel = makeLabel(
    MovementPage,
    "FlySpeed",
    UDim2.fromOffset(22, 220),
    UDim2.new(1, -44, 0, 24),
    "Fly speed: " .. tostring(FLY_SPEED),
    12,
    true
)

local movementHelp = makeLabel(
    MovementPage,
    "Controls",
    UDim2.fromOffset(22, 285),
    UDim2.new(1, -44, 0, 45),
    "WASD — move     Space — up     Left Ctrl — down",
    11,
    false
)
movementHelp.TextColor3 = Color3.fromRGB(135, 146, 165)

local flyMinus = Instance.new("TextButton")
flyMinus.Position = UDim2.fromOffset(22, 250)
flyMinus.Size = UDim2.fromOffset(46, 30)
flyMinus.BackgroundColor3 = Color3.fromRGB(48, 56, 72)
flyMinus.BorderSizePixel = 0
flyMinus.Text = "-"
flyMinus.TextColor3 = Color3.new(1, 1, 1)
flyMinus.TextSize = 16
flyMinus.Font = Enum.Font.GothamBold
flyMinus.Parent = MovementPage
corner(flyMinus, 6)

local flyPlus = Instance.new("TextButton")
flyPlus.Position = UDim2.fromOffset(76, 250)
flyPlus.Size = UDim2.fromOffset(46, 30)
flyPlus.BackgroundColor3 = Color3.fromRGB(48, 56, 72)
flyPlus.BorderSizePixel = 0
flyPlus.Text = "+"
flyPlus.TextColor3 = Color3.new(1, 1, 1)
flyPlus.TextSize = 16
flyPlus.Font = Enum.Font.GothamBold
flyPlus.Parent = MovementPage
corner(flyPlus, 6)

local function getTeamColor(target)
    if teamColorsEnabled and LocalPlayer.Team and target.Team then
        if LocalPlayer.Team == target.Team then
            return "ALLY", ALLY_COLOR
        end
        return "ENEMY", ENEMY_COLOR
    end
    return "PLAYER", DEFAULT_ESP_COLOR
end

--// WEAPON DETECTION
local function readWeaponContainer(container)
    if not container then
        return nil
    end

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

    return nil
end

local function getWeaponName(target, character)
    local equippedTool = character and character:FindFirstChildOfClass("Tool")
    if equippedTool then
        return equippedTool.Name
    end

    return readWeaponContainer(character)
        or readWeaponContainer(target)
        or "Not replicated"
end

--// PLAYER ESP
local function disconnectList(list)
    for _, connection in ipairs(list) do
        connection:Disconnect()
    end
    table.clear(list)
end

local function clearPlayerVisuals(record)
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

local function updatePlayerVisuals(target, record)
    if not record.character or not record.humanoid then
        return
    end

    local teamText, teamColor = getTeamColor(target)

    if record.highlight then
        record.highlight.FillColor = teamColor
        record.highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    end

    if record.nameLabel then
        record.nameLabel.Visible = namesEnabled
        record.nameLabel.Text = teamText .. " | " .. target.DisplayName
        record.nameLabel.TextColor3 = teamColor
    end

    local maxHealth = math.max(record.humanoid.MaxHealth, 1)
    local hp = math.clamp(record.humanoid.Health, 0, maxHealth)
    local ratio = hp / maxHealth

    if record.healthLabel then
        record.healthLabel.Visible = healthEnabled
        record.healthLabel.Text = string.format("HP: %d / %d",
            math.floor(hp + 0.5), math.floor(maxHealth + 0.5))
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
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "QA_PlayerInfo_" .. target.UserId
    billboard.Adornee = anchor
    billboard.Size = UDim2.fromOffset(205, 79)
    billboard.StudsOffset = Vector3.new(0, 2.8, 0)
    billboard.AlwaysOnTop = true
    billboard.LightInfluence = 0
    billboard.Parent = PlayerGui

    local background = Instance.new("Frame")
    background.Size = UDim2.fromScale(1, 1)
    background.BackgroundColor3 = Color3.fromRGB(16, 19, 26)
    background.BackgroundTransparency = 0.12
    background.BorderSizePixel = 0
    background.Parent = billboard
    corner(background, 7)

    local function addText(name, y, height, size, bold)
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

    record.nameLabel = addText("Name", 3, 19, 12, true)
    record.weaponLabel = addText("Weapon", 23, 17, 10, false)
    record.healthLabel = addText("Health", 42, 14, 10, false)

    local track = Instance.new("Frame")
    track.Position = UDim2.fromOffset(8, 61)
    track.Size = UDim2.new(1, -16, 0, 8)
    track.BackgroundColor3 = Color3.fromRGB(61, 67, 78)
    track.BorderSizePixel = 0
    track.Parent = background
    corner(track, 4)

    record.healthFill = Instance.new("Frame")
    record.healthFill.Size = UDim2.fromScale(1, 1)
    record.healthFill.BackgroundColor3 = Color3.fromRGB(70, 220, 100)
    record.healthFill.BorderSizePixel = 0
    record.healthFill.Parent = track
    corner(record.healthFill, 4)

    record.billboard = billboard
    record.humanoid = humanoid

    table.insert(record.characterConnections, humanoid.HealthChanged:Connect(function()
        updatePlayerVisuals(target, record)
    end))

    table.insert(record.characterConnections,
        humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function()
            updatePlayerVisuals(target, record)
        end))

    local function refreshWeapon()
        updatePlayerVisuals(target, record)
    end

    table.insert(record.characterConnections, character.ChildAdded:Connect(refreshWeapon))
    table.insert(record.characterConnections, character.ChildRemoved:Connect(refreshWeapon))

    for _, fieldName in ipairs(WEAPON_FIELDS) do
        table.insert(record.characterConnections,
            character:GetAttributeChangedSignal(fieldName):Connect(refreshWeapon))
        table.insert(record.characterConnections,
            target:GetAttributeChangedSignal(fieldName):Connect(refreshWeapon))
    end

    updatePlayerVisuals(target, record)
end

local function bindPlayerCharacter(target, character, record)
    clearPlayerVisuals(record)
    record.character = character

    task.spawn(function()
        local humanoid = character:WaitForChild("Humanoid", 10)
        local rootPart = character:WaitForChild("HumanoidRootPart", 10)

        if not humanoid or not rootPart then
            warn("[QA ESP] Character parts missing for " .. target.Name)
            return
        end

        if not espEnabled or target.Character ~= character
            or record.character ~= character then
            return
        end

        local highlight = Instance.new("Highlight")
        highlight.Name = "QA_ESP_" .. target.UserId
        highlight.Adornee = character
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.FillTransparency = 0.82
        highlight.OutlineTransparency = 0
        highlight.Parent = workspace
        record.highlight = highlight

        local anchor = character:FindFirstChild("Head") or rootPart
        createPlayerBillboard(target, record, character, anchor, humanoid)

        print("[QA ESP] Attached to player " .. target.Name)
    end)
end

local function removePlayer(target)
    local record = playerRecords[target]
    if not record then
        return
    end

    disconnectList(record.connections)
    clearPlayerVisuals(record)
    playerRecords[target] = nil
end

local function watchPlayer(target)
    if target == LocalPlayer or playerRecords[target] then
        return
    end

    local record = {
        connections = {},
        characterConnections = {},
    }
    playerRecords[target] = record

    table.insert(record.connections, target.CharacterAdded:Connect(function(character)
        if espEnabled then
            bindPlayerCharacter(target, character, record)
        end
    end))

    table.insert(record.connections, target.CharacterRemoving:Connect(function()
        clearPlayerVisuals(record)
    end))

    table.insert(record.connections, target:GetPropertyChangedSignal("Team"):Connect(function()
        updatePlayerVisuals(target, record)
    end))

    if target.Character then
        bindPlayerCharacter(target, target.Character, record)
    end
end

local function removeAllESP()
    local targets = {}
    for target in pairs(playerRecords) do
        table.insert(targets, target)
    end

    for _, target in ipairs(targets) do
        removePlayer(target)
    end
end

local function setESP(value)
    espEnabled = value

    if espEnabled then
        for _, target in ipairs(Players:GetPlayers()) do
            watchPlayer(target)
        end
    else
        removeAllESP()
    end
end

local function refreshAllPlayerVisuals()
    for target, record in pairs(playerRecords) do
        updatePlayerVisuals(target, record)
    end
end

Players.PlayerAdded:Connect(function(target)
    if espEnabled then
        watchPlayer(target)
    end
end)

Players.PlayerRemoving:Connect(removePlayer)

LocalPlayer:GetPropertyChangedSignal("Team"):Connect(refreshAllPlayerVisuals)

--// AIM ASSIST
local function isEnemy(target)
    if target == LocalPlayer then
        return false
    end

    if teamCheckEnabled and LocalPlayer.Team and target.Team then
        return LocalPlayer.Team ~= target.Team
    end

    -- When team check is off, or Teams are not assigned, allow all other players.
    return true
end

local function hasLineOfSight(targetCharacter, targetPart, camera)
    local origin = camera.CFrame.Position
    local direction = targetPart.Position - origin

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {LocalPlayer.Character}

    local result = workspace:Raycast(origin, direction, params)
    return result == nil or result.Instance:IsDescendantOf(targetCharacter)
end

local function getBestAimTarget()
    local camera = workspace.CurrentCamera
    if not camera then
        return nil
    end

    local viewport = camera.ViewportSize
    local screenCenter = Vector2.new(viewport.X / 2, viewport.Y / 2)

    local bestPart = nil
    local bestDistance = AIM_FOV

    for _, target in ipairs(Players:GetPlayers()) do
        if isEnemy(target) then
            local character = target.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local head = character and (character:FindFirstChild("Head")
                or character:FindFirstChild("HumanoidRootPart"))

            if character and humanoid and humanoid.Health > 0 and head then
                local point, onScreen = camera:WorldToViewportPoint(head.Position)

                if onScreen and point.Z > 0 then
                    local screenPoint = Vector2.new(point.X, point.Y)
                    local distance = (screenPoint - screenCenter).Magnitude

                    if distance < bestDistance and hasLineOfSight(character, head, camera) then
                        bestDistance = distance
                        bestPart = head
                    end
                end
            end
        end
    end

    return bestPart, bestDistance
end

local function updateFovCircle()
    local camera = workspace.CurrentCamera
    if not camera then
        return
    end

    local viewport = camera.ViewportSize
    FovCircle.Position = UDim2.fromOffset(viewport.X / 2, viewport.Y / 2)
    FovCircle.Size = UDim2.fromOffset(AIM_FOV * 2, AIM_FOV * 2)
    FovCircle.Visible = aimEnabled
end

RunService.RenderStepped:Connect(function()
    updateFovCircle()
end)

-- Run after Roblox's default camera update so the correction is not overwritten.
pcall(function()
    RunService:UnbindFromRenderStep("FPS_QA_AimAssist")
end)

RunService:BindToRenderStep(
    "FPS_QA_AimAssist",
    Enum.RenderPriority.Camera.Value + 1,
    function(deltaTime)
        if not aimEnabled or not aimHeld or Panel.Visible then
            aimStatus.Text = aimEnabled
                and "Hold Right Mouse Button to activate."
                or "Aim Assist is disabled."
            return
        end

        local camera = workspace.CurrentCamera
        if not camera then
            return
        end

        local targetPart = getBestAimTarget()
        if not targetPart then
            aimStatus.Text = "No enemy in FOV / line of sight."
            return
        end

        local desired = CFrame.lookAt(camera.CFrame.Position, targetPart.Position)
        local strength = math.clamp(AIM_STRENGTH, 0.01, 0.25)
        local alpha = 1 - math.pow(1 - strength, math.clamp(deltaTime * 60, 0, 3))
        camera.CFrame = camera.CFrame:Lerp(desired, alpha)
        aimStatus.Text = "Target: " .. targetPart.Parent.Name
    end
)

UIS.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        aimHeld = true
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        aimHeld = false
    end
end)

--// FLY
local function stopFly()
    if flyConnection then
        flyConnection:Disconnect()
        flyConnection = nil
    end

    local character = LocalPlayer.Character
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
    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")

    if not humanoid or not rootPart then
        flyEnabled = false
        warn("[QA Fly] Character is not ready.")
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

        if UIS:IsKeyDown(Enum.KeyCode.W) then
            direction += camera.CFrame.LookVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.S) then
            direction -= camera.CFrame.LookVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.D) then
            direction += camera.CFrame.RightVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.A) then
            direction -= camera.CFrame.RightVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then
            direction += Vector3.yAxis
        end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
            direction -= Vector3.yAxis
        end

        rootPart.AssemblyLinearVelocity = direction.Magnitude > 0
            and direction.Unit * FLY_SPEED
            or Vector3.zero
    end)
end

local function setFly(value)
    flyEnabled = value

    if flyEnabled then
        startFly()
    else
        stopFly()
    end
end

--// PAGE CONTROLS
makeToggle(RenderPage, 80, "Player ESP", "Highlight all replicated players through walls", false, setESP)
makeToggle(RenderPage, 137, "Names", "Display player names above characters", true, function(value)
    namesEnabled = value
    refreshAllPlayerVisuals()
end)
makeToggle(RenderPage, 194, "Health", "Display current HP and health bar", true, function(value)
    healthEnabled = value
    refreshAllPlayerVisuals()
end)
makeToggle(RenderPage, 251, "Weapons", "Display currently equipped Tool / weapon attribute", true, function(value)
    weaponsEnabled = value
    refreshAllPlayerVisuals()
end)

makeToggle(AimPage, 80, "Aim Assist", "Hold Right Mouse Button to activate", false, function(value)
    aimEnabled = value
    FovCircle.Visible = value
end)

local strengthLabel
strengthLabel = makeAdjuster(AimPage, 145, "Aim strength", string.format("%.2f", AIM_STRENGTH),
    function()
        AIM_STRENGTH = math.max(0.01, AIM_STRENGTH - 0.01)
        strengthLabel(string.format("%.2f", AIM_STRENGTH))
    end,
    function()
        AIM_STRENGTH = math.min(0.25, AIM_STRENGTH + 0.01)
        strengthLabel(string.format("%.2f", AIM_STRENGTH))
    end
)

local fovLabel
fovLabel = makeAdjuster(AimPage, 212, "Aim FOV", tostring(AIM_FOV) .. " px",
    function()
        AIM_FOV = math.max(MIN_AIM_FOV, AIM_FOV - 10)
        fovLabel(tostring(AIM_FOV) .. " px")
        updateFovCircle()
    end,
    function()
        AIM_FOV = math.min(MAX_AIM_FOV, AIM_FOV + 10)
        fovLabel(tostring(AIM_FOV) .. " px")
        updateFovCircle()
    end
)

makeToggle(AimPage, 279, "Team check", "Do not aim at players on your team", true, function(value)
    -- Team checking is the default behavior in this QA tool.
    -- Store the setting and apply in isEnemy().
    teamCheckEnabled = value
end)

local function updateFlySpeedLabel()
    flySpeedLabel.Text = "Fly speed: " .. tostring(FLY_SPEED)
end

flyMinus.Activated:Connect(function()
    FLY_SPEED = math.max(MIN_FLY_SPEED, FLY_SPEED - 5)
    updateFlySpeedLabel()
end)

flyPlus.Activated:Connect(function()
    FLY_SPEED = math.min(MAX_FLY_SPEED, FLY_SPEED + 5)
    updateFlySpeedLabel()
end)

local setFlyToggle = local setFlyToggle = makeToggle(MovementPage, 80, "Fly", "WASD, Space up, Left Ctrl down", false, setFly)

local function makeSettingsInfo(parent, y, text)
    local label = Instance.new("TextLabel")
    label.Position = UDim2.fromOffset(22, y)
    label.Size = UDim2.new(1, -44, 0, 100)
    label.BackgroundColor3 = Color3.fromRGB(27, 32, 43)
    label.BorderSizePixel = 0
    label.Text = text
    label.TextColor3 = Color3.fromRGB(175, 185, 202)
    label.TextSize = 11
    label.Font = Enum.Font.Gotham
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Top
    label.Parent = parent
    corner(label, 8)

    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 12)
    padding.PaddingLeft = UDim.new(0, 12)
    padding.PaddingRight = UDim.new(0, 12)
    padding.Parent = label
end

makeSettingsInfo(
    SettingsPage,
    90,
    "Panel: Right Ctrl\nAim Assist: hold Right Mouse Button\n\nThis toolkit is for testing your own Roblox experience. Only characters and weapon data replicated to the client can be displayed."
)

local function showPage(name)
    for pageName, page in pairs(Pages) do
        page.Visible = pageName == name
    end

    for buttonName, button in pairs(NavButtons) do
        local selected = buttonName == name
        button.BackgroundColor3 = selected
            and Color3.fromRGB(47, 59, 78)
            or Color3.fromRGB(21, 25, 34)
        button.TextColor3 = selected
            and Color3.fromRGB(245, 247, 252)
            or Color3.fromRGB(155, 164, 181)
    end
end

for name, button in pairs(NavButtons) do
    button.Activated:Connect(function()
        showPage(name)
    end)
end

--// DIAGNOSTICS
task.spawn(function()
    while Gui.Parent do
        local total = 0
        local characters = 0
        local highlights = 0

        for _, target in ipairs(Players:GetPlayers()) do
            if target ~= LocalPlayer then
                total += 1
                local character = target.Character

                if character and character:IsDescendantOf(workspace)
                    and character:FindFirstChildOfClass("Humanoid")
                    and character:FindFirstChild("HumanoidRootPart") then
                    characters += 1
                end

                local record = playerRecords[target]
                if record and record.highlight and record.highlight.Parent then
                    highlights += 1
                end
            end
        end

        renderStatus.Text = string.format(
            "Players: %d  |  Characters: %d  |  ESP attached: %d",
            total, characters, highlights
        )

        if espEnabled then
            for _, target in ipairs(Players:GetPlayers()) do
                if target ~= LocalPlayer then
                    watchPlayer(target)
                    local record = playerRecords[target]
                    if record and target.Character and record.character ~= target.Character then
                        bindPlayerCharacter(target, target.Character, record)
                    end
                    if record then
                        updatePlayerVisuals(target, record)
                    end
                end
            end
        end

        task.wait(0.75)
    end
end)

--// INPUT
UIS.InputBegan:Connect(function(input, processed)
    if input.KeyCode == Enum.KeyCode.RightControl and not processed then
        Panel.Visible = not Panel.Visible
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    if flyEnabled then
        setFlyToggle(false)
    end
end)

showPage("Render")
updateFovCircle()
print("[FPS QA TOOLKIT] Loaded. Right Ctrl opens/closes the panel.")
