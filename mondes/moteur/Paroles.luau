--[[ Habitants : un par lieu. Rôle et paroles selon le genre du lieu, prénoms selon le monde. Module PUR. ]]

local P = {}

P.PRENOMS = {
	fjord = { "Astrid", "Bjarne", "Sigrun", "Leif", "Ylva", "Torsten", "Freya", "Olaf", "Ingrid", "Harald" },
	canyon = { "Maya", "Dakota", "Hank", "Rosa", "Jesse", "Nora", "Cole", "Sage", "Wyatt", "Luz" },
	jungle = { "Itzel", "Tomas", "Yara", "Mateo", "Inês", "Kawa", "Lucia", "Rafa", "Nahla", "Bruno" },
	automne = { "Haru", "Yuki", "Kenji", "Aiko", "Sora", "Mei", "Ren", "Hana", "Taro", "Emi" },
	volcan = { "Sunna", "Einar", "Katla", "Jon", "Hekla", "Gunnar", "Birta", "Ari", "Saga", "Odin" },
	dinos = { "Rex", "Zoé", "Milo", "Tina", "Sam", "Lola" },
	mine = { "Borin", "Greta", "Ulf", "Mona", "Rok", "Tilda" },
	peche = { "Nino", "Coralie", "Marin", "Perle", "Loïc", "Ondine" },
	nuits = { "Garde Elliot", "Ada", "Finn", "Nell", "Otis", "Wren", "Gus", "Ivy", "Hugo", "Romy" },
	ville = { "Madame Dupré", "Oscar", "Lina", "Victor", "Jade" },
}

