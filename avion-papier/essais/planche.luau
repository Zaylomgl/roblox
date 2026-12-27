--[[
	Planche de contrôle, à lancer dans Roblox Studio (barre de commande ou outil
	execute_luau, en mode Édition) quand la place est ouverte : pose les 50
	créatures en rangées par zone, une rangée de mutations et de tailles, et les
	12 avions, dans un dossier « Planche » à l'écart du monde. Sert aux lignes
	F2 et C3 de la grille. Supprimer le dossier « Planche » après les captures.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Bestiaire = require(Partage.Bestiaire)
local Catalogue = require(Partage.Catalogue)
local Hangar = require(Partage.Hangar)

local ancien = workspace:FindFirstChild("Planche")
if ancien then
	ancien:Destroy()
end
local dossier = Instance.new("Folder")
dossier.Name = "Planche"
dossier.Parent = workspace

local origine = Vector3.new(0, 300, -600)
local sol = Instance.new("Part")
sol.Name = "Sol"
sol.Anchored = true
sol.Size = Vector3.new(140, 1, 190)
sol.Position = origine + Vector3.new(40, -0.5, 60)
sol.Color = Color3.fromRGB(235, 235, 240)
sol.Parent = dossier

local function poser(modele: Model, x: number, z: number, texte: string)
	modele:PivotTo(CFrame.new(origine + Vector3.new(x, 0, z)) * CFrame.Angles(0, math.rad(180), 0))
	modele.Parent = dossier
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 22)
	gui.StudsOffsetWorldSpace = Vector3.new(0, -1.2, -3)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.3
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Text = texte
	label.Parent = gui
	gui.Parent = modele.PrimaryPart
end

local total = 0
for rangee, zone in Catalogue.ZONES do
	for colonne, espece in Catalogue.especesDe(zone.id) do
		if colonne <= 6 then
			poser(
				Bestiaire.creer(espece.id, "normal", "aucune", true),
				(colonne - 1) * 12,
				(rangee - 1) * 12,
				espece.nom
			)
			total += 1
		end
	end
end
poser(Bestiaire.creer("grue_origami", "normal", "aucune", true), 78, 0, "Origami Crane")
poser(Bestiaire.creer("dragon_papier", "normal", "aucune", true), 78, 12, "Golden Paper Dragon")
total += 2
for i, mutation in Catalogue.ORDRE_MUTATIONS do
	poser(Bestiaire.creer("renard", "normal", mutation, true), 78, 24 + i * 10, "Fox " .. mutation)
end
for i, taille in Catalogue.ORDRE_TAILLES do
	poser(Bestiaire.creer("pingouin", taille, "aucune", true), 96, (i - 1) * 16, "Penguin " .. taille)
end
for i, fiche in Catalogue.AVIONS do
	local avion = Hangar.creer(fiche.id, 1)
	for _, d in avion:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	avion:PivotTo(CFrame.new(origine + Vector3.new((i - 1) % 6 * 16, 4, 104 + math.floor((i - 1) / 6) * 16)))
	avion.Parent = dossier
end
return ("Planche posée : %d créatures, %d avions, autour de %s"):format(total, #Catalogue.AVIONS, tostring(origine))
