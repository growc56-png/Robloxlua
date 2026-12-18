-- WH overlay for your own Roblox experience
-- Install as a LocalScript in StarterPlayer > StarterPlayerScripts.
-- Highlights every Humanoid model replicated in Workspace (players and NPCs),
-- except your own character. It does not depend on Player.Team.

local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

local old = PlayerGui:FindFirstChild("WHPanel")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "WHPanel"
gui.ResetOnSpawn = false
gui.Parent = PlayerGui

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(190, 76)
panel.Position = UDim2.new(0, 24, 0.3, 0)
panel.BackgroundColor3 = Color3.fromRGB(25, 28, 35)
panel.BorderColor3 = Color3.fromRGB(95, 105, 125)
panel.BorderSizePixel = 1
panel.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundTransparency = 1
title.Text = "WALLHACK"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.Parent = panel

local button = Instance.new("TextButton")
button.Position = UDim2.fromOffset(10, 35)
button.Size = UDim2.new(1, -20, 0, 30)
button.BackgroundColor3 = Color3.fromRGB(45, 145, 90)
button.BorderSizePixel = 0
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.GothamBold
button.TextSize = 12
button.Parent = panel

local status = Instance.new("TextLabel")
status.Position = UDim2.new(0, 0, 1, 2)
status.Size = UDim2.new(1, 0, 0, 18)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(210, 215, 225)
status.Font = Enum.Font.Gotham
status.TextSize = 10
status.Parent = panel

local enabled = true
local tracked = {}

local function isCharacterModel(model)
    if not model:IsA("Model") or model == LP.Character then
        return false
    end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
        or model:FindFirstChildWhichIsA("Humanoid", true)
    local root = model:FindFirstChild("HumanoidRootPart", true)
        or model.PrimaryPart
        or model:FindFirstChild("Head", true)
    return humanoid ~= nil and root ~= nil
end

local function remove(model)
    local h = tracked[model]
    if h then
        h:Destroy()
        tracked[model] = nil
    end
end

local function add(model)
    if not enabled or not isCharacterModel(model) or tracked[model] then
        return
    end

    local h = Instance.new("Highlight")
    h.Name = "WH_Overlay"
    h.Adornee = model
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.FillColor = Color3.fromRGB(255, 65, 65)
    h.OutlineColor = Color3.fromRGB(255, 255, 255)
    h.FillTransparency = 0.55
    h.OutlineTransparency = 0
    h.Parent = model
    tracked[model] = h
end

local function refresh()
    button.Text = enabled and "WALLHACK: ON" or "WALLHACK: OFF"
    button.BackgroundColor3 = enabled
        and Color3.fromRGB(45, 145, 90)
        or Color3.fromRGB(90, 90, 95)

    if not enabled then
        for model in pairs(tracked) do remove(model) end
    else
        for _, item in ipairs(workspace:GetDescendants()) do
            if item:IsA("Model") then add(item) end
        end
    end
end

button.Activated:Connect(function()
    enabled = not enabled
    refresh()
end)

workspace.DescendantAdded:Connect(function(item)
    if item:IsA("Model") then
        task.defer(add, item)
    elseif item:IsA("Humanoid") then
        task.defer(add, item.Parent)
    end
end)

workspace.DescendantRemoving:Connect(function(item)
    if item:IsA("Model") then remove(item) end
end)

LP.CharacterAdded:Connect(function()
    task.wait(0.2)
    refresh()
end)

task.spawn(function()
    while gui.Parent do
        if enabled then
            local count = 0
            for model in pairs(tracked) do
                if model.Parent and isCharacterModel(model) then
                    count += 1
                else
                    remove(model)
                end
            end
            status.Text = "Tracked models: " .. count
        else
            status.Text = "Overlay disabled"
        end
        task.wait(1)
    end
end)

refresh()
print("[WH] Loaded. Scanning Workspace Humanoid models.")
