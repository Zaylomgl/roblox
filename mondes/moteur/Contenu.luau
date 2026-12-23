--[[
	Textes et objectifs communs aux dix mondes : premiers pas, missions du jour, succès, titres.
	Module PUR. Chaque objectif compte un « fait » signalé par le serveur (ctx.signaler).
]]

local C = {}

-- Expérience donnée par fait accompli.
C.XP = {
	lieu = 60,
	eclat = 20,
	amelioration = 25,
	course = 60,
	tresor = 80,
	habitant = 25,
	service = 70,
	evenement = 50,
	objectif = 60,
	animal = 12,
	grotte = 70,
	sommet = 80,
	perle = 30,
	feufollet = 40,
	plante = 3,
	plat = 25,
	photo = 40,
	chant = 50,
	chapitre = 120,
	tyrolienne = 15,
	repos = 5,
	mission = 60,
	poisson = 10,
	rare = 40,
	concours = 80,
	casier = 8,
	minerai = 4,
	forge = 12,
	chef = 60,
	commande = 70,
	oeuf = 20,
	fusion = 60,
	apprenti = 1,
	vitrine = 30,
	monstre = 60,
	torche = 10,
	dore = 80,
	mutation = 50,
	larcin = 40,
	buche = 4,
	feu = 6,
	campeur = 60,
	coffre = 20,
	nuit = 80,
	construction = 40,
	travail = 25,
	decor = 50,
	renaissance = 400,
	eclatjour = 25,
	critique = 1,
	vif = 8,
	camp = 60,
	sauvetage = 50,
	merci = 5,
	guide = 1,
	lanterne = 40,
}

-- Expérience totale nécessaire pour atteindre le niveau n.
function C.seuil(n: number): number
	return math.floor(70 * (n - 1) ^ 1.7)
end

function C.niveau(xp: number): number
	local n = 1
	while xp >= C.seuil(n + 1) and n < 200 do
		n += 1
	end
	return n
end

-- Titres : débloqués par le niveau. Le joueur choisit celui qu'il porte.
C.TITRES = {
	{ niveau = 1, fr = "Nouveau venu", en = "Newcomer", couleur = { 190, 196, 206 } },
	{ niveau = 3, fr = "Marcheur", en = "Walker", couleur = { 150, 206, 150 } },
	{ niveau = 6, fr = "Éclaireur", en = "Scout", couleur = { 120, 190, 240 } },
	{ niveau = 10, fr = "Aventurier", en = "Adventurer", couleur = { 90, 160, 255 } },
	{ niveau = 15, fr = "Guide", en = "Trailblazer", couleur = { 176, 130, 255 } },
	{ niveau = 22, fr = "Héros local", en = "Local Hero", couleur = { 255, 150, 210 } },
	{ niveau = 30, fr = "Maître", en = "Master", couleur = { 255, 180, 80 } },
	{ niveau = 45, fr = "Légende", en = "Legend", couleur = { 255, 214, 90 } },
}

-- { fait, quantité, fr, en } ; « %d » reçoit la quantité.
local COMMUNES = {
	{ "marche", 2500, "Parcours %d mètres", "Travel %d meters" },
	{ "tresor", 1, "Déterre %d trésor", "Dig up %d treasure" },
	{ "course", 1, "Termine %d course", "Finish %d race" },
	{ "habitant", 3, "Parle à %d habitants", "Talk to %d villagers" },
	{ "service", 1, "Rends %d service à un habitant", "Help %d villager" },
	{ "evenement", 1, "Participe à %d événement", "Join %d event" },
	{ "amelioration", 2, "Achète %d améliorations", "Buy %d upgrades" },
	{ "plante", 6, "Cueille %d plantes", "Pick %d plants" },
	{ "plat", 1, "Cuisine %d plat près d'un feu", "Cook %d dish by a fire" },
	{ "repos", 1, "Repose-toi %d fois près d'un feu", "Rest by a fire %d time" },
}

