--[[
	Mode « Vole un œuf » : prendre un œuf dans un nid, rentrer avant la gardienne, faire
	éclore. Chaque petit rapporte de l'argent chaque seconde, même un peu hors ligne.
	Les nids lointains valent plus, mais il faut courir plus vite : c'est la progression.
	Dinosaures par défaut ; un monde choisit sa bête avec jeu.creature (le modèle, voir
	lib/creatures.luau) et jeu.bete (son icône et son nom).
]]

local M = { pasVitesse = 2.4, gainLieu = 15, sansCourse = true, renaissance = 500000 }

local TERRITOIRE = 150 -- la gardienne abandonne au-delà de cette distance de son nid
local REVEIL = 1.3 -- secondes avant qu'elle ne parte
local PRISE = 9
local CHARGE = 0.92 -- un œuf ralentit un peu
local PLACES = 8
local REPOUSSE = 14
local DORE = 210 -- secondes entre deux œufs dorés
local ABSENCE_MAX = 2 * 3600
local BOUCLIER, RECHARGE = 60, 150 -- secondes de protection, puis d'attente
local PAUSE_LARCIN = 120 -- entre deux larcins chez la même personne
local PROTEGE = 3 -- en dessous de ce nombre de dinosaures, on ne se fait jamais voler

-- Mutations, tirées à l'éclosion (en jouant, jamais contre de l'argent). `chance` en %.
M.MUTATIONS = {
	{ cle = "cosmique", nom = "Cosmique", nomEn = "Cosmic", icone = "🌌", chance = 0.7, fois = 12 },
	{ cle = "arc", nom = "Arc-en-ciel", nomEn = "Rainbow", icone = "🌈", chance = 3, fois = 5 },
	{ cle = "geant", nom = "Géant", nomEn = "Giant", icone = "💪", chance = 10, fois = 2 },
}
local MUTATION = {}
for _, m in M.MUTATIONS do
	MUTATION[m.cle] = m
end
local FORMES = { "normal", "dore", "geant", "arc", "cosmique" }
local BETE = { icone = "🦖", fr = "dinosaure", frs = "dinosaures", en = "dinosaur", ens = "dinosaurs" }

M.BETE, M.TERRITOIRE, M.REVEIL, M.CHARGE, M.DORE = BETE, TERRITOIRE, REVEIL, CHARGE, DORE

