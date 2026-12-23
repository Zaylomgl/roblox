--[[
	Créatures en vraie peau (client). Les modèles du jeu sont faits de pièces simples ; ceux qui
	portent l'étiquette « Chair » reçoivent ici une peau lisse (voir Chair.luau), des pattes qui
	marchent, une queue qui balance et une tête qui suit le joueur des yeux.

	Deux versions de chaque sorte : fine de près, légère de loin. Hors de portée, la peau est retirée
	et les pièces simples reviennent.

	Rien ne change pour le serveur. Si Roblox ou l'appareil refuse les modèles fabriqués en jeu, les
	pièces simples restent visibles.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local dossier = ReplicatedStorage:WaitForChild("MondeNature")
local Chair = require(dossier:WaitForChild("Chair"))
Chair.pierres = require(dossier:WaitForChild("Pierres")) -- pierres et statues, sculptées dans Blender
Chair.statues = require(dossier:WaitForChild("Statues"))
require(dossier:WaitForChild("Gens"))(Chair) -- personnages
require(dossier:WaitForChild("Pelages"))(Chair) -- animaux à quatre pattes
require(dossier:WaitForChild("Sculptures"))(Chair) -- le cheval, modelé dans Blender
require(dossier:WaitForChild("Objets"))(Chair) -- voitures, bateaux, mobilier…
require(dossier:WaitForChild("Places"))(Chair) -- ce qui remplit les places
require(dossier:WaitForChild("Monuments"))(Chair) -- pierre taillée et grands ouvrages
require(dossier:WaitForChild("Bestiaire"))(Chair) -- créatures de la fabrique, œufs
require(dossier:WaitForChild("Cultures"))(Chair) -- plantes du mode Jardin
local Maille = require(dossier:WaitForChild("Maille"))
local monde = workspace:WaitForChild("Monde")
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(
	game:GetService("Players").LocalPlayer
)

local TELEPHONE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local PORTEE = if TELEPHONE then 170 else 330 -- au-delà, les pièces simples suffisent
local LOIN = { -- visibles de loin
	ballon = 1500,
	voilier = 1500,
	phare = 1500,
	moulin = 1500,
	avion = 700,
	epave = 700,
	torii = 500,
	toitjaponais = 1500,
	abri = 500,
	ecailles = 900,
	fleche = 1500,
	rosace = 350,
	statue = 900,
	menhir = 700,
	voiture = 420,
	baleine = 900,
	loch = 900,
	pilier = 900,
	serpent = 900,
}
local PRES = if TELEPHONE then 60 else 120 -- animées à chaque image en deçà
local FINESSE = { if TELEPHONE then 0.6 else 1, 0.35 } -- de près, de loin
local FIN = if TELEPHONE then 45 else 90 -- distance où l'on passe à la version légère
local GRANDS = { -- détaillés de plus loin ; les gens de plus près
	humain = 0.55,
	ballon = 3,
	voilier = 3,
	avion = 2,
	epave = 2,
	torii = 1.5,
	toitjaponais = 1.5,
	abri = 1.3,
	ecailles = 1.4,
	fleche = 1.5,
	statue = 1.6,
	menhir = 1.3,
	baleine = 2,
	loch = 2,
	pilier = 2,
	serpent = 2,
}
local MARGE = 1.15 -- on ne rechange pas pour deux pas en arrière
local BUDGET = 0.003
local AU_PLUS = if TELEPHONE then 90 else 400 -- modèles habillés à la fois, les plus proches d'abord
local OUBLI = 180 -- une sorte que plus personne ne porte rend sa mémoire après ce temps (secondes)
local SELON = { 0.4, 0.7, 1 } -- finesse du décor, baissée toute seule si l'appareil peine (Ensemble)
-- Poils et plumes restent lisses : « Fabric » leur donnait l'air tricotés (vu dans Studio, 23/12/2026).
local MATIERES = {}
for matiere, genres in
	{
		Leather = { "dino", "pieuvre", "dragon", "serpent", "loch" },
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

-- Un petit n'a pas besoin d'autant de détails qu'un adulte ; de près, il garde ses paupières et ses oreilles.
local function finesse(plan, detail)
	local f = FINESSE[detail]
	return if detail == 1 and (plan.k or 1) < 0.5 then math.max(0.5, f * 0.7) else f
end

local function sorte(texte, robe, detail)
	local cle = `{texte}|{robe or ""}|{detail}`
	if not sortes[cle] then
		local plan = Chair.lire(texte)
		plan.robe = robe or plan.robe
		local membres = {}
		for _, m in Chair.creature(plan, finesse(plan, detail)) do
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
				parent = m.parent,
				pivot = Vector3.new(m.pivot[1], m.pivot[2], m.pivot[3]),
				piece = p,
				centre = centre,
				taille = p.Size,
				lueur = m.lueur ~= nil,
			})
		end
		sortes[cle] = { plan = plan, membres = membres, chose = Chair.CHOSES[plan.g] and plan.g ~= "voiture" }
	end
	sortes[cle].vue = os.clock()
	return sortes[cle]
end

--------------------------------------------------------------------------------
-- Habillage
--------------------------------------------------------------------------------

local betes = {} -- [Model] = { racine, membres, plan, … }
local habillees = 0
local vivantes = {} -- celles qui bougent : les seules visitées à chaque image

-- Retire la peau ; `simples` : les pièces d'origine se revoient.
local function deshabiller(modele, simples: boolean?)
	local b = betes[modele]
	for _, o in b.membres do
		o.piece:Destroy()
	end
	if simples then
		for piece, transparence in b.cachees do
			piece.Transparency = transparence
		end
	end
	betes[modele], vivantes[modele] = nil, nil
	habillees -= 1
	modele:SetAttribute("Detail", nil)
end

-- Rend la mémoire des sortes que plus personne ne porte.
local function oublier()
	local maintenant = os.clock()
	for _, b in betes do
		b.sorte.vue = maintenant
	end
	for cle, s in sortes do
		if maintenant - s.vue > OUBLI then
			for _, m in s.membres do
				m.piece:Destroy()
			end
			sortes[cle] = nil
		end
	end
end

local function habiller(modele, detail)
	local racine = modele.PrimaryPart
	local repere = modele:GetAttribute("Repere")
	local robe = modele:GetAttribute("Robe")
	local s = sorte(modele:GetAttribute("Chair"), robe, detail)
	if not racine or not racine.Parent or not modele:IsDescendantOf(workspace) then
		return -- parti pendant la fabrication
	end
	local e = modele:GetAttribute("Echelle") or 1
	local ancien = betes[modele] -- l'autre version : on garde son allure et sa foulée
	if ancien then
		deshabiller(modele)
	end
	local b = {
		detail = detail,
		sorte = s,
		cachees = ancien and ancien.cachees or {},
		racine = racine,
		robe = robe,
		modele = modele,
		plan = s.plan,
		membres = {},
		repere = CFrame.new(repere.Position * e) * repere.Rotation,
		e = e,
		avant = racine.CFrame.Position,
		pas = ancien and ancien.pas or math.random() * 6,
		t = ancien and ancien.t or math.random() * 60,
		allure = ancien and ancien.allure or 0,
		regard = ancien and ancien.regard or 0,
		foulee = 1,
		gestes = ancien and ancien.gestes or {},
		calme = 0,
		places = {},
	}
	-- longueur des jambes : elle règle la foulée, pour que les pieds ne glissent pas
	local allure = Chair.ALLURES[s.plan.g]
	local jambes = if s.plan.g == "dino"
		then 5.6 * (s.plan.k or 1)
		elseif allure then allure.jambes * (s.plan.k or 1)
		elseif type(s.plan.haut) == "number" then s.plan.haut
		else 2.3
	if s.plan.enfant then
		jambes *= 0.7
	end
	b.foulee = if s.plan.g == "voiture" then 1.35 * e else math.max(0.2, jambes * e)
	local pose = modele:GetAttribute("Pose") and racine.Anchored -- objet du décor : rien ne bougera
	for _, m in s.membres do
		local p = m.piece:Clone()
		p.Size = m.taille * e
		local max = math.max(p.Size.X, p.Size.Y, p.Size.Z)
		p.CastShadow = not m.lueur and max > (if detail == 1 then 1.2 else 5) -- de loin, on ne voit pas les petites ombres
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
			if b.cachees[d] == nil then
				b.cachees[d] = d.Transparency
			end
			d.Transparency = 1
		end
	end
	b.immobile = pose or s.chose
	betes[modele] = b
	habillees += 1
	modele:SetAttribute("Detail", detail)
	if not b.immobile then
		vivantes[modele] = b
	end
end

--------------------------------------------------------------------------------
-- Mouvement
--------------------------------------------------------------------------------

-- Ce que fait la créature quand elle ne va nulle part : saluer, parler, brouter, s'asseoir, rugir.
local PRES_ASSEZ = 16
local function gestes(b, dt, loin, devant, leve)
	local plan, g = b.plan, b.gestes
	local but = { leve = leve }
	if plan.g == "humain" then
		b.repos = math.max(0, (b.repos or 0) - dt)
		if devant and loin < PRES_ASSEZ + 8 and b.repos == 0 and b.calme > 0.3 then
			b.repos, b.salue = 45, 2.2 -- un signe de la main, pas à chaque passage
		end
		b.salue = math.max(0, (b.salue or 0) - dt)
		but.salut = if b.salue > 0 and not plan.poseBras then 1 else 0
		but.parle = if b.salue == 0
				and (devant and loin < PRES_ASSEZ or b.modele:GetAttribute("Parle"))
				and b.t % 6 < 3.4
			then 1
			else 0
	elseif plan.g == "dino" or plan.g == "quadrupede" and plan.griffes or Chair.ALLURES[plan.g] then
		but.cri = if b.t % 17 < 1.3 then 1 else 0
	end
	if plan.g == "quadrupede" and not plan.yeux then
		if plan.sabots then -- broute, et relève la tête quand on approche
			local montee = b.modele.Name == "Accroche_cheval" -- son cavalier tient les rênes
			but.broute = if not montee and b.calme > 1.5 and loin > 9 and b.t % 19 < 13 then 1 else 0
		elseif not plan.grosses then
			but.assis = if b.calme > 4 then 1 else 0
		end
	elseif plan.g == "lapin" then
		but.assis = if b.calme > 3 and b.t % 11 < 5 then 1 else 0 -- se dresse pour regarder
	elseif plan.g == "oiseau" and not plan.ouvertes then
		but.picore = if b.calme > 1 and loin > 9 and b.t % 9 < 2.6 then 1 else 0
	end
	for cle, v in but do
		local a = g[cle] or 0
		a += (v - a) * math.min(1, dt * (if cle == "salut" then 7 else 3.2))
		g[cle] = if math.abs(a) < 0.002 then 0 else a
	end
end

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
	elseif b.plan.g == "voiture" then
		b.pas += avance / b.foulee
	else -- plus on va vite, plus la foulée s'allonge
		b.pas += avance / (b.foulee * (0.25 + 0.45 * b.allure))
	end
	local vitesse = math.clamp(avance / math.max(dt, 1 / 240) / (b.foulee * 7.7), 0, 1)
	b.allure += (vitesse - b.allure) * math.min(1, dt * 7)
	-- la tête suit le joueur s'il est devant et tout près
	local vers = ici:PointToObjectSpace(oeil)
	local loin = vers.Magnitude
	local voulu, leve = 0, 0
	if loin < 34 and vers.Z < -math.abs(vers.X) * 0.35 then
		voulu = math.clamp(math.atan2(-vers.X, -vers.Z), -0.75, 0.75)
		leve = math.clamp((vers.Y - 2) / math.max(6, loin), -0.5, 0.5)
	end
	b.regard += (voulu - b.regard) * math.min(1, dt * 3)
	b.calme = if vitesse > 0.03 then 0 else b.calme + dt
	gestes(b, dt, loin, voulu ~= 0, leve)
	local places = b.places -- où en est chaque membre : un enfant part de son parent
	for _, o in b.membres do
		local m = o.m
		local x, y, z, h = Chair.pose(m.nom, m.phase, b.t, b.pas, b.allure, b.regard, b.plan, b.gestes)
		local ou = CFrame.new(m.pivot * b.e + Vector3.new(0, (h or 0) * b.e, 0))
			* CFrame.Angles(x, y, z)
			* CFrame.new(m.pivot * -b.e)
		local parent = m.parent and places[m.parent]
		if parent then
			ou = parent * ou
		end
		places[m.nom] = ou
		o.soudure.C0 = b.repere * ou * CFrame.new(m.centre * b.e)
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
					habillees -= 1
				end
			end
		end
		local attente = {}
		for _, modele in CollectionService:GetTagged("Chair") do
			local racine = modele:IsDescendantOf(workspace) and modele.PrimaryPart
			local b = betes[modele]
			if b and b.racine ~= racine and racine then -- le modèle est revenu avec d'autres pièces
				deshabiller(modele)
				b = nil
			end
			if racine and not refus[modele] then
				local d = (racine.CFrame.Position - oeil).Magnitude
				local genre = string.match(modele:GetAttribute("Chair"), "g=(%w+)")
				local part = SELON[O.reglages.finesse] or 1
				local portee = math.max(PORTEE, LOIN[genre] or 0) * part
				local fin = FIN * (GRANDS[genre] or 1) * part
				if b then
					if d > portee * MARGE * 1.1 then
						deshabiller(modele, true)
					elseif b.robe ~= modele:GetAttribute("Robe") then -- l'œuf ou la monture change de robe
						table.insert(attente, { modele = modele, d = d, detail = b.detail })
					elseif (b.detail == 1 and d > fin * MARGE) or (b.detail == 2 and d < fin) then
						table.insert(attente, { modele = modele, d = d, detail = 3 - b.detail })
					end
				elseif d < portee then
					table.insert(attente, { modele = modele, d = d, detail = if d < fin then 1 else 2 })
				end
			end
		end
		table.sort(attente, function(a, b)
			return a.d < b.d
		end)
		local debut = os.clock()
		for _, o in attente do
			if os.clock() - debut > 1.5 then
				break -- le joueur a bougé : on refait la liste, les plus proches d'abord
			end
			if habillees >= AU_PLUS and not betes[o.modele] then
				continue
			end
			local ok, erreur = pcall(habiller, o.modele, o.detail)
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
		oublier()
		task.wait(0.4)
	end
end)
