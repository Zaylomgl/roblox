--[[
	Le vol, côté serveur. Le serveur décide de tout ce qui compte : la distance
	de base au lancer, la distance finale et la créature à l'atterrissage.
	Le client ne fait que déplacer son avion (il en est le propriétaire réseau)
	et déclarer le nombre d'anneaux traversés, que les règles plafonnent.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Ambiances = require(Partage.Ambiances)
local Regles = require(Partage.Regles)
local Hangar = require(Partage.Hangar)
local Terrains = require(script.Parent.Terrains)

local Vol = {}

local PART_MIN = 0.6 -- un atterrissage avant 60 % de la durée normale du vol est refusé
local DUREE_MAX = 45 -- au-delà, le serveur pose l'avion lui-même
Vol.DUREE_MAX = DUREE_MAX

local vols = {} -- Player → { debut, lancer, avion, saut }

function Vol.enCours(joueur: Player): boolean
	return vols[joueur] ~= nil
end

local function humanoideDe(joueur: Player): Humanoid?
	local personnage = joueur.Character
	return personnage and personnage:FindFirstChildOfClass("Humanoid")
end

local function nettoyer(joueur: Player, ramener: boolean)
	local vol = vols[joueur]
	if not vol then
		return
	end
	vols[joueur] = nil
	local humanoide = humanoideDe(joueur)
	if humanoide then
		humanoide.Sit = false
		humanoide.JumpHeight = vol.saut.hauteur
		humanoide.JumpPower = vol.saut.puissance
	end
	if vol.avion then
		vol.avion:Destroy()
	end
	local indice = Terrains.indiceDe(joueur)
	local personnage = joueur.Character
	if ramener and indice and personnage and personnage.PrimaryPart then
		task.defer(function()
			if personnage.Parent then
				local racine = personnage.PrimaryPart
				racine.AssemblyLinearVelocity = Vector3.zero
				racine.AssemblyAngularVelocity = Vector3.zero
				personnage:PivotTo(Terrains.positionDepart(indice))
			end
		end)
	end
end

function Vol.lancer(joueur: Player, profil, qualite: any, contexte)
	if vols[joueur] then
		return false, "deja_en_vol"
	end
	if not Terrains.surPasDeTir(joueur) then
		return false, "hors_pas_de_tir"
	end
	local humanoide = humanoideDe(joueur)
	local indice = Terrains.indiceDe(joueur)
	if not humanoide or humanoide.Health <= 0 or not indice then
		return false, "personnage_absent"
	end
	local ok, lancer = Regles.preparerLancer(profil, qualite, contexte)
	if not ok then
		return false, lancer
	end

	local avion = Hangar.creer(profil.avion, 1.6)
	avion.Name = "Avion_" .. joueur.UserId
	local racine = avion.PrimaryPart :: BasePart
	local siege = Instance.new("Seat")
	siege.Name = "Siege"
	siege.Size = Vector3.new(2, 0.4, 2)
	siege.Transparency = 1
	siege.CanCollide = false
	siege.CanTouch = false
	siege.Massless = true
	siege.CFrame = racine.CFrame * CFrame.new(0, 0.5, 1)
	local soudure = Instance.new("WeldConstraint")
	soudure.Part0 = racine
	soudure.Part1 = siege
	soudure.Parent = siege
	siege.Parent = avion

	local depart = Terrains.positionPasDeTir(indice) + Vector3.new(0, 4, 5)
	avion:PivotTo(CFrame.lookAt(depart, depart + Vector3.new(0, 0.25, 1)))
	racine.Anchored = true
	avion.Parent = workspace
	-- Un saut ferait quitter le siège : les deux réglages de saut sont mis à zéro pendant le vol.
	local saut = { hauteur = humanoide.JumpHeight, puissance = humanoide.JumpPower }
	humanoide.JumpHeight = 0
	humanoide.JumpPower = 0
	siege:Sit(humanoide)
	racine.Anchored = false
	pcall(function()
		racine:SetNetworkOwner(joueur)
	end)

	local vol = { debut = os.clock(), lancer = lancer, avion = avion, saut = saut }
	vols[joueur] = vol
	-- Filet de sécurité : un vol jamais terminé est posé par le serveur.
	task.delay(DUREE_MAX, function()
		if vols[joueur] == vol and Vol.surDelai then
			Vol.surDelai(joueur)
		end
	end)
	return true, { distanceBase = lancer.distanceBase, anneauxMax = lancer.anneauxMax, depart = depart, avion = avion }
end

function Vol.atterrir(joueur: Player, profil, anneaux: any, hasard, maintenant: number, contexte)
	local vol = vols[joueur]
	if not vol then
		return false, "pas_en_vol"
	end
	if os.clock() - vol.debut < PART_MIN * Ambiances.dureeVol(vol.lancer.distanceBase * 0.6) then
		return false, "trop_tot"
	end
	local ok, resultat = Regles.atterrir(profil, vol.lancer, anneaux, hasard, maintenant, contexte)
	nettoyer(joueur, true)
	if not ok then
		return false, resultat
	end
	return true, resultat
end

-- Le joueur quitte, meurt ou réapparaît en plein vol.
function Vol.abandonner(joueur: Player)
	nettoyer(joueur, false)
end

return Vol
