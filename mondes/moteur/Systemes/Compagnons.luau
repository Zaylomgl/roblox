--[[
	Compagnons et traînées, achetés avec la monnaie du jeu (jamais au hasard). Le serveur garde
	le choix ; chaque joueur les anime chez lui d'après les attributs « Compagnon » et « Trainee ».
]]

local M = {}

-- `prix` se compte en « récompenses de lieu » du monde, `bonus` s'ajoute aux gains.
M.COMPAGNONS = {
	{ cle = "lapin", icone = "🐇", fr = "Lapin", en = "Bunny", prix = 6, niveau = 1, bonus = 0.03 },
	{ cle = "chat", icone = "🐈", fr = "Chat", en = "Cat", prix = 20, niveau = 3, bonus = 0.05 },
	{ cle = "renard", icone = "🦊", fr = "Renard", en = "Fox", prix = 60, niveau = 6, bonus = 0.07 },
	{ cle = "loup", icone = "🐺", fr = "Loup", en = "Wolf", prix = 160, niveau = 10, bonus = 0.1 },
	{ cle = "hibou", icone = "🦉", fr = "Hibou", en = "Owl", prix = 400, niveau = 15, bonus = 0.13 },
	{ cle = "dragonnet", icone = "🐉", fr = "Dragonnet", en = "Baby Dragon", prix = 1000, niveau = 22, bonus = 0.18 },
}
M.TRAINEES = {
	{
		cle = "poussiere",
		icone = "✨",
		fr = "Poussière d'or",
		en = "Gold Dust",
		prix = 12,
		niveau = 2,
		couleur = { 255, 214, 120 },
	},
	{
		cle = "feuilles",
		icone = "🍃",
		fr = "Feuilles",
		en = "Leaves",
		prix = 35,
		niveau = 5,
		couleur = { 130, 214, 120 },
	},
	{ cle = "glace", icone = "❄️", fr = "Givre", en = "Frost", prix = 90, niveau = 8, couleur = { 150, 226, 255 } },
	{
		cle = "braise",
		icone = "🔥",
		fr = "Braise",
		en = "Ember",
		prix = 220,
		niveau = 12,
		couleur = { 255, 126, 60 },
	},
	{
		cle = "nuit",
		icone = "🌌",
		fr = "Nuit étoilée",
		en = "Starry Night",
		prix = 600,
		niveau = 18,
		couleur = { 160, 120, 255 },
	},
}
local GENRES = {
	compagnon = { liste = M.COMPAGNONS, champ = "compagnons", porte = "compagnon", attribut = "Compagnon" },
	trainee = { liste = M.TRAINEES, champ = "trainees", porte = "trainee", attribut = "Trainee" },
}

local function prix(ctx, o)
	return math.floor(o.prix * math.max(10, ctx.Mode.gainLieu or 40))
end

local function chercher(g, cle)
	for _, o in g.liste do
		if o.cle == cle then
			return o
		end
	end
	return nil
end

local function appliquer(s)
	local d = s.donnees
	for _, g in GENRES do
		s.joueur:SetAttribute(g.attribut, d[g.porte])
	end
	local c = d.compagnon and chercher(GENRES.compagnon, d.compagnon)
	s.bonus.compagnon = c and 1 + c.bonus or nil
end

function M.entrer(_, s)
	local d = s.donnees
	d.compagnons, d.trainees = d.compagnons or {}, d.trainees or {}
	for _, g in GENRES do -- un choix qui n'existe plus est oublié
		if d[g.porte] and not (chercher(g, d[g.porte]) and d[g.champ][d[g.porte]]) then
			d[g.porte] = nil
		end
	end
	appliquer(s)
end

function M.action(ctx, s, action, argument)
	local g = GENRES[action]
	if not g then
		return false
	end
	local o = type(argument) == "string" and chercher(g, argument)
	if not o then
		return true
	end
	local d = s.donnees
	if d[g.champ][o.cle] then
		d[g.porte] = if d[g.porte] == o.cle then nil else o.cle
	elseif s.niveau < o.niveau then
		ctx.noter(s, `Il faut être niveau {o.niveau}`, `You need to be level {o.niveau}`, "mal")
		return true
	elseif not ctx.API.depenserMonnaie(s.joueur, prix(ctx, o), action) then
		ctx.noter(s, `Il te faut {prix(ctx, o)} pour ça`, `You need {prix(ctx, o)} for that`, "mal")
		return true
	else
		d[g.champ][o.cle] = true
		d[g.porte] = o.cle
		ctx.noter(s, `{o.icone} {o.fr} : à toi !`, `{o.icone} {o.en}: all yours!`, "rare")
	end
	appliquer(s)
	s.change = true
	return true
end

function M.etat(ctx, s, message)
	local d = s.donnees
	message.collection = {}
	for genre, g in GENRES do
		local r = {}
		for k, o in g.liste do
			r[k] = {
				cle = o.cle,
				icone = o.icone,
				fr = o.fr,
				en = o.en,
				niveau = o.niveau,
				prix = prix(ctx, o),
				bonus = o.bonus,
				eu = d[g.champ][o.cle] == true,
				porte = d[g.porte] == o.cle,
			}
		end
		message.collection[genre] = r
	end
end

return M