local PAR_MODE = {
	exploration = {
		missions = {
			{ "galop", 2000, "Parcours %d mètres à cheval", "Ride %d meters on horseback" },
			{ "vol", 40, "Plane pendant %d secondes", "Glide for %d seconds" },
			{ "animal", 3, "Observe %d animaux", "Watch %d animals" },
			{ "tresor", 3, "Déterre %d trésors", "Dig up %d treasures" },
			{ "course", 2, "Termine %d courses", "Finish %d races" },
		},
		guide = {
			{ "marche", 60, "Marche un peu sur le sentier", "Walk along the trail" },
			{ "habitant", 1, "Parle à un habitant (point d'exclamation)", "Talk to a villager (exclamation mark)" },
			{ "galop", 80, "Monte à cheval avec le bouton 🐎", "Ride your horse with the 🐎 button" },
			{ "lieu", 2, "Suis le repère doré jusqu'au prochain lieu", "Follow the golden marker to the next place" },
			{ "amelioration", 1, "Achète une amélioration ⬆️", "Buy an upgrade ⬆️" },
		},
		succes = {
			{ "vol", { 60, 600, 3600 }, "Comme un oiseau", "Like a Bird", "Planer %d secondes", "Glide %d seconds" },
			{
				"galop",
				{ 5000, 40000, 200000 },
				"Au galop",
				"Gallop",
				"%d mètres à cheval",
				"%d meters on horseback",
			},
			{ "animal", { 5, 40, 200 }, "Naturaliste", "Naturalist", "Observer %d animaux", "Watch %d animals" },
		},
	},
	peche = {
		missions = {
			{ "poisson", 12, "Pêche %d poissons", "Catch %d fish" },
			{ "rare", 1, "Pêche %d poisson épique ou mieux", "Catch %d epic fish or better" },
			{ "concours", 1, "Participe à %d concours de pêche", "Join %d fishing contest" },
			{ "casier", 5, "Relève %d prises dans tes casiers", "Collect %d catches from your traps" },
		},
		guide = {
			{ "marche", 30, "Avance vers le ponton", "Walk to the pier" },
			{ "poisson", 1, "Lance ta ligne, touche dans le vert", "Cast your line, tap in the green" },
			{ "poisson", 4, "Pêche encore trois poissons", "Catch three more fish" },
			{ "vente", 1, "Vends-les au marchand 🐚", "Sell them to the merchant 🐚" },
			{ "amelioration", 1, "Achète une amélioration ⬆️", "Buy an upgrade ⬆️" },
		},
		succes = {
			{ "poisson", { 25, 300, 2000 }, "Pêcheur", "Angler", "Pêcher %d poissons", "Catch %d fish" },
			{ "rare", { 1, 20, 150 }, "La perle rare", "Rare Pearl", "%d poissons épiques", "%d epic fish" },
			{ "concours", { 1, 10, 50 }, "Compétiteur", "Competitor", "%d concours", "%d contests" },
			{ "casier", { 10, 150, 1000 }, "Patient", "Patient One", "%d prises en casier", "%d trap catches" },
		},
	},
	mine = {
		missions = {
			{ "minerai", 25, "Extrais %d minerais", "Mine %d ores" },
			{ "forge", 6, "Forge %d pièces", "Forge %d items" },
			{ "commande", 1, "Livre %d commande", "Deliver %d order" },
			{ "chef", 1, "Forge %d pièce héroïque ou mieux", "Forge %d heroic item or better" },
		},
		guide = {
			{ "minerai", 1, "Suis le sentier et pioche du cuivre", "Follow the trail and mine copper" },
			{ "minerai", 4, "Rassemble quatre minerais", "Gather four ores" },
			{ "forge", 1, "Forge une pièce à l'enclume 🔨", "Forge an item at the anvil 🔨" },
			{ "vente", 1, "Vends au marchand 💰", "Sell to the merchant 💰" },
			{ "amelioration", 1, "Améliore ta pioche ⬆️", "Upgrade your pickaxe ⬆️" },
		},
		succes = {
			{ "minerai", { 50, 800, 6000 }, "Mineur", "Miner", "Extraire %d minerais", "Mine %d ores" },
			{ "forge", { 10, 150, 1200 }, "Forgeron", "Blacksmith", "Forger %d pièces", "Forge %d items" },
			{ "chef", { 1, 15, 100 }, "Chef-d'œuvre", "Masterpiece", "%d pièces héroïques", "%d heroic items" },
			{ "commande", { 2, 25, 150 }, "Fournisseur", "Supplier", "Livrer %d commandes", "Deliver %d orders" },
		},
	},
	oeufs = {
		missions = {
			{ "oeuf", 4, "Rapporte %d œufs", "Bring back %d eggs" },
			{ "mutation", 1, "Obtiens %d mutation à l'éclosion", "Hatch %d mutation" },
			{ "larcin", 1, "Chipe %d fois dans un autre enclos", "Swipe %d from another pen" },
			{ "dore", 1, "Rapporte %d œuf doré", "Bring back %d golden egg" },
		},
		guide = {
			{ "marche", 40, "Passe sous l'arche", "Go through the arch" },
			{ "oeuf", 1, "Vole un œuf et rentre vite 🥚", "Steal an egg and hurry home 🥚" },
			{ "amelioration", 1, "Achète de la vitesse ⬆️", "Buy some speed ⬆️" },
			{ "oeuf", 3, "Rapporte deux autres œufs", "Bring back two more eggs" },
			{ "amelioration", 3, "Achète deux autres améliorations", "Buy two more upgrades" },
		},
		succes = {
			{ "oeuf", { 10, 120, 1000 }, "Dénicheur", "Egg Hunter", "Rapporter %d œufs", "Bring back %d eggs" },
			{ "dore", { 1, 10, 60 }, "Fièvre de l'or", "Gold Fever", "%d œufs dorés", "%d golden eggs" },
			{ "mutation", { 1, 15, 100 }, "Généticien", "Geneticist", "%d mutants", "%d mutants" },
			{ "larcin", { 1, 15, 100 }, "Main leste", "Light Fingers", "%d larcins réussis", "%d successful raids" },
		},
	},
	jardin = {
		missions = {
			{ "recolte", 12, "Récolte %d plantes", "Harvest %d plants" },
			{ "mutation", 1, "Récolte %d plante mutée", "Harvest %d mutated plant" },
			{ "semis", 15, "Sème %d graines", "Plant %d seeds" },
			{ "vente", 3, "Vends %d paniers au marché", "Sell %d baskets at the market" },
		},
		guide = {
			{ "semis", 1, "Sème ta première graine 🌱", "Plant your first seed 🌱" },
			{ "semis", 4, "Remplis tes quatre carrés", "Fill your four beds" },
			{ "recolte", 1, "Récolte quand c'est mûr 🌻", "Harvest when it's ripe 🌻" },
			{ "vente", 1, "Vends au marché, au milieu de l'allée 🧺", "Sell at the market in the middle 🧺" },
			{ "amelioration", 1, "Achète une amélioration ⬆️", "Buy an upgrade ⬆️" },
		},
		succes = {
			{ "recolte", { 30, 500, 5000 }, "Jardinier", "Gardener", "Récolter %d plantes", "Harvest %d plants" },
			{ "mutation", { 1, 25, 250 }, "Botaniste", "Botanist", "%d plantes mutées", "%d mutated plants" },
			{ "graine", { 1, 2, 4 }, "Chasseur de graines", "Seed Hunter", "%d serres trouvées", "%d greenhouses" },
			{ "entraide", { 5, 60, 500 }, "Bon voisin", "Good Neighbor", "Arroser %d fois", "Water %d times" },
		},
	},
	refuge = {
		missions = {
			{ "apprivoise", 3, "Apprivoise %d animaux", "Tame %d animals" },
			{ "repas", 60, "Lance %d repas", "Throw %d snacks" },
			{ "mutation", 1, "Ramène %d animal à la robe rare", "Bring home %d animal with a rare coat" },
			{ "entraide", 2, "Aide %d fois un autre joueur", "Help another player %d times" },
		},
		guide = {
			{ "marche", 40, "Passe sous l'arche", "Go through the arch" },
			{ "repas", 1, "Lance à manger à un animal 🍎", "Throw a snack to an animal 🍎" },
			{ "apprivoise", 1, "Ramène-le dans ton refuge 🏡", "Lead it to your shelter 🏡" },
			{ "repas", 20, "Nourris-le chez toi : il grandit", "Feed it at home: it grows" },
			{ "amelioration", 1, "Achète une amélioration ⬆️", "Buy an upgrade ⬆️" },
		},
		succes = {
			{
				"apprivoise",
				{ 5, 60, 500 },
				"Ami des bêtes",
				"Animal Friend",
				"Apprivoiser %d animaux",
				"Tame %d animals",
			},
			{ "repas", { 100, 2000, 20000 }, "Bonne table", "Good Cook", "Lancer %d repas", "Throw %d snacks" },
			{ "grand", { 1, 10, 60 }, "Éleveur de géants", "Giant Raiser", "%d animaux géants", "%d giant animals" },
			{ "mutation", { 1, 15, 100 }, "Œil de lynx", "Sharp Eye", "%d robes rares", "%d rare coats" },
		},
	},
	nuits = {
		missions = {
			{ "buche", 15, "Ramasse %d bûches", "Collect %d logs" },
			{ "nuit", 2, "Survis à %d nuits", "Survive %d nights" },
			{ "campeur", 1, "Sauve %d campeur", "Rescue %d camper" },
			{ "coffre", 2, "Ouvre %d coffres", "Open %d chests" },
			{ "construction", 1, "Bâtis %d défense", "Build %d defense" },
		},
		guide = {
			{ "buche", 1, "Ramasse une bûche 🌲", "Pick up a log 🌲" },
			{ "feu", 1, "Nourris le feu 🔥", "Feed the fire 🔥" },
			{ "buche", 5, "Remplis ton sac de bûches", "Fill your backpack with logs" },
			{ "amelioration", 1, "Achète une amélioration ⬆️", "Buy an upgrade ⬆️" },
			{ "nuit", 1, "Reste au feu toute la nuit 🌙", "Stay by the fire all night 🌙" },
		},
		succes = {
			{ "nuit", { 3, 25, 99 }, "Survivant", "Survivor", "Survivre à %d nuits", "Survive %d nights" },
			{ "buche", { 40, 500, 4000 }, "Bûcheron", "Lumberjack", "Ramasser %d bûches", "Collect %d logs" },
			{ "campeur", { 2, 20, 120 }, "Sauveteur", "Rescuer", "Sauver %d campeurs", "Rescue %d campers" },
			{ "construction", { 1, 12, 80 }, "Bâtisseur", "Builder", "Bâtir %d défenses", "Build %d defenses" },
		},
	},
	ville = {
		missions = {
			{ "travail", 5, "Termine %d missions de métier", "Finish %d job tasks" },
			{ "decor", 1, "Améliore ta maison %d fois", "Improve your house %d time" },
			{ "galop", 3000, "Roule %d mètres en voiture", "Drive %d meters" },
			{ "salaire", 5, "Reçois %d salaires", "Receive %d paychecks" },
		},
		guide = {
			{ "maison", 1, "Choisis une maison 🏠", "Pick a house 🏠" },
			{ "embauche", 1, "Trouve un métier 💼", "Get a job 💼" },
			{ "galop", 60, "Prends ta voiture 🚗", "Take your car 🚗" },
			{ "travail", 1, "Termine une mission ✅", "Finish a task ✅" },
			{ "decor", 1, "Améliore ta maison 🌷", "Improve your house 🌷" },
		},
		succes = {
			{ "travail", { 10, 150, 1200 }, "Bosseur", "Hard Worker", "%d missions finies", "%d tasks done" },
			{ "decor", { 1, 5, 8 }, "Décorateur", "Decorator", "%d ajouts à la maison", "%d house additions" },
			{ "galop", { 5000, 60000, 300000 }, "Pilote", "Driver", "%d mètres en voiture", "%d meters driven" },
			{ "salaire", { 10, 120, 900 }, "Régulier", "Steady", "%d salaires", "%d paychecks" },
		},
	},
}

