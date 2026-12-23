--[[
	Fiches de lancement (écrites par mondes/fiches.luau) : tout ce qu'il faut recopier sur la page Roblox d'un monde.

	Les nombres cités dans les descriptions viennent des définitions ({lieux}, {eclats}…) : une
	page ne peut donc pas annoncer ce que le jeu n'a pas. Vérifié par pipeline/tests/lancement.test.luau.
]]

local boutique = require("./boutique")
local monde = require("./monde")

local L = {}

-- Taille maximale d'une description et d'un nom de page. À revérifier sur le Creator Hub.
L.DESCRIPTION, L.NOM = 1000, 50

-- Mots que ces textes n'emploient pas : promesses invérifiables, ou vente.
L.INTERDITS = { "robux", "free", "gratuit", "http", "best", "meilleur", "n°1" }

local COMMUN = {
	en = "Play with friends for a bonus. Your progress is saved.",
	fr = "Joue avec tes amis pour un bonus. Ta progression est gardée.",
}

local PAYSAGE = {
	en = "\n\n🗺️ Discover {lieux} places\n💎 Find {eclats} hidden shards\n🐎 Ride a horse, glide, sail and take zip lines\n🏁 Race your friends\n📸 Take photos at sunrise, in the fog or under the stars",
	fr = "\n\n🗺️ Découvre {lieux} lieux\n💎 Trouve {eclats} éclats cachés\n🐎 Monte à cheval, plane, navigue, prends les tyroliennes\n🏁 Fais la course avec tes amis\n📸 Prends des photos à l'aube, dans la brume ou sous les étoiles",
}

