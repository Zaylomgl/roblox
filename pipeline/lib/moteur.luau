--[[
	Moteur Roblox simulé (pour les tests d'intégration, hors de Roblox).

	Exécute les vrais scripts du jeu (serveur, client, map) sur de VRAIES
	instances Roblox fournies par Lune : chaque nom de propriété et chaque type
	sont vérifiés contre la base de réflexion officielle de Roblox. Ce module
	ajoute ce que Lune ne fournit pas : événements, callbacks, services
	(DataStore, Marketplace, Players…), ordonnanceur de tâches et horloge
	virtuelle (on peut « sauter au lendemain »).

	Ce n'est PAS le vrai moteur : pas de physique, pas de rendu, pas de réseau.
	Il sert à exécuter la logique de bout en bout et à attraper les erreurs
	d'exécution (champ nil, mauvais nom de propriété, mauvais enchaînement).
	Les tests dans le vrai moteur passeront par l'API Open Cloud Luau Execution.
]]

local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local rbxenv = require("./rbxenv")

local Moteur = {}
Moteur.__index = Moteur

local courant = nil -- moteur actif (les implémentations Lune sont globales au processus)

--------------------------------------------------------------------------------
-- Signaux
--------------------------------------------------------------------------------

local Signal = {}
Signal.__index = Signal

function Signal.nouveau(moteur)
	return setmetatable({ _moteur = moteur, _connexions = {}, _attentes = {} }, Signal)
end

function Signal:Connect(fonction)
	-- client : écran qui écoute (nil pour le serveur), voir FirePour
	local connexion = { Connected = true, client = self._moteur._client }
	function connexion.Disconnect()
		connexion.Connected = false
	end
	connexion._f = fonction
	table.insert(self._connexions, connexion)
	return connexion
end

function Signal:Once(fonction)
	local connexion
	connexion = self:Connect(function(...)
		connexion.Disconnect()
		fonction(...)
	end)
	return connexion
end

function Signal:Wait()
	table.insert(self._attentes, coroutine.running())
	return coroutine.yield()
end

-- Message destiné à un seul joueur : les écrans des autres ne le reçoivent pas.
function Signal:FirePour(joueur, ...)
	local toutes = self._connexions
	local siennes = {}
	for _, c in toutes do
		if c.client == nil or c.client == joueur then
			table.insert(siennes, c)
		end
	end
	self._connexions = siennes
	self:Fire(...)
	self._connexions = toutes
end

function Signal:Fire(...)
	for _, c in table.clone(self._connexions) do
		if c.Connected then
			self._moteur:spawn(c._f, ...)
		end
	end
	local attentes = self._attentes
	self._attentes = {}
	for _, co in attentes do
		self._moteur:_reprendre(co, ...)
	end
end

Moteur.Signal = Signal

--------------------------------------------------------------------------------
-- Création
--------------------------------------------------------------------------------

export type Options = {
	studio: boolean?, -- RunService:IsStudio()
	debut: number?, -- os.time() au démarrage
}

function Moteur.nouveau(game, options: Options?)
	local opts = options or {}
	local self = setmetatable({
		game = game,
		studio = opts.studio or false,
		horloge = 0, -- os.clock() virtuel
		debut = opts.debut or 1_760_000_000,
		_appuis = {}, -- [ProximityPrompt] : début de l'appui
		_attente = {}, -- { reveil, co | f, args }
		_signaux = {},
		_callbacks = {},
		_modules = {},
		_guid = 0,
		erreurs = {}, -- erreurs d'exécution des scripts
		journal = {}, -- print/warn des scripts
		datastores = {},
		datastoreEnPanne = false,
		passesPossedes = {}, -- [userId] = { [passId] = true }
		badges = {}, -- [userId] = { [badge] = true }
		badgesDemandes = 0,
		badgesEnPanne = 0, -- prochaines demandes de badge refusées
		departs = {}, -- { place, joueur } : départs vers un autre jeu
		passesEnPanne = 0, -- nombre de prochaines questions « a-t-il ce pass ? » qui échoueront
		invitesAchat = {}, -- appels PromptGamePassPurchase / PromptProductPurchase
		expulses = {}, -- [userId] = message
		avantDeplacement = nil, -- appelée avant que `actionner` place le joueur près d'un objet
		amis = {}, -- ["1-2"] = true : amis Roblox
		fermeture = nil, -- fonction BindToClose
		_maillages = {}, -- [EditableMesh ou EditableImage] = contenu simulé
		mesures = {}, -- AnalyticsService : { joueur, genre, étape ou nom, nom ou valeur }
		evenementsClient = {}, -- FireClient : { joueur, args }
	}, Moteur)
	courant = self
	game.JobId = "serveur-de-test"
	local entrees = game:GetService("UserInputService") -- appareil simulé : un ordinateur
	entrees.TouchEnabled, entrees.KeyboardEnabled = false, true
	local ws = game:GetService("Workspace")
	local camera = ws.CurrentCamera
	if not camera then
		camera = roblox.Instance.new("Camera")
		camera.Parent = ws
		ws.CurrentCamera = camera
	end
	camera.ViewportSize = roblox.Vector2.new(1920, 1080)
	return self
end

function Moteur:maintenant(): number
	return math.floor(self.debut + self.horloge)
end

--------------------------------------------------------------------------------
-- Ordonnanceur
--------------------------------------------------------------------------------

function Moteur:_erreur(contexte: string, message: any, co: thread?)
	local trace = if co then debug.traceback(co, tostring(message)) else tostring(message)
	table.insert(self.erreurs, `{contexte} : {trace}`)
end

function Moteur:_reprendre(co: thread, ...)
	if coroutine.status(co) ~= "suspended" then
		return
	end
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		self:_erreur("script", err, co)
	end
end

function Moteur:spawn(f, ...)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	self:_reprendre(co, ...)
	return co
end

function Moteur:_planifier(delai: number, co: thread?, f: any?, args: { any }?)
	table.insert(self._attente, { reveil = self.horloge + delai, co = co, f = f, args = args or {} })
end

function Moteur:wait(secondes: number?)
	local debut = self.horloge
	local co = coroutine.running()
	self:_planifier(math.max(secondes or 0, 1 / 60), co)
	coroutine.yield()
	return self.horloge - debut
end

-- Exécute tout ce qui est dû à l'instant courant (y compris ce qui se replanifie à 0).
function Moteur:_executerDus()
	for _ = 1, 100000 do
		local indice, meilleur = nil, math.huge
		for i, t in self._attente do
			if t.reveil <= self.horloge + 1e-9 and t.reveil < meilleur then
				indice, meilleur = i, t.reveil
			end
		end
		if not indice then
			return
		end
		local tache = table.remove(self._attente, indice)
		if tache.co then
			self:_reprendre(tache.co, self.horloge)
		else
			self:spawn(tache.f, table.unpack(tache.args))
		end
	end
	error("Boucle infinie dans l'ordonnanceur (une tâche se replanifie sans fin)")
end

-- Avance le temps virtuel de `secondes`, par pas de `pas` (Heartbeat déclenché à chaque pas).
function Moteur:avancer(secondes: number, pas: number?)
	local p = pas or 0.1
	local cible = self.horloge + secondes
	self:_executerDus()
	while self.horloge < cible - 1e-9 do
		local dt = math.min(p, cible - self.horloge)
		self.horloge += dt
		self:_executerDus()
		local rs = self.game:GetService("RunService")
		self:signal(rs, "Heartbeat"):Fire(dt)
		self:signal(rs, "Stepped"):Fire(self.horloge, dt)
		self:signal(rs, "RenderStepped"):Fire(dt)
	end
end

-- Saute un long moment (ex. 1 jour) sans Heartbeat, en exécutant les tâches dans l'ordre.
function Moteur:sauter(secondes: number)
	local cible = self.horloge + secondes
	while true do
		local prochaine = math.huge
		for _, t in self._attente do
			prochaine = math.min(prochaine, t.reveil)
		end
		if prochaine > cible then
			break
		end
		self.horloge = math.max(self.horloge, prochaine)
		self:_executerDus()
	end
	self.horloge = cible
	self:_executerDus()
end

--------------------------------------------------------------------------------
-- Signaux et callbacks par instance
--------------------------------------------------------------------------------

function Moteur:signal(instance, nom: string)
	local parInstance = self._signaux[instance]
	if not parInstance then
		parInstance = {}
		self._signaux[instance] = parInstance
	end
	local s = parInstance[nom]
	if not s then
		s = Signal.nouveau(self)
		parInstance[nom] = s
	end
	return s
end

function Moteur:callback(instance, nom: string)
	local t = self._callbacks[instance]
	return t and t[nom]
end

function Moteur:_definirCallback(instance, nom: string, f)
	self._callbacks[instance] = self._callbacks[instance] or {}
	self._callbacks[instance][nom] = f
end

--------------------------------------------------------------------------------
-- DataStore simulé (copie les valeurs et refuse ce qui n'est pas sérialisable)
--------------------------------------------------------------------------------

local function copieSerialisable(valeur, chemin: string)
	local t = type(valeur)
	if t == "table" then
		local copie = {}
		for k, v in valeur do
			if type(k) ~= "string" and type(k) ~= "number" then
				error(`DataStore : clé non sérialisable ({type(k)}) dans {chemin}`)
			end
			copie[k] = copieSerialisable(v, `{chemin}.{tostring(k)}`)
		end
		return copie
	elseif t == "string" or t == "number" or t == "boolean" or t == "nil" then
		return valeur
	end
	error(`DataStore : valeur non sérialisable ({typeof(valeur)}) dans {chemin}`)
end

function Moteur:_datastore(nom: string)
	local store = self.datastores[nom]
	if store then
		return store
	end
	local moteur = self
	store = { donnees = {}, ecritures = 0 }
	function store.UpdateAsync(magasin, cle, transformation)
		if moteur.datastoreEnPanne then
			error("DataStore indisponible (panne simulée)")
		end
		local nouveau = transformation(copieSerialisable(magasin.donnees[cle], cle), nil)
		if nouveau ~= nil then
			magasin.donnees[cle] = copieSerialisable(nouveau, cle)
			magasin.ecritures += 1
		end
		return nouveau
	end
	function store.GetAsync(magasin, cle)
		if moteur.datastoreEnPanne then
			error("DataStore indisponible (panne simulée)")
		end
		return copieSerialisable(magasin.donnees[cle], cle)
	end
	function store.SetAsync(magasin, cle, valeur)
		if moteur.datastoreEnPanne then
			error("DataStore indisponible (panne simulée)")
		end
		magasin.donnees[cle] = copieSerialisable(valeur, cle)
		magasin.ecritures += 1
	end
	self.datastores[nom] = store
	return store
end

--------------------------------------------------------------------------------
-- Implémentations Lune (événements, callbacks, méthodes de services)
--------------------------------------------------------------------------------

local EVENEMENTS = {
	Players = { "PlayerAdded", "PlayerRemoving" },
	Player = { "CharacterAdded", "CharacterRemoving" },
	MarketplaceService = { "PromptGamePassPurchaseFinished", "PromptProductPurchaseFinished" },
	GuiButton = { "Activated", "MouseButton1Click" },
	BasePart = { "Touched", "TouchEnded" },
	RunService = { "Heartbeat", "RenderStepped", "Stepped" },
	LogService = { "MessageOut" },
	TeleportService = { "TeleportInitFailed" },
	RemoteEvent = { "OnClientEvent", "OnServerEvent" },
	BindableEvent = { "Event" },
	ProximityPrompt = { "Triggered" },
	ProximityPromptService = { "PromptShown", "PromptHidden" },
	UserInputService = { "JumpRequest", "InputBegan", "InputEnded", "InputChanged" },
	Humanoid = { "Died" },
	Instance = { "DescendantAdded", "Destroying", "ChildAdded", "ChildRemoved", "AncestryChanged" },
}

local CALLBACKS = {
	RemoteFunction = { "OnServerInvoke", "OnClientInvoke" },
	BindableFunction = { "OnInvoke" },
	MarketplaceService = { "ProcessReceipt" },
}

local implemente = false
local function implementer()
	if implemente then
		return
	end
	implemente = true

	for classe, noms in EVENEMENTS do
		for _, nom in noms do
			roblox.implementProperty(classe, nom, function(instance)
				return courant:signal(instance, nom)
			end)
		end
	end
	for classe, noms in CALLBACKS do
		for _, nom in noms do
			roblox.implementProperty(classe, nom, function(instance)
				return courant:callback(instance, nom)
			end, function(instance, f)
				courant:_definirCallback(instance, nom, f)
			end)
		end
	end

	local M = roblox.implementMethod
	M("Instance", "WaitForChild", function(instance, nom, delaiMax)
		local limite = delaiMax or 30
		local debut = courant.horloge
		while true do
			local enfant = instance:FindFirstChild(nom)
			if enfant then
				return enfant
			end
			if courant.horloge - debut >= limite then
				if delaiMax then
					return nil
				end
				error(`WaitForChild("{nom}") sur {instance:GetFullName()} : jamais trouvé après {limite} s`)
			end
			courant:wait(0.05)
		end
	end)
	M("DataModel", "BindToClose", function(_, f)
		courant.fermeture = f
	end)
	M("DataStoreService", "GetDataStore", function(_, nom)
		return courant:_datastore(nom)
	end)
	M("DataStoreService", "GetOrderedDataStore", function(_, nom)
		local store = courant:_datastore("trie:" .. nom)
		function store.GetSortedAsync(magasin, croissant, taille)
			local liste = {}
			for cle, valeur in magasin.donnees do
				table.insert(liste, { key = cle, value = valeur })
			end
			table.sort(liste, function(a, b)
				return if croissant then a.value < b.value else a.value > b.value
			end)
			return {
				GetCurrentPage = function()
					return table.move(liste, 1, math.min(taille, #liste), 1, {})
				end,
			}
		end
		return store
	end)
	M("Players", "GetNameFromUserIdAsync", function(_, id)
		return `Joueur{id}`
	end)
	M("Player", "IsFriendsWithAsync", function(joueur, id)
		return courant.amis[`{math.min(joueur.UserId, id)}-{math.max(joueur.UserId, id)}`] == true
	end)
	M("UserInputService", "GetLastInputType", function()
		return roblox.Enum.UserInputType.Touch
	end)
	-- Objets étiquetés, où qu'ils soient. Les pièces n'en portent pas ici : on ne les fouille pas.
	M("CollectionService", "GetTagged", function(_, nom)
		local liste = {}
		local function fouiller(o)
			for _, e in o:GetChildren() do
				if not e:IsA("BasePart") then
					if e:HasTag(nom) then
						table.insert(liste, e)
					end
					fouiller(e)
				end
			end
		end
		fouiller(courant.game:GetService("Workspace"))
		return liste
	end)
	M("Stats", "GetTotalMemoryUsageMb", function()
		return 1200
	end)
	M("RunService", "IsStudio", function()
		return courant.studio
	end)
	M("RunService", "IsServer", function()
		return true
	end)
	M("RunService", "IsClient", function()
		return true
	end)
	M("HttpService", "GenerateGUID", function()
		courant._guid += 1
		return `guid-{courant._guid}`
	end)
	M("Players", "GetPlayers", function(players)
		local liste = {}
		for _, enfant in players:GetChildren() do
			if enfant:IsA("Player") then
				table.insert(liste, enfant)
			end
		end
		return liste
	end)
	M("Players", "GetPlayerByUserId", function(players, userId)
		for _, enfant in players:GetChildren() do
			if enfant:IsA("Player") and enfant.UserId == userId then
				return enfant
			end
		end
		return nil
	end)
	M("Players", "GetPlayerFromCharacter", function(players, modele)
		for _, enfant in players:GetChildren() do
			if enfant:IsA("Player") and modele ~= nil and enfant.Character == modele then
				return enfant
			end
		end
		return nil
	end)
	M("Player", "Kick", function(joueur, message)
		courant.expulses[joueur.UserId] = message or ""
		courant:retirerJoueur(joueur)
	end)
	M("MarketplaceService", "UserOwnsGamePassAsync", function(_, userId, passId)
		if courant.passesEnPanne > 0 then
			courant.passesEnPanne -= 1
			error("Roblox ne répond pas (panne simulée)")
		end
		local possedes = courant.passesPossedes[userId]
		return possedes ~= nil and possedes[passId] == true
	end)
	M("MarketplaceService", "PromptGamePassPurchase", function(_, joueur, passId)
		table.insert(courant.invitesAchat, { type = "pass", joueur = joueur, id = passId })
	end)
	M("MarketplaceService", "PromptProductPurchase", function(_, joueur, produitId)
		table.insert(courant.invitesAchat, { type = "produit", joueur = joueur, id = produitId })
	end)
	M("MarketplaceService", "GetProductInfoAsync", function(_, id)
		return { PriceInRobux = 99, Name = `Article {id}` }
	end)
	-- Badges : donnés une seule fois, comme chez Roblox ; `badgesEnPanne` : prochaines demandes refusées.
	M("BadgeService", "AwardBadgeAsync", function(_, userId, badge)
		courant.badgesDemandes += 1
		if courant.badgesEnPanne > 0 then
			courant.badgesEnPanne -= 1
			error("Too many requests (panne simulée)")
		end
		local eus = courant.badges[userId] or {}
		courant.badges[userId] = eus
		local neuf = not eus[badge]
		eus[badge] = true
		return neuf
	end)
	M("BadgeService", "UserHasBadgeAsync", function(_, userId, badge)
		return courant.badges[userId] ~= nil and courant.badges[userId][badge] == true
	end)
	M("TeleportService", "TeleportAsync", function(_, place, joueurs)
		table.insert(courant.departs, { place = place, joueur = joueurs[1] })
	end)
	M("AnalyticsService", "LogOnboardingFunnelStepEvent", function(_, joueur, etape, nom)
		table.insert(courant.mesures, { joueur = joueur, etape = etape, nom = nom })
	end)
	M("AnalyticsService", "LogCustomEvent", function(_, joueur, nom, valeur)
		table.insert(courant.mesures, { joueur = joueur, nom = nom, valeur = valeur })
	end)
	M("RemoteEvent", "FireClient", function(remote, joueur, ...)
		table.insert(courant.evenementsClient, { joueur = joueur, args = table.pack(...) })
		courant:signal(remote, "OnClientEvent"):FirePour(joueur, ...)
	end)
	M("RemoteEvent", "FireAllClients", function(remote, ...)
		table.insert(courant.evenementsClient, { args = table.pack(...) }) -- joueur absent : pour tous
		courant:signal(remote, "OnClientEvent"):Fire(...)
	end)
	M("RemoteEvent", "FireServer", function(remote, ...)
		local joueur = courant.game:GetService("Players").LocalPlayer
		courant:signal(remote, "OnServerEvent"):Fire(joueur, ...)
	end)
	M("RemoteFunction", "InvokeServer", function(remote, ...)
		local f = courant:callback(remote, "OnServerInvoke")
		if not f then
			error("InvokeServer : OnServerInvoke non défini côté serveur")
		end
		local joueur = courant.game:GetService("Players").LocalPlayer
		return f(joueur, ...)
	end)
	M("BindableEvent", "Fire", function(b, ...)
		courant:signal(b, "Event"):Fire(...)
	end)
	-- Position d'un modèle = celle de sa pièce principale (HumanoidRootPart pour un personnage).
	local function pivot(modele)
		return modele.PrimaryPart
			or modele:FindFirstChild("HumanoidRootPart")
			or modele:FindFirstChildWhichIsA("BasePart", true)
	end
	M("Model", "GetPivot", function(modele)
		return pivot(modele).CFrame
	end)
	M("Model", "PivotTo", function(modele, cf)
		local racine = pivot(modele)
		if not modele:FindFirstChildOfClass("Humanoid") then -- comme dans Roblox, tout le modèle se déplace
			local vers = cf * racine.CFrame:Inverse()
			for _, p in modele:GetDescendants() do
				if p ~= racine and p:IsA("BasePart") then
					p.CFrame = vers * p.CFrame
				end
			end
		end
		racine.CFrame = cf
	end)
	M("Player", "LoadCharacterAsync", function(joueur)
		assert(not (courant.refusePersonnage and courant.refusePersonnage()), "personnage refusé (essai)")
		courant:_nouveauPersonnage(joueur)
	end)
	M("Player", "RequestStreamAroundAsync", function() end)
	-- Touche E tenue puis relâchée par un script client ; joueur seul en jeu.
	M("ProximityPrompt", "InputHoldBegin", function(invite)
		courant._appuis[invite] = courant.horloge
	end)
	M("ProximityPrompt", "InputHoldEnd", function(invite)
		local debut = courant._appuis[invite]
		courant._appuis[invite] = nil
		if debut and invite.Enabled and courant.horloge - debut >= invite.HoldDuration then
			courant:signal(invite, "Triggered"):Fire(courant.game:GetService("Players"):GetPlayers()[1])
		end
	end)
	-- Seul l'ordre est retenu : la physique n'est pas simulée, aux tests de déplacer le personnage.
	M("Humanoid", "MoveTo", function(humanoide, point)
		humanoide.WalkToPoint = point
	end)
	M("Humanoid", "ChangeState", function() end)
	M("Humanoid", "TakeDamage", function(humanoide, degats)
		if humanoide.Health > 0 then
			humanoide.Health = math.max(0, humanoide.Health - degats)
			if humanoide.Health == 0 then
				courant:signal(humanoide, "Died"):Fire()
			end
		end
	end)
	M("Humanoid", "GetState", function()
		return roblox.Enum.HumanoidStateType.Running
	end)
	-- Terrain : on vérifie le format de WriteVoxels (tableaux [x][y][z], région sur la grille
	-- de 4 studs) et on compte ; le contenu, lui, est vérifié par les tests du relief.
	M("Terrain", "WriteVoxels", function(_, region, resolution, materiaux, occupations)
		assert(not (courant.refuseSol and courant.refuseSol()), "WriteVoxels refusé (essai)")
		assert(resolution == 4, "WriteVoxels : la résolution doit être 4")
		local t, c = region.Size / 4, region.CFrame.Position - region.Size / 2
		for _, v in { t.X, t.Y, t.Z, c.X / 4, c.Y / 4, c.Z / 4 } do
			assert(math.abs(v - math.round(v)) < 1e-3, "WriteVoxels : région hors de la grille")
		end
		for _, tableau in { materiaux, occupations } do
			assert(#tableau == t.X and #tableau[1] == t.Y and #tableau[1][1] == t.Z, "WriteVoxels : dimensions fausses")
		end
		assert(typeof(materiaux[1][1][1]) == "EnumItem", "WriteVoxels : matériau invalide")
		courant.voxels = (courant.voxels or 0) + t.X * t.Y * t.Z
		-- `moteur.solReel = function(remplissage)` : hauteur (en cubes) que Roblox donnerait à un cube rempli
		-- ainsi, posé sur un cube plein. Les rayons trouvent alors le sol écrit, pas celui de `moteur.sol`.
		if courant.solReel then
			courant._colonnes = courant._colonnes or {}
			for a = 1, t.X do
				for b = 1, t.Z do
					local haut
					for k = t.Y, 1, -1 do
						local v = occupations[a][k][b]
						if v > 0 and materiaux[a][k][b].Name ~= "Water" then
							haut = c.Y + (k - 1 + (if v == 1 then 1 + courant.solReel(0) else courant.solReel(v))) * 4
							break
						end
					end
					courant._colonnes[`{c.X / 4 + a - 1},{c.Z / 4 + b - 1}`] = haut
				end
			end
		end
	end)
	M("Terrain", "SetMaterialColor", function(_, materiau, couleur)
		assert(typeof(materiau) == "EnumItem" and typeof(couleur) == "Color3", "SetMaterialColor : arguments invalides")
	end)
	-- Rayon vers le bas : le test peut fournir la hauteur du sol (moteur.sol = function(x, z)).
	M("Workspace", "Raycast", function(_, origine, direction)
		local h = courant.sol and courant.sol(origine.X, origine.Z)
		if courant._colonnes then
			h = courant._colonnes[`{math.floor(origine.X / 4)},{math.floor(origine.Z / 4)}`]
		end
		if not h or h > origine.Y or h < origine.Y + direction.Y then
			return nil
		end
		return {
			Position = roblox.Vector3.new(origine.X, h, origine.Z),
			Normal = roblox.Vector3.new(0, 1, 0),
			Material = roblox.Enum.Material.Grass,
		}
	end)
	-- Modèles 3D fabriqués en jeu : refusés par défaut, comme dans un jeu publié sans le réglage
	-- « Allow Mesh / Image APIs ». `moteur.modeles3d = true` les autorise et vérifie leur format.
	local function maillage(e)
		local d = courant._maillages[e]
		assert(d, "EditableMesh : maillage inconnu ou détruit")
		return d
	end
	M("AssetService", "CreateEditableMesh", function()
		assert(courant.modeles3d, "Mesh / Image APIs non autorisées")
		local e = roblox.Instance.new("EditableMesh")
		courant._maillages[e] = { v = {}, n = 0, u = 0, c = 0, f = 0 }
		return e
	end)
	M("EditableMesh", "AddVertex", function(e, p)
		local d = maillage(e)
		table.insert(d.v, p)
		assert(#d.v <= 60000, "EditableMesh : plus de 60 000 sommets")
		return #d.v
	end)
	for nom, champ in { AddNormal = "n", AddUV = "u", AddColor = "c" } do
		M("EditableMesh", nom, function(e, valeur)
			assert(typeof(valeur) == ({ n = "Vector3", u = "Vector2", c = "Color3" })[champ], `{nom} : type faux`)
			local d = maillage(e)
			d[champ] += 1
			return d[champ]
		end)
	end
	M("EditableMesh", "AddTriangle", function(e, a, b, c)
		local d = maillage(e)
		assert(d.v[a] and d.v[b] and d.v[c], "AddTriangle : sommet inconnu")
		d.f += 1
		assert(d.f <= 20000, "EditableMesh : plus de 20 000 triangles")
		return d.f
	end)
	for nom, champ in { SetFaceNormals = "n", SetFaceUVs = "u", SetFaceColors = "c" } do
		M("EditableMesh", nom, function(e, face, ids)
			local d = maillage(e)
			assert(face <= d.f and #ids == 3, `{nom} : face invalide`)
			for _, id in ids do
				assert(id >= 1 and id <= d[champ], `{nom} : identifiant inconnu`)
			end
		end)
	end
	M("AssetService", "CreateMeshPartAsync", function(_, contenu)
		local d = maillage(contenu.Object)
		assert(d.f > 0, "CreateMeshPartAsync : maillage vide")
		local mini, maxi = d.v[1], d.v[1]
		for _, p in d.v do
			mini, maxi = mini:Min(p), maxi:Max(p)
		end
		local piece = roblox.Instance.new("MeshPart")
		piece.Size = maxi - mini
		courant.triangles3d = (courant.triangles3d or 0) + d.f
		return piece
	end)
	M("AssetService", "CreateDataModelContentAsync", function(_, contenu)
		maillage(contenu.Object)
		return roblox.Enum.CreateContentResult.Success, contenu
	end)
	M("AssetService", "CreateEditableImage", function(_, options)
		assert(courant.modeles3d, "Mesh / Image APIs non autorisées")
		local i = roblox.Instance.new("EditableImage")
		courant._maillages[i] = options.Size
		return i
	end)
	M("EditableImage", "WritePixelsBuffer", function(i, position, taille, tampon)
		local reel = courant._maillages[i]
		assert(position.X + taille.X <= reel.X and position.Y + taille.Y <= reel.Y, "WritePixelsBuffer : hors image")
		assert(buffer.len(tampon) == taille.X * taille.Y * 4, "WritePixelsBuffer : taille du tampon")
	end)
	M("AssetService", "CreateSurfaceAppearanceAsync", function(_, cartes)
		for _, contenu in cartes do
			assert(courant._maillages[contenu.Object], "CreateSurfaceAppearanceAsync : image inconnue")
		end
		return roblox.Instance.new("SurfaceAppearance")
	end)
	M("ParticleEmitter", "Emit", function() end)
	M("Sound", "Play", function() end)
	M("Sound", "Stop", function() end)
	M("TweenService", "Create", function(_, instance, infos, objectifs)
		local tween = { Completed = Signal.nouveau(courant), PlaybackState = "Begin" }
		function tween.Play()
			for propriete, valeur in objectifs do
				instance[propriete] = valeur
			end
			courant:_planifier(infos.Time or 0, nil, function()
				tween.Completed:Fire("Completed")
			end)
		end
		function tween.Cancel() end
		function tween.Pause() end
		return tween
	end)
end

--------------------------------------------------------------------------------
-- Environnement des scripts
--------------------------------------------------------------------------------

local TweenInfoShim = {
	new = function(temps, style, direction, repetitions, inverse, delai)
		return {
			Time = temps or 1,
			EasingStyle = style,
			EasingDirection = direction,
			RepeatCount = repetitions or 0,
			Reverses = inverse or false,
			DelayTime = delai or 0,
		}
	end,
}

function Moteur:_environnement(script)
	if not self._base then
		local moteur = self
		local base = rbxenv.creer({ silencieux = true })
		base.game = self.game
		base.workspace = self.game:GetService("Workspace")
		base.Workspace = base.workspace
		base.TweenInfo = TweenInfoShim
		base.RaycastParams = {
			new = function()
				return {}
			end,
		}
		base.task = {
			wait = function(s)
				return moteur:wait(s)
			end,
			spawn = function(f, ...)
				return moteur:spawn(f, ...)
			end,
			defer = function(f, ...)
				moteur:_planifier(0, nil, f, table.pack(...))
			end,
			delay = function(s, f, ...)
				moteur:_planifier(s or 0, nil, f, table.pack(...))
			end,
			cancel = function() end,
		}
		base.wait = base.task.wait
		base.version = function()
			return "simulé"
		end
		base.os = setmetatable({
			time = function(t)
				if t then
					return os.time(t)
				end
				return moteur:maintenant()
			end,
			clock = function()
				return moteur.horloge
			end,
		}, { __index = os })
		base.tick = function()
			return moteur.debut + moteur.horloge
		end
		base.time = base.os.clock
		local function journaliser(prefixe, ...)
			local morceaux = table.pack(...)
			local textes = {}
			for i = 1, morceaux.n do
				textes[i] = tostring(morceaux[i])
			end
			table.insert(moteur.journal, prefixe .. table.concat(textes, " "))
		end
		base.print = function(...)
			journaliser("", ...)
		end
		base.warn = function(...)
			journaliser("[warn] ", ...)
		end
		base.require = function(module)
			return moteur:requerir(module)
		end
		self._base = base
	end
	-- luau.load de Lune ne suit pas la métatable de l'environnement : on copie les champs.
	local env = table.clone(self._base)
	env.script = script
	return env
end

function Moteur:requerir(module)
	if typeof(module) ~= "Instance" or not module:IsA("ModuleScript") then
		error(`require attend un ModuleScript, reçu {typeof(module)}`)
	end
	local cache = self._modules[module]
	if cache then
		return cache.valeur
	end
	local fonction =
		luau.load(module.Source, { debugName = module:GetFullName(), environment = self:_environnement(module) })
	local valeur = fonction()
	self._modules[module] = { valeur = valeur }
	return valeur
end

function Moteur:executer(script)
	local fonction =
		luau.load(script.Source, { debugName = script:GetFullName(), environment = self:_environnement(script) })
	local co = coroutine.create(fonction)
	local ok, err = coroutine.resume(co)
	if not ok then
		self:_erreur(script:GetFullName(), err, co)
	end
end

-- Exécute un script d'essai (Luau Execution) jusqu'au bout et renvoie sa valeur.
function Moteur:evaluer(source: string, nom: string)
	local resultat, fini
	local co = coroutine.create(function()
		local f = luau.load(source, { debugName = nom, environment = self:_environnement(nil) })
		resultat, fini = f(), true
	end)
	self:_reprendre(co)
	for _ = 1, 4000 do
		if fini or #self.erreurs > 0 then
			break
		end
		self:avancer(0.1, 0.1)
	end
	if not fini then
		error(self.erreurs[1] or `{nom} : jamais terminé`)
	end
	return resultat
end

-- Lance les Scripts serveur (comme Roblox : ServerScriptService et Workspace).
function Moteur:demarrerServeur()
	for _, conteneur in { self.game:GetService("ServerScriptService"), self.game:GetService("Workspace") } do
		for _, s in conteneur:GetDescendants() do
			if s.ClassName == "Script" then
				self:executer(s)
			end
		end
	end
	self:avancer(0.5)
end

--------------------------------------------------------------------------------
-- Joueurs
--------------------------------------------------------------------------------

-- Personnage minimal : une pièce racine (pour les contacts) et un Humanoid en vie.
function Moteur:_creerPersonnage(nom: string)
	local perso = roblox.Instance.new("Model")
	perso.Name = nom
	local racine = roblox.Instance.new("Part")
	racine.Name = "HumanoidRootPart"
	racine.AssemblyLinearVelocity = roblox.Vector3.new() -- pas de valeur par défaut dans Lune
	racine.Parent = perso
	local humanoide = roblox.Instance.new("Humanoid")
	humanoide.MaxHealth = 100
	humanoide.Health = 100
	humanoide.MoveDirection = roblox.Vector3.new()
	humanoide.FloorMaterial = roblox.Enum.Material.Grass -- pas de physique : toujours de l'herbe
	humanoide.Parent = perso
	perso.Parent = self.game:GetService("Workspace")
	return perso
end

-- Taille de l'écran du joueur (Camera.ViewportSize), en pixels.
function Moteur:ecran(large: number, haut: number)
	self.game:GetService("Workspace").CurrentCamera.ViewportSize = roblox.Vector2.new(large, haut)
end

-- `langue` : langue du compte Roblox (Player.LocaleId), français par défaut dans les tests.
function Moteur:ajouterJoueur(nom: string, userId: number, langue: string?)
	local players = self.game:GetService("Players")
	local joueur = roblox.Instance.new("Player")
	joueur.Name = nom
	joueur.UserId = userId
	joueur.DisplayName = nom
	joueur.LocaleId = langue or "fr-fr"
	roblox.Instance.new("PlayerGui").Parent = joueur

	local perso = self:_creerPersonnage(nom)
	joueur.Character = perso

	joueur.Parent = players
	self:signal(players, "PlayerAdded"):Fire(joueur)

	-- Scripts clients (StarterPlayerScripts), avec ce joueur comme LocalPlayer.
	players.LocalPlayer = joueur
	local starter = self.game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	if starter then
		local scripts = {}
		for _, s in starter:GetDescendants() do
			if s.ClassName == "LocalScript" then
				table.insert(scripts, s)
			end
		end
		if self.ordreEcrans then -- Roblox ne garantit aucun ordre : un essai peut en imposer un autre
			self.ordreEcrans(scripts)
		end
		for _, s in scripts do
			self._client = joueur
			self:executer(s)
			self._client = nil
		end
	end
	self:avancer(0.5)
	return joueur
end

function Moteur:retirerJoueur(joueur)
	local players = self.game:GetService("Players")
	if joueur.Parent ~= players then
		return
	end
	self:signal(players, "PlayerRemoving"):Fire(joueur)
	joueur.Parent = nil
	if joueur.Character then
		joueur.Character.Parent = nil
	end
end

-- Simule l'arrêt du serveur (appelle la fonction BindToClose).
function Moteur:fermer()
	if self.fermeture then
		self:spawn(self.fermeture)
		self:avancer(30, 0.5)
	end
end

-- Simule un achat de Developer Product : appelle ProcessReceipt comme Roblox.
function Moteur:recu(joueur, produitId: number, purchaseId: string)
	local ms = self.game:GetService("MarketplaceService")
	local f = self:callback(ms, "ProcessReceipt")
	if not f then
		error("ProcessReceipt n'est pas défini")
	end
	local resultat
	self:spawn(function()
		resultat = f({
			PlayerId = joueur.UserId,
			ProductId = produitId,
			PurchaseId = purchaseId,
			CurrencySpent = 99,
			PlaceIdWherePurchased = 1,
		})
	end)
	-- ProcessReceipt peut attendre (sauvegarde, nouvelles tentatives) : on patiente jusqu'à 60 s.
	local debut = self.horloge
	while resultat == nil and self.horloge - debut < 60 do
		self:avancer(0.5, 0.5)
	end
	return resultat
end

-- Simule l'achat d'un Game Pass (le joueur le possède désormais + événement).
function Moteur:acheterPass(joueur, passId: number)
	self.passesPossedes[joueur.UserId] = self.passesPossedes[joueur.UserId] or {}
	self.passesPossedes[joueur.UserId][passId] = true
	self:signal(self.game:GetService("MarketplaceService"), "PromptGamePassPurchaseFinished"):Fire(joueur, passId, true)
	self:avancer(0.2)
end

-- Clic sur un bouton d'interface.
function Moteur:cliquer(bouton)
	self:signal(bouton, "Activated"):Fire()
	self:avancer(0.2)
end

-- Réapparition : l'ancien personnage disparaît, un nouveau arrive (CharacterAdded).
function Moteur:_nouveauPersonnage(joueur)
	local ancien = joueur.Character
	if ancien then
		self:signal(joueur, "CharacterRemoving"):Fire(ancien)
		ancien:Destroy()
	end
	local perso = self:_creerPersonnage(joueur.Name)
	joueur.Character = perso
	self:signal(joueur, "CharacterAdded"):Fire(perso)
	return perso
end

function Moteur:reapparaitre(joueur)
	local perso = self:_nouveauPersonnage(joueur)
	self:avancer(0.5)
	return perso
end

-- Appui sur un bouton d'action (ProximityPrompt), le joueur se tenant à côté.
function Moteur:actionner(piece, joueur)
	local invite = piece:FindFirstChildOfClass("ProximityPrompt")
	assert(invite and invite.Enabled, `pas de bouton d'action actif sur {piece.Name}`)
	if self.avantDeplacement then
		self.avantDeplacement(joueur)
	end
	joueur.Character:PivotTo(roblox.CFrame.new(piece.CFrame.Position + roblox.Vector3.new(3, 0, 0)))
	self:signal(invite, "Triggered"):Fire(joueur)
	self:avancer(0.1)
end

-- Message envoyé au serveur par un joueur précis (FireServer n'utilise que LocalPlayer).
function Moteur:demander(remote, joueur, ...)
	self:signal(remote, "OnServerEvent"):Fire(joueur, ...)
	self:avancer(0.1)
end

-- Contact d'une partie du personnage avec une pièce.
function Moteur:toucher(piece, joueur)
	self:signal(piece, "Touched"):Fire(joueur.Character:FindFirstChild("HumanoidRootPart"))
	self:avancer(0.2)
end

-- Recherche récursive d'un descendant par nom (dans l'interface, par exemple).
function Moteur.trouver(racine, predicat: (any) -> boolean)
	for _, d in racine:GetDescendants() do
		if predicat(d) then
			return d
		end
	end
	return nil
end

implementer()

return Moteur