local SUCCES = {
	{ "marche", { 3000, 40000, 250000 }, "Bon marcheur", "Good Walker", "Parcourir %d mètres", "Travel %d meters" },
	{ "lieu", { 3, 6, 10 }, "Curieux", "Curious", "Découvrir %d lieux", "Discover %d places" },
	{ "eclat", { 5, 15, 30 }, "Chasseur d'éclats", "Shard Hunter", "Trouver %d éclats", "Find %d shards" },
	{
		"tresor",
		{ 1, 12, 80 },
		"Chasseur de trésors",
		"Treasure Hunter",
		"Déterrer %d trésors",
		"Dig up %d treasures",
	},
	{ "course", { 1, 15, 100 }, "Coureur", "Racer", "Finir %d courses", "Finish %d races" },
	{ "or", { 1, 2, 3 }, "Médaille d'or", "Gold Medal", "%d courses en or", "%d gold races" },
	{ "habitant", { 3, 30, 150 }, "Bavard", "Chatty", "Parler %d fois aux habitants", "Talk %d times to villagers" },
	{ "service", { 1, 15, 100 }, "Serviable", "Helpful", "Rendre %d services", "Help %d times" },
	{ "evenement", { 1, 15, 100 }, "De la fête", "Party Goer", "Participer à %d événements", "Join %d events" },
	{ "objectif", { 1, 12, 80 }, "Esprit d'équipe", "Team Spirit", "Aider à %d objectifs", "Help with %d goals" },
	{ "chapitre", { 1, 3, 5 }, "Conteur", "Storyteller", "Finir %d chapitres", "Finish %d chapters" },
	{ "plante", { 10, 100, 600 }, "Herboriste", "Herbalist", "Cueillir %d plantes", "Pick %d plants" },
	{ "plat", { 1, 12, 80 }, "Cuisinier", "Cook", "Cuisiner %d plats", "Cook %d dishes" },
	{ "chant", { 1, 5, 25 }, "Oreille musicale", "Good Ear", "Retrouver %d mélodies", "Solve %d melodies" },
	{ "missions", { 3, 30, 200 }, "Assidu", "Dedicated", "Finir %d missions du jour", "Finish %d daily missions" },
	{
		"amelioration",
		{ 3, 15, 40 },
		"Perfectionniste",
		"Perfectionist",
		"Acheter %d améliorations",
		"Buy %d upgrades",
	},
}

