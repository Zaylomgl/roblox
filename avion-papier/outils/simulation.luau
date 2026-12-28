-- Simulation déterministe en secondes virtuelles. Seules les commandes du jeu modifient le profil.
local Catalogue = require("../src/Partage/Catalogue")
local Formules = require("../src/Partage/Formules")
local Profil = require("../src/Partage/Profil")
local Regles = require("../src/Partage/Regles")

local profils = {
	{ nom = "Lent", periode = 35, qualite = 0.6, anneaux = 0.1 },
	{ nom = "Moyen", periode = 25, qualite = 0.8, anneaux = 0.3 },
	{ nom = "Rapide", periode = 18, qualite = 0.95, anneaux = 0.6 },
}
local jalons = {
	{ "Première créature", "creature", 0, 59 },
	{ "Premier avion acheté", "avion", 120, 240 },
	{ "Zone 2", "foret", 180, 360 },
	{ "Zone 3", "lagon", 720, 1200 },
	{ "Zone 4", "canyon", 2100, 3600 },
	{ "Première renaissance possible", "renaissance", 5400, 9000 },
	{ "Zone 8", "espace" },
	{ "Premier enclos plein", "plein", 120, 240 },
	{ "Première place supplémentaire achetable", "place" },
}
local function generer(graine)
	return function()
		graine = (graine * 48271) % 2147483647
		return graine / 2147483647
	end
