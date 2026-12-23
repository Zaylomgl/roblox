--[[
	Marchand ambulant : il s'installe deux minutes près d'un lieu avec trois offres, toujours
	les mêmes et toujours décrites avant l'achat (aucun tirage au sort).
]]

local M = {}

local DUREE, EFFET = 120, 240 -- secondes sur place, secondes d'effet
local ELIXIR, TREFLE = 1.25, 1.3
local FUSEES = 5

local function appliquer(ctx, s)
	local e = s.effets
	s.allures.elixir = if e.elixir then ELIXIR else nil
	s.bonus.trefle = if e.trefle then TREFLE else nil
	ctx.ajusterVitesse(s)
end

-- Éclat manquant le plus proche, ou nil quand tout est trouvé.
local function eclatManquant(ctx, s)
	local mieux, point = math.huge, nil
	for k, p in ctx.eclats do
		local d = ctx.distance(s, p)
		if not s.donnees.eclats[tostring(k)] and d < mieux then
			mieux, point = d, p
		end
	end
	return point
end

M.OFFRES = {
	{
		cle = "Offre1",
		part = 0.35,
		fr = "Élixir : cours 25 % plus vite, 4 min",
		en = "Elixir: run 25% faster, 4 min",
		donner = function(ctx, s)
			s.effets.elixir = EFFET
			appliquer(ctx, s)
			return "🧪 Tes jambes sont légères !", "🧪 Your legs feel light!"
		end,
	},
	{
		cle = "Offre2",
		part = 0.6,
		fr = "Trèfle : gains +30 %, 4 min",
		en = "Clover: earnings +30%, 4 min",
		donner = function(ctx, s)
			s.effets.trefle = EFFET
			appliquer(ctx, s)
			return "🍀 La chance te sourit !", "🍀 Luck is on your side!"
		end,
	},
	{
		cle = "Offre3",
		part = 0.4,
		fr = "Cinq feux d'artifice",
		en = "Five fireworks",
		donner = function(_, s)
			s.fusees = (s.fusees or 0) + FUSEES
			return "🎆 Tire-les depuis ton carnet, onglet Ensemble",
				"🎆 Launch them from your journal, Together tab"
		end,
		-- dans les mondes à éclats, il vend plutôt une carte
		carte = {
			fr = "Carte : montre un éclat caché",
			en = "Map: reveals a hidden shard",
			donner = function(ctx, s)
				local p = eclatManquant(ctx, s)
				if not p then
					return nil
				end
				s.carte = p
				ctx.repere(s, "carte", p + Vector3.new(0, 6, 0), "Éclat caché", "Hidden shard")
				return "🗺️ Un éclat est marqué sur ta route", "🗺️ A shard is marked on your way"
			end,
		},
	},
}

local function installer(ctx, s)
	local evenements = ctx.systemes.Evenements
	local point, lieu = evenements.place(ctx, s, 0.35, 0.95)
	if not point then
		return nil
	end
	local modele = ctx.montures.marchand:Clone()
	modele.Name = "Evenement"
	modele.PrimaryPart.Anchored = true
	local face = Vector3.new(lieu.x, point.Y, lieu.z)
	modele.PrimaryPart.CFrame = CFrame.lookAt(point, face) * modele.PrimaryPart.CFrame
	modele.Parent = ctx.jeu
	M.modele = modele
	for _, o in M.OFFRES do
		local x = if o.carte and #ctx.eclats > 0 then o.carte else o
		ctx.invite(modele[o.cle], {
			fr = "Acheter",
			en = "Buy",
			objetFr = x.fr,
			objetEn = x.en,
			duree = 0.5,
			distance = 9,
		}, function(j)
			local prix = math.max(5, math.floor(ctx.echelle(j) * o.part))
			if x.donner ~= o.donner and not eclatManquant(ctx, j) then
				return ctx.noter(j, "Tu as déjà trouvé tous les éclats !", "You already found every shard!", "bien")
			elseif not ctx.API.depenserMonnaie(j.joueur, prix, "marchand") then
				return ctx.noter(j, `Il te faut {prix} pour ça`, `You need {prix} for that`, "mal")
			end
			local fr, en = x.donner(ctx, j)
			ctx.noter(j, `{fr} (−{prix})`, `{en} (−{prix})`, "bien")
			evenements.participer(ctx, j)
			j.change = true
		end)
	end
	local e = { duree = DUREE }
	evenements.annoncer(
		ctx,
		`🛒 Le marchand ambulant est là : {lieu.nom}`,
		`🛒 The travelling merchant is here: {lieu.nomEn}`,
		DUREE,
		point + Vector3.new(0, 18, 0)
	)
	function e.pas() end
	function e.finir()
		modele:Destroy()
		M.modele = nil
	end
	return e
end

function M.preparer(ctx)
	ctx.systemes.Evenements.ajouter("marchand", installer)
end

function M.entrer(_, s)
	s.effets = {}
end

function M.apparu(ctx, s) -- une chute n'annule pas ce qu'on a payé
	appliquer(ctx, s)
end

function M.pas(ctx, dt)
	for _, s in ctx.sessions do
		if s.pret then
			local fini = false
			for cle, t in s.effets do
				s.effets[cle] = if t > dt then t - dt else nil
				fini = fini or t <= dt
			end
			if fini then
				appliquer(ctx, s)
				ctx.noter(s, "Un effet du marchand s'est dissipé", "One of the merchant's effects wore off")
			end
			if s.carte and ctx.distance(s, s.carte) < 14 then
				s.carte = nil
				ctx.repere(s, "carte", nil)
			end
		end
	end
end

return M