L.PAGES = {
	dinos = {
		genre = "Simulation",
		joueurs = 8,
		pourquoi = "le monde a huit enclos : un par joueur",
		contenu = "Une mère dinosaure poursuit le joueur ; s'il est touché, il perd l'œuf et repart. Pas de sang, pas d'arme.",
		en = "Sneak into the nest. Grab the egg. RUN!\n\n🥚 Steal eggs from {nids} nests, each guarded by an angry mother\n🦖 Hatch dinosaurs that earn coins for you\n✨ Look for rare golden and rainbow dinosaurs\n🔁 Merge three of the same into a golden one\n🏇 Ride your favorite dinosaur",
		fr = "Entre dans le nid. Prends l'œuf. COURS !\n\n🥚 Vole des œufs dans {nids} nids, chacun gardé par une mère en colère\n🦖 Fais éclore des dinosaures qui gagnent des pièces pour toi\n✨ Cherche les rares dinosaures dorés et arc-en-ciel\n🔁 Réunis-en trois pareils pour en avoir un doré\n🏇 Monte ton dinosaure préféré",
	},
	mine = {
		genre = "Simulation",
		joueurs = 12,
		pourquoi = "assez de monde pour les filons à plusieurs, sans file d'attente à la forge",
		contenu = "Le joueur casse des rochers et forge des objets. Aucun combat. La qualité d'une pièce forgée est tirée au sort.",
		en = "Dig deeper. Forge better. Become a legend.\n\n⛏️ Mine {minerais} ores, from copper to blazing magmite\n🔨 Forge daggers, swords and shields. Will yours be LEGENDARY?\n👷 Hire apprentices who mine for you\n💥 Break giant veins together\n⬇️ Reach the deepest level of the mine",
		fr = "Creuse plus bas. Forge mieux. Deviens une légende.\n\n⛏️ Extrais {minerais} minerais, du cuivre à la magmite brûlante\n🔨 Forge dagues, épées et boucliers. La tienne sera-t-elle LÉGENDAIRE ?\n👷 Engage des apprentis qui minent pour toi\n💥 Cassez ensemble des filons géants\n⬇️ Atteins le fond de la mine",
	},
	peche = {
		genre = "Simulation",
		joueurs = 12,
		pourquoi = "les pontons et le monstre marin se partagent bien à une dizaine",
		contenu = "Pêche et navigation. Un monstre marin de dessin animé se combat à plusieurs, sans sang.",
		en = "Cast your line. Wait for the bite. Pull!\n\n🎣 Catch {especes} species in {eaux} different waters\n🐳 Chase the legendary ones: Coral King, Crystal Whale, Leviathan\n🐠 Show off your catches in the aquarium\n🐙 Face the sea monster together\n⛵ Sail from island to island",
		fr = "Lance ta ligne. Attends la touche. Ferre !\n\n🎣 Attrape {especes} espèces dans {eaux} eaux différentes\n🐳 Traque les légendaires : Roi Corail, Baleine de cristal, Léviathan\n🐠 Expose tes plus belles prises dans l'aquarium\n🐙 Affrontez ensemble le monstre marin\n⛵ Navigue d'île en île",
	},
	nuits = {
		genre = "Survival",
		joueurs = 8,
		pourquoi = "un petit groupe qui s'entraide ; au-delà, le feu devient trop facile à nourrir",
		contenu = "Ambiance sombre, une créature poursuit les joueurs la nuit et peut les mettre à terre. Peur légère, pas de sang, pas d'arme à feu. À déclarer dans la partie « peur » du questionnaire.",
		en = "The fire keeps the Beast away. Don't let it die.\n\n🔥 Gather wood and feed the campfire\n🌙 Survive as many nights as you can\n🏕️ Rescue {campeurs} lost campers in the forest\n🛡️ Pick a role: Lumberjack, Medic, Scout or Guard\n🔨 Build defenses and light torches",
		fr = "Le feu tient la Bête à distance. Ne le laisse pas mourir.\n\n🔥 Ramasse du bois et nourris le feu\n🌙 Survis le plus de nuits possible\n🏕️ Sauve {campeurs} campeurs perdus dans la forêt\n🛡️ Choisis un rôle : Bûcheron, Soigneur, Éclaireur ou Gardien\n🔨 Construis des défenses et plante des torches",
	},
	ville = {
		genre = "Roleplay & Avatar Sim",
		joueurs = 20,
		pourquoi = "une ville doit être vivante ; il y a 32 maisons",
		contenu = "Vie quotidienne, métiers, voitures. Un métier de police court après un voleur de dessin animé. Les joueurs peuvent se parler par le chat de Roblox.",
		en = "Your house. Your job. Your city.\n\n🏠 Pick a home, paint it and decorate it\n💼 Work {metiers} jobs: firefighter, doctor, baker, taxi driver...\n🚗 Drive your own car and choose its color\n🌳 Meet friends at the park, the shops and the beach\n🎉 Be anyone you want to be",
		fr = "Ta maison. Ton métier. Ta ville.\n\n🏠 Choisis une maison, repeins-la et décore-la\n💼 Fais {metiers} métiers : pompier, médecin, boulanger, taxi...\n🚗 Conduis ta voiture et choisis sa couleur\n🌳 Retrouve tes amis au parc, dans les boutiques et à la plage\n🎉 Sois qui tu veux",
	},
	fjord = {
		en = "Snowy peaks, deep water and a wooden church in the mist. The North is yours to explore." .. PAYSAGE.en,
		fr = "Des sommets enneigés, une eau profonde, une église en bois dans la brume. Le Nord est à toi."
			.. PAYSAGE.fr,
	},
	canyon = {
		en = "Red cliffs, stone arches and a hidden oasis under a burning sun. Saddle up." .. PAYSAGE.en,
		fr = "Des falaises rouges, des arches de pierre, une oasis cachée sous un soleil brûlant. En selle."
			.. PAYSAGE.fr,
	},
	jungle = {
		en = "A lost temple, giant trees and a turquoise lagoon. What is hiding in the green?" .. PAYSAGE.en,
		fr = "Un temple perdu, des arbres géants, un lagon turquoise. Que cache toute cette verdure ?" .. PAYSAGE.fr,
	},
	automne = {
		en = "Red and golden maples, a quiet river and an old shrine. Take a deep breath." .. PAYSAGE.en,
		fr = "Des érables rouges et or, une rivière calme, un vieux sanctuaire. Respire." .. PAYSAGE.fr,
	},
	volcan = {
		en = "Lava on one side, a glacier on the other, and black sand in between." .. PAYSAGE.en,
		fr = "De la lave d'un côté, un glacier de l'autre, et du sable noir entre les deux." .. PAYSAGE.fr,
	},
}