local function ranger(l)
	return { fait = l[1], n = l[2], fr = string.format(l[3], l[2]), en = string.format(l[4], l[2]) }
end

function C.guide(mode: string)
	local r = {}
	for k, l in PAR_MODE[mode].guide do
		r[k] = { fait = l[1], n = l[2], fr = l[3], en = l[4] }
	end
	return r
end

-- `possible(fait)` : écarte ce qu'un monde n'a pas (pas d'éclats, pas de courses…).
function C.succes(mode: string, possible: ((string) -> boolean)?)
	local r = {}
	for _, liste in { PAR_MODE[mode].succes, SUCCES } do
		for _, s in liste do
			if not possible or possible(s[1]) then
				table.insert(
					r,
					{ cle = s[1], fait = s[1], paliers = s[2], fr = s[3], en = s[4], detailFr = s[5], detailEn = s[6] }
				)
			end
		end
	end
	return r
end

-- Cinq badges Roblox par monde, du premier quart d'heure au long terme : les premiers pas, les trois paliers du
-- grand succès du jeu, et tous les lieux découverts. `fait` et `n` : ce que Systemes/Badges vérifie.
function C.badges(mode: string)
	local grand = PAR_MODE[mode].succes[1]
	local r = {
		{
			cle = "Bienvenue",
			icone = "🎓",
			fait = "guide",
			fr = "Bienvenue !",
			en = "Welcome!",
			detailFr = "Finir les premiers pas",
			detailEn = "Finish the first steps",
		},
	}
	for k, n in grand[2] do
		r[k + 1] = {
			cle = "Palier" .. k,
			icone = ({ "🥉", "🥈", "🥇" })[k],
			fait = grand[1],
			n = n,
			fr = `{grand[3]} {string.rep("I", k)}`,
			en = `{grand[4]} {string.rep("I", k)}`,
			detailFr = string.format(grand[5], n),
			detailEn = string.format(grand[6], n),
		}
	end
	table.insert(r, {
		cle = "Explorateur",
		icone = "🗺️",
		fait = "lieux",
		fr = "Tour du monde",
		en = "World Tour",
		detailFr = "Découvrir tous les lieux",
		detailEn = "Discover every place",
	})
	return r
end

-- Trois missions pour un jour donné : une ou deux propres au jeu, le reste commun, sans doublon.
function C.missions(mode: string, jour: number, possible: ((string) -> boolean)?)
	local propres, communes = {}, {}
	for _, l in PAR_MODE[mode].missions do
		if not possible or possible(l[1]) then
			table.insert(propres, l)
		end
	end
	for _, l in COMMUNES do
		if not possible or possible(l[1]) then
			table.insert(communes, l)
		end
	end
	local r, vus = {}, {}
	local function prendre(liste, depart)
		for k = 0, #liste - 1 do
			local l = liste[(depart + k) % #liste + 1]
			if not vus[l[1]] then
				vus[l[1]] = true
				table.insert(r, ranger(l))
				return
			end
		end
	end
	prendre(propres, jour)
	prendre(communes, jour * 3 + 1)
	prendre(if jour % 2 == 0 then propres else communes, jour * 5 + 2)
	return r
end

-- Mission de la semaine : une mission propre au jeu, en bien plus grand.
C.SEMAINE = 12
function C.semaine(mode: string, semaine: number, possible: ((string) -> boolean)?)
	local propres = {}
	for _, l in PAR_MODE[mode].missions do
		if l[2] > 1 and (not possible or possible(l[1])) then -- « 1 poisson » n'a pas de pluriel
			table.insert(propres, l)
		end
	end
	local l = propres[semaine % #propres + 1]
	return ranger({ l[1], l[2] * C.SEMAINE, l[3], l[4] })
end

-- Page « Statistiques » : seuls les compteurs non nuls s'affichent.
C.STATS = {
	{ "marche", "👣", "Mètres parcourus", "Meters travelled" },
	{ "galop", "🐎", "Mètres en selle ou en voiture", "Meters riding or driving" },
	{ "vol", "🪂", "Secondes en vol plané", "Seconds gliding" },
	{ "lieu", "📍", "Lieux découverts", "Places found" },
	{ "eclat", "💠", "Éclats ramassés", "Shards collected" },
	{ "eclatjour", "🌟", "Éclats du jour", "Daily shards" },
	{ "lanterne", "🏮", "Lanternes rallumées", "Lanterns relit" },
	{ "critique", "💥", "Coups critiques", "Critical hits" },
	{ "vif", "💨", "Pourboires", "Tips" },
	{ "sauvetage", "💪", "Amis relevés", "Friends helped up" },
	{ "merci", "🙏", "Mercis échangés", "Thank-yous shared" },
	{ "tresor", "💰", "Trésors déterrés", "Treasures dug up" },
	{ "course", "🏁", "Courses finies", "Races finished" },
	{ "or", "🥇", "Médailles d'or", "Gold medals" },
	{ "service", "🤝", "Services rendus", "Favors done" },
	{ "habitant", "💬", "Conversations", "Conversations" },
	{ "grotte", "🕯️", "Grottes explorées", "Caves explored" },
	{ "chapitre", "📖", "Chapitres vécus", "Chapters finished" },
	{ "sommet", "🚩", "Sommets atteints", "Summits reached" },
	{ "perle", "⚪", "Perles ramassées", "Pearls collected" },
	{ "feufollet", "✨", "Esprits approchés", "Spirits met" },
	{ "plante", "🌿", "Plantes cueillies", "Plants picked" },
	{ "plat", "🍲", "Plats cuisinés", "Dishes cooked" },
	{ "photo", "📸", "Défis photo réussis", "Photo challenges done" },
	{ "chant", "🎶", "Mélodies retrouvées", "Melodies found" },
	{ "tyrolienne", "🎿", "Descentes en tyrolienne", "Zip line rides" },
	{ "animal", "🔭", "Animaux observés", "Animals watched" },
	{ "evenement", "🌠", "Événements vécus", "Events joined" },
	{ "missions", "📜", "Missions réclamées", "Missions claimed" },
	{ "poisson", "🎣", "Poissons pêchés", "Fish caught" },
	{ "minerai", "⛏️", "Minerais extraits", "Ores mined" },
	{ "forge", "🔨", "Pièces forgées", "Items forged" },
	{ "oeuf", "🥚", "Œufs rapportés", "Eggs brought home" },
	{ "mutation", "🧬", "Mutations trouvées", "Mutations found" },
	{ "fusion", "✨", "Fusions dorées", "Golden merges" },
	{ "apprenti", "👷", "Minerais des apprentis", "Ores from apprentices" },
	{ "monstre", "🐙", "Monstres marins remontés", "Sea monsters pulled" },
	{ "torche", "🔥", "Torches plantées", "Torches planted" },
	{ "objectif", "🎯", "Objectifs communs réussis", "Shared goals reached" },
	{ "buche", "🌲", "Bûches ramassées", "Logs gathered" },
	{ "nuit", "🌙", "Nuits survécues", "Nights survived" },
	{ "travail", "💼", "Missions de travail", "Jobs done" },
	{ "fusee", "🎆", "Feux d'artifice tirés", "Fireworks launched" },
	{ "renaissance", "🌅", "Renaissances", "Rebirths" },
}

-- 0.0734 → « 7,3 % » et « 7.3% ».
function C.pourcent(part: number): (string, string)
	local n = math.floor(part * 1000 + 0.5) / 10
	if n == 0 and part > 0 then
		return "< 0,1 %", "< 0.1%"
	end
	local s = if n % 1 == 0 then tostring(n) else string.format("%.1f", n)
	return `{string.gsub(s, "%.", ",")} %`, `{s}%`
end

-- Ligne de fiche qui donne les vraies chances d'un tirage, en chiffres. `noms[k]` = { nom, nomEn },
-- `chances[k]` entre 0 et 1.
function C.ligneChances(fr: string, en: string, noms, chances: { number })
	local a, b = {}, {}
	for k, part in chances do
		local pcFr, pcEn = C.pourcent(part)
		a[k], b[k] = `{noms[k].nom} {pcFr}`, `{noms[k].nomEn} {pcEn}`
	end
	return {
		cle = "Chances",
		fr = fr,
		en = en,
		basFr = table.concat(a, "  ·  "),
		basEn = table.concat(b, "  ·  "),
	}
end

return C
