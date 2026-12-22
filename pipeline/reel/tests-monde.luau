--[[
	Tests dans le VRAI moteur Roblox d'un monde ouvert (mondes/definitions/<nom>.luau),
	via l'API Open Cloud « Luau Execution » :
	    python3 pipeline/opencloud.py tester --map <nom-du-monde>

	Même environnement et mêmes limites que pipeline/reel/tests-parcours.luau : la physique ne
	tourne pas, les scripts de la place ne démarrent pas d'eux-mêmes et il n'y a pas de joueur.
	On vérifie donc ici ce que le moteur simulé ne peut pas garantir :
	- le relief calculé par Roblox est le même que celui de la construction (sinon les maisons
	  flottent ou s'enfoncent) ;
	- le vrai Terrain accepte nos blocs, nos matériaux, nos couleurs, et en combien de temps ;
	- un joueur a un vrai sol sous les pieds au départ et dans chaque lieu proche ;
	- arbres et rochers se fabriquent vraiment (EditableMesh, EditableImage) ;
	- chaque module du serveur se charge sans erreur.
	La partie jouée reste couverte par pipeline/tests/mondes.test.luau, dans le moteur simulé.

	Avant l'envoi, opencloud.py remplace la ligne marquée --@@ATTENDU@@ par les chiffres du
	rapport du validateur, la version et la place attendues.

	Statuts : ok, echec, ignore (« ignore » = impossible à vérifier ici ; ce n'est PAS réussi).
]]

local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ATTENDU = nil --@@ATTENDU@@

local RAYON_ACCUEIL = 420 -- comme dans mondes/moteur/Jeu.server.luau
local TEMPS_MAX = 150 -- secondes de calcul du relief ; la tâche entière est limitée à 300

local tests = {}
local mesures = {}

local function verificateur()
	local t = {}
	function t.egal(obtenu, attendu)
		if obtenu ~= attendu then
			error(`attendu {tostring(attendu)}, obtenu {tostring(obtenu)}`, 2)
		end
	end
	function t.vrai(v)
		if not v then
			error(`attendu vrai, obtenu {tostring(v)}`, 2)
		end
	end
	return t
end

local IGNORE = "__ignore__"

local function ignorer(raison: string)
	error({ [IGNORE] = raison }, 0)
end

local function lancer(groupe: string, nom: string, fonction: (any) -> string?)
	local ok, resultat = pcall(fonction, verificateur())
	local statut, detail = "ok", nil
	if ok then
		detail = resultat
	elseif type(resultat) == "table" and resultat[IGNORE] then
		statut, detail = "ignore", resultat[IGNORE]
	else
		statut, detail = "echec", tostring(resultat)
	end
	table.insert(tests, { groupe = groupe, nom = nom, statut = statut, detail = detail })
	print(`[{statut}] {groupe} — {nom}{if detail then " : " .. detail else ""}`)
end

local function arrondi(x: number, decimales: number): number
	local m = 10 ^ decimales
	return math.floor(x * m + 0.5) / m
end

local erreursJournal = {}
local connexion = LogService.MessageOut:Connect(function(message, genre)
	if genre == Enum.MessageType.MessageError then
		table.insert(erreursJournal, message)
	end
end)

mesures.versionMoteur = version()
mesures.placeVersion = game.PlaceVersion
print(`Moteur Roblox {version()} — place {game.PlaceId}, version {game.PlaceVersion}`)

local monde = workspace:FindFirstChild("Monde")
local serveur = ServerScriptService:FindFirstChild("Monde")
local R, Definition

--------------------------------------------------------------------------------
-- 1. La place chargée par Roblox est bien celle construite par le pipeline
--------------------------------------------------------------------------------

lancer("Place", "c'est la version qui vient d'être envoyée", function(t)
	if ATTENDU and ATTENDU.placeId then
		t.egal(game.PlaceId, ATTENDU.placeId)
	end
	if ATTENDU and ATTENDU.placeVersion then
		t.egal(game.PlaceVersion, ATTENDU.placeVersion)
	end
	return `place {game.PlaceId}, version {game.PlaceVersion}`
end)

lancer("Place", "le monde est là, avec ses dossiers, ses scripts et sa propre sauvegarde", function(t)
	t.vrai(monde and serveur)
	for _, nom in { "Jeu", "Arbres", "Bords", "Depart" } do
		t.vrai(monde:FindFirstChild(nom))
	end
	for _, nom in { "Relief", "Definition", "Mode", "Contenu", "Paroles", "Parcours", "Histoires", "Systemes", "Jeu" } do
		t.vrai(serveur:FindFirstChild(nom))
	end
	for _, nom in { "MondeNature", "MondeMessages", "MondeEcran" } do
		t.vrai(ReplicatedStorage:FindFirstChild(nom))
	end
	Definition = require(serveur.Definition)
	if ATTENDU and ATTENDU.nom then
		t.egal(Definition.nom, ATTENDU.nom)
	end
	local configuration = require(ReplicatedStorage.Partage.Configuration)
	t.egal(configuration.NOM_DATASTORE, `Monde_{Definition.nom}_v1`)
	local enVente = 0
	for _, liste in { configuration.PASSES, configuration.PRODUITS } do
		for _, a in liste do
			enVente += if a.id ~= 0 then 1 else 0
		end
	end
	return `{Definition.titre} — mode {Definition.mode}, {enVente} article(s) en vente`
end)

lancer("Place", "nombre de pièces et de lumières identique au fichier construit", function(_)
	if not ATTENDU or not ATTENDU.pieces then
		ignorer("pas de rapport du validateur pour ce monde")
	end
	local compte = { pieces = 0, lumieres = 0 }
	for _, nomService in { "Workspace", "Lighting", "ReplicatedStorage", "ServerScriptService", "ServerStorage" } do
		for _, objet in game:GetService(nomService):GetDescendants() do
			if objet:IsA("BasePart") and not objet:IsA("Terrain") then
				compte.pieces += 1
			elseif objet:IsA("Light") then
				compte.lumieres += 1
			end
		end
	end
	for cle, valeur in compte do
		mesures[cle] = valeur
		if ATTENDU[cle] ~= valeur then
			error(`{cle} : {valeur} dans Roblox, {ATTENDU[cle]} d'après le validateur`)
		end
	end
	return `{compte.pieces} pièces, {compte.lumieres} lumières`
end)

lancer("Place", "lumière du monde en place", function(t)
	for _, classe in { "Atmosphere", "ColorCorrectionEffect", "BloomEffect", "Sky" } do
		t.vrai(Lighting:FindFirstChildOfClass(classe))
	end
	t.vrai(workspace.Terrain:FindFirstChildOfClass("Clouds"))
	t.vrai(math.abs(Lighting.ClockTime - Definition.lumiere.heure) < 0.01)
	return `heure {arrondi(Lighting.ClockTime, 2)}`
end)

--------------------------------------------------------------------------------
-- 2. Scripts : chaque module se charge
--------------------------------------------------------------------------------

lancer("Scripts", "chaque module du serveur se charge sans erreur", function(_)
	local modules = { serveur.Mode, serveur.Contenu, serveur.Paroles, serveur.Parcours, serveur.Histoires }
	for _, m in serveur.Systemes:GetChildren() do
		table.insert(modules, m)
	end
	local rates = {}
	for _, m in modules do
		local ok, err = pcall(require, m)
		if not ok then
			table.insert(rates, `{m.Name} : {err}`)
		end
	end
	if #rates > 0 then
		error(table.concat(rates, " | "))
	end
	return `{#modules} modules`
end)

lancer("Scripts", "les fonctions de Roblox dont le jeu dépend existent", function(_)
	local absentes = {}
	for _, l in
		{
			{ "MarketplaceService", "GetProductInfoAsync" },
			{ "MarketplaceService", "PromptGamePassPurchase" },
			{ "MarketplaceService", "PromptProductPurchase" },
			{ "MarketplaceService", "UserOwnsGamePassAsync" },
			{ "AssetService", "CreateEditableMesh" },
			{ "AssetService", "CreateEditableImage" },
			{ "AssetService", "CreateMeshPartAsync" },
			{ "AssetService", "CreateSurfaceAppearanceAsync" },
			{ "AssetService", "CreateDataModelContentAsync" },
			{ "AnalyticsService", "LogOnboardingFunnelStepEvent" },
			{ "AnalyticsService", "LogCustomEvent" },
		}
	do
		local ok, f = pcall(function()
			return (game:GetService(l[1]) :: any)[l[2]]
		end)
		if not ok or type(f) ~= "function" then
			table.insert(absentes, `{l[1]}:{l[2]}`)
		end
	end
	if #absentes > 0 then
		error("absentes : " .. table.concat(absentes, ", "))
	end
	return "toutes présentes"
end)

--------------------------------------------------------------------------------
-- 3. Relief : même calcul ici qu'à la construction, et vrai Terrain
--------------------------------------------------------------------------------

lancer("Relief", "calculé par Roblox, il est le même qu'à la construction", function(_)
	local debut = os.clock()
	R = require(serveur.Relief).nouveau(Definition)
	require(serveur.Parcours).merveilles(R)
	mesures.secondesPreparation = arrondi(os.clock() - debut, 2)
	local ici, la = R.empreinte(), monde:GetAttribute("Empreinte")
	mesures.empreinte = ici
	if math.abs(ici - la) > 1 then
		error(`empreinte {ici} dans Roblox, {la} à la construction : maisons et sol ne coïncideraient pas`)
	end
	return `empreinte {ici}, écart {arrondi(math.abs(ici - la), 1)}, préparé en {mesures.secondesPreparation} s`
end)

lancer("Relief", "couleurs du sol acceptées par le vrai Terrain", function(_)
	local acceptees, refusees = 0, {}
	for nom, c in Definition.couleurs or {} do
		local ok = pcall(function()
			workspace.Terrain:SetMaterialColor(Enum.Material[nom], Color3.fromRGB(c[1], c[2], c[3]))
		end)
		if ok then
			acceptees += 1
		else
			table.insert(refusees, nom)
		end
	end
	mesures.couleursRefusees = table.concat(refusees, ", ")
	if #refusees > 0 then
		error(`refusées, le sol gardera la couleur de Roblox : {table.concat(refusees, ", ")}`)
	end
	return `{acceptees} matériaux recolorés`
end)

local ecrit = 0 -- rayon vraiment écrit autour du départ

lancer("Relief", "le vrai Terrain accepte les blocs autour du départ ; temps mesuré", function(t)
	local palette = setmetatable({}, {
		__index = function(p, nom)
			local m = (Enum.Material :: any)[nom]
			rawset(p, nom, m)
			return m
		end,
	})
	local terrain = workspace.Terrain
	local d = R.lieux.depart
	local debut, tranche = os.clock(), os.clock()
	local blocs = 0
	for _, o in R.ordre(d.x, d.z) do
		if o.d > RAYON_ACCUEIL * RAYON_ACCUEIL or os.clock() - debut > TEMPS_MAX then
			break
		end
		local b = R.bloc(o.i, o.j, palette)
		terrain:WriteVoxels(
			Region3.new(Vector3.new(b.x, b.y, b.z), Vector3.new(b.x + b.nx * 4, b.y + b.ny * 4, b.z + b.nz * 4)),
			4,
			b.matieres,
			b.occupations
		)
		blocs += 1
		ecrit = math.sqrt(o.d)
		if os.clock() - tranche > 0.05 then
			task.wait()
			tranche = os.clock()
		end
	end
	local duree = os.clock() - debut
	mesures.blocsEcrits, mesures.secondesRelief = blocs, arrondi(duree, 1)
	mesures.millisecondesParBloc = arrondi(duree / math.max(1, blocs) * 1000, 1)
	t.vrai(blocs > 0)
	if ecrit < RAYON_ACCUEIL * 0.85 then
		error(`{blocs} blocs seulement en {arrondi(duree, 0)} s : le joueur attendrait trop longtemps`)
	end
	return `{blocs} blocs en {arrondi(duree, 1)} s (le joueur apparaît après ce délai)`
end)

local function sousLeCiel(x, z)
	local parametres = RaycastParams.new()
	parametres.FilterType = Enum.RaycastFilterType.Include
	parametres.FilterDescendantsInstances = { workspace.Terrain }
	parametres.IgnoreWater = true
	return workspace:Raycast(Vector3.new(x, 1200, z), Vector3.new(0, -2000, 0), parametres)
end

lancer("Relief", "un vrai sol sous le point d'apparition", function(t)
	local p = monde.Depart.CFrame.Position
	local parametres = RaycastParams.new()
	parametres.FilterType = Enum.RaycastFilterType.Exclude
	parametres.FilterDescendantsInstances = { monde.Depart }
	parametres.RespectCanCollide = true
	local touche = workspace:Raycast(p + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), parametres)
	t.vrai(touche)
	local chute = p.Y - touche.Position.Y
	if chute > 8 then
		error(`le joueur tomberait de {arrondi(chute, 1)} studs`)
	end
	return `sol à {arrondi(chute, 1)} studs sous le point`
end)

lancer("Relief", "le sol de chaque lieu proche est au niveau prévu : les maisons sont posées", function(_)
	local d = R.lieux.depart
	local vus, pire, pireLieu = 0, 0, "aucun"
	for _, l in R.lieux do
		if math.sqrt((l.x - d.x) ^ 2 + (l.z - d.z) ^ 2) + l.r < ecrit then
			local touche = sousLeCiel(l.x, l.z)
			if not touche then
				error(`aucun sol à {l.cle}`)
			end
			local ecart = math.abs(touche.Position.Y - R.hauteur(l.x, l.z))
			vus += 1
			if ecart > pire then
				pire, pireLieu = ecart, l.cle
			end
		end
	end
	mesures.ecartSol = arrondi(pire, 2)
	if vus == 0 then
		ignorer("aucun lieu entier dans la zone écrite")
	end
	if pire > 3 then
		error(`{pireLieu} : sol réel à {arrondi(pire, 1)} studs du niveau prévu`)
	end
	return `{vus} lieu(x), écart le plus grand {arrondi(pire, 2)} stud(s)`
end)

--------------------------------------------------------------------------------
-- 4. Nature en 3D : fabriquée par Roblox
--------------------------------------------------------------------------------

lancer("Nature", "un maillage et une image se fabriquent ici", function(t)
	local ok, maillage = pcall(function()
		return AssetService:CreateEditableMesh()
	end)
	if not ok or not maillage then
		ignorer(`EditableMesh refusé dans cet environnement : {tostring(maillage)}`)
	end
	maillage:Destroy()
	local okImage, image = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(8, 8) })
	end)
	if not okImage or not image then
		ignorer(`EditableImage refusé dans cet environnement : {tostring(image)}`)
	end
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(8, 8), buffer.create(8 * 8 * 4))
	t.vrai(true)
	return "acceptés (réglage « Allow Mesh / Image APIs » à vérifier aussi pour les joueurs)"
