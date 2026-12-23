--[[
	Boutique d'un monde : ce qui se vend contre des Robux, selon le mode de jeu. Module pur, lu à
	la construction : mondes/lib/boutique.luau en fait la Configuration du noyau, et
	Systemes/Achats y trouve les effets à appliquer (`effet`, `fois`, `duree`).

	Règles, vérifiées par pipeline/tests/boutique.test.luau :
	- rien n'est tiré au sort contre de l'argent, et rien de payant n'augmente une chance ;
	- là où la monnaie du jeu achète une chance (canne, marteau), elle ne se vend pas en Robux : Roblox
	  range une « canne magique » payée ainsi parmi les objets aléatoires payants, interdits à une
	  partie des joueurs (create.roblox.com/docs/production/monetization/paid-random-items) ;
	- chaque texte dit en chiffres ce que l'on reçoit ;
	- aucun pack ne paie à lui seul un cycle entier du jeu (40 % au plus) ;
	- en survie (« nuits »), rien de payant n'aide à gagner : seulement du style.

	`prix` (en Robux) est un prix de départ : il ne sert qu'à créer l'article. Le jeu affiche
	toujours le prix réel lu sur Roblox, qui se change sur le Creator Hub.
]]

local B = {}

B.ELAN, B.FETE, B.SPECTACLE = 15 * 60, 10 * 60, 60 -- durées, en secondes de jeu

-- Le premier jour paie la première amélioration, le septième six fois plus.
local JOURS = { 1, 1.25, 1.5, 2, 2.5, 3, 6 }

-- Packs de monnaie : part de ce que coûte un cycle complet du jeu (voir B.cycle).
local PACKS = {
	{ cle = "PackPetit", part = 0.02, prix = 25, nom = "Bourse", nomEn = "Pouch" },
	{ cle = "PackMoyen", part = 0.1, prix = 99, nom = "Sacoche", nomEn = "Bag" },
	{ cle = "PackGrand", part = 0.4, prix = 299, nom = "Coffre", nomEn = "Chest" },
}

-- Modes où la monnaie du jeu paie une chance : par une amélioration (canne, marteau), ou parce que ce
-- qu'elle achète peut changer au hasard (une graine, dont la plante mute parfois).
local CHANCES = { mine = true, peche = true, jardin = true }

function B.vendMonnaie(mode: string): boolean
	return mode ~= "nuits" and not CHANCES[mode]
end

-- Un seul pass de confort par mode. `effet` : clé lue par ctx.achat dans le jeu.
local CONFORTS = {
	exploration = {
		cle = "SelleDeCourse",
		effet = "selle",
		fois = 1.25,
		prix = 99,
		nom = "Selle de course",
		nomEn = "Racing saddle",
		description = "Ta monture galope 25 % plus vite, pour toujours.",
		descriptionEn = "Your mount runs 25% faster, forever.",
	},
	oeufs = {
		cle = "CouveuseRoyale",
		effet = "eclosion",
		fois = 0.5,
		prix = 149,
		nom = "Couveuse royale",
		nomEn = "Royal incubator",
		description = "Tes œufs éclosent 2 fois plus vite, pour toujours.",
		descriptionEn = "Your eggs hatch 2x faster, forever.",
	},
	mine = {
		cle = "SacGeant",
		effet = "sac",
		fois = 2,
		prix = 149,
		nom = "Sac géant",
		nomEn = "Giant backpack",
		description = "Ton sac porte 2 fois plus de minerais, pour toujours.",
		descriptionEn = "Your backpack holds 2x more ores, forever.",
	},
	peche = {
		cle = "PanierGeant",
		effet = "sac",
		fois = 2,
		prix = 149,
		nom = "Panier géant",
		nomEn = "Giant basket",
		description = "Ton panier porte 2 fois plus de poissons, pour toujours.",
		descriptionEn = "Your basket holds 2x more fish, forever.",
	},
	jardin = {
		cle = "PanierGeant",
		effet = "sac",
		fois = 2,
		prix = 149,
		nom = "Panier géant",
		nomEn = "Giant basket",
		description = "Ton panier porte 2 fois plus de récoltes, pour toujours.",
		descriptionEn = "Your basket holds 2x more crops, forever.",
	},
	refuge = {
		cle = "SacGeant",
		effet = "sac",
		fois = 2,
		prix = 149,
		nom = "Sac géant",
		nomEn = "Giant backpack",
		description = "Ton sac porte 2 fois plus de provisions, pour toujours.",
		descriptionEn = "Your backpack holds 2x more snacks, forever.",
	},
	ville = {
		cle = "DoubleSalaire",
		effet = "salaire",
		fois = 2,
		prix = 149,
		nom = "Double salaire",
		nomEn = "Double salary",
		description = "Le salaire versé chaque minute est doublé, pour toujours.",
		descriptionEn = "The salary you get every minute is doubled, forever.",
	},
}

-- 15000 → « 15 000 » en français, « 15,000 » en anglais.
function B.nombre(n: number, separateur: string): string
	local s = string.format("%d", n)
	repeat
		local fait
		s, fait = string.gsub(s, "^(%d+)(%d%d%d)", `%1{separateur}%2`)
	until fait == 0
	return s
