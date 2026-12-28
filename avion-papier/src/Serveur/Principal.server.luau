--[[
	Point d'entrée du serveur : bâtit le monde et les terrains, charge et
	sauvegarde les profils, fait avancer le jeu chaque seconde et répond aux
	demandes des joueurs.

	Toutes les règles sont dans Partage.Regles (fonctions pures, testées hors
	Roblox). Ce script ne fait que les brancher sur le moteur.
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Catalogue = require(Partage.Catalogue)
local Formules = require(Partage.Formules)
local Profil = require(Partage.Profil)
local Regles = require(Partage.Regles)
local Reseau = require(Partage.Reseau)

local Fenetres = require(script.Parent.Fenetres)
local Monde = require(script.Parent.Monde)
local Sauvegarde = require(script.Parent.Noyau.Sauvegarde)
local Terrains = require(script.Parent.Terrains)
local Vol = require(script.Parent.Vol)

local PERIODE_EVENEMENT = Catalogue.EVENEMENTS.intervalle
local DUREE_EVENEMENT = Catalogue.EVENEMENTS.duree
local ANNONCE_EVENEMENT = 15 -- secondes entre l'annonce et le début

-- Monde -----------------------------------------------------------------------

local canaux = Reseau.creer()
local Action = canaux:WaitForChild(Reseau.ACTION) :: RemoteFunction
local Etat = canaux:WaitForChild(Reseau.ETAT) :: RemoteEvent
local Maj = canaux:WaitForChild(Reseau.MAJ) :: RemoteEvent
local Annonce = canaux:WaitForChild(Reseau.ANNONCE) :: RemoteEvent

Monde.construire()
Terrains.construire()

-- Sauvegarde --------------------------------------------------------------------

-- Dans Studio sans accès aux DataStores, on garde les profils en mémoire :
-- le jeu reste jouable et rien n'est écrit.
local function magasinMemoire()
	local donnees = {}
	return {
		UpdateAsync = function(_, cle, fonction)
			local nouveau = fonction(donnees[cle])
			if nouveau ~= nil then
				donnees[cle] = nouveau
			end
			return donnees[cle]
		end,
	}
end

-- Relecture D86 d'Astra, bloquant 1 : sur un vrai serveur, une panne passagère au
-- démarrage ne doit jamais faire jouer « en mémoire » (toute la séance serait perdue).
-- La mémoire n'est donc permise que dans Roblox Studio. Ailleurs, les tentatives de
-- Sauvegarde s'appliquent à la vraie fiche, et un joueur dont la fiche ne se charge
-- pas est refusé (voir l'arrivée du joueur).
local DANS_STUDIO = game:GetService("RunService"):IsStudio()
local magasin
do
	local ok, resultat = pcall(function()
		local store = DataStoreService:GetDataStore("Profils_v1")
		if DANS_STUDIO then
			store:GetAsync("__essai") -- échoue dans une place non publiée
		end
		return store
	end)
	if ok then
		magasin = resultat
	elseif DANS_STUDIO then
		warn("[Sauvegarde] DataStore indisponible, profils gardés en mémoire :", resultat)
		magasin = magasinMemoire()
	else
		warn("[Sauvegarde] service indisponible, les joueurs seront refusés :", resultat)
		magasin = {
			UpdateAsync = function()
				error("DataStore indisponible")
			end,
		}
	end
end

local function cleDe(joueur: Player): string
	return "joueur_" .. joueur.UserId
end

-- Le module de sauvegarde enregistre lui-même toutes les minutes, renouvelle le
-- verrou de session et se raccorde à la fermeture du serveur.
local sauvegarde = Sauvegarde.nouveau(magasin, {
	jobId = if game.JobId ~= "" then game.JobId else "studio-" .. HttpService:GenerateGUID(false),
	maintenant = os.time,
	attendre = task.wait,
	journal = function(message)
		warn("[Sauvegarde] " .. message)
	end,
	-- Un autre serveur a repris le profil : ce serveur ne doit plus y écrire.
	perteVerrou = function(cle)
		for _, joueur in Players:GetPlayers() do
			if cleDe(joueur) == cle then
				joueur:Kick("Your data was opened on another server. Please rejoin.")
			end
		end
	end,
})

-- Sessions ----------------------------------------------------------------------

type Session = {
	profil: any,
	debut: number,
	amis: number,
	jetons: number,
	dernierJeton: number,
	suspect: boolean,
	alerteGains: boolean?,
	amisEnAttente: number?,
}

local sessions: { [Player]: Session } = {}
local generateur = Random.new()
local function hasard(): number
	-- Random:NextNumber peut rendre 1 ; les règles demandent un nombre dans [0, 1[.
	return generateur:NextInteger(0, 16777215) / 16777216
end

-- Événements de serveur : fenêtres actives sur [debut, fin[ et bonus de revenu dû à chaque
-- profil. Toute la logique est dans Serveur/Fenetres (module pur, essayé hors Roblox).
local fenetres = Fenetres.nouveau()

local abandonnerVol

-- Contexte de ce qui se décide à l'instant : billet d'un vol, revenu affiché. Un événement dont
-- l'heure de fin est atteinte n'y figure plus, même si le battement ne l'a pas encore annoncé.
-- Une opération ne lit l'heure qu'une fois et la passe ici : sinon le calcul des gains et le
-- contexte pourraient tomber de part et d'autre de la fin d'un événement (relecture D101).
local function contexteDe(session: Session, maintenant: number?)
	return Fenetres.contexte(session.amis, fenetres:active(maintenant or os.time()))
end

-- Avance la tirelire d'un profil ; le bonus d'un événement est payé pour ses seules secondes.
local function avancer(session: Session, maintenant: number): (boolean, any)
	return fenetres:avancer(session.profil, session.amis, maintenant)
end

local function secondesDe(session: Session): number
	return math.floor(os.clock() - session.debut)
end

local envoyerEtat

-- Crochet d'essai : n'existe que dans Roblox Studio (RunService:IsStudio() est faux sur
-- un vrai serveur). Il sert aux essais automatiques : donner de l'argent ou de la
-- puissance pour atteindre vite les étapes lointaines (renaissance, zones 4 à 8).
if game:GetService("RunService"):IsStudio() then
	local crochet = Instance.new("BindableFunction")
	crochet.Name = "EssaiStudio"
	crochet.OnInvoke = function(joueur: Player, champ: string, valeur: any)
		local session = sessions[joueur]
		if not session then
			return false, "pas_de_session"
		end
		if champ == "lire" then
			return true, session.profil
		end
		local autorises = { argent = true, puissance = true, distanceCycle = true, meilleureDistance = true }
		if not autorises[champ] or type(valeur) ~= "number" then
			return false, "champ_refuse"
		end
		session.profil[champ] = valeur
		envoyerEtat(joueur)
		return true
	end
	crochet.Parent = game:GetService("ServerStorage")
end

function envoyerEtat(joueur: Player)
	local session = sessions[joueur]
	if not session then
		return
	end
	local maintenant = os.time()
	local ok, resume = Regles.resume(session.profil, contexteDe(session, maintenant))
	if not ok then
		warn("[Etat] résumé refusé : " .. tostring(resume))
		return
	end
	Terrains.maj(joueur, session.profil, resume.revenu or 0)
	local actif = fenetres:active(maintenant)
	local prevu = fenetres:prevue(maintenant)
	Etat:FireClient(joueur, resume, {
		secondes = secondesDe(session),
		evenement = actif and actif.id,
		finEvenement = if actif then actif.fin else 0,
		annonce = prevu and prevu.id,
		heureAnnonce = if prevu then prevu.heure else 0,
		amis = session.amis,
		heure = maintenant,
	})
	local stats = joueur:FindFirstChild("leaderstats")
	if stats then
		(stats :: any).Rebirths.Value = session.profil.renaissances or 0
		(stats :: any).Best.Value = math.floor(session.profil.meilleureDistance or 0)
	end
end

-- Amis présents sur le serveur (bonus de revenu, plafonné par les règles).
-- Relecture D86, important 5 :
--  • IsFriendsWith est déprécié ; la référence Player donne IsFriendsWithAsync
--    (create.roblox.com/docs/reference/engine/classes/Player, consultée le 27/12/2026) ;
--  • une paire de joueurs n'est demandée qu'une fois tant que les deux sont là ;
--  • une erreur passagère ne vaut ni oui ni non : la paire reste « inconnue » et sera
--    redemandée (trois rappels au plus), une amitié déjà connue n'est pas perdue ;
--  • les appels peuvent rendre la main : un décompte dépassé par un plus récent s'arrête ;
--  • les secondes déjà écoulées sont payées à l'ancien taux avant de changer le nombre.
local amities: { [string]: boolean } = {}
local generationAmis = 0
local RAPPELS_AMIS_MAX = 3
local DELAI_RAPPEL_AMIS = 30

local function clePaire(a: number, b: number): string
	return if a < b then a .. ":" .. b else b .. ":" .. a
end

local function oublierAmities(userId: number)
	local prefixe, suffixe = userId .. ":", ":" .. userId
	for cle in amities do
		if string.sub(cle, 1, #prefixe) == prefixe or string.sub(cle, -#suffixe) == suffixe then
			amities[cle] = nil
		end
	end
end

local function compterAmis(rappel: number?)
	generationAmis += 1
	local generation = generationAmis
	local presents = {}
	for joueur in sessions do
		table.insert(presents, joueur)
	end
	local comptes = {}
	local inconnues = 0
	for _, joueur in presents do
		comptes[joueur] = 0
	end
	for i = 1, #presents do
		for k = i + 1, #presents do
			local a, b = presents[i], presents[k]
			local cle = clePaire(a.UserId, b.UserId)
			local ami = amities[cle]
			if ami == nil then
				local ok, reponse = pcall(function()
					return (a :: any):IsFriendsWithAsync(b.UserId)
				end)
				if generation ~= generationAmis then
					return -- un décompte plus récent a pris le relais
				end
				if ok and type(reponse) == "boolean" then
					ami = reponse
					amities[cle] = reponse
				else
					inconnues += 1
				end
			end
			if ami then
				comptes[a] += 1
				comptes[b] += 1
			end
		end
	end
	for joueur, n in comptes do
		local session = sessions[joueur]
		if session and session.amis ~= n then
			-- Le nouveau nombre d'amis ne vaut que pour la suite : les gains déjà dus sont
			-- soldés à l'ancien taux d'abord. Si ce solde échoue, le changement attend le
			-- prochain battement réussi.
			if avancer(session, os.time()) then
				session.amis = n
				session.amisEnAttente = nil
				envoyerEtat(joueur)
			else
				session.amisEnAttente = n
			end
		end
	end
	local suivant = (rappel or 0) + 1
	if inconnues > 0 and suivant <= RAPPELS_AMIS_MAX then
		task.delay(DELAI_RAPPEL_AMIS, function()
			if generation == generationAmis then
				compterAmis(suivant)
			end
		end)
	end
end

local function placerPersonnage(joueur: Player, personnage: Model)
	local indice = Terrains.indiceDe(joueur)
	if not indice then
		return
	end
	task.defer(function()
		if personnage.Parent then
			personnage:PivotTo(Terrains.positionDepart(indice))
		end
	end)
end

-- Un vol interrompu (mort, départ) rend aussi le ticket aux règles.
abandonnerVol = function(joueur: Player)
	Vol.abandonner(joueur)
	local session = sessions[joueur]
	if session and session.profil.vol then
		Regles.annulerLancer(session.profil)
	end
end

local function arrivee(joueur: Player)
	local indice = Terrains.attribuer(joueur)
	if not indice then
		joueur:Kick("This server is full. Please join another one!")
		return
	end

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, nom in { "Rebirths", "Best" } do
		local valeur = Instance.new("IntValue")
		valeur.Name = nom
		valeur.Parent = stats
	end
	stats.Parent = joueur

	joueur.CharacterAdded:Connect(function(personnage)
		abandonnerVol(joueur)
		placerPersonnage(joueur, personnage)
	end)
	if joueur.Character then
		placerPersonnage(joueur, joueur.Character)
	end

	local profil, erreur = sauvegarde:charger(cleDe(joueur), Profil.migrer)
	if not joueur.Parent then
		-- parti pendant le chargement : rendre le verrou sans rien changer
		if profil then
			sauvegarde:sauvegarder(cleDe(joueur), nil, true)
		end
		return
	end
	if not profil then
		-- Jamais de profil vierge à la place d'un profil qui n'a pas pu être lu.
		joueur:Kick("Your data could not be loaded. Please rejoin in a minute. (" .. tostring(erreur) .. ")")
		return
	end
	local maintenant = os.time()
	local session: Session =
		{ profil = profil, debut = os.clock(), amis = 0, jetons = 20, dernierJeton = os.clock(), suspect = false }
	sessions[joueur] = session
	-- Un seul rattrapage hors ligne, plafonné et sans bonus d'amis, avant toute action.
	local _, gain = Regles.avancer(profil, maintenant, { horsLigne = true })
	Regles.quetesDuJour(profil, maintenant, hasard)
	envoyerEtat(joueur)
	if type(gain) == "number" and gain > 0 then
		Annonce:FireClient(joueur, "hors_ligne", gain)
	end
	task.spawn(compterAmis)
end

local function depart(joueur: Player)
	local session = sessions[joueur]
	abandonnerVol(joueur)
	Terrains.liberer(joueur)
	if not session then
		return
	end
	sessions[joueur] = nil
	local solde, raison = avancer(session, os.time())
	if not solde then
		-- Le profil part avec son dernier passage inchangé : ces secondes seront rattrapées au
		-- tarif hors ligne à la prochaine arrivée, sans bonus d'événement.
		warn("[Départ] gains non soldés pour " .. joueur.Name .. " : " .. tostring(raison))
	end
	sauvegarde:sauvegarder(cleDe(joueur), session.profil, true)
	oublierAmities(joueur.UserId)
	task.spawn(compterAmis)
end

-- Demandes des joueurs -------------------------------------------------------------

local function annoncerRare(joueur: Player, resultat)
	local espece = resultat.creature and Catalogue.ESPECES[resultat.creature.espece]
	if not espece then
		return
	end
	local rang = 0
	for _, rarete in Catalogue.RARETES do
		if rarete.id == espece.rarete then
			rang = rarete.rang
		end
	end
	if rang >= 5 or resultat.creature.mutation == "origami" or resultat.creature.mutation == "arc_en_ciel" then
		Annonce:FireAllClients(
			"rare",
			joueur.DisplayName,
			resultat.creature.espece,
			resultat.creature.mutation,
			resultat.creature.taille
		)
	end
end

-- nom → fonction(joueur, session, ...) → ok, resultat
local ACTIONS = {}

function ACTIONS.lancer(joueur, session, qualite)
	local maintenant = os.time()
	-- Un lancer ne change pas le revenu : un solde en échec ne l'empêche pas.
	avancer(session, maintenant)
	return Vol.lancer(joueur, session.profil, qualite, contexteDe(session, maintenant))
end

function ACTIONS.atterrir(joueur, session, anneaux, numero)
	-- La tirelire avance d'abord, avec la fenêtre d'événement due : l'atterrissage ajoute une
	-- créature à l'enclos et les règles n'y voient que le contexte de l'instant. Une seule heure
	-- pour le solde, le contexte et l'atterrissage. Si le solde échoue (heure en retard sur le
	-- profil), les règles refusent l'atterrissage pour la même raison : rien n'est ajouté.
	local maintenant = os.time()
	avancer(session, maintenant)
	local ok, resultat =
		Vol.atterrir(joueur, session.profil, anneaux, numero, hasard, maintenant, contexteDe(session, maintenant))
	if ok then
		annoncerRare(joueur, resultat)
		-- Aucun contrôle de la jauge côté serveur (voir REPONSE-CLAUDE.md, B1) : on note seulement
		-- un taux de lancers parfaits invraisemblable, sans sanction automatique.
		local p = session.profil
		if not session.suspect and p.lancers >= 50 and p.perfects / p.lancers > 0.9 then
			session.suspect = true
			warn(string.format("[Triche ?] %s : %d lancers parfaits sur %d", joueur.Name, p.perfects, p.lancers))
		end
	elseif resultat ~= "pas_en_vol" and resultat ~= "trop_tot" and resultat ~= "vol_perime" and session.profil.vol then
		Regles.annulerLancer(session.profil)
	end
	return ok, resultat
end

-- Même condition que l'encaissement automatique du battement : être sur la dalle, hors vol
-- (relecture D86, important 3 : l'action publique ne demandait pas la dalle).
function ACTIONS.collecter(joueur, session)
	if Vol.enCours(joueur) or not Terrains.surEncaissement(joueur) then
		return false, "hors_encaissement"
	end
	if not avancer(session, os.time()) then
		return false, "gains_non_calcules"
	end
	return Regles.collecter(session.profil)
end

local SIMPLES = {
	acheterAvion = Regles.acheterAvion,
	equiperAvion = Regles.equiperAvion,
	ameliorerSalle = Regles.ameliorerSalle,
	acheterEmplacement = Regles.acheterEmplacement,
	placer = Regles.placer,
	ranger = Regles.ranger,
	vendre = Regles.vendre,
	vendreTout = Regles.vendreTout,
	meilleurEnclos = Regles.meilleurEnclos,
	renaitre = Regles.renaitre,
	reclamerQuete = Regles.reclamerQuete,
	utiliserCode = Regles.utiliserCode,
}
for nom, regle in SIMPLES do
	ACTIONS[nom] = function(joueur, session, argument)
		if nom == "renaitre" and Vol.enCours(joueur) then
			return false, "en_vol"
		end
		-- Ces actions changent le revenu ou l'argent : tant que les gains dus ne sont pas
		-- soldés, elles sont refusées (le joueur réessaie, rien n'est perdu).
		if not avancer(session, os.time()) then
			return false, "gains_non_calcules"
		end
		return regle(session.profil, argument)
	end
end

-- Ces deux récompenses peuvent ajouter une créature : la tirelire avance d'abord avec l'ancien
-- enclos, comme pour les autres actions qui changent le revenu (relecture D101, important 2).
function ACTIONS.reclamerQuotidien(_, session)
	local maintenant = os.time()
	if not avancer(session, maintenant) then
		return false, "gains_non_calcules"
	end
	return Regles.reclamerQuotidien(session.profil, maintenant, hasard)
end

function ACTIONS.reclamerPalier(_, session, indice)
	if not avancer(session, os.time()) then
		return false, "gains_non_calcules"
	end
	return Regles.reclamerPalier(session.profil, indice, secondesDe(session), hasard)
end

function ACTIONS.quetesDuJour(_, session)
	return Regles.quetesDuJour(session.profil, os.time(), hasard)
end

function ACTIONS.tutoriel(_, session, etape)
	if type(etape) == "number" and etape == etape and etape % 1 == 0 and etape >= 0 and etape <= 3 then
		session.profil.tutoriel = math.max(session.profil.tutoriel or 0, math.floor(etape))
		return true, session.profil.tutoriel
	end
	return false, "valeur_invalide"
end

function ACTIONS.reglage(_, session, nom, valeur)
	local permis = { musique = true, sons = true }
	if type(nom) == "string" and permis[nom] and type(valeur) == "boolean" then
		session.profil.reglages = session.profil.reglages or {}
		session.profil.reglages[nom] = valeur
		return true, valeur
	end
	return false, "valeur_invalide"
end

-- Demande du résumé complet, sans argument : le succès suffit, l'état part après toute
-- action réussie. Sert au joueur dont le premier état se serait perdu au démarrage
-- (relecture D86, « initialisation à vérifier »). Limitée par les jetons comme les autres.
function ACTIONS.synchroniser()
	return true, true
end

local ARITES = {
	lancer = 1,
	atterrir = 2,
	acheterAvion = 1,
	equiperAvion = 1,
	placer = 1,
	ranger = 1,
	vendre = 1,
	vendreTout = 1,
	reclamerQuete = 1,
	utiliserCode = 1,
	reclamerPalier = 1,
	tutoriel = 1,
	reglage = 2,
}

Action.OnServerInvoke = function(joueur: Player, nom: any, ...)
	local session = sessions[joueur]
	if not session then
		return false, "profil_non_charge"
	end
	-- Limite de débit : 20 demandes d'avance, 8 par seconde
	local maintenant = os.clock()
	session.jetons = math.min(20, session.jetons + (maintenant - session.dernierJeton) * 8)
	session.dernierJeton = maintenant
	if session.jetons < 1 then
		return false, "trop_de_demandes"
	end
	session.jetons -= 1
	local action = type(nom) == "string" and ACTIONS[nom]
	if not action then
		return false, "action_inconnue"
	end
	-- Nombre exact d'arguments attendu par action (relecture D86, important 3)
	if select("#", ...) ~= (ARITES[nom] or 0) then
		return false, "arguments_invalides"
	end
	if nom == "vendreTout" and (...) ~= "commun" then
		return false, "filtre_invalide"
	end
	local reussi, ok, resultat = pcall(action, joueur, session, ...)
	if not reussi then
		warn("[Action] " .. tostring(nom) .. " : " .. tostring(ok))
		return false, "erreur_interne"
	end
	if ok then
		envoyerEtat(joueur)
	end
	return ok, resultat
end

-- Un vol jamais terminé par le client est posé par le serveur, sans anneau.
Vol.surDelai = function(joueur: Player)
	local session = sessions[joueur]
	if not session then
		Vol.abandonner(joueur)
		return
	end
	local maintenant = os.time()
	avancer(session, maintenant)
	-- Le numéro est lu avant l'atterrissage, qui efface le vol. Il part avec l'annonce : le
	-- client ne finit que ce vol-là, même si l'annonce arrive en retard (relecture du 28/12/2026).
	local numero = Vol.numeroDe(joueur)
	local ok, resultat =
		Vol.atterrir(joueur, session.profil, 0, numero, hasard, maintenant, contexteDe(session, maintenant))
	if ok then
		envoyerEtat(joueur)
		Annonce:FireClient(joueur, "atterrissage_force", resultat, numero)
	else
		abandonnerVol(joueur)
	end
end

-- Boucle du jeu : une fois par seconde ------------------------------------------------

local function battreSession(joueur: Player, session: Session, maintenant: number)
	local profil = session.profil
	local contexte = contexteDe(session, maintenant)
	local avance, raison = avancer(session, maintenant)
	if avance then
		session.alerteGains = nil
		if session.amisEnAttente then
			session.amis = session.amisEnAttente
			session.amisEnAttente = nil
			contexte = contexteDe(session, maintenant)
		end
	elseif not session.alerteGains then
		-- Rien n'est perdu : le prochain battement repart du même dernier passage.
		session.alerteGains = true
		warn("[Battement] gains non calculés pour " .. joueur.Name .. " : " .. tostring(raison))
	end
	local change = false
	-- Passage de minuit UTC sans reconnexion : les quêtes du jour sont renouvelées par
	-- le serveur (relecture D86, important 4).
	if profil.quetes and profil.quetes.jour ~= math.floor(maintenant / 86400) then
		Regles.quetesDuJour(profil, maintenant, hasard)
		change = true
	end
	if not Vol.enCours(joueur) then
		if Terrains.surSoufflerie(joueur) then
			Regles.entrainer(profil, 1, contexte)
			change = true
		end
		if avance and (profil.tirelire or 0) >= 1 and Terrains.surEncaissement(joueur) then
			local ok, montant = Regles.collecter(profil)
			if ok and montant and montant > 0 then
				Annonce:FireClient(joueur, "encaisse", montant)
				change = true
			end
		end
	end
	if change then
		envoyerEtat(joueur)
	else
		local revenu = Formules.revenuTotal(profil, contexte)
		Terrains.maj(joueur, profil, revenu)
		Maj:FireClient(joueur, profil.argent, profil.tirelire, profil.puissance, revenu, secondesDe(session))
	end
end

local function battement()
	local maintenant = os.time()
	-- Fin d'événement : annoncée une fois. Les gains ne dépendent pas de cette annonce, chaque
	-- profil reçoit la fenêtre tant qu'il n'a pas dépassé sa fin (voir « avancer »).
	if fenetres:aClore(maintenant) then
		Annonce:FireAllClients("evenement", nil, 0)
		for joueur in sessions do
			envoyerEtat(joueur)
		end
	end
	local plusAncien = maintenant
	for joueur, session in sessions do
		-- Chaque session à part : une erreur chez un joueur n'arrête pas le battement des autres.
		local ok, erreur = pcall(battreSession, joueur, session, maintenant)
		if not ok then
			warn("[Battement] " .. joueur.Name .. " : " .. tostring(erreur))
		end
		plusAncien = math.min(plusAncien, session.profil.dernierPassage)
	end
	fenetres:elaguer(plusAncien)
end

task.spawn(function()
	while true do
		task.wait(1)
		local ok, erreur = pcall(battement)
		if not ok then
			warn("[Battement] " .. tostring(erreur))
		end
	end
end)

-- Événements de serveur : un tirage au sort par période (chances dans Catalogue.EVENEMENTS),
-- annoncé quinze secondes avant. Dans Studio seulement, des attributs du Workspace servent à
-- les voir un par un sans attendre dix minutes : « EssaiEvenement » force le prochain événement,
-- « EssaiPeriode » (en secondes) raccourcit la période, « EssaiTirage » fixe le nombre tiré.
-- Une seule porte pour ces trois attributs : hors de Studio, ils n'existent pas.
local function attributEssai(nom: string): any
	if DANS_STUDIO then
		return workspace:GetAttribute(nom)
	end
	return nil
end

local function periodeEvenement(): number
	local essai = attributEssai("EssaiPeriode")
	if type(essai) == "number" and essai >= DUREE_EVENEMENT + ANNONCE_EVENEMENT + 5 then
		return essai
	end
	return PERIODE_EVENEMENT
end

local function prochainEvenement(): string?
	local force = attributEssai("EssaiEvenement")
	if type(force) == "string" and Catalogue.EVENEMENTS.parId[force] then
		return force
	end
	-- « EssaiTirage » remplace le nombre tiré au hasard : il sert aux essais à vérifier que le
	-- tirage passe bien par les chances du catalogue.
	local valeur = attributEssai("EssaiTirage")
	if type(valeur) == "number" then
		return Regles.tirerEvenement(function()
			return valeur
		end)
	end
	return Regles.tirerEvenement(hasard)
end

task.spawn(function()
	while true do
		task.wait(periodeEvenement() - DUREE_EVENEMENT - ANNONCE_EVENEMENT)
		local prochain = prochainEvenement()
		if prochain then
			local heure = os.time() + ANNONCE_EVENEMENT
			fenetres:annoncer(prochain, heure)
			-- L'état complet porte aussi l'annonce : un joueur qui arrive entre-temps la voit.
			Annonce:FireAllClients("evenement_annonce", prochain, heure)
		end
		task.wait(ANNONCE_EVENEMENT)
		if prochain then
			local fenetre = fenetres:ouvrir(prochain, os.time(), DUREE_EVENEMENT)
			Annonce:FireAllClients("evenement", fenetre.id, fenetre.fin)
			for joueur in sessions do
				envoyerEtat(joueur)
			end
		end
		task.wait(DUREE_EVENEMENT)
	end
end)

Players.PlayerAdded:Connect(arrivee)
Players.PlayerRemoving:Connect(depart)
for _, joueur in Players:GetPlayers() do
	task.spawn(arrivee, joueur)
end

-- La sauvegarde finale et la libération des verrous à la fermeture du serveur sont
-- faites par le module de sauvegarde (Sauvegarde:fermer, raccordé à BindToClose).
