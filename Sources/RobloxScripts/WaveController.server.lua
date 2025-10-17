--!strict
-- WaveController.server.lua
-- Quản lý vòng tấn công của Brainrots và tương tác với các Plant

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local PlacePlant = Remotes:WaitForChild("PlacePlant")
local UpgradePlant = Remotes:WaitForChild("UpgradePlant")
local TriggerTrap = Remotes:WaitForChild("TriggerTrap")

local BrainrotWaves = require(ServerStorage:WaitForChild("BrainrotWaves"))
local PlantRegistry = require(ServerStorage:WaitForChild("PlantRegistry"))

local WaveController = {}
WaveController.__index = WaveController

function WaveController.new(spawnPoints, paths)
    local self = setmetatable({}, WaveController)
    self.SpawnPoints = spawnPoints
    self.Paths = paths
    self.CurrentWave = 0
    self.ActiveBrainrots = {}
    self.WaveInProgress = false
    return self
end

function WaveController:StartNextWave()
    if self.WaveInProgress then
        warn("Wave đang chạy, không thể start mới")
        return
    end

    self.CurrentWave += 1
    self.WaveInProgress = true

    local waveConfig = BrainrotWaves[self.CurrentWave]
    if not waveConfig then
        self:OnVictory()
        return
    end

    task.spawn(function()
        for _, batch in ipairs(waveConfig.Batches) do
            self:SpawnBatch(batch)
            task.wait(batch.DelayAfter or 4)
        end
        self:MonitorWaveClear()
    end)
end

function WaveController:SpawnBatch(batch)
    local spawnPoint = self.SpawnPoints[batch.SpawnPoint or 1]
    for i = 1, batch.Count do
        local brainrotTemplate = ServerStorage.Brains:FindFirstChild(batch.Type)
        if not brainrotTemplate then
            warn("Không tìm thấy Brainrot", batch.Type)
            continue
        end

        local brainrot = brainrotTemplate:Clone()
        brainrot.Parent = workspace.Brains
        brainrot:SetAttribute("MaxHealth", batch.Health)
        brainrot:SetAttribute("CurrentHealth", batch.Health)
        CollectionService:AddTag(brainrot, "Brainrot")

        brainrot:PivotTo(spawnPoint.CFrame)
        self:SendAlongPath(brainrot, self.Paths[batch.Path or 1])
        table.insert(self.ActiveBrainrots, brainrot)
        task.wait(batch.SpawnDelay or 0.75)
    end
end

function WaveController:SendAlongPath(brainrot, waypoints)
    task.spawn(function()
        for _, waypoint in ipairs(waypoints) do
            if not brainrot.Parent then return end
            brainrot.Humanoid:MoveTo(waypoint.Position)
            brainrot.Humanoid.MoveToFinished:Wait()
        end
        self:OnBrainrotReachedGoal(brainrot)
    end)
end

function WaveController:OnBrainrotReachedGoal(brainrot)
    -- TODO: trừ máu nhà chính, phát sự kiện thất bại lane
    CollectionService:RemoveTag(brainrot, "Brainrot")
    brainrot:Destroy()
end

function WaveController:OnBrainrotDefeated(brainrot)
    CollectionService:RemoveTag(brainrot, "Brainrot")
    brainrot:Destroy()
    for index, active in ipairs(self.ActiveBrainrots) do
        if active == brainrot then
            table.remove(self.ActiveBrainrots, index)
            break
        end
    end
    self:MonitorWaveClear()
end

function WaveController:MonitorWaveClear()
    if #self.ActiveBrainrots == 0 and self.WaveInProgress then
        self.WaveInProgress = false
        Remotes.WaveCleared:FireAllClients(self.CurrentWave)
    end
end

function WaveController:OnVictory()
    Remotes.GameWon:FireAllClients(self.CurrentWave)
end

-- Lắng nghe remote đặt cây (ví dụ đơn giản)
PlacePlant.OnServerEvent:Connect(function(player, plantId, position)
    local plantModule = PlantRegistry:GetDefinition(plantId)
    if not plantModule then
        warn("Plant không hợp lệ", plantId)
        return
    end

    PlantRegistry:CreatePlant(player, plantId, position)
end)

return WaveController
