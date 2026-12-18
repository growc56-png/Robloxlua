--[[
    FPS DEBUG ESP for your own Roblox experience.
    Install this as a LocalScript in StarterPlayer > StarterPlayerScripts.

    Features:
      - Chams / Highlight through walls
      - Player name
      - Health text and health bar
      - Equipped weapon name
      - Distance in studs
      - Team / enemy filter
      - Maximum render distance
      - Draggable GUI, RightControl to hide/show

    Important:
      This reads Player.Character, Humanoid, Tools and replicated attributes.
      Your game must replicate those objects/data to the client.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

--==================================================
-- CONFIG
--==================================================

local CONFIG = {
    MaxDistance = 125,
    MinDistance = 25,
    MaxAllowedDistance = 500,
    DistanceStep = 25,

    ChamsFillTransparency = 0.72,
    ChamsOutlineTransparency = 0,

    EnemyColor = Color3.fromRGB(255, 75, 75),
    AllyColor = Color3.fromRGB(75, 160, 255),
    UnknownTeamColor = Color3.fromRGB(255, 190, 75),

    UpdateInterval = 0.15,
}

local State = {
    ESP = false,
    Chams = true,
    Names = true,
    Health = true,
    Weapons = true,
    Distance = true,
    OnlyEnemies = true,
    TeamColors = true,
}

local Records = {}

local WEAPON_ATTRIBUTE_NAMES = {
    "EquippedWeapon",
    "CurrentWeapon",
    "WeaponName",
    "Weapon",
}

--==================================================
-- SMALL HELPERS
--==================================================

local function create(className, properties, parent)
    local object = Instance.new(className)

    for property, value in pairs(properties) do
        object[property] = value
    end

    object.Parent = parent
    return object
end

local function addCorner(object, radius)
    return create("UICorner", {
        CornerRadius = UDim.new(0, radius),
    }, object)
end

local function addStroke(object, color, thickness, transparency)
    return create("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
    }, object)
end

local function makeLabel(parent, text, position, size, fontSize, bold)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Position = position,
        Size = size,
        Text = text,
        TextColor3 = Color3.fromRGB(235, 239, 247),
        TextSize = fontSize,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }, parent)
end

local function disconnectAll(connections)
    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end
    table.clear(connections)
end

--==================================================
-- GUI ROOT
--==================================================

local oldGui = PlayerGui:FindFirstChild("FPSDebugESP")
if oldGui then
    oldGui:Destroy()
end

local Gui = create("ScreenGui", {
    Name = "FPSDebugESP",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 100,
}, PlayerGui)

local Main = create("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(630, 430),
    Position = UDim2.new(0.5, -315, 0.5, -215),
    BackgroundColor3 = Color3.fromRGB(17, 20, 28),
    BorderSizePixel = 0,
}, Gui)
addCorner(Main, 11)
addStroke(Main, Color3.fromRGB(59, 68, 84), 1, 0)

local TopBar = create("Frame", {
    Name = "TopBar",
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = Color3.fromRGB(25, 30, 40),
    BorderSizePixel = 0,
}, Main)
addCorner(TopBar, 11)

makeLabel(
    TopBar,
    "FPS  /  DEBUG OVERLAY",
    UDim2.fromOffset(17, 0),
    UDim2.new(1, -140, 1, 0),
    14,
    true
)

local KeyBadge = create("TextLabel", {
    Position = UDim2.new(1, -105, 0.5, -11),
    Size = UDim2.fromOffset(88, 22),
    BackgroundColor3 = Color3.fromRGB(46, 54, 69),
    Text = "RIGHT CTRL",
    TextColor3 = Color3.fromRGB(200, 210, 226),
    TextSize = 9,
    Font = Enum.Font.GothamBold,
}, TopBar)
addCorner(KeyBadge, 5)

