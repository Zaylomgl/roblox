-- Essai hors Roblox de la pose du pilote.
--   lune run avion-papier/essais/pilote                → contrôle le module du jeu
--   lune run avion-papier/essais/pilote <chemin>       → contrôle une copie (essai de mutation)
-- Le module contrôlé est celui que le serveur appelle (Partage/Pose) : l'essai ne recopie
-- pas la formule. Les attentes ci-dessous sont écrites à part, à partir de l'avion seul.
-- Le rendu dans le moteur reste à voir dans Studio.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame
local Vector3 = roblox.Vector3

local chemin = process.args[1] or "../src/Partage/Pose"
local Pose = require(chemin)

local echecs, controles = 0, 0
local function proche(nom: string, a: any, b: any)
	controles += 1
	if (a - b).Magnitude > 1e-4 then
		echecs += 1
		print("ÉCHEC " .. nom .. " : " .. tostring(a) .. " au lieu de " .. tostring(b))
	end
end
local function entre(nom: string, valeur: number, mini: number, maxi: number)
	controles += 1
	if valeur < mini or valeur > maxi then
		echecs += 1
		print("ÉCHEC " .. nom .. " : " .. tostring(valeur) .. " hors de [" .. mini .. ", " .. maxi .. "]")
	end
end

local depart = Vector3.new(-150, 7, -4)
local orientations = {
	-- la pose de départ du jeu : vers +Z, légèrement cabré
	["départ du jeu"] = CFrame.lookAt(depart, depart + Vector3.new(0, 0.25, 1)),
	-- une tout autre direction : vers +X, à plat
	["vers +X à plat"] = CFrame.lookAt(Vector3.new(40, 120, 900), Vector3.new(41, 120, 900)),
	-- en piqué, dans le sens opposé
	["piqué vers -X -Z"] = CFrame.lookAt(Vector3.zero, Vector3.new(-1, -0.4, -0.6)),
	-- incliné sur l'aile
	["incliné sur l'aile"] = CFrame.lookAt(depart, depart + Vector3.new(0, 0.25, 1)) * CFrame.Angles(0, 0, 0.6),
}

for nom, avion in orientations do
	local siege = Pose.siegePilote(avion, CFrame)
	-- Attentes écrites à partir de l'avion, sans la formule du module :
	proche(nom .. " : le haut du siège pointe vers le nez de l'avion", siege.UpVector, avion.LookVector)
	proche(nom .. " : la face du siège regarde le dessous de l'avion", siege.LookVector, -avion.UpVector)
	proche(nom .. " : la droite du siège reste la droite de l'avion", siege.RightVector, avion.RightVector)
	local place = avion:PointToObjectSpace(siege.Position)
	entre(nom .. " : siège centré sur l'avion", place.X, -0.01, 0.01)
	entre(nom .. " : siège juste au-dessus de l'avion", place.Y, 0.5, 1.5)
	entre(nom .. " : siège derrière le centre de l'avion", place.Z, 1.5, 3)
end

if echecs > 0 then
	print("pilote : " .. echecs .. " échec(s) sur " .. controles .. " contrôles (" .. chemin .. ")")
	process.exit(1)
end
print("pilote : " .. controles .. " contrôles réussis (" .. chemin .. ")")
