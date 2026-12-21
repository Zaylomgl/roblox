--[[
	Mode Pêche : lancer la ligne au bord de l'eau, ferrer au bon moment, vendre, acheter une
	meilleure canne, rejoindre des eaux plus riches. Vingt-cinq espèces à collectionner.
]]

local M = { planeur = true, gainLieu = 20, bouton = { fr = "🎣 Lancer", en = "🎣 Cast", action = "lancer" } }

local FERRAGE = 6 -- secondes pour réussir le ferrage

M.ameliorations = {
	{
		cle = "canne",
		icone = "🎣",
		nom = "Canne",
		nomEn = "Rod",
		max = 10,
		base = 40,
		facteur = 2.7,
		effet = function(n)
			return `Chance +{n * 20} %`, `Luck +{n * 20}%`
		end,
	},
	{
		cle = "moulinet",
		icone = "🌀",
		nom = "Moulinet",
		nomEn = "Reel",
		max = 8,
		base = 35,
		facteur = 2.3,
		effet = function(n)
			return `Attente −{n * 8} %`, `Wait −{n * 8}%`
		end,
	},
	{
		cle = "sac",
		icone = "🧺",
		nom = "Panier",
		nomEn = "Basket",
		max = 10,
		base = 30,
		facteur = 2.1,
		effet = function(n)
			return `{8 + n * 4} poissons`, `{8 + n * 4} fish`
		end,
	},
	{
		cle = "vitesse",
		icone = "👟",
		nom = "Vitesse",
		nomEn = "Speed",
		max = 8,
		base = 40,
		facteur = 2.1,
		effet = function(n)
			return `Vitesse {math.floor(18 + n * 1.5)}`, `Speed {math.floor(18 + n * 1.5)}`
		end,
	},
}

function M.capacite(ctx, s)
	return 8 + 4 * ctx.niveau(s, "sac")
end

-- Rareté tirée au sort : `v` entre 0 et 1, la canne augmente la part des raretés élevées.
function M.rarete(ctx, niveau, v)
	local total, poids = 0, {}
	for k, r in ctx.def.jeu.raretes do
		poids[k] = r.chance * (if k == 1 then 1 else 1 + 0.2 * niveau)
		total += poids[k]
	end
	local seuil = v * total
	for k, p in poids do
		seuil -= p
		if seuil < 0 then
			return k
		end
	end
	return 1
end

-- Point d'eau devant le joueur, ou nil.
function M.eauDevant(ctx, racine)
	local regard = racine.CFrame.LookVector
	local mer = ctx.def.mer
	for d = 34, 10, -6 do
		local x, z = racine.CFrame.Position.X + regard.X * d, racine.CFrame.Position.Z + regard.Z * d
		if ctx.R.hauteur(x, z) < mer - 3 and racine.CFrame.Position.Y < mer + 40 then
			return Vector3.new(x, mer, z)
		end
	end
	return nil
end

function M.eau(ctx, point)
	local mieux, rang = math.huge, 1
	for _, l in ctx.def.lieux do
		local d = (point.X - l.x) ^ 2 + (point.Z - l.z) ^ 2
		if l.rang and d < mieux then
			mieux, rang = d, l.rang
		end
	end
	return rang
end

local function annuler(ctx, s)
	if s.ligne then
		s.ligne = nil
		s.facteur = nil
		ctx.ajusterVitesse(s)
		ctx.envoyer(s, { type = "ligne" })
	end
end

function M.aPied(s)
	return s.ligne ~= nil
end

function M.mort(ctx, s)
	annuler(ctx, s)
end

local function lancer(ctx, s)
	if s.ligne then
		if not s.ligne.touche then
			annuler(ctx, s)
		end
		return
	end
	local racine = ctx.racine(s)
	if not racine or not ctx.vivant(s) then
		return
	end
	if #s.donnees.panier >= M.capacite(ctx, s) then
		return ctx.noter(s, "🧺 Panier plein ! Va voir le marchand", "🧺 Basket full! Visit the merchant", "mal")
	end
	local point = M.eauDevant(ctx, racine)
	if not point then
		return ctx.noter(s, "Tourne-toi vers l'eau, plus près du bord", "Face the water, closer to the edge", "mal")
	end
	local rang = M.eau(ctx, point)
	local voulue = ctx.def.jeu.canne[rang]
	if ctx.niveau(s, "canne") < voulue then
		return ctx.noter(
			s,
			`Ces eaux demandent une canne de niveau {voulue}`,
			`These waters need a level {voulue} rod`,
			"mal"
		)
	end
	ctx.descendre(s)
	local attente = ctx.hasard:NextNumber(1.8, 5) * (1 - 0.08 * ctx.niveau(s, "moulinet"))
	s.ligne = { rang = rang, reste = attente }
	s.facteur = 0
	ctx.ajusterVitesse(s)
	ctx.envoyer(s, { type = "ligne", point = point })
end