-- [genre] = { rôle fr, rôle en, paroles { fr, en }… }
P.GENRES = {
	village = {
		"Villageois",
		"Villager",
		{
			"Bienvenue ! Ici, tous les sentiers finissent par se rejoindre.",
			"Welcome! Every trail here meets again sooner or later.",
		},
		{
			"Si tu te perds, cherche une balise lumineuse : tu pourras y revenir quand tu veux.",
			"If you get lost, look for a glowing beacon: you can travel back to it anytime.",
		},
		{
			"Assieds-toi près du feu quand tu es fatigué. On travaille mieux reposé.",
			"Sit by the fire when you're tired. Everyone works better rested.",
		},
	},
	eglise = {
		"Gardien de l'église",
		"Church Keeper",
		{
			"Ces planches ont plus de cent ans. Écoute-les craquer quand le vent tourne.",
			"These boards are over a hundred years old. Hear them creak when the wind turns.",
		},
		{
			"On raconte qu'un trésor est enterré à une portée de voix d'ici.",
			"They say a treasure is buried within shouting distance of here.",
		},
	},
	belvedere = {
		"Peintre",
		"Painter",
		{
			"Je peins ce point de vue depuis dix ans, et il n'est jamais deux fois pareil.",
			"I've painted this view for ten years, and it's never the same twice.",
		},
		{
			"Saute d'ici avec ton aile : tu verras le monde comme les oiseaux.",
			"Jump from here with your glider: you'll see the world like the birds do.",
		},
		{
			"La meilleure lumière ? Juste avant le coucher du soleil. Sors ton appareil photo !",
			"The best light? Right before sunset. Get your camera out!",
		},
	},
	camp = {
		"Randonneuse",
		"Hiker",
		{ "La soupe est chaude ! Installe-toi près du feu.", "The soup is hot! Come sit by the fire." },
		{
			"J'ai vu des animaux juste derrière la crête. Approche doucement, sinon ils filent.",
			"I saw animals just past the ridge. Walk slowly or they'll run.",
		},
	},
	phare = {
		"Gardien du phare",
		"Lighthouse Keeper",
		{
			"Chaque soir j'allume la lampe. Quelqu'un, quelque part, en a besoin.",
			"I light the lamp every evening. Someone, somewhere, needs it.",
		},
		{
			"Quand l'orage arrive, on le voit d'ici avant tout le monde.",
			"When a storm comes, we see it from here before anyone else.",
		},
	},
	ruines = {
		"Archéologue",
		"Archaeologist",
		{
			"Ne marche pas sur mes carrés de fouille ! Bon… juste cette fois.",
			"Don't step on my dig squares! Well… just this once.",
		},
		{
			"Des gens ont vécu, ri et chanté ici. Il ne reste que les pierres.",
			"People lived, laughed and sang here. Only the stones remain.",
		},
	},
	pierres = {
		"Conteuse",
		"Storyteller",
		{
			"On n'a jamais réussi à compter ces pierres deux fois avec le même résultat.",
			"Nobody has ever counted these stones twice and got the same number.",
		},
		{
			"La nuit, des lumières passent entre elles. Suis-les, elles sont généreuses.",
			"At night, lights drift between them. Follow them, they are generous.",
		},
	},
	epave = {
		"Naufragé",
		"Castaway",
		{
			"Mon bateau ? Il est très bien où il est. J'ai déjà mis des rideaux.",
			"My boat? It's fine where it is. I already hung curtains.",
		},
		{
			"La cargaison s'est dispersée partout. Ce que tu trouves est à toi !",
			"The cargo got scattered everywhere. Finders keepers!",
		},
	},
	avion = {
		"Aviatrice",
		"Pilot",
		{ "Un atterrissage parfait. Enfin… presque.", "A perfect landing. Well… almost." },
		{
			"Avec du ruban adhésif et de la patience, il volera de nouveau.",
			"With duct tape and patience, she'll fly again.",
		},
	},
	temple = {
		"Exploratrice",
		"Explorer",
		{
			"Cent douze marches. Je les ai comptées en montant, et regrettées en descendant.",
			"One hundred and twelve steps. I counted them going up and regretted them going down.",
		},
		{
			"Les anciens construisaient toujours face au soleil levant.",
			"The ancients always built facing the rising sun.",
		},
	},
	sanctuaire = {
		"Gardienne du sanctuaire",
		"Shrine Keeper",
		{
			"Passe sous la porte rouge en souriant : c'est la seule règle.",
			"Smile as you walk under the red gate: that's the only rule.",
		},
		{
			"Les feuilles tombent, je les balaie, elles retombent. C'est parfait comme ça.",
			"Leaves fall, I sweep, they fall again. It's perfect that way.",
		},
	},
	pagode = {
		"Maître de thé",
		"Tea Master",
		{
			"Cinq toits, cinq vents. Ferme les yeux et tu les entendras tous.",
			"Five roofs, five winds. Close your eyes and you'll hear them all.",
		},
		{ "Rien ne presse. Le thé, lui, ne se presse jamais.", "No rush. Tea never rushes." },
	},
	source = {
		"Baigneur",
		"Bather",
		{ "L'eau est à la température exacte du bonheur.", "The water is exactly the temperature of happiness." },
		{ "La terre respire, ici. Regarde la vapeur.", "The earth breathes here. Look at the steam." },
	},
	station = {
		"Scientifique",
		"Scientist",
		{
			"Mes instruments disent : beau temps. Mes genoux disent : pluie.",
			"My instruments say: fair weather. My knees say: rain.",
		},
		{
			"Si le sol tremble un peu, c'est normal. S'il tremble beaucoup, cours.",
			"If the ground shakes a little, that's normal. If it shakes a lot, run.",
		},
	},
	cabane = {
		"Trappeuse",
		"Trapper",
		{ "Ferme bien la porte derrière toi. Toujours.", "Close the door behind you. Always." },
	},
	plage = {
		"Surfeuse",
		"Surfer",
		{
			"Les vagues sont meilleures le matin. Le reste du temps, elles sont juste parfaites.",
			"The waves are best in the morning. The rest of the time they're just perfect.",
		},
	},
	ville = {
		"Voisine",
		"Neighbor",
		{
			"Tu es nouveau ? Prends une maison vide, elles ont une boîte aux lettres rouge.",
			"New in town? Take an empty house, they have a red mailbox.",
		},
		{
			"Mon croissant préféré ? Celui que je n'ai pas eu à faire moi-même.",
			"My favorite croissant? The one I didn't have to bake.",
		},
	},
	port = {
		"Vieux loup de mer",
		"Old Sailor",
		{
			"Quand il pleut, les poissons mordent mieux. Mets ton ciré !",
			"Fish bite better in the rain. Put on your raincoat!",
		},
		{
			"Une fois, j'ai pêché un poisson grand comme ça. Non : comme ÇA.",
			"Once I caught a fish this big. No: THIS big.",
		},
	},
	ponton = {
		"Pêcheuse",
		"Fisherwoman",
		{ "Le secret, c'est la patience. Et un sandwich.", "The secret is patience. And a sandwich." },
		{
			"Des eaux différentes, des poissons différents. Va voir plus loin !",
			"Different waters, different fish. Go explore!",
		},
	},
	bourg = {
		"Maîtresse forgeronne",
		"Forge Master",
		{
			"Trois minerais identiques, un bon coup de marteau, un peu de chance.",
			"Three matching ores, a good hammer blow, a bit of luck.",
		},
		{
			"Garde tes plus belles pièces sur toi : elles rendent plus fort.",
			"Wear your finest pieces: they make you stronger.",
		},
	},
	filons = {
		"Mineur",
		"Miner",
		{
			"Plus on descend, plus ça brille. Et plus il fait chaud.",
			"The deeper you go, the brighter it shines. And the hotter it gets.",
		},
		{ "À deux sur le même filon, vous êtes payés tous les deux.", "Two people on one vein both get paid." },
	},
	potager = {
		"Maraîchère",
		"Market Gardener",
		{
			"Les plantes poussent même quand tu dors. Moi, je ne m'en remets toujours pas.",
			"Plants keep growing while you sleep. I still can't get over it.",
		},
		{
			"Surveille le ciel : selon le temps qu'il fait, une plante peut valoir une petite fortune.",
			"Watch the sky: with the right weather, a plant can be worth a small fortune.",
		},
	},
	serre = {
		"Botaniste",
		"Botanist",
		{
			"Personne n'entretient cette serre. Et pourtant, elle n'a jamais été aussi belle.",
			"Nobody looks after this greenhouse. And yet it has never looked better.",
		},
		{ "Prends des graines, il y en a pour tout le monde.", "Take some seeds, there's plenty for everyone." },
	},
	refuge = {
		"Vétérinaire",
		"Vet",
		{
			"Ici, personne ne force personne. On donne à manger, et on attend qu'ils nous choisissent.",
			"Nobody forces anybody here. We share our food and wait for them to choose us.",
		},
		{
			"Garde de quoi manger pour le retour. Un animal qui a faim retourne chez lui.",
			"Save some food for the way back. A hungry animal goes back home.",
		},
	},
	pature = {
		"Berger",
		"Shepherd",
		{
			"Ne cours pas après eux. Lance, et laisse-les venir.",
			"Don't chase them. Throw, and let them come to you.",
		},
		{
			"À deux, on les apprivoise plus vite. Celui qui donne le plus repart avec lui.",
			"Two people tame them faster. Whoever gives the most takes it home.",
		},
	},
	enclos = {
		"Soigneuse",
		"Keeper",
		{
			"Les mères courent vite, mais elles ne vont jamais loin de leur nid.",
			"Mothers run fast, but never go far from their nest.",
		},
		{ "Un œuf qui brille ? Laisse tout tomber et fonce !", "A glowing egg? Drop everything and run!" },
	},
	feu = {
		"Garde forestier",
		"Ranger",
		{
			"Tant que le feu brûle, la Bête reste dans l'ombre.",
			"As long as the fire burns, the Beast stays in the dark.",
		},
		{
			"Il y a des gens perdus là-dehors. Ramène-les avant la nuit.",
			"There are lost people out there. Bring them back before dark.",
		},
	},
}
P.GENRES.hameau = P.GENRES.village

