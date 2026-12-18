-- WH for your own Roblox experience
-- Place as LocalScript in StarterPlayer > StarterPlayerScripts

local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Gui = Instance.new("ScreenGui")
Gui.Name = "WHPanel"
Gui.ResetOnSpawn = false
Gui.Parent = LP:WaitForChild("PlayerGui")

local Frame = Instance.new("Frame")
Frame.Size = UDim2.fromOffset(190, 74)
Frame.Position = UDim2.new(0, 25, 0.3, 0)
Frame.BackgroundColor3 = Color3.fromRGB(25, 28, 35)
Frame.BorderColor3 = Color3.fromRGB(90, 100, 120)
Frame.BorderSizePixel = 1
Frame.Parent = Gui

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 28)
Title.BackgroundTransparency = 1
Title.Text = "WALLHACK"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.Parent = Frame

local Button = Instance.new("TextButton")
Button.Position = UDim2.fromOffset(10, 34)
Button.Size = UDim2.new(1, -20, 0, 30)
Button.BackgroundColor3 = Color3.fromRGB(45, 145, 90)
Button.BorderSizePixel = 0
Button.TextColor3 = Color3.new(1, 1, 1)
Button.Font = Enum.Font.GothamBold
Button.TextSize = 12
Button.Parent = Frame

local enabled = true
local highlights = {}

local function remove(player)
    if highlights[player] then
        highlights[player]:Destroy()
        highlights[player] = nil
    end
end

local function update(player)
    if player == LP then return end
    remove(player)
    local character = player.Character
    if not enabled or not character then return end

    -- If teams are assigned, skip teammates. If not, show other players.
    if LP.Team and player.Team and LP.Team == player.Team then return end

    local h = Instance.new("Highlight")
    h.Name = "WH_" .. player.UserId
    h.Adornee = character
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.FillColor = Color3.fromRGB(255, 65, 65)
    h.OutlineColor = Color3.fromRGB(255, 255, 255)
    h.FillTransparency = 0.55
    h.OutlineTransparency = 0
    h.Parent = character
    highlights[player] = h
end

local function refresh()
    Button.Text = enabled and "WALLHACK: ON" or "WALLHACK: OFF"
    Button.BackgroundColor3 = enabled
        and Color3.fromRGB(45, 145, 90)
        or Color3.fromRGB(90, 90, 95)
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP then update(player) end
    end
end

Button.Activated:Connect(function()
    enabled = not enabled
    refresh()
end)

local function hook(player)
    if player == LP then return end
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        update(player)
    end)
    player:GetPropertyChangedSignal("Team"):Connect(function()
        update(player)
    end)
    if player.Character then update(player) end
end

Players.PlayerAdded:Connect(hook)
Players.PlayerRemoving:Connect(remove)
for _, player in ipairs(Players:GetPlayers()) do hook(player) end

refresh()
print("[WH] Loaded. Toggle with the button.")
