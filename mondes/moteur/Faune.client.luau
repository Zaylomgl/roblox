--[[
	Animaux et passants (client). Ils n'existent que chez le joueur, autour de lui : le serveur
	n'a rien à calculer. Approcher un animal sans l'effrayer l'ajoute au carnet.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local joueur = Players.LocalPlayer
local messages = ReplicatedStorage:WaitForChild("MondeMessages")
local versServeur = messages:WaitForChild("VersServeur")
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(joueur)
local Definition = require(ReplicatedStorage:WaitForChild("MondeNature"):WaitForChild("Definition"))
local Donnees = require(ReplicatedStorage.MondeEcran:WaitForChild("Carte")) -- position finale des lieux
local dire = O.dire

local PEUR, VUE, REGARD = 16, 46, 1.6 -- fuit en deçà, observable jusqu'à, secondes d'observation
local bestiaire, passants = {}, {}

local terre = RaycastParams.new()
terre.FilterType = Enum.RaycastFilterType.Include
terre.FilterDescendantsInstances = { workspace.Terrain }
local decor = RaycastParams.new()
decor.FilterType = Enum.RaycastFilterType.Include
decor.FilterDescendantsInstances = { workspace.Terrain, workspace:WaitForChild("Monde") }

local function sol(x, y, z, params)
	local r = workspace:Raycast(Vector3.new(x, y + 70, z), Vector3.new(0, -220, 0), params or terre)
	return r and r.Material ~= Enum.Material.Water and r.Normal.Y > 0.75 and r.Position or nil
end

local function ici()
	local perso = joueur.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	return r and r.CFrame.Position
end

local function ajouter(liste, modele, extra)
	local copie = modele:Clone()
	copie.Parent = nil
	local a = extra or {}
	a.cle, a.modele, a.piece = modele.Name, copie, copie.PrimaryPart
	a.haut, a.attente, a.vu = copie.PrimaryPart.CFrame.Position.Y, 0, 0
	table.insert(liste, a)
end

local modeles = ReplicatedStorage:FindFirstChild("Animaux")
for _, modele in modeles and modeles:GetChildren() or {} do
	-- les espèces rares sont vraiment rares
	for _ = 1, ({ 6, 3, 1 })[(modele:GetAttribute("Rare") or 0) + 1] do
		ajouter(bestiaire, modele)
	end
end
local habitues = ReplicatedStorage:FindFirstChild("Passants")
for _, modele in habitues and habitues:GetChildren() or {} do
	ajouter(passants, modele) -- une fois chacun : pas de jumeaux dans la rue
end

--------------------------------------------------------------------------------
-- Animaux
--------------------------------------------------------------------------------

local function animer(a, dt, p)
	local loin = a.point and (a.point - p).Magnitude or math.huge
	a.attente -= dt
	if loin > 330 then -- trop loin : réapparaît ailleurs, hors de la vue proche
		if a.attente <= 0 then
			a.attente = 2
			local angle, d = math.random() * math.pi * 2, math.random(110, 260)
			local s = sol(p.X + math.cos(angle) * d, p.Y, p.Z + math.sin(angle) * d)
			a.modele.Parent = if s then workspace else nil
			a.point, a.but, a.vu = s, s, 0
		end
		return
	end
	local effraye = loin < PEUR
	if loin < VUE and not effraye then
		a.vu += dt
		if a.vu > REGARD and not a.signale then
			a.signale = true
			versServeur:FireServer("observer", a.cle)
		end
	elseif loin > VUE * 2 then
		a.signale = false -- on pourra le revoir plus tard
	end
	if effraye or (a.attente <= 0 and (a.but - a.point).Magnitude < 2) then
		local angle = if effraye then math.atan2(a.point.Z - p.Z, a.point.X - p.X) else math.random() * math.pi * 2
		local d = if effraye then 45 else math.random(12, 40)
		a.but = Vector3.new(a.point.X + math.cos(angle) * d, a.point.Y, a.point.Z + math.sin(angle) * d)
		a.attente = if effraye then 0.5 else math.random(3, 9)
	end
	local vers = Vector3.new(a.but.X - a.point.X, 0, a.but.Z - a.point.Z)
	if vers.Magnitude > 1.5 then
		local q = a.point + vers.Unit * math.min(vers.Magnitude, (if effraye then 24 else 5) * dt)
		local s = sol(q.X, a.point.Y, q.Z)
		if s then
			a.point = s
			local centre = s + Vector3.new(0, a.haut, 0) -- les pattes font le reste (Chair.pose)
			a.piece.CFrame = CFrame.lookAt(centre, centre + vers)
		else
			a.but = a.point
		end
	end
end

--------------------------------------------------------------------------------
-- Passants : ils vont et viennent dans le lieu habité le plus proche
--------------------------------------------------------------------------------

local HABITES = { village = true, hameau = true, bourg = true, port = true, ville = true, station = true, plage = true }
local lieux = {}
for _, l in Definition.lieux do
	if HABITES[l.genre] then
		local p = Donnees.lieux[l.cle]
		table.insert(lieux, { genre = l.genre, x = p.x, z = p.z, r = p.r })
	end
end

local function promener(a, dt, p, lieu)
	if not lieu then
		a.modele.Parent = nil
		a.point = nil
		return
	end
	-- la ville est vaste : on y marche autour du joueur, ailleurs autour de la place
	local cx, cz, r = lieu.x, lieu.z, lieu.r * 0.8
	if lieu.genre == "ville" then
		cx, cz, r = p.X, p.Z, 90
	end
	if a.point and (a.point - p).Magnitude > 260 then
		a.point = nil
	end
	a.attente -= dt
	if not a.point then
		if a.attente <= 0 then
			a.attente = 1
			local angle, d = math.random() * math.pi * 2, (0.35 + 0.6 * math.random()) * r
			local s = sol(cx + math.cos(angle) * d, p.Y, cz + math.sin(angle) * d, decor)
			local bas = s and sol(s.X, p.Y, s.Z) -- le rayon part de haut : il peut trouver un toit ou un auvent
			if s and bas and s.Y - bas.Y < 2.5 and math.abs(s.Y - p.Y) < 30 then
				a.point, a.cap, a.marche = s, math.random() * math.pi * 2, 0
				a.modele.Parent = workspace
			end
		end
		return
	end
	if a.causerie then -- arrêté face à un autre passant
		a.causerie -= dt
		if a.causerie > 0 then
			return
		end
		a.causerie, a.repos = nil, 20
		a.modele:SetAttribute("Parle", nil)
		a.cap += 2
	end
	a.repos = math.max(0, (a.repos or 0) - dt)
	if a.repos == 0 and not a.pause then
		for _, b in passants do
			local ecart = b ~= a and b.point and not b.causerie and (b.repos or 0) == 0 and b.point - a.point
			if ecart and ecart.Magnitude < 8 and ecart.Magnitude > 2 then -- deux connaissances se croisent
				local duree = 5 + math.random() * 5
				for qui, vers in { [a] = ecart, [b] = -ecart } do
					qui.causerie = duree
					qui.modele:SetAttribute("Parle", true)
					local centre = qui.point + Vector3.new(0, qui.haut, 0)
					qui.piece.CFrame = CFrame.lookAt(centre, centre + Vector3.new(vers.X, 0, vers.Z))
				end
				return
			end
		end
	end
	a.marche -= dt
	if a.marche <= 0 then -- change d'idée : repart, ou s'arrête un moment
		a.marche = math.random(3, 8)
		a.pause = math.random() < 0.3
		if (a.point.X - cx) ^ 2 + (a.point.Z - cz) ^ 2 > r * r then
			a.cap = math.atan2(cz - a.point.Z, cx - a.point.X)
		else
			a.cap += (math.random() - 0.5) * 2.4
		end
	end
	local sens = Vector3.new(math.cos(a.cap), 0, math.sin(a.cap))
	if not a.pause then
		a.regarde = (a.regarde or 0) - dt
		if a.regarde <= 0 then -- mur, tonneau, joueur : on contourne
			a.regarde = 0.4
			if workspace:Raycast(a.point + Vector3.new(0, 2.5, 0), sens * 6, decor) then
				a.cap += if math.random() < 0.5 then 1.3 else -1.3
				return
			end
		end
		local q = a.point + sens * 5 * dt
		local s = sol(q.X, a.point.Y - 66, q.Z, decor) -- rayon court : on ne monte pas sur les toits
		if not s or math.abs(s.Y - a.point.Y) > 2 then
			a.cap += 2
			return
		end
		a.point = s
	end
	local centre = a.point + Vector3.new(0, a.haut, 0)
	a.piece.CFrame = CFrame.lookAt(centre, centre + sens)
end

local pas = 0
-- Poissons de l'aquarium du port : chacun tourne à sa hauteur, sans traverser la vitre.
local bassin = workspace.Monde:WaitForChild("Jeu"):FindFirstChild("Aquarium")
local function nager(p)
	local eau = bassin.PrimaryPart
	if not eau or (eau.CFrame.Position - p).Magnitude > 150 then -- pas encore arrivé, ou trop loin
		return
	end
	local t = os.clock()
	for k, m in bassin.Poissons:GetChildren() do
		if m.PrimaryPart then
			local a = t * (0.35 + (k % 4) * 0.09) * (if k % 2 == 0 then 1 else -1) + k * 1.7
			local sens = if k % 2 == 0 then 1 else -1
			local y = -2.6 + (k * 1.37 % 5.2) + math.sin(t * 0.8 + k) * 0.35
			local ou = Vector3.new(math.cos(a) * 7.6, y, math.sin(a) * 2.4)
			local vers = Vector3.new(-math.sin(a) * 7.6, 0, math.cos(a) * 2.4) * sens
			m.PrimaryPart.CFrame = eau.CFrame
				* CFrame.lookAt(ou, ou + vers)
				* CFrame.Angles(0, math.sin(t * 7 + k) * 0.12, 0)
		end
	end
end

RunService.RenderStepped:Connect(function(dt)
	local p = ici()
	if not p then
		return
	end
	if bassin then
		nager(p)
	end
	pas += 1
	local moitie = O.reglages.finesse == 1
	for k, a in bestiaire do
		if not moitie or k % 2 == 0 then
			animer(a, dt, p)
		end
	end
	local lieu = nil
	for _, l in lieux do
		if
			(l.x - p.X) ^ 2 + (l.z - p.Z) ^ 2 < (l.r + 160) ^ 2
			or l.genre == "ville" and math.abs(p.X) < 420 and math.abs(p.Z) < 420
		then
			lieu = l
		end
	end
	for k, a in passants do
		promener(a, dt, p, if moitie and k % 2 == 0 then nil else lieu)
	end
end)

--------------------------------------------------------------------------------
-- Onglet « Animaux »
--------------------------------------------------------------------------------

local etat = nil
local RARETES = { { "Commun", "Common" }, { "Peu commun", "Uncommon" }, { "Très rare", "Very rare" } }
O.onglet(5, "animaux", "🦌", "Carnet des animaux", "Animal journal", function(l)
	local liste = etat and etat.animaux or {}
	for k, a in liste do
		l(k, {
			nom = a.cle,
			haut = if a.vu > 0 then dire(a.fr, a.en) else "???",
			bas = dire(RARETES[a.rare + 1][1], RARETES[a.rare + 1][2])
				.. (if a.vu > 0 then dire(`  ·  vu {a.vu} fois`, `  ·  seen {a.vu} times`) else ""),
		})
	end
	l(90, {
		haut = dire("Comment faire ?", "How does it work?"),
		bas = dire("Approche doucement et regarde-les deux secondes", "Walk up slowly and watch them for two seconds"),
	})
end)
messages:WaitForChild("VersJoueur").OnClientEvent:Connect(function(m)
	if m.type == "etat" then
		etat = O.fusion(m)
	end
end)
