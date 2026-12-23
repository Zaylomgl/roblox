--[[
	Chef d'orchestre d'un monde (serveur) : crée le relief, accueille les joueurs, gère ce qui
	est commun à tous les mondes (découverte des lieux, voyages, éclats, montures,
	améliorations) et laisse le reste au Mode (pêche, mine, nuits…).

	Le client ne décide de rien : il envoie des demandes, vérifiées ici.
]]

local AnalyticsService = game:GetService("AnalyticsService")
local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local API = require(ServerScriptService:WaitForChild("Noyau"):WaitForChild("API"))
local Definition = require(script.Parent:WaitForChild("Definition"))
local Mode = require(script.Parent:WaitForChild("Mode"))
local Contenu = require(script.Parent:WaitForChild("Contenu"))
local Paroles = require(script.Parent:WaitForChild("Paroles"))
local Parcours = require(script.Parent:WaitForChild("Parcours"))
local Relief = require(script.Parent:WaitForChild("Relief"))

local messages = ReplicatedStorage:WaitForChild("MondeMessages")
local versJoueur = messages:WaitForChild("VersJoueur")
local versServeur = messages:WaitForChild("VersServeur")
local foret = messages:WaitForChild("Foret")
local Nature = require(ReplicatedStorage:WaitForChild("MondeNature"):WaitForChild("Nature"))
local monde = workspace:WaitForChild("Monde")
local affiche = workspace:FindFirstChild("A_lire") -- « Cliquez sur Play », pour qui ouvre le fichier
if affiche then
	affiche:Destroy()
end
local montures = ServerStorage:WaitForChild("Montures")

local RAYON_ACCUEIL = 420 -- le joueur apparaît dès que le sol existe à cette distance
local DELAI_REAPPARITION = 4
local MESSAGES_PAR_SECONDE = 15
local VITESSE = 18

local R = Relief.nouveau(Definition)
Parcours.merveilles(R) -- avant la forêt : elle leur laisse la place
if monde:GetAttribute("Empreinte") and math.abs(R.empreinte() - monde:GetAttribute("Empreinte")) > 1 then
	warn("[Monde] Le relief calculé ici diffère de celui de la construction : maisons et sol ne coïncideront pas.")
end

local sessions = {} -- [Player] = session
local pret = false

--------------------------------------------------------------------------------
-- Outils offerts au Mode
--------------------------------------------------------------------------------

local ctx = {
	def = Definition,
	R = R,
	API = API,
	monde = monde,
	jeu = monde:WaitForChild("Jeu"),
	montures = montures,
	sessions = sessions,
	hasard = Random.new(),
	Contenu = Contenu,
	Paroles = Paroles,
	Parcours = Parcours,
	Mode = Mode,
	systemes = {}, -- [nom] = module de Systemes/
	nomSysteme = {}, -- l'inverse
}

-- Systèmes communs aux dix mondes, dans l'ordre d'appel. Chacun peut fournir : preparer(ctx),
-- demarrer(ctx), entrer(ctx, s), sortir(ctx, s), apparu(ctx, s, perso), pas(ctx, dt),
-- action(ctx, s, action, argument) → true si traitée, evenement(ctx, s, fait, n), etat(ctx, s, m).
local SYSTEMES = {}
do
	local liste = {}
	for _, module in script.Parent:WaitForChild("Systemes"):GetChildren() do
		if module:IsA("ModuleScript") then
			table.insert(liste, module)
		end
	end
	table.sort(liste, function(a, b)
		return a.Name < b.Name
	end)
	for _, module in liste do
		local systeme = require(module)
		ctx.systemes[module.Name] = systeme
		ctx.nomSysteme[systeme] = module.Name
		table.insert(SYSTEMES, systeme)
	end
end

-- Une panne dans un système ne doit jamais arrêter les autres, ni la boucle du monde : elle est
-- signalée dans la console, comptée, et le jeu continue.
ctx.pannes = {} -- [où] = nombre
local function proteger(ou, f, ...)
	local ok, message = pcall(f, ...)
	if not ok then
		ctx.pannes[ou] = (ctx.pannes[ou] or 0) + 1
		if ctx.pannes[ou] <= 3 then -- pas des milliers de lignes identiques
			task.spawn(error, `[{ou}] {message}`, 0)
		end
		if ctx.pannes[ou] == 1 then
			ctx.systemes.Mesures.panne(ctx, ou)
		end
	end
	return ok
end

local function diffuser(fonction, ...)
	for _, systeme in SYSTEMES do
		if systeme[fonction] then
			proteger(`{ctx.nomSysteme[systeme]}.{fonction}`, systeme[fonction], ctx, ...)
		end
	end
end

-- Un joueur a fait quelque chose de notable : missions, succès et expérience en découlent.
function ctx.signaler(s, fait, n)
	diffuser("evenement", s, fait, n or 1)