-- Secondes avant que la gardienne parte. Le premier nid pardonne : à 1,3 s, un débutant qui hésitait une
-- seconde perdait son œuf à coup sûr (elle court plus vite que lui, et dort entre un des œufs et l'enclos).
M.REVEIL_PREMIER = 4
function M.reveil(rang: number): number
	return if rang == 1 then M.REVEIL_PREMIER else REVEIL
end
-- Tant qu'on n'a rapporté aucun œuf, elle court moins vite que nous : seul un arrêt fait perdre.
M.ALLURE_DEBUTANT = 0.85
local function debutant(s): boolean
	return #s.donnees.dinos == 0 and next(s.donnees.index) == nil
end

-- Dans Studio seulement : ce qui arrive à chaque œuf, pour savoir où il a été perdu.
local function tracer(ctx, s, quoi: string)
	if ctx.monde:GetAttribute("Essai") and s.porte then
		local loin = math.floor(ctx.distance(s, s.enclos:GetPivot().Position))
		print(
			`[Œuf] {quoi} : {math.floor((os.clock() - (s.porte.debut or 0)) * 10) / 10} s après le vol, à {loin} studs de l'enclos`
		)
	end
end

M.ameliorations = {
	{
		cle = "vitesse",
		icone = "👟",
		nom = "Vitesse",
		nomEn = "Speed",
		max = 18,
		base = 30,
		facteur = 2.5,
		effet = function(n)
			return `Vitesse {math.floor(18 + n * 2.4)}`, `Speed {math.floor(18 + n * 2.4)}`
		end,
	},
	{
		cle = "nourriture",
		icone = "🍖",
		nom = "Nourriture",
		nomEn = "Tasty Food",
		max = 25,
		base = 100,
		facteur = 2.1,
		effet = function(n)
			return `Revenu +{n * 20} %`, `Income +{n * 20}%`
		end,
	},
	{
		cle = "couveuse",
		icone = "🔥",
		nom = "Couveuse",
		nomEn = "Incubator",
		max = 7,
		base = 60,
		facteur = 2.6,
		effet = function(n)
			return `Éclosion −{n * 10} %`, `Hatching −{n * 10}%`
		end,
	},
}

local nids = {}
local libres = {}

local function rangs(ctx)
	return ctx.def.jeu.rangs
end

local function bete(ctx)
	return ctx.def.jeu.bete or BETE
end

-- Ce que rapporte un dinosaure par seconde, sans les améliorations.
function M.valeur(ctx, d)
	local m = d.e and MUTATION[d.m] -- la mutation se découvre à l'éclosion
	return rangs(ctx)[d.r].revenu * (if d.d then 3 else 1) * (if m then m.fois else 1)
end

function M.revenu(ctx, s)
	local total, maintenant = 0, os.time()
	for _, d in s.donnees.dinos do
		if d.f <= maintenant then
			total += M.valeur(ctx, d)
		end
	end
	return total * (1 + 0.2 * ctx.niveau(s, "nourriture")) * (1 + 0.02 * ctx.compter(s.donnees.index))
end

-- Mutation d'après un tirage `v` entre 0 et 1, ou nil.
function M.mutation(v)
	local seuil = v * 100
	for _, m in M.MUTATIONS do
		seuil -= m.chance
		if seuil < 0 then
			return m.cle
		end
	end
	return nil
end

local function nommer(ctx, d)
	local r, m = rangs(ctx)[d.r], d.e and MUTATION[d.m]
	local fr, en = r.nom, r.nomEn
	if m then
		fr, en = `{m.icone} {fr} {m.nom}`, `{m.icone} {m.nomEn} {en}`
	end
	return if d.d then `{fr} doré` else fr, if d.d then `Golden {en}` else en
end

-- Donne à un modèle l'allure de sa mutation.
local function muter(ctx, copie, cle)
	if cle == "geant" then
		return ctx.agrandir(copie, 1.5)
	end
	copie:SetAttribute("Robe", cle)
	local rang = 0
	for _, p in copie:GetDescendants() do
		if p:IsA("BasePart") then
			rang += 1
			if cle == "arc" then
				p.Color = Color3.fromHSV((rang * 0.13) % 1, 0.65, 1)
			elseif cle == "cosmique" then
				p.Color = if rang % 3 == 0 then Color3.fromRGB(120, 220, 255) else Color3.fromRGB(58, 30, 110)
				p.Material = if rang % 3 == 0 then Enum.Material.Neon else Enum.Material.Glass
			end
		end
	end
end

function M.aPied(s)
	return s.porte ~= nil
end

-- Le plus précieux de ses dinosaures éclos sert de monture.
local function favori(ctx, s)
	local mieux = nil
	for _, d in s.donnees.dinos do
		if d.e and not s.absents[d] and (not mieux or M.valeur(ctx, d) > M.valeur(ctx, mieux)) then
			mieux = d
		end
	end
	return mieux
end

function M.selle(ctx, s)
	local d = favori(ctx, s)
	if not d then
		ctx.noter(s, "Fais d'abord éclore un œuf 🥚", "Hatch an egg first 🥚", "mal")
		return nil
	end
	s.selle = d
	return "selle" .. d.r
end

-- La monture porte les couleurs de son dinosaure (doré, arc-en-ciel, cosmique).
function M.enSelle(_, s)
	local d, rang = s.selle, 0
	s.monture:SetAttribute("Robe", if d.m == "arc" or d.m == "cosmique" then d.m elseif d.d then "dore" else nil)
	for _, p in s.monture:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Selle" then
			rang += 1
			if d.m == "arc" then
				p.Color = Color3.fromHSV((rang * 0.13) % 1, 0.65, 1)
			elseif d.m == "cosmique" then
				p.Color = if rang % 3 == 0 then Color3.fromRGB(120, 220, 255) else Color3.fromRGB(58, 30, 110)
			elseif d.d then
				p.Color, p.Reflectance = Color3.fromRGB(255, 205, 70), 0.25
			end
		end
	end
end

-- Dinosaures ordinaires éclos d'un rang, du moins au plus précieux.
local function reunissables(ctx, s, r)
	local liste = {}
	for _, d in s.donnees.dinos do
		if d.r == r and d.e and not d.d and not s.absents[d] then
			table.insert(liste, d)
		end
	end
	table.sort(liste, function(a, b)
		return M.valeur(ctx, a) < M.valeur(ctx, b)
	end)
	return liste
end

-- Affiche les œufs et les dinosaures d'un joueur sur ses socles.
local function dessiner(ctx, s)
	for _, m in s.modeles do
		m:Destroy()
	end
	table.clear(s.modeles)
	local maintenant = os.time()
	for k, d in s.donnees.dinos do
		if s.absents[d] then -- quelqu'un court avec
			continue
		end
		local socle = s.enclos["Socle" .. k]
		local eclos = d.f <= maintenant
		local copie = ctx.montures[(if eclos then "petit" else "oeuf") .. d.r]:Clone()
		copie.PrimaryPart.Anchored = true
		if d.d then
			copie:SetAttribute("Robe", "dore")
			for _, p in copie:GetDescendants() do
				if p:IsA("BasePart") then
					p.Color, p.Reflectance = Color3.fromRGB(255, 205, 70), 0.25
				end
			end
		end
		if eclos and MUTATION[d.m] then
			muter(ctx, copie, d.m)
		end
		local base = CFrame.new(socle.CFrame.Position + Vector3.new(0, 0.4, 0)) * s.enclos:GetPivot().Rotation
		copie.PrimaryPart.CFrame = base * copie.PrimaryPart.CFrame
		copie.Parent = s.enclos
		table.insert(s.modeles, copie)
	end
end

function M.demarrer(ctx)
	for k = 1, 8 do -- d'abord les places : sans elles, personne n'entre
		libres[k] = ctx.jeu.Enclos["Enclos" .. k]
	end
	local b = bete(ctx)
	for k = 1, 8 do
		local e = libres[k]
		for place = 1, PLACES do
			ctx.invite(e["Socle" .. place], {
				fr = "Chiper",
				en = "Swipe",
				objetFr = `{string.upper(string.sub(b.fr, 1, 1))}{string.sub(b.fr, 2)} d'un autre joueur`,
				objetEn = `Another player's {b.en}`,
				duree = 2,
				distance = 8,
			}, function(s)
				M.chiper(ctx, s, e, place)
			end)
		end
	end
	for _, l in ctx.def.lieux do
		if l.genre == "nid" then
			local dossier = ctx.jeu["Nid" .. l.rang]
			local gardienne = dossier.Gardienne
			local nid = {
				lieu = l,
				rang = l.rang,
				oeufs = {},
				gardienne = gardienne.PrimaryPart,
				repos = gardienne.PrimaryPart.CFrame,
			}
			nid.haut = nid.repos.Y - ctx.R.hauteur(nid.repos.X, nid.repos.Z)
			nids[l.rang] = nid
			for k = 1, 3 do
				local modele = dossier["Oeuf" .. k]
				local oeuf = { modele = modele, parent = dossier, piece = modele.PrimaryPart }
				nid.oeufs[k] = oeuf
				local rang = rangs(ctx)[l.rang]
				ctx.invite(modele.PrimaryPart, {
					fr = "Voler",
					en = "Steal",
					objetFr = `Œuf {rang.nom}`,
					objetEn = `{rang.nomEn} Egg`,
					duree = 0.5,
					distance = 11,
				}, function(s)
					M.prendre(ctx, s, nid, oeuf)
				end)
			end
		end
	end
	M.nids = nids
	M.prochainDore = DORE
end

function M.entrer(ctx, s)
	for k, e in libres do
		s.enclos, s.numero = e, k
		libres[k] = nil
		break
	end
	if not s.enclos then -- huit enclos : régler « Server Size » sur 8 dans le Creator Hub
		s.joueur:Kick("Serveur complet (8 joueurs) / Server full (8 players)")
		return false
	end
	s.modeles, s.absents, s.larcins = {}, {}, {}
	s.donnees.dinos = s.donnees.dinos or {}
	s.donnees.index = s.donnees.index or {}
	for _, d in s.donnees.dinos do -- éclos avant l'arrivée de la collection : comptés sans annonce
		if d.f <= os.time() and not d.e and not d.m then
			d.e = true
			s.donnees.index[`{d.r}-{if d.d then "dore" else "normal"}`] = true
		end
	end
	M.proteger(s, BOUCLIER)
	for _, t in s.enclos.Enseigne:GetDescendants() do
		if t.Name == "Nom" then
			t.Text = s.joueur.Name
		end
	end
	local absence = math.min(ABSENCE_MAX, os.time() - (s.donnees.vu or os.time()))
	local gain = math.floor(M.revenu(ctx, s) * absence * 0.25)
	if absence > 60 and gain > 0 then
		ctx.gagner(s, gain, "absence")
		task.delay(
			3,
			ctx.noter,
			s,
			`💤 Tes {bete(ctx).frs} ont gagné {gain} pendant ton absence`,
			`💤 Your {bete(ctx).ens} earned {gain} while you were away`,
			"rare"
		)
	end
	dessiner(ctx, s)
	return true
end

function M.sortir(_, s)
	if not s.enclos then
		return
	end
	s.donnees.vu = os.time()
	for _, m in s.modeles do
		m:Destroy()
	end
	if s.dome then
		s.dome:Destroy()
		s.dome = nil
	end
	for _, t in s.enclos.Enseigne:GetDescendants() do
		if t.Name == "Nom" then
			t.Text = "Libre · Open"
		end
	end
	libres[s.numero] = s.enclos
end

function M.apparition(_, s)
	local porte = s.enclos:GetAttribute("Porte")
	return s.enclos:GetAttribute("Arrivee") or CFrame.new(porte + Vector3.new(0, 4, 0)) * s.enclos:GetPivot().Rotation
end

local function lacher(ctx, s)
	if s.porte then
		if s.porte.modele then
			s.porte.modele:Destroy()
		end
		local v = s.porte.victime
		if v then -- le dinosaure retourne sur son socle, sauf s'il vient de changer d'enclos
			v.absents[s.porte.dino] = nil
			if ctx.sessions[v.joueur] == v then
				dessiner(ctx, v)
				v.change = true
			end
		end
		s.porte = nil
		s.facteur = nil
		ctx.ajusterVitesse(s)
		ctx.repere(s, "maison", nil)
		s.change = true
	end
end

function M.mort(ctx, s)
	lacher(ctx, s)
end

-- Nouveau corps sans que la mort ait été signalée : l'œuf ne suit pas, et n'arrive pas tout seul à l'enclos.
function M.nouveauCorps(ctx, s)
	lacher(ctx, s)
end

-- Dôme de protection au-dessus de l'enclos.
function M.proteger(s, duree)
	s.bouclier, s.recharge = duree, duree + RECHARGE
	if not s.dome then
		local d = Instance.new("Part")
		d.Name, d.Shape, d.Material = "Dome", Enum.PartType.Ball, Enum.Material.ForceField
		d.Color, d.Size = Color3.fromRGB(110, 200, 255), Vector3.new(62, 62, 62)
		d.CFrame = CFrame.new(s.enclos:GetPivot().Position)
		d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.CastShadow = true, false, false, false, false
		d.Parent = s.enclos
		s.dome = d
	end
end

-- Prendre un dinosaure éclos chez quelqu'un d'autre : il faut ensuite rentrer sans être rattrapé.
function M.chiper(ctx, s, enclos, place)
	local v
	for _, autre in ctx.sessions do
		if autre.enclos == enclos and autre.pret then
			v = autre
		end
	end
	local d = v and v.donnees.dinos[place]
	if not d or v == s or s.porte then
		return
	elseif v.absents[d] or d.f > os.time() then
		return ctx.noter(s, "Rien à prendre ici", "Nothing to take here", "mal")
	elseif v.bouclier > 0 then
		return ctx.noter(s, `🛡️ {v.joueur.Name} est protégé`, `🛡️ {v.joueur.Name} is shielded`, "mal")
	elseif #v.donnees.dinos < PROTEGE then
		return ctx.noter(s, "Laisse sa chance à ce débutant 🙂", "Give this beginner a chance 🙂", "mal")
	elseif os.clock() - (s.larcins[v.joueur.UserId] or -PAUSE_LARCIN) < PAUSE_LARCIN then
		return ctx.noter(s, "Attends un peu avant d'y retourner", "Wait a bit before going back", "mal")
	end
	s.larcins[v.joueur.UserId] = os.clock()
	ctx.descendre(s)
	if v.selle == d then -- on ne garde pas une monture qui vient d'être chipée
		ctx.descendre(v)
	end
	v.absents[d] = true
	dessiner(ctx, v)
	s.porte = { victime = v, dino = d, modele = ctx.accrocher(s, "petit" .. d.r, CFrame.new(0, 2.6, 0)) }
	s.facteur = CHARGE * 0.9
	ctx.ajusterVitesse(s)
	ctx.repere(s, "maison", s.enclos:GetAttribute("Porte") + Vector3.new(0, 14, 0), "Ton enclos", "Your pen")
	ctx.noter(s, "🏃 Rentre vite avec lui !", "🏃 Hurry home with it!", "mal")
	ctx.noter(
		v,
		`🚨 {s.joueur.Name} chipe dans ton enclos ! Touche ce joueur pour tout récupérer`,
		`🚨 {s.joueur.Name} is swiping one of your {bete(ctx).ens}! Touch them to get it back`,
		"mal"
	)
	s.change, v.change = true, true
end

-- L'œuf doré se reconnaît au nid comme dans les mains : sa peau, et sa coquille simple en secours.
local OR = Color3.fromRGB(255, 205, 70)
local function dorer(modele, couleur: Color3?)
	modele:SetAttribute("Robe", if couleur then nil else "dore")
	modele.PrimaryPart.Color = couleur or OR
end

function M.prendre(ctx, s, nid, oeuf)
	if s.porte or oeuf.pris then
		return
	end
	ctx.descendre(s)
	oeuf.pris = true
	oeuf.modele.Parent = nil
	local dore = nid.dore == oeuf
	if dore then
		nid.dore = nil
	end
	task.delay(REPOUSSE, function()
		oeuf.pris = false
		if dore then
			dorer(oeuf.modele, oeuf.couleur)
		end
		oeuf.modele.Parent = oeuf.parent
	end)
	s.porte = {
		rang = nid.rang,
		dore = dore,
		nid = nid,
		reveil = M.reveil(nid.rang),
		debut = os.clock(),
		modele = ctx.accrocher(s, "oeuf" .. nid.rang, CFrame.new(0, 2.6, 0)),
	}
	if dore and s.porte.modele then
		dorer(s.porte.modele)
	end
	s.facteur = CHARGE
	ctx.ajusterVitesse(s)
	ctx.repere(s, "maison", s.enclos:GetAttribute("Porte") + Vector3.new(0, 14, 0), "Ton enclos", "Your pen")
	ctx.noter(s, "🥚 COURS ! La mère arrive !", "🥚 RUN! Mother is coming!", "mal")
	s.change = true
end

-- Range un dinosaure dans l'enclos ; plein, il remplace le plus faible. Faux s'il a été vendu.
local function ranger(ctx, s, nouveau)
	local dinos = s.donnees.dinos
	local function valeur(d)
		return M.valeur(ctx, d)
	end
	if #dinos < PLACES then
		table.insert(dinos, nouveau)
	else
		local faible = 1
		for k, d in dinos do
			if valeur(d) < valeur(dinos[faible]) then
				faible = k
			end
		end
		if valeur(nouveau) <= valeur(dinos[faible]) then
			local gain = ctx.gagner(s, valeur(nouveau) * 25, "oeuf_vendu")
			ctx.noter(
				s,
				`Enclos plein, et tu as déjà mieux : vendu +{gain}`,
				`Pen full of better {bete(ctx).ens}: sold +{gain}`,
				"bien"
			)
			return false
		end
		ctx.gagner(s, valeur(dinos[faible]) * 25, "dino_vendu")
		s.absents[dinos[faible]] = nil
		dinos[faible] = nouveau
	end
	dessiner(ctx, s)
	s.change = true
	return true
end

-- Retour à l'enclos avec le dinosaure d'un autre : il change de propriétaire, qui est dédommagé.
local function gagnerLarcin(ctx, s)
	local v, d = s.porte.victime, s.porte.dino
	local place = ctx.sessions[v.joueur] == v and table.find(v.donnees.dinos, d)
	if place then
		table.remove(v.donnees.dinos, place)
	end
	lacher(ctx, s)
	if not place then
		return ctx.noter(s, "Trop tard, il est rentré chez lui", "Too late, it went back home", "mal")
	end
	local fr, en = nommer(ctx, d)
	local dedommage = ctx.gagner(v, M.valeur(ctx, d) * 40, "assurance")
	M.proteger(v, BOUCLIER)
	ctx.noter(
		v,
		`Perdu : {fr}. Assurance +{dedommage} et 🛡️`,
		`Lost: {en}. Insurance +{dedommage} and 🛡️`,
		"mal"
	)
	ctx.signaler(s, "larcin", 1)
	s.donnees.index[`{d.r}-{d.m or (if d.d then "dore" else "normal")}`] = true
	if ranger(ctx, s, d) then
		ctx.noter(s, `😏 {fr} : il est à toi !`, `😏 {en}: it's yours!`, "rare")
	end
end

local function deposer(ctx, s)
	tracer(ctx, s, "déposé")
	if s.porte.victime then
		return gagnerLarcin(ctx, s)
	end
	local r, dore = s.porte.rang, s.porte.dore
	local rang = rangs(ctx)[r]
	lacher(ctx, s)
	-- vols réussis d'affilée : chaque œuf éclôt plus vite (−8 % chacun, jusqu'à −40 %)
	s.serie = (s.serie or 0) + 1
	local vif = 1 - math.min(0.4, 0.08 * (s.serie - 1))
	local duree = math.ceil(rang.eclosion * (1 - 0.1 * ctx.niveau(s, "couveuse")) * vif * ctx.achat(s, "eclosion"))
	if s.serie >= 2 then
		ctx.noter(
			s,
			`🔥 {s.serie} œufs sans se faire attraper : éclosion −{math.floor(100.5 - vif * 100)} %`,
			`🔥 {s.serie} eggs without getting caught: hatching −{math.floor(100.5 - vif * 100)}%`,
			"bien"
		)
	end
	ctx.signaler(s, "oeuf", 1)
	if dore then
		ctx.signaler(s, "dore", 1)
	end
	local m = if dore then nil else M.mutation(ctx.hasard:NextNumber())
	if not ranger(ctx, s, { r = r, f = os.time() + duree, d = dore or nil, m = m }) then
		return
	end
	ctx.noter(
		s,
		`Œuf {rang.nom}{if dore then " DORÉ" else ""} à l'abri ! Éclosion dans {duree} s`,
		`{if dore then "GOLDEN " else ""}{rang.nomEn} egg is safe! Hatching in {duree}s`,
		"bien"
	)
	if r >= 4 or dore then
		ctx.noter(
			nil,
			`🥚 {s.joueur.Name} a volé un œuf {rang.nom} !`,
			`🥚 {s.joueur.Name} stole a {rang.nomEn} egg!`,
			"rare"
		)
	end