-- Ce qu'un mode tire au sort et donne au joueur, et le lien avec la monnaie du jeu. Les autres modes
-- ne donnent rien au hasard.
local TIRAGES = {
	oeufs = {
		"la mutation d'un animal, quand son œuf éclot",
		"La monnaie du jeu, qui s'achète aussi en Robux, fait éclore plus vite mais ne change pas ces chances",
	},
	refuge = {
		"la robe d'un animal sauvage, quand il arrive dans un pré, visible de tous avant de le nourrir",
		"La monnaie du jeu, qui s'achète aussi en Robux, aide à apprivoiser plus vite mais ne change pas ces chances",
	},
	jardin = {
		"la mutation d'une plante, pendant qu'elle pousse et quand elle mûrit",
		"La monnaie du jeu paie les graines, donc ces tirages : dans ce monde, elle ne s'achète pas en Robux",
	},
	mine = {
		"la qualité d'une pièce forgée",
		"La monnaie du jeu améliore ces chances (niveau du marteau) : dans ce monde, elle ne s'achète donc pas en Robux",
	},
	peche = {
		"l'espèce et la rareté de chaque prise",
		"La monnaie du jeu améliore ces chances (niveau de la canne) : dans ce monde, elle ne s'achète donc pas en Robux",
	},
}

-- La boutique du monde, article par article, et ce qu'il faut savoir du hasard avant de vendre.
local function vente(def): (string, string)
	local c = boutique.configuration(def)
	local lignes = { "| Article (affiché en anglais) | Type | Prix | Ce que reçoit le joueur |", "|---|---|---|---|" }
	for _, liste in { { c.PASSES, "passe, à vie" }, { c.PRODUITS, "achat répétable" } } do
		for _, a in liste[1] do
			table.insert(lignes, `| {a.nom} ({a.nomEn}) | {liste[2]} | {a.prix} R$ | {a.description} |`)
		end
	end
	local tirage = TIRAGES[def.mode]
	return table.concat(lignes, "\n"),
		if tirage
			then `**Tirage au sort** : {tirage[1]}. Aucun tirage ne se paie en Robux, et le joueur voit ses chances en %. {tirage[2]}. Lire quand même la règle de Roblox sur les [objets aléatoires payants](https://create.roblox.com/docs/production/monetization/paid-random-items) avant de répondre au questionnaire.`
			else "**Tirage au sort** : aucun. Tout ce que le joueur reçoit est annoncé d'avance."
end

-- Les badges à créer : ce qu'on recopie est en anglais, comme la page.
local function badges(def): string
	local lignes = { "| Nom | Description | Quand le joueur le reçoit |", "|---|---|---|" }
	for _, b in boutique.Contenu.badges(def.mode) do
		table.insert(lignes, `| {b.en} | {b.detailEn} | {b.icone} {b.detailFr} |`)
	end
	return table.concat(lignes, "\n")
end

