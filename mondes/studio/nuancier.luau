--[[
	Nuancier : la même couleur sur chaque matière, pour voir ce que le vrai Roblox en fait.

	À lancer dans Roblox Studio, monde ouvert, SANS appuyer sur Play (barre de commande), puis fermer
	la place sans l'enregistrer. Le script pose deux planches loin au-dessus du monde et place la caméra.
	  PLANCHE = 1 : les objets (cubes, trois teintes par matière)
	  PLANCHE = 2 : le sol (carrés de terrain peints d'une seule teinte ; l'herbe y pousse)
	Une capture par planche suffit : les écarts se mesurent ensuite sur l'image, toujours par rapport
	à SmoothPlastic (premier cube), qui rend la couleur telle quelle.
]]
local PLANCHE = 1

local OBJETS = {
	"SmoothPlastic",
	"Fabric",
	"Carpet",
	"Leather",
	"Wood",
	"WoodPlanks",
	"Plaster",
	"Marble",
	"Limestone",
	"Sandstone",
	"Slate",
	"Cobblestone",
	"Brick",
	"Concrete",
	"Metal",
	"ClayRoofTiles",
	"RoofShingles",
	"LeafyGrass",
	"Ground",
	"Sand",
}
local SOLS = {
	"Grass",
	"LeafyGrass",
	"Ground",
	"Mud",
	"Sand",
	"Sandstone",
	"Limestone",
	"Rock",
	"Slate",
	"Snow",
	"Pavement",
	"Cobblestone",
}
local TEINTES = {
	Color3.fromRGB(240, 238, 232), -- clair
	Color3.fromRGB(255, 128, 186), -- rose des fanions
	Color3.fromRGB(118, 190, 158), -- herbe du monde pastel
}

local ancien = workspace:FindFirstChild("Nuancier")
if ancien then
	ancien:Destroy()
end
local dossier = Instance.new("Folder")
dossier.Name = "Nuancier"
dossier.Parent = workspace

local function bloc(taille, position, matiere, couleur)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.Size, p.Position = taille, position
	p.Material, p.Color = matiere, couleur
	p.Parent = dossier
	return p
end

local function etiquette(texte, position)
	local p = bloc(Vector3.new(0.2, 0.2, 0.2), position, Enum.Material.SmoothPlastic, Color3.new(0, 0, 0))
	p.Transparency = 1
	local b = Instance.new("BillboardGui")
	b.Size, b.AlwaysOnTop = UDim2.fromOffset(110, 18), true
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), 0.3
	t.BackgroundColor3, t.TextColor3 = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
	t.TextScaled, t.Text = true, texte
	t.Parent = b
	b.Parent = p
end

local ORIGINE = Vector3.new(0, 700, 0)
local camera = workspace.CurrentCamera

if PLANCHE == 1 then
	-- cinq matières par rangée, trois cubes par matière
	for i, nom in OBJETS do
		local x = ((i - 1) % 5 - 2) * 16
		local y = -((i - 1) // 5) * 8
		for k, teinte in TEINTES do
			bloc(Vector3.new(4, 4, 4), ORIGINE + Vector3.new(x + (k - 2) * 4.4, y, 0), Enum.Material[nom], teinte)
		end
		etiquette(nom, ORIGINE + Vector3.new(x, y + 3, 2))
	end
	local centre = ORIGINE + Vector3.new(0, -12, 0)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(centre + Vector3.new(0, 6, 56), centre)
else
	-- quatre carrés de terrain par rangée, tous peints de la teinte de l'herbe, un cube témoin sur chacun
	local terrain = workspace.Terrain
	for i, nom in SOLS do
		local matiere = Enum.Material[nom]
		local centre = ORIGINE + Vector3.new(((i - 1) % 4 - 1.5) * 24, 0, ((i - 1) // 4 - 1) * 24)
		terrain:SetMaterialColor(matiere, TEINTES[3])
		terrain:FillBlock(CFrame.new(centre), Vector3.new(20, 8, 20), matiere)
		bloc(Vector3.new(4, 4, 4), centre + Vector3.new(0, 6, 0), Enum.Material.SmoothPlastic, TEINTES[3])
		etiquette(nom, centre + Vector3.new(0, 10, 0))
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(ORIGINE + Vector3.new(0, 52, 66), ORIGINE)
end
print(`Nuancier : planche {PLANCHE} posée à {ORIGINE}`)
