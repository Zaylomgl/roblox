--[[
	Mode Jardin : semer, arroser, récolter, vendre au marché. Les plantes poussent en temps réel, même
	quand le joueur est parti : c'est la raison de revenir. Les graines rares se trouvent dans des
	serres oubliées, de plus en plus loin. La pluie, l'orage, la neige, la brume et la nuit changent
	parfois une plante : elle vaut alors bien plus.

	Une plante : { c = culture, d = semée à, f = mûre à, a = arrosée, m = mutation } ; dates en os.time().
]]

local M = {
	pasVitesse = 1.5,
	gainLieu = 25,
	renaissance = 250000,
	perte = { "plantes et panier", "plants and basket" }, -- ce que la renaissance emporte en plus
	bouton = { fr = "🌱 Jardiner", en = "🌱 Garden", action = "jardiner" },
}

local CARRES, DEPART = 12, 4 -- carrés de terre d'un potager, et combien sont ouverts au début
local PORTEE = 34 -- le bouton agit depuis n'importe où dans son potager
local ETAPES = { 0.35, 0.7, 1.1, 1.5 } -- taille de la plante, de la pousse au fruit mûr
local ENTRAIDE = 0.1 -- part de la récolte offerte à qui arrose chez les autres, plafonnée
local DEMANDE, PRIX_DEMANDE = 240, 2 -- secondes entre deux envies du marché, et prix payé
local SAISON = 45 -- secondes entre deux tirages de mutation, quand le temps s'y prête

-- `temps` : météo du monde (Systemes/Ciel) ou « nuit » ; sans lui, tirée à la maturité.
-- `chance` en %, par plante et par tirage. On garde toujours la plus précieuse.
M.MUTATIONS = {
	{ cle = "geante", nom = "Géante", nomEn = "Giant", icone = "💪", chance = 8, fois = 2 },
	{ cle = "perlee", nom = "Perlée", nomEn = "Dewy", icone = "💧", chance = 20, fois = 2, temps = "pluie" },
	{ cle = "lunaire", nom = "Lunaire", nomEn = "Moonlit", icone = "🌙", chance = 5, fois = 3, temps = "nuit" },
	{ cle = "brumeuse", nom = "Brumeuse", nomEn = "Misty", icone = "🌫️", chance = 12, fois = 3, temps = "brume" },
	{ cle = "givree", nom = "Givrée", nomEn = "Frosted", icone = "❄️", chance = 12, fois = 4, temps = "neige" },
	{ cle = "doree", nom = "Dorée", nomEn = "Golden", icone = "✨", chance = 2, fois = 6 },
	{ cle = "foudre", nom = "Foudroyée", nomEn = "Shocked", icone = "⚡", chance = 6, fois = 10, temps = "orage" },
}
M.ETAPES, M.SAISON, M.DEPART = ETAPES, SAISON, DEPART
local MUTATION = {}
for _, m in M.MUTATIONS do
	MUTATION[m.cle] = m
end
-- Teinte et matière des plantes mutées ; la géante garde les siennes.
local ROBES = {
	perlee = { Color3.fromRGB(150, 220, 255), Enum.Material.Glass },
	lunaire = { Color3.fromRGB(190, 190, 255), Enum.Material.Neon },
	brumeuse = { Color3.fromRGB(214, 220, 226), Enum.Material.Glass },
	givree = { Color3.fromRGB(196, 236, 255), Enum.Material.Ice },
	doree = { Color3.fromRGB(255, 205, 70), Enum.Material.Metal },
	foudre = { Color3.fromRGB(255, 240, 90), Enum.Material.Neon },
}

