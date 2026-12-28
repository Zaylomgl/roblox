-- Essai hors Roblox des événements de serveur : fenêtres et bonus de revenu
-- (src/Serveur/Fenetres.luau) et choix du bandeau (src/Partage/Bandeau.luau).
--   lune run avion-papier/essais/evenements           → contrôle les modules du jeu
--   lune run avion-papier/essais/evenements <racine>  → contrôle une copie de src (mutation)
-- Les règles (Regles, Formules, Profil, Catalogue) sont les vraies : les montants attendus
-- sont calculés ici à la main, à partir du revenu de base et du multiplicateur du catalogue.
local process = require("@lune/process")

local racine = process.args[1] or "../src"
local Fenetres = require(racine .. "/Serveur/Fenetres")
local Bandeau = require(racine .. "/Partage/Bandeau")
local Catalogue = require(racine .. "/Partage/Catalogue")
local Formules = require(racine .. "/Partage/Formules")
local Profil = require(racine .. "/Partage/Profil")
local Regles = require(racine .. "/Partage/Regles")

local echecs, controles = 0, 0
local function attendre(nom: string, condition: boolean, detail: any?)
	controles += 1
	if not condition then
		echecs += 1
		print("ÉCHEC " .. nom .. (if detail ~= nil then " (" .. tostring(detail) .. ")" else ""))
	end
end
local function egal(nom: string, obtenu: any, attendu: any)
	attendre(nom, obtenu == attendu, `{tostring(obtenu)} au lieu de {tostring(attendu)}`)
end

local DUREE = Catalogue.EVENEMENTS.duree
local MULTIPLE = Catalogue.EVENEMENTS.parId.coin_shower.revenu

-- Un profil qui gagne quelque chose : deux créatures dans l'enclos, posées à la main.
local function profil(instant: number)
	local p = Profil.nouveau(instant)
	p.enclos = {
		{ uid = 1, espece = "renard", taille = "normal", mutation = "aucune" },
		{ uid = 2, espece = "lapin", taille = "grand", mutation = "aucune" },
	}
	p.prochainUid = 3
	return p
end
local BASE = Formules.revenuTotal(profil(0), nil)
local FORT = Formules.revenuTotal(profil(0), { evenement = "coin_shower" })
attendre("le profil d'essai a un revenu", BASE > 0, BASE)
attendre("Coin Shower augmente le revenu", FORT > BASE and math.abs(FORT - BASE * MULTIPLE) <= 0.5, FORT)

