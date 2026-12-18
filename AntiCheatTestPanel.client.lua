--[[
    FPS DEBUG OVERLAY - FOR YOUR OWN ROBLOX EXPERIENCE

    Install this file as a LocalScript in:
    StarterPlayer > StarterPlayerScripts

    RightControl = hide / show panel.

    This is a normal client LocalScript. It does not use an executor.
    Player characters must be replicated to this client.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

--==================================================
-- CONFIG
--==================================================

local Config = {
    Enabled = true,
    Chams = true,
    Names = true,
    Health = true,
    Weapon = true,
    OnlyOpponents = false,
    TeamColors = true,

    MaxDistance = 350,
    UpdateInterval = 0.15,

    EnemyColor = Color3.fromRGB(255, 75, 75),
    AllyColor = Color3.fromRGB(80, 165, 255),
    UnknownColor = Color3.fromRGB(255, 190, 80),
}

local PREFIX = "FPSDebugOverlay_"
local Records = {}
local IsRunning = true

local WEAPON_KEYS = {
    "EquippedWeapon",
    "CurrentWeapon",
    "WeaponName",
    "Weapon",
}

--==================================================
-- HELPERS
--==================================================

local function create(className, parent, properties)
    local object = Instance.new(className)

    for property, value in pairs(properties or {}) do
        object[property] = value
    end

    object.Parent = parent
    return object
end

local function addCorner(object, radius)
    create("UICorner", object, {
        CornerRadius = UDim.new(0, radius),
    })
end

local function addStroke(object, color, transparency)
    create("UIStroke", object, {
        Color = color,
        Transparency = transparency or 0,
        Thickness = 1,
    })
end

local function makeLabel(parent, text, position, size, textSize, color, bold)
    return create("TextLabel", parent, {
        BackgroundTransparency = 1,
        Position = position,
        Size = size,
        Text = text,
        TextColor3 = color or Color3.fromRGB(235, 239, 247),
        TextSize = textSize or 12,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
end

local function getHumanoid(character)
    if not character then
        return nil
    end

    return character:FindFirstChildOfClass("Humanoid")
        or character:FindFirstChildWhichIsA("Humanoid", true)
end

local function getRoot(character)
    if not character then
        return nil
    end

    return character:FindFirstChild("HumanoidRootPart")
        or character.PrimaryPart
        or character:FindFirstChild("UpperTorso")
        or character:FindFirstChild("Torso")
        or character:FindFirstChild("Head")
        or character:FindFirstChildWhichIsA("BasePart", true)
end

local function getTeamToken(player)
    if player.Team then
        return string.lower(player.Team.Name)
    end

    for _, key in ipairs({"TeamName", "Faction", "Side"}) do
        local value = player:GetAttribute(key)
        if value ~= nil and tostring(value) ~= "" then
            return string.lower(tostring(value))
        end
    end

    return nil
end

local function getRelation(player)
    local myTeam = getTeamToken(LocalPlayer)
    local theirTeam = getTeamToken(player)

    if myTeam and theirTeam then
        if myTeam == theirTeam then
            return "ALLY", Config.AllyColor, "ally"
        end

        return "ENEMY", Config.EnemyColor, "enemy"
    end

    return "PLAYER", Config.UnknownColor, "unknown"
end

local function getWeapon(player, character)
    if character then
        local tool = character:FindFirstChildWhichIsA("Tool", true)
        if tool then
            return tool.Name
        end
    end

    for _, object in ipairs({character, player}) do
        if object then
            for _, key in ipairs(WEAPON_KEYS) do
                local attribute = object:GetAttribute(key)
                if attribute ~= nil and tostring(attribute) ~= "" then
                    return tostring(attribute)
                end

                local valueObject = object:FindFirstChild(key)
                if valueObject then
                    if valueObject:IsA("StringValue") and valueObject.Value ~= "" then
                        return valueObject.Value
                    elseif valueObject:IsA("ObjectValue") and valueObject.Value then
                        return valueObject.Value.Name
                    end
                end
            end
        end
    end

    return "Not available"
end

--==================================================
-- REMOVE OLD COPY WHEN SCRIPT IS RESTARTED
--==================================================

local oldGui = PlayerGui:FindFirstChild("FPSDebugOverlay")
if oldGui then
    oldGui:Destroy()
end

for _, player in ipairs(Players:GetPlayers()) do
    if player ~= LocalPlayer and player.Character then
        local oldHighlight = player.Character:FindFirstChild(PREFIX .. tostring(player.UserId))
        if oldHighlight and oldHighlight:IsA("Highlight") then
            oldHighlight:Destroy()
        end
    end
end

--==================================================
-- PANEL
--==================================================

local Gui = create("ScreenGui", PlayerGui, {
    Name = "FPSDebugOverlay",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 100,
})

local Panel = create("Frame", Gui, {
    Name = "Panel",
    Position = UDim2.new(0, 24, 0.22, 0),
    Size = UDim2.fromOffset(300, 438),
    BackgroundColor3 = Color3.fromRGB(20, 23, 31),
    BorderSizePixel = 0,
})
addCorner(Panel, 10)
addStroke(Panel, Color3.fromRGB(65, 75, 94), 0.15)

local Header = create("Frame", Panel, {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = Color3.fromRGB(30, 35, 46),
    BorderSizePixel = 0,
})
addCorner(Header, 10)

makeLabel(
    Header,
    "FPS DEBUG OVERLAY",
    UDim2.fromOffset(14, 0),
    UDim2.new(1, -28, 1, 0),
    13,
    Color3.fromRGB(245, 247, 252),
    true
)

-- Drag panel using the header.
do
    local dragging = false
    local dragStart
    local panelStart
    local activeInput

    Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            panelStart = Panel.Position
            activeInput = input

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    Header.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            activeInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == activeInput then
            local delta = input.Position - dragStart
            Panel.Position = UDim2.new(
                panelStart.X.Scale,
                panelStart.X.Offset + delta.X,
                panelStart.Y.Scale,
                panelStart.Y.Offset + delta.Y
            )
        end
    end)
end

local function makeToggle(y, title, description, configKey)
    local row = create("Frame", Panel, {
        Position = UDim2.fromOffset(12, y),
        Size = UDim2.new(1, -24, 0, 38),
        BackgroundColor3 = Color3.fromRGB(31, 36, 47),
        BorderSizePixel = 0,
    })
    addCorner(row, 6)

    makeLabel(
        row,
        title,
        UDim2.fromOffset(10, 2),
        UDim2.new(1, -82, 0, 17),
        10,
        Color3.fromRGB(238, 241, 247),
        true
    )

    local descriptionLabel = makeLabel(
        row,
        description,
        UDim2.fromOffset(10, 19),
        UDim2.new(1, -82, 0, 14),
        8,
        Color3.fromRGB(145, 155, 172),
        false
    )

    local button = create("TextButton", row, {
        Position = UDim2.new(1, -66, 0.5, -12),
        Size = UDim2.fromOffset(56, 24),
        BackgroundColor3 = Color3.fromRGB(43, 139, 94),
        BorderSizePixel = 0,
        Text = "",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true,
    })
    addCorner(button, 5)

    local function refresh()
        local enabled = Config[configKey]
        button.Text = enabled and "ON" or "OFF"
        button.BackgroundColor3 = enabled
            and Color3.fromRGB(43, 139, 94)
            or Color3.fromRGB(65, 73, 88)
    end

    button.Activated:Connect(function()
        Config[configKey] = not Config[configKey]
        refresh()
    end)

    refresh()
    return descriptionLabel
end

makeToggle(58, "ESP MASTER", "Show or hide player information", "Enabled")
makeToggle(101, "CHAMS", "Highlight character models through walls", "Chams")
makeToggle(144, "NAMES", "Show player names above characters", "Names")
makeToggle(187, "HEALTH", "Show health value and health bar", "Health")
makeToggle(230, "WEAPON", "Show equipped Tool / weapon attribute", "Weapon")
makeToggle(273, "ONLY OPPONENTS", "Requires Player.Team or team attributes", "OnlyOpponents")
makeToggle(316, "TEAM COLORS", "Blue ally / red enemy / orange unknown", "TeamColors")

local rangeRow = create("Frame", Panel, {
    Position = UDim2.fromOffset(12, 360),
    Size = UDim2.new(1, -24, 0, 34),
    BackgroundColor3 = Color3.fromRGB(31, 36, 47),
    BorderSizePixel = 0,
})
addCorner(rangeRow, 6)

makeLabel(
    rangeRow,
    "RANGE",
    UDim2.fromOffset(10, 0),
    UDim2.fromOffset(55, 34),
    10,
    Color3.fromRGB(238, 241, 247),
    true
)

local rangeValue = makeLabel(
    rangeRow,
    tostring(Config.MaxDistance) .. " studs",
    UDim2.fromOffset(68, 0),
    UDim2.fromOffset(90, 34),
    10,
    Color3.fromRGB(152, 207, 255),
    true
)

local minusButton = create("TextButton", rangeRow, {
    Position = UDim2.new(1, -70, 0, 4),
    Size = UDim2.fromOffset(28, 26),
    BackgroundColor3 = Color3.fromRGB(57, 68, 86),
    BorderSizePixel = 0,
    Text = "-",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 17,
    Font = Enum.Font.GothamBold,
})
addCorner(minusButton, 5)

local plusButton = create("TextButton", rangeRow, {
    Position = UDim2.new(1, -36, 0, 4),
    Size = UDim2.fromOffset(28, 26),
    BackgroundColor3 = Color3.fromRGB(57, 68, 86),
    BorderSizePixel = 0,
    Text = "+",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 17,
    Font = Enum.Font.GothamBold,
})
addCorner(plusButton, 5)

local Status = makeLabel(
    Panel,
    "Starting...",
    UDim2.fromOffset(14, 400),
    UDim2.new(1, -28, 0, 24),
    9,
    Color3.fromRGB(155, 169, 190),
    false
)

local function refreshRange()
    rangeValue.Text = tostring(Config.MaxDistance) .. " studs"
end

minusButton.Activated:Connect(function()
    Config.MaxDistance = math.max(25, Config.MaxDistance - 25)
    refreshRange()
end)

plusButton.Activated:Connect(function()
    Config.MaxDistance = math.min(1000, Config.MaxDistance + 25)
    refreshRange()
end)

--==================================================
-- PLAYER VISUALS
--==================================================

local function destroyRecord(record)
    if not record then
        return
    end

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
    record.HealthTrack = nil
    record.HealthFill = nil
end

local function createBillboard(player, character, root, record)
    local adornee = character:FindFirstChild("Head", true) or root

    local billboard = create("BillboardGui", PlayerGui, {
        Name = PREFIX .. "Billboard_" .. tostring(player.UserId),
        Adornee = adornee,
        Size = UDim2.fromOffset(205, 91),
        StudsOffset = Vector3.new(0, 2.7, 0),
        AlwaysOnTop = true,
        LightInfluence = 0,
        MaxDistance = 0,
        Enabled = false,
    })

    record.Billboard = billboard

    local card = create("Frame", billboard, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(16, 19, 26),
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
    })
    addCorner(card, 6)
    addStroke(card, Color3.fromRGB(80, 91, 110), 0.2)

    record.NameLabel = makeLabel(
        card,
        player.DisplayName,
        UDim2.fromOffset(8, 3),
        UDim2.new(1, -16, 0, 18),
        11,
        Color3.fromRGB(255, 255, 255),
        true
    )

    record.WeaponLabel = makeLabel(
        card,
        "Weapon: Not available",
        UDim2.fromOffset(8, 22),
        UDim2.new(1, -16, 0, 15),
        9,
        Color3.fromRGB(205, 213, 226),
        false
    )

    record.HealthLabel = makeLabel(
        card,
        "HP: --",
        UDim2.fromOffset(8, 39),
        UDim2.new(1, -16, 0, 14),
        9,
        Color3.fromRGB(205, 213, 226),
        false
    )

    record.DistanceLabel = makeLabel(
        card,
        "Distance: --",
        UDim2.fromOffset(8, 55),
        UDim2.new(1, -16, 0, 13),
        9,
        Color3.fromRGB(205, 213, 226),
        false
    )

    local healthTrack = create("Frame", card, {
        Position = UDim2.fromOffset(8, 74),
        Size = UDim2.new(1, -16, 0, 7),
        BackgroundColor3 = Color3.fromRGB(60, 67, 80),
        BorderSizePixel = 0,
    })
    addCorner(healthTrack, 4)

    record.HealthTrack = healthTrack
    record.HealthFill = create("Frame", healthTrack, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(60, 210, 105),
        BorderSizePixel = 0,
    })
    addCorner(record.HealthFill, 4)
end

local function createRecord(player, character, record)
    local humanoid = getHumanoid(character)
    local root = getRoot(character)

    if not humanoid or not root then
        return false, "Waiting for Humanoid / body parts"
    end

    record.Character = character
    record.Humanoid = humanoid
    record.Root = root

    local highlight = create("Highlight", character, {
        Name = PREFIX .. tostring(player.UserId),
        Adornee = character,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        FillColor = Config.EnemyColor,
        OutlineColor = Color3.fromRGB(255, 255, 255),
        FillTransparency = 0.68,
        OutlineTransparency = 0,
        Enabled = false,
    })

    record.Highlight = highlight
    createBillboard(player, character, root, record)

    return true
end

local function updateRecord(player, record, localRoot)
    if not Config.Enabled then
        if record.Highlight then
            record.Highlight.Enabled = false
        end
        if record.Billboard then
            record.Billboard.Enabled = false
        end
        return false
    end

    local character = player.Character
    if not character or not character:IsDescendantOf(workspace) then
        destroyRecord(record)
        return false
    end

    if record.Character ~= character
        or not record.Highlight
        or not record.Billboard
        or not record.Billboard.Parent then

        destroyRecord(record)

        local ok, reason = createRecord(player, character, record)
        if not ok then
            record.Error = reason
            return false
        end
    end

    local humanoid = record.Humanoid
    local root = record.Root

    if not humanoid or not humanoid.Parent or not root or not root.Parent then
        record.Highlight.Enabled = false
        record.Billboard.Enabled = false
        return false
    end

    if humanoid.Health <= 0 or not localRoot or not localRoot.Parent then
        record.Highlight.Enabled = false
        record.Billboard.Enabled = false
        return false
    end

    local distance = (root.Position - localRoot.Position).Magnitude
    local inRange = distance <= Config.MaxDistance

    local relation, teamColor, relationType = getRelation(player)
    local passesTeamFilter = not Config.OnlyOpponents or relationType == "enemy"
    local shouldShow = inRange and passesTeamFilter

    record.Highlight.Enabled = shouldShow and Config.Chams
    record.Highlight.FillColor = Config.TeamColors and teamColor or Config.EnemyColor
    record.Billboard.Enabled = shouldShow

    if not shouldShow then
        return false
    end

    record.NameLabel.Visible = Config.Names
    record.NameLabel.Text = relation .. "  " .. player.DisplayName
    record.NameLabel.TextColor3 = Config.TeamColors and teamColor or Color3.fromRGB(245, 247, 252)

    record.WeaponLabel.Visible = Config.Weapon
    record.WeaponLabel.Text = "Weapon: " .. getWeapon(player, character)

    local maxHealth = math.max(humanoid.MaxHealth, 1)
    local currentHealth = math.clamp(humanoid.Health, 0, maxHealth)
    local healthRatio = currentHealth / maxHealth

    record.HealthLabel.Visible = Config.Health
    record.HealthLabel.Text = string.format(
        "HP: %d / %d",
        math.floor(currentHealth + 0.5),
        math.floor(maxHealth + 0.5)
    )

    record.HealthTrack.Visible = Config.Health
    record.HealthFill.Size = UDim2.new(healthRatio, 0, 1, 0)

    if healthRatio > 0.6 then
        record.HealthFill.BackgroundColor3 = Color3.fromRGB(60, 210, 105)
    elseif healthRatio > 0.3 then
        record.HealthFill.BackgroundColor3 = Color3.fromRGB(240, 185, 65)
    else
        record.HealthFill.BackgroundColor3 = Color3.fromRGB(235, 75, 75)
    end

    record.DistanceLabel.Visible = Config.Names
    record.DistanceLabel.Text = string.format("Distance: %d studs", math.floor(distance + 0.5))

    return true
end

--==================================================
-- PLAYER TRACKING
--==================================================

local function addPlayer(player)
    if player == LocalPlayer or Records[player] then
        return
    end

    Records[player] = {}
end

local function removePlayer(player)
    local record = Records[player]
    if record then
        destroyRecord(record)
        Records[player] = nil
    end
end

for _, player in ipairs(Players:GetPlayers()) do
    addPlayer(player)
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(removePlayer)

--==================================================
-- UPDATE LOOP
--==================================================

task.spawn(function()
    while IsRunning and Gui.Parent do
        local ok, err = pcall(function()
            local localRoot = getRoot(LocalPlayer.Character)
            local totalPlayers = 0
            local readyCharacters = 0
            local visiblePlayers = 0
            local waitingForParts = 0
            local hasTeamData = getTeamToken(LocalPlayer) ~= nil

            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then
                    totalPlayers += 1

                    local record = Records[player]
                    if not record then
                        addPlayer(player)
                        record = Records[player]
                    end

                    local character = player.Character
                    if character and character:IsDescendantOf(workspace) then
                        if getHumanoid(character) and getRoot(character) then
                            readyCharacters += 1
                        else
                            waitingForParts += 1
                        end
                    end

                    local playerOk, isVisible = pcall(updateRecord, player, record, localRoot)
                    if playerOk and isVisible then
                        visiblePlayers += 1
                    elseif not playerOk then
                        warn("[FPS Debug Overlay] " .. player.Name .. ": " .. tostring(isVisible))
                    end
                end
            end

            if not Config.Enabled then
                Status.Text = "ESP OFF  |  Players: " .. totalPlayers
                Status.TextColor3 = Color3.fromRGB(160, 170, 188)
            elseif totalPlayers == 0 then
                Status.Text = "No other players in this server"
                Status.TextColor3 = Color3.fromRGB(245, 185, 85)
            elseif not localRoot then
                Status.Text = "Waiting for your character to load"
                Status.TextColor3 = Color3.fromRGB(245, 145, 90)
            elseif readyCharacters == 0 then
                Status.Text = "Players found, but their characters are not ready"
                Status.TextColor3 = Color3.fromRGB(245, 145, 90)
            elseif Config.OnlyOpponents and not hasTeamData then
                Status.Text = "Assign Teams to players to use opponent filter"
                Status.TextColor3 = Color3.fromRGB(245, 185, 85)
            else
                Status.Text = string.format(
                    "Players: %d  |  Ready: %d  |  Visible: %d",
                    totalPlayers,
                    readyCharacters,
                    visiblePlayers
                )
                Status.TextColor3 = Color3.fromRGB(130, 210, 155)
            end
        end)

        if not ok then
            Status.Text = "SCRIPT ERROR: " .. string.sub(tostring(err), 1, 38)
            Status.TextColor3 = Color3.fromRGB(255, 100, 100)
            warn("[FPS Debug Overlay] Main loop: " .. tostring(err))
        end

        task.wait(Config.UpdateInterval)
    end
end)

--==================================================
-- KEYBOARD
--==================================================

UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightControl then
        Panel.Visible = not Panel.Visible
    end
end)

print("[FPS Debug Overlay] Loaded. ESP is ON. RightControl hides/shows the panel.")
