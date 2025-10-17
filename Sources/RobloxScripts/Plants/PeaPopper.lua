-- PeaPopper.lua
-- Ví dụ Plant bắn đậu cơ bản

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ProjectileTemplate = ReplicatedStorage.Assets.Projectiles:WaitForChild("Pea")

local PeaPopper = {}
PeaPopper.__index = PeaPopper

PeaPopper.Config = {
    Range = 24,
    Damage = 10,
    AttackCooldown = 1.25,
    UpgradeTable = {
        {
            Damage = 14,
            AttackCooldown = 1.1,
        },
        {
            Damage = 18,
            AttackCooldown = 0.95,
            Special = "SplittingShot",
        }
    }
}

function PeaPopper.new(owner, model)
    local self = setmetatable({}, PeaPopper)
    self.Owner = owner
    self.Model = model
    self.LastAttack = 0
    return self
end

function PeaPopper:CreateModel()
    local model = Instance.new("Model")
    model.Name = "PeaPopper"

    local base = Instance.new("Part")
    base.Anchored = true
    base.Size = Vector3.new(2, 2, 2)
    base.Shape = Enum.PartType.Cylinder
    base.Color = Color3.fromRGB(104, 214, 89)
    base.Parent = model

    local head = Instance.new("Part")
    head.Anchored = true
    head.Size = Vector3.new(1.5, 1.5, 1.5)
    head.Shape = Enum.PartType.Ball
    head.Color = Color3.fromRGB(166, 252, 141)
    head.Position = base.Position + Vector3.new(0, 1.5, 0)
    head.Parent = model

    return model
end

function PeaPopper:Init(config)
    self.Config = config
end

function PeaPopper:Attack(target)
    if tick() - self.LastAttack < self.Config.AttackCooldown then
        return
    end

    self.LastAttack = tick()
    local projectile = ProjectileTemplate:Clone()
    projectile.CFrame = self.Model:GetPivot() + Vector3.new(0, 1, 0)
    projectile.Parent = workspace.Projectiles

    local tween = TweenService:Create(projectile, TweenInfo.new(0.35), {CFrame = target.CFrame})
    tween:Play()
    tween.Completed:Connect(function()
        if target.Parent then
            local currentHealth = target:GetAttribute("CurrentHealth") or 0
            target:SetAttribute("CurrentHealth", math.max(currentHealth - self.Config.Damage, 0))
        end
        projectile:Destroy()
    end)
end

return setmetatable(PeaPopper, {__call = PeaPopper.new})
