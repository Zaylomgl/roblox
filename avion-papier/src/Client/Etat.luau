--[[
	État du joueur côté client : la copie du profil envoyée par le serveur,
	le résumé calculé par les règles et les informations de session.
	Etat.ecouter(f) : f("etat") après un profil complet, f("maj") chaque seconde,
	f("annonce", ...) pour les annonces du serveur.
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reseau = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Reseau"))

local Etat = {
	profil = nil :: any,
	resume = {} :: any,
	session = { secondes = 0, amis = 0 } :: any,
	pret = false,
	enVol = false,
}

local ecouteurs = {}
local canaux

function Etat.ecouter(fonction)
	table.insert(ecouteurs, fonction)
end

local function prevenir(...)
	for _, fonction in ecouteurs do
		task.spawn(fonction, ...)
	end
end

function Etat.action(nom: string, ...): (boolean, any)
	local reussi, ok, resultat = pcall(canaux.action.InvokeServer, canaux.action, nom, ...)
	if not reussi then
		return false, "reseau"
	end
	return ok, resultat
end

function Etat.demarrer()
	canaux = Reseau.attendre()
	canaux.etat.OnClientEvent:Connect(function(json, resume, session)
		local ok, profil = pcall(HttpService.JSONDecode, HttpService, json)
		if not ok then
			return
		end
		Etat.profil = profil
		Etat.resume = resume or {}
		Etat.session = session or Etat.session
		Etat.session.recu = os.clock()
		Etat.pret = true
		prevenir("etat")
	end)
	canaux.maj.OnClientEvent:Connect(function(argent, tirelire, puissance, revenu, secondes)
		if not Etat.profil then
			return
		end
		Etat.profil.argent = argent
		Etat.profil.tirelire = tirelire
		Etat.profil.puissance = puissance
		Etat.resume.revenu = revenu
		Etat.session.secondes = secondes
		Etat.session.recu = os.clock()
		prevenir("maj")
	end)
	canaux.annonce.OnClientEvent:Connect(function(...)
		prevenir("annonce", ...)
	end)
end

-- Secondes de jeu de la session, estimées entre deux messages du serveur.
function Etat.secondes(): number
	local s = Etat.session
	return (s.secondes or 0) + math.floor(os.clock() - (s.recu or os.clock()))
end

return Etat