end

-- Statistiques anonymes du tableau de bord Roblox (Creator Hub) ; jamais bloquant.
function ctx.mesurer(genre, s, a, b)
	pcall(function()
		if genre == "etape" then
			AnalyticsService:LogOnboardingFunnelStepEvent(s.joueur, a, b)
		else
			AnalyticsService:LogCustomEvent(s.joueur, a, b)
		end
	end)
end

function ctx.envoyer(s, message)
	versJoueur:FireClient(s.joueur, message)
end

-- Message à l'écran d'un joueur, ou de tous si `s` est nil. genre : "bien", "mal", "rare" ou nil.
function ctx.noter(s, fr, en, genre)
	local message = { type = "note", fr = fr, en = en, genre = genre }
	if s then
		ctx.envoyer(s, message)
	else
		versJoueur:FireAllClients(message)
	end
end

function ctx.niveau(s, cle)
	return s.donnees.niveaux[cle] or 0
end

-- Facteur d'un pass acheté (« sac », « selle »… voir Boutique.luau), 1 sinon.
function ctx.achat(s, effet)
	return s.achats[effet] or 1
end

-- Tous les gains passent ici : amis, repos, compagnon, heure dorée… s'y multiplient.
function ctx.gagner(s, montant, raison)
	for _, fois in s.bonus do
		montant *= fois
	end
	for _, fois in ctx.bonus do
		montant *= fois
	end
	return API.ajouterMonnaie(s.joueur, math.max(1, math.floor(montant)), raison) or 0
end
ctx.bonus = {} -- multiplicateurs valables pour tout le monde

function ctx.racine(s)
	local perso = s.joueur.Character
	return perso and perso:FindFirstChild("HumanoidRootPart")
end

function ctx.vivant(s)
	local perso = s.joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

function ctx.distance(s, point)
	local racine = ctx.racine(s)
	return if racine then (racine.CFrame.Position - point).Magnitude else math.huge
end

function ctx.placer(s, point, regard)
	local racine = ctx.racine(s)
	if racine then
		ctx.systemes.Garde.autoriser(s.joueur)
		s.joueur.Character:PivotTo(if regard then CFrame.lookAt(point, regard) else CFrame.new(point))
	end
end

-- Bouton d'action qui apparaît près d'un objet. `f(session)` n'est appelée que pour un joueur proche.
function ctx.invite(piece, options, f)
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText = options.en, options.objetEn or ""
	p:SetAttribute("Fr", options.fr)
	p:SetAttribute("En", options.en)
	if options.outil then -- amélioration et niveau demandés, écrits à l'écran s'ils manquent
		p:SetAttribute("Outil", options.outil)
		p:SetAttribute("Niveau", options.niveau)
	end
	p:SetAttribute("ObjetFr", options.objetFr or "")
	p.HoldDuration = options.duree or 0
	p.MaxActivationDistance = options.distance or 12
	p.RequiresLineOfSight = false
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.Triggered:Connect(function(joueur)
		local s = sessions[joueur]
		if
			s
			and s.pret
			and ctx.vivant(s)
			and ctx.distance(s, piece.CFrame.Position) <= p.MaxActivationDistance + 12
		then
			f(s)
		end
	end)
	p.Parent = piece
	return p
end

-- Repère lumineux visible d'un seul joueur ; `point` nil l'efface.
function ctx.repere(s, cle, point, fr, en)
	if s.reperes[cle] ~= point then
		s.reperes[cle] = point
		s.signaux[cle] = if point then { type = "repere", cle = cle, point = point, fr = fr, en = en } else nil
		ctx.envoyer(s, s.signaux[cle] or { type = "repere", cle = cle })
	end
end

-- Accroche un modèle préparé au personnage. `decalage` part du sol sous ses pieds, ou du centre
-- de `partie` (Head, UpperTorso) si elle est donnée.
function ctx.accrocher(s, nom, decalage, partie: string?)
	local racine, modele = ctx.racine(s), montures:FindFirstChild(nom)
	if not racine or not modele then
		return nil
	end
	local copie = modele:Clone()
	local soudure = Instance.new("Weld")
	local support = partie and s.joueur.Character:FindFirstChild(partie)
	soudure.Part0, soudure.Part1 = support or racine, copie.PrimaryPart
	soudure.C0 = decalage * copie.PrimaryPart.CFrame
	soudure.Parent = copie.PrimaryPart
	copie.PrimaryPart.Anchored = false -- une pièce ancrée figerait le joueur sur place
	copie.Name = "Accroche_" .. nom
	copie.Parent = s.joueur.Character
	return copie
end

