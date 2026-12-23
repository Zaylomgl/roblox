--[[
	Ce qu'il faut pour jouer dans la visite : endroits, prix, chances et paroles, lus dans le vrai
	jeu (Modes, Paroles, Ciel). La visite ne réécrit que les gestes ; les nombres viennent d'ici.
]]

local roblox = require("@lune/roblox")

local aventure = require("./aventure")
local monde = require("../lib/monde")

local M = {}

-- Règles d'un mode, chargées comme dans rythme.luau : les classes de Roblox viennent de Lune.
local function mode(def)
	return monde.module(`mondes/moteur/Modes/{def.mode}.luau`, {
		Enum = roblox.Enum,
		Vector3 = roblox.Vector3,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
	})
end

-- Mêmes calculs que Jeu.server : éclats cachés, au même endroit pour tout le monde.
function M.eclats(R)
	local def, liste, essai = R.def, {}, 0
	while #liste < (def.reliques or 0) and essai < 6000 do
		essai += 1
		local x = (R.N.hasard(essai, 5, 61) - 0.5) * def.taille * 0.86
		local z = (R.N.hasard(essai, 9, 62) - 0.5) * def.taille * 0.86
		local loin = R.degagement(x, z)
		if loin > 4 and loin < 95 and R.pente(x, z) < 0.6 then
			local h, eau = R.hauteur(x, z), R.niveauEau(x, z)
			local libre = not eau or h > eau + 3
			for _, e in liste do
				libre = libre and (e[1] - x) ^ 2 + (e[3] - z) ^ 2 > 130 ^ 2
			end
			if libre then
				table.insert(liste, { x, h + 3.2, z })
			end
		end
	end
	return liste
end

-- Mêmes calculs que Modes/nuits : bûches semées dans la forêt.
function M.buches(R)
	local liste, essai = {}, 0
	while #liste < 34 and essai < 4000 do
		essai += 1
		local a, d = R.N.hasard(essai, 1, 71) * math.pi * 2, 80 + R.N.hasard(essai, 2, 72) * 430
		local x, z = math.cos(a) * d, math.sin(a) * d
		local loin, h = R.degagement(x, z), R.hauteur(x, z)
		if loin > 3 and loin < 45 and h > 5 and R.pente(x, z) < 0.6 then
			table.insert(liste, { x, h, z, a * 3 })
		end
	end
	return liste
end

local function point(p)
	return { p.X, p.Y, p.Z }
end

-- Un objet du jeu, par le numéro de sa pose ; `poses` : [modèle] = numéro.
local function pose(poses, m)
	return poses[m] or (m:FindFirstChildOfClass("Model") and poses[m:FindFirstChildOfClass("Model")])
end

-- L'enclos du visiteur : sa porte, son milieu et ses huit places.
local function enclos(jeu)
	local e, socles, milieu = jeu.Enclos.Enclos1, {}, roblox.Vector3.zero
	for k = 1, 8 do
		local p = e["Socle" .. k].CFrame.Position
		socles[k] = point(p)
		milieu += p / 8
	end
	return { porte = point(e:GetAttribute("Porte")), centre = point(milieu), socles = socles }
end

local PROPRES = {}

function PROPRES.oeufs(def, jeu, Mode, poses)
	local nids = {}
	for _, l in def.lieux do
		if l.genre == "nid" then
			local d = jeu["Nid" .. l.rang]
			local oeufs = {}
			for k = 1, 3 do
				oeufs[k] = pose(poses, d["Oeuf" .. k])
			end
			local g = d.Gardienne
			table.insert(nids, {
				rang = l.rang,
				lieu = l.cle,
				gardienne = pose(poses, g),
				repos = point(g.PrimaryPart.CFrame.Position),
				oeufs = oeufs,
			})
		end
	end
	return {
		rangs = def.jeu.rangs,
		bete = def.jeu.bete or Mode.BETE,
		nids = nids,
		enclos = enclos(jeu),
		mutations = Mode.MUTATIONS,
		territoire = Mode.TERRITOIRE,
		reveil = { Mode.reveil(1), Mode.reveil(2) }, -- premier nid, puis les autres
		debutant = Mode.ALLURE_DEBUTANT,
		charge = Mode.CHARGE,
		dore = {
			attente = Mode.DORE,
			fois = Mode.valeur({ def = def }, { r = 1, d = true }) / Mode.valeur({ def = def }, { r = 1 }),
		},
	}
end