-- Draggable title bar.
do
    local dragging = false
    local dragStart
    local startPosition

    TopBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPosition = Main.Position
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragStart
            Main.Position = UDim2.new(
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
end

--==================================================
-- SIDEBAR AND PAGES
--==================================================

local Sidebar = create("Frame", {
    Name = "Sidebar",
    Position = UDim2.fromOffset(0, 48),
    Size = UDim2.new(0, 145, 1, -48),
    BackgroundColor3 = Color3.fromRGB(21, 25, 34),
    BorderSizePixel = 0,
}, Main)

makeLabel(
    Sidebar,
    "SECTIONS",
    UDim2.fromOffset(14, 14),
    UDim2.new(1, -25, 0, 20),
    9,
    true
).TextColor3 = Color3.fromRGB(111, 124, 145)

local Content = create("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(145, 48),
    Size = UDim2.new(1, -145, 1, -48),
    BackgroundTransparency = 1,
}, Main)

local Pages = {}
local NavButtons = {}

local function makePage(name)
    local page = create("Frame", {
        Name = name .. "Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
    }, Content)

    Pages[name] = page
    return page
end

local function makeNavButton(name, text, y)
    local button = create("TextButton", {
        Name = name .. "Button",
        Position = UDim2.fromOffset(9, y),
        Size = UDim2.new(1, -18, 0, 39),
        BackgroundColor3 = Color3.fromRGB(21, 25, 34),
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Color3.fromRGB(160, 170, 188),
        TextSize = 12,
        Font = Enum.Font.GothamSemibold,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
    }, Sidebar)
    addCorner(button, 6)

    create("UIPadding", {
        PaddingLeft = UDim.new(0, 11),
    }, button)

    NavButtons[name] = button
    return button
end

makeNavButton("Render", "◈   RENDER", 47)
makeNavButton("Settings", "⚙   SETTINGS", 92)

local RenderPage = makePage("Render")
local SettingsPage = makePage("Settings")

local function makePageHeader(parent, title, description)
    makeLabel(
        parent,
        title,
        UDim2.fromOffset(20, 14),
        UDim2.new(1, -40, 0, 26),
        19,
        true
    )

    local desc = makeLabel(
        parent,
        description,
        UDim2.fromOffset(20, 41),
        UDim2.new(1, -40, 0, 19),
        10,
        false
    )
    desc.TextColor3 = Color3.fromRGB(132, 144, 164)
end

makePageHeader(RenderPage, "Player ESP", "Chams, health, weapons and player information")
makePageHeader(SettingsPage, "Settings", "Target filtering and overlay range")

--==================================================
-- UI CONTROLS
--==================================================

local function makeToggle(parent, y, title, description, initialValue, callback)
    local row = create("Frame", {
        Position = UDim2.fromOffset(20, y),
        Size = UDim2.new(1, -40, 0, 44),
        BackgroundColor3 = Color3.fromRGB(27, 32, 43),
        BorderSizePixel = 0,
    }, parent)
    addCorner(row, 7)

    makeLabel(
        row,
        title,
        UDim2.fromOffset(11, 3),
        UDim2.new(1, -100, 0, 19),
        11,
        true
    )

    local desc = makeLabel(
        row,
        description,
        UDim2.fromOffset(11, 22),
        UDim2.new(1, -100, 0, 17),
        9,
        false
    )
    desc.TextColor3 = Color3.fromRGB(130, 142, 161)

    local button = create("TextButton", {
        Position = UDim2.new(1, -68, 0.5, -13),
        Size = UDim2.fromOffset(57, 26),
        BackgroundColor3 = Color3.fromRGB(57, 65, 81),
        BorderSizePixel = 0,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        TextColor3 = Color3.fromRGB(245, 248, 252),
    }, row)
    addCorner(button, 6)

    local value = initialValue

    local function refresh()
        button.Text = value and "ON" or "OFF"
        button.BackgroundColor3 = value
            and Color3.fromRGB(43, 132, 91)
            or Color3.fromRGB(57, 65, 81)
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

