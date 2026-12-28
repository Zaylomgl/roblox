--!strict
-- Référentiel immuable. Les listes fixent aussi l'ordre des tirages sur toutes les machines.
local Catalogue = {}

Catalogue.RARETES = {
	{ id = "commun", nom = "Common", couleur = { 208, 221, 233 }, rang = 1 },
	{ id = "peu_commun", nom = "Uncommon", couleur = { 101, 226, 137 }, rang = 2 },
	{ id = "rare", nom = "Rare", couleur = { 81, 165, 255 }, rang = 3 },
	{ id = "epique", nom = "Epic", couleur = { 187, 107, 255 }, rang = 4 },
	{ id = "legendaire", nom = "Legendary", couleur = { 255, 190, 49 }, rang = 5 },
	{ id = "mythique", nom = "Mythic", couleur = { 255, 79, 137 }, rang = 6 },
	{ id = "secret", nom = "Secret", couleur = { 91, 255, 247 }, rang = 7 },
}
Catalogue.ZONES = {
	{ id = "prairie", nom = "Sunny Meadow", debut = 0, fin = 150, rang = 1 },
	{ id = "foret", nom = "Whisper Forest", debut = 150, fin = 400, rang = 2 },
	{ id = "lagon", nom = "Coral Lagoon", debut = 400, fin = 800, rang = 3 },
	{ id = "canyon", nom = "Dusty Canyon", debut = 800, fin = 1400, rang = 4 },
	{ id = "glacier", nom = "Frost Peaks", debut = 1400, fin = 2200, rang = 5 },
	{ id = "volcan", nom = "Ember Volcano", debut = 2200, fin = 3200, rang = 6 },
	{ id = "nuages", nom = "Cloud Kingdom", debut = 3200, fin = 4500, rang = 7 },
	{ id = "espace", nom = "Starfall", debut = 4500, fin = 6000, rang = 8 },
}
export type Zone = { id: string, nom: string, debut: number, fin: number, rang: number }
function Catalogue.zoneDe(distance: number): Zone?
	if type(distance) ~= "number" or not (distance > -math.huge and distance < math.huge) then
		return nil
	end
	for i = #Catalogue.ZONES, 2, -1 do
		if distance >= Catalogue.ZONES[i].debut then
			return Catalogue.ZONES[i]
		end
	end
	return Catalogue.ZONES[1]
end

Catalogue.ESPECES = {}
local parZone = {}
local function espece(id: string, nom: string, zone: string, rang: number, revenu: number, poids: number)
	local fiche =
		{ id = id, nom = nom, zone = zone, rarete = Catalogue.RARETES[rang].id, revenu = revenu, poids = poids }
	Catalogue.ESPECES[id] = fiche
	return fiche
end

-- Les deux communs ont le même poids. Les six premières fiches complètent l'index local.
local function peupler(numero: number, base: number, liste: { { string } })
	local zone = Catalogue.ZONES[numero].id
	local rangs = { 1, 1, 2, 3, 4, if numero >= 7 then 6 else 5 }
	local coefficients = { 1, 1, 1.2, 1.5, 2, 3 }
	local poids = { 34000, 34000, 20000, 9000, 2500, 500 }
	local locales = {}
	for i, paire in ipairs(liste) do
		locales[i] = espece(paire[1], paire[2], zone, rangs[i], math.round(base * coefficients[i]), poids[i])
	end
	parZone[zone] = locales
