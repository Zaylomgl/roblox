--[[
	Tous les textes affichés aux joueurs, en anglais (langue des jeux en tête
	des classements Roblox). Pour ajouter une langue : une table de plus et
	Textes.langue. Textes.t("cle", ...) remplit les %s et %d.
]]

local Textes = {}

Textes.langue = "en"

local EN = {
	titre = "Paper Plane For Animals",
	lancer = "THROW!",
	lancer_aide = "Tap when the marker is in the green!",
	parfait = "PERFECT!",
	super = "GREAT!",
	bien = "GOOD",
	rate = "WEAK...",
	distance = "%s studs",
	record = "NEW RECORD!",
	anneau = "+%d%% RANGE",
	atterri = "Landed in %s",
	continuer = "CONTINUE",
	nouveau = "NEW!",
	par_seconde = "%s/s",
	argent = "$%s",
	puissance = "Power",
	meilleure = "Best",
	encaisser = "COLLECT",
	tirelire = "$%s ready",
	soufflerie = "WIND TUNNEL",
	soufflerie_aide = "Stand here to train your Power",
	entrainement = "+%s Power/s",
	terrain_de = "%s's Airfield",
	terrain_libre = "Free Airfield",
	pas_de_tir = "LAUNCH PAD",

	menu_avions = "Planes",
	menu_animaux = "Animals",
	menu_index = "Index",
	menu_renaissance = "Rebirth",
	menu_cadeaux = "Rewards",
	menu_quetes = "Quests",
	menu_reglages = "Settings",

	acheter = "BUY",
	equiper = "EQUIP",
	equipe = "EQUIPPED",
	trop_cher = "NEED $%s",
	portee = "Range x%s",
	chance = "Luck x%s",
	renaissance_requise = "Rebirth %d required",

	enclos = "Pen %d/%d",
	sac = "Bag %d/%d",
	placer = "PLACE",
	ranger = "STORE",
	vendre = "SELL $%s",
	meilleur_enclos = "EQUIP BEST",
	vendre_communs = "SELL COMMONS",
	emplacement = "+1 PEN SLOT  $%s",
	salle = "UPGRADE TUNNEL  $%s",
	enclos_plein = "Pen full! Sent to your bag.",
	sac_plein = "Bag full! Sold for $%s.",

	index_titre = "Animal Index  %d/%d",
	index_zone = "%s  %d/%d",
	index_bonus = "Complete a zone: +%d%% income forever",
	inconnu = "???",

	renaissance_titre = "REBIRTH",
	renaissance_texte = "Start over with a permanent boost.\nYou keep your animals and your index.",
	renaissance_gain = "Income x%s  •  Range x%s",
	renaissance_cout = "Needs $%s and a %s studs throw",
	renaissance_bouton = "REBIRTH NOW",
	renaissance_non = "NOT YET",

	quotidien_titre = "Daily Reward",
	quotidien_jour = "Day %d",
	quotidien_reclamer = "CLAIM",
	quotidien_demain = "Come back tomorrow!",
	paliers_titre = "Playtime Rewards",
	palier_dans = "in %s",
	reclamer = "CLAIM",
	reclame = "CLAIMED",

	quetes_titre = "Daily Quests",

	reglages_titre = "Settings",
	reglage_musique = "Music",
	reglage_sons = "Sound effects",
	reglage_qualite = "Low detail mode",
	code_titre = "Enter a code",
	code_ok = "Code redeemed!",
	code_non = "Invalid code",

	evenement_tailwind = "TAILWIND! Range x1.5",
	evenement_lucky_skies = "LUCKY SKIES! Luck x2",
	evenement_coin_shower = "COIN SHOWER! Income x1.25",
	evenement_pattern_parade = "PATTERN PARADE! More patterned pets",
	evenement_giant_breeze = "GIANT BREEZE! Bigger pets",
	evenement_golden_hour = "GOLDEN HOUR! Income x1.75, more Golden pets",
	evenement_celestial_eclipse = "CELESTIAL ECLIPSE! Income x3, Luck x3",
	evenement_annonce = "%s in %d s!",
	amis = "Friends boost +%d%%",
	hors_ligne = "While you were away your animals earned $%s!",
	annonce_rare = "%s just hatched a %s %s!",

	index_secrets = "Special animals (rare finds and secrets)",
	tuto_1 = "Walk onto your LAUNCH PAD",
	tuto_2 = "Tap THROW, then tap again in the green!",
	tuto_3 = "Steer through the rings to fly farther",
	tuto_4 = "Throw again! More animals = more money",
	tuto_encaisser = "Walk onto the green CASH pad to collect %s",
	tuto_acheter = "Open PLANES and buy a better plane!",
	tuto_5 = "Train your Power in the WIND TUNNEL",

	erreur_argent = "Not enough money",
	erreur_generique = "Not possible right now",
}

local TABLES = { en = EN }

function Textes.t(cle: string, ...): string
	local modele = (TABLES[Textes.langue] or EN)[cle] or EN[cle] or cle
	if select("#", ...) > 0 then
		local ok, texte = pcall(string.format, modele, ...)
		return if ok then texte else modele
	end
	return modele
end

return Textes