local statusLabel = create("TextLabel", {
    Position = UDim2.fromOffset(20, 335),
    Size = UDim2.new(1, -40, 0, 29),
    BackgroundColor3 = Color3.fromRGB(27, 32, 43),
    BorderSizePixel = 0,
    Text = "Players: 0  |  In range: 0",
    TextColor3 = Color3.fromRGB(160, 174, 195),
    TextSize = 10,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
}, RenderPage)
addCorner(statusLabel, 6)

create("UIPadding", {
    PaddingLeft = UDim.new(0, 10),
}, statusLabel)

-- Render toggles.
makeToggle(RenderPage, 70, "ESP ENABLED", "Master switch for all player overlays", false, function(value)
    State.ESP = value
end)

makeToggle(RenderPage, 120, "CHAMS", "Highlight player models through geometry", true, function(value)
    State.Chams = value
end)

makeToggle(RenderPage, 170, "NAMES + DISTANCE", "Show player name and distance in studs", true, function(value)
    State.Names = value
    State.Distance = value
end)

makeToggle(RenderPage, 220, "HEALTH", "Show current HP and health bar", true, function(value)
    State.Health = value
end)

makeToggle(RenderPage, 270, "WEAPON", "Show currently equipped weapon", true, function(value)
    State.Weapons = value
end)

-- Settings page.
makeToggle(SettingsPage, 78, "ONLY OPPONENTS", "Hide players on your own team", true, function(value)
    State.OnlyEnemies = value
end)

makeToggle(SettingsPage, 130, "TEAM COLORS", "Red = opponent, blue = teammate", true, function(value)
    State.TeamColors = value
end)

local distanceRow = create("Frame", {
    Position = UDim2.fromOffset(20, 202),
    Size = UDim2.new(1, -40, 0, 63),
    BackgroundColor3 = Color3.fromRGB(27, 32, 43),
    BorderSizePixel = 0,
}, SettingsPage)
addCorner(distanceRow, 7)

makeLabel(
    distanceRow,
    "MAX DISTANCE",
    UDim2.fromOffset(11, 5),
    UDim2.new(1, -150, 0, 19),
    11,
    true
)

local distanceValue = makeLabel(
    distanceRow,
    tostring(CONFIG.MaxDistance) .. " studs",
    UDim2.fromOffset(11, 27),
    UDim2.new(1, -150, 0, 22),
    12,
    true
)
distanceValue.TextColor3 = Color3.fromRGB(148, 205, 255)

local function makeDistanceButton(text, x)
    local button = create("TextButton", {
        Position = UDim2.new(1, x, 0.5, -14),
        Size = UDim2.fromOffset(32, 28),
        BackgroundColor3 = Color3.fromRGB(49, 59, 76),
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Color3.fromRGB(245, 248, 252),
        TextSize = 16,
        Font = Enum.Font.GothamBold,
    }, distanceRow)
    addCorner(button, 6)
    return button
end

local distanceMinus = makeDistanceButton("-", -78)
local distancePlus = makeDistanceButton("+", -40)

local settingsNote = makeLabel(
    SettingsPage,
    "If team data is missing, the script keeps the player visible instead of hiding them. Assign Player.Team or a TeamName attribute for reliable enemy filtering.",
    UDim2.fromOffset(20, 283),
    UDim2.new(1, -40, 0, 57),
    10,
    false
)
settingsNote.TextColor3 = Color3.fromRGB(132, 144, 164)
settingsNote.TextYAlignment = Enum.TextYAlignment.Top
settingsNote.TextWrapped = true

local function updateDistanceValue()
    distanceValue.Text = tostring(CONFIG.MaxDistance) .. " studs"
end

distanceMinus.Activated:Connect(function()
    CONFIG.MaxDistance = math.max(
        CONFIG.MinDistance,
        CONFIG.MaxDistance - CONFIG.DistanceStep
    )
    updateDistanceValue()
end)