end
peupler(1, 10, {
	{ "lapin", "Bunny" },
	{ "poussin", "Chick" },
	{ "mouton", "Sheep" },
	{ "cochon", "Piglet" },
	{ "renard", "Fox" },
	{ "kirin_fleuri", "Sunbloom Kirin" },
})
peupler(2, 16, {
	{ "ecureuil", "Squirrel" },
	{ "herisson", "Hedgehog" },
	{ "hibou", "Owl" },
	{ "cerf", "Deer" },
	{ "ours", "Bear" },
	{ "gardien_mousse", "Ancient Moss Guardian" },
})
peupler(3, 24, {
	{ "crabe", "Crab" },
	{ "tortue", "Turtle" },
	{ "pelican", "Pelican" },
	{ "dauphin", "Dolphin" },
	{ "requin", "Shark" },
	{ "leviathan_corail", "Coral Leviathan" },
})
peupler(4, 36, {
	{ "lezard", "Lizard" },
	{ "suricate", "Meerkat" },
	{ "chameau", "Camel" },
	{ "scorpion", "Scorpion" },
	{ "condor", "Condor" },
	{ "sphinx", "Sand Sphinx" },
})
peupler(5, 54, {
	{ "pingouin", "Penguin" },
	{ "phoque", "Seal" },
	{ "renard_polaire", "Arctic Fox" },
	{ "morse", "Walrus" },
	{ "yeti", "Yeti" },
	{ "mammouth_aurore", "Aurora Mammoth" },
})
peupler(6, 81, {
	{ "salamandre", "Salamander" },
	{ "chauve_souris", "Ember Bat" },
	{ "tatou", "Magma Armadillo" },
	{ "lynx_braise", "Cinder Lynx" },
	{ "golem", "Lava Golem" },
	{ "dragon", "Dragon" },
})
peupler(7, 120, {
	{ "colombe", "Dove" },
	{ "mouton_nuage", "Cloud Sheep" },
	{ "pegase", "Pegasus" },
	{ "griffon", "Griffin" },
	{ "baleine_ciel", "Sky Whale" },
	{ "dragon_foudre", "Storm Dragon" },
})
peupler(8, 180, {
	{ "lapin_lune", "Moon Bunny" },
	{ "meduse", "Cosmic Jelly" },
	{ "renard_comete", "Comet Fox" },
	{ "ours_etoile", "Star Bear" },
	{ "baleine_galaxie", "Galaxy Whale" },
	{ "dragon_celeste", "Celestial Dragon" },
})
table.insert(parZone.volcan, espece("phenix_solaire", "Sunfire Phoenix", "volcan", 6, 405, 50))
table.insert(parZone.nuages, espece("roc_tempete", "Tempest Roc", "nuages", 5, 300, 500))
local paon = espece("paon_eclipse", "Eclipse Peacock", "espace", 7, 1500, 2)
local grue = espece("grue_origami", "Origami Crane", "toutes", 7, 250, 10)
local dragon = espece("dragon_papier", "Golden Paper Dragon", "volcan", 7, 1000, 5)
for i, zone in ipairs(Catalogue.ZONES) do
	local liste = parZone[zone.id]
	table.insert(liste, grue)
	if i >= 6 then
		table.insert(liste, dragon)
	end
	if zone.id == paon.zone then
		table.insert(liste, paon)
	end
	table.freeze(liste)
end
function Catalogue.especesDe(zoneId: string)
	return parZone[zoneId]
end

Catalogue.ORDRE_TAILLES = { "mini", "normal", "grand", "geant" }
Catalogue.TAILLES = {
	mini = { id = "mini", nom = "Mini", echelle = 0.7, multiplicateur = 0.9, chance = 0.1 },
	normal = { id = "normal", nom = "Normal", echelle = 1, multiplicateur = 1, chance = 0.82 },
	grand = { id = "grand", nom = "Large", echelle = 1.35, multiplicateur = 1.4, chance = 0.075 },
	geant = { id = "geant", nom = "Giant", echelle = 1.8, multiplicateur = 2.5, chance = 0.005 },
}
Catalogue.ORDRE_MUTATIONS = { "aucune", "a_pois", "vichy", "gaufree", "doree", "arc_en_ciel", "origami" }
Catalogue.MUTATIONS = {
	aucune = { id = "aucune", nom = "None", multiplicateur = 1, chance = 0.75, couleur = { 255, 255, 255 } },
	a_pois = { id = "a_pois", nom = "Speckled", multiplicateur = 1.05, chance = 0.10, couleur = { 255, 199, 144 } },
	vichy = { id = "vichy", nom = "Gingham", multiplicateur = 1.10, chance = 0.07, couleur = { 238, 153, 174 } },
	gaufree = { id = "gaufree", nom = "Embossed", multiplicateur = 1.20, chance = 0.03, couleur = { 236, 218, 179 } },
	doree = { id = "doree", nom = "Golden", multiplicateur = 1.6, chance = 0.04, couleur = { 255, 207, 65 } },
	arc_en_ciel = {
		id = "arc_en_ciel",
		nom = "Rainbow",
		multiplicateur = 2.5,
		chance = 0.009,
		couleur = { 98, 240, 255 },
	},
	origami = { id = "origami", nom = "Origami", multiplicateur = 4, chance = 0.001, couleur = { 255, 173, 201 } },
}

Catalogue.AVIONS = {}
Catalogue.AVION_PAR_ID = {}
local function avion(id: string, nom: string, prix: number, portee: number, chance: number, minimum: number?)
	local fiche =
		{ id = id, nom = nom, prix = prix, portee = portee, chance = chance, renaissancesRequises = minimum or 0 }
	table.insert(Catalogue.AVIONS, fiche)
	Catalogue.AVION_PAR_ID[id] = fiche
end
avion("fleche", "Paper Dart", 0, 82, 1)
avion("cahier", "Notebook Glider", 6200, 116, 1.1)
avion("journal", "Newsprint Wing", 7500, 185, 1.2)
avion("carton", "Cardboard Cruiser", 15000, 215, 1.3)
avion("origami", "Origami Swift", 18000, 405, 1.4)
avion("balsa", "Balsa Wing", 55000, 425, 1.5)
avion("cerf_volant", "Kite Wing", 105000, 750, 1.6)
avion("alu", "Foil Falcon", 175000, 1020, 1.7)
avion("carbone", "Carbon Arrow", 260000, 1350, 1.8)
avion("reacteur", "Jet Paper", 400000, 1850, 2)
avion("stellaire", "Star Glider", 580000, 2370, 2.2)
avion("legende", "Golden Legend", 850000, 3550, 2.5, 1)

