--[[
    SIMPLE WH / PLAYER HIGHLIGHT
    For your own Roblox experience only.

    Install as a LocalScript in:
    StarterPlayer > StarterPlayerScripts

    Button: WH ON / OFF
    RightControl: hide / show panel

    Uses Roblox Player.Character models replicated to this client.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local WH_COLOR = Color3.fromRGB(255, 65, 65)
local WH_FILL_TRANSPARENCY = 0.65
local WH_OUTLINE_TRANSPARENCY = 0

local whEnabled = false
local highlights = {}
local characterConnections = {}

-- Remove an older copy after LocalScript restart.
local oldGui = playerGui:FindFirstChild("SimpleWH")
if oldGui then
    oldGui:Destroy()
end

--// Small panel
local gui = Instance.new("ScreenGui")
gui.Name = "SimpleWH"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(180, 76)
panel.Position = UDim2.new(0, 20, 0.35, 0)
panel.BackgroundColor3 = Color3.fromRGB(24, 27, 35)
panel.BorderSizePixel = 0
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 9)
panelCorner.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 22)
title.Position = UDim2.fromOffset(8, 5)
title.BackgroundTransparency = 1
title.Text = "PLAYER WALLHACK"
title.TextColor3 = Color3.fromRGB(240, 243, 250)
title.TextSize = 12
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local toggle = Instance.new("TextButton")
toggle.Name = "ToggleWH"
toggle.Size = UDim2.new(1, -16, 0, 34)
toggle.Position = UDim2.fromOffset(8, 34)
toggle.BackgroundColor3 = Color3.fromRGB(55, 62, 76)
toggle.BorderSizePixel = 0
toggle.Text = "WH: OFF"
toggle.TextColor3 = Color3.fromRGB(245, 248, 252)
toggle.TextSize = 13
toggle.Font = Enum.Font.GothamBold
toggle.Parent = panel

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 6)
toggleCorner.Parent = toggle

local function removeHighlight(player)
    local highlight = highlights[player]
    if highlight then
        highlight:Destroy()
        highlights[player] = nil
    end
end

local function addHighlight(player, character)
    if player == localPlayer or not whEnabled or not character then
        return
    end

    removeHighlight(player)

    -- Wait until Roblox has parented the character into Workspace.
    if not character:IsDescendantOf(workspace) then
        local deadline = os.clock() + 10
        while whEnabled and character.Parent and not character:IsDescendantOf(workspace)
            and os.clock() < deadline do
            task.wait(0.1)
        end
    end

    if not whEnabled or player.Character ~= character
        or not character:IsDescendantOf(workspace) then
        return
    end

    -- Wait briefly for the model to contain a body part.
    local root = character:FindFirstChild("HumanoidRootPart")
        or character:FindFirstChildWhichIsA("BasePart")

    if not root then
        root = character:WaitForChild("HumanoidRootPart", 5)
            or character:FindFirstChildWhichIsA("BasePart")
    end

    if not root or not whEnabled or player.Character ~= character then
        return
    end

    local highlight = Instance.new("Highlight")
    highlight.Name = "SimpleWH_Highlight"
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

local function watchPlayer(player)
    if player == localPlayer or characterConnections[player] then
        return
    end

    characterConnections[player] = player.CharacterAdded:Connect(function(character)
        if whEnabled then
            task.spawn(addHighlight, player, character)
        end
    end)

    if player.Character then
        task.spawn(addHighlight, player, player.Character)
    end
end

local function stopWatchingPlayer(player)
    removeHighlight(player)

    local connection = characterConnections[player]
    if connection then
        connection:Disconnect()
        characterConnections[player] = nil
    end
end

local function setWH(enabled)
    whEnabled = enabled

    if whEnabled then
        for _, player in ipairs(Players:GetPlayers()) do
            watchPlayer(player)
        end
    else
        local toRemove = {}
        for player in pairs(highlights) do
            table.insert(toRemove, player)
        end

        for _, player in ipairs(toRemove) do
            removeHighlight(player)
        end
    end

    toggle.Text = whEnabled and "WH: ON" or "WH: OFF"
    toggle.BackgroundColor3 = whEnabled
        and Color3.fromRGB(145, 48, 55)
        or Color3.fromRGB(55, 62, 76)
end

toggle.Activated:Connect(function()
    setWH(not whEnabled)
end)

Players.PlayerAdded:Connect(function(player)
    if whEnabled then
        watchPlayer(player)
    end
end)

Players.PlayerRemoving:Connect(stopWatchingPlayer)

-- Keep the toggle state and highlights correct after character respawns.
localPlayer.CharacterAdded:Connect(function()
    -- No local-player highlight is created.
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightControl then
        panel.Visible = not panel.Visible
    end
end)

setWH(false)
print("[SimpleWH] Loaded. Enable WH with the panel button.");
