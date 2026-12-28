--[[
	Bandeau des événements de serveur : ce que l'écran doit montrer, décidé par une fonction
	pure pour pouvoir être essayé hors Roblox. Auteur : Claude.

	La « session » est la table que le serveur envoie avec l'état complet :
	  evenement, finEvenement   événement en cours et son heure de fin (heure du serveur) ;
	  annonce, heureAnnonce     prochain événement annoncé et l'heure de son début ;
	  amis                      nombre d'amis présents.
	Un identifiant inconnu du catalogue n'est jamais montré, et rien n'est montré une fois
	l'heure atteinte : le client n'attend pas le message de fin du serveur pour masquer.
]]
-- selene: allow(undefined_variable)
local Catalogue = if script then require(script.Parent.Catalogue) else require("./Catalogue")

local Bandeau = {}

export type Choix = { genre: "evenement" | "annonce" | "amis" | "rien", id: string?, reste: number? }

function Bandeau.connu(id: any): boolean
	return type(id) == "string" and Catalogue.EVENEMENTS.parId[id] ~= nil
end

local function nombre(valeur: any): number
	return if type(valeur) == "number" and valeur == valeur then valeur else 0
end

-- `maintenant` : heure du serveur estimée par le client, en secondes.
function Bandeau.choisir(session: any, maintenant: number): Choix
	if type(session) ~= "table" then
		return { genre = "rien" }
	end
	if Bandeau.connu(session.evenement) then
		local reste = math.floor(nombre(session.finEvenement) - maintenant)
		if reste > 0 then
			return { genre = "evenement", id = session.evenement, reste = reste }
		end
	end
	if Bandeau.connu(session.annonce) then
		local reste = math.floor(nombre(session.heureAnnonce) - maintenant)
		if reste > 0 then
			return { genre = "annonce", id = session.annonce, reste = reste }
		end
	end
	if nombre(session.amis) > 0 then
		return { genre = "amis" }
	end
	return { genre = "rien" }
end

return Bandeau
