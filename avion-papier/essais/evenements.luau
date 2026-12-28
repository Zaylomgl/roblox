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
	-- une troisième fenêtre ne fait rien oublier : un profil en retard reçoit les trois bonus
	local troisieme = second + DUREE + 40
	f:ouvrir("tailwind", troisieme, DUREE)
	local r = profil(90)
	local _, garde = f:avancer(r, 0, troisieme + DUREE + 5)
	egal(
		"trois fenêtres : rien n'est oublié",
		garde,
		(troisieme + DUREE + 5 - 90) * BASE + DUREE * (FORT - BASE) + DUREE * (dore - BASE)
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

-- 7. Messages du serveur appliqués à la session du client (Bandeau.recevoir)
do
	local session = { amis = 0 }
	local choix, nouveau = Bandeau.recevoir(session, "evenement_annonce", "tailwind", 115, 100)
	attendre(
		"annonce reçue : bandeau d'annonce",
		choix.genre == "annonce" and choix.id == "tailwind" and choix.reste == 15,
		choix.genre
	)
	egal("annonce reçue : à signaler", nouveau, true)
	choix, nouveau = Bandeau.recevoir(session, "evenement", "tailwind", 175, 115)
	attendre("début reçu : bandeau de l'événement", choix.genre == "evenement" and choix.reste == 60, choix.genre)
	egal("début reçu : à signaler", nouveau, true)
	egal("le début consomme son annonce", session.annonce, nil)
	-- l'annonce du suivant arrive avant la fin : la fin ne l'efface pas
	Bandeau.recevoir(session, "evenement_annonce", "coin_shower", 715, 170)
	choix, nouveau = Bandeau.recevoir(session, "evenement", nil, 0, 176)
	egal("fin reçue : rien à signaler", nouveau, false)
	attendre("la fin garde l'annonce du suivant", choix.genre == "annonce" and choix.id == "coin_shower", choix.genre)
	egal("fin reçue : plus d'événement", session.evenement, nil)
	-- un début pour un autre identifiant ne consomme pas l'annonce en attente
	choix = Bandeau.recevoir(session, "evenement", "lucky_skies", 300, 240)
	egal("autre événement : l'annonce en attente reste", session.annonce, "coin_shower")
	egal("autre événement : il est montré", choix.genre, "evenement")
	-- identifiant inconnu : ni événement, ni effet, ni clé brute
	local vide = { amis = 0 }
	choix, nouveau = Bandeau.recevoir(vide, "evenement", "fete_inconnue", 300, 240)
	attendre(
		"début inconnu ignoré",
		choix.genre == "rien" and nouveau == false and vide.evenement == nil,
		choix.genre
	)
	choix, nouveau = Bandeau.recevoir(vide, "evenement_annonce", "fete_inconnue", 300, 240)
	attendre(
		"annonce inconnue ignorée",
		choix.genre == "rien" and nouveau == false and vide.annonce == nil,
		choix.genre
	)
	-- un début inconnu n'efface pas l'événement en cours (relecture indépendante du 28/12/2026)
	local enCours = { evenement = "tailwind", finEvenement = 300, amis = 0 }
	choix, nouveau = Bandeau.recevoir(enCours, "evenement", "fete_inconnue", 400, 240)
	attendre(
		"début inconnu : l'événement en cours reste",
		nouveau == false
			and choix.genre == "evenement"
			and choix.id == "tailwind"
			and enCours.evenement == "tailwind"
			and enCours.finEvenement == 300,
		choix.genre
	)
	choix = Bandeau.recevoir(enCours, "evenement", nil, 0, 240)
	attendre(
		"fin sans identifiant : l'événement est terminé",
		enCours.evenement == nil and choix.genre == "rien",
		choix.genre
	)
	-- messages périmés : rien à signaler
	choix, nouveau = Bandeau.recevoir({ amis = 0 }, "evenement_annonce", "tailwind", 115, 115)
	attendre("annonce déjà échue : rien à signaler", nouveau == false and choix.genre == "rien", choix.genre)
	choix, nouveau = Bandeau.recevoir({ amis = 0 }, "evenement", "tailwind", 175, 180)
	attendre("début déjà échu : rien à signaler", nouveau == false and choix.genre == "rien", choix.genre)
	-- un autre message ne touche à rien
	local intacte = { evenement = "tailwind", finEvenement = 175, amis = 0 }
	choix, nouveau = Bandeau.recevoir(intacte, "encaisse", 12, nil, 120)
	attendre(
		"message étranger sans effet",
		nouveau == false and choix.genre == "evenement" and intacte.evenement == "tailwind"
	)
end

-- 8. Fenêtres gardées tant qu'un profil présent ne les a pas dépassées (relecture D101, tour 2)
do
	local f = Fenetres.nouveau()
	local p = profil(150)
	local fins = {}
	for rang = 0, 3 do
		local debut = 200 + rang * 100
		f:ouvrir("coin_shower", debut, DUREE)
		table.insert(fins, debut + DUREE)
		attendre("fin annoncée " .. rang, f:aClore(debut + DUREE))
		-- le serveur élague à chaque battement : le profil en retard retient les quatre fenêtres
		f:elaguer(math.min(debut + DUREE, p.dernierPassage))
	end
	egal("quatre fenêtres gardées pour un profil en retard", #f.liste, 4)
	local fin = 600
	local ok, gain = f:avancer(p, 0, fin)
	attendre("avance sur quatre fenêtres", ok, gain)
	egal(
		"quatre fenêtres : chaque bonus payé pour ses secondes",
		gain,
		(fin - 150) * BASE + 4 * DUREE * (FORT - BASE)
	)
	f:elaguer(p.dernierPassage)
	egal("fenêtres oubliées une fois le profil à jour", #f.liste, 0)
	-- une fenêtre dont la fin n'est pas encore annoncée n'est jamais oubliée
	local g = Fenetres.nouveau()
	g:ouvrir("tailwind", 100, DUREE)
	g:elaguer(100 + DUREE + 50)
	egal("fenêtre non close gardée", #g.liste, 1)
	attendre("sa fin reste à annoncer", g:aClore(100 + DUREE + 50))
	g:elaguer(100 + DUREE + 50)
	egal("fenêtre close et dépassée oubliée", #g.liste, 0)
	egal("plus d'événement actif après l'élagage", g:active(100 + DUREE + 50), nil)
	-- élagage partiel : la plus ancienne due reste, les suivantes aussi
	local h = Fenetres.nouveau()
	h:ouvrir("coin_shower", 100, DUREE)
	h:aClore(100 + DUREE)
	h:ouvrir("coin_shower", 300, DUREE)
	h:aClore(300 + DUREE)
	h:elaguer(200)
	egal("la fenêtre dépassée par tous est oubliée, l'autre reste", #h.liste, 1)
	egal("celle qui reste est la seconde", h.liste[1] and h.liste[1].debut, 300)
end

-- 9. Fenêtre au contexte invalide, instant valide (relecture indépendante du 28/12/2026). Le
-- serveur ne peut pas en créer : il ne tire que dans le catalogue et vérifie l'identifiant forcé
-- (essai de démarrage, partie C). Ici on la glisse de force pour fixer ce qui se passerait.
do
	local f = Fenetres.nouveau()
	local p = profil(90)
	f:ouvrir("fete_inconnue", 100, DUREE)
	local fin = 100 + DUREE
	-- les deux contextes, pris séparément
	local horsFenetre = Fenetres.contexte(0, nil)
	local dansFenetre = Fenetres.contexte(0, f.liste[1])
	local temoin = profil(90)
	local okInstant, gainInstant = Regles.avancer(temoin, fin + 10, horsFenetre)
	attendre("contexte de l'instant accepté", okInstant == true, gainInstant)
	egal("gain au contexte de l'instant : tarif de base", gainInstant, (fin + 10 - 90) * BASE)
	local okFenetre, raisonFenetre = Regles.avancer(profil(90), fin + 10, dansFenetre)
	attendre(
		"contexte de la fenêtre refusé par les règles",
		okFenetre == false and raisonFenetre == "contexte_invalide",
		raisonFenetre
	)
	-- ensemble : le solde est refusé, rien n'est payé, le curseur ne bouge pas
	local ok, raison = f:avancer(p, 0, fin + 10)
	attendre("fenêtre invalide : solde refusé", ok == false and raison == "contexte_invalide", raison)
	egal("fenêtre invalide : rien de payé", p.tirelire, 0)
	egal("fenêtre invalide : dernier passage intact", p.dernierPassage, 90)
	-- une fois la fenêtre retirée, tout est payé au tarif de base, sans perte
	table.clear(f.liste)
	local _, repris = f:avancer(p, 0, fin + 10)
	egal("fenêtre invalide retirée : gain au tarif de base", repris, (fin + 10 - 90) * BASE)
end

if echecs > 0 then
	print(`événements : {echecs} échec(s) sur {controles} contrôles ({racine})`)
	process.exit(1)
end
print(`événements : {controles} contrôles réussis ({racine})`)