-- Agrandit un modèle soudé, bâti autour de l'origine, avant de le poser. Sa peau suit (« Echelle »).
function ctx.agrandir(modele, fois: number)
	modele:SetAttribute("Echelle", fois * (modele:GetAttribute("Echelle") or 1))
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") then
			p.Size *= fois
			local w = p:FindFirstChildOfClass("Weld")
			if w then
				w.C0 = CFrame.new(w.C0.Position * fois) * w.C0.Rotation
			end
		end
	end
	local c = modele.PrimaryPart.CFrame
	modele.PrimaryPart.CFrame = CFrame.new(c.Position * fois) * c.Rotation
end

function ctx.ajusterVitesse(s)
	local perso = s.joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if h then
		local v = VITESSE + ctx.niveau(s, "vitesse") * (Mode.pasVitesse or 1.5)
		if s.monture then
			-- jamais plus lent en selle qu'à pied, même avec une vitesse très améliorée
			v = math.max(v * 1.2, (if Definition.monture == "voiture" then 62 else 40) + ctx.niveau(s, "monture") * 7)
				* ctx.achat(s, "selle")
		end
		for _, fois in s.allures do
			v *= fois
		end
		h.WalkSpeed = v * (s.facteur or 1)
	end
end

-- Replie l'aile du planeur : on ne monte ni n'embarque avec elle.
function ctx.replier(s)
	if s.aile then
		s.aile:Destroy()
		s.aile = nil
	end
end

function ctx.descendre(s)
	if s.barque then
		ctx.systemes.Barque.debarquer(ctx, s)
	end
	if s.monture then
		s.monture:Destroy()
		s.monture = nil
		s.joueur.Character:SetAttribute("Monture", nil)
		local h = s.joueur.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.HipHeight -= s.elevation
		end
		ctx.ajusterVitesse(s)
	end
end

local function monter(s)
	if s.monture or s.barque then
		return ctx.descendre(s)
	end
	if not Definition.monture or s.tyro or not ctx.vivant(s) or (Mode.aPied and Mode.aPied(s)) then
		return
	end
	ctx.replier(s)
	local voiture = Definition.monture == "voiture"
	local nom = if voiture then "voiture" .. math.min(4, ctx.niveau(s, "monture") + 1) else Definition.monture
	if Mode.selle then -- le mode choisit la monture, ou explique pourquoi il n'y en a pas encore
		nom = Mode.selle(ctx, s)
		if not nom then
			return
		end
	end
	local modele = montures:FindFirstChild(nom) -- chaque monture dit à quelle hauteur est sa selle
	s.elevation = if voiture then 0.9 else modele and modele:GetAttribute("Assise") or 3.1
	local recul = modele and modele:GetAttribute("Recul") or 0
	s.monture = ctx.accrocher(
		s,
		nom,
		CFrame.new(if voiture then -1.4 else 0, -3 - s.elevation, if voiture then -0.4 else -recul)
	)
	if s.monture then
		s.joueur.Character:FindFirstChildOfClass("Humanoid").HipHeight += s.elevation
		s.joueur.Character:SetAttribute("Monture", Definition.monture)
		if Mode.enSelle then
			Mode.enSelle(ctx, s)
		end
		ctx.ajusterVitesse(s)
	end
end

--------------------------------------------------------------------------------
-- Améliorations : { cle, icone, nom, nomEn, max, base, facteur, effet(niveau, fois du pass) → fr, en }
--------------------------------------------------------------------------------

local AMELIORATIONS, MAXIMUMS = {}, {}
for _, a in Mode.ameliorations do
	AMELIORATIONS[a.cle], MAXIMUMS[a.cle] = a, a.max
end

local function prix(a, niveau)
	return math.floor(a.base * a.facteur ^ niveau + 0.5)
end
ctx.prix = prix

-- Ordre de grandeur de ce que vaut une récompense pour ce joueur : le prix de sa prochaine
-- amélioration la moins chère. Un débutant et un ancien reçoivent ainsi un cadeau utile.
function ctx.echelle(s)
	local bas, haut = math.huge, (Mode.gainLieu or 40) * 2
	for _, a in Mode.ameliorations do
		local n = ctx.niveau(s, a.cle)
		if n < a.max then
			bas = math.min(bas, prix(a, n))
		else
			haut = math.max(haut, prix(a, a.max - 1) * 0.2)
		end
	end
	return math.max((Mode.gainLieu or 40), if bas == math.huge then haut else bas)
end