local function nombres(def)
	local jeu = def.jeu or {}
	local r = { lieux = #def.lieux, eclats = def.reliques, campeurs = 4 }
	r.minerais = jeu.minerais and #jeu.minerais
	r.metiers = jeu.metiers and #jeu.metiers
	if jeu.eaux then
		r.eaux, r.especes = #jeu.eaux, 0
		for _, e in jeu.eaux do
			r.especes += #e.poissons
		end
	end
	r.cultures = jeu.cultures and #jeu.cultures
	r.nids, r.serres, r.pres = 0, 0, 0
	for _, l in def.lieux do
		r.nids += if l.genre == "nid" then 1 else 0
		r.serres += if l.genre == "serre" then 1 else 0
		r.pres += if l.genre == "pature" then 1 else 0
	end
	return r
end

-- Description complète, nombres compris. `l.paysage` : page d'un monde fabriqué, complétée comme
-- celles des mondes d'exploration.
function L.texte(l, langue: string, n: { [string]: number }): string
	local brut = l[langue] .. (if l.paysage then PAYSAGE[langue] else "")
	local s = string.gsub(brut, "{(%a+)}", function(cle)
		return tostring(assert(n[cle], `nombre inconnu « {cle} »`))
	end)
	return s .. "\n\n" .. COMMUN[langue]
end

-- Ce qui empêche de recopier cette page sur Roblox, ou nil.
function L.defaut(p): string?
	if utf8.len(p.titre) > L.NOM then
		return `nom de {utf8.len(p.titre)} caractères`
	end
	for _, langue in { "en", "fr" } do
		local texte = p[langue]
		local long = utf8.len(texte)
		if long > L.DESCRIPTION or long <= 150 then
			return `{langue} : {long} caractères`
		elseif string.find(texte, "[{}]") then
			return `{langue} : une accolade est restée`
		end
		for _, mot in L.INTERDITS do
			if string.find(string.lower(texte), "%f[%w]" .. mot .. "%f[%W]") then
				return `{langue} : mot interdit « {mot} »`
			end
		end
	end
	return if p.en == p.fr then "le même texte dans les deux langues" else nil
end

function L.page(nom)
	local def = monde.definition(nom)
	local l, n = def.page or L.PAGES[nom], nombres(def)
	local articles, tirage = vente(def)
	return {
		titre = `{def.emoji} {def.titre}`,
		en = L.texte(l, "en", n),
		fr = L.texte(l, "fr", n),
		genre = l.genre or "Adventure",
		joueurs = l.joueurs or 12,
		pourquoi = l.pourquoi or "le monde est immense : assez de monde pour se croiser, assez peu pour rester fluide",
		contenu = l.contenu or "Exploration paisible, animaux, courses amicales. Aucun combat.",
		articles = articles,
		badges = badges(def),
		tirage = tirage,
	}
end

local MODELE = [[
# {titre}

Fiche écrite par `lune run mondes/fiches`, à ne pas modifier à la main. Le déroulé complet d'une sortie est dans [`JOUR-J.md`](../../JOUR-J.md).

![Maquette de la miniature](../affiches/{nom}-miniature.jpg)

## À recopier sur la page Roblox

**Nom**

```text
{titre}
```

**Description** (anglais, langue de la page)

```text
{en}
```

**Description en français** (à ajouter dans les traductions du jeu)

```text
{fr}
```

## Réglages

| Réglage | Valeur | Pourquoi |
|---|---|---|
| Genre | {genre} | proposition, à choisir dans la liste de Roblox |
| Joueurs par serveur | {joueurs} | {pourquoi} |
| Appareils | ordinateur, téléphone, tablette | la manette est prévue mais jamais essayée : pas de console pour commencer |
| Allow Mesh / Image APIs | activé | sans lui, les arbres restent simples |
| Avatar | R15 Only (fenêtre Avatar Settings) | les capes sont placées pour lui, et accepter les avatars R6 ferait perdre le [taux U.S. 18+](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate), plus élevé |
| Audience | privé | on n'ouvre qu'après l'essai et l'accord du propriétaire |

**Questionnaire de contenu** : répondre d'après ce que le jeu contient vraiment. Ici : {contenu}

## Boutique

{articles}

Ces prix sont des propositions : ils servent à créer les articles, puis se changent sur le Creator Hub (le jeu affiche toujours le prix réel). La boutique reste cachée tant que les articles n'existent pas. Quand la page Roblox et la clé sont prêtes :

```bash
python3 pipeline/opencloud.py relier {nom} <lien de la page>
python3 pipeline/opencloud.py boutique --jeu {nom}
./mondes/verifier.sh {nom}   # reconstruit la place, boutique comprise
```

{tirage}

## Badges

Cinq, comme Roblox en offre par jour et par jeu ; au-delà, chacun coûte 100 Robux. Ils ne font rien gagner : ils se voient sur le profil des joueurs. Sur le Creator Hub, page du jeu, **Badges**, créer ceux-ci en recopiant le nom exact :

{badges}

Images prêtes à envoyer (512 × 512), écrites dans `build/badges/` :

```bash
node mondes/apercu/badges.mjs {nom}
```

Puis relier les badges au jeu, d'après leur nom, et reconstruire la place :

```bash
python3 pipeline/opencloud.py badges --jeu {nom}
./mondes/verifier.sh {nom}
```

Sans badge créé, le jeu marche pareil : il n'en parle pas.

## Images

| Fichier | Taille | |
|---|---|---|
| [Icône](../affiches/{nom}-icone.png) | 512 × 512 | maquette |
| [Miniature](../affiches/{nom}-miniature.jpg) | 1920 × 1080 | maquette |

Ces images sont dessinées **hors de Roblox**. Elles montrent le cadrage à refaire : la page doit montrer le vrai jeu.

## Avant d'ouvrir au public

- [ ] Le monde a été joué dix minutes dans Roblox Studio, sans ligne rouge dans la fenêtre Output
- [ ] Il a été essayé sur un téléphone
- [ ] Deux ou trois personnes l'ont compris sans explication (Studio, menu File, Invite early testers : jusqu'à 10 amis, sans ouvrir au public)
- [ ] L'icône et la miniature sont des photos du vrai jeu
- [ ] Le questionnaire de contenu est rempli
- [ ] Un achat a été essayé dans Roblox Studio, en commençant par l'article le moins cher
- [ ] Le propriétaire a donné son accord
]]

function L.fiche(nom)
	local p = L.page(nom)
	p.nom = nom
	return (string.gsub(MODELE, "{(%a+)}", function(cle)
		return tostring(assert(p[cle], cle))
	end))
end

return L