function PROPRES.refuge(def, jeu, Mode, poses)
	local pres = {}
	for _, l in def.lieux do
		if l.genre == "pature" then
			local d, betes = jeu["Pature" .. l.rang], {}
			for k = 1, 4 do
				betes[k] = pose(poses, d["Bete" .. k])
			end
			table.insert(pres, {
				rang = l.rang,
				lieu = l.cle,
				betes = betes,
				buisson = point(d.Buisson.PrimaryPart.CFrame.Position),
			})
		end
	end
	return {
		rangs = def.jeu.rangs,
		bete = def.jeu.bete,
		nourriture = def.jeu.nourriture,
		pres = pres,
		enclos = enclos(jeu),
		mutations = Mode.MUTATIONS,
		niveaux = Mode.NIVEAUX,
		montable = Mode.MONTABLE,
		croissance = Mode.CROISSANCE,
	}
end

function PROPRES.mine(def, jeu, Mode, poses)
	local filons = {}
	for r in def.jeu.minerais do
		for _, m in jeu["Filons" .. r]:GetChildren() do
			table.insert(filons, { rang = r, pose = pose(poses, m), p = point(m.PrimaryPart.CFrame.Position) })
		end
	end
	return {
		minerais = def.jeu.minerais,
		qualites = def.jeu.qualites,
		objets = def.jeu.objets,
		pioche = Mode.PIOCHE,
		rythme = Mode.RYTHME,
		filons = filons,
		enclume = point(jeu.Enclume.CFrame.Position),
		marchand = point(jeu.Marchand.CFrame.Position),
	}
end

function PROPRES.peche(def, jeu)
	local marchands = {}
	for _, p in jeu:GetChildren() do
		if p.Name == "Marchand" then
			table.insert(marchands, point(p.CFrame.Position))
		end
	end
	return {
		raretes = def.jeu.raretes,
		eaux = def.jeu.eaux,
		canne = def.jeu.canne,
		mer = def.mer,
		marchands = marchands,
	}
end

function PROPRES.jardin(def, jeu, Mode)
	local p, carres, serres = jeu.Potagers.Potager1, {}, {}
	for k = 1, 12 do
		local c = p["Carre" .. k]
		carres[k] = point(c.CFrame.Position + roblox.Vector3.new(0, c.Size.Y / 2, 0))
	end
	for _, l in def.lieux do
		if l.genre == "serre" then
			local ou = jeu["Graine" .. l.rang].PrimaryPart.CFrame.Position
			table.insert(serres, { rang = l.rang, lieu = l.cle, p = point(ou) })
		end
	end
	table.sort(serres, function(a, b)
		return a.rang < b.rang
	end)
	return {
		cultures = def.jeu.cultures,
		mutations = Mode.MUTATIONS,
		etapes = Mode.ETAPES,
		saison = Mode.SAISON,
		ouverts = Mode.DEPART,
		carres = carres,
		serres = serres,
		porte = point(p:GetAttribute("Porte")),
		marchand = point(jeu.Marchand.CFrame.Position),
	}
end

function PROPRES.nuits(def, jeu, Mode, _, R)
	local campeurs, coffres = {}, {}
	for _, l in def.lieux do
		if l.campeur then
			table.insert(campeurs, { cle = "campeur" .. l.campeur, p = { l.x + l.r * 0.5, l.y, l.z + l.r * 0.3 } })
		elseif l.butin then
			table.insert(coffres, { l.x - l.r * 0.45, l.y, l.z + l.r * 0.4 })
		end
	end
	return {
		jour = def.jeu.jour,
		nuit = def.jeu.nuit,
		buches = M.buches(R),
		feu = point(jeu.Feu.CFrame.Position),
		campeurs = campeurs,
		coffres = coffres,
		nuits = Mode.NUITS,
		reglage = Mode.adapter(1),
		torche = Mode.TORCHE,
	}
end

function PROPRES.ville(def, _, Mode, _, _, game)
	local ville = game:GetService("Workspace").Monde.Ville
	local bureaux, maisons = {}, {}
	for _, b in ville.Batiments:GetChildren() do
		local s = b:GetAttribute("Service")
		if s then
			table.insert(bureaux, { service = s, p = point(b.CFrame.Position) })
		end
	end
	for _, m in ville.Maisons:GetChildren() do
		maisons[m:GetAttribute("Numero")] = point(m:GetAttribute("Porte"))
	end
	return { metiers = def.jeu.metiers, bureaux = bureaux, maisons = maisons, missions = Mode.MISSIONS }
end

function PROPRES.exploration()
	return nil
end

