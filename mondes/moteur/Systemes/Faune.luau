--[[
	Carnet des animaux. Les animaux n'existent que chez chaque joueur (aucun coût pour le serveur) :
	l'observation est donc déclarée par son appareil, et le serveur en limite le rythme et le gain.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local M = {}
local RYTHME = 4

function M.entrer(_, s)
	s.donnees.especes = s.donnees.especes or {}
end

function M.demarrer()
	M.modeles = ReplicatedStorage:FindFirstChild("Animaux")
end

function M.action(ctx, s, action, cle)
	if action ~= "observer" then
		return false
	end
	local modele = type(cle) == "string" and M.modeles and M.modeles:FindFirstChild(cle)
	if not modele or os.clock() - (s.observe or -100) < RYTHME then
		return true
	end
	s.observe = os.clock()
	local deja = s.donnees.especes[cle] or 0
	s.donnees.especes[cle] = deja + 1
	local fr, en = modele:GetAttribute("Fr") or cle, modele:GetAttribute("En") or cle
	if deja == 0 then
		local gain = ctx.gagner(s, ctx.echelle(s) * (0.4 + (modele:GetAttribute("Rare") or 0) * 0.5), "espece")
		ctx.noter(s, `📷 Nouvel animal : {fr} ! +{gain}`, `📷 New animal: {en}! +{gain}`, "rare")
	end
	ctx.signaler(s, "animal", 1)
	s.change = true
	return true
end

function M.etat(_, s, message)
	local liste = {}
	for _, m in M.modeles and M.modeles:GetChildren() or {} do
		table.insert(liste, {
			cle = m.Name,
			fr = m:GetAttribute("Fr") or m.Name,
			en = m:GetAttribute("En") or m.Name,
			rare = m:GetAttribute("Rare") or 0,
			vu = s.donnees.especes[m.Name] or 0,
		})
	end
	table.sort(liste, function(a, b)
		return if a.rare == b.rare then a.cle < b.cle else a.rare < b.rare
	end)
	message.animaux = liste
end

return M
