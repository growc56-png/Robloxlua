--[[
    SIMPLE FPS DEBUG ESP
    For your own Roblox experience.

    Install as a LocalScript in:
    StarterPlayer > StarterPlayerScripts

    RightControl: hide/show panel.

    Features:
      - Chams through walls
      - Player names
      - Health and health bar
      - Equipped Tool / weapon attribute
      - Distance limit
      - Optional team filter

    This uses Players:GetPlayers() and Player.Character.
    Character models and weapon data must be replicated to the client.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

--==================================================
-- SETTINGS
--==================================================

local Settings = {
    Enabled = false,
    Chams = true,
    Names = true,
    Health = true,
    Weapons = true,
    TeamFilter = false,
    TeamColors = true,

    MaxDistance = 200,
    MinDistance = 25,
    MaxAllowedDistance = 600,
    DistanceStep = 25,

    EnemyColor = Color3.fromRGB(255, 70, 70),
    AllyColor = Color3.fromRGB(75, 160, 255),
    UnknownColor = Color3.fromRGB(255, 190, 75),

    FillTransparency = 0.72,
    OutlineTransparency = 0,
    UpdateRate = 0.12,
}

local Records = {}
local Running = true

local WEAPON_KEYS = {
    "EquippedWeapon",
    "CurrentWeapon",
    "WeaponName",
    "Weapon",
}

--==================================================
-- UTILITIES
--==================================================

local function newObject(className, properties, parent)
    local obj = Instance.new(className)

    for key, value in pairs(properties) do
        obj[key] = value
    end

    obj.Parent = parent
    return obj
end

local function round(parent, radius)
    newObject("UICorner", {
        CornerRadius = UDim.new(0, radius),
    }, parent)
end

local function makeText(parent, text, position, size, fontSize, bold)
    return newObject("TextLabel", {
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

local function disconnectAll(list)
    for _, connection in ipairs(list) do
        connection:Disconnect()
    end
    table.clear(list)
end

local function getRoot(character)
    if not character then
        return nil
    end

    return character:FindFirstChild("HumanoidRootPart")
        or character.PrimaryPart
        or character:FindFirstChild("UpperTorso")
        or character:FindFirstChild("Torso")
end

local function getTeam(player)
    if player.Team then
        return player.Team.Name
    end

    for _, key in ipairs({"TeamName", "Faction", "Side"}) do
        local value = player:GetAttribute(key)
        if value ~= nil and tostring(value) ~= "" then
            return tostring(value)
        end
    end

    return nil
end

local function getTeamColor(player)
    local myTeam = getTeam(LocalPlayer)
    local theirTeam = getTeam(player)

    if myTeam and theirTeam then
        if string.lower(myTeam) == string.lower(theirTeam) then
            return "ALLY", Settings.AllyColor, true
        end
        return "ENEMY", Settings.EnemyColor, false
    end

    return "PLAYER", Settings.UnknownColor, false
end

local function getWeapon(player, character)
    -- Standard Roblox setup: equipped weapon is a Tool inside Character.
    if character then
        local tool = character:FindFirstChildWhichIsA("Tool")
        if tool then
            return tool.Name
        end
    end

    -- Common custom weapon attributes / value objects.
    for _, container in ipairs({character, player}) do
        if container then
            for _, key in ipairs(WEAPON_KEYS) do
                local attribute = container:GetAttribute(key)
                if attribute ~= nil and tostring(attribute) ~= "" then
                    return tostring(attribute)
                end

                local value = container:FindFirstChild(key)
                if value and value:IsA("StringValue") and value.Value ~= "" then
                    return value.Value
                end
                if value and value:IsA("ObjectValue") and value.Value then
                    return value.Value.Name
                end
            end
        end
    end

    return "Not replicated"
end

--==================================================
-- GUI
--==================================================

local oldGui = PlayerGui:FindFirstChild("FPSDebugESP")
if oldGui then
    oldGui:Destroy()
end

local Gui = newObject("ScreenGui", {
    Name = "FPSDebugESP",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 100,
}, PlayerGui)

local Main = newObject("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(310, 450),
    Position = UDim2.new(0, 25, 0.25, 0),
    BackgroundColor3 = Color3.fromRGB(19, 22, 30),
    BorderSizePixel = 0,
}, Gui)
round(Main, 10)

newObject("UIStroke", {
    Color = Color3.fromRGB(64, 74, 91),
    Thickness = 1,
}, Main)

local Header = newObject("Frame", {
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = Color3.fromRGB(28, 33, 44),
    BorderSizePixel = 0,
}, Main)
round(Header, 10)

makeText(
    Header,
    "FPS DEBUG  /  PLAYER ESP",
    UDim2.fromOffset(14, 0),
    UDim2.new(1, -28, 1, 0),
    13,
    true
)

-- Drag panel by its header.
do
    local dragging = false
    local dragInput
    local dragStart
    local startPosition

    Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPosition = Main.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    Header.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            Main.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)
end

local function makeToggle(y, title, description, initial, callback)
    local row = newObject("Frame", {
        Position = UDim2.fromOffset(12, y),
        Size = UDim2.new(1, -24, 0, 39),
        BackgroundColor3 = Color3.fromRGB(29, 34, 45),
        BorderSizePixel = 0,
    }, Main)
    round(row, 6)

    makeText(
        row,
        title,
        UDim2.fromOffset(10, 2),
        UDim2.new(1, -85, 0, 18),
        10,
        true
    )

    local sub = makeText(
        row,
        description,
        UDim2.fromOffset(10, 19),
        UDim2.new(1, -85, 0, 15),
        8,
        false
    )
    sub.TextColor3 = Color3.fromRGB(137, 148, 166)

    local button = newObject("TextButton", {
        Position = UDim2.new(1, -65, 0.5, -12),
        Size = UDim2.fromOffset(55, 24),
        BackgroundColor3 = Color3.fromRGB(58, 67, 83),
        BorderSizePixel = 0,
        TextColor3 = Color3.fromRGB(245, 248, 252),
        TextSize = 9,
        Font = Enum.Font.GothamBold,
    }, row)
    round(button, 5)

    local value = initial

    local function refresh()
        button.Text = value and "ON" or "OFF"
        button.BackgroundColor3 = value
            and Color3.fromRGB(42, 132, 91)
            or Color3.fromRGB(58, 67, 83)
    end

    button.Activated:Connect(function()
        value = not value
        refresh()
        callback(value)
    end)

    refresh()
end

local function makeSmallButton(parent, text, x)
    local button = newObject("TextButton", {
        Position = UDim2.fromOffset(x, 0),
        Size = UDim2.fromOffset(30, 27),
        BackgroundColor3 = Color3.fromRGB(51, 61, 78),
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Color3.fromRGB(245, 248, 252),
        TextSize = 16,
        Font = Enum.Font.GothamBold,
    }, parent)
    round(button, 5)
    return button
end

makeToggle(59, "ESP MASTER", "Show / hide player overlays", false, function(value)
    Settings.Enabled = value
end)

makeToggle(103, "CHAMS", "Highlight player models through walls", true, function(value)
    Settings.Chams = value
end)

makeToggle(147, "NAMES", "Show player display names", true, function(value)
    Settings.Names = value
end)

makeToggle(191, "HEALTH", "Show current HP and health bar", true, function(value)
    Settings.Health = value
end)

makeToggle(235, "WEAPON", "Show equipped weapon when replicated", true, function(value)
    Settings.Weapons = value
end)

makeToggle(279, "ONLY OPPONENTS", "Use Player.Team when teams are assigned", false, function(value)
    Settings.TeamFilter = value
end)

makeToggle(323, "TEAM COLORS", "Blue = ally, red = opponent", true, function(value)
    Settings.TeamColors = value
end)

local distanceRow = newObject("Frame", {
    Position = UDim2.fromOffset(12, 370),
    Size = UDim2.new(1, -24, 0, 34),
    BackgroundColor3 = Color3.fromRGB(29, 34, 45),
    BorderSizePixel = 0,
}, Main)
round(distanceRow, 6)

makeText(
    distanceRow,
    "Range",
    UDim2.fromOffset(10, 0),
    UDim2.fromOffset(46, 34),
    10,
    true
)

local distanceText = makeText(
    distanceRow,
    tostring(Settings.MaxDistance) .. " st",
    UDim2.fromOffset(60, 0),
    UDim2.fromOffset(78, 34),
    10,
    true
)
distanceText.TextColor3 = Color3.fromRGB(152, 207, 255)

local minus = makeSmallButton(distanceRow, "-", 205)
local plus = makeSmallButton(distanceRow, "+", 242)

local status = makeText(
    Main,
    "Loading players...",
    UDim2.fromOffset(14, 410),
    UDim2.new(1, -28, 0, 22),
    9,
    false
)
status.TextColor3 = Color3.fromRGB(153, 167, 188)

local function updateDistanceText()
    distanceText.Text = tostring(Settings.MaxDistance) .. " st"
end

minus.Activated:Connect(function()
    Settings.MaxDistance = math.max(
        Settings.MinDistance,
        Settings.MaxDistance - Settings.DistanceStep
    )
    updateDistanceText()
end)

plus.Activated:Connect(function()
    Settings.MaxDistance = math.min(
        Settings.MaxAllowedDistance,
        Settings.MaxDistance + Settings.DistanceStep
    )
    updateDistanceText()
end)

--==================================================
-- PLAYER VISUALS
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

local function createVisuals(player, character, record)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = getRoot(character)

    if not humanoid or not root then
        return false, "Character has no Humanoid / root part"
    end

    record.Character = character
    record.Humanoid = humanoid
    record.Root = root

    record.Highlight = newObject("Highlight", {
        Name = "FPSDebug_Chams_" .. tostring(player.UserId),
        Adornee = character,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        FillColor = Settings.EnemyColor,
        OutlineColor = Color3.new(1, 1, 1),
        FillTransparency = Settings.FillTransparency,
        OutlineTransparency = Settings.OutlineTransparency,
        Enabled = false,
    }, workspace)

    local billboard = newObject("BillboardGui", {
        Name = "FPSDebug_Info_" .. tostring(player.UserId),
        Adornee = character:FindFirstChild("Head") or root,
        Size = UDim2.fromOffset(205, 88),
        StudsOffset = Vector3.new(0, 2.8, 0),
        AlwaysOnTop = true,
        LightInfluence = 0,
        MaxDistance = 0,
        Enabled = false,
    }, PlayerGui)

    record.Billboard = billboard

    local background = newObject("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(15, 18, 25),
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
    }, billboard)
    round(background, 6)
    newObject("UIStroke", {
        Color = Color3.fromRGB(74, 84, 101),
        Thickness = 1,
        Transparency = 0.25,
    }, background)

    local function infoLabel(name, y, height, size, bold)
        return newObject("TextLabel", {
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
    end

    record.NameLabel = infoLabel("Name", 3, 17, 11, true)
    record.WeaponLabel = infoLabel("Weapon", 22, 15, 9, false)
    record.HealthLabel = infoLabel("Health", 39, 14, 9, false)
    record.DistanceLabel = infoLabel("Distance", 55, 13, 9, false)

    local track = newObject("Frame", {
        Name = "HealthTrack",
        Position = UDim2.fromOffset(8, 73),
        Size = UDim2.new(1, -16, 0, 7),
        BackgroundColor3 = Color3.fromRGB(59, 66, 78),
        BorderSizePixel = 0,
    }, background)
    round(track, 4)

    record.HealthFill = newObject("Frame", {
        Name = "HealthFill",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(65, 210, 105),
        BorderSizePixel = 0,
    }, track)
    round(record.HealthFill, 4)

    return true
end

local function updateVisuals(player, record, localRoot)
    if not Settings.Enabled then
        destroyVisuals(record)
        return false
    end

    local character = player.Character
    if not character or not character:IsDescendantOf(workspace) then
        destroyVisuals(record)
        return false
    end

    if record.Character ~= character or not record.Highlight or not record.Billboard then
        destroyVisuals(record)

        local ok, reason = createVisuals(player, character, record)
        if not ok then
            record.LastError = reason
            return false
        end
    end

    local root = record.Root
    local humanoid = record.Humanoid

    if not root or not root.Parent or not humanoid or humanoid.Health <= 0 then
        record.Highlight.Enabled = false
        record.Billboard.Enabled = false
        return false
    end

    if not localRoot or not localRoot.Parent then
        record.Highlight.Enabled = false
        record.Billboard.Enabled = false
        return false
    end

    local distance = (root.Position - localRoot.Position).Magnitude
    local inRange = distance <= Settings.MaxDistance

    local relation, color, isAlly = getTeamColor(player)
    local teamAllowed = not Settings.TeamFilter or not isAlly
    local visible = inRange and teamAllowed

    record.Highlight.Enabled = visible and Settings.Chams
    record.Highlight.FillColor = (Settings.TeamColors and color) or Settings.EnemyColor
    record.Billboard.Enabled = visible

    if not visible then
        return false
    end

    record.NameLabel.Visible = Settings.Names
    record.NameLabel.Text = string.format("[%s] %s", relation, player.DisplayName)
    record.NameLabel.TextColor3 = color

    local maxHealth = math.max(humanoid.MaxHealth, 1)
    local health = math.clamp(humanoid.Health, 0, maxHealth)
    local ratio = health / maxHealth

    record.HealthLabel.Visible = Settings.Health
    record.HealthLabel.Text = string.format(
        "HP: %d / %d",
        math.floor(health + 0.5),
        math.floor(maxHealth + 0.5)
    )

    record.HealthFill.Visible = Settings.Health
    record.HealthFill.Size = UDim2.new(ratio, 0, 1, 0)

    if ratio > 0.6 then
        record.HealthFill.BackgroundColor3 = Color3.fromRGB(65, 210, 105)
    elseif ratio > 0.3 then
        record.HealthFill.BackgroundColor3 = Color3.fromRGB(240, 185, 65)
    else
        record.HealthFill.BackgroundColor3 = Color3.fromRGB(235, 70, 70)
    end

    record.WeaponLabel.Visible = Settings.Weapons
    record.WeaponLabel.Text = "Weapon: " .. getWeapon(player, character)

    record.DistanceLabel.Visible = Settings.Names
    record.DistanceLabel.Text = string.format(
        "Distance: %d studs",
        math.floor(distance + 0.5)
    )

    return true
end

--==================================================
-- PLAYER LIFECYCLE
--==================================================

local function addPlayer(player)
    if player == LocalPlayer or Records[player] then
        return
    end

    Records[player] = {
        Connections = {},
        Character = nil,
    }

    local record = Records[player]

    table.insert(record.Connections, player.CharacterAdded:Connect(function()
        -- Main loop attaches visuals once the character has replicated.
    end))

    table.insert(record.Connections, player.CharacterRemoving:Connect(function()
        destroyVisuals(record)
    end))
end

local function removePlayer(player)
    local record = Records[player]
    if not record then
        return
    end

    disconnectAll(record.Connections)
    destroyVisuals(record)
    Records[player] = nil
end

for _, player in ipairs(Players:GetPlayers()) do
    addPlayer(player)
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(removePlayer)

--==================================================
-- MAIN UPDATE LOOP WITH ERROR GUARDS
--==================================================

task.spawn(function()
    while Running and Gui.Parent do
        local success, errorMessage = pcall(function()
            local localRoot = getRoot(LocalPlayer.Character)

            local total = 0
            local charactersReady = 0
            local shown = 0
            local lastError = nil

            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then
                    total += 1

                    local record = Records[player]
                    if not record then
                        addPlayer(player)
                        record = Records[player]
                    end

                    local character = player.Character
                    if character and character:IsDescendantOf(workspace) then
                        local humanoid = character:FindFirstChildOfClass("Humanoid")
                        local root = getRoot(character)

                        if humanoid and root then
                            charactersReady += 1
                        end
                    end

                    local playerOk, isShown = pcall(
                        updateVisuals,
                        player,
                        record,
                        localRoot
                    )

                    if playerOk and isShown then
                        shown += 1
                    elseif not playerOk then
                        lastError = tostring(isShown)
                        warn("[FPS Debug ESP] " .. player.Name .. ": " .. lastError)
                    elseif record.LastError then
                        lastError = record.LastError
                    end
                end
            end

            if not Settings.Enabled then
                status.Text = string.format(
                    "OFF  |  Players in server: %d",
                    total
                )
                status.TextColor3 = Color3.fromRGB(153, 167, 188)
            elseif total == 0 then
                status.Text = "No other players in this server."
                status.TextColor3 = Color3.fromRGB(245, 175, 85)
            elseif charactersReady == 0 then
                status.Text = string.format(
                    "Players: %d  |  No character models on client",
                    total
                )
                status.TextColor3 = Color3.fromRGB(245, 125, 100)
            elseif lastError then
                status.Text = string.format(
                    "Ready: %d/%d  |  Error: %s",
                    charactersReady,
                    total,
                    string.sub(lastError, 1, 36)
                )
                status.TextColor3 = Color3.fromRGB(245, 175, 85)
            else
                status.Text = string.format(
                    "Players: %d  |  Characters: %d  |  Shown: %d",
                    total,
                    charactersReady,
                    shown
                )
                status.TextColor3 = Color3.fromRGB(135, 205, 155)
            end
        end)

        if not success then
            status.Text = "ESP ERROR: " .. string.sub(tostring(errorMessage), 1, 42)
            status.TextColor3 = Color3.fromRGB(255, 100, 100)
            warn("[FPS Debug ESP] Update loop error: " .. tostring(errorMessage))
        end

        task.wait(Settings.UpdateRate)
    end
end)

--==================================================
-- KEYBOARD / STARTUP
--==================================================

UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightControl then
        Main.Visible = not Main.Visible
    end
end)

showPage = nil -- no tabs in this compact version

print("[FPS Debug ESP] Loaded. Use the ESP MASTER switch. RightControl hides/shows the panel.")
