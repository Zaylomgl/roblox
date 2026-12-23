--[[
	Objectif commun : tout le serveur travaille au même but pendant dix minutes, puis fête la
	réussite (feux d'artifice, gains ×1,5). Visible dans le carnet, onglet « Ensemble ».
]]

local M = { attente = 60 }

local DUREE, PAUSE, FETE, BONUS = 600, 150, 90, 1.5

-- { fait, quantité par joueur, fr, en } ; « %d » reçoit la quantité totale.
local BUTS = {
	exploration = {
		{ "marche", 2500, "Parcourez %d mètres", "Travel %d meters" },
		{ "plante", 8, "Cueillez %d plantes", "Pick %d plants" },
		{ "tresor", 2, "Déterrez %d trésors", "Dig up %d treasures" },
		{ "animal", 5, "Observez %d animaux", "Watch %d animals" },
	},
	peche = {
		{ "poisson", 12, "Pêchez %d poissons", "Catch %d fish" },
		{ "marche", 1500, "Parcourez %d mètres", "Travel %d meters" },
	},
	mine = {
		{ "minerai", 30, "Extrayez %d minerais", "Mine %d ores" },
		{ "forge", 6, "Forgez %d pièces", "Forge %d items" },
	},
	oeufs = {
		{ "oeuf", 6, "Rapportez %d œufs", "Bring back %d eggs" },
		{ "marche", 2500, "Parcourez %d mètres", "Travel %d meters" },
	},
	jardin = {
		{ "recolte", 15, "Récoltez %d plantes", "Harvest %d plants" },
		{ "marche", 2000, "Parcourez %d mètres", "Travel %d meters" },
	},
	refuge = {
		{ "apprivoise", 4, "Apprivoisez %d animaux", "Tame %d animals" },
		{ "repas", 90, "Lancez %d repas", "Throw %d snacks" },
	},
	nuits = {
		{ "buche", 14, "Ramassez %d bûches", "Collect %d logs" },
		{ "coffre", 2, "Ouvrez %d coffres", "Open %d chests" },
	},
	ville = {
		{ "travail", 5, "Terminez %d missions de métier", "Finish %d job tasks" },
		{ "marche", 3000, "Parcourez %d mètres", "Travel %d meters" },
	},
}
M.BUTS = BUTS

local actuel, tour = nil, 0

local function presents(ctx)
	local n = 0
	for _, s in ctx.sessions do
		n += if s.pret then 1 else 0
	end
	return n
end

local function rafraichir(ctx)
	for _, s in ctx.sessions do
		s.change = true
	end
end

function M.commencer(ctx)
	local n = presents(ctx)
	if n == 0 then
		return
	end
	tour += 1
	local buts = BUTS[ctx.def.mode]
	local b = buts[(tour - 1) % #buts + 1]
	-- chaque joueur de plus ajoute un peu moins que sa part : plus on est, plus c'est facile
	local total = math.ceil(b[2] * (0.4 + 0.6 * n))
	actuel = {
		cle = b[1],
		n = total,
		fait = 0,
		reste = DUREE,
		aides = {},
		fr = string.format(b[3], total),
		en = string.format(b[4], total),
	}
	M.actuel = actuel
	ctx.noter(nil, `🎯 Objectif commun : {actuel.fr} !`, `🎯 Shared goal: {actuel.en}!`, "rare")
	rafraichir(ctx)
end

local function feter(ctx)
	actuel.fini, actuel.reste = true, FETE
	ctx.bonus.fete = BONUS
	ctx.noter(
		nil,
		"🎉 Objectif réussi ! C'est la fête : gains ×1,5 pendant 90 s",
		"🎉 Goal reached! Party time: earnings ×1.5 for 90s",
		"rare"
	)
	for s in actuel.aides do
		if ctx.sessions[s.joueur] == s then
			local gain = ctx.gagner(s, ctx.echelle(s) * 0.8, "objectif")
			ctx.signaler(s, "objectif", 1)
			ctx.noter(s, `🎯 Merci pour ton aide +{gain}`, `🎯 Thanks for helping +{gain}`, "bien")
		end
	end
	rafraichir(ctx)
end

function M.evenement(ctx, s, fait, n)
	if not actuel or actuel.fini or fait ~= actuel.cle then
		return
	end
	local avant = math.floor(actuel.fait / actuel.n * 20)
	actuel.fait = math.min(actuel.n, actuel.fait + n)
	actuel.aides[s] = true
	if actuel.fait >= actuel.n then
		feter(ctx)
	elseif math.floor(actuel.fait / actuel.n * 20) > avant then -- vingt mises à jour au plus
		if avant < 10 and actuel.fait >= actuel.n / 2 then
			ctx.noter(nil, "🎯 Objectif commun : déjà la moitié !", "🎯 Shared goal: halfway there!", "bien")
		end
		rafraichir(ctx)
	end
end

local function arreter(ctx)
	ctx.bonus.fete = nil
	actuel, M.actuel, M.attente = nil, nil, PAUSE
	rafraichir(ctx)
end

function M.pas(ctx, dt)
	if not actuel then
		M.attente -= dt
		if M.attente <= 0 then
			M.attente = 15
			M.commencer(ctx)
		end
		return
	end
	actuel.reste -= dt
	if actuel.fini and actuel.reste > FETE - 24 then -- un feu d'artifice au-dessus de chacun, à tour de rôle
		actuel.salve = (actuel.salve or 0) - dt
		if actuel.salve <= 0 then
			actuel.salve = 1.6
			local la = ctx.systemes.Evenements.presents(ctx)
			if #la > 0 then
				local p = ctx.racine(la[ctx.hasard:NextInteger(1, #la)]).CFrame.Position
				local a = ctx.hasard:NextNumber(0, math.pi * 2)
				local x, z = p.X + math.cos(a) * 34, p.Z + math.sin(a) * 34
				ctx.systemes.Ensemble.tirer(ctx, Vector3.new(x, ctx.R.hauteur(x, z) + 2, z))
			end
		end
	end
	if actuel.reste <= 0 then
		if not actuel.fini then
			ctx.noter(
				nil,
				"🎯 Temps écoulé : un autre objectif arrive bientôt",
				"🎯 Time's up: another goal is coming soon"
			)
		end
		arreter(ctx)
	end
end

function M.sortir(_, s)
	if actuel then
		actuel.aides[s] = nil
	end
end

function M.etat(_, _, message)
	if actuel then
		message.objectif = { fr = actuel.fr, en = actuel.en, fait = actuel.fait, n = actuel.n, fini = actuel.fini }
	end
end

return M
