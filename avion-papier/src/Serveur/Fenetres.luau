--[[
	Fenêtres des événements de serveur, côté serveur. Module pur (aucun appel au moteur), pour
	être essayé hors Roblox : `essais/fenetres.luau`. Auteur : Claude.

	Une fenêtre est active sur [debut, fin[, en secondes de l'horloge du serveur.
	Deux questions distinctes :
	  - « quel événement vaut à l'instant ? » (billet d'un vol, revenu affiché) : `active` ;
	    un événement dont l'heure de fin est atteinte ne vaut plus, tout de suite ;
	  - « quel bonus de revenu est encore dû à ce profil ? » : `avancer` présente la fenêtre aux
	    règles tant que le dernier calcul des gains du profil est antérieur à sa fin. Le bonus
	    est donc payé pour les seules secondes de l'événement, même si le calcul arrive après
	    la fin, et un calcul en échec ne fait rien perdre : le suivant repart du même point.
	Une fenêtre est gardée tant qu'un profil présent ne l'a pas dépassée (`elaguer`).
]]
-- selene: allow(undefined_variable)
local Regles = if script
	then require(game:GetService("ReplicatedStorage"):WaitForChild("Partage").Regles)
	else require("../Partage/Regles")

local Fenetres = {}
Fenetres.__index = Fenetres

export type Fenetre = { id: string, debut: number, fin: number, close: boolean }

function Fenetres.nouveau()
	return setmetatable({ liste = {}, annonce = nil }, Fenetres)
end

-- Le prochain événement est annoncé : il commencera à `heure`.
function Fenetres:annoncer(id: string, heure: number)
	self.annonce = { id = id, heure = heure }
end

-- L'annonce en attente, tant que son heure n'est pas atteinte (pour un joueur qui arrive).
function Fenetres:prevue(maintenant: number): { id: string, heure: number }?
	local annonce = self.annonce
	if annonce and annonce.heure > maintenant then
		return annonce
	end
	return nil
end

-- Un événement commence. Efface l'annonce. Aucune fenêtre n'est oubliée ici : voir `elaguer`.
function Fenetres:ouvrir(id: string, debut: number, duree: number): Fenetre
	local fenetre = { id = id, debut = debut, fin = debut + duree, close = false }
	table.insert(self.liste, fenetre)
	self.annonce = nil
	return fenetre
end

-- Oublie les fenêtres dont la fin est annoncée et que plus aucun profil présent ne peut
-- réclamer. `plusAncien` est le plus ancien « dernier passage » des profils présents, ou l'heure
-- courante s'il n'y en a aucun (un joueur qui arrive est d'abord rattrapé au tarif hors ligne
-- jusqu'à son heure d'arrivée : il ne doit rien d'antérieur). Tant qu'un profil n'a pas dépassé
-- la fin d'une fenêtre, elle est gardée, quel que soit le nombre d'événements commencés depuis.
function Fenetres:elaguer(plusAncien: number)
	local gardees = {}
	for _, fenetre in ipairs(self.liste) do
		if not fenetre.close or fenetre.fin > plusAncien then
			table.insert(gardees, fenetre)
		end
	end
	self.liste = gardees
end

-- L'événement qui vaut à l'instant, ou rien.
function Fenetres:active(maintenant: number): Fenetre?
	local fenetre = self.liste[#self.liste]
	if fenetre and maintenant >= fenetre.debut and maintenant < fenetre.fin then
		return fenetre
	end
	return nil
end

-- Vrai une seule fois, quand la dernière fenêtre est finie : le serveur annonce alors la fin.
function Fenetres:aClore(maintenant: number): boolean
	local fenetre = self.liste[#self.liste]
	if fenetre and not fenetre.close and maintenant >= fenetre.fin then
		fenetre.close = true
		return true
	end
	return false
end

-- Contexte des règles, avec ou sans fenêtre.
function Fenetres.contexte(amis: number, fenetre: Fenetre?)
	local contexte: { [string]: any } = { amis = amis, pass = {} }
	if fenetre then
		contexte.evenement = fenetre.id
		contexte.debutEvenement = fenetre.debut
		contexte.finEvenement = fenetre.fin
	end
	return contexte
end

-- Avance la tirelire d'un profil jusqu'à `maintenant`. Rend (vrai, gain) ou (faux, raison) ;
-- en cas d'échec, le profil n'a pas dépassé la fenêtre due et rien n'est perdu.
function Fenetres:avancer(profil, amis: number, maintenant: number): (boolean, any)
	local total = 0
	for rang, fenetre in ipairs(self.liste) do
		if profil.dernierPassage < fenetre.fin then
			-- Jusqu'au début de la fenêtre suivante si elle a commencé, sinon jusqu'à maintenant.
			local suivante = self.liste[rang + 1]
			local jusque = if suivante and suivante.debut < maintenant then suivante.debut else maintenant
			local ok, gain = Regles.avancer(profil, jusque, Fenetres.contexte(amis, fenetre))
			if not ok then
				return false, gain
			end
			total += gain
		end
	end
	local ok, gain = Regles.avancer(profil, maintenant, Fenetres.contexte(amis, nil))
	if not ok then
		return false, gain
	end
	return true, total + gain
end

return Fenetres