function M.lire(game, R, poses)
	local def, Paroles = R.def, monde.Paroles
	local Mode = mode(def)
	local Ciel = monde.module("mondes/moteur/Systemes/Ciel.luau", {
		game = {
			GetService = function()
				return {}
			end,
		},
	})
	local racine = game:GetService("Workspace").Monde

	local achats = {}
	for _, a in Mode.ameliorations do
		local prix, effets = {}, {}
		for n = 0, a.max do
			effets[n + 1] = (a.effet(n)) -- la phrase française seulement
			if n < a.max then
				prix[n + 1] = math.floor(a.base * a.facteur ^ n + 0.5)
			end
		end
		table.insert(achats, { cle = a.cle, icone = a.icone, nom = a.nom, prix = prix, effets = effets })
	end

	local habitants, prenoms = {}, def.prenoms or Paroles.PRENOMS[def.nom]
	local dossier = racine:FindFirstChild("Habitants")
	for k, l in def.lieux do
		local modele = dossier and dossier:FindFirstChild("Habitant_" .. l.cle)
		local genre = Paroles.GENRES[l.genre]
		if modele and genre then
			local paroles = {}
			for i = 3, #genre do
				table.insert(paroles, genre[i][1])
			end
			table.insert(habitants, {
				lieu = l.cle,
				nom = prenoms[(k - 1) % #prenoms + 1],
				role = genre[1],
				paroles = paroles,
				p = point(modele.PrimaryPart.CFrame.Position),
			})
		end
	end

	local temps = {}
	for cle, poids in Ciel.climat(def) do
		table.insert(temps, { cle = cle, poids = poids, nom = Ciel.NOMS[cle][1] })
	end
	table.sort(temps, function(a, b)
		return a.cle < b.cle
	end)

	return {
		mode = def.mode,
		monnaie = def.monnaie,
		vitesse = 18,
		pasVitesse = Mode.pasVitesse or 1.5,
		planeur = Mode.planeur == true,
		sansCourse = Mode.sansCourse == true,
		gainLieu = Mode.gainLieu or 40,
		voiture = def.monture == "voiture",
		achats = achats,
		habitants = habitants,
		eclats = M.eclats(R),
		temps = temps,
		aventure = aventure.lire(game, R, Mode),
		propre = PROPRES[def.mode](def, racine:FindFirstChild("Jeu"), Mode, poses, R, game),
	}
end

-- Témoins : quelques tirages faits par le vrai jeu, que la visite doit retrouver.
function M.temoins(R)
	local def, liste = R.def, {}
	local Mode = mode(def)
	local ctx = { def = def }
	for k = 0, 60 do
		local v, n = k / 61, k % 9
		if def.mode == "mine" then
			table.insert(liste, { quoi = "qualite", n = n, v = v, r = Mode.qualite(ctx, n, v) })
			local o = { r = k % 5 + 1, q = (k * 3) % 5 + 1 }
			table.insert(liste, { quoi = "piece", n = o.r, v = o.q, r = Mode.valeur(ctx, o) })
		elseif def.mode == "peche" then
			table.insert(liste, { quoi = "rarete", n = n, v = v, r = Mode.rarete(ctx, n, v) })
		elseif def.mode == "oeufs" then
			table.insert(liste, { quoi = "mutation", n = n, v = v * v, r = Mode.mutation(v * v) or "" })
		elseif def.mode == "refuge" then
			local b = { r = k % 5 + 1, n = k % 10 + 1, m = ({ "geant", "arc", "cosmique", "dore" })[k % 5 + 1] }
			table.insert(liste, { quoi = "animal", n = b.r, v = b.n, m = b.m or "", r = Mode.valeur(ctx, b) })
			table.insert(liste, { quoi = "repas", n = b.r, v = b.n, r = Mode.repas(ctx, b) })
			table.insert(liste, { quoi = "force", n = n, v = 0, r = Mode.force(n) })
			table.insert(liste, { quoi = "mutation", n = n, v = v * v, r = Mode.mutation(v * v) or "" })
		elseif def.mode == "jardin" then
			local c, m = k % 10 + 1, Mode.MUTATIONS[k % 8] -- une fois sur huit, sans mutation
			local s = { donnees = { index = table.create(n, true) } }
			ctx.niveau = function()
				return k % 16
			end
			ctx.compter = function(t)
				return #t
			end
			table.insert(liste, {
				quoi = "recolte",
				n = c,
				v = k % 16,
				index = n,
				m = if m then m.cle else "",
				r = Mode.valeur(ctx, s, { c = c, m = m and m.cle }),
			})
			local e = Mode.etape({ d = 0, f = 100 }, math.floor(v * 110))
			table.insert(liste, { quoi = "etape", n = 100, v = math.floor(v * 110), r = e })
		elseif def.mode == "ville" then
			local m = Mode.MISSIONS[def.jeu.metiers[k % #def.jeu.metiers + 1].cle]
			table.insert(liste, {
				quoi = "vif",
				n = def.jeu.metiers[k % #def.jeu.metiers + 1].cle,
				v = v * 900,
				r = Mode.tempsVif(v * 900, m),
			})
		elseif def.mode == "nuits" then
			table.insert(liste, { quoi = "nuit", n = k + 1, v = 0, r = Mode.genre(k + 1) })
		end
	end
	return liste
end

return M
