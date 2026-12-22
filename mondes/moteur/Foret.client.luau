--[[
	Nature en modèles 3D (client) : fabrique au démarrage les textures et les maillages décrits
	par Nature.luau, puis place arbres, rochers et sous-bois autour du joueur, plus détaillés
	de près que de loin. Tout est local : rien ne passe par le serveur ni par la physique
	partagée, chaque appareil n'affiche que ce qu'il supporte.

	Le serveur donne la liste des arbres. S'il répond `false`, Roblox refuse les modèles
	fabriqués en jeu (réglage « Allow Mesh / Image APIs » éteint) : le serveur a alors gardé
	les arbres en Terrain et ce script s'arrête. Si c'est cet appareil qui n'y arrive pas
	(mémoire), il dessine des arbres simples en pièces.
]]

local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local dossier = ReplicatedStorage:WaitForChild("MondeNature")
local Nature = require(dossier:WaitForChild("Nature"))
local Definition = require(dossier:WaitForChild("Definition"))
local message = ReplicatedStorage:WaitForChild("MondeMessages"):WaitForChild("Foret")
local monde = workspace:WaitForChild("Monde")
local joueur = Players.LocalPlayer

local TELEPHONE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local PORTEE_MAX = if TELEPHONE then 750 else 1350 -- au-delà, le sol lui-même n'est plus chargé
local PORTEE_MIN = 260
local PORTEE_HERBE = if TELEPHONE then 64 else 118
local PART_HERBE = if TELEPHONE then 0.5 else 1
local CASE = 96 -- arbres regroupés par cases : on change le niveau de détail d'une case entière
local BUDGET = 0.0035 -- secondes de travail par image
local CARREAU = Nature.CARREAU

--------------------------------------------------------------------------------
-- Travail découpé : jamais plus de quelques millisecondes d'affilée
--------------------------------------------------------------------------------

local tranche = os.clock()
local function souffler()
	if os.clock() - tranche > BUDGET then
		task.wait()
		tranche = os.clock()
	end
end
Nature.souffler = souffler

--------------------------------------------------------------------------------
-- Fabrication
--------------------------------------------------------------------------------

local apparences = {} -- [nom de texture] = SurfaceAppearance à cloner

local function image(cote, tampon)
	local taille = Vector2.new(cote, cote)
	local i = AssetService:CreateEditableImage({ Size = taille })
	assert(i, "mémoire des images épuisée")
	i:WritePixelsBuffer(Vector2.zero, taille, tampon)
	return Content.fromObject(i)
end

local function apparence(nom, t)
	if not apparences[nom] then
		local reduit = monde:GetAttribute("CoteTextures") or (if TELEPHONE then 256 else nil)
		local r = Nature.texture({
			genre = t.genre,
			o = t.o,
			cote = if reduit then math.min(reduit, t.cote or 512) else t.cote,
		})
		local cartes = { ColorMap = image(r.cote, r.couleur) }
		if r.normale then
			cartes.NormalMap = image(r.cote, r.normale)
		end
		local s = AssetService:CreateSurfaceAppearanceAsync(cartes)
		if r.decoupe then
			s.AlphaMode = Enum.AlphaMode.Transparency
		end
		apparences[nom] = s
		souffler()
	end
	return apparences[nom]
end

