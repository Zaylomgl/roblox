--[[
	Créatures en vraie peau (client). Les modèles du jeu sont faits de pièces simples ; ceux qui
	portent l'étiquette « Chair » reçoivent ici une peau lisse (voir Chair.luau), des pattes qui
	marchent, une queue qui balance et une tête qui suit le joueur des yeux.

	Rien ne change pour le serveur. Si Roblox ou l'appareil refuse les modèles fabriqués en jeu, les
	pièces simples restent visibles.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local dossier = ReplicatedStorage:WaitForChild("MondeNature")
local Chair = require(dossier:WaitForChild("Chair"))
require(dossier:WaitForChild("Objets"))(Chair) -- voitures, bateaux, mobilier…
require(dossier:WaitForChild("Bestiaire"))(Chair) -- créatures de la fabrique et œufs
local Maille = require(dossier:WaitForChild("Maille"))
local monde = workspace:WaitForChild("Monde")
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(
	game:GetService("Players").LocalPlayer
)

local TELEPHONE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local PORTEE = if TELEPHONE then 170 else 330 -- au-delà, les pièces simples suffisent
local LOIN = { ballon = 1500, voilier = 1500, avion = 700, epave = 700, torii = 500, voiture = 420 } -- visibles de loin
local PRES = if TELEPHONE then 60 else 120 -- animées à chaque image en deçà
local FINESSE = if TELEPHONE then 0.6 else 1
local BUDGET = 0.003
local SELON = { 0.4, 0.7, 1 } -- finesse du décor, baissée toute seule si l'appareil peine (Ensemble)
local MATIERES = {}
for matiere, genres in
	{
		Leather = { "dino", "pieuvre", "dragon", "serpent", "loch" },
		Fabric = {
			"quadrupede",
			"licorne",
			"griffon",
			"loup",
			"renarde",
			"lion",
			"manchot",
			"oie",
			"autruche",
			"phenix",
		},
		Slate = { "veilleur", "pilier" },
	}
do
	for _, g in genres do
		MATIERES[g] = Enum.Material[matiere]
	end
end

local tranche = os.clock()
local function souffler()
	if os.clock() - tranche > BUDGET then
		task.wait()
		tranche = os.clock()
	end
end

--------------------------------------------------------------------------------
-- Fabrication : une seule fois par sorte de créature, ensuite on copie
--------------------------------------------------------------------------------

local sortes = {} -- [plan écrit] = { plan, membres = { { nom, phase, pivot, piece, centre } } }

local function sorte(texte, robe)
	local cle = texte .. "|" .. (robe or "")
	if not sortes[cle] then
		local plan = Chair.lire(texte)
		plan.robe = robe or plan.robe
		local membres = {}
		-- un petit n'a pas besoin d'autant de détails qu'un adulte
		for _, m in Chair.creature(plan, if (plan.k or 1) < 0.5 then FINESSE * 0.7 else FINESSE) do
			souffler()
			local p, centre = Maille.piece(m, { finesse = Enum.RenderFidelity.Automatic }, souffler)
			p.Name = "Peau"
			if m.lueur then -- yeux, flammes, runes
				p.Material = Enum.Material.Neon
				p.Color = Color3.fromRGB(m.lueur[1], m.lueur[2], m.lueur[3])
			else
				p.Material = if m.matiere
					then Enum.Material[m.matiere]
					else MATIERES[plan.g] or Enum.Material.SmoothPlastic
				p.Reflectance = m.reflet or (if robe == "dore" then 0.2 else 0)
				p.Transparency = m.transparence or 0
			end
			table.insert(membres, {
				nom = m.nom,
				phase = m.phase,
				pivot = Vector3.new(m.pivot[1], m.pivot[2], m.pivot[3]),
				piece = p,
				centre = centre,
				taille = p.Size,
				lueur = m.lueur ~= nil,
			})
		end
		sortes[cle] = { plan = plan, membres = membres, chose = Chair.CHOSES[plan.g] and plan.g ~= "voiture" }
	end
	return sortes[cle]
end

--------------------------------------------------------------------------------
-- Habillage
--------------------------------------------------------------------------------

local betes = {} -- [Model] = { racine, membres, plan, … }
local vivantes = {} -- celles qui bougent : les seules visitées à chaque image

local function habiller(modele)
	local racine = modele.PrimaryPart
	local repere = modele:GetAttribute("Repere")
	local robe = modele:GetAttribute("Robe")
	local s = sorte(modele:GetAttribute("Chair"), robe)
	if not racine or not racine.Parent or not modele:IsDescendantOf(workspace) then
		return -- parti pendant la fabrication
	end
	local e = modele:GetAttribute("Echelle") or 1
	local b = {
		racine = racine,
		robe = robe,
		plan = s.plan,
		membres = {},
		repere = CFrame.new(repere.Position * e) * repere.Rotation,
		e = e,
		avant = racine.CFrame.Position,
		pas = math.random() * 6,
		t = math.random() * 60,
		allure = 0,
		regard = 0,
		foulee = 1,
	}
	-- longueur d'un pas : la moitié des jambes environ
	local jambes = if s.plan.g == "dino"
		then 5.6 * (s.plan.k or 1)
		elseif type(s.plan.haut) == "number" then s.plan.haut
		else 2.3
	b.foulee = if s.plan.g == "voiture" then 1.35 * e else math.max(0.2, jambes * 0.55 * e)
	local pose = modele:GetAttribute("Pose") and racine.Anchored -- objet du décor : rien ne bougera
	for _, m in s.membres do
		local p = m.piece:Clone()
		p.Size = m.taille * e
		p.CastShadow = not m.lueur and math.max(p.Size.X, p.Size.Y, p.Size.Z) > 1.2
		local ou = b.repere * CFrame.new(m.centre * e)
		p.CFrame = racine.CFrame * ou
		local w = nil
		if not pose then
			p.Anchored, p.Massless = false, true
			w = Instance.new("Weld")
			w.Part0, w.Part1 = racine, p
			w.C0 = ou
			w.Parent = p
		end
		p.Parent = modele
		table.insert(b.membres, { m = m, soudure = w, piece = p })
	end
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Chair") then
			d.Transparency = 1
		end
	end
	b.immobile = pose or s.chose
	betes[modele] = b
	if not b.immobile then
		vivantes[modele] = b
	end
end

--------------------------------------------------------------------------------
-- Mouvement
--------------------------------------------------------------------------------

local function animer(b, dt, oeil)
	local ici = b.racine.CFrame
	local d = ici.Position - b.avant
	b.avant = ici.Position
	local avance = math.sqrt(d.X * d.X + d.Z * d.Z)
	if avance > 20 then
		avance = 0 -- déplacé d'un coup, pas en marchant
	end
	b.t += dt
	if b.plan.g == "voiture" and d:Dot(ici.LookVector) < 0 then
		b.pas -= avance / b.foulee -- marche arrière
	else
		b.pas += avance / b.foulee
	end
	local vitesse = math.clamp(avance / math.max(dt, 1 / 240) / (b.foulee * 14), 0, 1)
	b.allure += (vitesse - b.allure) * math.min(1, dt * 7)
	-- la tête suit le joueur s'il est devant et tout près
	local vers = ici:PointToObjectSpace(oeil)
	local voulu = 0
	if vers.Magnitude < 34 and vers.Z < -math.abs(vers.X) * 0.35 then
		voulu = math.clamp(math.atan2(-vers.X, -vers.Z), -0.75, 0.75)
	end
	b.regard += (voulu - b.regard) * math.min(1, dt * 3)
	for _, o in b.membres do
		local m = o.m
		local x, y, z = Chair.pose(m.nom, m.phase, b.t, b.pas, b.allure, b.regard, b.plan)
		o.soudure.C0 = b.repere
			* CFrame.new(m.pivot * b.e)
			* CFrame.Angles(x, y, z)
			* CFrame.new((m.centre - m.pivot) * b.e)
	end
end

local refus = setmetatable({}, { __mode = "k" }) -- modèles qui gardent leurs pièces simples
local reussies = 0
local tour = 0
RunService.RenderStepped:Connect(function(dt)
	tour += 1
	local camera = workspace.CurrentCamera
	local oeil = camera and camera.CFrame.Position
	if not oeil then
		return
	end
	local k, part = 0, SELON[O.reglages.finesse] or 1
	for modele, b in vivantes do
		k += 1
		b.dt = (b.dt or 0) + dt
		if modele.Parent and b.racine.Parent then
			local loin = (b.racine.CFrame.Position - oeil).Magnitude
			if loin < PRES * part or (loin < PORTEE * part and (tour + k) % 4 == 0) then
				animer(b, b.dt, oeil)
				b.dt = 0
			end
		end
	end
end)

task.spawn(function()
	while true do
		local camera = workspace.CurrentCamera
		local oeil = camera and camera.CFrame.Position or Vector3.zero
		for modele, b in betes do -- détruites, ou racine déchargée par le jeu
			if modele.Parent then
				b.absente = nil
			else
				b.absente = (b.absente or 0) + 1
				if b.absente > 120 then
					betes[modele], vivantes[modele] = nil, nil
				end
			end
		end
		local attente = {}
		for _, modele in CollectionService:GetTagged("Chair") do
			local racine = modele:IsDescendantOf(workspace) and modele.PrimaryPart
			local b = betes[modele]
			-- revenu avec d'autres pièces, ou vêtu d'une autre robe (l'œuf qui devient doré)
			if b and racine and (b.racine ~= racine or b.robe ~= modele:GetAttribute("Robe")) then
				for _, o in b.membres do
					o.piece:Destroy()
				end
				betes[modele], vivantes[modele], b = nil, nil, nil
			end
			if racine and not b and not refus[modele] then
				local d = (racine.CFrame.Position - oeil).Magnitude
				local genre = string.match(modele:GetAttribute("Chair"), "g=(%w+)")
				if d < math.max(PORTEE, LOIN[genre] or 0) * (SELON[O.reglages.finesse] or 1) then
					table.insert(attente, { modele = modele, d = d })
				end
			end
		end
		table.sort(attente, function(a, b)
			return a.d < b.d
		end)
		for _, o in attente do
			local ok, erreur = pcall(habiller, o.modele)
			if ok then
				reussies += 1
				monde:SetAttribute("Creatures", "3d")
			else
				refus[o.modele] = true
				if reussies == 0 then -- rien n'a jamais marché ici : l'appareil ne sait pas faire
					warn(
						"[Créatures] Peaux impossibles sur cet appareil, pièces simples à la place : "
							.. tostring(erreur)
					)
					monde:SetAttribute("Creatures", "simples")
					return
				end
				warn(`[Créatures] {o.modele.Name} garde ses pièces simples : {erreur}`)
			end
			souffler()
		end
		task.wait(0.4)
	end
end)
