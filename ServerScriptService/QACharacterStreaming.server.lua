-- Studio-only helper for testing player ESP with Workspace.StreamingEnabled.
-- Install as a normal Script in ServerScriptService, NOT as a LocalScript.
-- This keeps test characters replicated to all Studio clients so the QA
-- overlay can inspect them. It does nothing in published/live servers.
--
-- Persistent characters increase client memory/network use. Keep this
-- helper Studio-only and remove it before production unless you have a
-- carefully designed reason to keep player models persistent.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
    return
end

local function makeCharacterPersistent(character)
    local success, err = pcall(function()
        character.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
    end)

    if success then
        print("[QA Streaming] Persistent character enabled for", character.Name)
    else
        warn("[QA Streaming] Could not set ModelStreamingMode:", err)
    end
end

local function setupPlayer(player)
    player.CharacterAdded:Connect(makeCharacterPersistent)

    if player.Character then
        makeCharacterPersistent(player.Character)
    end
end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in ipairs(Players:GetPlayers()) do
    setupPlayer(player)
end

print("[QA Streaming] Studio-only character streaming test helper loaded.")