M.ameliorations = {
	{
		cle = "terrain",
		icone = "🟫",
		nom = "Terrain",
		nomEn = "Land",
		max = CARRES - DEPART,
		base = 60,
		facteur = 2.7,
		effet = function(n)
			return `{DEPART + n} carrés`, `{DEPART + n} beds`
		end,
	},
	{
		cle = "engrais",
		icone = "🌾",
		nom = "Engrais",
		nomEn = "Fertilizer",
		max = 15,
		base = 50,
		facteur = 2.1,
		effet = function(n)
			return `Récoltes +{n * 15} %`, `Harvest value +{n * 15}%`
		end,
	},
	{
		cle = "arrosoir",
		icone = "🚿",
		nom = "Arrosoir",
		nomEn = "Watering Can",
		max = 8,
		base = 45,
		facteur = 2.3,
		effet = function(n)
			return `Arroser : −{20 + n * 5} % d'attente`, `Watering: −{20 + n * 5}% waiting`
		end,
	},
	{
		cle = "sac",
		icone = "🧺",
		nom = "Panier",
		nomEn = "Basket",
		max = 8,
		base = 35,
		facteur = 2.1,
		effet = function(n, fois) -- `fois` : pass Panier géant
			local places = (10 + n * 5) * (fois or 1)
			return `{places} récoltes`, `{places} crops`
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

-- Les mutations que le climat de ce monde permet : jamais de « givrée » promise où il ne neige pas.
function M.possibles(ctx)
	local climat, liste = ctx.systemes.Ciel.climat(ctx.def), {}
	for _, m in M.MUTATIONS do
		if m.temps == nil or m.temps == "nuit" or climat[m.temps] then
			table.insert(liste, m)
		end
	end
	return liste
end

local libres = {} -- [numéro] = potager sans jardinier
local marche = { reste = 60 } -- { culture demandée, reste avant la suivante }
M.marche = marche

local function cultures(ctx)
	return ctx.def.jeu.cultures
end

function M.capacite(ctx, s)
	return (10 + 5 * ctx.niveau(s, "sac")) * ctx.achat(s, "sac")
end

local function carres(ctx, s)
	return DEPART + ctx.niveau(s, "terrain")
end

-- Une culture se sème dès que l'on a trouvé la graine de son rang.
function M.connue(ctx, s, c)
	local rang = cultures(ctx)[c] and cultures(ctx)[c].rang
	return rang == 1 or rang ~= nil and s.donnees.graines[tostring(rang)] == true
end

-- Ce que paie le marché pour une récolte { c, m }, avant les bonus communs à tous les gains.
function M.valeur(ctx, s, o)
	local mutation = MUTATION[o.m]
	return cultures(ctx)[o.c].valeur
		* (1 + 0.15 * ctx.niveau(s, "engrais"))
		* (1 + 0.02 * ctx.compter(s.donnees.index))
		* (if mutation then mutation.fois else 1)
		* (if marche.culture == o.c then PRIX_DEMANDE else 1)
end

local function nommer(ctx, o)
	local c, m = cultures(ctx)[o.c], MUTATION[o.m]
	return if m then `{m.icone} {c.nom} · {m.nom}` else c.nom, if m then `{m.icone} {m.nomEn} {c.nomEn}` else c.nomEn
end

-- Taille de la plante, de 1 (pousse) à #ETAPES (mûre).
function M.etape(p, maintenant)
	if maintenant >= p.f then
		return #ETAPES
	end
	return 1 + math.floor((maintenant - p.d) / math.max(1, p.f - p.d) * (#ETAPES - 1))
end

--------------------------------------------------------------------------------
-- Ce qu'on voit
--------------------------------------------------------------------------------

local function dessiner(ctx, s, k)
	local p, carre = s.donnees.semis[tostring(k)], s.potager["Carre" .. k]
	local ouvert = k <= carres(ctx, s)
	local etape = if p then M.etape(p, os.time()) else 0
	local vu = if p then `{p.c}{etape}{p.m}{p.a}` else tostring(ouvert)
	if s.vus[k] == vu then
		return
	end
	s.vus[k] = vu
	carre.Color = if p and p.a then s.terre:Lerp(Color3.new(), 0.35) else s.terre -- la terre mouillée fonce
	carre.Transparency = if ouvert then 0 else 0.75
	if s.modeles[k] then
		s.modeles[k]:Destroy()
		s.modeles[k] = nil
	end
	local fr, en = "Semer", "Plant"
	if p then
		local copie = ctx.montures["culture" .. p.c]:Clone()
		copie.PrimaryPart.Anchored = true
		local robe = ROBES[p.m]
		if robe then
			copie:SetAttribute("Robe", p.m)
			for _, piece in copie:GetDescendants() do
				if piece:IsA("BasePart") and piece.Name == "Fruit" then
					piece.Color, piece.Material = robe[1], robe[2]
				end
			end
		end
		ctx.agrandir(copie, ETAPES[etape] * (if p.m == "geante" then 1.45 else 1))
		copie.PrimaryPart.CFrame = CFrame.new(carre.CFrame.Position + Vector3.new(0, carre.Size.Y / 2, 0))
			* CFrame.Angles(0, k * 1.9, 0)
			* copie.PrimaryPart.CFrame
		if etape < 3 then -- pas encore de fruit : ni dans la peau, ni dans les pièces simples
			copie:SetAttribute("Chair", copie:GetAttribute("Chair") .. ";jeune=1")
			for _, piece in copie:GetDescendants() do
				if piece.Name == "Fruit" then
					piece.Transparency = 1
				end
			end
		end
		copie.Parent = s.potager
		s.modeles[k] = copie
		fr, en = "Récolter", "Harvest"
		if etape < #ETAPES then
			fr, en = if p.a then "Ça pousse…" else "Arroser", if p.a then "Growing…" else "Water"
		end
	end
	local invite = carre:FindFirstChildOfClass("ProximityPrompt")
	invite.Enabled = ouvert
	invite.ActionText = en
	invite:SetAttribute("Fr", fr)
	invite:SetAttribute("En", en)
	local soif = p ~= nil and not p.a and etape < #ETAPES -- ce que lit un voisin : arroser, ou rien à faire
	invite:SetAttribute("VoisinFr", if soif then "Arroser" else `Chez {s.joueur.DisplayName}`)
	invite:SetAttribute("VoisinEn", if soif then "Water" else `{s.joueur.DisplayName}'s garden`)
	invite:SetAttribute("Maitre", s.joueur.UserId)
end

local function redessiner(ctx, s)
	for k = 1, CARRES do
		dessiner(ctx, s, k)
	end
end

local function nommerPotager(potager, nom)
	for _, t in potager.Enseigne:GetDescendants() do
		if t.Name == "Nom" then
			t.Text = nom
		end
	end
end

--------------------------------------------------------------------------------
-- Jardiner
--------------------------------------------------------------------------------

-- Chaque geste rend vrai s'il a servi, ou faux et la raison (français, anglais) s'il est impossible.
local function semer(ctx, s, k)
	local liste, choix = cultures(ctx), s.donnees.choix
	local voulue = liste[choix]
	-- trop chère : la première graine, offerte. Même à peine rené, on peut toujours semer.
	local c = if voulue.prix <= ctx.systemes.Fiche.solde(s) then choix else 1
	local culture = liste[c]
	if culture.prix > 0 and not ctx.API.depenserMonnaie(s.joueur, culture.prix, "graine") then
		return false, `Il te faut {culture.prix} pour cette graine`, `You need {culture.prix} for this seed`
	end
	if c ~= choix and s.remplacee ~= choix then -- dit une fois, pas à chaque carré
		ctx.noter(
			s,
			`{voulue.nom} : {voulue.prix} la graine. En attendant, {culture.nom}`,
			`{voulue.nomEn}: {voulue.prix} per seed. {culture.nomEn} for now`
		)
	end
	s.remplacee = if c ~= choix then choix else nil
	local maintenant = os.time()
	s.donnees.semis[tostring(k)] = { c = c, d = maintenant, f = maintenant + culture.duree }
	ctx.signaler(s, "semis", 1)
	return true
end

-- Arrose une plante : une seule fois par pousse, par son jardinier, un ami ou la pluie.
local function arroser(s, p, part)
	local reste = p.f - os.time()
	if p.a or reste <= 0 then
		return false
	end
	p.a = true
	p.f = os.time() + math.ceil(reste * (1 - part))
	s.change = true
	return true
end

local function part(ctx, s)
	return 0.2 + 0.05 * ctx.niveau(s, "arrosoir")
end

-- Tire au sort une mutation parmi celles que `possible` accepte, et la garde si elle vaut mieux que l'actuelle.
local function muter(ctx, p, possible)
	local avant = MUTATION[p.m]
	for _, m in M.MUTATIONS do
		if possible(m) and ctx.hasard:NextNumber() * 100 < m.chance and (not avant or m.fois > avant.fois) then
			avant = m
		end
	end
	local change = avant ~= nil and avant.cle ~= p.m
	p.m = avant and avant.cle
	return change
end

-- Une plante mûre découvre sa surprise, une seule fois ; même récoltée à la seconde où elle mûrit.
local function murir(ctx, p)
	if not p.r then
		p.r = true
		muter(ctx, p, function(m)
			return m.temps == nil
		end)
	end
end

local function recolter(ctx, s, k)
	local panier = s.donnees.recoltes
	if #panier >= M.capacite(ctx, s) then
		return false, "🧺 Panier plein ! Va au marché", "🧺 Basket full! Go to the market"
	end
	local p = s.donnees.semis[tostring(k)]
	murir(ctx, p)
	s.donnees.semis[tostring(k)] = nil
	local o = { c = p.c, m = p.m }
	table.insert(panier, o)
	ctx.signaler(s, "recolte", 1)
	local fr, en = nommer(ctx, o)
	if o.m then
		ctx.signaler(s, "mutation", 1)
	end
	local cle = `{o.c}-{o.m or "simple"}`
	if not s.donnees.index[cle] then
		s.donnees.index[cle] = true
		local gain = ctx.gagner(s, M.valeur(ctx, s, o), "collection")
		ctx.noter(s, `📖 Herbier : {fr} +{gain}`, `📖 Collection: {en} +{gain}`, if o.m then "rare" else "bien")
	elseif o.m then
		ctx.noter(s, `{fr} : vaut ×{MUTATION[o.m].fois} !`, `{en}: worth ×{MUTATION[o.m].fois}!`, "rare")
	end
	return true
end

-- Chaque carré a un seul geste utile à la fois.
local function geste(ctx, s, k)
	local p = s.donnees.semis[tostring(k)]
	if not p then
		return "semer", semer
	elseif os.time() >= p.f then
		return "recolter", recolter
	end
	return "arroser", if p.a
		then nil
		else function()
			return arroser(s, p, part(ctx, s))
		end
end

local function maitre(ctx, potager)
	for _, s in ctx.sessions do
		if s.potager == potager and s.pret then
			return s
		end
	end
	return nil
end

-- Un carré touché : par son jardinier, ou par un voisin venu arroser.
function M.toucher(ctx, s, potager, k)
	local v = maitre(ctx, potager)
	if not v then
		return ctx.noter(s, "Ce potager est libre", "This garden is empty", "mal")
	elseif v == s then
		if k <= carres(ctx, s) then
			local _, faire = geste(ctx, s, k)
			if faire then
				local ok, fr, en = faire(ctx, s, k)
				if not ok and fr then
					ctx.noter(s, fr, en, "mal")
				end
			end
			dessiner(ctx, s, k)
			s.change = true
		end
		return
	end
	local p = v.donnees.semis[tostring(k)]
	if not p or not arroser(v, p, math.max(part(ctx, v), part(ctx, s))) then
		return ctx.noter(s, "Rien à arroser ici", "Nothing to water here", "mal")
	end
	dessiner(ctx, v, k)
	-- à la mesure du visiteur : arroser chez un ancien ne rend pas un débutant riche d'un coup
	local merci = math.min(cultures(ctx)[p.c].valeur, ctx.echelle(s)) * ENTRAIDE
	local gain = ctx.gagner(s, math.max(2, merci), "entraide")
	ctx.signaler(s, "entraide", 1)
	ctx.noter(
		s,
		`💧 Merci de la part de {v.joueur.DisplayName} +{gain}`,
		`💧 Thanks from {v.joueur.DisplayName} +{gain}`,
		"bien"
	)
	ctx.noter(
		v,
		`💧 {s.joueur.DisplayName} a arrosé chez toi`,
		`💧 {s.joueur.DisplayName} watered your garden`,
		"bien"
	)
end

-- Le bouton : tout ce qui est mûr, sinon tout ce qui a soif, sinon tous les carrés vides.
function M.jardiner(ctx, s)
	if ctx.distance(s, s.potager:GetPivot().Position) > PORTEE then
		return ctx.noter(s, "Rentre d'abord dans ton potager 🏡", "Go back to your garden first 🏡", "mal")
	end
	local gestes = { recolter = {}, arroser = {}, semer = {} }
	for k = 1, carres(ctx, s) do
		local nom, faire = geste(ctx, s, k)
		if faire then
			table.insert(gestes[nom], { k = k, faire = faire })
		end
	end
	for _, nom in { "recolter", "arroser", "semer" } do
		local n = 0
		for _, g in gestes[nom] do
			local ok, fr, en = g.faire(ctx, s, g.k)
			if ok then
				n += 1
				dessiner(ctx, s, g.k)
			elseif fr and n == 0 then
				return ctx.noter(s, fr, en, "mal")
			end
		end
		if n > 0 then
			s.change = true
			return
		end
	end
	ctx.noter(s, "Tout pousse ! Reviens dans un moment 🌱", "Everything is growing! Come back in a bit 🌱")
end

local function vendre(ctx, s)
	local total, n = 0, #s.donnees.recoltes
	if n == 0 then
		return ctx.noter(s, "Ton panier est vide", "Your basket is empty", "mal")
	end
	for _, o in s.donnees.recoltes do
		total += M.valeur(ctx, s, o)
	end
	table.clear(s.donnees.recoltes)
	local gain = ctx.gagner(s, total, "vente")
	ctx.signaler(s, "vente", 1)
	ctx.noter(s, `🧺 {n} récoltes vendues +{gain}`, `🧺 {n} crops sold +{gain}`, "bien")
	s.change = true
end

--------------------------------------------------------------------------------
-- Vie du mode
--------------------------------------------------------------------------------

function M.demarrer(ctx)
	for k = 1, 8 do -- d'abord les places : sans elles, personne n'entre
		libres[k] = ctx.jeu.Potagers["Potager" .. k]
	end
	for _, potager in table.clone(libres) do
		for k = 1, CARRES do
			local options = { fr = "Arroser", en = "Water", distance = 7 }
			local invite = ctx.invite(potager["Carre" .. k], options, function(s)
				M.toucher(ctx, s, potager, k)
			end)
			invite.Enabled = false -- personne encore : rien à y faire
		end
	end
	ctx.invite(ctx.jeu.Marchand, {
		fr = "Tout vendre",
		en = "Sell everything",
		objetFr = "Marché",
		objetEn = "Market",
		distance = 14,
	}, function(s)
		vendre(ctx, s)
	end)
	for _, l in ctx.def.lieux do
		if l.genre == "serre" then
			ctx.invite(ctx.jeu["Graine" .. l.rang].PrimaryPart, {
				fr = "Prendre des graines",
				en = "Take seeds",
				objetFr = l.nom,
				objetEn = l.nomEn,
				duree = 1,
				distance = 14,
			}, function(s)
				M.trouver(ctx, s, l.rang)
			end)
		end
	end
end

-- Graines d'une serre : à soi pour toujours, il ne reste qu'à les acheter pour semer.
function M.trouver(ctx, s, rang)
	local cle = tostring(rang)
	if s.donnees.graines[cle] then
		return ctx.noter(s, "Tu connais déjà ces graines", "You already know these seeds", "mal")
	end
	s.donnees.graines[cle] = true
	local fr, en = {}, {}
	for k, c in cultures(ctx) do
		if c.rang == rang then
			table.insert(fr, c.nom)
			table.insert(en, c.nomEn)
			s.donnees.choix = if #fr == 1 then k else s.donnees.choix
		end
	end
	ctx.signaler(s, "graine", 1)
	ctx.noter(
		s,
		`🌰 Nouvelles graines : {table.concat(fr, ", ")} !`,
		`🌰 New seeds: {table.concat(en, ", ")}!`,
		"rare"
	)
	s.change = true
end

function M.entrer(ctx, s)
	for k, potager in libres do
		s.potager, s.numero = potager, k
		libres[k] = nil
		break
	end
	if not s.potager then -- huit potagers : régler « Server Size » sur 8 dans le Creator Hub
		s.joueur:Kick("Serveur complet (8 joueurs) / Server full (8 players)")
		return false
	end
	local d = s.donnees
	s.modeles, s.vus, s.terre = {}, {}, s.potager:GetAttribute("Terre")
	d.semis, d.recoltes, d.index, d.graines = d.semis or {}, d.recoltes or {}, d.index or {}, d.graines or {}
	for k, p in d.semis do -- une culture retirée du jeu ne bloque pas un carré
		local rang = tonumber(k)
		local place = rang and rang % 1 == 0 and rang >= 1 and rang <= CARRES
		local entiere = place
			and type(p) == "table"
			and cultures(ctx)[p.c]
			and type(p.d) == "number"
			and type(p.f) == "number"
		if not entiere then
			d.semis[k] = nil
		end
	end
	for k = #d.recoltes, 1, -1 do
		if not cultures(ctx)[d.recoltes[k].c] then
			table.remove(d.recoltes, k)
		end
	end
	if not M.connue(ctx, s, d.choix) then
		d.choix = 1
	end
	nommerPotager(s.potager, s.joueur.Name)
	local mures = 0
	for _, p in d.semis do
		mures += if p.f <= os.time() then 1 else 0
	end
	if mures > 0 then
		task.delay(
			3,
			ctx.noter,
			s,
			`🌻 Pendant ton absence, {mures} plante{if mures > 1 then "s ont" else " a"} mûri !`,
			`🌻 While you were away, {mures} plant{if mures > 1 then "s" else ""} ripened!`,
			"rare"
		)
	end
	redessiner(ctx, s)
	return true
end

function M.sortir(_, s)
	if not s.potager then
		return
	end
	for _, m in s.modeles do
		m:Destroy()
	end
	for k = 1, CARRES do
		local carre = s.potager["Carre" .. k]
		carre.Color, carre.Transparency = s.terre, 0
		carre:FindFirstChildOfClass("ProximityPrompt").Enabled = false -- plus personne : rien à y faire
	end
	nommerPotager(s.potager, "Libre · Open")
	libres[s.numero] = s.potager
end

function M.apparition(_, s)
	return s.potager:GetAttribute("Arrivee")
		or CFrame.new(s.potager:GetAttribute("Porte") + Vector3.new(0, 4, 0)) * s.potager:GetPivot().Rotation
end

function M.ameliore(ctx, s, cle)
	if cle == "terrain" then
		redessiner(ctx, s)
	end
end

-- Renaître garde les graines trouvées et l'herbier ; les carrés achetés et ce qui y pousse partent.
function M.renaitre(ctx, s)
	table.clear(s.donnees.semis)
	table.clear(s.donnees.recoltes)
	redessiner(ctx, s)
end

function M.action(ctx, s, action, argument)
	if action == "jardiner" then
		M.jardiner(ctx, s)
	elseif action == "choisir" and type(argument) == "number" and M.connue(ctx, s, argument) then
		s.donnees.choix = argument
		s.change = true
	end
end

-- Le temps qu'il fait, du point de vue des plantes.
function M.temps(ctx)
	local h = game:GetService("Lighting").ClockTime
	local meteo = ctx.monde:GetAttribute("Meteo")
	return { [meteo or "clair"] = true, nuit = h > 19.5 or h < 5 }
end

local function pousser(ctx, s, temps, tirage)
	local maintenant = os.time()
	for k = 1, CARRES do
		local p = s.donnees.semis[tostring(k)]
		if p then
			if maintenant < p.f then
				if temps.pluie or temps.orage then
					arroser(s, p, part(ctx, s))
				end
				if tirage then
					muter(ctx, p, function(m)
						return temps[m.temps]
					end)
				end
			elseif not p.r then
				murir(ctx, p)
				s.change = true
			end
			dessiner(ctx, s, k)
		end
	end
end

-- Essai dans Studio (Systemes/Bilan) : tout est mûr, sans attendre.
function M.avancer(_, s)
	for _, p in s.donnees.semis do
		p.f = math.min(p.f, os.time())
	end
end

-- Le marché s'arrache une culture, puis une autre : de quoi choisir quoi semer.
local function changerDemande(ctx)
	local possibles = {}
	for k in cultures(ctx) do
		for _, s in ctx.sessions do
			if s.pret and k ~= marche.culture and M.connue(ctx, s, k) then
				table.insert(possibles, k)
				break
			end
		end
	end
	marche.reste = DEMANDE
	marche.culture = possibles[1] and possibles[ctx.hasard:NextInteger(1, #possibles)]
	if marche.culture then
		local c = cultures(ctx)[marche.culture]
		ctx.noter(
			nil,
			`📣 Le marché réclame : {c.nom}, payé ×{PRIX_DEMANDE} !`,
			`📣 The market wants: {c.nomEn}, paid ×{PRIX_DEMANDE}!`,
			"rare"
		)
		for _, s in ctx.sessions do
			s.change = true
		end
	end
end

function M.pas(ctx, dt)
	marche.reste -= dt
	if marche.reste <= 0 then
		changerDemande(ctx)
	end
	M.seconde, M.saison = (M.seconde or 0) + dt, (M.saison or 0) + dt
	if M.seconde < 1 then
		return
	end
	M.seconde = 0
	local temps, tirage = M.temps(ctx), M.saison >= SAISON
	if tirage then
		M.saison = 0
	end
	for _, s in ctx.sessions do
		if s.pret then
			pousser(ctx, s, temps, tirage)
		end
	end
end

--------------------------------------------------------------------------------
-- Écran
--------------------------------------------------------------------------------

-- 45 → « 45 s », 5400 → « 1 h 30 ».
function M.duree(n: number): string
	if n < 60 then
		return `{n} s`
	elseif n < 3600 then
		return `{math.round(n / 60)} min`
	end
	local minutes = math.round(n % 3600 / 60)
	return if minutes > 0 then `{n // 3600} h {minutes}` else `{n // 3600} h`
end

function M.fiche(ctx, s)
	local lignes = {}
	if marche.culture then
		local c = cultures(ctx)[marche.culture]
		table.insert(lignes, {
			cle = "Demande",
			fr = `📣 Le marché réclame : {c.nom}`,
			en = `📣 The market wants: {c.nomEn}`,
			basFr = `Payé ×{PRIX_DEMANDE} en ce moment`,
			basEn = `Paid ×{PRIX_DEMANDE} right now`,
			couleur = c.couleur,
		})
	end
	for k, c in cultures(ctx) do
		local connue, choisie = M.connue(ctx, s, k), s.donnees.choix == k
		local prixFr = if c.prix > 0 then `graine {c.prix}` else "graine offerte"
		local prixEn = if c.prix > 0 then `seed {c.prix}` else "seed on us"
		table.insert(lignes, {
			cle = "Culture" .. k,
			fr = if connue then `{if choisie then "✅ " else ""}{c.nom}` else "❔ Graine inconnue",
			en = if connue then `{if choisie then "✅ " else ""}{c.nomEn}` else "❔ Unknown seed",
			basFr = if connue
				then `{prixFr}  ·  vaut {c.valeur}  ·  {M.duree(c.duree)}`
				else `À trouver : {M.serre(ctx, c.rang).nom}`,
			basEn = if connue
				then `{prixEn}  ·  worth {c.valeur}  ·  {M.duree(c.duree)}`
				else `Find it at: {M.serre(ctx, c.rang).nomEn}`,
			boutonFr = if connue and not choisie then "Choisir" else nil,
			boutonEn = if connue and not choisie then "Choose" else nil,
			action = if connue and not choisie then "choisir" else nil,
			argument = k,
			couleur = c.couleur,
		})
	end
	local possibles = M.possibles(ctx)
	local total, n = #cultures(ctx) * (#possibles + 1), ctx.compter(s.donnees.index)
	table.insert(lignes, {
		cle = "Herbier",
		fr = `📖 Herbier {n}/{total}  ·  récoltes +{n * 2} %`,
		en = `📖 Collection {n}/{total}  ·  harvest value +{n * 2}%`,
		basFr = "Chaque nouvelle plante, mutée ou non : +2 % pour toujours",
		basEn = "Each new plant, mutated or not: +2% forever",
		part = n / total,
	})
	local chances = {}
	for k, m in possibles do
		chances[k] = m.chance / 100
	end
	table.insert(
		lignes,
		ctx.Contenu.ligneChances(
			`🎲 Mutations : à maturité, ou toutes les {SAISON} s selon le temps`,
			`🎲 Mutations: when ripe, or every {SAISON}s in the right weather`,
			possibles,
			chances
		)
	)
	return { lignes = lignes }
end

function M.serre(ctx, rang)
	for _, l in ctx.def.lieux do
		if l.rang == rang then
			return l
		end
	end
	return ctx.def.lieux[1]
end

-- Du terrain tant qu'il en reste, sans oublier l'engrais.
function M.conseil(ctx, s)
	return if ctx.niveau(s, "terrain") <= ctx.niveau(s, "engrais") then "terrain" else "engrais"
end

function M.objectif(ctx, s)
	local d, mures, vides = s.donnees, 0, carres(ctx, s)
	for _, p in d.semis do
		vides -= 1
		mures += if p.f <= os.time() then 1 else 0
	end
	if #d.recoltes >= M.capacite(ctx, s) then
		return "Panier plein : va vendre au marché 🧺", "Basket full: go sell at the market 🧺"
	elseif mures > 0 then
		return `{mures} à récolter ! 🌻`, `{mures} ready to harvest! 🌻`
	elseif vides > 0 then
		return `Sème dans tes {vides} carrés vides 🌱`, `Plant in your {vides} empty beds 🌱`
	elseif #d.recoltes > 0 then
		return "Vends ta récolte au marché 🧺", "Sell your harvest at the market 🧺"
	end
	for rang = 2, #cultures(ctx) do -- rien à faire au potager : le moment de partir explorer
		local l = M.serre(ctx, rang)
		if l.genre == "serre" and not d.graines[tostring(rang)] then
			return `Ça pousse. Cherche des graines : {l.nom} 🌰`, `Growing. Look for seeds: {l.nomEn} 🌰`
		end
	end
	return "Ça pousse. Arrose chez tes voisins 💧", "Growing. Water your neighbors' gardens 💧"
end

function M.jauges(ctx, s)
	return { { icone = "🧺", valeur = #s.donnees.recoltes, max = M.capacite(ctx, s) } }
end

return M
