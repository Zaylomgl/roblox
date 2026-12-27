-- Essai hors Roblox de l'orientation du siège du pilote : lune run avion-papier/essais/pilote
-- Il vérifie le calcul seulement (le « haut » du siège pointe vers le nez de l'avion, sa
-- « face » vers le sol). Le rendu dans le moteur reste à voir dans Studio.
local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame
local Vector3 = roblox.Vector3

local echecs = 0
local function proche(nom: string, a: any, b: any)
	if (a - b).Magnitude > 1e-4 then
		echecs += 1
		print("ÉCHEC " .. nom .. " : " .. tostring(a) .. " au lieu de " .. tostring(b))
	end
end

-- Même pose que Vol.lancer : l'avion regarde vers +Z, légèrement cabré.
local depart = Vector3.new(-150, 7, -4)
local avion = CFrame.lookAt(depart, depart + Vector3.new(0, 0.25, 1))
-- Même formule que Vol.luau pour le siège.
local siege = avion * CFrame.new(0, 0.9, 2.2) * CFrame.Angles(-math.pi / 2, 0, 0)

proche("le haut du siège pointe vers le nez de l'avion", siege.UpVector, avion.LookVector)
proche("la face du siège regarde vers le dessous de l'avion", siege.LookVector, -avion.UpVector)
proche("la droite du siège reste la droite de l'avion", siege.RightVector, avion.RightVector)
-- Le siège est derrière le centre de l'avion et juste au-dessus de lui.
local localSiege = avion:PointToObjectSpace(siege.Position)
proche("position du siège dans l'avion", localSiege, Vector3.new(0, 0.9, 2.2))

if echecs > 0 then
	print(echecs .. " échec(s)")
	require("@lune/process").exit(1)
end
print("pilote : 4 contrôles réussis")
