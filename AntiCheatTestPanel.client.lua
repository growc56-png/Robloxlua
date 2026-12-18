-- WH overlay for your own Roblox experience
-- Install as a LocalScript in StarterPlayer > StarterPlayerScripts.
-- Highlights every other replicated Player character.
-- This version targets standard Roblox Player characters, not custom NPC rigs.

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local HIGHLIGHT_NAME = "EnemyWH"

local function addESP(player)
    if player == LocalPlayer then
        return
    end

    local function applyToCharacter(character)
        if not character then
            return
        end

        local humanoid = character:WaitForChild("Humanoid", 10)
        if not humanoid then
            return
        end

        local old = character:FindFirstChild(HIGHLIGHT_NAME)
        if old then
            old:Destroy()
        end

        local highlight = Instance.new("Highlight")
        highlight.Name = HIGHLIGHT_NAME
        highlight.Adornee = character
        highlight.FillColor = Color3.fromRGB(255, 40, 40)
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.FillTransparency = 0.65
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = character
    end

    if player.Character then
        task.spawn(applyToCharacter, player.Character)
    end

    player.CharacterAdded:Connect(function(character)
        task.spawn(applyToCharacter, character)
    end)
end

for _, player in ipairs(Players:GetPlayers()) do
    addESP(player)
end

Players.PlayerAdded:Connect(addESP)