-- 1. Fenêtre active sur [début, fin[ : à l'heure de fin, l'événement ne vaut plus
do
	local f = Fenetres.nouveau()
	egal("aucune fenêtre au départ", f:active(100), nil)
	local fenetre = f:ouvrir("tailwind", 100, DUREE)
	egal("fin = début + durée", fenetre.fin, 100 + DUREE)
	egal("pas encore active avant son début", f:active(99), nil)
	egal("active à son début", f:active(100), fenetre)
	egal("active à la dernière seconde", f:active(100 + DUREE - 1), fenetre)
	egal("plus active à l'heure de fin (un lancer à cette seconde n'a pas le bonus)", f:active(100 + DUREE), nil)
	local contexte = Fenetres.contexte(2, f:active(100 + DUREE))
	egal("contexte sans événement à l'heure de fin", contexte.evenement, nil)
	egal("le contexte garde les amis", contexte.amis, 2)
	attendre("le contexte de l'instant est accepté par les règles", (Regles.resume(profil(0), contexte)))
	local actif = Fenetres.contexte(0, f:active(120))
	attendre(
		"contexte complet pendant l'événement",
		actif.evenement == "tailwind" and actif.debutEvenement == 100 and actif.finEvenement == 100 + DUREE
	)
	-- La fin est annoncée une seule fois, à partir de l'heure de fin
	egal("fin pas encore à annoncer", f:aClore(100 + DUREE - 1), false)
	egal("fin à annoncer", f:aClore(100 + DUREE), true)
	egal("fin annoncée une seule fois", f:aClore(100 + DUREE + 1), false)
end

-- 2. Annonce : visible jusqu'au début, effacée ensuite
do
	local f = Fenetres.nouveau()
	egal("aucune annonce au départ", f:prevue(0), nil)
	f:annoncer("coin_shower", 115)
	local prevue = f:prevue(100)
	attendre("annonce en attente", prevue ~= nil and prevue.id == "coin_shower" and prevue.heure == 115)
	egal("annonce périmée à son heure", f:prevue(115), nil)
	f:annoncer("coin_shower", 215)
	f:ouvrir("coin_shower", 215, DUREE)
	egal("l'ouverture efface l'annonce", f:prevue(200), nil)
end

-- 3. Gains : le bonus est payé pour les seules secondes de l'événement
do
	-- battements réguliers d'une seconde, de 90 à 100 + DUREE + 30
	local f = Fenetres.nouveau()
	local p = profil(90)
	local gagne = 0
	for instant = 91, 100 + DUREE + 30 do
		if instant == 100 then
			f:ouvrir("coin_shower", 100, DUREE)
		end
		local ok, gain = f:avancer(p, 0, instant)
		attendre("avance acceptée", ok, gain)
		gagne += if ok then gain else 0
	end
	egal("battements réguliers : gain total", gagne, (10 + DUREE + 30) * BASE + DUREE * (FORT - BASE))
	egal("battements réguliers : tirelire", p.tirelire, gagne)

	-- un seul calcul, longtemps après la fin : même montant
	local g = Fenetres.nouveau()
	local q = profil(90)
	g:ouvrir("coin_shower", 100, DUREE)
	local _, tout = g:avancer(q, 0, 100 + DUREE + 30)
	egal("un seul calcul après la fin : même gain", tout, gagne)

	-- joueur arrivé pendant l'événement : hors ligne sans bonus, puis bonus pour sa présence
	local h = Fenetres.nouveau()
	local r = profil(40)
	h:ouvrir("coin_shower", 100, DUREE)
	local _, horsLigne = Regles.avancer(r, 130, { horsLigne = true })
	egal("rattrapage hors ligne sans bonus", horsLigne, 90 * BASE)
	local _, present = h:avancer(r, 0, 100 + DUREE + 10)
	egal("arrivé à 130 : bonus de 130 à la fin seulement", present, (DUREE - 30) * FORT + 10 * BASE)

	-- joueur parti pendant l'événement : bonus jusqu'à son départ
	local i = Fenetres.nouveau()
	local s = profil(95)
	i:ouvrir("coin_shower", 100, DUREE)
	local _, depart = i:avancer(s, 0, 120)
	egal("parti à 120 : bonus de 100 à 120", depart, 5 * BASE + 20 * FORT)

	-- bonus d'amis et bonus d'événement ensemble : le contexte porte les deux
	local j = Fenetres.nouveau()
	local u = profil(100)
	j:ouvrir("coin_shower", 100, DUREE)
	local avecAmis = Formules.revenuTotal(u, { amis = 2, evenement = "coin_shower" })
	local _, amis = j:avancer(u, 2, 110)
	egal("amis et événement ensemble", amis, 10 * avecAmis)
end

-- 4. Un calcul en échec ne fait rien perdre (relecture D101, bloquant)
do
	local f = Fenetres.nouveau()
	local p = profil(90)
	f:ouvrir("coin_shower", 100, DUREE)
	local fin = 100 + DUREE
	attendre("avance jusqu'à la dernière seconde", (f:avancer(p, 0, fin - 1)))
	local avant = p.tirelire
	-- l'horloge recule : les règles refusent, le profil ne bouge pas
	local ok, raison = f:avancer(p, 0, fin - 5)
	attendre("refus rendu au serveur", ok == false and raison == "heure_invalide", raison)
	egal("profil intact après le refus", p.tirelire, avant)
	egal("dernier passage intact après le refus", p.dernierPassage, fin - 1)
	-- la fin est annoncée entre-temps : le bonus de la dernière seconde reste dû
	attendre("fin annoncée", f:aClore(fin))
	local _, suite = f:avancer(p, 0, fin + 4)
	egal("dernière seconde payée au tarif de l'événement après un échec", suite, FORT + 4 * BASE)
	-- un contexte refusé par les règles (amis non entier) : même garantie
	local q = profil(fin - 1)
	q.dernierPassage = fin - 1
	local refuse = f:avancer(q, 0.5, fin + 4)
	egal("contexte refusé : échec rendu", refuse, false)
	egal("contexte refusé : dernier passage intact", q.dernierPassage, fin - 1)
	local _, repris = f:avancer(q, 0, fin + 4)
	egal("contexte refusé puis accepté : bonus payé", repris, FORT + 4 * BASE)
end

-- 5. Deux fenêtres : un profil en retard reçoit les deux bonus, chacun pour ses secondes
do
	local f = Fenetres.nouveau()
	local p = profil(90)
	f:ouvrir("coin_shower", 100, DUREE)
	local second = 100 + DUREE + 40
	f:ouvrir("golden_hour", second, DUREE)
	local dore = Formules.revenuTotal(p, { evenement = "golden_hour" })
	local fin = second + DUREE + 10
	local ok, gain = f:avancer(p, 0, fin)
	attendre("avance sur deux fenêtres", ok, gain)
	egal("deux fenêtres : gain total", gain, (fin - 90) * BASE + DUREE * (FORT - BASE) + DUREE * (dore - BASE))
	-- au milieu de la seconde fenêtre
	local q = profil(90)
	local _, partiel = f:avancer(q, 0, second + 20)
	egal(
		"deux fenêtres, calcul au milieu de la seconde",
		partiel,
		(second + 20 - 90) * BASE + DUREE * (FORT - BASE) + 20 * (dore - BASE)
	)
	-- une troisième fenêtre fait oublier la première, pas la deuxième
	local troisieme = second + DUREE + 40
	f:ouvrir("tailwind", troisieme, DUREE)
	local r = profil(second - 5)
	local _, garde = f:avancer(r, 0, troisieme + DUREE + 5)
	egal(
		"la fenêtre précédente reste due",
		garde,
		(troisieme + DUREE + 5 - (second - 5)) * BASE + DUREE * (dore - BASE)
	)
end

-- 6. Bandeau : ce que l'écran montre
do
	local function genre(session, maintenant)
		local choix = Bandeau.choisir(session, maintenant)
		return choix.genre, choix.id, choix.reste
	end
	local g, id, reste = genre({ evenement = "coin_shower", finEvenement = 160 }, 130)
	attendre("événement en cours", g == "evenement" and id == "coin_shower" and reste == 30, g)
	egal(
		"masqué à l'heure de fin, sans attendre le serveur",
		(genre({ evenement = "coin_shower", finEvenement = 160 }, 160)),
		"rien"
	)
	egal("masqué après la fin", (genre({ evenement = "coin_shower", finEvenement = 160 }, 175)), "rien")
	egal("identifiant inconnu ignoré", (genre({ evenement = "fete_inconnue", finEvenement = 160 }, 130)), "rien")
	egal("identifiant non textuel ignoré", (genre({ evenement = 12, finEvenement = 160 }, 130)), "rien")
	g, id, reste = genre({ annonce = "tailwind", heureAnnonce = 115 }, 103)
	attendre("annonce en attente", g == "annonce" and id == "tailwind" and reste == 12, g)
	egal("annonce périmée masquée", (genre({ annonce = "tailwind", heureAnnonce = 115 }, 115)), "rien")
	egal("annonce inconnue ignorée", (genre({ annonce = "fete_inconnue", heureAnnonce = 115 }, 103)), "rien")
	g = genre({ evenement = "coin_shower", finEvenement = 160, annonce = "tailwind", heureAnnonce = 170 }, 150)
	egal("l'événement en cours passe avant l'annonce", g, "evenement")
	egal("amis quand rien d'autre", (genre({ amis = 2 }, 100)), "amis")
	egal(
		"événement fini : retour aux amis",
		(genre({ evenement = "coin_shower", finEvenement = 160, amis = 1 }, 161)),
		"amis"
	)
	egal("rien du tout", (genre({ amis = 0 }, 100)), "rien")
	egal("session absente", (genre(nil, 100)), "rien")
	g, _, reste = genre({ evenement = "coin_shower", finEvenement = 160.7 }, 130.2)
	attendre("le décompte est un entier", g == "evenement" and reste == 30 and reste % 1 == 0, reste)
	attendre(
		"connu : identifiant du catalogue",
		Bandeau.connu("celestial_eclipse") and not Bandeau.connu("x") and not Bandeau.connu(nil)
	)
end

if echecs > 0 then
	print(`événements : {echecs} échec(s) sur {controles} contrôles ({racine})`)
	process.exit(1)
end
print(`événements : {controles} contrôles réussis ({racine})`)
