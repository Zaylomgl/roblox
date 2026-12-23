--[[
	Robes rares d'un animal ou d'un œuf : dorée, arc-en-ciel, cosmique. La peau lisse lit l'attribut
	« Robe » (Betes.client) ; les pièces simples, qui servent de secours, sont repeintes ici.
]]

local M = {}

local OR = Color3.fromRGB(255, 205, 70)
local BLEU, NUIT = Color3.fromRGB(120, 220, 255), Color3.fromRGB(58, 30, 110)

-- `robe` : dore, arc ou cosmique ; toute autre valeur ne change rien. La selle garde ses couleurs.
function M.peindre(modele, robe: string?)
	if robe ~= "dore" and robe ~= "arc" and robe ~= "cosmique" then
		return
	end
	modele:SetAttribute("Robe", robe)
	local rang = 0
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Selle" then
			rang += 1
			if robe == "dore" then
				p.Color, p.Reflectance = OR, 0.25
			elseif robe == "arc" then
				p.Color = Color3.fromHSV((rang * 0.13) % 1, 0.65, 1)
			else
				p.Color = if rang % 3 == 0 then BLEU else NUIT
				p.Material = if rang % 3 == 0 then Enum.Material.Neon else Enum.Material.Glass
			end
		end
	end
end

return M
