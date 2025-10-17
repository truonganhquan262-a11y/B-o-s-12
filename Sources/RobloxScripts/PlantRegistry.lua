-- PlantRegistry.lua
-- Đăng ký và khởi tạo các Plant sử dụng trong WaveController

local PlantModules = {}

local PlantRegistry = {}
PlantRegistry.__index = PlantRegistry

function PlantRegistry:RegisterPlant(id, moduleScript)
    PlantModules[id] = require(moduleScript)
end

function PlantRegistry:GetDefinition(id)
    return PlantModules[id]
end

function PlantRegistry:CreatePlant(owner, plantId, position)
    local plantModule = PlantModules[plantId]
    if not plantModule then
        warn("Plant chưa được đăng ký:", plantId)
        return nil
    end

    local plantModel = plantModule:CreateModel()
    local plantFolder = workspace:FindFirstChild("Plants")
    if not plantFolder then
        plantFolder = Instance.new("Folder")
        plantFolder.Name = "Plants"
        plantFolder.Parent = workspace
    end

    plantModel.Parent = plantFolder
    plantModel:PivotTo(CFrame.new(position))

    local plant = plantModule.new(owner, plantModel)
    plant:Init(plantModule.Config)

    return plant
end

return setmetatable({}, PlantRegistry)