end

-- Un œuf éclôt : surprise de la mutation, et nouvelle entrée dans la collection.
local function eclore(ctx, s, d)
	d.e = true
	local fr, en = nommer(ctx, d)
	local cle = `{d.r}-{d.m or (if d.d then "dore" else "normal")}`
	if d.m then
		ctx.signaler(s, "mutation", 1)
		ctx.noter(
			s,
			`Mutation ! {fr} : revenu ×{MUTATION[d.m].fois}`,
			`Mutation! {en}: income ×{MUTATION[d.m].fois}`,
			"rare"
		)
		if d.m ~= "geant" then
			ctx.noter(nil, `{fr} éclos chez {s.joueur.Name} !`, `{en} hatched for {s.joueur.Name}!`, "rare")
		end
	end
	if not s.donnees.index[cle] then
		s.donnees.index[cle] = true
		local gain = ctx.gagner(s, M.valeur(ctx, d) * 15, "collection")
		ctx.noter(s, `📖 Collection : {fr} +{gain}`, `📖 Collection: {en} +{gain}`, "bien")
	end
	s.change = true
end

-- Trois dinosaures semblables en donnent un doré, qui garde la plus belle de leurs mutations.
local function reunir(ctx, s, r)
	local liste = reunissables(ctx, s, r)
	if #liste < 3 then
		return ctx.noter(s, "Il en faut trois du même rang, éclos", "You need three hatched ones of that kind", "mal")
	end
	ctx.descendre(s)
	local dinos = s.donnees.dinos
	for k = 1, 3 do
		table.remove(dinos, table.find(dinos, liste[k]))
	end
	local d = { r = r, f = os.time(), d = true, m = liste[3].m, e = true }
	table.insert(dinos, d)
	dessiner(ctx, s)
	local fr, en = nommer(ctx, d)
	ctx.signaler(s, "fusion", 1)
	ctx.noter(s, `✨ Trois ne font plus qu'un : {fr} !`, `✨ Three become one: {en}!`, "rare")
	local cle = `{r}-{d.m or "dore"}`
	if not s.donnees.index[cle] then
		s.donnees.index[cle] = true
		local gain = ctx.gagner(s, M.valeur(ctx, d) * 15, "collection")
		ctx.noter(s, `📖 Collection : {fr} +{gain}`, `📖 Collection: {en} +{gain}`, "bien")
	end
	s.change = true
