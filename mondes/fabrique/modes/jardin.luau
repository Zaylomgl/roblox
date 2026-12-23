--[[
	Jardin : huit potagers autour d'un marché, au milieu d'une clairière, et quatre serres oubliées de
	plus en plus loin, où se trouvent les graines rares. Plantes, serres et histoire viennent de
	contenus/jardin.luau ; prix, durées et valeurs sont ici, les mêmes dans tous les paysages.
]]

local E = {
	taille = 2048,
	contenus = require("../contenus/jardin"),
	nom = "jardin",
	mots = { "garden", "gardening", "grow", "farm", "farming", "plant", "plants", "harvest", "seed", "seeds" },
	note = 1.8,
	vedettes = { potager = 1.1, serre = 1 },
}

-- Dix cultures, deux par rang : graine, valeur au marché, durée en secondes. Les plus longues rapportent
-- moins à la minute, mais poussent pendant l'absence : on les sème avant de partir.
E.ECONOMIE = {
	{ rang = 1, prix = 0, valeur = 4, duree = 15 },
	{ rang = 1, prix = 5, valeur = 16, duree = 45 },
	{ rang = 2, prix = 20, valeur = 58, duree = 75 },
	{ rang = 2, prix = 45, valeur = 135, duree = 150 },
	{ rang = 3, prix = 120, valeur = 330, duree = 210 },
	{ rang = 3, prix = 280, valeur = 800, duree = 420 },
	{ rang = 4, prix = 600, valeur = 1700, duree = 600 },
	{ rang = 4, prix = 1200, valeur = 3800, duree = 1800 },
	{ rang = 5, prix = 2000, valeur = 6200, duree = 900 },
	{ rang = 5, prix = 6000, valeur = 26000, duree = 4 * 3600 },
}

function E.titres(ctx)
	return ctx.contenu.titres
end

function E.reliefs()
	return { "clairiere" }
end

function E.relief(ctx)
	return ctx.reliefs.recettes.clairiere(ctx.T)
end

-- L'allée du marché s'ouvre au nord et au sud : le sentier y entre, au lieu de couper un potager.
local function ouvrir(chemins, depart)
	for _, chemin in chemins do
		for k = #chemin - 1, 2, -1 do
			local p = chemin[k]
			if type(p) == "table" and math.sqrt((p[1] - depart.x) ^ 2 + (p[2] - depart.z) ^ 2) < depart.r + 40 then
				table.remove(chemin, k)
			end
		end
	end
	local function porte(voisin, lieux)
		local z = if type(voisin) == "table" then voisin[2] else lieux[voisin].z
		return { depart.x, depart.z + (if z > depart.z then 1 else -1) * (depart.r - 6) }
	end
	return function(lieux)
		for _, chemin in chemins do
			if chemin[1] == "depart" then
				table.insert(chemin, 2, porte(chemin[2], lieux))
			end
			if chemin[#chemin] == "depart" then
				table.insert(chemin, #chemin, porte(chemin[#chemin - 1], lieux))
			end
		end
		return chemins
	end
end

function E.composer(ctx)
	local B, T, c = ctx.B, ctx.T, ctx.contenu
	local grille = ctx.carte.nouvelle(ctx.brut())
	local depart = { cle = "depart", genre = "potager", x = 0, z = 0, r = 150 }
	local demandes = {}
	for k = 1, 4 do
		table.insert(demandes, { cle = `serre{k}`, genre = "serre" })
	end
	table.insert(demandes, { cle = "vue", genre = "belvedere" })
	table.insert(demandes, { cle = "camp", genre = "camp" })
	local poses, raison = ctx.carte.lieux(grille, demandes, { portee = 760, ecart = 130, deja = { depart } }, T)
	if not poses then
		return nil, raison
	end
	local chemins, ordre, peine, longueur = ctx.carte.sentiers(grille, poses)
	if not chemins then
		return nil, ordre
	elseif peine > 2.5 then
		return nil, `sentiers trop rudes ({string.format("%.2f", peine)})`
	end

	-- plus une serre est loin, plus ses graines sont rares
	local serres = {}
	for _, p in poses do
		if p.genre == "serre" then
			table.insert(serres, p)
		end
	end
	table.sort(serres, function(a, b)
		return a.x * a.x + a.z * a.z < b.x * b.x + b.z * b.z
	end)
	local lieux, parCle = {}, {}
	for _, p in poses do
		local k = table.find(serres, p)
		local n = if k then c.serres[k] elseif p.cle == "depart" then c.marche else T.choix(B.noms[p.genre])
		local l = {
			cle = p.cle,
			nom = n[1],
			nomEn = n[2],
			x = p.x,
			z = p.z,
			r = p.r,
			genre = p.genre,
			fixe = true,
			rang = if k then k + 1 else nil,
		}
		parCle[p.cle] = l
		table.insert(lieux, l)
	end

	local cultures = {}
	for k, e in E.ECONOMIE do
		local q = c.cultures[k]
		cultures[k] = {
			nom = q[1],
			nomEn = q[2],
			forme = q[3],
			couleur = q[4],
			feuille = q[5] or c.feuille,
			seconde = q[6],
			rang = e.rang,
			prix = e.prix,
			valeur = e.valeur,
			duree = e.duree,
		}
	end
	return {
		emoji = c.emoji,
		mer = 0,
		monture = "cheval",
		robe = B.robe,
		tyroliennes = 1,
		moulin = B.moulin,
		grottes = 1,
		arches = 1,
		matiere = ctx.sol.matiere(B),
		foret = ctx.sol.foret(B),
		lieux = lieux,
		largeurChemin = 9,
		chemins = ouvrir(chemins, depart)(parCle),
		climat = c.climat,
		jeu = { cultures = cultures },
		reliques = 12,
		monnaie = { nom = "Pétales", nomEn = "Petals", icone = "🌼" },
		recit = c.recit,
		page = {
			genre = "Simulation",
			joueurs = 8,
			pourquoi = "le monde a huit potagers : un par joueur",
			contenu = "Jardinage. Aucun combat, aucun danger. La mutation d'une plante est tirée au sort.",
			en = c.page.en,
			fr = c.page.fr,
		},
	}, { longueur = longueur, peine = peine }
end

function E.sujets()
	return {
		miniature = {
			{ "heros", 12, -1.2, 10 },
			{ "culture4", 11, 3.6, -14 }, -- la grande fleur du paysage
			{ "culture5", 13, -7, 0 },
			{ "culture3", 17, -11, 0 },
			{ "culture7", 19, 11, 0 },
		},
		icone = { { "heros", 10, -2.2, 14 }, { "culture4", 9, 1.9, -10 }, { "culture5", 14, -6.5, 0 } },
	}
end

return E