-- Maillage de Nature → MeshPart. Les sommets sont recentrés : la pièce est posée par son centre.
local function piece(m, options)
	local ax, ay, az, bx, by, bz = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
	for k = 1, #m.p, 3 do
		local x, y, z = m.p[k], m.p[k + 1], m.p[k + 2]
		ax, ay, az = math.min(ax, x), math.min(ay, y), math.min(az, z)
		bx, by, bz = math.max(bx, x), math.max(by, y), math.max(bz, z)
	end
	local cx, cy, cz = (ax + bx) / 2, (ay + by) / 2, (az + bz) / 2
	local e = AssetService:CreateEditableMesh()
	assert(e, "mémoire des maillages épuisée")
	local sommets, normales, uvs, teintes = {}, {}, {}, {}
	local clartes = {}
	for k = 1, m.nb do
		local a, b = k * 3, k * 2
		sommets[k] = e:AddVertex(Vector3.new(m.p[a - 2] - cx, m.p[a - 1] - cy, m.p[a] - cz))
		normales[k] = e:AddNormal(Vector3.new(m.n[a - 2], m.n[a - 1], m.n[a]))
		uvs[k] = e:AddUV(Vector2.new(m.u[b - 1], m.u[b]))
		local c = math.clamp(math.floor(m.c[k] * 12 + 0.5) / 12, 0, 1) -- douze teintes suffisent
		clartes[c] = clartes[c] or e:AddColor(Color3.new(c, c, c), 1)
		teintes[k] = clartes[c]
		if k % 200 == 0 then
			souffler()
		end
	end
	for k = 1, #m.t, 3 do
		local a, b, c = m.t[k], m.t[k + 1], m.t[k + 2]
		local f = e:AddTriangle(sommets[a], sommets[b], sommets[c])
		e:SetFaceNormals(f, { normales[a], normales[b], normales[c] })
		e:SetFaceUVs(f, { uvs[a], uvs[b], uvs[c] })
		e:SetFaceColors(f, { teintes[a], teintes[b], teintes[c] })
		if k % 300 == 1 then
			souffler()
		end
	end
	-- Version figée : elle ne compte plus dans la mémoire limitée des maillages modifiables.
	local contenu, fige = Content.fromObject(e), false
	pcall(function()
		local resultat, c = AssetService:CreateDataModelContentAsync(contenu)
		if resultat == Enum.CreateContentResult.Success then
			contenu, fige = c, true
		end
	end)
	local p = AssetService:CreateMeshPartAsync(contenu, {
		CollisionFidelity = options.collision or Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	if fige then
		e:Destroy()
	end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Color = Color3.new(1, 1, 1)
	return p, Vector3.new(cx, cy, cz)
end

local catalogue = Nature.catalogue(Definition)
local modeles = {} -- [nom] = { [détail] = { { piece, centre, taille, feuillage } } }

local function fabriquer(nom, detail)
	local m = catalogue.modeles[nom]
	local parties = {}
	for _, maille in Nature.modele(m, detail) do
		local roche = m.essence.port == "rocher"
		local p, centre = piece(maille, { collision = if roche then Enum.CollisionFidelity.Hull else nil })
		p.Name = nom
		p.CastShadow = detail < 3
		apparence(maille.texture, catalogue.textures[maille.texture]):Clone().Parent = p
		table.insert(parties, {
			piece = p,
			centre = centre,
			taille = p.Size,
			feuillage = catalogue.textures[maille.texture].genre == "feuillage",
		})
	end
	modeles[nom] = modeles[nom] or {}
	modeles[nom][detail] = parties
end

-- Le niveau demandé, ou le plus proche déjà fabriqué.
local function pret(nom, detail)
	local m = modeles[nom]
	return m and (m[detail] or m[detail + 1] or m[detail - 1] or m[detail + 2])
end

--------------------------------------------------------------------------------
-- Placement
--------------------------------------------------------------------------------

local scene = Instance.new("Folder")
scene.Name = "NatureLocale"
scene.Parent = workspace

local reserve = {} -- pièces retirées, prêtes à resservir

local function prendre(q, nom, detail)
	local cle = nom .. detail .. (if q.feuillage then "f" else "b")
	local r = reserve[cle]
	local p = r and table.remove(r)
	if not p then
		p = q.piece:Clone()
		p.Parent = scene
	end
	return p, cle
end

local function rendre(liste)
	for _, o in liste do
		if o.cle then
			o.piece.CFrame = CFrame.new(0, -5000, 0) -- déplacer coûte moins cher que détruire
			reserve[o.cle] = reserve[o.cle] or {}
			table.insert(reserve[o.cle], o.piece)
		else
			o.piece:Destroy()
		end
	end
end

local function planter(liste, nom, detail, cf, ex, ey, solide)
	local parties = pret(nom, detail)
	for _, q in parties or {} do
		local p, cle = prendre(q, nom, detail)
		local echelle = Vector3.new(ex, ey, ex)
		p.Size = q.taille * echelle
		p.CFrame = cf * CFrame.new(q.centre * echelle)
		p.CanCollide = solide == true
		table.insert(liste, { piece = p, cle = cle, cf = p.CFrame, pied = cf, balance = q.feuillage and detail == 1 })
	end
end

local function tronc(liste, a) -- seul le tronc arrête le joueur, pas les branches
	local p = Instance.new("Part")
	p.Name, p.Shape = "Tronc", Enum.PartType.Cylinder
	p.Anchored, p.Transparency, p.CanQuery, p.CanTouch, p.CastShadow = true, 1, false, false, false
	local d = math.max(1, a.hauteur * 0.034)
	p.Size = Vector3.new(16, d, d)
	p.CFrame = CFrame.new(a.x, a.y + 7, a.z) * CFrame.Angles(0, 0, math.pi / 2)
	p.Parent = scene
	table.insert(liste, { piece = p })
end

local simple = false -- arbres en pièces, si les modèles 3D sont impossibles sur cet appareil
local function arbreSimple(liste, a)
	local cone = Nature.essence(Definition.especes[a.espece]).port == "conifere"
	local e = Definition.especes[a.espece]
	local c = (Definition.couleurs or {})[e.matiere or "LeafyGrass"] or { 70, 100, 54 }
	for k = 0, 2 do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Shape, p.Material = Enum.PartType.Ball, Enum.Material.Grass
		p.Color = Color3.fromRGB(c[1], c[2], c[3])
		local r = a.rayon * (if cone then 1.7 - 0.5 * k else 1.5 - 0.25 * k)
		p.Size = Vector3.new(r, r, r)
		p.CFrame = CFrame.new(a.x, a.y + a.hauteur * (0.35 + 0.25 * k), a.z)
		p.Parent = scene
		table.insert(liste, { piece = p })
	end
	tronc(liste, a)
	liste[#liste].piece.Transparency = 0
	liste[#liste].piece.Color = Color3.fromRGB(86, 68, 54)
end

--------------------------------------------------------------------------------
-- Arbres : cases mises à jour quand le joueur avance
--------------------------------------------------------------------------------

local cases = {} -- { x, z, arbres, detail, objets }

local function lire(tampon, noms)
	local index = {}
	for k = 0, buffer.len(tampon) / 10 - 1 do
		local q = k * 10
		local a = {
			x = buffer.readi16(tampon, q) / 16,
			y = buffer.readi16(tampon, q + 2) / 16,
			z = buffer.readi16(tampon, q + 4) / 16,
			espece = noms[buffer.readu8(tampon, q + 6)],
			hauteur = buffer.readu8(tampon, q + 7) / 2,
			rayon = buffer.readu8(tampon, q + 8) / 8,
			tour = buffer.readu8(tampon, q + 9) / 255 * 2 * math.pi,
		}
		local i, j = math.floor(a.x / CASE), math.floor(a.z / CASE)
		local cle = i * 4096 + j
		if not index[cle] then
			index[cle] = { x = (i + 0.5) * CASE, z = (j + 0.5) * CASE, arbres = {}, objets = {} }
			table.insert(cases, index[cle])
		end
		table.insert(index[cle].arbres, a)
	end
end

local portee = if TELEPHONE then 450 else 1000

local function detailVoulu(d)
	if d > portee then
		return nil
	end
	local n = Nature.DISTANCES
	return if d < n[1] then 1 elseif d < n[2] then 2 else 3
end

local function poserCase(case, detail)
	local avant = case.objets
	case.objets, case.detail = {}, detail
	if detail then
		for _, a in case.arbres do
			if simple then
				arbreSimple(case.objets, a)
			else
				local nom, ex, ey = Nature.arbre(Definition, catalogue, a)
				planter(case.objets, nom, detail, CFrame.new(a.x, a.y, a.z) * CFrame.Angles(0, -a.tour, 0), ex, ey)
				if detail == 1 then
					tronc(case.objets, a)
				end
			end
			souffler()
		end
	end
	rendre(avant) -- après : pas de trou visible pendant le changement
end

local function majArbres(p)
	local aFaire = {}
	for _, case in cases do
		local d = math.max(0, math.sqrt((case.x - p.X) ^ 2 + (case.z - p.Z) ^ 2) - CASE / 2)
		local voulu = detailVoulu(d)
		if simple and voulu then
			voulu = if d < 320 then 3 else nil
		end
		if voulu ~= case.detail then
			-- un peu de marge : pas d'aller-retour quand on marche sur la limite
			if not case.detail or voulu ~= detailVoulu(math.max(0, d - 14)) or voulu == detailVoulu(d + 14) then
				table.insert(aFaire, { case = case, d = d, voulu = voulu })
			end
		end
	end
	table.sort(aFaire, function(a, b)
		return a.d < b.d
	end)
	for k = 1, math.min(#aFaire, 24) do
		poserCase(aFaire[k].case, aFaire[k].voulu)
	end
end

--------------------------------------------------------------------------------
-- Sous-bois : herbes, fleurs, fougères et rochers, seulement autour du joueur
--------------------------------------------------------------------------------

local rayons = RaycastParams.new()
rayons.FilterType = Enum.RaycastFilterType.Include
rayons.FilterDescendantsInstances = { workspace.Terrain, monde }

local function sol(x, z)
	local haut = (joueur.Character and joueur.Character:GetPivot().Position.Y or 0) + 160
	local r = workspace:Raycast(Vector3.new(x, haut, z), Vector3.new(0, -420, 0), rayons)
	if r and (r.Instance == nil or r.Instance == workspace.Terrain) and r.Material ~= Enum.Material.Water then
		return r.Position.Y, r.Normal.X, r.Normal.Y, r.Normal.Z, r.Material.Name
	end
	return nil
end

local function charge(x, z) -- le sol n'est pas encore arrivé ici : on repassera
	local p = joueur.Character:GetPivot().Position
	return workspace:Raycast(Vector3.new(x, p.Y + 160, z), Vector3.new(0, -420, 0), rayons) ~= nil
end

local carreaux = {} -- [clé] = { x, z, objets }

local function majSousBois(p)
	for cle, c in carreaux do
		if (c.x - p.X) ^ 2 + (c.z - p.Z) ^ 2 > (PORTEE_HERBE + CARREAU * 1.5) ^ 2 then
			rendre(c.objets)
			carreaux[cle] = nil
		end
	end
	local ci, cj = math.floor(p.X / CARREAU), math.floor(p.Z / CARREAU)
	local n = math.ceil(PORTEE_HERBE / CARREAU)
	for anneau = 0, n do -- du plus proche au plus lointain
		for i = ci - anneau, ci + anneau do
			for j = cj - anneau, cj + anneau do
				local x, z, cle = (i + 0.5) * CARREAU, (j + 0.5) * CARREAU, i * 4096 + j
				if
					math.max(math.abs(i - ci), math.abs(j - cj)) == anneau
					and not carreaux[cle]
					and (x - p.X) ^ 2 + (z - p.Z) ^ 2 < PORTEE_HERBE ^ 2
					and charge(x, z)
				then
					local c = { x = x, z = z, objets = {} }
					carreaux[cle] = c
					for _, s in Nature.semis(Definition, catalogue, i, j, sol, PART_HERBE) do
						local penche = Vector3.new(s.nx, s.ny, s.nz):Lerp(Vector3.yAxis, 0.35).Unit
						local axe = Vector3.yAxis:Cross(penche)
						local cf = CFrame.new(s.x, s.y, s.z)
						if axe.Magnitude > 1e-3 then
							cf *= CFrame.fromAxisAngle(axe.Unit, math.asin(math.min(1, axe.Magnitude)))
						end
						local gros = string.sub(s.modele, 1, 6) == "rocher" and s.echelle > 1.2
						planter(
							c.objets,
							s.modele,
							if TELEPHONE then 2 else 1,
							cf * CFrame.Angles(0, -s.tour, 0),
							s.echelle,
							s.echelle,
							gros
						)
						souffler()
					end
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Vie : le vent balance les houppiers proches ; la portée suit la fluidité de l'appareil
--------------------------------------------------------------------------------

local function vent()
	local t = os.clock()
	for _, case in cases do
		if case.detail == 1 then
			for _, o in case.objets do
				if o.balance then
					local phase = o.pied.X * 0.05 + o.pied.Z * 0.07
					local a = 0.006 * math.sin(t * 1.1 + phase) + 0.003 * math.sin(t * 2.7 + phase * 3)
					local pied = CFrame.new(o.pied.Position)
					o.piece.CFrame = pied * CFrame.Angles(a, 0, a * 0.7) * pied:Inverse() * o.cf
				end
			end
		end
	end
end

local images, depuis = 0, os.clock()
local function mesurer()
	images += 1
	local duree = os.clock() - depuis
	if duree >= 4 then
		local parSeconde = images / duree
		if parSeconde < 32 then
			portee = math.max(PORTEE_MIN, portee * 0.82)
		elseif parSeconde > 54 then
			portee = math.min(PORTEE_MAX, portee * 1.12)
		end
		monde:SetAttribute("PorteeNature", math.floor(portee))
		images, depuis = 0, os.clock()
	end
end

--------------------------------------------------------------------------------
-- Démarrage
--------------------------------------------------------------------------------

local function position()
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	return if racine then racine.CFrame.Position else nil
end

message.OnClientEvent:Connect(function(tampon, noms)
	if not tampon or #cases > 0 then
		return -- arbres en Terrain : rien à faire ici
	end
	lire(tampon, noms)
	RunService.Heartbeat:Connect(mesurer)
	task.spawn(function()
		local ordre = {}
		for nom in catalogue.modeles do
			table.insert(ordre, { nom = nom, arbre = Definition.especes[string.match(nom, "^(.+)_%d$") or ""] ~= nil })
		end
		table.sort(ordre, function(a, b)
			return a.nom < b.nom
		end)
		local ok, erreur = pcall(function()
			-- d'abord la forêt au loin (très légère), puis le détail, puis le sous-bois
			for _, etape in { { true, 3 }, { true, 2 }, { true, 1 }, { false, if TELEPHONE then 2 else 1 } } do
				for _, o in ordre do
					if o.arbre == etape[1] then
						fabriquer(o.nom, etape[2])
					end
				end
				for _, case in cases do -- redessiner avec le niveau qui vient d'arriver
					if case.detail then
						case.detail = 0
					end
				end
			end
		end)
		if not ok then
			warn("[Nature] Modèles 3D impossibles sur cet appareil, arbres simples à la place : " .. tostring(erreur))
			for _, case in cases do
				rendre(case.objets)
				case.objets, case.detail = {}, nil
			end
			simple = next(modeles) == nil
		end
		monde:SetAttribute("NaturePrete", if simple then "simple" else "3d")
	end)
	task.spawn(function()
		while true do
			local p = position()
			if p and (simple or next(modeles)) then
				majArbres(p)
				if modeles.touffe then
					majSousBois(p)
				end
			end
			task.wait(0.3)
		end
	end)
	task.spawn(function()
		while true do
			vent()
			task.wait(if TELEPHONE then 0.12 else 0.05)
		end
	end)
end)

message:FireServer()
