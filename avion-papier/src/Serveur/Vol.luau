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
local Pose = require(Partage.Pose)
local Formules = require(Partage.Formules)
local Terrains = require(script.Parent.Terrains)

local Vol = {}

local PART_MIN = 0.6 -- un atterrissage avant 60 % de la durée normale du vol est refusé
local DUREE_MAX = 45 -- au-delà, le serveur pose l'avion lui-même
Vol.DUREE_MAX = DUREE_MAX

local vols = {} -- Player → { debut, lancer, avion, saut, numero }

-- Numéro public de chaque vol, donné au joueur au départ et redemandé à l'atterrissage : une
-- demande d'atterrissage en retard, partie pour un vol déjà clos, ne peut plus poser le vol
-- suivant (relecture D86, important 1).
local dernierNumero = 0

function Vol.enCours(joueur: Player): boolean
	return vols[joueur] ~= nil
end

-- Numéro du vol en cours, pour le serveur lui-même (vol posé d'office au bout du délai).
function Vol.numeroDe(joueur: Player): number?
	local vol = vols[joueur]
	return vol and vol.numero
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
	for _, connexion in vol.connexions do
		connexion:Disconnect()
	end
	-- Le saut est rendu au pilote du départ, pas au personnage du moment (relecture D86).
	local pilote = vol.pilote
	if pilote and pilote.Parent then
		pcall(function()
			pilote.Sit = false
			pilote.JumpHeight = vol.saut.hauteur
			pilote.JumpPower = vol.saut.puissance
		end)
	end
	if vol.avion then
		pcall(vol.avion.Destroy, vol.avion)
	end
	local indice = Terrains.indiceDe(joueur)
	local personnage = joueur.Character
	if ramener and indice and personnage and personnage == vol.personnage and personnage.PrimaryPart then
		task.defer(function()
			if joueur.Character == personnage and personnage.Parent and personnage.PrimaryPart then
				local racine = personnage.PrimaryPart
				racine.AssemblyLinearVelocity = Vector3.zero
				racine.AssemblyAngularVelocity = Vector3.zero
				personnage:PivotTo(Terrains.positionDepart(indice))
			end
		end)
	end
end

-- Abandon d'une tentative précise : le billet est annulé, rien n'est gagné.
local function interrompre(joueur: Player, profil, vol)
	if vols[joueur] ~= vol then
		return
	end
	if profil.vol then
		pcall(Regles.annulerLancer, profil)
	end
	nettoyer(joueur, false)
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

	-- Le vol est inscrit dès la réservation du billet : si la pose de l'avion échoue,
	-- la tentative est annulée et le joueur peut relancer (relecture D86, bloquant 2).
	dernierNumero += 1
	local vol = {
		numero = dernierNumero,
		debut = os.clock(),
		lancer = lancer,
		avion = nil :: Model?,
		pilote = humanoide,
		personnage = joueur.Character,
		saut = { hauteur = humanoide.JumpHeight, puissance = humanoide.JumpPower },
		connexions = {} :: { RBXScriptConnection },
	}
	vols[joueur] = vol

	local okPose, depart = pcall(function()
		local avion = Hangar.creer(profil.avion, 1.6)
		vol.avion = avion
		avion.Name = "Avion_" .. joueur.UserId
		local racine = avion.PrimaryPart :: BasePart
		local siege = Instance.new("Seat")
		siege.Name = "Siege"
		siege.Size = Vector3.new(2, 0.4, 2)
		siege.Transparency = 1
		siege.CanCollide = false
		siege.CanTouch = false
		siege.Massless = true
		-- Le pilote est allongé à plat ventre sur l'avion, tête vers l'avant. La formule est
		-- dans Partage/Pose (une seule source, contrôlée par essais/pilote.luau). Avant le
		-- 27/12/2026, le siège était à plat et le personnage restait dressé sur l'avion.
		-- Position et rendu à régler dans Studio : non vérifiés dans le moteur.
		siege.CFrame = Pose.siegePilote(racine.CFrame, CFrame)
		local soudure = Instance.new("WeldConstraint")
		soudure.Part0 = racine
		soudure.Part1 = siege
		soudure.Parent = siege
		siege.Parent = avion

		local position = Terrains.positionPasDeTir(indice) + Vector3.new(0, 4, 5)
		avion:PivotTo(CFrame.lookAt(position, position + Vector3.new(0, 0.25, 1)))
		racine.Anchored = true
		avion.Parent = workspace
		-- Un saut ferait quitter le siège : les deux réglages de saut sont mis à zéro pendant le vol.
		humanoide.JumpHeight = 0
		humanoide.JumpPower = 0
		siege:Sit(humanoide)
		racine.Anchored = false
		pcall(function()
			racine:SetNetworkOwner(joueur)
		end)
		-- Mort ou retrait du personnage pendant le vol : la tentative est annulée proprement.
		table.insert(
			vol.connexions,
			humanoide.Died:Connect(function()
				interrompre(joueur, profil, vol)
			end)
		)
		table.insert(
			vol.connexions,
			joueur.CharacterRemoving:Connect(function(ancien)
				if ancien == vol.personnage then
					interrompre(joueur, profil, vol)
				end
			end)
		)
		return position
	end)
	if not okPose or vols[joueur] ~= vol then
		warn("[Vol] pose de l'avion interrompue : " .. tostring(depart))
		interrompre(joueur, profil, vol)
		return false, "installation_interrompue"
	end

	vol.debut = os.clock()
	-- Les distances annoncées au joueur sont calculées ici, une fois, à partir du billet
	-- figé (puissance, avion, qualité, événement du départ) : une par nombre d'anneaux, de
	-- 0 au maximum. Le joueur affiche ces valeurs au lieu de les recalculer : avant, si
	-- l'événement de vent s'arrêtait en plein vol, l'écran et le gain divergeaient
	-- (relecture D86 d'Astra, important 2).
	local billet = profil.vol
	local cibles = {}
	for anneaux = 0, lancer.anneauxMax do
		cibles[anneaux + 1] = Formules.distance(
			billet.puissance,
			billet.avion,
			profil.renaissances,
			billet.qualite,
			anneaux,
			billet.evenement
		) or 0
	end
	vol.cibles = cibles
	vol.duree = Ambiances.dureeVol(cibles[1])
	-- Filet de sécurité : un vol jamais terminé est posé par le serveur.
	task.delay(DUREE_MAX, function()
		if vols[joueur] == vol and Vol.surDelai then
			Vol.surDelai(joueur)
		end
	end)
	return true,
		{
			distanceBase = lancer.distanceBase,
			anneauxMax = lancer.anneauxMax,
			depart = depart,
			avion = vol.avion,
			cibles = cibles,
			duree = vol.duree,
			numero = vol.numero,
		}
end

function Vol.atterrir(joueur: Player, profil, anneaux: any, numero: any, hasard, maintenant: number, contexte)
	local vol = vols[joueur]
	if not vol then
		return false, "pas_en_vol"
	end
	if numero ~= vol.numero then
		return false, "vol_perime" -- demande d'un autre vol : le vol en cours n'est pas touché
	end
	-- même durée que celle annoncée au joueur (avant : une autre formule, plus courte)
	if os.clock() - vol.debut < PART_MIN * (vol.duree or Ambiances.dureeVol(vol.lancer.distanceBase * 0.6)) then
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