local function ameliorer(s, cle)
	local a = type(cle) == "string" and AMELIORATIONS[cle]
	if not a then
		return
	end
	local n = ctx.niveau(s, cle)
	if n >= a.max then
		return
	end
	if not API.depenserMonnaie(s.joueur, prix(a, n), "amelioration_" .. cle) then
		local manque = prix(a, n)
		return ctx.noter(s, `Il te faut {manque} pour ça`, `You need {manque} for that`, "mal")
	end
	s.donnees.niveaux[cle] = n + 1
	if cle == "monture" and s.monture then -- nouveau modèle
		ctx.descendre(s)
		monter(s)
	end
	ctx.ajusterVitesse(s)
	ctx.noter(s, `{a.icone} {a.nom} : niveau {n + 1} !`, `{a.icone} {a.nomEn}: level {n + 1}!`, "bien")
	if Mode.ameliore then
		Mode.ameliore(ctx, s, cle)
	end
	ctx.signaler(s, "amelioration", 1)
	s.change = true
end

--------------------------------------------------------------------------------
-- Éclats cachés : mêmes endroits pour tous, chacun ramasse les siens
--------------------------------------------------------------------------------

local eclats = {}
do
	local essai = 0
	while #eclats < (Definition.reliques or 0) and essai < 6000 do
		essai += 1
		local x, z =
			(R.N.hasard(essai, 5, 61) - 0.5) * Definition.taille * 0.86,
			(R.N.hasard(essai, 9, 62) - 0.5) * Definition.taille * 0.86
		local loin = R.degagement(x, z)
		if loin > 4 and loin < 95 and R.pente(x, z) < 0.6 then
			local h, eau = R.hauteur(x, z), R.niveauEau(x, z)
			local libre = not eau or h > eau + 3
			for _, e in eclats do
				libre = libre and (e.X - x) ^ 2 + (e.Z - z) ^ 2 > 130 ^ 2
			end
			if libre then
				table.insert(eclats, Vector3.new(x, h + 3.2, z))
			end
		end
	end
end
ctx.eclats = eclats