-- Services : { fait, quantité, fr, en } ; en plus des livraisons à un autre habitant.
P.SERVICES = {
	exploration = {
		{
			"marche",
			700,
			"Peux-tu vérifier l'état des sentiers ? Parcours 700 mètres.",
			"Could you check the trails? Travel 700 meters.",
		},
		{
			"animal",
			2,
			"Observe deux animaux et dis-moi s'ils vont bien.",
			"Watch two animals and tell me if they're well.",
		},
		{
			"vol",
			15,
			"Montre-moi que cette aile fonctionne : plane 15 secondes !",
			"Show me that glider works: glide for 15 seconds!",
		},
	},
	peche = { { "poisson", 4, "Le chat a faim : pêche quatre poissons.", "The cat is hungry: catch four fish." } },
	mine = { { "minerai", 8, "Il me manque huit minerais. Tu creuses ?", "I'm eight ores short. Will you dig?" } },
	oeufs = {
		{ "oeuf", 2, "La couveuse est vide : rapporte deux œufs.", "The incubator is empty: bring back two eggs." },
	},
	jardin = {
		{
			"recolte",
			6,
			"Il me faut six récoltes pour la soupe du village.",
			"I need six crops for the village soup.",
		},
	},
	refuge = {
		{
			"repas",
			25,
			"Ils ont encore faim. Lance vingt-cinq repas !",
			"They're still hungry. Throw twenty-five snacks!",
		},
		{
			"apprivoise",
			1,
			"Il reste une place au chaud : ramène un animal.",
			"There's one warm spot left: bring an animal home.",
		},
	},
	nuits = { { "buche", 6, "Il nous faut six bûches avant ce soir.", "We need six logs before tonight." } },
	ville = {
		{ "travail", 2, "La ville a besoin de bras : finis deux missions.", "The city needs hands: finish two tasks." },
	},
}

return P
