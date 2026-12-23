--[[
	L'aventure commune aux dix mondes, lue dans le vrai jeu pour la visite : histoire, courses,
	trésors, merveilles, cuisine, compagnons, niveaux et missions du jour. Rien n'est réécrit ici.
]]

local monde = require("../lib/monde")

local M = {}

local JOURS = 30 -- les missions du jour reviennent au bout de ce nombre de jours dans la visite

local function rond(v)
	return math.floor(v * 100 + 0.5) / 100
end

local function point(p)
	return { rond(p.X), rond(p.Y), rond(p.Z) }
end

local function points(liste, ...)
	local champs, r = { ... }, {}
	for k, o in liste do
		r[k] = { p = { rond(o.x), rond(o.y), rond(o.z) } }
		for _, c in champs do
			r[k][c] = o[c]
		end
	end
	return r
end

function M.lire(game, R, Mode)
	local def = R.def
	local Histoires = monde.module("mondes/moteur/Histoires.luau", {})
	local Contenu, Parcours = monde.module("mondes/moteur/Contenu.luau", {}), monde.Parcours
	local racine = game:GetService("Workspace").Monde
	local merveilles = Parcours.merveilles(R)

	local grottes, tyroliennes, feux, cascades = {}, {}, {}, {}
	for _, m in racine.Grottes:GetChildren() do
		table.insert(grottes, { cle = m.Name, p = point(m.PrimaryPart.CFrame.Position) })
	end
	for _, m in racine.Tyroliennes:GetChildren() do
		local l = {}
		for k = 1, 60 do
			local q = m:GetAttribute("P" .. k)
			if not q then
				break
			end
			l[k] = point(q)
		end
		table.insert(tyroliennes, { p = point(m.PrimaryPart.CFrame.Position), points = l })
	end
	for _, zone in { racine.Lieux, racine:FindFirstChild("Jeu") or racine.Lieux } do
		for _, o in zone:GetDescendants() do
			if o:IsA("BasePart") and (o.Name == "Flamme" or o.Name == "Feu") then
				local p, neuf = o.CFrame.Position, true
				for _, f in feux do
					neuf = neuf and math.abs(f[1] - p.X) + math.abs(f[3] - p.Z) > 6
				end
				if neuf then
					table.insert(feux, point(p))
				end
			end
		end
	end
	for _, o in racine:FindFirstChild("Cascades") and racine.Cascades:GetDescendants() or {} do
		if o:IsA("BasePart") then -- un point tous les soixante studs suffit à dire « tout près »
			local p, neuf = o.CFrame.Position, true
			for _, c in cascades do
				neuf = neuf and (c[1] - p.X) ^ 2 + (c[2] - p.Y) ^ 2 + (c[3] - p.Z) ^ 2 > 3600
			end
			if neuf then
				table.insert(cascades, point(p))
			end
		end
	end

	local courses, arches = {}, racine:FindFirstChild("Courses")
	for _, c in Parcours.courses(R) do
		local arche = arches and arches:FindFirstChild("Course" .. c.k)
		if arche then
			table.insert(courses, {
				de = c.de.nom,
				vers = c.vers.nom,
				arche = point(arche.PrimaryPart.CFrame.Position),
				portes = points(c.portes, "cap"),
				temps = { c.tempsOr, c.tempsArgent, c.tempsBronze },
			})
		end
	end
	local tresors = {}
	for k, t in Parcours.tresors(R) do
		tresors[k] = { p = { rond(t.x), rond(t.y), rond(t.z) }, indice = t.fr }
	end

	local pierres = nil
	local cercle = racine:FindFirstChild("Pierres")
	if cercle then
		pierres = { autel = point(cercle.Autel.PrimaryPart.CFrame.Position), pierres = {} }
		for k = 1, 5 do
			pierres.pierres[k] = point(cercle["Pierre" .. k].PrimaryPart.CFrame.Position)
		end
	end

	local chapitres = {}
	for k, c in Histoires.chapitres(def.nom) do
		chapitres[k] = { titre = c.fr, recit = c.recitFr, fait = c.fait, n = c.n, but = c.butFr }
	end
	local plats = {}
	for k, p in Histoires.PLATS do
		plats[k] = {
			cle = p.cle,
			icone = p.icone,
			nom = p.fr,
			effet = p.effetFr,
			besoin = p.besoin,
			allure = p.allure,
			bonus = p.bonus,
			souffle = p.souffle,
		}
	end
	local plantes = {}
	for k, e in Histoires.PLANTES[def.nom] do
		plantes[k] = { nom = e[1], couleur = e[3] }
	end

	local Compagnons = monde.module("mondes/moteur/Systemes/Compagnons.luau", {})
	local function boutique(liste)
		local r = {}
		for k, o in liste do
			r[k] = {
				cle = o.cle,
				icone = o.icone,
				nom = o.fr,
				niveau = o.niveau,
				prix = math.floor(o.prix * math.max(10, Mode.gainLieu or 40)),
				bonus = o.bonus,
				couleur = o.couleur,
			}
		end
		return r
	end

	-- ce que la version courte sait faire : les autres missions du jour sont écartées, comme le jeu
	-- écarte déjà celles qu'un monde ne permet pas
	local sans = { concours = true, casier = true, larcin = true, salaire = true }
	local function possible(fait)
		if fait == "course" then
			return #courses > 0
		elseif fait == "tresor" then
			return #tresors > 0
		end
		return not sans[fait]
	end
	local jours = {}
	for j = 1, JOURS do
		jours[j] = {}
		for k, m in Contenu.missions(def.mode, j, possible) do
			jours[j][k] = { fait = m.fait, n = m.n, nom = m.fr }
		end
	end
	local titres = {}
	for k, t in Contenu.TITRES do
		titres[k] = { niveau = t.niveau, nom = t.fr, couleur = t.couleur }
	end
	local seuils = {}
	for n = 1, 60 do
		seuils[n] = Contenu.seuil(n)
	end

	return {
		chapitres = chapitres,
		grottes = grottes,
		tyroliennes = tyroliennes,
		feux = feux,
		cascades = cascades,
		courses = courses,
		tresors = tresors,
		pierres = pierres,
		sommets = points(merveilles.sommets),
		perles = points(merveilles.perles, "fond"),
		esprits = points(merveilles.esprits),
		herbes = points(merveilles.plantes, "espece"),
		plantes = plantes,
		plats = plats,
		dureePlat = Histoires.DUREE_PLAT,
		compagnons = boutique(Compagnons.COMPAGNONS),
		trainees = boutique(Compagnons.TRAINEES),
		jours = jours,
		titres = titres,
		seuils = seuils,
		xp = Contenu.XP,
		decors = Mode.DECORS and (function()
			local r = {}
			for k, d in Mode.DECORS do
				r[k] = { cle = d.cle, icone = d.icone, nom = d.fr, prix = d.prix }
			end
			return r
		end)() or nil,
		confort = Mode.CONFORT,
		chantiers = Mode.CHANTIERS and (function()
			local r = {}
			for k, c in Mode.CHANTIERS do
				local q = racine.Jeu.Chantiers["Panneau" .. c.cle].CFrame.Position
				r[k] = { cle = c.cle, icone = c.icone, nom = c.fr, bois = c.bois, effet = c.effetFr, p = point(q) }
			end
			return r
		end)() or nil,
	}
end

return M