distancePlus.Activated:Connect(function()
    CONFIG.MaxDistance = math.min(
        CONFIG.MaxAllowedDistance,
        CONFIG.MaxDistance + CONFIG.DistanceStep
    )
    updateDistanceValue()
end)

local function showPage(name)
    for pageName, page in pairs(Pages) do
        page.Visible = pageName == name
    end

    for buttonName, button in pairs(NavButtons) do
        local selected = buttonName == name
        button.BackgroundColor3 = selected
            and Color3.fromRGB(47, 60, 79)
            or Color3.fromRGB(21, 25, 34)
        button.TextColor3 = selected
            and Color3.fromRGB(245, 248, 255)
            or Color3.fromRGB(160, 170, 188)
    end
end

NavButtons.Render.Activated:Connect(function()
    showPage("Render")
end)

NavButtons.Settings.Activated:Connect(function()
    showPage("Settings")
end)

--==================================================
-- TEAM / WEAPON HELPERS
--==================================================

local function getTeamToken(player)
    if player.Team then
        return string.lower(player.Team.Name)
    end

    local attributeKeys = {"TeamName", "Team", "Faction", "Side"}

    for _, key in ipairs(attributeKeys) do
        local value = player:GetAttribute(key)
        if value ~= nil and tostring(value) ~= "" then
            return string.lower(tostring(value))
        end
    end

    for _, key in ipairs(attributeKeys) do
        local child = player:FindFirstChild(key)
        if child and (child:IsA("StringValue") or child:IsA("IntValue")) then
            return string.lower(tostring(child.Value))
        end
    end

    return nil
end

local function getRelation(target)
    local myTeam = getTeamToken(LocalPlayer)
    local targetTeam = getTeamToken(target)

    if not myTeam or not targetTeam then
        return "UNKNOWN", CONFIG.UnknownTeamColor, false
    end

    if myTeam == targetTeam then
        return "ALLY", CONFIG.AllyColor, true
    end

    return "ENEMY", CONFIG.EnemyColor, false
end

local function getWeaponFromContainer(container)
    if not container then
        return nil
    end

    for _, key in ipairs(WEAPON_ATTRIBUTE_NAMES) do
        local attribute = container:GetAttribute(key)
        if attribute ~= nil and tostring(attribute) ~= "" then
            return tostring(attribute)
        end

        local valueObject = container:FindFirstChild(key)
        if valueObject then
            if valueObject:IsA("StringValue") and valueObject.Value ~= "" then
                return valueObject.Value
            end

            if valueObject:IsA("ObjectValue") and valueObject.Value then
                return valueObject.Value.Name
            end
        end
    end

    return nil
end

local function getEquippedWeapon(target, character)
    if character then
        local tool = character:FindFirstChildWhichIsA("Tool")
        if tool then
            return tool.Name
        end

        local customWeapon = getWeaponFromContainer(character)
        if customWeapon then
            return customWeapon
        end

        for _, child in ipairs(character:GetChildren()) do
            if child:GetAttribute("IsWeapon") == true then
                return child.Name
            end
        end
    end

    return getWeaponFromContainer(target) or "Unknown"
end

--==================================================
-- CHARACTER VISUALS
--==================================================

local function destroyVisuals(record)
    if record.Highlight then
        record.Highlight:Destroy()
        record.Highlight = nil
    end

    if record.Billboard then
        record.Billboard:Destroy()
        record.Billboard = nil
    end

    record.Character = nil
    record.Humanoid = nil
    record.Root = nil
    record.NameLabel = nil
    record.WeaponLabel = nil
    record.HealthLabel = nil
    record.DistanceLabel = nil
    record.HealthFill = nil
end

