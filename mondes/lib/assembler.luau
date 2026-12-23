--[[ Assemble la place Roblox d'un monde : décor, lumière, noyau (src/), scripts du jeu. ]]

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local affiche = require("./affiche")
local carte = require("./carte")
local decor = require("./decor")
local injection = require("../../pipeline/lib/injection")
local monde = require("./monde")
local rbxenv = require("../../pipeline/lib/rbxenv")

local Instance, Color3, Enum = roblox.Instance, roblox.Color3, roblox.Enum

local A = {}

-- Scripts du joueur : { nom dans la place, fichier de mondes/moteur }
local CLIENTS = {
	{ "EcranMonde", "Ecran" },
	{ "Foret", "Foret" },
	{ "Carnet", "Carnet" },
	{ "Aventure", "Aventure" },
	{ "Ambiance", "Ambiance" },
	{ "Faune", "Faune" },
	{ "Betes", "Betes" },
	{ "Carte", "Carte" },
	{ "Ensemble", "Ensemble" },
	{ "Voyage", "Voyage" },
	{ "Merveilles", "Merveilles" },
	{ "Retour", "Retour" },
	{ "Bilan", "Bilan" },
}

local function rvb(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function lumiere(game, l)
	local L = game:GetService("Lighting")
	L.LightingStyle = Enum.LightingStyle.Realistic
	L.Technology = Enum.Technology.Future
	L.ClockTime, L.GeographicLatitude, L.Brightness = l.heure, l.latitude, l.luminosite
	L.Ambient, L.OutdoorAmbient = rvb(l.ambiance), rvb(l.exterieur)
	L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = 1, 1
	L.GlobalShadows, L.ShadowSoftness = true, 0.25
	local function effet(classe, props, parent)
		local e = Instance.new(classe)
		for cle, valeur in props do
			e[cle] = valeur
		end
		e.Parent = parent or L
	end
	local a, n, c = l.atmosphere, l.nuages, l.etalonnage
	effet("Atmosphere", {
		Density = a.densite,
		Offset = a.decalage,
		Color = rvb(a.couleur),
		Decay = rvb(a.declin),
		Glare = a.eblouissement,
		Haze = a.brume,
	})
	effet("ColorCorrectionEffect", { Contrast = c.contraste, Saturation = c.saturation, TintColor = rvb(c.teinte) })
	effet("BloomEffect", { Intensity = 0.35, Size = 28, Threshold = 1.6 })
	effet("SunRaysEffect", { Intensity = 0.07, Spread = 0.8 })
	effet("Sky", { CelestialBodiesShown = true, StarCount = 4000 })
	effet(
		"Clouds",
		{ Cover = n.couverture, Density = n.densite, Color = rvb(n.couleur) },
		game:GetService("Workspace").Terrain
	)
end

local function script(classe, nom, source, parent)
	local s = Instance.new(classe)
	s.Name = nom
	s.Source = source
	s.Parent = parent
	return s
end

local function dossier(nom, parent)
	local f = Instance.new("Folder")
	f.Name = nom
	f.Parent = parent
	return f
end

-- La monnaie du monde remplace les « Cristaux » du noyau.
local function monnaie(game, m)
	local module = game:GetService("ReplicatedStorage").Partage.Configuration
	local s = module.Source
	local function remplacer(ancien, nouveau)
		assert(string.find(s, ancien, 1, true), `Configuration a changé : « {ancien} » introuvable`)
		s = string.gsub(s, ancien, (string.gsub(nouveau, "%%", "%%%%")))
	end
	remplacer("INTERFACE_COMPACTE = false", "INTERFACE_COMPACTE = true")
	remplacer('nom = "Cristaux"', `nom = "{m.nom}"`)
	remplacer('nomEn = "Crystals"', `nomEn = "{m.nomEn}"`)
	remplacer("🔮", m.icone)
	remplacer("Cristaux x2", `{m.nom} x2`)
	remplacer("Crystals x2", `{m.nomEn} x2`)
	remplacer("Chaque cristal ramassé compte double", "Chaque gain compte double")
	remplacer("Every crystal you collect counts twice", "Everything you earn counts twice")
	local bas, basEn = string.lower(m.nom), string.lower(m.nomEn)
	if m.nom == "Éclats" then
		bas = "éclats"
	end
	s = string.gsub(string.gsub(s, "cristaux", bas), "crystals", basEn)
	module.Source = s
end

function A.place(nom: string)
	local R = monde.relief(nom)
	local def = R.def
	local _, game = rbxenv.creer({ silencieux = true })
	local ws = game:GetService("Workspace")
	for _, o in ws:GetChildren() do
		if o:IsA("BasePart") and o.ClassName ~= "Terrain" then
			o:Destroy()
		end
	end

	-- 1. Scripts communs (sauvegarde, boutique, récompense du jour), puis ceux du monde
	injection.injecter(game, "src")
	local experience = serde.decode("json", fs.readFile("pipeline/experience.json"))
	local propre = experience.jeux and experience.jeux[nom]
	injection.brancherBoutique(game, propre and propre.boutique or {})
	monnaie(game, def.monnaie)
	game:GetService("StarterGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor -- téléphones
	local serveur = dossier("Monde", game:GetService("ServerScriptService"))
	script("ModuleScript", "Relief", fs.readFile("mondes/moteur/Relief.luau"), serveur)
	script("ModuleScript", "Definition", fs.readFile(`mondes/definitions/{nom}.luau`), serveur)
	script("ModuleScript", "Mode", fs.readFile(`mondes/moteur/Modes/{def.mode}.luau`), serveur)
	for _, n in { "Contenu", "Paroles", "Parcours", "Histoires" } do
		script("ModuleScript", n, fs.readFile(`mondes/moteur/{n}.luau`), serveur)
	end
	local systemes = dossier("Systemes", serveur)
	for _, fichier in fs.readDir("mondes/moteur/Systemes") do
		script(
			"ModuleScript",
			string.gsub(fichier, "%.luau$", ""),
			fs.readFile(`mondes/moteur/Systemes/{fichier}`),
			systemes
		)
	end
	script("Script", "Jeu", fs.readFile("mondes/moteur/Jeu.server.luau"), serveur)
	local ecrans = dossier("MondeEcran", game:GetService("ReplicatedStorage"))
	script("ModuleScript", "Outils", fs.readFile("mondes/moteur/Outils.luau"), ecrans)
	script("ModuleScript", "Carte", carte.source(R), ecrans)
	for _, l in CLIENTS do
		script(
			"LocalScript",
			l[1],
			fs.readFile(`mondes/moteur/{l[2]}.client.luau`),
			game:GetService("StarterPlayer").StarterPlayerScripts
		)
	end
	local nature = dossier("MondeNature", game:GetService("ReplicatedStorage"))
	for _, n in { "Nature", "Maille", "Chair", "Gens", "Pelages", "Objets", "Places", "Monuments" } do
		script("ModuleScript", n, fs.readFile(`mondes/moteur/{n}.luau`), nature)
	end
	script("ModuleScript", "Definition", fs.readFile(`mondes/definitions/{nom}.luau`), nature)
	local remotes = dossier("MondeMessages", game:GetService("ReplicatedStorage"))
	for _, n in { "VersJoueur", "VersServeur", "Foret" } do
		local r = Instance.new("RemoteEvent")
		r.Name = n
		r.Parent = remotes
	end

	-- 2. Décor
	local M = decor.batir(game, R)
	decor.modeles(game, def)
	local d = R.lieux.depart
	local depart = Instance.new("SpawnLocation")
	depart.Name = "Depart"
	depart.Anchored, depart.Neutral, depart.CanCollide = true, true, false
	depart.Size, depart.Transparency = roblox.Vector3.new(10, 1, 10), 1
	local libre = def.apparition or { 0, d.r * 0.5 }
	depart.CFrame = roblox.CFrame.new(d.x + libre[1], (if d.genre == "ville" then 14 else d.y) + 1, d.z + libre[2])
	depart.Parent = M
	M:SetAttribute("Empreinte", R.empreinte())
	M:SetAttribute("Titre", def.titre)

	affiche.poser(game, depart.CFrame, def)

	-- 3. Réglages
	ws.Gravity = 196.2
	ws.StreamingEnabled = true
	ws.StreamingMinRadius, ws.StreamingTargetRadius = 256, 1400
	ws.FallenPartsDestroyHeight = -400
	game:GetService("Players").CharacterAutoLoads = false -- le serveur attend que le sol existe
	local sp = game:GetService("StarterPlayer")
	sp.CameraMaxZoomDistance = 60
	sp.CharacterWalkSpeed = 18
	local terrain = ws.Terrain
	if def.eau then
		local e = def.eau
		terrain.WaterColor, terrain.WaterTransparency, terrain.WaterReflectance =
			rvb(e.couleur), e.transparence, e.reflet
		terrain.WaterWaveSize, terrain.WaterWaveSpeed = e.vague, e.vitesse
	end
	terrain.Decoration = true
	terrain.GrassLength = 0.55
	lumiere(game, def.lumiere)
	rbxenv.preparerPourEnregistrement(game)

	local nombre = 0
	for _, p in ws:GetDescendants() do
		if p:IsA("BasePart") then
			nombre += 1
		end
	end
	return game, R, nombre
end

return A
