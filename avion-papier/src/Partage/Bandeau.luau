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

-- Applique à la session un message du serveur (« evenement » ou « evenement_annonce ») et rend
-- le choix du bandeau après ce message, puis « vrai » s'il y a du nouveau à signaler au joueur
-- (début d'un événement connu, ou annonce encore à venir).
--   evenement, id, heure de fin   : début ; un identifiant inconnu est ignoré, sans toucher à
--                                   l'événement en cours ;
--   evenement, rien               : fin ; l'annonce du suivant, s'il y en a une, reste en place ;
--   evenement_annonce, id, heure  : prochain événement et l'heure de son début.
function Bandeau.recevoir(session: any, message: string, id: any, heure: any, maintenant: number): (Choix, boolean)
	local nouveau = false
	if message == "evenement" and id == nil then
		-- Fin : seul un message sans identifiant termine l'événement en cours.
		session.evenement = nil
		session.finEvenement = 0
	elseif message == "evenement" then
		-- Début. Un identifiant inconnu est ignoré : il n'efface pas l'événement en cours
		-- (relecture indépendante du 28/12/2026).
		if Bandeau.connu(id) then
			session.evenement = id
			session.finEvenement = nombre(heure)
			-- Seule l'annonce de cet événement est consommée.
			if session.annonce == id then
				session.annonce = nil
			end
			nouveau = Bandeau.choisir(session, maintenant).genre == "evenement"
		end
	elseif message == "evenement_annonce" and Bandeau.connu(id) then
		session.annonce = id
		session.heureAnnonce = nombre(heure)
		nouveau = Bandeau.choisir(session, maintenant).genre == "annonce"
	end
	return Bandeau.choisir(session, maintenant), nouveau
end

return Bandeau