local function makeBillboard(target, character, record)
    local head = character:FindFirstChild("Head")
    local adornee = head or record.Root

    local billboard = create("BillboardGui", {
        Name = "FPSDebugInfo_" .. tostring(target.UserId),
        Adornee = adornee,
        Size = UDim2.fromOffset(205, 91),
        StudsOffset = Vector3.new(0, 2.9, 0),
        AlwaysOnTop = true,
        LightInfluence = 0,
        MaxDistance = 0,
        Enabled = false,
    }, PlayerGui)

    record.Billboard = billboard

    local background = create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(15, 18, 25),
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
    }, billboard)
    addCorner(background, 7)
    addStroke(background, Color3.fromRGB(74, 84, 101), 1, 0.2)

    local function addInfoLabel(name, y, height, size, bold)
        local label = create("TextLabel", {
            Name = name,
            Position = UDim2.fromOffset(8, y),
            Size = UDim2.new(1, -16, 0, height),
            BackgroundTransparency = 1,
            TextColor3 = Color3.fromRGB(235, 239, 247),
            TextSize = size,
            Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, background)
        return label
    end

    record.NameLabel = addInfoLabel("Name", 4, 18, 12, true)
    record.WeaponLabel = addInfoLabel("Weapon", 25, 16, 10, false)
    record.HealthLabel = addInfoLabel("Health", 44, 15, 10, false)
    record.DistanceLabel = addInfoLabel("Distance", 61, 14, 9, false)

    local healthTrack = create("Frame", {
        Name = "HealthTrack",
        Position = UDim2.fromOffset(8, 78),
        Size = UDim2.new(1, -16, 0, 7),
        BackgroundColor3 = Color3.fromRGB(58, 65, 77),
        BorderSizePixel = 0,
    }, background)
    addCorner(healthTrack, 4)

    record.HealthFill = create("Frame", {
        Name = "HealthFill",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(68, 210, 105),
        BorderSizePixel = 0,
    }, healthTrack)
    addCorner(record.HealthFill, 4)
end

local function createVisuals(target, character, record)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
        or character.PrimaryPart
        or character:FindFirstChild("UpperTorso")
        or character:FindFirstChild("Torso")

    if not humanoid or not root then
        return false
    end

    record.Character = character
    record.Humanoid = humanoid
    record.Root = root

    local highlight = create("Highlight", {
        Name = "FPSDebugChams_" .. tostring(target.UserId),
        Adornee = character,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        FillColor = CONFIG.EnemyColor,
        OutlineColor = Color3.fromRGB(255, 255, 255),
        FillTransparency = CONFIG.ChamsFillTransparency,
        OutlineTransparency = CONFIG.ChamsOutlineTransparency,
        Enabled = false,
    }, workspace)

    record.Highlight = highlight
    makeBillboard(target, character, record)

    return true
end

local function updateVisuals(target, record, localRoot)
    if not State.ESP then
        if record.Highlight then record.Highlight.Enabled = false end
        if record.Billboard then record.Billboard.Enabled = false end
        return false
    end

    local character = target.Character
    if not character or not character:IsDescendantOf(workspace) then
        destroyVisuals(record)
        return false
    end

    if record.Character ~= character or not record.Highlight or not record.Billboard then
        destroyVisuals(record)
        if not createVisuals(target, character, record) then
            return false
        end
    end

    local root = record.Root
    local humanoid = record.Humanoid

    if not root or not root.Parent or not humanoid or humanoid.Health <= 0 then
        if record.Highlight then record.Highlight.Enabled = false end
        if record.Billboard then record.Billboard.Enabled = false end
        return false
    end

    if not localRoot or not localRoot.Parent then
        record.Highlight.Enabled = false
        record.Billboard.Enabled = false
        return false
    end

    local distance = (root.Position - localRoot.Position).Magnitude
    local inRange = distance <= CONFIG.MaxDistance

    local relation, teamColor, isAlly = getRelation(target)
    local allowedByTeam = not State.OnlyEnemies or not isAlly
    local shouldDisplay = inRange and allowedByTeam

    record.Highlight.Enabled = shouldDisplay and State.Chams
    record.Highlight.FillColor = (State.TeamColors and teamColor) or CONFIG.EnemyColor

    record.Billboard.Enabled = shouldDisplay

    if not shouldDisplay then
        return false
    end

    local displayName = target.DisplayName
    record.NameLabel.Visible = State.Names
    record.NameLabel.Text = string.format("[%s] %s", relation, displayName)
    record.NameLabel.TextColor3 = (State.TeamColors and teamColor) or CONFIG.EnemyColor

    local maxHealth = math.max(humanoid.MaxHealth, 1)
    local health = math.clamp(humanoid.Health, 0, maxHealth)
    local ratio = health / maxHealth

    record.HealthLabel.Visible = State.Health
    record.HealthLabel.Text = string.format(
        "HP: %d / %d",
        math.floor(health + 0.5),
        math.floor(maxHealth + 0.5)
    )

    record.HealthFill.Visible = State.Health
    record.HealthFill.Size = UDim2.new(ratio, 0, 1, 0)

    if ratio > 0.6 then
        record.HealthFill.BackgroundColor3 = Color3.fromRGB(68, 210, 105)
    elseif ratio > 0.3 then
        record.HealthFill.BackgroundColor3 = Color3.fromRGB(242, 184, 67)
    else
        record.HealthFill.BackgroundColor3 = Color3.fromRGB(236, 75, 75)
    end

    record.WeaponLabel.Visible = State.Weapons
    record.WeaponLabel.Text = "Weapon: " .. getEquippedWeapon(target, character)

    record.DistanceLabel.Visible = State.Distance
    record.DistanceLabel.Text = string.format("Distance: %d studs", math.floor(distance + 0.5))

    return true
end

--==================================================
-- PLAYER TRACKING
--==================================================

local function addPlayer(target)
    if target == LocalPlayer or Records[target] then
        return
    end

    Records[target] = {
        Character = nil,
        Highlight = nil,
        Billboard = nil,
        Connections = {},
    }
end

local function removePlayer(target)
    local record = Records[target]
    if not record then
        return
    end

    disconnectAll(record.Connections)
    destroyVisuals(record)
    Records[target] = nil
end

for _, player in ipairs(Players:GetPlayers()) do
    addPlayer(player)
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(removePlayer)

--==================================================
-- MAIN UPDATE LOOP
--==================================================

task.spawn(function()
    while Gui.Parent do
        local localCharacter = LocalPlayer.Character
        local localRoot = localCharacter
            and (localCharacter:FindFirstChild("HumanoidRootPart")
                or localCharacter.PrimaryPart)

        local totalPlayers = 0
        local inRangeCount = 0
        local displayedCount = 0

        for _, target in ipairs(Players:GetPlayers()) do
            if target ~= LocalPlayer then
                totalPlayers += 1
                local record = Records[target]

                if not record then
                    addPlayer(target)
                    record = Records[target]
                end

                if State.ESP then
                    local character = target.Character
                    local root = character and (
                        character:FindFirstChild("HumanoidRootPart")
                        or character.PrimaryPart
                    )

                    if root and localRoot then
                        local distance = (root.Position - localRoot.Position).Magnitude
                        if distance <= CONFIG.MaxDistance then
                            inRangeCount += 1
                        end
                    end

                    if updateVisuals(target, record, localRoot) then
                        displayedCount += 1
                    end
                else
                    updateVisuals(target, record, localRoot)
                end
            end
        end

        if State.ESP then
            statusLabel.Text = string.format(
                "Players: %d   |   In range: %d   |   Displayed: %d",
                totalPlayers,
                inRangeCount,
                displayedCount
            )
        else
            statusLabel.Text = string.format("ESP OFF   |   Players in server: %d", totalPlayers)
        end

        task.wait(CONFIG.UpdateInterval)
    end
end)

--==================================================
-- INPUT / STARTUP
--==================================================

UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightControl then
        Main.Visible = not Main.Visible
    end
end)

showPage("Render")
updateDistanceValue()

print("[FPS Debug ESP] Loaded. Press Right Ctrl to show/hide.")
