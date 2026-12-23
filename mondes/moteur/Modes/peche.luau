--[[
	Mode Pêche : lancer la ligne au bord de l'eau, ferrer au bon moment, vendre, acheter une
	meilleure canne, rejoindre des eaux plus riches. Vingt-cinq espèces à collectionner.
]]

local M = {
	planeur = true,
	gainLieu = 20,
	renaissance = 100000,
	bouton = { fr = "🎣 Lancer", en = "🎣 Cast", action = "lancer" },
}

local FERRAGE = 6 -- secondes pour réussir le ferrage
local CONCOURS, ENTRE = 120, 600 -- durée d'un concours, puis attente avant le suivant
local CASIERS, PRISE, PLEIN = 3, 90, 12 -- casiers par joueur, secondes par prise, prises au plus

local concours = { attente = 240 }
M.concours = concours

function M.sansEvenement() -- une seule grande annonce à la fois
	return concours.fin ~= nil or concours.attente < 100
end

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
		effet = function(n, fois) -- `fois` : pass Panier géant
			local places = (8 + n * 4) * (fois or 1)
			return `{places} poissons`, `{places} fish`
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
	return (8 + 4 * ctx.niveau(s, "sac")) * ctx.achat(s, "sac")
end

-- Chance de chaque rareté pour une canne de ce niveau, entre 0 et 1 ; affichées dans la fiche.
function M.chances(ctx, niveau)
	local total, poids = 0, {}
	for k, r in ctx.def.jeu.raretes do
		poids[k] = r.chance * (if k == 1 then 1 else 1 + 0.2 * niveau)
		total += poids[k]
	end
	for k, p in poids do
		poids[k] = p / total
	end
	return poids
end

-- Rareté tirée au sort : `v` entre 0 et 1, la canne augmente la part des raretés élevées.
function M.rarete(ctx, niveau, v)
	local seuil = v
	for k, p in M.chances(ctx, niveau) do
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
M.nouveauCorps = M.mort

-- Aquarium : les cinq plus belles espèces de chacun ; les deux premières nagent au port.
M.VITRINE, M.PRIME = 5, 0.02 -- places, et gains en plus pour chaque place occupée

