--[[
	Pièces d'un monde construit, au format de l'aperçu (apercu/page.js) :
	  { f = forme, s = taille, c = repère (12 nombres), k = couleur, m = matière, t = transparence,
	    x = vrai si on passe au travers }
	Les pièces cachées sous une peau lisse n'y sont pas : voir lib/peaux.luau.
	Rend la liste, ajouter(objet, place) pour y mettre un modèle de plus, et les arbres de rue
	{ espèce, x, y, z }, que l'aperçu dessine avec leur vrai modèle.
]]

local roblox = require("@lune/roblox")

local monde = require("./monde")

local CFrame = roblox.CFrame

return function(def, M)
	local remplacees, caches = monde.remplacees(def), {}
	-- arbres et rochers de secours : l'aperçu montre les modèles 3D qui les remplacent
	for _, a in M.Arbres:GetChildren() do
		if remplacees[a.Name] then
			for _, p in a:GetChildren() do
				caches[p] = true
			end
		end
	end
	for _, p in M.Bords:GetChildren() do
		caches[p] = next(remplacees) ~= nil
	end
	local rue = {}
	for _, a in M:GetDescendants() do
		local espece = a:IsA("Model") and a:GetAttribute("Espece")
		if espece and remplacees[espece] then
			local pied = a:GetAttribute("Pied")
			table.insert(rue, { espece, pied.X, pied.Y, pied.Z })
			for _, p in a:GetDescendants() do
				caches[p] = true
			end
		end
	end

	local liste = {}
	local function poser(forme, taille, cf, couleur, matiere, transparence, solide)
		table.insert(liste, {
			f = forme,
			s = taille,
			c = { cf:GetComponents() },
			k = couleur,
			m = matiere,
			t = transparence,
			x = if solide then nil else true,
		})
	end
	-- Le jeu écrit sur les tableaux ; l'aperçu y trace des traits, sinon ce sont des rectangles noirs.
	local function ecrire(p, place)
		for _, t in p:GetDescendants() do
			local ligne = t:IsA("TextLabel") and tonumber(string.match(t.Name, "^Ligne(%d+)$"))
			if t:IsA("TextLabel") and (ligne or t.Name == "Titre") then
				local L, H = p.Size.X, p.Size.Y
				local large = if ligne then 0.8 - 0.05 * (ligne * 7 % 6) else 0.5
				local x = if ligne then L * (0.46 - large / 2) else 0
				local y = H * (0.5 - t.Position.Y.Scale - t.Size.Y.Scale / 2)
				poser(
					"Block",
					{ L * large, H * t.Size.Y.Scale * (if ligne then 0.36 else 0.6), 0.04 },
					place * p.CFrame * CFrame.new(x, y, -p.Size.Z / 2 - 0.02),
					if ligne then { 206, 212, 228 } else { 255, 206, 96 },
					"SmoothPlastic",
					0
				)
			end
		end
	end
	local function ajouter(p, place)
		if not p:IsA("BasePart") or p.Transparency >= 0.97 or caches[p] or p:GetAttribute("Chair") then
			return
		end
		poser(
			if p.ClassName == "WedgePart"
				then "Wedge"
				elseif p.ClassName == "CornerWedgePart" then "CornerWedge"
				elseif p:IsA("Part") then p.Shape.Name
				else "Block",
			{ p.Size.X, p.Size.Y, p.Size.Z },
			place * p.CFrame,
			{ math.round(p.Color.R * 255), math.round(p.Color.G * 255), math.round(p.Color.B * 255) },
			p.Material.Name,
			p.Transparency,
			p.CanCollide
		)
		if p:FindFirstChildOfClass("SurfaceGui") then
			ecrire(p, place)
		end
	end
	for _, p in M:GetDescendants() do
		ajouter(p, CFrame.new())
	end
	return liste, ajouter, rue
end
