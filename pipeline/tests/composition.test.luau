--[[
	Fabrique de mondes (mondes/fabrique/) : une graine rend toujours le même monde, la série reste
	variée, chaque texte existe dans les deux langues et chaque bête est entière. Un monde gardé dans
	mondes/definitions/ passe en plus tous les tests des mondes.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local B = require("../../mondes/lib/batir")
local Creatures = require("../../mondes/lib/creatures")
local Monstres = require("../../mondes/lib/monstres")
local choisir = require("../../mondes/fabrique/choisir")
local composer = require("../../mondes/fabrique/composer")
local demande = require("../../mondes/fabrique/demande")
local lancement = require("../../mondes/lib/lancement")
local monde = require("../../mondes/lib/monde")

local CFrame, Instance = roblox.CFrame, roblox.Instance

local M = {}

M["une graine rend toujours le même monde, entier dans son fichier"] = function(t)
	local function premier(depart)
		for graine = depart, depart + 40 do
			local r =
				composer.composer({ nom = "essai", mode = "nuits", paysage = "landes", graine = graine, numero = 1 })
			if r then
				return r, graine
			end
		end
		error("quarante graines refusées de suite")
	end
	local a, graine = premier(1)
	local b = premier(graine)
	t.egal(b.source, a.source)
	-- la commande écrite en tête impose le relief et le titre : elle refait pourtant ce monde-là
	local options = {}
	for cle, valeur in
		string.gmatch(string.match(a.source, "lune run mondes/fabriquer ([^\n]+)"), '%-%-(%l+)="?([^"%s]+)')
	do
		options[cle] = tonumber(valeur) or valeur
	end
	t.egal(options.relief, a.def.fabrique.relief)
	local refait = composer.composer({
		nom = options.nom,
		mode = options.mode,
		paysage = options.paysage,
		relief = options.relief,
		graine = options.graine,
		titre = a.def.titre,
		numero = 1,
	})
	t.vrai(refait ~= nil and refait.source == a.source)
	-- lisible et jouable sans la fabrique : on peut le retoucher à la main
	t.faux(string.find(a.source, "require", 1, true))
	local def = luau.load(a.source)()
	t.egal(def.titre, a.def.titre)
	t.egal(#def.photos, 4)
	t.vrai(a.mesures.beaute > 1.5)
	-- une autre graine, un autre monde
	local c = premier(graine + 1)
	t.faux(c.source == a.source)
	t.faux(c.def.forme == a.def.forme and c.def.lieux[2].x == a.def.lieux[2].x)
end

M["la série reste variée, avec des noms et des titres tous différents"] = function(t)
	local possibles = composer.possibles()
	t.vrai(#possibles >= 33)
	-- avec une demande très inégale, puis sans aucun classement
	local inegale = demande.parts({
		oeufs = { nombre = 32 },
		nuits = { nombre = 6 },
		peche = { nombre = 3 },
		mine = { nombre = 1 },
		exploration = { nombre = 0 },
		jardin = { nombre = 6 },
		refuge = { nombre = 10 },
	})
	for _, parts in { inegale, false } do
		local connus, noms, titres, compte = {}, {}, {}, {}
		for n = 1, #possibles + 6 do
			local p = choisir.prochain(connus, possibles, nil, nil, parts or nil)
			-- pas de mélange refait tant qu'il en reste un neuf
			t.egal(choisir.fait(connus, p.mode, p.paysage), n > #possibles)
			local avant = connus[#connus]
			if avant and n <= 15 then
				t.faux(avant.mode == p.mode or avant.paysage == p.paysage)
			end
			local nom = choisir.nom(connus, p.mode, p.paysage)
			local titre = choisir.titre(connus, composer.titres(p.mode, p.paysage), n * 7)
			t.faux(noms[nom] or titres[titre])
			noms[nom], titres[titre] = true, true
			t.vrai(utf8.len(titre) <= 30) -- au-delà, le titre ne se lit plus sur la miniature
			table.insert(connus, { nom = nom, mode = p.mode, paysage = p.paysage, titre = titre, numero = n })
			if n <= 10 then
				compte[p.mode] = (compte[p.mode] or 0) + 1
			end
		end
		for _, mode in composer.MODES do -- dix mondes : personne n'est oublié
			t.vrai((compte[mode] or 0) >= 1)
		end
		t.egal(compte.oeufs, if parts then 4 else 2)
	end
end

M["un monde en attente ou refusé n'est pas refait, et le travail du jeudi connaît tout le catalogue"] = function(t)
	local connus = choisir.connus(nil, { "savane-oeufs", "karst-peche-2", "pas_un_nom" })
	t.vrai(choisir.fait(connus, "oeufs", "savane") and choisir.fait(connus, "peche", "karst"))
	t.egal(choisir.numero(connus), choisir.numero(choisir.connus()) + 2)
	t.faux(choisir.nom(connus, "oeufs", "savane") == "savane-oeufs")
	-- refaire un monde : même idée, même paysage, même titre ; un monde écrit à la main ne se refait pas
	for _, nom in monde.noms() do
		local def = monde.definition(nom)
		local autres, ancien = choisir.connus(nom)
		t.faux(choisir.nomme(autres, nom))
		local p, raison = choisir.melange(autres, ancien, composer.possibles())
		if def.fabrique then
			t.egal(p.mode, def.mode)
			t.egal(p.paysage, def.fabrique.paysage)
			t.egal(ancien.titre, def.titre)
			t.egal(ancien.numero, def.fabrique.numero)
			local autre = if def.mode == "oeufs" then "peche" else "oeufs"
			t.egal(choisir.melange(autres, ancien, composer.possibles(), autre), nil)
		else
			t.egal(p, nil)
			t.vrai(string.find(raison, "à la main", 1, true) ~= nil)
		end
	end
	-- les listes à cocher du travail GitHub
	local travail = fs.readFile(".github/workflows/mondes.yml")
	for _, liste in { composer.MODES, composer.PAYSAGES } do
		local choix, cas = '"' .. table.concat(liste, '", "') .. '"]', " " .. table.concat(liste, "|") .. ")"
		t.vrai(string.find(travail, choix, 1, true) ~= nil)
		t.vrai(string.find(travail, cas, 1, true) ~= nil)
	end
end

M["la demande des joueurs se lit dans les classements enregistrés"] = function(t)
	local mots = {}
	for _, m in composer.MODES do
		mots[m] = composer.mode(m).mots
		t.vrai(#mots[m] >= 3 and #composer.mode(m).nom > 3)
	end
	-- un mot entier, une fois par jeu, sans majuscules ni emojis
	local mesures = demande.mesurer({
		{ nom = "[🎃] Steal An EGG Egg!", joueurs = 10 },
		{ nom = "Eggs & Fish 2", joueurs = 50 },
		{ nom = "Selfish Eggplant", joueurs = 900 },
	}, mots)
	t.egal(mesures.oeufs.nombre, 2)
	t.egal(mesures.oeufs.exemples[1], "Eggs & Fish 2")
	t.egal(mesures.peche.nombre, 1)
	t.egal(mesures.mine.nombre, 0)
	-- les parts font un tout, et aucune idée ne prend toute la place
	local parts, somme = demande.parts(mesures), 0
	for _, part in parts do
		t.vrai(part >= demande.MIN and part <= demande.MAX)
		somme += part
	end
	t.vrai(math.abs(somme - 1) < 1e-9)
	t.vrai(parts.oeufs > parts.peche and parts.peche > parts.mine)
	-- les vrais classements du dépôt
	local r = demande.lire()
	t.vrai(r.releves >= 1 and r.debut <= r.fin)
	t.vrai(demande.mesurer(r.jeux, mots).oeufs.nombre >= 1)
	t.egal(demande.lire("recherche/dossier-absent").releves, 0)
end

-- Toute table qui a un texte en français a le même en anglais, et inversement.
local function bilingue(o, chemin, vus)
	if type(o) ~= "table" or vus[o] then
		return
	end
	vus[o] = true
	for _, paire in { { "fr", "en" }, { "nom", "nomEn" }, { "texte", "texteEn" } } do
		local a, b = o[paire[1]], o[paire[2]]
		-- un animal a pour `nom` son modèle, et ses vrais noms dans fr et en
		if (type(a) == "string" or type(b) == "string") and not (paire[1] == "nom" and o.fr) then
			assert(type(a) == "string" and #a > 0, `{chemin}.{paire[1]} manque`)
			assert(type(b) == "string" and #b > 0, `{chemin}.{paire[2]} manque`)
		end
	end
	for cle, v in o do
		bilingue(v, `{chemin}.{tostring(cle)}`, vus)
	end
end

M["chaque paysage et chaque contenu existent en français et en anglais"] = function(t)
	for _, paysage in composer.PAYSAGES do
		bilingue(composer.paysage(paysage), paysage, {})
	end
	for _, nom in composer.MODES do
		local mode = composer.mode(nom)
		for paysage, contenu in mode.contenus or {} do
			t.vrai(table.find(composer.PAYSAGES, paysage) ~= nil)
			bilingue(contenu, `{nom}.{paysage}`, {})
			t.egal(#contenu.recit, 5)
			for k, chapitre in contenu.recit do -- titre et texte, français puis anglais
				for i = 1, 4 do
					assert(type(chapitre[i]) == "string" and #chapitre[i] > 3, `{nom}.{paysage} : chapitre {k}`)
				end
				t.faux(chapitre[3] == chapitre[4])
			end
			t.vrai(#composer.titres(nom, paysage) >= 3)
		end
	end
end

-- « La pluie peut faire muter tes plantes » : encore faut-il qu'il pleuve dans ce monde.
M["jardins : chaque temps cité par la page existe dans le climat"] = function(t)
	local MOTS = { rain = "pluie", storm = "orage", mist = "brume", snow = "neige" }
	for paysage, contenu in composer.mode("jardin").contenus do
		local cites = 0
		for mot, temps in MOTS do
			if string.find(string.lower(contenu.page.en), mot, 1, true) then
				cites += 1
				assert(
					contenu.climat[temps],
					`jardin.{paysage} : la page parle de « {mot} », le climat n'a pas « {temps} »`
				)
			end
		end
		t.vrai(cites >= 1)
	end
end

-- Sans ce test, un seul mot de travers ferait refuser tous les essais du travail hebdomadaire.
M["la page Roblox de chaque mélange est prête à recopier"] = function(t)
	local nombres = {
		lieux = 10,
		eclats = 30,
		campeurs = 4,
		minerais = 5,
		eaux = 5,
		especes = 25,
		nids = 5,
		cultures = 10,
		serres = 4,
		pres = 5,
	}
	for _, p in composer.possibles() do
		local mode, accroche = composer.mode(p.mode), composer.paysage(p.paysage).accroche
		local l = if mode.contenus
			then mode.contenus[p.paysage].page
			else { fr = accroche[1], en = accroche[2], paysage = true }
		for _, titre in composer.titres(p.mode, p.paysage) do
			local defaut = lancement.defaut({
				titre = `🐾 {titre} 10`,
				en = lancement.texte(l, "en", nombres),
				fr = lancement.texte(l, "fr", nombres),
			})
			assert(not defaut, `{p.paysage} · {p.mode} · {titre} : {defaut}`)
		end
	end
	t.vrai(true)
end

-- Construit un modèle et rend sa taille : { bas, haut, large }.
local function mesurer(nom, construire)
	local dossier = Instance.new("Folder")
	B.dans(dossier)
	local m = construire(CFrame.new(0, 0, 0), dossier) or dossier:GetChildren()[1]
	local bas, haut, large, pieces = math.huge, -math.huge, 0, 0
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local c = p.CFrame.Position
			assert(c.X == c.X and c.Y == c.Y and c.Z == c.Z, `{nom} : une pièce sans position`)
			local r = math.min(p.Size.X, p.Size.Y, p.Size.Z) / 2
			bas, haut = math.min(bas, c.Y - r), math.max(haut, c.Y + r)
			large = math.max(large, math.abs(c.X), math.abs(c.Z))
			pieces += 1
		end
	end
	assert(m.PrimaryPart, `{nom} : pas de pièce principale`)
	assert(pieces >= 12 and pieces <= 130, `{nom} : {pieces} pièces`)
	return bas, haut, large
end

M["créatures, bêtes de la nuit et monstres marins sont entiers et à la bonne taille"] = function(t)
	for _, nom in Creatures.NOMS do
		local bas, haut = mesurer(nom, function(o, d)
			return Creatures.batir(nom, o, 1, { 120, 160, 90 }, { 240, 230, 200 }, d)
		end)
		assert(bas > -1.5 and bas < 1.5 and haut > 4 and haut < 22, `{nom} : de {bas} à {haut}`)
	end
	for _, nom in Creatures.RODEURS do
		local bas, haut = mesurer(nom, function(o, d)
			return Creatures.rodeur(nom, o, d)
		end)
		assert(bas > -1.5 and bas < 1.5 and haut > 5 and haut < 22, `{nom} : de {bas} à {haut}`)
	end
	for _, genre in Monstres.GENRES do
		local bas, haut, large = mesurer(genre, function(o)
			B.modele("monstre", function()
				return Monstres.batir(o, { genre = genre })
			end)
		end)
		-- il sort de l'eau (y = 0) sans qu'on voie où il s'arrête, et reste sous un pont suspendu près
		assert(bas < 0 and haut > 12 and haut < 32 and large < 34, `{genre} : de {bas} à {haut}, large de {large}`)
	end
	for _, contenu in composer.mode("peche").contenus do
		t.vrai(table.find(Monstres.GENRES, contenu.monstre.genre) ~= nil)
	end
	for _, contenu in composer.mode("nuits").contenus do
		t.vrai(table.find(Creatures.RODEURS, contenu.rodeur) ~= nil)
	end
	for _, contenu in composer.mode("oeufs").contenus do
		t.vrai(table.find(Creatures.NOMS, contenu.creature) ~= nil)
	end
	for _, contenu in composer.mode("refuge").contenus do
		t.egal(#contenu.betes, 5)
		for _, b in contenu.betes do
			t.vrai(table.find(Creatures.NOMS, b[1]) ~= nil)
		end
	end
end

-- La commande écrite en tête d'une définition redonne ce fichier, au formatage près. Sans commande : un
-- monde retouché à la main, que la fabrique ne refait plus.
local function nue(source) -- ce que StyLua ne change jamais
	return (string.gsub(source, "[%s,()]", ""))
end
for _, nom in monde.noms() do
	local texte = fs.readFile(`mondes/definitions/{nom}.luau`)
	local commande = string.match(texte, "lune run mondes/fabriquer ([^\n]+)")
	if commande then
		M[`{nom} : la commande de son en-tête le refait à l'identique`] = function(t)
			local o = {}
			for cle, valeur in string.gmatch(commande, '%-%-(%l+)=("[^"]+")') do
				o[cle] = string.sub(valeur, 2, -2)
			end
			for cle, valeur in string.gmatch(commande, '%-%-(%l+)=([^%s"]+)') do
				o[cle] = tonumber(valeur) or valeur
			end
			t.egal(o.nom, nom)
			o.numero = monde.definition(nom).fabrique.numero
			local r, raison = composer.composer(o)
			assert(r, raison)
			assert(nue(r.source) == nue(texte), `{nom} : relancer la commande écrite en tête de sa définition`)
		end
	end
end

return M
