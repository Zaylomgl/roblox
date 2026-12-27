--[[
	Dessine les créatures de tous les terrains à partir des attributs écrits
	par le serveur. Le terrain du joueur a des créatures détaillées, animées et
	étiquetées ; ceux des autres une version légère.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Ambiances = require(Partage.Ambiances)
local Bestiaire = require(Partage.Bestiaire)
local Catalogue = require(Partage.Catalogue)
local Formules = require(Partage.Formules)
local Textes = require(Partage.Textes)
local Effets = require(script.Parent.Effets)
local Etat = require(script.Parent.Etat)

local EnclosClient = {}

local joueur = Players.LocalPlayer
local dossier = Instance.new("Folder")
dossier.Name = "CreaturesLocales"
dossier.Parent = workspace

local terrains = {} -- Model → { creatures = { [n] = { signature, modele, base } }, mien = bool }
local SOCLE_ACTIF = Color3.fromRGB(226, 205, 160)
local SOCLE_FERME = Color3.fromRGB(110, 106, 100)

local function couleurRarete(especeId: string): Color3
	local espece = Catalogue.ESPECES[especeId]
	if espece then
		for _, rarete in Catalogue.RARETES do
			if rarete.id == espece.rarete then
				return Ambiances.couleur(rarete.couleur)
			end
		end
	end
	return Color3.new(1, 1, 1)
end
EnclosClient.couleurRarete = couleurRarete

local function etiqueter(modele: Model, creature)
	local espece = Catalogue.ESPECES[creature.e]
	if not espece or not modele.PrimaryPart then
		return
	end
	local _, etendue = modele:GetBoundingBox()
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150, 44)
	gui.StudsOffsetWorldSpace = Vector3.new(0, etendue.Y + 1.2, 0)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	local nom = Instance.new("TextLabel")
	nom.Size = UDim2.fromScale(1, 0.5)
	nom.BackgroundTransparency = 1
	nom.Font = Enum.Font.FredokaOne
	nom.TextScaled = true
	nom.TextColor3 = couleurRarete(creature.e)
	nom.TextStrokeTransparency = 0
	nom.Text = espece.nom
	nom.Parent = gui
	local revenu = Instance.new("TextLabel")
	revenu.Size = UDim2.fromScale(1, 0.5)
	revenu.Position = UDim2.fromScale(0, 0.5)
	revenu.BackgroundTransparency = 1
	revenu.Font = Enum.Font.FredokaOne
	revenu.TextScaled = true
	revenu.TextColor3 = Color3.fromRGB(150, 255, 170)
	revenu.TextStrokeTransparency = 0
	local ok, valeur =
		pcall(Formules.revenuCreature, { espece = creature.e, taille = creature.t, mutation = creature.m }, Etat.profil)
	revenu.Text = if ok and type(valeur) == "number"
		then Textes.t("par_seconde", "$" .. Formules.abreger(valeur))
		else ""
	revenu.Parent = gui
	gui.Parent = modele.PrimaryPart
end

local function dessiner(terrain: Model)
	local etat = terrains[terrain]
	if not etat then
		return
	end
	local mien = terrain:GetAttribute("Proprietaire") == joueur.UserId
	local ok, liste = pcall(HttpService.JSONDecode, HttpService, terrain:GetAttribute("Enclos") or "[]")
	if not ok or type(liste) ~= "table" then
		liste = {}
	end
	local enclos = terrain:FindFirstChild("Enclos")
	if not enclos then
		return
	end
	local ouverts = terrain:GetAttribute("Emplacements") or 0
	for _, socle in enclos:GetChildren() do
		local n = tonumber(string.match(socle.Name, "%d+")) or 0
		if socle:IsA("BasePart") then
			socle.Color = if n <= ouverts then SOCLE_ACTIF else SOCLE_FERME
		end
	end
	local changementDeProprietaire = etat.mien ~= mien
	if changementDeProprietaire then
		etat.dessine = false -- pas d'éclats pour le premier dessin d'un terrain
	end
	etat.mien = mien
	-- retirer ce qui n'existe plus ou a changé
	for n, entree in etat.creatures do
		local creature = liste[n]
		local signature = creature and (creature.e .. "|" .. tostring(creature.t) .. "|" .. tostring(creature.m))
		if signature ~= entree.signature or changementDeProprietaire then
			entree.modele:Destroy()
			etat.creatures[n] = nil
		end
	end
	for n, creature in liste do
		if not etat.creatures[n] and type(creature) == "table" and type(creature.e) == "string" then
			local socle = enclos:FindFirstChild("Emplacement" .. n)
			if socle and socle:IsA("BasePart") then
				local modele = Bestiaire.creer(creature.e, creature.t, creature.m, mien)
				local base = CFrame.new(socle.Position + Vector3.new(0, 0.25, 0))
				modele:PivotTo(base)
				if mien then
					etiqueter(modele, creature)
				else
					for _, d in modele:GetDescendants() do
						if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
							d:Destroy()
						end
					end
				end
				modele.Parent = dossier
				-- seulement pour une créature en plus : un simple tri ne fête rien (D86, important 11)
				if mien and etat.dessine and n > (etat.nombre or 0) then
					-- arrivée d'une créature sur son terrain : éclat de la couleur de sa rareté
					Effets.eclat(base.Position + Vector3.new(0, 2.5, 0), couleurRarete(creature.e), 16, 20)
					Effets.onde(base.Position, couleurRarete(creature.e), 8, 0.4)
				end
				etat.creatures[n] = {
					signature = creature.e .. "|" .. tostring(creature.t) .. "|" .. tostring(creature.m),
					modele = modele,
					base = base,
					phase = n * 1.7,
				}
			end
		end
	end
	etat.dessine = true
	etat.nombre = #liste
end

local function majTirelire(terrain: Model)
	local encaissement = terrain:FindFirstChild("Encaissement")
	local montant = encaissement and encaissement:FindFirstChild("Montant")
	local texte = montant and montant:FindFirstChild("Texte")
	if texte and texte:IsA("TextLabel") then
		local valeur = terrain:GetAttribute("Tirelire") or 0
		texte.Text = if valeur > 0 then Textes.t("tirelire", Formules.abreger(valeur)) else Textes.t("encaisser")
	end
end

local function suivre(terrain: Instance)
	if not terrain:IsA("Model") or terrains[terrain] then
		return
	end
	terrains[terrain] = { creatures = {}, mien = false }
	for _, attribut in { "Enclos", "Emplacements", "Proprietaire" } do
		terrain:GetAttributeChangedSignal(attribut):Connect(function()
			dessiner(terrain)
		end)
	end
	terrain:GetAttributeChangedSignal("Tirelire"):Connect(function()
		majTirelire(terrain)
	end)
	task.defer(dessiner, terrain)
	majTirelire(terrain)
end

function EnclosClient.demarrer()
	local racine = workspace:WaitForChild("Terrains")
	for _, terrain in racine:GetChildren() do
		suivre(terrain)
	end
	racine.ChildAdded:Connect(function(terrain)
		task.wait(0.5)
		suivre(terrain)
	end)
	-- Les créatures du joueur sautillent doucement.
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		for _, etat in terrains do
			if etat.mien then
				for _, entree in etat.creatures do
					local racineCreature = entree.modele.PrimaryPart
					if racineCreature then
						racineCreature.CFrame = entree.base
							* CFrame.new(0, math.abs(math.sin(t * 2.2 + entree.phase)) * 0.45, 0)
							* CFrame.Angles(0, math.sin(t * 0.7 + entree.phase) * 0.25, 0)
					end
				end
			end
		end
	end)
end

return EnclosClient
