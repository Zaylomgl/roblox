--!strict
-- Annule textures-arene.lua (les images déjà envoyées restent sur le compte Roblox).
local MaterialService = game:GetService("MaterialService")
local Lighting = game:GetService("Lighting")

for _, p in workspace.Givrecendre.ArenaOgre:GetDescendants() do
	if p:IsA("BasePart") and p:GetAttribute("MateriauAvant") then
		p.Material = (Enum.Material :: any)[p:GetAttribute("MateriauAvant")]
		p.MaterialVariant = p:GetAttribute("VarianteAvant") or ""
		p:SetAttribute("MateriauAvant", nil)
		p:SetAttribute("VarianteAvant", nil)
	end
end
local dallage = MaterialService:GetAttribute("DallageAvant")
if dallage then
	MaterialService:SetBaseMaterialOverride(Enum.Material.Cobblestone, dallage)
	MaterialService:SetAttribute("DallageAvant", nil)
end
local style = Lighting:GetAttribute("StyleAvant")
if style then
	Lighting.LightingStyle = (Enum.LightingStyle :: any)[style]
	Lighting:SetAttribute("StyleAvant", nil)
end
for _, nom in { "GivrePierre", "GivreDallage", "GivreBois" } do
	local v = MaterialService:FindFirstChild(nom)
	if v and v:GetAttribute("RenduArene") then
		v:Destroy()
	end
end
return "rendu d'origine rétabli"