end

function M.action(ctx, s, action, argument)
	if action == "reunir" and type(argument) == "number" and rangs(ctx)[argument] then
		reunir(ctx, s, argument)
	elseif action == "bouclier" then
		if s.recharge > 0 then
			return ctx.noter(
				s,
				`🛡️ Prêt dans {math.ceil(s.recharge)} s`,
				`🛡️ Ready in {math.ceil(s.recharge)}s`,
				"mal"
			)
		end
		M.proteger(s, BOUCLIER)
		ctx.noter(s, `🛡️ Enclos protégé {BOUCLIER} s`, `🛡️ Pen protected for {BOUCLIER}s`, "bien")
		s.change = true
	end
end

function M.fiche(ctx, s)
	local lignes = {
		{
			cle = "Bouclier",
			fr = "🛡️ Bouclier de l'enclos",
			en = "🛡️ Pen shield",
			basFr = if s.bouclier > 0
				then "Actif : personne ne peut te voler"
				elseif s.recharge > 0 then "Se recharge…"
				else "Une minute de protection",
			basEn = if s.bouclier > 0
				then "Active: nobody can steal from you"
				elseif s.recharge > 0 then "Recharging…"
				else "One minute of protection",
			boutonFr = if s.recharge > 0 then "⏳" else "Activer",
			boutonEn = if s.recharge > 0 then "⏳" else "Use",
			action = if s.recharge > 0 then nil else "bouclier",
		},
	}
	local n = ctx.compter(s.donnees.index)
	table.insert(lignes, {
		cle = "Collection",
		fr = `📖 Collection {n}/{#rangs(ctx) * #FORMES}  ·  revenu +{n * 2} %`,
		en = `📖 Collection {n}/{#rangs(ctx) * #FORMES}  ·  income +{n * 2}%`,
		basFr = "Chaque nouvelle forme : +2 % pour toujours",
		basEn = "Each new form: +2% forever",
		part = n / (#rangs(ctx) * #FORMES),
	})
	local NOMS = { normal = bete(ctx).icone, dore = "✨", geant = "💪", arc = "🌈", cosmique = "🌌" }
	for r, rang in rangs(ctx) do
		local vus = {}
		for k, f in FORMES do
			vus[k] = if s.donnees.index[`{r}-{f}`] then NOMS[f] else "▫️"
		end
		local semblables = #reunissables(ctx, s, r)
		local pretA = semblables >= 3
		table.insert(lignes, {
			cle = "Rang" .. r,
			fr = `{rang.nom}  ·  {math.min(3, semblables)}/3 pour un doré`,
			en = `{rang.nomEn}  ·  {math.min(3, semblables)}/3 for a golden one`,
			basFr = table.concat(vus, "  "),
			basEn = table.concat(vus, "  "),
			boutonFr = if pretA then "Réunir" else nil,
			boutonEn = if pretA then "Merge" else nil,
			action = if pretA then "reunir" else nil,
			argument = r,
			confirmer = true,
			couleur = rang.couleur,
		})
	end
	local chances = {}
	for k, m in M.MUTATIONS do
		chances[k] = m.chance / 100
	end
	table.insert(
		lignes,
		ctx.Contenu.ligneChances(
			"🎲 Chances de mutation à l'éclosion",
			"🎲 Mutation odds when an egg hatches",
			M.MUTATIONS,
			chances
		)
	)
	return { lignes = lignes }
end

-- La vitesse tant qu'elle ouvre un nid de plus ; la nourriture suit d'assez près.
function M.conseil(ctx, s)
	local v = ctx.niveau(s, "vitesse")
	return if v < 11 and v <= ctx.niveau(s, "nourriture") + 2 then "vitesse" else nil
end

function M.objectif(ctx, s)
	if s.porte then
		return "Rapporte l'œuf dans ton enclos ! 🏃", "Bring the egg back to your pen! 🏃"
	end
	local n = #s.donnees.dinos
	if n == 0 then
		return "Passe sous l'arche et vole un œuf 🥚", "Go through the arch and steal an egg 🥚"
	end
	local r = math.floor(M.revenu(ctx, s))
	if r == 0 then -- rien n'a encore éclos : « +0 par seconde » découragerait
		return "Ton œuf va éclore dans ton enclos 🐣", "Your egg is hatching in your pen 🐣"
	end
	if n < 3 then
		return `+{r} par seconde. Vole d'autres œufs !`, `+{r} per second. Steal more eggs!`
	end
	return `+{r} par seconde. Améliore ta vitesse et vise un nid plus loin`,
		`+{r} per second. Upgrade speed and try a farther nest`
end

function M.jauges(ctx, s)
	return { { icone = bete(ctx).icone, valeur = #s.donnees.dinos, max = PLACES } }
end

-- La gardienne poursuit le voleur le plus proche de son nid, puis rentre.
local function garder(ctx, nid, dt)
	local cible, mieux = nil, math.huge
	for _, s in ctx.sessions do
		if s.porte and s.porte.nid == nid and ctx.vivant(s) then
			s.porte.reveil -= dt
			local d = ctx.distance(s, nid.repos.Position)
			if d > TERRITOIRE then
				s.porte.nid = nil
				tracer(ctx, s, "la gardienne abandonne")
				ctx.noter(s, "Elle abandonne ! Rentre vite 😅", "She gave up! Hurry home 😅", "bien")
			elseif s.porte.reveil <= 0 and d < mieux then
				cible, mieux = s, d
			end
		end
	end
	local ici = nid.gardienne.CFrame.Position
	local but = if cible then ctx.racine(cible).CFrame.Position else nid.repos.Position
	local vers = Vector3.new(but.X - ici.X, 0, but.Z - ici.Z)
	if vers.Magnitude < 1 and not cible then
		if nid.dehors then
			nid.dehors = false
			nid.gardienne.CFrame = nid.repos
		end
		return
	end
	nid.dehors = true
	local allure = rangs(ctx)[nid.rang].vitesse * (if cible then 1 else 0.7)
	if cible and debutant(cible) then
		allure = math.min(allure, 18 * CHARGE * M.ALLURE_DEBUTANT)
	end
	local pas = math.min(vers.Magnitude, allure * dt)
	local p = ici + vers.Unit * pas
	local y = ctx.R.hauteur(p.X, p.Z) + nid.haut
	nid.gardienne.CFrame = CFrame.lookAt(Vector3.new(p.X, y, p.Z), Vector3.new(but.X, y, but.Z))
	if cible and vers.Magnitude - pas < PRISE + nid.rang then
		tracer(ctx, cible, "attrapé, œuf perdu")
		lacher(ctx, cible)
		cible.serie = 0
		local retour = M.apparition(ctx, cible)
		ctx.placer(cible, retour.Position, retour.Position + retour.LookVector)
		if nid.rang == 1 then -- à ce nid, la vitesse suffit : c'est le départ qui compte
			ctx.noter(
				cible,
				"Attrapé ! L'œuf est perdu. Cours dès que tu l'as pris 🏃",
				"Caught! You lost the egg. Run as soon as you grab it 🏃",
				"mal"
			)
		else
			ctx.noter(
				cible,
				"Attrapé ! L'œuf est perdu. Améliore ta vitesse 👟",
				"Caught! You lost the egg. Upgrade your speed 👟",
				"mal"
			)
		end
	end
end

function M.pas(ctx, dt)
	for _, nid in nids do
		garder(ctx, nid, dt)
	end
	for _, s in ctx.sessions do
		if s.pret and s.bouclier then
			local avant = s.bouclier > 0
			s.bouclier, s.recharge = math.max(0, s.bouclier - dt), math.max(0, s.recharge - dt)
			if avant and s.bouclier <= 0 and s.dome then
				s.dome:Destroy()
				s.dome = nil
			end
			s.change = s.change or avant ~= (s.bouclier > 0) or (s.recharge <= 0 and s.recharge ~= s.recharge0)
			s.recharge0 = s.recharge
		end
		local v = s.porte and s.porte.victime
		if v then
			local racine = ctx.sessions[v.joueur] == v and ctx.vivant(v) and ctx.racine(v)
			if ctx.sessions[v.joueur] ~= v then
				lacher(ctx, s)
				ctx.noter(s, "Trop tard : ce joueur a quitté la partie", "Too late: they left the game", "mal")
			elseif racine and ctx.distance(s, racine.CFrame.Position) < 8 then
				lacher(ctx, s)
				ctx.noter(s, "Rattrapé ! Ton butin rentre chez lui", "Caught! Your loot goes home", "mal")
				ctx.noter(v, "💪 Tu as tout récupéré !", "💪 You got it back!", "rare")
			end
		end
	end
	M.prochainDore -= dt
	if M.prochainDore <= 0 then
		M.prochainDore = DORE
		local nid = nids[ctx.hasard:NextInteger(1, #nids)]
		local oeuf = nid.oeufs[ctx.hasard:NextInteger(1, 3)]
		if not nid.dore and not oeuf.pris then
			nid.dore = oeuf
			oeuf.couleur = oeuf.piece.Color
			dorer(oeuf.modele)
			ctx.noter(
				nil,
				`✨ Œuf DORÉ au {nid.lieu.nom} : revenu ×3 !`,
				`✨ GOLDEN egg at the {nid.lieu.nomEn}: income ×3!`,
				"rare"
			)
		end
	end
	M.temps = (M.temps or 0) + dt
	local seconde = M.temps >= 1
	if seconde then
		M.temps -= 1
	end
	for _, s in ctx.sessions do
		if s.pret then
			if s.porte and ctx.distance(s, s.enclos:GetPivot().Position) < 24 then
				deposer(ctx, s)
			end
			if seconde then
				for _, d in s.donnees.dinos do
					if not d.e and d.f <= os.time() then
						eclore(ctx, s, d)
					end
				end
				local r = M.revenu(ctx, s)
				if r >= 1 then
					ctx.gagner(s, r, "revenu")
				end
				if s.donnees.dinos[1] and s.revenu ~= r then -- un œuf vient d'éclore
					s.revenu = r
					s.change = true
					dessiner(ctx, s)
				end
			end
		end
	end
end

return M
