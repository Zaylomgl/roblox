--[[
	Tests du format « +1 / évolution » : ses règles chiffrées, ses îles dans les six
	thèmes, et une vraie partie jouée dans le moteur simulé (ramasser, évoluer, payer un
	portail, renaître, améliorer, gagner, revenir le lendemain).

	Le script de jeu ne lit que des positions : ici, « marcher » c'est déplacer le
	personnage. La taille du personnage (ScaleTo), les collisions et le rendu ne se
	vérifient que dans Roblox.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Moteur = require("../lib/moteur")
local analyse = require("../lib/analyse")
local assemblage = require("../../fabrique/lib/assemblage")
local config = require("../config")
local equilibrage = require("../../fabrique/lib/equilibrage")
local formats = require("../../fabrique/formats")
local formes = require("../../fabrique/formes")
local injection = require("../lib/injection")
local rbxenv = require("../lib/rbxenv")
local themes = require("../../fabrique/themes")

local M = {}

local GABARITS = "fabrique/gabarits"
local JOUR = 86400
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local FORMAT = nil
for _, format in formats do
	if format.cle == "evolution" then
		FORMAT = format
	end
end

local function theme(cle: string)
	for _, element in themes do
		if element.cle == cle then
			return element
		end
	end
	error(`thème inconnu : {cle}`)
end

local function scriptDuJeu(themeCle: string, graine: number, zones: number): string
	return assemblage.assembler({
		nom = `test-evolution-{themeCle}`,
		titre = "Jeu de test",
		format = "evolution",
		gabarit = "evolution",
		graine = graine,
		etapes = zones,
		theme = theme(themeCle),
		source = "test",
	}, GABARITS)
end

local function regles(zones: number)
	return equilibrage.charger(assemblage.reglesEvolution(zones, "volcan", GABARITS))
end

--------------------------------------------------------------------------------
-- Règles chiffrées
--------------------------------------------------------------------------------

M["règles : prix, formes et gains montent toujours ; aucune forme après le trophée"] = function(t)
	for zones = FORMAT.etapes.min, FORMAT.etapes.max do
		local R = regles(zones)
		for z = 2, zones do
			t.vrai(R.valeurOrbe(z) > R.valeurOrbe(z - 1))
			t.vrai(R.coutPassage(z) > R.coutPassage(z - 1))
		end
		t.egal(#R.SEUILS, #R.FORMES)
		for k = 2, #R.SEUILS do
			t.vrai(R.SEUILS[k] > R.SEUILS[k - 1])
			t.egal(R.forme(R.SEUILS[k]), k)
			t.egal(R.forme(R.SEUILS[k] - 1), k - 1)
		end
		t.vrai(R.SEUILS[#R.SEUILS] < R.coutPassage(zones))
		t.vrai(R.coutRenaissance(1) > R.coutRenaissance(0))
		t.vrai(R.multiplicateur(1, 0) == 2 and R.multiplicateur(0, 0) == 1)
		for cle, amelioration in R.AMELIORATIONS do
			t.vrai(R.prixAmelioration(cle, 1) > R.prixAmelioration(cle, 0))
			t.egal(R.prixAmelioration(cle, amelioration.max), nil)
		end
		t.egal(R.prixAmelioration("inconnue", 0), nil)
	end
end

M["règles : les grands nombres s'affichent en court, sans jamais arrondir vers le haut"] = function(t)
	local R = regles(6)
	t.egal(R.abreger(0), "0")
	t.egal(R.abreger(999.9), "999")
	t.egal(R.abreger(1000), "1K")
	t.egal(R.abreger(1999), "1.9K")
	t.egal(R.abreger(2_500_000), "2.5M")
	t.egal(R.abreger(1e15), "1Qa")
end

M["règles : huit formes par thème, noms tous différents"] = function(t)
	for _, element in themes do
		local noms = formes[element.cle]
		t.egal(#noms, 8)
		local vus = {}
		for _, nom in noms do
			t.faux(vus[nom])
			vus[nom] = true
		end
	end
end

M["équilibrage : de la première évolution au trophée, chaque taille acceptée tient les repères"] = function(t)
	for zones = FORMAT.etapes.min, FORMAT.etapes.max do
		for _, critere in equilibrage.juger(equilibrage.simuler(regles(zones))) do
			if not critere.ok then
				error(`{zones} zones — {critere.nom} : {critere.valeur} (attendu {critere.attendu})`)
			end
		end
	end
	-- Et la mesure sait dire non : à 10 zones, la partie est trop longue.
	local refus = 0
	for _, critere in equilibrage.juger(equilibrage.simuler(regles(10))) do
		refus += if critere.ok then 0 else 1
	end
	t.vrai(refus >= 1)
end

--------------------------------------------------------------------------------
-- Îles générées
--------------------------------------------------------------------------------

local function construirePlace(source: string, noyau: boolean?)
	local env, game = rbxenv.creer({ silencieux = true })
	luau.load(source, { debugName = "jeu-de-test", environment = env })()
	if noyau ~= false then
		injection.injecter(game, "src")
	end
	return game
end

for rang, element in themes do
	M[`jeu généré evolution × {element.cle} : construit, sans erreur, tout est atteignable`] = function(t)
		-- Le plus grand jeu accepté : s'il passe, les plus petits aussi.
		local zones = FORMAT.etapes.max
		local game = construirePlace(scriptDuJeu(element.cle, 500 + rang * 13, zones))
		local rapport = analyse.analyser(game, "test")
		for _, probleme in rapport.problemes do
			if probleme.gravite ~= "info" then
				error(`{probleme.gravite} {probleme.code} : {probleme.message}`)
			end
		end
		t.egal(rapport.accessibilite.collectiblesAccessibles, rapport.accessibilite.collectiblesTotal)
		t.egal(rapport.statistiques.spawns, 1)
		t.egal(rapport.statistiques.piecesNonAncrees, 0)
		t.vrai(rapport.statistiques.pieces < config.SEUILS.PIECES_AVERTISSEMENT)

		local map = game:GetService("Workspace").Parcours
		t.egal(#map.Etapes:GetChildren(), zones)
		t.egal(#map.Portails:GetChildren(), zones - 1)
		t.egal(#map.Barrieres:GetChildren(), zones - 1)
		local parZone = {}
		for _, objet in map.Collectibles:GetChildren() do
			local z = objet:GetAttribute("Zone")
			parZone[z] = parZone[z] or { orbes = 0, cristaux = 0 }
			local genre = if objet:GetAttribute("Cristal") then "cristaux" else "orbes"
			parZone[z][genre] += 1
		end
		for z = 1, zones do
			t.vrai(parZone[z].orbes >= 24)
			t.egal(parZone[z].cristaux, 3)
		end
	end
end

M["jeu généré evolution : même graine → mêmes îles ; autre graine → autres îles"] = function(t)
	local function empreinte(graine: number): string
		local textes = {}
		for _, objet in construirePlace(scriptDuJeu("jungle", graine, 6)).Workspace.Parcours.Collectibles:GetChildren() do
			local p = objet.CFrame.Position
			table.insert(textes, string.format("%.2f/%.2f/%.2f", p.X, p.Y, p.Z))
		end
		return table.concat(textes, " ")
	end
	local a = empreinte(31)
	t.egal(a, empreinte(31))
	t.vrai(a ~= empreinte(32))
end

M["changer de format dans Studio : les scripts de l'ancien jeu sont retirés"] = function(t)
	local env, game = rbxenv.creer({ silencieux = true })
	local function coller(source: string)
		luau.load(source, { debugName = "jeu-de-test", environment = env })()
	end
	coller(scriptDuJeu("volcan", 1, 6))
	coller(scriptDuJeu("volcan", 1, 6))
	local function compter(service, nom: string): number
		local n = 0
		for _, objet in game:GetService(service):GetDescendants() do
			n += if objet.Name == nom then 1 else 0
		end
		return n
	end
	t.egal(compter("ServerScriptService", "Parcours_Jeu"), 1)
	t.egal(compter("ReplicatedStorage", "Parcours_Regles"), 1)
	t.egal(compter("StarterPlayer", "Parcours_Interface"), 1)
	-- On colle ensuite un parcours : plus rien de l'évolution ne doit rester.
	coller(assemblage.assembler({
		nom = "test-tour",
		titre = "Jeu de test",
		format = "tour",
		gabarit = "parcours",
		graine = 1,
		etapes = 3,
		theme = theme("volcan"),
		source = "test",
	}, GABARITS))
	t.egal(compter("ServerScriptService", "Parcours_Jeu"), 1)
	t.egal(compter("ReplicatedStorage", "Parcours_Regles"), 0)
	t.egal(compter("StarterPlayer", "Parcours_Interface"), 0)
end

--------------------------------------------------------------------------------
-- Partie jouée dans le moteur simulé
--------------------------------------------------------------------------------

local ZONES = 6
local SOURCE = scriptDuJeu("volcan", 77, ZONES)
local R = regles(ZONES)

local function lancer(options: { noyau: boolean?, saboter: { string }? }?)
	local opts = options or {}
	local game = construirePlace(SOURCE, opts.noyau)
	if opts.saboter then
		local script = game:GetService("ServerScriptService").Parcours_Jeu
		local debut, fin = string.find(script.Source, opts.saboter[1], 1, true)
		assert(debut, `sabotage introuvable : {opts.saboter[1]}`)
		script.Source = string.sub(script.Source, 1, debut - 1) .. opts.saboter[2] .. string.sub(script.Source, fin + 1)
	end
	local moteur = Moteur.nouveau(game, { studio = false, debut = 20_000 * JOUR + 10 * 3600 })
	moteur:demarrerServeur()
	return moteur, game:GetService("Workspace").Parcours, game
end

local function sansErreur(moteur)
	if #moteur.erreurs > 0 then
		error("Erreurs d'exécution des scripts :\n" .. table.concat(moteur.erreurs, "\n---\n"), 2)
	end
end

local function stat(joueur, nom: string): number?
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild(nom)
	return v and v.Value
end

local function racine(joueur)
	return joueur.Character:FindFirstChild("HumanoidRootPart")
end

local function placer(moteur, joueur, position, duree: number?)
	racine(joueur).CFrame = CFrame.new(position)
	moteur:avancer(duree or 0.6)
end

-- Endroit vide de l'île `zone` (aucune orbe à portée), pour se poser sans rien ramasser.
local function coinVide(map, zone: number)
	return map.Etapes:FindFirstChild("Zone" .. zone).CFrame.Position + Vector3.new(0, 60, 0)
end

local function objet(map, zone: number, valeur: number?)
	for _, o in map.Collectibles:GetChildren() do
		if o:GetAttribute("Zone") == zone then
			if valeur and o:GetAttribute("Valeur") == valeur or not valeur and o:GetAttribute("Cristal") then
				return o
			end
		end
	end
	error("objet introuvable")
end

-- Derniers messages reçus par un joueur.
local function annonces(moteur, joueur): { [string]: any }
	local vues = {}
	for _, e in moteur.evenementsClient do
		if e.joueur == joueur and e.args[1] == "annonce" then
			vues[e.args[2]] = if e.args[3] == nil then true else e.args[3]
		end
	end
	return vues
end

local function demander(moteur, game, joueur, demande: string, valeur: any?)
	game:GetService("Players").LocalPlayer = joueur
	game:GetService("ReplicatedStorage").Evolution.VersServeur:FireServer(demande, valeur)
	moteur:avancer(0.5)
end

local function donnees(moteur, userId: number)
	return moteur.datastores.Joueurs_v1.donnees["joueur_" .. userId].donnees
end

-- Remet un joueur en jeu avec une progression choisie (écrite dans sa sauvegarde).
local function revenirAvec(moteur, joueur, changements: { [string]: any }, monnaie: number?)
	local nom, id, langue = joueur.Name, joueur.UserId, joueur.LocaleId
	moteur:retirerJoueur(joueur)
	moteur:avancer(2)
	local d = donnees(moteur, id)
	for cle, valeur in changements do
		d.jeu.evolution[cle] = valeur
	end
	d.monnaie = monnaie or d.monnaie
	local retour = moteur:ajouterJoueur(nom, id, langue)
	moteur:avancer(5)
	return retour
end

M["partie : arrivée — première forme, puissance presque nulle, interface en place"] = function(t)
	local moteur, map = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(2)
	sansErreur(moteur)
	t.egal(stat(alice, "Rebirths"), 0)
	t.egal(stat(alice, "Trophies"), 0)
	t.vrai(stat(alice, "Power") <= 1)
	local ecran = alice.PlayerGui:FindFirstChild("InterfaceEvolution")
	t.vrai(ecran ~= nil)
	t.egal(ecran.Puissance.Objectif.Text, "Marche sur les orbes pour devenir plus fort ⚡")
	t.vrai(string.find(racine(alice).Etiquette.Texte.Text, "Ember", 1, true) ~= nil)
	t.egal(map.Barrieres.Rideau1.Transparency > 0.9, false) -- portail encore fermé
end

M["partie : une orbe rapporte une fois, disparaît, revient ; une grosse vaut cinq"] = function(t)
	local moteur, map = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	placer(moteur, alice, coinVide(map, 1), 2)
	local avant = stat(alice, "Power")
	local orbe = objet(map, 1, 1)
	placer(moteur, alice, orbe.CFrame.Position, 0.3)
	placer(moteur, alice, coinVide(map, 1), 0.5)
	local gain = stat(alice, "Power") - avant
	t.vrai(gain >= 1 and gain <= 3) -- l'orbe, au plus une voisine, et le gain passif
	t.egal(orbe.Transparency, 1)
	moteur:avancer(4)
	t.vrai(orbe.Transparency < 1)
	avant = stat(alice, "Power")
	placer(moteur, alice, objet(map, 1, 5).CFrame.Position, 0.3)
	placer(moteur, alice, coinVide(map, 1), 0.5)
	t.vrai(stat(alice, "Power") - avant >= 5)
	sansErreur(moteur)
end

M["partie : un cristal entre dans la monnaie sauvegardée du joueur"] = function(t)
	local moteur, map = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	placer(moteur, alice, coinVide(map, 1), 2)
	local avant = stat(alice, "Cristaux")
	placer(moteur, alice, objet(map, 1).CFrame.Position, 0.3)
	t.egal(stat(alice, "Cristaux"), avant + R.GAIN_CRISTAL)
	moteur:retirerJoueur(alice)
	moteur:avancer(2)
	t.egal(donnees(moteur, 1).monnaie, avant + R.GAIN_CRISTAL)
	sansErreur(moteur)
end

M["partie : la première évolution change la forme, la vitesse et prévient le joueur"] = function(t)
	local moteur, map = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(2)
	alice = revenirAvec(moteur, alice, { puissance = R.SEUILS[2] - 4 })
	local humanoide = alice.Character:FindFirstChildOfClass("Humanoid")
	t.egal(humanoide.WalkSpeed, R.vitesse(1, 0))
	placer(moteur, alice, objet(map, 1, 5).CFrame.Position, 1.5)
	t.egal(annonces(moteur, alice).evolution, 2)
	t.egal(humanoide.WalkSpeed, R.vitesse(2, 0))
	t.vrai(string.find(racine(alice).Etiquette.Texte.Text, "Spark", 1, true) ~= nil)
	t.faux(racine(alice).Anchored) -- immobilisé pendant la transformation, libéré ensuite
	sansErreur(moteur)
end

local function apresPortail(map, zone: number)
	return (map.Portails:FindFirstChild("Portail" .. zone).CFrame * CFrame.new(0, 4, -8)).Position
end

M["partie : un portail repousse un joueur trop faible, s'ouvre au bon prix, et reste payé"] = function(t)
	local moteur, map = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(2)
	placer(moteur, alice, apresPortail(map, 1), 0.3)
	local local1 = map.Portails.Portail1.CFrame:PointToObjectSpace(racine(alice).CFrame.Position)
	t.vrai(local1.Z > 0) -- renvoyé du bon côté
	t.egal(annonces(moteur, alice).portailFerme, R.coutPassage(1))

	alice = revenirAvec(moteur, alice, { puissance = R.coutPassage(1) })
	placer(moteur, alice, apresPortail(map, 1), 1)
	t.vrai(map.Portails.Portail1.CFrame:PointToObjectSpace(racine(alice).CFrame.Position).Z < 0)
	t.egal(annonces(moteur, alice).nouvelleZone, 2)
	t.vrai(stat(alice, "Power") >= R.coutPassage(1)) -- le prix est un seuil, pas une dépense
	-- Sauter deux portails d'un coup ne marche pas.
	placer(moteur, alice, apresPortail(map, 3), 0.5)
	t.vrai(map.Portails.Portail2.CFrame:PointToObjectSpace(racine(alice).CFrame.Position).Z > 0)
	-- Mort puis retour : on repart de la zone 2, pas du départ.
	moteur:reapparaitre(alice)
	racine(alice).CFrame = map.Depart.CFrame * CFrame.new(0, 3, 0)
	moteur:avancer(1)
	t.vrai(map.Portails.Portail1.CFrame:PointToObjectSpace(racine(alice).CFrame.Position).Z < 0)
	sansErreur(moteur)
end

M["partie : tomber de l'île ramène à l'entrée de la zone, sans mourir ni rien perdre"] = function(t)
	local moteur, map = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(2)
	local avant = stat(alice, "Power")
	placer(moteur, alice, map.Etapes.Zone1.CFrame.Position - Vector3.new(0, 40, 0), 0.5)
	t.vrai(racine(alice).CFrame.Position.Y > map.Etapes.Zone1.CFrame.Position.Y)
	t.vrai(alice.Character:FindFirstChildOfClass("Humanoid").Health > 0)
	t.vrai(stat(alice, "Power") >= avant)
	sansErreur(moteur)
end

M["partie : renaître est refusé trop tôt, puis remet à zéro avec un multiplicateur définitif"] = function(t)
	local moteur, map, game = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(2)
	demander(moteur, game, alice, "renaitre")
	t.egal(stat(alice, "Rebirths"), 0)

	alice = revenirAvec(moteur, alice, { puissance = R.coutRenaissance(0), zone = 4 })
	local cristaux = stat(alice, "Cristaux")
	demander(moteur, game, alice, "renaitre")
	t.egal(stat(alice, "Rebirths"), 1)
	t.vrai(stat(alice, "Power") < 10)
	t.egal(stat(alice, "Cristaux"), cristaux + R.GAIN_RENAISSANCE)
	t.vrai((racine(alice).CFrame.Position - map.Depart.CFrame.Position).Magnitude < 12) -- retour au départ
	t.egal(annonces(moteur, alice).renaissance, 2)
	demander(moteur, game, alice, "renaitre") -- pas deux fois de suite
	t.egal(stat(alice, "Rebirths"), 1)
	-- Une grosse orbe vaut maintenant deux fois plus.
	placer(moteur, alice, coinVide(map, 1), 1)
	local avant = stat(alice, "Power")
	placer(moteur, alice, objet(map, 1, 5).CFrame.Position, 0.4)
	t.vrai(stat(alice, "Power") - avant >= 10)
	sansErreur(moteur)
end

M["partie : les améliorations se paient, montent d'un niveau et s'arrêtent au maximum"] = function(t)
	local moteur, _, game = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(2)
	demander(moteur, game, alice, "ameliorer", "vitesse") -- aucun cristal
	t.egal(annonces(moteur, alice).pasAssez, R.prixAmelioration("vitesse", 0))
	t.egal(alice.Character:FindFirstChildOfClass("Humanoid").WalkSpeed, R.vitesse(1, 0))

	alice = revenirAvec(moteur, alice, { puissance = R.SEUILS[3] }, 1_000_000)
	local avant = stat(alice, "Cristaux")
	demander(moteur, game, alice, "ameliorer", "vitesse")
	t.egal(stat(alice, "Cristaux"), avant - R.prixAmelioration("vitesse", 0))
	t.egal(alice.Character:FindFirstChildOfClass("Humanoid").WalkSpeed, R.vitesse(3, 1))
	for _ = 1, 20 do
		demander(moteur, game, alice, "ameliorer", "vitesse")
	end
	t.egal(alice.Character:FindFirstChildOfClass("Humanoid").WalkSpeed, R.vitesse(3, R.AMELIORATIONS.vitesse.max))
	-- Demandes absurdes d'un client modifié : ignorées.
	local reste = stat(alice, "Cristaux")
	for _, valeur in { "inconnue", 12, {}, true } do
		demander(moteur, game, alice, "ameliorer", valeur)
	end
	demander(moteur, game, alice, "donneMoiTout", 1e9)
	demander(moteur, game, alice, "ameliorer", nil)
	t.egal(stat(alice, "Cristaux"), reste)
	sansErreur(moteur)
end

M["partie : cinq demandes par seconde au plus"] = function(t)
	local moteur, _, game = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(2)
	alice = revenirAvec(moteur, alice, { puissance = 0 }, 1_000_000)
	game:GetService("Players").LocalPlayer = alice
	for _ = 1, 50 do
		game:GetService("ReplicatedStorage").Evolution.VersServeur:FireServer("ameliorer", "aimant")
	end
	moteur:avancer(0.5)
	moteur:retirerJoueur(alice)
	moteur:avancer(2)
	t.egal(donnees(moteur, 1).jeu.evolution.niveaux.aimant, 1)
end

M["partie : le trophée se gagne une fois par renaissance"] = function(t)
	local moteur, map, game = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(2)
	local arrivee = map.Arrivee.CFrame.Position
	alice = revenirAvec(moteur, alice, { puissance = R.coutPassage(ZONES) - 1e4, zone = ZONES })
	placer(moteur, alice, arrivee, 0.3)
	t.egal(stat(alice, "Trophies"), 0) -- pas encore assez fort
	alice = revenirAvec(moteur, alice, { puissance = R.coutPassage(ZONES), zone = ZONES })
	local avant = stat(alice, "Cristaux")
	placer(moteur, alice, arrivee, 2)
	t.egal(stat(alice, "Trophies"), 1)
	t.vrai(stat(alice, "Cristaux") >= avant + R.GAIN_TROPHEE)
	placer(moteur, alice, arrivee, 3)
	t.egal(stat(alice, "Trophies"), 1)
	demander(moteur, game, alice, "renaitre")
	alice = revenirAvec(moteur, alice, { puissance = R.coutPassage(ZONES), zone = ZONES })
	placer(moteur, alice, arrivee, 2)
	t.egal(stat(alice, "Trophies"), 2)
	sansErreur(moteur)
end

M["partie : la barre tournante tue sans rien faire perdre"] = function(t)
	local moteur, map = lancer()
	t.vrai(#map.Dangers:GetChildren() >= 1)
	for _, danger in map.Dangers:GetChildren() do
		if danger:GetAttribute("VitesseRotation") then
			local avant = danger.CFrame
			moteur:avancer(0.5)
			t.faux(danger.CFrame == avant)
		end
	end
	sansErreur(moteur)
end

M["partie : tout est retrouvé le lendemain, et deux joueurs ne se mélangent pas"] = function(t)
	local moteur = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	local bob = moteur:ajouterJoueur("Bob", 2)
	moteur:avancer(2)
	alice = revenirAvec(moteur, alice, { puissance = 5000, zone = 3, renaissances = 2, trophees = 1 })
	moteur:retirerJoueur(alice)
	moteur:avancer(2)
	moteur:sauter(JOUR)
	alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(5)
	t.vrai(stat(alice, "Power") >= 5000 and stat(alice, "Power") < 6000)
	t.egal(stat(alice, "Rebirths"), 2)
	t.egal(stat(alice, "Trophies"), 1)
	t.egal(stat(bob, "Rebirths"), 0)
	sansErreur(moteur)
end

M["partie : une sauvegarde abîmée ne casse pas le jeu"] = function(t)
	local moteur = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(2)
	alice = revenirAvec(
		moteur,
		alice,
		{ puissance = "beaucoup", zone = 99, renaissances = -4, niveaux = { vitesse = 1e9 }, trophees = 0 / 0 }
	)
	sansErreur(moteur)
	t.vrai(stat(alice, "Power") < 1e6)
	t.egal(stat(alice, "Rebirths"), 0)
	t.egal(
		alice.Character:FindFirstChildOfClass("Humanoid").WalkSpeed,
		R.vitesse(R.forme(stat(alice, "Power")), R.AMELIORATIONS.vitesse.max)
	)
end

M["partie : sans le noyau (script collé seul dans Studio), tout marche sans sauvegarde"] = function(t)
	local moteur, map, game = lancer({ noyau = false })
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(2)
	for _, o in map.Collectibles:GetChildren() do
		if o:GetAttribute("Zone") == 1 and o:GetAttribute("Cristal") then
			placer(moteur, alice, o.CFrame.Position, 0.4)
		end
	end
	t.vrai(stat(alice, "Crystals") >= 9)
	demander(moteur, game, alice, "ameliorer", "vitesse")
	t.vrai(stat(alice, "Power") > 0)
	sansErreur(moteur)
end

M["interface : elle suit la partie, dans la langue du joueur"] = function(t)
	local moteur, map = lancer()
	local john = moteur:ajouterJoueur("John", 3, "en-us")
	moteur:avancer(2)
	local ecran = john.PlayerGui.InterfaceEvolution
	t.egal(ecran.Puissance.Objectif.Text, "Walk into the orbs to get stronger ⚡")
	john = revenirAvec(moteur, john, { puissance = 20 })
	ecran = john.PlayerGui:FindFirstChild("InterfaceEvolution")
	t.egal(ecran.Puissance.Barre.Forme.Text, "Spark  ➜  Flame")
	john = revenirAvec(moteur, john, { puissance = R.coutPassage(1) })
	ecran = john.PlayerGui:FindFirstChild("InterfaceEvolution")
	t.egal(ecran.Puissance.Objectif.Text, "Gate open! Go to zone 2 ➜")
	t.egal(map.Barrieres.Rideau1.Transparency, 1) -- rideau effacé à l'écran
	sansErreur(moteur)
end

--------------------------------------------------------------------------------
-- Robot : marche vraiment d'orbe en orbe, à la vitesse du personnage
--------------------------------------------------------------------------------

M["robot : en marchant d'orbe en orbe, il tient au moins le rythme supposé par l'équilibrage"] = function(t)
	local moteur, map = lancer()
	local alice = moteur:ajouterJoueur("Alice", 1)
	moteur:avancer(1)
	local humanoide = alice.Character:FindFirstChildOfClass("Humanoid")
	local orbes = {}
	for _, o in map.Collectibles:GetChildren() do
		if o:GetAttribute("Zone") == 1 and o:GetAttribute("Valeur") == 1 then
			table.insert(orbes, o)
		end
	end
	local debut = moteur.horloge
	local premiereForme, ramassees = nil, 0
	local visibles = {}
	while moteur.horloge - debut < 60 do
		local position = racine(alice).CFrame.Position
		local cible, distance = nil, math.huge
		for _, o in orbes do
			local visible = o.Transparency < 1
			if visibles[o] and not visible then
				ramassees += 1
			end
			visibles[o] = visible
			local ecart = (o.CFrame.Position - position) * Vector3.new(1, 0, 1)
			if visible and ecart.Magnitude < distance then
				cible, distance = ecart, ecart.Magnitude
			end
		end
		if cible and distance > 0.1 and not racine(alice).Anchored then
			local pas = math.min(distance, humanoide.WalkSpeed * 0.1)
			racine(alice).CFrame = CFrame.new(position + cible.Unit * pas)
		end
		moteur:avancer(0.1)
		if not premiereForme and annonces(moteur, alice).evolution then
			premiereForme = moteur.horloge - debut
		end
	end
	local rythme = ramassees / 60
	if rythme < equilibrage.ORBES_PAR_SECONDE then
		error(`rythme du robot : {rythme} orbe/s, supposé : {equilibrage.ORBES_PAR_SECONDE}`)
	end
	t.vrai(premiereForme ~= nil and premiereForme <= equilibrage.CIBLES.premiereForme)
	sansErreur(moteur)
end

--------------------------------------------------------------------------------
-- Sabotages : les tests ci-dessus voient-ils vraiment les fautes ?
--------------------------------------------------------------------------------

M["sabotages evolution : les règles testées dépendent bien du code du jeu"] = function(t)
	local cas = {
		{ -- portail gratuit
			sabotage = { "if p.puissance < cout then", "if false then" },
			test = "partie : un portail repousse un joueur trop faible, s'ouvre au bon prix, et reste payé",
		},
		{ -- renaissance gratuite
			sabotage = { "p.puissance < R.coutRenaissance(p.renaissances)", "false" },
			test = "partie : renaître est refusé trop tôt, puis remet à zéro avec un multiplicateur définitif",
		},
		{ -- trophée à volonté
			sabotage = { "			p.tropheeDuCycle = true\n", "" },
			test = "partie : le trophée se gagne une fois par renaissance",
		},
		{ -- pas de filet sous les îles
			sabotage = { "- MARGE_CHUTE then", "- 1e9 then" },
			test = "partie : tomber de l'île ramène à l'entrée de la zone, sans mourir ni rien perdre",
		},
		{ -- pas d'anti-spam
			sabotage = { "< 0.2 then", "< 0 then" },
			test = "partie : cinq demandes par seconde au plus",
		},
	}
	local lancerNormal = lancer
	for _, c in cas do
		lancer = function(options)
			local opts = table.clone(options or {})
			opts.saboter = c.sabotage
			return lancerNormal(opts)
		end
		local ok = pcall(M[c.test], t)
		lancer = lancerNormal
		if ok then
			error(`le sabotage « {c.sabotage[1]} » n'a été vu par aucun test`)
		end
	end
end

M["jeu généré evolution : aucun tirage ne dépend du Random de Roblox"] = function(t)
	t.faux(string.find(SOURCE, "Random.new", 1, true))
	t.faux(string.find(SOURCE, "math.random", 1, true))
	t.vrai(fs.isFile(`{GABARITS}/evolution.server.lua`))
end

return M