end
local function heure(t)
	if not t then
		return "non atteint"
	end
	return string.format("%02d:%02d:%02d", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
end
local function obtenir(ok, resultat)
	assert(ok, resultat)
	return resultat
end
local function acheter(p, choix)
	if choix.type == "avion" then
		return Regles.acheterAvion(p, choix.id)
	end
	if choix.type == "emplacement" then
		return Regles.acheterEmplacement(p)
	end
	if choix.type == "salle" then
		return Regles.ameliorerSalle(p)
	end
	return Regles.renaitre(p)
end
local function jouer(modele, graine, trace)
	local rng = generer(graine)
	-- Le calendrier du serveur a son propre flux de hasard. Chaque graine conserve ainsi
	-- les mêmes événements quand un changement de règles modifie les éclosions ou achats.
	local hasardEvenement = generer(graine + 1)
	local intervalle, duree = Catalogue.EVENEMENTS.intervalle, Catalogue.EVENEMENTS.duree
	local calendrier = {}
	for debut = intervalle, 10799, intervalle do
		calendrier[debut] = {
			evenement = Regles.tirerEvenement(hasardEvenement),
			debutEvenement = debut,
			finEvenement = debut + duree,
		}
	end
	local function fenetre(instant)
		return calendrier[instant - instant % intervalle]
	end
	local function contexteActif(instant)
		local contexte = fenetre(instant)
		return if contexte and instant < contexte.finEvenement then contexte else nil
	end
	local p = Profil.nouveau(0)
	local t, reste, dernier = 0, 0, 0
	local bilan = {
		attente = 0,
		financement = 0,
		courbe = {},
		achats = 0,
		sansAchat = 0,
		anneaux = 0,
		possibles = 0,
		qualite = 0,
	}
	local prochainPoint = 600
	local function noter(nom)
		if not bilan[nom] then
			bilan[nom] = t
		end
	end
	local function point(nom)
		if not trace then
			return
		end
		table.insert(
			bilan.courbe,
			string.format(
				"| %s | %s | %d | %d | %d | %s | %d | %d | %d |",
				heure(t),
				nom,
				p.argent,
				Formules.revenuTotal(p),
				p.argentTotal,
				p.avion,
				p.niveauSalle,
				p.emplacements,
				p.renaissances
			)
		)
	end
	obtenir(Regles.reclamerQuotidien(p, 0, rng))
	obtenir(Regles.quetesDuJour(p, 0, rng))
	local prixPlace = Catalogue.EMPLACEMENTS.prix(Catalogue.EMPLACEMENTS.depart + 1)
	local function verifierPlace()
		if p.emplacements == Catalogue.EMPLACEMENTS.depart and p.argent >= prixPlace then
			noter("place")
		end
	end
	verifierPlace()
	local initial = Regles.prochainAchat(p)
	while initial and p.argent >= initial.prix do
		obtenir(acheter(p, initial))
		bilan.achats += 1
		initial = Regles.prochainAchat(p)
	end
	point("départ")
	while t + modele.periode <= 10800 do
		local contexte = contexteActif(t + 5)
		obtenir(Regles.entrainer(p, 5, contexte))
		local qualite = modele.qualite + (if p.lancers % 2 == 0 then -1 else 1) * math.min(0.16, 1 - modele.qualite)
		local ticket = obtenir(Regles.preparerLancer(p, qualite, contexte))
		reste += ticket.anneauxMax * modele.anneaux
		local anneaux = math.floor(reste + 1e-8)
		reste -= anneaux
		bilan.anneaux += anneaux
		bilan.possibles += ticket.anneauxMax
		bilan.qualite += qualite
		t += modele.periode
		-- Un cycle entier ne peut croiser qu'une fenêtre. On la transmet encore
		-- après sa fin pour payer précisément la portion passée dans l'événement.
		local vol = obtenir(Regles.atterrir(p, ticket, anneaux, rng, t, fenetre(t)))
		noter("creature")
		for _, zone in ipairs(Catalogue.ZONES) do
			if vol.distance >= zone.debut then
				noter(zone.id)
			end
		end
		if bilan.espace and not bilan.cycles then
			bilan.cycles = p.renaissances
		end
		if #p.enclos == p.emplacements then
			noter("plein")
		end
		for i, lot in ipairs(Catalogue.PALIERS_TEMPS) do
			if t >= lot.secondes and not p.paliers[tostring(i)] then
				obtenir(Regles.reclamerPalier(p, i, t, rng))
			end
		end
		for _, q in ipairs(p.quetes.liste) do
			if not q.reclamee and q.progres >= Catalogue.QUETE_PAR_ID[q.id].cible then
				obtenir(Regles.reclamerQuete(p, q.id))
			end
		end
		obtenir(Regles.meilleurEnclos(p))
		if #p.enclos == p.emplacements then
			noter("plein")
		end
		obtenir(Regles.vendreTout(p, "tout"))
		verifierPlace()
		local cout = Formules.coutRenaissance(p.renaissances)
		if p.argent >= cout.argent and p.distanceCycle >= cout.distance then
			noter("renaissance")
		end
		local choix = Regles.prochainAchat(p)
		while choix and p.argent >= choix.prix do
			obtenir(acheter(p, choix))
			if choix.type == "avion" then
				noter("avion")
			end
			if t - dernier > bilan.attente then
				bilan.attente = t - dernier
				bilan.debut = dernier
				bilan.fin = t
			end
			dernier = t
			bilan.achats += 1
			if choix.type == "renaissance" then
				point("renaissance")
			end
			choix = Regles.prochainAchat(p)
		end
		if not choix then
			-- Distance encore insuffisante malgré l'épuisement du magasin.
			bilan.sansAchat += modele.periode
			choix = { type = "renaissance", prix = Formules.coutRenaissance(p.renaissances).argent }
		end
		do
			local delai = (choix.prix - p.argent) / Formules.revenuTotal(p)
			if delai > bilan.financement then
				bilan.financement = delai
				bilan.date = t
				bilan.objet = choix.id or choix.type
			end
		end
		if p.lancers == 1 then
			point("premier retour")
		end
		if t >= prochainPoint and t < 10800 then
			point("relevé")
			prochainPoint += 600
		end
	end
	if 10800 - dernier > bilan.attente then
		t = 10800
		bilan.attente = t - dernier
		bilan.debut = dernier
		bilan.fin = t
	end
	obtenir(Regles.avancer(p, 10800, fenetre(10800)))
	t = 10800
	point("fin")
	bilan.decouvertes = 0
	bilan.geants = 0
	bilan.mutations = 0
	for _, entree in pairs(p.index) do
		bilan.decouvertes += 1
		if entree.geant then
			bilan.geants += 1
		end
		for _ in pairs(entree.mutations) do
			bilan.mutations += 1
		end
	end
	bilan.zones = Formules.zonesCompletes(p)
	bilan.renaissances = p.renaissances
	bilan.qualite /= p.lancers
	bilan.anneaux /= bilan.possibles
	bilan.duree = t
	return bilan
end
local function respecte(j, b)
	local t = b[j[2]]
	if not t then
		return false
	end
	if j[2] == "espace" then
		return b.cycles >= 3
	end
	if j[2] == "place" then
		return b.plein ~= nil and t < b.plein
	end
	return t >= j[3] and t <= j[4]
end

local function conforme(b)
	for _, j in ipairs(jalons) do
		if not respecte(j, b) then
			return false
		end
	end
	return b.attente < 300 and b.financement < 300
end

local function description(j)
	if j[2] == "espace" then
		return "≥ 3 renaissances"
	end
	if j[2] == "creature" then
		return "< 60 s"
	end
	if j[2] == "place" then
		return "avant le premier remplissage"
	end
	return string.format("%d à %d min", j[3] / 60, j[4] / 60)
end

local function comparer(bilans)
	print("## Jalons depuis la connexion")
	print("")
	print("| Jalon | Cible du moyen | Lent | Moyen | Rapide | Moyen conforme |")
	print("|---|---|---:|---:|---:|---|")
	for _, j in ipairs(jalons) do
		local ligne = { j[1], description(j) }
		for _, b in ipairs(bilans) do
			local texte = heure(b[j[2]])
			if j[2] == "espace" and b.cycles then
				texte ..= ` ({b.cycles} renaissances)`
			end
			table.insert(ligne, texte)
		end
		table.insert(ligne, if respecte(j, bilans[2]) then "oui" else "non")
		print("| " .. table.concat(ligne, " | ") .. " |")
	end
	print("")
	print("## Attente avant achat")
	print("")
	print(
		"| Joueur | Achats | Plus grand intervalle | Début et fin | Financement maximal | Achat et instant | Temps cumulé sans offre |"
	)
	print("|---|---:|---:|---|---:|---|---:|")
	for i, b in ipairs(bilans) do
		print(
			string.format(
				"| %s | %d | %d s | %s – %s | %.1f s | %s à %s | %d s |",
				profils[i].nom,
				b.achats,
				b.attente,
				heure(b.debut),
				heure(b.fin),
				b.financement,
				b.objet,
				heure(b.date),
				b.sansAchat
			)
		)
	end
	print("")
	print(
		"L’intervalle inclut le départ et le dernier trajet. Après chaque série d’achats, le financement mesure le solde manquant divisé par le revenu par seconde, sans anticiper de cadeau, vente ou amélioration. Ce délai décroît entre deux retours à revenu constant. Avant la première créature le revenu est nul et ce quotient est indéfini. Si le magasin est épuisé et la distance du cycle insuffisante, on chiffre la prochaine renaissance et on compte séparément le temps sans offre. Les attentes réelles incluent ces vols."
	)
end

local function sensibilite()
	local n = 1000
	local total = 0
	local mesures, renaissances = {}, {}
	local function ajouter(nom, t, valide)
		local serie = mesures[nom] or { temps = {}, reussites = 0 }
		if t then
			table.insert(serie.temps, t)
		end
		if valide then
			serie.reussites += 1
		end
		mesures[nom] = serie
	end
	for i = 1, n do
		local b = jouer(profils[2], i * 104729, false)
		renaissances[i] = b.renaissances
		if conforme(b) then
			total += 1
		end
		for _, j in ipairs(jalons) do
			ajouter(j[1], b[j[2]], respecte(j, b))
		end
		ajouter("Intervalle maximal", b.attente, b.attente < 300)
		ajouter("Financement maximal", math.ceil(b.financement), b.financement < 300)
	end
	print("")
	print("## Sensibilité du joueur moyen")
	print("")
	print(
		`Sur {n} parties, **{total}/{n}** respectent simultanément les neuf jalons et les deux mesures sous cinq minutes. Graines i × 104729, i de 1 à {n}. Les quantiles prennent le rang supérieur des temps atteints, financement arrondi à la seconde supérieure.`
	)
	print("")
	print("| Mesure | Minimum | P10 | Médiane | P90 | Maximum | Dans la cible |")
	print("|---|---:|---:|---:|---:|---:|---:|")
	local function ligne(nom)
		local serie = mesures[nom]
		local v = serie.temps
		table.sort(v)
		print(
			string.format(
				"| %s | %s | %s | %s | %s | %s | %d/%d |",
				nom,
				heure(v[1]),
				heure(v[math.ceil(#v * 0.1)]),
				heure(v[math.ceil(#v * 0.5)]),
				heure(v[math.ceil(#v * 0.9)]),
				heure(v[#v]),
				serie.reussites,
				n
			)
		)
	end
	for _, j in ipairs(jalons) do
		ligne(j[1])
	end
	ligne("Intervalle maximal")
	ligne("Financement maximal")
	print("")
	table.sort(renaissances)
	print(
		string.format(
			"Renaissances à trois heures : P10 %d, médiane %d, P90 %d.",
			renaissances[math.ceil(n * 0.1)],
			renaissances[math.ceil(n * 0.5)],
			renaissances[math.ceil(n * 0.9)]
		)
	)
	print("")
	print(
		"Les tailles, mutations, espèces et quêtes font varier le revenu dès le premier vol. Un tirage exceptionnel peut avancer plusieurs achats, et le vent peut faire franchir une frontière avant l’achat prévu. Ces trajectoires déterministes ne mesurent ni la rétention ni la probabilité de réussite d’un nouveau joueur."
	)
end

local function rapport()
	print([[# Équilibrage de l’avion en papier

Depuis la racine du dépôt, avec Lune 0.11.1, régénérer les mesures du scénario retenu avec la commande suivante. La comparaison D95 en fin de rapport consigne aussi les deux scénarios de référence.

```sh
lune run avion-papier/outils/simulation
```

Le chronomètre part du profil neuf et s’arrête après trois heures. Le dernier cycle incomplet ne rapporte que son revenu de tirelire. Les heures sont au format hh:mm:ss. Le franchissement d’une zone compte même si l’atterrissage se fait plus loin. La renaissance devient possible dès que le portefeuille et la distance du cycle suffisent, avant de dépenser.

Les trois parties utilisent la graine 82 et un générateur de Park-Miller (48271). La qualité alterne de part et d’autre de la moyenne, à ±0,16 ou ±0,05 pour le rapide. Les fractions d’anneau sont reportées au vol suivant. Chaque cycle comprend cinq secondes de soufflerie puis le vol et le retour. Les événements durent une minute et sont tirés toutes les dix minutes. Leur générateur indépendant part de la graine augmentée de 1. Le vol prend l’événement au départ et la tirelire compte les secondes couvertes par chaque fenêtre. Aucun ami, code, gain hors ligne ou achat payant.

Le joueur réclame le quotidien à la connexion, puis les quêtes terminées et paliers au retour. On compare le solde au prix de la septième place avant les achats. Le premier remplissage compte dès qu’il y a autant de créatures que de places effectivement ouvertes, avant l’achat suivant. Il place les meilleurs animaux et vend le reste du sac. Il achète au départ et à chaque retour jusqu’à épuiser les offres abordables, en prenant le moins cher entre place, amélioration de soufflerie, avion plus performant et renaissance disponible. Un nouvel avion est immédiatement équipé. Les achats sont comptés même s’ils ont lieu à la même seconde.

| Joueur | Cycle | Qualité visée | Anneaux visés | Qualité observée | Anneaux observés |
|---|---:|---:|---:|---:|---:|]])
	local bilans = {}
	for i, modele in ipairs(profils) do
		local b = jouer(modele, 82, true)
		bilans[i] = b
		print(
			string.format(
				"| %s | %d s | %.2f | %.0f %% | %.3f | %.2f %% |",
				modele.nom,
				modele.periode,
				modele.qualite,
				modele.anneaux * 100,
				b.qualite,
				b.anneaux * 100
			)
		)
	end
	print("")
	comparer(bilans)
	sensibilite()
	print("")
	print("## Collection à trois heures")
	print("")
	print(
		"| Joueur | Espèces sur 53 | Espèces géantes sur 53 | Couples espèce et finition sur 371 | Zones complètes sur 8 |"
	)
	print("|---|---:|---:|---:|---:|")
	for i, b in ipairs(bilans) do
		print(
			string.format("| %s | %d | %d | %d | %d |", profils[i].nom, b.decouvertes, b.geants, b.mutations, b.zones)
		)
	end
	print("")
	print(
		"Le comptage inclut les espèces vendues et la variante sans mutation. L’accès à la dernière zone et la complétion de l’index sont deux jalons distincts."
	)
	print("")
	print("## Argent et revenu")
	print("")
	print(
		"Relevés au départ, au premier retour, au premier retour de chaque tranche de dix minutes, à chaque renaissance juste après la remise à zéro, et en fin de parcours. Le cumul conserve les gains déjà dépensés. La tirelire est encaissée à chaque retour. La colonne Revenu/s et le délai de financement utilisent le revenu durable, hors événements."
	)
	for i, b in ipairs(bilans) do
		print("")
		print("### " .. profils[i].nom)
		print("")
		print("| Heure | Repère | Argent | Revenu/s | Cumul | Avion | Salle | Places | Renaissances |")
		print("|---|---|---:|---:|---:|---|---:|---:|---:|")
		print(table.concat(b.courbe, "\n"))
	end
	print("")
	print("## Limites à vérifier en jeu")
	print("")
	print(
		"Le quotidien de 200 permet de payer la septième place dès la connexion. Les trois premières extensions portent la capacité à neuf avant le premier remplissage du joueur moyen. À 25 s par vol, cela donne 225 s contre 150 s sans extension. La dixième place coûte 8 100 et vient après deux avions et une amélioration de soufflerie. Le premier vol exclut le chargement, le tutoriel et les hésitations. La cadence suppose que les trajets, l’éclosion, la vente et la boutique tiennent dans le cycle même à longue distance. Les chronométrer dans Studio avant de conclure sur la première minute ou les temps réels."
	)
	assert(conforme(bilans[2]), "Le parcours moyen de référence sort des cibles du § 5")
end
rapport()
