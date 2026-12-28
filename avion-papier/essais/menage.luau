-- Essai hors Roblox du registre de ménage (src/Partage/Menage.luau).
--   lune run avion-papier/essais/menage              → contrôle le module du jeu
--   lune run avion-papier/essais/menage <chemin>     → contrôle une copie (essai de mutation)
-- Les attentes sont écrites ici, à partir de ce que doit garantir un nettoyage : rien rendu
-- deux fois, rien oublié, une panne n'arrête pas le reste.
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local chemin = process.args[1] or "../src/Partage/Menage"
local Menage = require(chemin)

local echecs, controles = 0, 0
local function attendre(nom: string, condition: boolean, detail: any?)
	controles += 1
	if not condition then
		echecs += 1
		print("ÉCHEC " .. nom .. (if detail ~= nil then " (" .. tostring(detail) .. ")" else ""))
	end
end

-- Doublures : chacune compte ses rendus.
local function connexion()
	local c = { rendus = 0, Connected = true }
	-- comme les connexions du moteur simulé : Disconnect sans « self »
	function c.Disconnect()
		c.rendus += 1
		c.Connected = false
	end
	return c
end
local function objet()
	local o = { rendus = 0 }
	function o:Destroy()
		self.rendus += 1
	end
	return o
end

-- 1. Chaque nature de chose est rendue, une seule fois, même après trois nettoyages.
do
	local menage = Menage.nouveau()
	local c, o = connexion(), objet()
	local appels = 0
	local dossier = roblox.Instance.new("Folder")
	local parent = roblox.Instance.new("Folder")
	dossier.Parent = parent
	attendre("suivre renvoie la chose", menage:suivre(c) == c and menage:suivre(o) == o)
	menage:suivre(function()
		appels += 1
	end)
	attendre("suivre renvoie l'Instance", menage:suivre(dossier) == dossier)
	attendre("quatre choses en attente", menage:enAttente() == 4, menage:enAttente())
	local pannes = menage:nettoyer()
	menage:nettoyer()
	menage:nettoyer()
	attendre("aucune panne au nettoyage", pannes == 0, pannes)
	attendre("connexion débranchée une seule fois", c.rendus == 1 and c.Connected == false, c.rendus)
	attendre("objet détruit une seule fois", o.rendus == 1, o.rendus)
	attendre("fonction appelée une seule fois", appels == 1, appels)
	attendre("Instance détruite (sortie de son parent)", dossier.Parent == nil and #parent:GetChildren() == 0)
	attendre("plus rien en attente", menage:enAttente() == 0, menage:enAttente())
end

-- 2. Une chose qui échoue à se rendre n'empêche pas de rendre les autres.
do
	local menage = Menage.nouveau()
	local avant, apres = objet(), objet()
	menage:suivre(avant)
	menage:suivre(function()
		error("panne volontaire")
	end)
	menage:suivre({
		Destroy = function()
			error("autre panne volontaire")
		end,
	})
	menage:suivre(apres)
	local reussi, pannes = pcall(function()
		return menage:nettoyer()
	end)
	attendre("le nettoyage ne lève pas d'erreur", reussi, pannes)
	attendre("deux pannes comptées", pannes == 2, pannes)
	attendre("la chose enregistrée avant la panne est rendue", avant.rendus == 1, avant.rendus)
	attendre("la chose enregistrée après la panne est rendue", apres.rendus == 1, apres.rendus)
	attendre("rien n'est rendu une seconde fois", menage:nettoyer() == 0 and avant.rendus == 1 and apres.rendus == 1)
end

-- 3. Ordre inverse de l'enregistrement (le dernier créé est rendu le premier).
do
	local menage = Menage.nouveau()
	local ordre = {}
	for rang = 1, 4 do
		menage:suivre(function()
			table.insert(ordre, rang)
		end)
	end
	menage:nettoyer()
	attendre("ordre inverse", table.concat(ordre, ",") == "4,3,2,1", table.concat(ordre, ","))
end

-- 4. Nettoyage demandé pendant un nettoyage, et enregistrement pendant un nettoyage.
do
	local menage = Menage.nouveau()
	local a, tardif = objet(), objet()
	menage:suivre(a)
	menage:suivre(function()
		menage:nettoyer() -- ré-entrée : ne doit rien rendre deux fois
		menage:suivre(tardif) -- enregistré pendant le nettoyage : rendu au suivant
	end)
	menage:nettoyer()
	attendre("ré-entrée : la chose n'est rendue qu'une fois", a.rendus == 1, a.rendus)
	attendre("enregistré pendant le nettoyage : pas encore rendu", tardif.rendus == 0, tardif.rendus)
	attendre("enregistré pendant le nettoyage : en attente", menage:enAttente() == 1, menage:enAttente())
	menage:nettoyer()
	attendre("rendu au nettoyage suivant", tardif.rendus == 1, tardif.rendus)
end

-- 5. Valeurs sans rendu possible : ignorées sans erreur ; nil n'est pas enregistré.
do
	local menage = Menage.nouveau()
	menage:suivre(nil)
	attendre("nil n'est pas enregistré", menage:enAttente() == 0, menage:enAttente())
	menage:suivre(42)
	menage:suivre("texte")
	menage:suivre({})
	local reussi, pannes = pcall(function()
		return menage:nettoyer()
	end)
	attendre("valeurs sans rendu : ni erreur ni panne", reussi and pannes == 0, pannes)
end

-- 6. Deux registres ne se mélangent pas (le vol et l'éclosion ont chacun le leur).
do
	local vol, eclosion = Menage.nouveau(), Menage.nouveau()
	local anneaux, voile = objet(), objet()
	vol:suivre(anneaux)
	eclosion:suivre(voile)
	vol:nettoyer()
	attendre("le ménage du vol ne touche pas à l'éclosion", anneaux.rendus == 1 and voile.rendus == 0)
	eclosion:nettoyer()
	attendre("le ménage de l'éclosion rend le sien", voile.rendus == 1, voile.rendus)
end

if echecs > 0 then
	print("ménage : " .. echecs .. " échec(s) sur " .. controles .. " contrôles (" .. chemin .. ")")
	process.exit(1)
end
print("ménage : " .. controles .. " contrôles réussis (" .. chemin .. ")")
