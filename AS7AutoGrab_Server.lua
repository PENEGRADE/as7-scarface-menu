-- AS7AutoGrab_Server | Script in ServerScriptService (your own experience)
-- The server decides what is in range; the client remote only flips a per-player flag.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RANGE = 12          -- studs
local TICK = 0.25         -- seconds between checks
local COLLECTIBLES_NAME = "Collectibles" -- Folder in Workspace holding BaseParts

local event = ReplicatedStorage:FindFirstChild("AS7AutoGrab")
if not event then
    event = Instance.new("RemoteEvent")
    event.Name = "AS7AutoGrab"
    event.Parent = ReplicatedStorage
end

local enabled = {}

local function ensureBrainrots(player)
    local leaderstats = player:FindFirstChild("leaderstats")
    if not leaderstats then
        leaderstats = Instance.new("Folder")
        leaderstats.Name = "leaderstats"
        leaderstats.Parent = player
    end
    local brainrots = leaderstats:FindFirstChild("Brainrots")
    if not brainrots then
        brainrots = Instance.new("IntValue")
        brainrots.Name = "Brainrots"
        brainrots.Parent = leaderstats
    end
    return brainrots
end

Players.PlayerAdded:Connect(ensureBrainrots)
for _, player in ipairs(Players:GetPlayers()) do ensureBrainrots(player) end

event.OnServerEvent:Connect(function(player, on)
    enabled[player] = (on == true)
end)
Players.PlayerRemoving:Connect(function(player) enabled[player] = nil end)

local collectibles = workspace:WaitForChild(COLLECTIBLES_NAME)

while true do
    task.wait(TICK)
    for player, isOn in pairs(enabled) do
        if isOn then
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if root then
                for _, item in ipairs(collectibles:GetChildren()) do
                    if item:IsA("BasePart") and (item.Position - root.Position).Magnitude <= RANGE then
                        local brainrots = ensureBrainrots(player)
                        brainrots.Value += 1
                        item:Destroy()
                    end
                end
            end
        end
    end
end