local function ferrer(ctx, s, reussi)
	local ligne = s.ligne
	if not ligne or not ligne.touche or os.clock() - ligne.touche < 0.2 then
		return
	end
	annuler(ctx, s)
	if reussi ~= true then
		return ctx.noter(s, "Il s'est échappé…", "It got away…", "mal")
	end
	local k = ligne.rarete
	local eau, rarete = ctx.def.jeu.eaux[ligne.rang], ctx.def.jeu.raretes[k]
	local poids = ctx.hasard:NextNumber(0.7, 1.6)
	local valeur = math.max(1, math.floor(eau.valeur * rarete.fois * poids))
	table.insert(s.donnees.panier, valeur)
	local cle = `{ligne.rang}-{k}`
	local nom = eau.poissons[k]
	if not s.donnees.index[cle] then
		s.donnees.index[cle] = true
		local bonus = ctx.gagner(s, eau.valeur * rarete.fois * 2, "nouvelle_espece")
		ctx.noter(s, `📖 Nouvelle espèce : {nom[1]} ! +{bonus}`, `📖 New species: {nom[2]}! +{bonus}`, "rare")
	else
		ctx.noter(
			s,
			`🐟 {nom[1]} ({rarete.nom}) : vaut {valeur}`,
			`🐟 {nom[2]} ({rarete.nomEn}): worth {valeur}`,
			if k >= 4 then "rare" else "bien"
		)
	end
	if k == 5 then
		ctx.noter(nil, `🌟 {s.joueur.Name} a pêché : {nom[1]} !`, `🌟 {s.joueur.Name} caught a {nom[2]}!`, "rare")
	end
	s.change = true
end

function M.action(ctx, s, action, argument)
	if action == "lancer" then
		lancer(ctx, s)
	elseif action == "ferrer" then
		ferrer(ctx, s, argument)
	end
end

function M.demarrer(ctx)
	for _, piece in ctx.jeu:GetChildren() do
		if piece.Name == "Marchand" then
			ctx.invite(piece, {
				fr = "Vendre les poissons",
				en = "Sell fish",
				objetFr = "Marchand",
				objetEn = "Merchant",
				duree = 0.4,
				distance = 14,
			}, function(s)
				local total = 0
				for _, v in s.donnees.panier do
					total += v
				end
				if total == 0 then
					return ctx.noter(s, "Ton panier est vide", "Your basket is empty", "mal")
				end
				s.donnees.panier = {}
				local gain = ctx.gagner(s, total, "poissons")
				ctx.noter(s, `🐚 Vendu pour {gain}`, `🐚 Sold for {gain}`, "bien")
				s.change = true
			end)
		end
	end
end

function M.entrer(_, s)
	s.donnees.panier = s.donnees.panier or {}
	s.donnees.index = s.donnees.index or {}
end

function M.objectif(ctx, s)
	if #s.donnees.panier >= M.capacite(ctx, s) then
		return "Panier plein : vends au marchand 🐚", "Basket full: sell to the merchant 🐚"
	end
	local n = ctx.compter(s.donnees.index)
	if n == 0 then
		return "Va au bout du ponton et lance ta ligne 🎣", "Walk to the end of the pier and cast 🎣"
	end
	for rang, voulue in ctx.def.jeu.canne do
		if ctx.niveau(s, "canne") < voulue then
			return `Espèces : {n}/25. Canne niveau {voulue} = nouvelles eaux`,
				`Species: {n}/25. Level {voulue} rod = new waters`
		elseif not s.donnees.index[`{rang}-1`] then
			local l
			for _, lieu in ctx.def.lieux do
				l = if lieu.rang == rang then lieu else l
			end
			return `Nouvelles eaux ouvertes : {l.nom} 🌊`, `New waters open: {l.nomEn} 🌊`
		end
	end
	return `Espèces découvertes : {n}/25`, `Species found: {n}/25`
end

function M.jauges(ctx, s)
	return {
		{ icone = "🧺", valeur = #s.donnees.panier, max = M.capacite(ctx, s) },
		{ icone = "📖", valeur = ctx.compter(s.donnees.index), max = 25 },
	}
end

function M.pas(ctx, dt)
	for _, s in ctx.sessions do
		local ligne = s.ligne
		if s.pret and ligne then
			ligne.reste -= dt
			if not ligne.touche and ligne.reste <= 0 then
				ligne.touche, ligne.reste = os.clock(), FERRAGE
				ligne.rarete = M.rarete(ctx, ctx.niveau(s, "canne"), ctx.hasard:NextNumber())
				-- plus le poisson est rare, plus la zone verte est étroite et le curseur rapide
				ctx.envoyer(
					s,
					{ type = "touche", zone = 0.34 - ligne.rarete * 0.04, vitesse = 0.75 + ligne.rarete * 0.14 }
				)
			elseif ligne.touche and ligne.reste <= 0 then
				ferrer(ctx, s, false)
			end
		end
	end
end

return M