Catalogue.SALLE = { { prix = 0, gainParSeconde = 1 } }
for n = 1, 43 do
	Catalogue.SALLE[n + 1] =
		{ prix = math.round(8000 * 1.135 ^ math.min(n - 1, 17) * 1.10 ^ math.max(0, n - 18)), gainParSeconde = 1 + n }
end
-- n désigne le nombre de places APRÈS achat.
-- La dixième place passe après les deux premiers avions et le premier niveau payant de la salle.
local premiers = { 100, 400, 1600, 8100 }
Catalogue.EMPLACEMENTS = {
	depart = 6,
	max = 30,
	prix = function(n: number): number?
		if n < 7 or n > 30 or n % 1 ~= 0 then
			return nil
		end
		return premiers[n - 6] or math.round(11000 * 1.19 ^ (n - 11))
	end,
}
Catalogue.SAC_MAX = 40
Catalogue.HORS_LIGNE_HEURES_MAX = 8
Catalogue.ARGENT_MAX = 4e15
Catalogue.PUISSANCE_MAX = 1000000
Catalogue.PASS = { x2Cash = 0, VIP = 0, autoThrow = 0 }
Catalogue.NOMS_PASS = { x2Cash = "x2 Cash", VIP = "VIP", autoThrow = "Auto Throw" }
export type Evenement = {
	nom: string,
	chance: number,
	distance: number?,
	chanceAvion: number?,
	revenu: number?,
	mutations: { [string]: number }?,
	tailles: { [string]: number }?,
}
local evenementsParId: { [string]: Evenement } = {
	tailwind = { nom = "Tailwind", chance = 0.30, distance = 1.5 },
	lucky_skies = { nom = "Lucky Skies", chance = 0.25, chanceAvion = 2 },
	coin_shower = { nom = "Coin Shower", chance = 0.18, revenu = 1.25 },
	pattern_parade = {
		nom = "Pattern Parade",
		chance = 0.12,
		mutations = { aucune = 0.55, a_pois = 0.20, vichy = 0.14, gaufree = 0.06 },
	},
	giant_breeze = { nom = "Giant Breeze", chance = 0.08, tailles = { normal = 0.725, grand = 0.15, geant = 0.025 } },
	golden_hour = { nom = "Golden Hour", chance = 0.05, revenu = 1.75, mutations = { aucune = 0.71, doree = 0.08 } },
	celestial_eclipse = { nom = "Celestial Eclipse", chance = 0.02, revenu = 3, chanceAvion = 3 },
}
Catalogue.EVENEMENTS = {
	intervalle = 600,
	duree = 60,
	ordre = {
		"tailwind",
		"lucky_skies",
		"coin_shower",
		"pattern_parade",
		"giant_breeze",
		"golden_hour",
		"celestial_eclipse",
	},
	parId = evenementsParId,
}
Catalogue.QUOTIDIEN = {
	{ type = "argent", montant = 200 },
	{ type = "chance", vols = 5 },
	{ type = "argent", montant = 2500 },
	{ type = "creature", taille = "grand" },
	{ type = "chance", vols = 10 },
	{ type = "argent", montant = 10000 },
	{ type = "creature", mutation = "doree" },
}
Catalogue.PALIERS_TEMPS = {
	{ secondes = 300, type = "argent", montant = 500 },
	{ secondes = 600, type = "chance", vols = 5 },
	{ secondes = 1200, type = "creature", taille = "geant" },
	{ secondes = 1800, type = "argent", montant = 5000 },
}
Catalogue.QUETES = {
	{ id = "envol", texte = "Launch 12 planes", type = "lancers", cible = 12, recompense = 500 },
	{ id = "voyage", texte = "Fly 5000 studs in total", type = "distance", cible = 5000, recompense = 1000 },
	{ id = "precision", texte = "Make 3 perfect launches", type = "perfects", cible = 3, recompense = 1500 },
	{ id = "collection", texte = "Hatch 4 distinct species", type = "especes", cible = 4, recompense = 500 },
	{ id = "fortune", texte = "Earn 10000 cash", type = "argent", cible = 10000, recompense = 800 },
	{ id = "pilote", texte = "Launch 40 planes", type = "lancers", cible = 40, recompense = 2500 },
}
Catalogue.QUETE_PAR_ID = {}
for _, modele in ipairs(Catalogue.QUETES) do
	Catalogue.QUETE_PAR_ID[modele.id] = modele
end
Catalogue.CODES = { PAPER = { type = "chance", vols = 3 } }

local function figer(t)
	if table.isfrozen(t) then
		return
	end
	for _, v in pairs(t) do
		if type(v) == "table" then
			figer(v)
		end
	end
	table.freeze(t)
end
figer(Catalogue)
return Catalogue