local function garnir(ctx)
	local bassin = ctx.jeu:FindFirstChild("Aquarium")
	if not bassin then
		return
	end
	bassin.Poissons:ClearAllChildren()
	for _, s in ctx.sessions do
		for k = 1, if s.pret and s.donnees.aquarium then math.min(2, #s.donnees.aquarium) else 0 do
			local o = s.donnees.aquarium[k]
			local modele = ctx.montures:FindFirstChild("poisson" .. o.k)
			local eau = ctx.def.jeu.eaux[o.r]
			if modele and eau then
				local copie = modele:Clone()
				copie.PrimaryPart.Anchored = true
				copie.PrimaryPart.CFrame = CFrame.new(bassin.PrimaryPart.CFrame.Position)
				local g = Instance.new("BillboardGui")
				g.Size, g.StudsOffset, g.MaxDistance = UDim2.fromScale(5, 0.9), Vector3.new(0, 1.3, 0), 34
				local t = Instance.new("TextLabel")
				t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
				t.Font, t.TextColor3, t.TextStrokeTransparency = Enum.Font.FredokaOne, Color3.new(1, 1, 1), 0.4
				t.Text = `{eau.poissons[o.k][2]} · {s.joueur.DisplayName}`
				t.Parent = g
				g.Parent = copie.PrimaryPart
				copie.Parent = bassin.Poissons
			end
		end
	end
end

local function exposer(ctx, s, r, k, valeur)
	local liste = s.donnees.aquarium
	local place = nil
	for i, o in liste do
		if o.r == r and o.k == k then
			place = i
		end
	end
	if place then -- même espèce : seulement si elle est plus belle
		if liste[place].v >= valeur then
			return
		end
		table.remove(liste, place)
	elseif #liste >= M.VITRINE and liste[#liste].v >= valeur then
		return
	end
	table.insert(liste, { r = r, k = k, v = valeur })
	table.sort(liste, function(a, b)
		return a.v > b.v
	end)
	liste[M.VITRINE + 1] = nil
	s.bonus.aquarium = 1 + M.PRIME * #liste
	garnir(ctx)
	if not place then
		ctx.signaler(s, "vitrine", 1)
		ctx.noter(
			s,
			`🐠 Dans ton aquarium : gains +{math.floor(#liste * M.PRIME * 100 + 0.5)} %`,
			`🐠 Now in your aquarium: earnings +{math.floor(#liste * M.PRIME * 100 + 0.5)}%`,
			"bien"
		)
	end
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
		s.serie = 0
		return ctx.noter(s, "Il s'est échappé…", "It got away…", "mal")
	end
	local k = ligne.rarete
	local eau, rarete = ctx.def.jeu.eaux[ligne.rang], ctx.def.jeu.raretes[k]
	local poids = ctx.hasard:NextNumber(0.7, 1.6)
	-- série de ferrages réussis : +5 % par prise, jusqu'à +50 % ; un seul raté la remet à zéro
	s.serie = (s.serie or 0) + 1
	local prime = 1 + math.min(0.5, 0.05 * (s.serie - 1))
	local valeur = math.max(1, math.floor(eau.valeur * rarete.fois * poids * prime))
	if s.serie % 5 == 0 then
		local pc = math.floor(prime * 100 - 99.5)
		ctx.noter(s, `🔥 {s.serie} prises d'affilée : +{pc} %`, `🔥 {s.serie} catches in a row: +{pc}%`, "rare")
	end
	ctx.signaler(s, "poisson", 1)
	if k >= 4 then
		ctx.signaler(s, "rare", 1)
	end
	if concours.fin then -- au poids et à la rareté, pas à l'eau : un débutant peut gagner
		local points = math.floor(poids * (1 + k * k) * 10)
		if points > (concours.points[s] or 0) then
			concours.points[s] = points
			ctx.noter(s, `🏅 Concours : {points} points`, `🏅 Contest: {points} points`, "bien")
		end
	end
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
	if k >= 2 then
		exposer(ctx, s, ligne.rang, k, valeur)
	end
	if k == 5 then
		ctx.noter(nil, `🌟 {s.joueur.Name} a pêché : {nom[1]} !`, `🌟 {s.joueur.Name} caught a {nom[2]}!`, "rare")
	end
	s.change = true
end

-- Casiers : posés dans l'eau, ils pêchent tout seuls, même quand on n'est pas là.
function M.prises(c)
	return math.clamp(math.floor((os.time() - c.t) / PRISE), 0, PLEIN)
end
function M.prixCasier(s)
	return ({ 0, 1500, 12000 })[#s.donnees.casiers + 1]
end

local function relever(ctx, s, c)
	local n = math.min(M.prises(c), M.capacite(ctx, s) - #s.donnees.panier)
	if n <= 0 then
		local plein = #s.donnees.panier >= M.capacite(ctx, s)
		return ctx.noter(
			s,
			if plein then "🧺 Panier plein !" else "Rien pour l'instant : reviens plus tard",
			if plein then "🧺 Basket full!" else "Nothing yet: come back later",
			"mal"
		)
	end
	local valeur = ctx.def.jeu.eaux[c.rang].valeur
	for _ = 1, n do
		table.insert(s.donnees.panier, math.max(1, math.floor(valeur * ctx.hasard:NextNumber(0.8, 2.2))))
	end
	c.t = if M.prises(c) >= PLEIN then os.time() else c.t + n * PRISE
	ctx.signaler(s, "casier", n)
	ctx.noter(s, `🦞 {n} prise(s) dans ton casier`, `🦞 {n} catch(es) in your trap`, "bien")
	s.change = true
end

local function montrerCasier(ctx, s, c)
	local m = ctx.montures.casier:Clone()
	m.PrimaryPart.Anchored = true
	m.PrimaryPart.CFrame = CFrame.new(c.x, ctx.def.mer, c.z) * m.PrimaryPart.CFrame
	m.Name = "Casier"
	ctx.invite(m.PrimaryPart, {
		fr = "Relever",
		en = "Collect",
		objetFr = `Casier de {s.joueur.Name}`,
		objetEn = `{s.joueur.Name}'s trap`,
		duree = 0.6,
		distance = 24,
	}, function(qui)
		if qui == s then
			relever(ctx, s, c)
		else
			ctx.noter(qui, "Ce casier n'est pas à toi", "This trap isn't yours", "mal")
		end
	end)
	m.Parent = ctx.jeu
	table.insert(s.flotteurs, m)
end

local function poserCasier(ctx, s)
	local liste, racine = s.donnees.casiers, ctx.racine(s)
	if #liste >= CASIERS or not racine or not ctx.vivant(s) then
		return
	end
	local point = M.eauDevant(ctx, racine)
	if not point then
		return ctx.noter(s, "Place-toi face à l'eau, près du bord", "Stand by the edge, facing the water", "mal")
	end
	local rang = M.eau(ctx, point)
	if ctx.niveau(s, "canne") < ctx.def.jeu.canne[rang] then
		return ctx.noter(s, "Ces eaux sont encore trop difficiles", "These waters are still too hard", "mal")
	end
	for _, c in liste do
		if (c.x - point.X) ^ 2 + (c.z - point.Z) ^ 2 < 30 ^ 2 then
			return ctx.noter(s, "Trop près d'un autre casier", "Too close to another trap", "mal")
		end
	end
	local prix = M.prixCasier(s)
	if prix > 0 and not ctx.API.depenserMonnaie(s.joueur, prix, "casier") then
		return ctx.noter(s, `Il te faut {prix} pour ça`, `You need {prix} for that`, "mal")
	end
	local c = { x = math.floor(point.X), z = math.floor(point.Z), rang = rang, t = os.time() }
	table.insert(liste, c)
	montrerCasier(ctx, s, c)
	ctx.noter(
		s,
		"🦞 Casier posé ! Reviens dans quelques minutes",
		"🦞 Trap set! Come back in a few minutes",
		"bien"
	)
	s.change = true
end

function M.fiche(ctx, s)
	local lignes = {}
	local reste = math.max(0, math.ceil((concours.fin or concours.attente) / 60))
	table.insert(lignes, {
		cle = "Concours",
		fr = if concours.fin then "🏅 Concours en cours !" else `🏅 Prochain concours dans {reste} min`,
		en = if concours.fin then "🏅 Contest running!" else `🏅 Next contest in {reste} min`,
		basFr = "Le plus gros poisson gagne. Tout le monde a une chance",
		basEn = "The biggest fish wins. Everyone has a chance",
	})
	for k, c in s.donnees.casiers do
		local n = M.prises(c)
		table.insert(lignes, {
			cle = "Casier" .. k,
			fr = `🦞 Casier {k}  ·  {n}/{PLEIN}`,
			en = `🦞 Trap {k}  ·  {n}/{PLEIN}`,
			basFr = if n >= PLEIN then "Plein : va le relever !" else "Une prise toutes les 90 secondes",
			basEn = if n >= PLEIN then "Full: go collect it!" else "One catch every 90 seconds",
			part = n / PLEIN,
			boutonFr = "Enlever",
			boutonEn = "Remove",
			action = "enlever_casier",
			argument = k,
			confirmer = true,
		})
	end
	if #s.donnees.casiers < CASIERS then
		local prix = M.prixCasier(s)
		table.insert(lignes, {
			cle = "Poser",
			fr = "🦞 Poser un casier ici",
			en = "🦞 Set a trap here",
			basFr = "Il pêche tout seul, même en ton absence",
			basEn = "It fishes on its own, even while you're away",
			boutonFr = if prix == 0 then "Gratuit" else tostring(prix),
			boutonEn = if prix == 0 then "Free" else tostring(prix),
			action = "casier",
		})
	end
	local prises, catches = {}, {}
	for k, o in s.donnees.aquarium do
		local eau = ctx.def.jeu.eaux[o.r]
		prises[k], catches[k] = `{eau.poissons[o.k][1]} ({o.v})`, `{eau.poissons[o.k][2]} ({o.v})`
	end
	table.insert(lignes, {
		cle = "Aquarium",
		fr = `🐠 Mon aquarium {#prises}/{M.VITRINE}  ·  gains +{math.floor(#prises * M.PRIME * 100 + 0.5)} %`,
		en = `🐠 My aquarium {#prises}/{M.VITRINE}  ·  earnings +{math.floor(#prises * M.PRIME * 100 + 0.5)}%`,
		basFr = if prises[1] then table.concat(prises, ", ") else "Pêche une espèce peu commune pour le remplir",
		basEn = if catches[1] then table.concat(catches, ", ") else "Catch an uncommon species to fill it",
		part = #prises / M.VITRINE,
	})
	for rang, eau in ctx.def.jeu.eaux do
		local vus, n = {}, 0
		for k = 1, 5 do
			local eu = s.donnees.index[`{rang}-{k}`]
			n += if eu then 1 else 0
			vus[k] = eu and eau.poissons[k] or { "?", "?" }
		end
		local fr, en = {}, {}
		for k, v in vus do
			fr[k], en[k] = v[1], v[2]
		end
		table.insert(lignes, {
			cle = "Eau" .. rang,
			fr = `📖 Eaux {rang}  ·  {n}/5`,
			en = `📖 Waters {rang}  ·  {n}/5`,
			basFr = table.concat(fr, ", "),
			basEn = table.concat(en, ", "),
			part = n / 5,
		})
	end
	table.insert(
		lignes,
		ctx.Contenu.ligneChances(
			"🎲 Tes chances à chaque prise",
			"🎲 Your odds on every catch",
			ctx.def.jeu.raretes,
			M.chances(ctx, ctx.niveau(s, "canne"))
		)
	)
	return { lignes = lignes }
end

function M.renaitre(_, s)
	s.donnees.panier = {}
end

local function annoncer(ctx, fr, en, duree)
	for _, s in ctx.sessions do
		if s.pret then
			ctx.envoyer(s, { type = "bandeau", fr = fr, en = en, duree = duree })
			s.change = true
		end
	end
end

local function finirConcours(ctx)
	local rangs = {}
	for s, points in concours.points do
		if ctx.sessions[s.joueur] == s then
			table.insert(rangs, { s = s, points = points })
		end
	end
	table.sort(rangs, function(a, b)
		return a.points > b.points
	end)
	for k, r in rangs do
		local gain = ctx.gagner(r.s, ctx.echelle(r.s) * (({ 1.6, 1.1, 0.8 })[k] or 0.4), "concours")
		ctx.signaler(r.s, "concours", 1)
		ctx.noter(
			r.s,
			`{({ "🥇", "🥈", "🥉" })[k] or "🏅"} Concours : place {k} avec {r.points} points +{gain}`,
			`{({ "🥇", "🥈", "🥉" })[k] or "🏅"} Contest: rank {k} with {r.points} points +{gain}`,
			"rare"
		)
	end
	if rangs[1] then
		local nom = rangs[1].s.joueur.Name
		ctx.noter(nil, `🥇 {nom} gagne le concours de pêche !`, `🥇 {nom} wins the fishing contest!`, "rare")
	end
	concours.fin, concours.points, concours.attente = nil, nil, ENTRE
	for _, s in ctx.sessions do
		ctx.envoyer(s, { type = "bandeau" })
		s.change = true
	end
end

function M.lancerConcours(ctx)
	concours.fin, concours.points = CONCOURS, {}
	annoncer(ctx, "🏅 Concours : pêche le plus gros poisson !", "🏅 Contest: catch the biggest fish!", CONCOURS)
end

local function tenirConcours(ctx, dt)
	if concours.fin then
		concours.fin -= dt
		if concours.fin <= 0 then
			finirConcours(ctx)
		end
		return
	end
	local presents = false
	for _, s in ctx.sessions do
		presents = presents or s.pret
	end
	concours.attente -= if presents then dt else 0
	if concours.attente <= 0 then
		if ctx.systemes.Evenements.actuel then
			concours.attente = 10
		else
			M.lancerConcours(ctx)
		end
	end
end

function M.action(ctx, s, action, argument)
	if action == "lancer" then
		lancer(ctx, s)
	elseif action == "ferrer" then
		ferrer(ctx, s, argument)
	elseif action == "casier" then
		poserCasier(ctx, s)
	elseif action == "enlever_casier" and s.donnees.casiers[argument] then
		table.remove(s.donnees.casiers, argument)
		table.remove(s.flotteurs, argument):Destroy()
		s.change = true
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
				ctx.signaler(s, "vente", 1)
				ctx.noter(s, `🐚 Vendu pour {gain}`, `🐚 Sold for {gain}`, "bien")
				s.change = true
			end)
		end
	end
end

function M.entrer(ctx, s)
	s.donnees.panier = s.donnees.panier or {}
	s.donnees.index = s.donnees.index or {}
	s.donnees.casiers = s.donnees.casiers or {}
	s.flotteurs = {}
	local propres = {} -- une prise abîmée dans la sauvegarde est retirée
	for _, o in s.donnees.aquarium or {} do
		if
			type(o) == "table"
			and ctx.def.jeu.eaux[o.r]
			and ctx.def.jeu.raretes[o.k]
			and type(o.v) == "number"
			and #propres < M.VITRINE
		then
			table.insert(propres, o)
		end
	end
	s.donnees.aquarium = propres
	s.bonus.aquarium = if #propres > 0 then 1 + M.PRIME * #propres else nil
	task.defer(garnir, ctx) -- une fois le joueur vraiment entré
	for _, c in s.donnees.casiers do
		montrerCasier(ctx, s, c)
	end
end

function M.sortir(ctx, s)
	for _, m in s.flotteurs do
		m:Destroy()
	end
	if concours.points then
		concours.points[s] = nil
	end
	s.pret = false
	garnir(ctx)
end

-- Monstre marin : il tire dans l'autre sens, il faut être plusieurs ou très rapide.
M.evenements = {
	monstre = function(ctx, s)
		local evenements, defis = ctx.systemes.Evenements, ctx.systemes.Defis
		local modele = ctx.montures:FindFirstChild("monstre")
		local m = ctx.def.jeu.monstre or {}
		local nom, nomEn, icone = m.nom or "Monstre marin", m.nomEn or "Sea monster", m.emoji or "🐙"
		local _, lieu = evenements.place(ctx, s, 0.5, 1)
		local mer, mieux, point = ctx.def.mer, math.huge, nil
		for k = 0, 35 do -- eau franche la plus proche du lieu, jusque sous le monstre
			local a = k * math.pi / 18
			local function profond(d)
				return ctx.R.hauteur(lieu.x + math.cos(a) * d, lieu.z + math.sin(a) * d) < mer - 5
			end
			for d = lieu.r * 0.5, lieu.r + 200, 6 do
				if profond(d) and profond(d + 14) then
					if d < mieux then
						mieux = d
						point = Vector3.new(lieu.x + math.cos(a) * (d + 14), mer, lieu.z + math.sin(a) * (d + 14))
					end
					break
				end
			end
		end
		if not modele or not point then
			return nil
		end
		local copie = modele:Clone()
		copie.Name = "Evenement"
		copie.PrimaryPart.Anchored = true
		copie.PrimaryPart.CFrame = CFrame.lookAt(point, Vector3.new(lieu.x, mer, lieu.z)) * copie.PrimaryPart.CFrame
		copie.Parent = ctx.jeu
		local n = #evenements.presents(ctx)
		local e = defis.briser(ctx, {
			modele = copie,
			piece = copie.PrimaryPart,
			pv = 20 + 14 * n,
			regain = 0.5 * n,
			duree = 110,
			fr = "Tirer la ligne",
			en = "Pull the line",
			objetFr = nom,
			objetEn = nomEn,
			distance = 48,
			payer = function(j, part)
				local gain = ctx.gagner(j, ctx.echelle(j) * (1.1 + 0.6 * part), "monstre")
				ctx.signaler(j, "monstre", 1)
				ctx.noter(
					j,
					`{icone} Le monstre abandonne son trésor +{gain}`,
					`{icone} The monster drops its treasure +{gain}`,
					"rare"
				)
			end,
		})
		evenements.annoncer(
			ctx,
			`{icone} {nom} : {lieu.nom} ! Tirez ensemble`,
			`{icone} {nomEn}: {lieu.nomEn}! Pull together`,
			e.duree,
			point + Vector3.new(0, 20, 0)
		)
		return e
	end,
}

-- La canne ouvre les eaux plus riches ; le panier suit.
function M.conseil(ctx, s)
	local c = ctx.niveau(s, "canne")
	return if c < 8 and c <= ctx.niveau(s, "sac") + 1 then "canne" else nil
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
	tenirConcours(ctx, dt)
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
