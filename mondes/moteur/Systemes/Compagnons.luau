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
-- Tenues : pour le plaisir, sans aucun avantage. `partie` : là où le modèle s'accroche.
M.CHAPEAUX = {
	{ cle = "paille", icone = "👒", fr = "Chapeau de paille", en = "Straw Hat", prix = 5, niveau = 1 },
	{ cle = "bonnet", icone = "🧢", fr = "Bonnet à pompon", en = "Bobble Hat", prix = 14, niveau = 2 },
	{ cle = "haut_de_forme", icone = "🎩", fr = "Haut-de-forme", en = "Top Hat", prix = 45, niveau = 5 },
	{ cle = "casque", icone = "🪖", fr = "Casque à cornes", en = "Horned Helmet", prix = 120, niveau = 9 },
	{ cle = "fleurs", icone = "🌸", fr = "Couronne de fleurs", en = "Flower Crown", prix = 260, niveau = 13 },
	{ cle = "couronne", icone = "👑", fr = "Couronne d'or", en = "Golden Crown", prix = 800, niveau = 20 },
}
M.CAPES = {
	{ cle = "rouge", icone = "🟥", fr = "Cape rouge", en = "Red Cape", prix = 10, niveau = 2 },
	{ cle = "foret", icone = "🟩", fr = "Cape des bois", en = "Forest Cape", prix = 40, niveau = 5 },
	{ cle = "ocean", icone = "🟦", fr = "Cape de l'océan", en = "Ocean Cape", prix = 110, niveau = 9 },
	{ cle = "royale", icone = "🟪", fr = "Cape royale", en = "Royal Cape", prix = 420, niveau = 16 },
}
local GENRES = {
	compagnon = { liste = M.COMPAGNONS, champ = "compagnons", porte = "compagnon", attribut = "Compagnon" },
	trainee = { liste = M.TRAINEES, champ = "trainees", porte = "trainee", attribut = "Trainee" },
	chapeau = { liste = M.CHAPEAUX, champ = "chapeaux", porte = "chapeau", partie = "Head" },
	cape = { liste = M.CAPES, champ = "capes", porte = "cape", partie = "UpperTorso" },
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
		if g.attribut then
			s.joueur:SetAttribute(g.attribut, d[g.porte])
		end
	end
	local c = d.compagnon and chercher(GENRES.compagnon, d.compagnon)
	s.bonus.compagnon = c and 1 + c.bonus or nil
end

function M.entrer(_, s)
	local d = s.donnees
	for _, g in GENRES do
		d[g.champ] = d[g.champ] or {} -- un choix qui n'existe plus est oublié
		if d[g.porte] and not (chercher(g, d[g.porte]) and d[g.champ][d[g.porte]]) then
			d[g.porte] = nil
		end
	end
	appliquer(s)
end

-- Met ou retire chapeau et cape. Sans tête ou sans buste, on part du centre du personnage.
local function habiller(ctx, s)
	local perso = s.joueur.Character
	if not ctx.racine(s) then
		return
	end
	for genre, g in GENRES do
		if g.partie then
			local cle = s.donnees[g.porte]
			for _, o in g.liste do
				local vieux = perso:FindFirstChild(`Accroche_{genre}_{o.cle}`)
				if vieux and o.cle ~= cle then
					vieux:Destroy()
				end
			end
			if cle and not perso:FindFirstChild(`Accroche_{genre}_{cle}`) then
				local decalage = if perso:FindFirstChild(g.partie)
					then CFrame.new()
					else CFrame.new(0, if genre == "chapeau" then 1.5 else 0.2, 0)
				ctx.accrocher(s, `{genre}_{cle}`, decalage, g.partie)
			end
		end
	end
end

function M.apparu(ctx, s)
	habiller(ctx, s)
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
	habiller(ctx, s)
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