end)

lancer("Nature", "chaque arbre, rocher et plante du monde devient une vraie pièce", function(_)
	local Nature = require(ReplicatedStorage.MondeNature.Nature)
	local catalogue = Nature.catalogue(Definition).modeles
	local faits, triangles, rates = 0, 0, {}
	local debut = os.clock()
	for nom, m in catalogue do
		if os.clock() - debut > 60 then
			break
		end
		local ok, err = pcall(function()
			for _, maille in Nature.modele(m, 3) do -- le moins détaillé : même code, moins long
				local e = AssetService:CreateEditableMesh()
				local s = {}
				for k = 1, maille.nb do
					local a = k * 3
					s[k] = e:AddVertex(Vector3.new(maille.p[a - 2], maille.p[a - 1], maille.p[a]))
				end
				for k = 1, #maille.t, 3 do
					e:AddTriangle(s[maille.t[k]], s[maille.t[k + 1]], s[maille.t[k + 2]])
					triangles += 1
				end
				local piece = AssetService:CreateMeshPartAsync(Content.fromObject(e), {
					CollisionFidelity = Enum.CollisionFidelity.Box,
				})
				if piece.Size.Magnitude < 0.1 then
					error("pièce vide")
				end
				piece:Destroy()
				e:Destroy()
			end
		end)
		if ok then
			faits += 1
		else
			table.insert(rates, `{nom} : {err}`)
		end
		task.wait()
	end
	mesures.modelesNature, mesures.trianglesNature = faits, triangles
	if #rates > 0 and faits == 0 then
		ignorer(`aucun modèle fabriqué ici : {rates[1]}`)
	elseif #rates > 0 then
		error(table.concat(rates, " | "))
	end
	return `{faits} modèles, {triangles} triangles en {arrondi(os.clock() - debut, 1)} s`
end)

--------------------------------------------------------------------------------
-- Bilan (renvoyé en JSON par Luau Execution)
--------------------------------------------------------------------------------

lancer("Journal", "aucune erreur écrite pendant ces contrôles", function(_)
	task.wait(0.2)
	if #erreursJournal > 0 then
		error(table.concat(erreursJournal, " | "))
	end
	return "journal propre"
end)
connexion:Disconnect()

local bilan = { reussis = 0, echoues = 0, ignores = 0, tests = tests, mesures = mesures }
for _, test in tests do
	if test.statut == "ok" then
		bilan.reussis += 1
	elseif test.statut == "echec" then
		bilan.echoues += 1
	else
		bilan.ignores += 1
	end
end
print(`Bilan : {bilan.reussis} réussi(s), {bilan.echoues} échoué(s), {bilan.ignores} non vérifiable(s)`)
return bilan
