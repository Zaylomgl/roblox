-- Doublure de Client/Etat pour essais/client.luau : pas de réseau. L'essai fixe la réponse
-- du « serveur » dans Etat.repondre et envoie les annonces avec Etat.prevenir.
local Etat = {
	profil = { puissance = 0, avion = "fleche", renaissances = 0, lancers = 5 },
	resume = {},
	session = { secondes = 0, amis = 0 },
	pret = true,
	enVol = false,
	ecouteurs = {},
	demandes = {},
}
function Etat.ecouter(fonction)
	table.insert(Etat.ecouteurs, fonction)
end
function Etat.prevenir(...)
	for _, fonction in Etat.ecouteurs do
		task.spawn(fonction, ...)
	end
end
Etat.repondre = function()
	return false, "non_prevu"
end
function Etat.action(nom, ...)
	table.insert(Etat.demandes, { nom = nom, args = table.pack(...) })
	return Etat.repondre(nom, ...)
end
return Etat