local function compter(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
ctx.compter = compter

local function explorer(s)
	local racine = ctx.racine(s)
	if not racine or not ctx.vivant(s) then
		return
	end
	local p = racine.CFrame.Position
	for _, l in Definition.lieux do
		if
			not s.donnees.lieux[l.cle]
			and (p.X - l.x) ^ 2 + (p.Z - l.z) ^ 2 < (l.r + 8) ^ 2
			and math.abs(p.Y - l.y) < 70
		then
			s.donnees.lieux[l.cle] = true
			local n = compter(s.donnees.lieux)
			ctx.signaler(s, "lieu", 1)
			local gain = if n == 1 then 0 else ctx.gagner(s, (Mode.gainLieu or 40) * n / 2, "decouverte")
			local suffixe = if gain > 0 then ` +{gain}` else ""
			ctx.noter(
				s,
				`📍 {l.nom} ({n}/{#Definition.lieux}){suffixe}`,
				`📍 {l.nomEn} ({n}/{#Definition.lieux}){suffixe}`,
				"rare"
			)
			if n == #Definition.lieux and Mode.gainLieu ~= 0 then
				ctx.gagner(s, (Mode.gainLieu or 40) * 12, "tous_les_lieux")
				ctx.noter(
					nil,
					`🏆 {s.joueur.Name} a découvert tous les lieux !`,
					`🏆 {s.joueur.Name} found every place!`,
					"rare"
				)
			end
			s.change = true
		end
	end
	local portee = 7 + ctx.niveau(s, "aimant") * 5
	for k, e in eclats do
		if not s.donnees.eclats[tostring(k)] and (e - p).Magnitude < portee + 2 then
			s.donnees.eclats[tostring(k)] = true
			local n = compter(s.donnees.eclats)
			local gain = ctx.gagner(s, 15 + n * 3, "eclat")
			ctx.signaler(s, "eclat", 1)
			ctx.envoyer(s, { type = "eclat", k = k })
			ctx.noter(s, `💠 Éclat {n}/{#eclats} +{gain}`, `💠 Shard {n}/{#eclats} +{gain}`, "bien")
			if n == #eclats then
				ctx.gagner(s, 2500, "tous_les_eclats")
				ctx.noter(
					nil,
					`💠 {s.joueur.Name} a trouvé tous les éclats !`,
					`💠 {s.joueur.Name} found every shard!`,
					"rare"
				)
			end
			s.change = true
		end
	end
end

local function voyager(s, cle)
	local l = type(cle) == "string" and R.lieux[cle]
	if not l or not s.donnees.lieux[cle] or not ctx.vivant(s) then
		return
	end
	if s.tyro or (Mode.aPied and Mode.aPied(s)) then
		return ctx.noter(s, "Impossible maintenant", "You can't do that now", "mal")
	end
	if os.clock() - (s.voyage or -10) < 3 then
		return
	end
	s.voyage = os.clock()
	if s.barque then -- la barque reste sur l'eau
		ctx.descendre(s)
	end
	ctx.replier(s)
	local arrivee = monde.Balises["Balise_" .. cle]:GetAttribute("Arrivee")
	pcall(function() -- demande au client de charger la zone d'abord (StreamingEnabled)
		s.joueur:RequestStreamAroundAsync(arrivee, 3)
	end)
	ctx.placer(s, arrivee + Vector3.new(0, 2, 0), Vector3.new(l.x, arrivee.Y + 2, l.z))
end

--------------------------------------------------------------------------------
-- État envoyé à l'écran du joueur
--------------------------------------------------------------------------------

-- Résumé d'une valeur : deux valeurs au même contenu ont le même résumé.
local function resume(v)
	if type(v) ~= "table" then
		return `{type(v)}:{tostring(v)}`
	end
	local cles, r = {}, {}
	for cle in v do
		table.insert(cles, cle)
	end
	table.sort(cles, function(a, b)
		return tostring(a) < tostring(b)
	end)
	for k, cle in cles do
		r[k] = `{tostring(cle)}={resume(v[cle])}`
	end
	return `\{{table.concat(r, ";")}\}`
end

-- N'envoie que les champs qui ont changé depuis le dernier envoi (réunis par Outils.fusion) :
-- une jauge qui bouge chaque seconde ne renvoie pas les cinquante lignes du carnet.
local function envoyerDifference(s, message)
	local avant, apres, envoi, nombre = s.envoye or {}, {}, { type = "etat", complet = s.envoye == nil }, 0
	for champ, valeur in message do
		apres[champ] = resume(valeur)
		if champ ~= "type" and apres[champ] ~= avant[champ] then
			envoi[champ] = valeur
			nombre += 1
		end
	end
	for champ in avant do
		if apres[champ] == nil then
			envoi.sans = envoi.sans or {}
			table.insert(envoi.sans, champ)
			nombre += 1
		end
	end
	s.envoye = apres
	if nombre > 0 then
		ctx.envoyer(s, envoi)
	end
end

-- Amélioration à conseiller : celle que le mode juge utile maintenant, sinon la moins chère.
local function conseil(s)
	local cle = Mode.conseil and Mode.conseil(ctx, s)
	if cle and ctx.niveau(s, cle) < MAXIMUMS[cle] then
		return cle
	end
	local bas, choix = math.huge, nil
	for _, a in Mode.ameliorations do
		local n = ctx.niveau(s, a.cle)
		if n < a.max and prix(a, n) < bas then
			bas, choix = prix(a, n), a.cle
		end
	end
	return choix
end

local function envoyerEtat(s)
	local ameliorations, lieux = {}, {}
	for _, a in Mode.ameliorations do
		local n = ctx.niveau(s, a.cle)
		local fr, en = a.effet(n, ctx.achat(s, a.cle))
		table.insert(ameliorations, {
			cle = a.cle,
			icone = a.icone,
			fr = a.nom,
			en = a.nomEn,
			niveau = n,
			max = a.max,
			prix = if n < a.max then prix(a, n) else nil,
			effetFr = fr,
			effetEn = en,
		})
	end
	for _, l in Definition.lieux do
		table.insert(lieux, { cle = l.cle, fr = l.nom, en = l.nomEn, trouve = s.donnees.lieux[l.cle] == true })
	end
	-- un mode en panne ne prive pas le joueur de son écran
	local fr, en, jauges, conseille = "", "", {}, nil
	proteger("Mode.objectif", function()
		fr, en = Mode.objectif(ctx, s)
	end)
	proteger("Mode.jauges", function()
		jauges = if Mode.jauges then Mode.jauges(ctx, s) else {}
		conseille = conseil(s)
	end)
	local message = {
		type = "etat",
		fr = fr,
		en = en,
		jauges = jauges,
		ameliorations = ameliorations,
		lieux = lieux,
		conseil = conseille,
		monture = Definition.monture,
		iconeMonture = Definition.jeu and Definition.jeu.bete and Definition.jeu.bete.icone,
		planeur = Mode.planeur == true,
		action = Mode.bouton,
		course = not Mode.sansCourse,
	}
	diffuser("etat", s, message)
	envoyerDifference(s, message)
end

--------------------------------------------------------------------------------
-- Joueurs
--------------------------------------------------------------------------------

-- Réessaie : un personnage qui ne se charge pas laisserait le joueur devant un écran vide.
local function apparaitre(joueur)
	for _ = 1, 3 do
		if joueur.Parent ~= Players then
			return
		end
		local ok = pcall(function()
			joueur:LoadCharacterAsync()
		end)
		if ok then
			return
		end
		task.wait(2)
	end
	warn("[Monde] Personnage impossible à charger pour " .. joueur.Name)
end

local function personnage(s, perso)
	s.monture, s.facteur, s.aile = nil, nil, nil
	table.clear(s.allures)
	if Mode.nouveauCorps then -- le corps peut changer sans que « Died » ait prévenu
		proteger("Mode.nouveauCorps", Mode.nouveauCorps, ctx, s)
	end
	local humanoide = perso:WaitForChild("Humanoid")
	local racine = perso:WaitForChild("HumanoidRootPart")
	humanoide.Died:Once(function()
		task.delay(DELAI_REAPPARITION, apparaitre, s.joueur) -- d'abord : quoi qu'il arrive ensuite
		if Mode.mort then
			proteger("Mode.mort", Mode.mort, ctx, s)
		end
	end)
	task.wait() -- Roblox place d'abord le personnage au point de départ
	local ou = nil
	if Mode.apparition then
		proteger("Mode.apparition", function()
			ou = Mode.apparition(ctx, s)
		end)
	end
	if ou and racine.Parent then
		perso:PivotTo(ou)
	end
	ctx.ajusterVitesse(s)
	if Mode.apparu then
		proteger("Mode.apparu", Mode.apparu, ctx, s, perso)
	end
	diffuser("apparu", s, perso)
	s.change = true
end

-- Le monde part quand le joueur ET son écran sont prêts, dans n'importe quel ordre.
local function presenter(s)
	if s.pret and s.ecranPret then
		ctx.envoyer(s, { type = "monde", eclats = eclats, pris = s.donnees.eclats })
		for _, signal in s.signaux do
			ctx.envoyer(s, signal)
		end
		s.envoye = nil -- l'écran vient d'arriver : il lui faut tout
		s.change = true
	end
end

local function accueillir(joueur)
	if sessions[joueur] then
		return
	end
	local s = {
		joueur = joueur,
		reperes = {},
		signaux = {},
		bonus = {}, -- multiplicateurs de gains, par cause
		allures = {}, -- multiplicateurs de vitesse, par cause
		achats = {}, -- effets des passes achetés, voir Systemes/Achats
		change = true,
		messages = 0,
		pret = false,
	}
	sessions[joueur] = s
	local debut = os.clock()
	while not pret do
		task.wait(0.2)
	end
	local donnees = API.donneesJeu(joueur)
	while not donnees and joueur.Parent == Players and os.clock() - debut < 60 do
		task.wait(0.2)
		donnees = API.donneesJeu(joueur)
	end
	if not donnees or joueur.Parent ~= Players then
		return
	end
	ctx.systemes.Garde.nettoyer(donnees, MAXIMUMS)
	donnees.niveaux = donnees.niveaux or {}
	donnees.lieux = donnees.lieux or {}
	donnees.eclats = donnees.eclats or {}
	s.donnees = donnees
	diffuser("entrer", s)
	local refuse = false
	proteger("Mode.entrer", function()
		refuse = Mode.entrer(ctx, s) == false
	end)
	if refuse then
		return
	end
	joueur.CharacterAdded:Connect(function(perso)
		personnage(s, perso)
	end)
	s.pret = true
	presenter(s)
	apparaitre(joueur)
end

local function partir(joueur)
	local s = sessions[joueur]
	if s and s.pret and Mode.sortir then
		proteger("Mode.sortir", Mode.sortir, ctx, s)
	end
	if s and s.donnees then
		diffuser("sortir", s)
	end
	sessions[joueur] = nil
end

diffuser("preparer")
Players.PlayerAdded:Connect(accueillir)
Players.PlayerRemoving:Connect(partir)
for _, joueur in Players:GetPlayers() do
	task.spawn(accueillir, joueur)
end

versServeur.OnServerEvent:Connect(function(joueur, action, argument)
	local s = sessions[joueur]
	if s and action == "pret" and not s.ecranPret then
		s.ecranPret = true
		return presenter(s)
	elseif not s or not s.pret or type(action) ~= "string" then
		return
	end
	s.messages += 1
	if s.messages > MESSAGES_PAR_SECONDE then
		return
	end
	if action == "ameliorer" then
		ameliorer(s, argument)
	elseif action == "voyager" then
		voyager(s, argument)
	elseif action == "monter" then
		monter(s)
	elseif action == "planer" and Mode.planeur then
		ctx.replier(s)
		if argument == true and not s.monture and not s.barque and not s.tyro and ctx.vivant(s) then
			s.aile = ctx.accrocher(s, "planeur", CFrame.new(0, -3, 0))
		end
	else
		for _, systeme in SYSTEMES do
			if systeme.action and systeme.action(ctx, s, action, argument) then
				return
			end
		end
		if Mode.action then
			Mode.action(ctx, s, action, argument)
		end
	end
end)

--------------------------------------------------------------------------------
-- Forêt : le serveur donne la liste des arbres, chaque joueur en fait des modèles 3D
--------------------------------------------------------------------------------

local listeArbres = nil -- { tampon, noms }, ou { false } : arbres en Terrain
local attendent = {} -- [Player] = true : a demandé la forêt avant qu'elle soit prête

foret.OnServerEvent:Connect(function(joueur)
	if attendent[joueur] ~= nil then
		return -- une seule réponse par joueur
	end
	attendent[joueur] = true
	if listeArbres then
		foret:FireClient(joueur, table.unpack(listeArbres))
	end
end)
Players.PlayerRemoving:Connect(function(joueur)
	attendent[joueur] = nil
end)

-- Espèces qui peuvent être des modèles 3D fabriqués en jeu ; vide si Roblox ne le permet pas
-- (jeu publié sans le réglage « Allow Mesh / Image APIs »).
local function especesEnModeles()
	local r = {}
	local ok, essai = pcall(function()
		return AssetService:CreateEditableMesh()
	end)
	if ok and essai then
		essai:Destroy()
		for nom, e in Definition.especes or {} do
			if Nature.essence(e) then
				r[nom] = true
			end
		end
	end
	return r
end

-- Une étape de la création du monde qui échoue n'empêche pas les suivantes : mieux vaut un arbre ou
-- un morceau de sol en moins qu'un joueur bloqué devant « Création du monde… ».
local function etape(nom, f, ...)
	local ok, message = pcall(f, ...)
	if not ok then
		warn(`[Monde] {nom} : {message}`)
	end
	return ok
end

local arbresDeRue = {} -- plantés à la main dans les rues, pas par le relief

local function envoyerForet(especes)
	local noms, numero = {}, {}
	for nom in especes do
		table.insert(noms, nom)
	end
	table.sort(noms)
	for k, nom in noms do
		numero[nom] = k
	end
	listeArbres = { false }
	if #noms > 0 then
		local arbres = table.clone(arbresDeRue)
		local pas, tranche = 256, os.clock()
		for x = -R.demi, R.demi - 1, pas do
			for z = -R.demi, R.demi - 1, pas do
				for _, a in R.arbres(x, z, x + pas, z + pas) do
					if numero[a.espece] then
						table.insert(arbres, a)
					end
				end
				if os.clock() - tranche > 0.008 then
					task.wait()
					tranche = os.clock()
				end
			end
		end
		local t = buffer.create(#arbres * 10)
		for k, a in arbres do
			local q = (k - 1) * 10
			buffer.writei16(t, q, math.round(a.x * 16))
			buffer.writei16(t, q + 2, math.round(a.y * 16))
			buffer.writei16(t, q + 4, math.round(a.z * 16))
			buffer.writeu8(t, q + 6, numero[a.espece])
			buffer.writeu8(t, q + 7, math.min(255, math.round(a.hauteur * 2)))
			buffer.writeu8(t, q + 8, math.min(255, math.round(a.rayon * 8)))
			buffer.writeu8(t, q + 9, math.round(a.tour / (2 * math.pi) * 255) % 256)
		end
		listeArbres = { t, noms }
	end
	for joueur in attendent do
		foret:FireClient(joueur, table.unpack(listeArbres))
	end
end

--------------------------------------------------------------------------------
-- Relief : écrit bloc par bloc, en partant du point d'apparition
--------------------------------------------------------------------------------

local function preparerArbres(terrain)
	for nom, c in Definition.couleurs or {} do
		pcall(function() -- tous les matériaux ne se colorent pas
			local v = Nature.teinteSol(nom, c)
			terrain:SetMaterialColor(Enum.Material[nom], Color3.fromRGB(v[1], v[2], v[3]))
		end)
	end
	local palette = setmetatable({}, {
		__index = function(t, nom)
			local m = Enum.Material[nom]
			rawset(t, nom, m)
			return m
		end,
	})
	-- Modèles 3D d'arbres déposés dans ServerStorage/Modeles : ils remplacent ceux du jeu.
	local modeles, remplaces = {}, {}
	for _, m in ServerStorage.Modeles:GetChildren() do
		if m:IsA("Model") and (Definition.especes or {})[m.Name] then
			modeles[m.Name], remplaces[m.Name] = m, true
		end
	end
	for _, a in monde.Arbres:GetChildren() do
		if remplaces[a.Name] then
			a:Destroy()
		end
	end
	local especes = especesEnModeles()
	for nom in modeles do
		especes[nom] = nil -- un modèle déposé dans Studio passe avant
	end
	if next(especes) then -- arbres et rochers de secours du fichier : remplacés par la forêt 3D
		for _, a in monde.Arbres:GetChildren() do
			if especes[a.Name] then
				a:Destroy()
			end
		end
		monde.Bords:ClearAllChildren()
		for _, a in monde:GetDescendants() do -- arbres de rue, posés un par un
			local espece = a:IsA("Model") and a:GetAttribute("Espece")
			if espece and especes[espece] then
				local pied = a:GetAttribute("Pied")
				table.insert(arbresDeRue, R.arbreDeRue(espece, pied.X, pied.Y, pied.Z))
			end
		end
		for _, a in monde:GetDescendants() do
			if a:IsA("Model") and especes[a:GetAttribute("Espece") or ""] then
				a:Destroy()
			end
		end
		for nom in especes do
			remplaces[nom] = true
		end
	end
	return especes, modeles, remplaces, palette
end

local function creerRelief()
	local terrain = workspace.Terrain
	local especes, modeles, remplaces, palette = {}, {}, {}, nil
	if not etape("Arbres", function()
		especes, modeles, remplaces, palette = preparerArbres(terrain)
	end) then
		palette = setmetatable({}, {
			__index = function(_, nom)
				return Enum.Material[nom]
			end,
		})
	end
	task.spawn(function()
		if not etape("Forêt", envoyerForet, especes) and not (listeArbres and listeArbres[1]) then
			listeArbres = { false }
			for joueur in attendent do
				foret:FireClient(joueur, false)
			end
		end
	end)
	local corriger = nil
	etape("Hauteur du sol", function()
		corriger = ctx.systemes.Sol.calibrer(ctx)
		monde:SetAttribute("SolMesure", corriger ~= nil)
	end)
	local limite = monde:GetAttribute("RayonRelief") or math.huge -- réglage d'essai : monde réduit
	local d = R.lieux.depart
	local ordre = R.ordre(d.x, d.z)
	local tranche, rates = os.clock(), 0
	for n, o in ordre do
		if o.d > limite * limite then
			break
		end
		local ecrit, faute = pcall(function()
			local b = R.bloc(o.i, o.j, palette, remplaces, corriger)
			local region =
				Region3.new(Vector3.new(b.x, b.y, b.z), Vector3.new(b.x + b.nx * 4, b.y + b.ny * 4, b.z + b.nz * 4))
			terrain:WriteVoxels(region, 4, b.matieres, b.occupations)
			for nom, modele in modeles do
				for _, a in R.arbres(b.x, b.z, b.x + b.nx * 4, b.z + b.nz * 4) do
					if a.espece == nom then
						local copie = modele:Clone()
						local _, taille = copie:GetBoundingBox()
						copie:ScaleTo(copie:GetScale() * a.hauteur / math.max(1, taille.Y))
						copie:PivotTo(CFrame.new(a.x, a.y, a.z) * CFrame.Angles(0, a.tour, 0))
						copie.Parent = monde.Arbres
					end
				end
			end
		end)
		if not ecrit then
			rates += 1
			monde:SetAttribute("BlocsRates", rates)
			if rates <= 3 then
				warn(`[Monde] Morceau de sol {o.i}, {o.j} : {faute}`)
			end
		end
		if not pret and o.d > RAYON_ACCUEIL * RAYON_ACCUEIL then
			pret = true
		end
		if os.clock() - tranche > 0.011 then -- laisser respirer le serveur
			if not pret then
				versJoueur:FireAllClients({ type = "chargement", part = math.min(1, math.sqrt(o.d) / RAYON_ACCUEIL) })
			end
			task.wait()
			tranche = os.clock()
		end
		monde:SetAttribute("Avancement", n / #ordre)
	end
end

task.spawn(function()
	etape("Relief", creerRelief)
	pret = true
	monde:SetAttribute("Avancement", 1)
end)

--------------------------------------------------------------------------------
-- Boucle du jeu
--------------------------------------------------------------------------------

proteger("Mode.demarrer", Mode.demarrer, ctx)
diffuser("demarrer")

task.spawn(function()
	local PAS = 0.25
	local tour, avant = 0, os.clock()
	while true do
		task.wait(PAS)
		tour += 1
		-- temps réellement écoulé : un serveur chargé ne ralentit pas les comptes à rebours
		local dt = math.clamp(os.clock() - avant, 0.01, 1)
		avant = os.clock()
		proteger("Mode.pas", Mode.pas, ctx, dt)
		diffuser("pas", dt)
		if Definition.lumiere.cycle ~= false and not Mode.gereLeCiel then
			local h = Lighting.ClockTime
			local belle = Definition.lumiere.belle -- le temps ralentit à la plus belle heure du monde
			local allure = if h > 18.5 or h < 5.5 then 3 elseif belle and math.abs(h - belle) < 1 then 0.2 else 1
			Lighting.ClockTime = (h + 24 / (26 * 60) * dt * allure) % 24
		end
		for _, s in sessions do
			if s.pret then
				if tour % 2 == 0 then
					proteger("explorer", explorer, s)
				end
				if tour % 4 == 0 then
					s.messages = 0
				end
				if s.change and tour % 2 == 1 then
					s.change = false
					proteger("envoyerEtat", envoyerEtat, s)
				end
			end
		end
	end
end)
