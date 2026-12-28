-- Essai hors Roblox des courbes du décollage (src/Partage/Decollage.luau).
--   lune run avion-papier/essais/decollage              → contrôle le module du jeu
--   lune run avion-papier/essais/decollage <chemin>     → contrôle une copie (essai de mutation)
-- Les attentes sont écrites ici, à partir de ce que doit être un lancer « à l'élastique » :
-- l'avion recule, repart, et se retrouve EXACTEMENT sur son point de départ, sans saut.
-- Le rendu dans le moteur (caméra, effets, sensation) reste à voir dans Studio.
local process = require("@lune/process")

local chemin = process.args[1] or "../src/Partage/Decollage"
local Decollage = require(chemin)

local echecs, controles = 0, 0
local function attendre(nom: string, condition: boolean, detail: any?)
	controles += 1
	if not condition then
		echecs += 1
		print("ÉCHEC " .. nom .. (if detail ~= nil then " (" .. tostring(detail) .. ")" else ""))
	end
end

local CHAMPS = { "recul", "cabre", "tremblement", "serrage", "detente" }
local PAS = 1 / 240

-- 1. Durées : un lancer court (on veut voler vite), mais assez long pour être vu.
attendre("durée = armement + détente", math.abs(Decollage.DUREE - (Decollage.ARMEMENT + Decollage.DETENTE)) < 1e-9)
attendre("durée entre 0,4 et 0,8 s", Decollage.DUREE >= 0.4 and Decollage.DUREE <= 0.8, Decollage.DUREE)
attendre("la détente est plus courte que l'armement", Decollage.DETENTE < Decollage.ARMEMENT)
attendre("recul entre 2 et 8 studs", Decollage.RECUL >= 2 and Decollage.RECUL <= 8, Decollage.RECUL)

-- 2. Repos avant le lancer, y compris pour un temps invalide.
for _, t in { -1, 0, 0 / 0 } do
	local pose = Decollage.pose(t)
	local repos = pose.finie == false
	for _, champ in CHAMPS do
		repos = repos and pose[champ] == 0
	end
	attendre("repos à t = " .. tostring(t), repos)
end

-- 3. Fin : l'avion est exactement sur son point de départ, la détente est complète.
for _, t in { Decollage.DUREE, Decollage.DUREE + 0.001, 10 } do
	local pose = Decollage.pose(t)
	attendre("fin à t = " .. t .. " : recul nul", pose.recul == 0, pose.recul)
	attendre("fin à t = " .. t .. " : plus de cabré ni de tremblement", pose.cabre == 0 and pose.tremblement == 0)
	attendre("fin à t = " .. t .. " : cadrage rendu", pose.serrage == 0, pose.serrage)
	attendre("fin à t = " .. t .. " : détente complète", pose.detente == 1 and pose.finie == true, pose.detente)
end

-- 4. Sur tout le lancer, échantillonné à 240 images par seconde : bornes, continuité, sens.
local precedente = Decollage.pose(0)
local reculMax, sautMax, champDuSaut = 0, 0, ""
local horsBornes, reculeEnDetente, avanceEnArmement, detenteRecule, detenteTropTot = 0, 0, 0, 0, 0
local premierPasDetente, dernierPasDetente = nil, nil
local t = PAS
while t <= Decollage.DUREE + PAS do
	local pose = Decollage.pose(t)
	for _, champ in CHAMPS do
		local valeur = pose[champ]
		if valeur ~= valeur or valeur < 0 or valeur > 1 then
			horsBornes += 1
		end
		local saut = math.abs(valeur - precedente[champ])
		if saut > sautMax then
			sautMax, champDuSaut = saut, champ .. " à t = " .. string.format("%.4f", t)
		end
	end
	reculMax = math.max(reculMax, pose.recul)
	local variation = pose.recul - precedente.recul
	if t <= Decollage.ARMEMENT then
		if variation < -1e-9 then
			avanceEnArmement += 1
		end
		if pose.detente ~= 0 then
			detenteTropTot += 1
		end
	elseif t - PAS >= Decollage.ARMEMENT and t <= Decollage.DUREE then
		if variation > 1e-9 then
			reculeEnDetente += 1
		end
		premierPasDetente = premierPasDetente or -variation
		dernierPasDetente = -variation
	end
	if pose.detente < precedente.detente - 1e-9 then
		detenteRecule += 1
	end
	precedente = pose
	t += PAS
end
attendre("toutes les courbes restent entre 0 et 1", horsBornes == 0, horsBornes)
attendre(
	"aucun saut d'une image à l'autre (240 images/s)",
	sautMax <= 0.08,
	string.format("%.3f sur %s", sautMax, champDuSaut)
)
attendre("le recul complet est atteint", reculMax > 0.99, reculMax)
attendre("pendant l'armement l'avion ne repart jamais vers l'avant", avanceEnArmement == 0, avanceEnArmement)
attendre("pendant l'armement la détente reste à zéro", detenteTropTot == 0, detenteTropTot)
attendre("pendant la détente l'avion ne recule jamais", reculeEnDetente == 0, reculeEnDetente)
attendre("la détente ne revient jamais en arrière", detenteRecule == 0, detenteRecule)
attendre(
	"la détente accélère (dernier pas plus grand que le premier)",
	premierPasDetente ~= nil and dernierPasDetente ~= nil and dernierPasDetente > premierPasDetente * 3,
	tostring(premierPasDetente) .. " → " .. tostring(dernierPasDetente)
)

-- 5. Force du lancer : suit la jauge, bornée, robuste aux valeurs invalides.
attendre("un lancer parfait a toute sa force", Decollage.force(1) == 1, Decollage.force(1))
attendre("un lancer raté garde au moins la moitié de la force", Decollage.force(0) >= 0.5 and Decollage.force(0) < 1)
local croissante = true
for q = 0, 99 do
	croissante = croissante and Decollage.force((q + 1) / 100) > Decollage.force(q / 100)
end
attendre("la force croît avec la jauge", croissante)
attendre("force bornée en dessous", Decollage.force(-5) == Decollage.force(0))
attendre("force bornée au-dessus", Decollage.force(9) == 1)
attendre("force robuste à une valeur invalide", Decollage.force(0 / 0) == Decollage.force(0))

if echecs > 0 then
	print("décollage : " .. echecs .. " échec(s) sur " .. controles .. " contrôles (" .. chemin .. ")")
	process.exit(1)
end
print("décollage : " .. controles .. " contrôles réussis (" .. chemin .. ")")
