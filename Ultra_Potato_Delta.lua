-- ULTRA POTATO | Delta Android
-- Otimizacao visual local; nao tenta alterar FastFlags internas do cliente.
-- FastFlags do Roblox nao sao configuraveis por um LocalScript comum.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local changed = 0
local function optimize(obj)
    if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
        or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
        if obj.Enabled then obj.Enabled = false; changed += 1 end
    elseif obj:IsA("PostEffect") or obj:IsA("PointLight")
        or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
        if obj.Enabled then obj.Enabled = false; changed += 1 end
    end
end

pcall(function() Lighting.GlobalShadows = false end)
pcall(function() Lighting.FogEnd = 1000000 end)
pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)

for _, obj in ipairs(Lighting:GetDescendants()) do optimize(obj) end
for _, obj in ipairs(Workspace:GetDescendants()) do optimize(obj) end

Lighting.DescendantAdded:Connect(optimize)
Workspace.DescendantAdded:Connect(optimize)

print("[ULTRA POTATO] Otimizacao visual local ativada. Efeitos desativados: " .. changed)
warn("[ULTRA POTATO] Nao aplica FastFlags; reduz apenas efeitos visuais locais.")