end

-- string.lower ne connaît pas les accents.
local ACCENTS = {
	["É"] = "é",
	["È"] = "è",
	["Ê"] = "ê",
	["À"] = "à",
	["Â"] = "â",
	["Î"] = "î",
	["Ô"] = "ô",
	["Œ"] = "œ",
}
function B.minuscule(s: string): string
	for grand, petit in ACCENTS do
		s = string.gsub(s, grand, petit)
	end
	return string.lower(s)
end

local function rond(n: number): number -- deux chiffres significatifs : 1234 → 1200
	local pas = 10 ^ math.max(0, math.floor(math.log10(math.max(1, n))) - 1)
	return math.floor(n / pas + 0.5) * pas
end

-- Ce que coûte un cycle complet : la renaissance, ou toutes les améliorations s'il n'y en a pas.
function B.cycle(Mode): number
	if Mode.renaissance then
		return Mode.renaissance
	end
	local total = 0
	for _, a in Mode.ameliorations do
		for n = 0, a.max - 1 do
			total += a.base * a.facteur ^ n
		end
	end
	return math.ceil(total / 1000) * 1000
end

-- Ordre de grandeur d'une récompense pour un débutant (même calcul que ctx.echelle).
function B.depart(Mode): number
	local bas = math.huge
	for _, a in Mode.ameliorations do
		bas = math.min(bas, a.base)
	end
	return math.max(Mode.gainLieu or 40, bas)
end

-- Les articles du monde : { PASSES, PRODUITS, RECOMPENSES_QUOTIDIENNES }.
function B.articles(def, Mode)
	local m = def.monnaie
	local nom, nomEn = B.minuscule(m.nom), B.minuscule(m.nomEn)
	local passes, produits = {}, {}
	if def.mode ~= "nuits" then
		table.insert(passes, {
			cle = "DoubleMonnaie",
			prix = 149,
			nom = `{m.nom} x2`,
			nomEn = `{m.nomEn} x2`,
			description = "Tout ce que tu gagnes en jouant compte double, pour toujours. Cadeau du jour non compris.",
			descriptionEn = "Everything you earn while playing counts twice, forever. Daily gift not included.",
			multiplicateurMonnaie = 2,
		})
		if CONFORTS[def.mode] then
			table.insert(passes, table.clone(CONFORTS[def.mode]))
		end
	end
	table.insert(passes, {
		cle = "Soutien",
		effet = "soutien",
		prix = 49,
		nom = "Ami du monde",
		nomEn = "World supporter",
		description = "Traînée comète, cape étoilée et cœur doré près de ton titre. Que du style.",
		descriptionEn = "Comet trail, starry cape and a golden heart by your title. Style only.",
	})
	if def.mode ~= "nuits" then
		local cycle = B.cycle(Mode)
		for _, p in if B.vendMonnaie(def.mode) then PACKS else {} do
			local montant = rond(cycle * p.part)
			table.insert(produits, {
				cle = p.cle,
				prix = p.prix,
				nom = `{p.nom} : {B.nombre(montant, " ")} {nom}`,
				nomEn = `{p.nomEn}: {B.nombre(montant, ",")} {nomEn}`,
				description = `+{B.nombre(montant, " ")} {m.icone}, tout de suite.`,
				descriptionEn = `+{B.nombre(montant, ",")} {m.icone}, right away.`,
				monnaie = montant,
			})
		end
		table.insert(produits, {
			cle = "Elan",
			effet = "elan",
			fois = 2,
			duree = B.ELAN,
			prix = 39,
			nom = `Élan : gains x2, {B.ELAN // 60} min`,
			nomEn = `Boost: 2x earnings, {B.ELAN // 60} min`,
			description = `Tes gains x2 pendant {B.ELAN // 60} minutes de jeu. Le temps s'arrête quand tu pars.`,
			descriptionEn = `2x your earnings for {B.ELAN // 60} minutes of play. The timer stops when you leave.`,
		})
	end
	table.insert(
		produits,
		if def.mode == "nuits"
			then {
				cle = "Spectacle",
				effet = "fete",
				fois = 1,
				duree = B.SPECTACLE,
				prix = 49,
				nom = "Grand feu d'artifice",
				nomEn = "Fireworks show",
				description = "Une minute de fusées que tout le serveur voit. Que du style.",
				descriptionEn = "One minute of fireworks the whole server can see. Style only.",
			}
			else {
				cle = "Fete",
				effet = "fete",
				fois = 2,
				duree = B.FETE,
				prix = 79,
				nom = "Fête pour tout le serveur",
				nomEn = "Party for the whole server",
				description = `Fusées et gains x2 pour tous les joueurs présents, {B.FETE // 60} minutes.`,
				descriptionEn = `Fireworks and 2x earnings for everyone here, {B.FETE // 60} minutes.`,
			}
	)
	local jours = {}
	for k, part in JOURS do
		jours[k] = math.floor(B.depart(Mode) * part + 0.5)
	end
	return { PASSES = passes, PRODUITS = produits, RECOMPENSES_QUOTIDIENNES = jours }
end

return B
