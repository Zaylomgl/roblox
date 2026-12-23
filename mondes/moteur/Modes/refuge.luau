--[[
	Mode « Refuge » : lancer à manger aux animaux sauvages jusqu'à les apprivoiser, les ramener chez
	soi, les nourrir pour qu'ils grandissent, et monter les plus grands. Rien ne se bat, rien ne se vole.

	Ce qui fait la progression : un animal rare a plus faim (amélioration « Recette ») et vit plus loin ;
	sur le chemin du retour il mange aussi, il faut donc garder des provisions (« Sac »).

	Un animal du refuge : { r = espèce, n = niveau, x = repas déjà pris à ce niveau, m = robe }.
]]

local M = {
	pasVitesse = 2,
	gainLieu = 15,
	renaissance = 2000000,
	bouton = { fr = "🍎 Nourrir", en = "🍎 Feed", action = "nourrir" },
}

local PLACES = 8 -- animaux par refuge
local PORTEE = 40 -- jusqu'où l'on lance
local CHEZ = 30 -- distance au milieu d'un enclos où l'on nourrit ses animaux
local CADENCE = 0.35 -- secondes entre deux lancers
local ECART = 9 -- distance gardée par un animal qui suit
local OUBLI = 8 -- secondes sans rien recevoir avant qu'un animal sauvage se lasse
local PATIENCE = 12 -- secondes qu'il accorde, sur le chemin, à qui n'a plus rien à donner
local REPOUSSE = 20 -- secondes avant qu'un autre prenne sa place
local ACTIF = 320 -- au-delà, un pré sans visiteur ne bouge plus
M.NIVEAUX, M.MONTABLE, M.CROISSANCE = 10, 5, 0.07 -- niveau le plus haut, niveau où il porte son maître, taille gagnée par niveau
M.DORE = 210 -- secondes entre deux animaux dorés

-- Robes des animaux sauvages, visibles de tous avant de les nourrir ; jamais contre de l'argent. `chance` en %.
M.MUTATIONS = {
	{ cle = "cosmique", nom = "Cosmique", nomEn = "Cosmic", icone = "🌌", chance = 0.7, fois = 12 },
	{ cle = "arc", nom = "Arc-en-ciel", nomEn = "Rainbow", icone = "🌈", chance = 3, fois = 5 },
	{ cle = "geant", nom = "Géant", nomEn = "Giant", icone = "💪", chance = 10, fois = 2 },
}
local FORMES = { "normal", "geant", "dore", "arc", "cosmique" }
local DORE = { cle = "dore", nom = "Doré", nomEn = "Golden", icone = "✨", chance = 0, fois = 3 }
local ROBE = { dore = DORE }
for _, m in M.MUTATIONS do
	ROBE[m.cle] = m
end

M.ameliorations = {
	{
		cle = "recette",
		icone = "🥣",
		nom = "Recette",
		nomEn = "Recipe",
		max = 16,
		base = 40,
		facteur = 2.05,
		effet = function(n)
			local force = math.floor(1.45 ^ n * 10 + 0.5) / 10
			return `Chaque lancer nourrit ×{force}`, `Each throw feeds ×{force}`
		end,
	},
	{
		cle = "sac",
		icone = "🎒",
		nom = "Sac",
		nomEn = "Backpack",
		max = 10,
		base = 30,
		facteur = 2.2,
		effet = function(n, fois) -- `fois` : pass Sac géant
			local places = (12 + n * 4) * (fois or 1)
			return `{places} provisions`, `{places} snacks`
		end,
	},
	{
		cle = "vitesse",
		icone = "👟",
		nom = "Vitesse",
		nomEn = "Speed",
		max = 10,
		base = 45,
		facteur = 2.3,
		effet = function(n)
			return `Vitesse {18 + n * 2}`, `Speed {18 + n * 2}`
		end,
	},
	{
		cle = "soins",
		icone = "🧼",
		nom = "Soins",
		nomEn = "Grooming",
		max = 25,
		base = 80,
		facteur = 2.1,
		effet = function(n)
			return `Revenu +{n * 20} %`, `Income +{n * 20}%`
		end,
	},
}

local patures = {} -- [rang] = { lieu, betes }
local libres = {}
M.patures = patures

local function rangs(ctx)
	return ctx.def.jeu.rangs
end

function M.capacite(ctx, s)
	return (12 + 4 * ctx.niveau(s, "sac")) * ctx.achat(s, "sac")
end

-- Ce que nourrit un lancer, pour un niveau de recette.
function M.force(niveau: number): number
	return 1.45 ^ niveau
end

-- Provisions mangées par un animal de ce rang entre son pré et le refuge.
function M.provisions(def, rang: number, vitesse: number): number
	local d = def.lieux[1]
	for _, l in def.lieux do
		if l.genre == "pature" and l.rang == rang then
			local loin = math.sqrt((l.x - d.x) ^ 2 + (l.z - d.z) ^ 2)
			return math.ceil(loin * 1.1 / vitesse / def.jeu.rangs[rang].route)
		end
	end
	return 0
end

-- Repas qu'il faut à un animal pour passer au niveau suivant.
function M.repas(ctx, b): number
	return rangs(ctx)[b.r].faim * 0.8 * 1.35 ^ (b.n - 1)
end

-- Ce que rapporte un animal par seconde, sans les améliorations.
function M.valeur(ctx, b): number
	return rangs(ctx)[b.r].revenu * (1 + 0.25 * (b.n - 1)) * (if ROBE[b.m] then ROBE[b.m].fois else 1)
end

function M.revenu(ctx, s): number
	local total = 0
	for _, b in s.donnees.betes do
		total += M.valeur(ctx, b)
	end
	return total * (1 + 0.2 * ctx.niveau(s, "soins")) * (1 + 0.02 * ctx.compter(s.donnees.index))
end

-- Robe d'après un tirage `v` entre 0 et 1, ou nil.
function M.mutation(v: number): string?
	local seuil = v * 100
	for _, m in M.MUTATIONS do
		seuil -= m.chance
		if seuil < 0 then
			return m.cle
		end
	end
	return nil
end

local function nommer(ctx, b)
	local r, m = rangs(ctx)[b.r], ROBE[b.m]
	return if m then `{m.icone} {r.nom} · {m.nom}` else r.nom, if m then `{m.icone} {m.nomEn} {r.nomEn}` else r.nomEn
end

-- Un nouveau modèle à la taille et aux couleurs de l'animal.
local function modeler(ctx, b)
	local copie = ctx.montures["petit" .. b.r]:Clone()
	copie.PrimaryPart.Anchored = true
	ctx.systemes.Robes.peindre(copie, b.m)
	local fois = (1 + M.CROISSANCE * (b.n - 1)) * (if b.m == "geant" then 1.35 else 1)
	if fois ~= 1 then
		ctx.agrandir(copie, fois)
	end
	return copie
end

-- Pose un modèle au sol, tourné vers un point.
local function poser(ctx, o, x, z, vers)
	local eau = ctx.R.niveauEau(x, z)
	local p = Vector3.new(x, math.max(ctx.R.hauteur(x, z), (eau or -math.huge) - 1) + o.haut, z)
	o.p = p
	local cap = Vector3.new(vers.X - x, 0, vers.Z - z)
	if cap.Magnitude > 0.1 then
		o.cap = CFrame.lookAt(Vector3.zero, cap)
	end
	o.modele:PivotTo(CFrame.new(p) * (o.cap or CFrame.new()) * o.droit)
end

-- Fait un pas vers un point, sans s'approcher à moins de `ecart`. Rend la distance qui reste.
local function marcher(ctx, o, but, ecart, pas)
	local vers = Vector3.new(but.X - o.p.X, 0, but.Z - o.p.Z)
	local reste = vers.Magnitude - ecart
	if reste > 0.3 then
		local q = o.p + vers.Unit * math.min(reste, pas)
		poser(ctx, o, q.X, q.Z, but)
	end
	return reste
end

--------------------------------------------------------------------------------
-- Les prés
--------------------------------------------------------------------------------

-- Au-dessus d'un animal sauvage : à quel point il est rassasié.
local function jauge(racine)
	local g = Instance.new("BillboardGui")
	g.Name, g.Size, g.StudsOffset, g.MaxDistance = "Faim", UDim2.fromScale(5, 0.9), Vector3.new(0, 4.4, 0), 90
	local fond = Instance.new("Frame")
	fond.Name, fond.Size, fond.BorderSizePixel = "Fond", UDim2.fromScale(1, 0.45), 0
	fond.Position, fond.BackgroundColor3 = UDim2.fromScale(0, 0.55), Color3.fromRGB(40, 34, 44)
	fond.Parent = g
	local plein = Instance.new("Frame")
	plein.Name, plein.BorderSizePixel, plein.BackgroundColor3 = "Plein", 0, Color3.fromRGB(255, 120, 130)
	plein.Parent = fond
	g.Parent = racine
	return g
end

local function rassasier(b)
	b.jauge.Enabled = b.donne > 0
	b.jauge.Fond.Plein.Size = UDim2.fromScale(math.min(1, b.donne / b.faim), 1)
end

-- Un animal arrive dans son pré. `robe` : imposée (« dore »), sinon tirée au sort.
local function venir(ctx, b, robe: string?)
	if b.modele then
		b.modele:Destroy()
	end
	b.m = robe or M.mutation(ctx.hasard:NextNumber())
	b.modele = modeler(ctx, { r = b.r, n = 1, m = b.m })
	b.racine = b.modele.PrimaryPart
	b.haut, b.droit = b.racine.CFrame.Position.Y, b.racine.CFrame.Rotation -- modèle bâti les pieds à zéro
	b.donne, b.dons, b.calme, b.absent = 0, {}, 0, nil
	b.attente = ctx.hasard:NextNumber(0, 5)
	b.jauge = jauge(b.racine)
	rassasier(b)
	local l, a = b.lieu, ctx.hasard:NextNumber(0, math.pi * 2)
	local d = l.r * ctx.hasard:NextNumber(0.25, 0.6)
	poser(ctx, b, l.x + math.cos(a) * d, l.z + math.sin(a) * d, Vector3.new(l.x, 0, l.z))
	b.but = b.p
	b.modele.Name = "Bete"
	b.modele.Parent = b.dossier
	if robe or b.m == "arc" or b.m == "cosmique" then
		local fr, en = nommer(ctx, b)
		local fois = ROBE[b.m].fois
		ctx.noter(nil, `{fr}, au {l.nom} : revenu ×{fois} !`, `{en} at the {l.nomEn}: income ×{fois}!`, "rare")
	end
end

-- Il approche de qui le nourrit ; sinon il se promène, et oublie peu à peu.
local function vivre(ctx, b, dt)
	b.calme += dt
	local ami = b.ami and b.calme < OUBLI and ctx.sessions[b.ami.joueur] == b.ami and ctx.racine(b.ami)
	if ami then
		marcher(ctx, b, ami.CFrame.Position, ECART, 9 * dt)
		return
	end
	if b.donne > 0 and b.calme >= OUBLI then
		b.donne = math.max(0, b.donne - b.faim * 0.12 * dt)
		if b.donne == 0 then
			table.clear(b.dons)
		end
		rassasier(b)
	end
	b.attente -= dt
	if marcher(ctx, b, b.but, 0, 4.5 * dt) <= 0.3 and b.attente <= 0 then
		local a, d = ctx.hasard:NextNumber(0, math.pi * 2), b.lieu.r * ctx.hasard:NextNumber(0.15, 0.62)
		b.but = Vector3.new(b.lieu.x + math.cos(a) * d, 0, b.lieu.z + math.sin(a) * d)
		b.attente = ctx.hasard:NextNumber(4, 9)
	end
end

--------------------------------------------------------------------------------
-- Le refuge
--------------------------------------------------------------------------------

-- Montre l'animal n° k sur sa place, ou la vide.
local function montrer(ctx, s, k)
	if s.modeles[k] then
		s.modeles[k]:Destroy()
		s.modeles[k] = nil
	end
	local b = s.donnees.betes[k]
	if b then
		local copie = modeler(ctx, b)
		local place = s.enclos["Socle" .. k].CFrame.Position + Vector3.new(0, 0.4, 0)
		copie:PivotTo(CFrame.new(place) * s.enclos:GetPivot().Rotation * copie.PrimaryPart.CFrame)
		copie.Parent = s.enclos
		s.modeles[k] = copie
	end
end

-- Range un animal ; refuge plein, il remplace celui qui rapporte le moins. Faux s'il repart.
local function accueillir(ctx, s, b)
	local betes, k = s.donnees.betes, nil
	if #betes < PLACES then
		k = #betes + 1
	else
		k = 1
		for i, autre in betes do
			k = if M.valeur(ctx, autre) < M.valeur(ctx, betes[k]) then i else k
		end
		local garde = M.valeur(ctx, b) > M.valeur(ctx, betes[k])
		local fr, en = nommer(ctx, if garde then betes[k] else b)
		local gain = ctx.gagner(s, M.valeur(ctx, if garde then betes[k] else b) * 25, "adoption")
		ctx.noter(s, `Refuge plein : {fr} est adopté +{gain}`, `Shelter full: {en} was adopted +{gain}`, "bien")
		if not garde then
			return false
		end
	end
	betes[k] = b
	montrer(ctx, s, k)
	return true
end

-- L'animal qui suit s'arrête là : rentré, parti, ou son guide n'est plus en état.
local function quitter(ctx, s)
	if s.suit then
		s.suit.modele:Destroy()
		s.suit = nil
		ctx.repere(s, "maison", nil)
		s.change = true
	end
end

local function ramener(ctx, s)
	local b = { r = s.suit.r, n = 1, x = 0, m = s.suit.m }
	quitter(ctx, s)
	local fr, en = nommer(ctx, b)
	ctx.signaler(s, "apprivoise", 1)
	if b.m == "dore" then
		ctx.signaler(s, "dore", 1)
	elseif b.m then
		ctx.signaler(s, "mutation", 1)
	end
	local garde = accueillir(ctx, s, b)
	local cle = `{b.r}-{b.m or "normal"}`
	if not s.donnees.index[cle] then
		s.donnees.index[cle] = true
		local gain = ctx.gagner(s, M.valeur(ctx, b) * 15, "collection")
		ctx.noter(s, `📖 Collection : {fr} +{gain}`, `📖 Collection: {en} +{gain}`, if b.m then "rare" else "bien")
	elseif garde then
		ctx.noter(s, `🏡 {fr} est chez toi !`, `🏡 {en} is home!`, "bien")
	end
	if garde and (b.r >= 4 or b.m and b.m ~= "geant") then
		ctx.noter(nil, `🐾 {s.joueur.Name} a apprivoisé : {fr} !`, `🐾 {s.joueur.Name} tamed: {en}!`, "rare")
	end
end

-- Il suit son guide jusqu'au refuge et mange en route.
local function suivre(ctx, s, dt)
	local o, racine = s.suit, ctx.racine(s)
	if not racine then
		return
	end
	local la = racine.CFrame.Position
	local humanoide = s.joueur.Character:FindFirstChildOfClass("Humanoid")
	if marcher(ctx, o, la, ECART, math.max(22, humanoide.WalkSpeed * 1.2) * dt) > 80 then
		poser(ctx, o, la.X + ECART, la.Z, la) -- son guide a été déplacé par le jeu : il le rejoint
	end
	o.reste -= dt
	if s.sac > 0 then
		o.patience = PATIENCE
		if o.reste <= 0 then
			o.reste = rangs(ctx)[o.r].route
			s.sac -= 1
			s.change = true
			if s.sac == 0 then
				ctx.noter(
					s,
					"🍽️ Ton sac est vide : dépêche-toi avant qu'il ait faim !",
					"🍽️ Your backpack is empty: hurry before it gets hungry!",
					"mal"
				)
			end
		end
	else
		o.patience -= dt
		if o.patience <= 0 then
			quitter(ctx, s)
			return ctx.noter(
				s,
				"Il avait trop faim, il est reparti. Agrandis ton sac 🎒",
				"It got too hungry and left. Get a bigger backpack 🎒",
				"mal"
			)
		end
	end
	if ctx.distance(s, s.enclos:GetPivot().Position) < 24 then
		ramener(ctx, s)
	end
end

function M.aPied(s) -- un animal suit : ni monture ni voyage
	return s.suit ~= nil
end

function M.selle(ctx, s)
	local mieux = nil
	for _, b in s.donnees.betes do
		if b.n >= M.MONTABLE and (not mieux or M.valeur(ctx, b) > M.valeur(ctx, mieux)) then
			mieux = b
		end
	end
	if not mieux then
		ctx.noter(
			s,
			`Nourris un animal chez toi jusqu'au niveau {M.MONTABLE} pour le monter 🐾`,
			`Feed an animal at home up to level {M.MONTABLE} to ride it 🐾`,
			"mal"
		)
		return nil
	end
	s.selle = mieux
	return "selle" .. mieux.r
end

function M.enSelle(ctx, s)
	ctx.systemes.Robes.peindre(s.monture, s.selle.m)
end

--------------------------------------------------------------------------------
-- Nourrir
--------------------------------------------------------------------------------

-- Rassasié : il choisit celui qui lui a le plus donné ; les autres sont remerciés.
local function apprivoiser(ctx, b)
	local s, plus = nil, 0
	for qui, don in b.dons do
		if ctx.sessions[qui.joueur] == qui and not qui.suit and ctx.vivant(qui) and don > plus then
			s, plus = qui, don
		end
	end
	if not s then
		return
	end
	for qui in b.dons do
		if qui ~= s and ctx.sessions[qui.joueur] == qui then
			local gain = ctx.gagner(qui, ctx.echelle(qui) * 0.15, "entraide")
			ctx.signaler(qui, "entraide", 1)
			ctx.noter(
				qui,
				`🤝 Il suit {s.joueur.DisplayName}. Merci pour ton aide +{gain}`,
				`🤝 It follows {s.joueur.DisplayName}. Thanks for helping +{gain}`,
				"bien"
			)
		end
	end
	ctx.descendre(s)
	b.jauge:Destroy()
	s.suit = {
		r = b.r,
		m = b.m,
		modele = b.modele,
		racine = b.racine,
		haut = b.haut,
		droit = b.droit,
		p = b.p,
		reste = rangs(ctx)[b.r].route,
		patience = PATIENCE,
	}
	b.modele.Parent = ctx.jeu
	b.modele, b.absent, b.ami = nil, REPOUSSE, nil
	table.clear(b.dons)
	ctx.repere(s, "maison", s.enclos:GetAttribute("Porte") + Vector3.new(0, 14, 0), "Ton refuge", "Your shelter")
	local fr, en = nommer(ctx, s.suit)
	ctx.noter(
		s,
		`💛 {fr} te suit ! Ramène-le, il mangera en route`,
		`💛 {en} is following you! Take it home, it will snack on the way`,
		"rare"
	)
	s.change = true
end

-- Un repas au refuge ; `v` est le maître de l'animal, `s` celui qui lance.
local function grandir(ctx, s, v, k, force)
	local b, avant = v.donnees.betes[k], v.donnees.betes[k].n
	b.x += force
	while b.n < M.NIVEAUX and b.x >= M.repas(ctx, b) do
		b.x -= M.repas(ctx, b)
		b.n += 1
	end
	if b.n == avant then
		return
	end
	montrer(ctx, v, k)
	v.change = true
	local fr, en = nommer(ctx, b)
	if avant < M.MONTABLE and b.n >= M.MONTABLE then
		ctx.noter(v, `🐾 {fr} est assez grand pour te porter !`, `🐾 {en} is big enough to ride!`, "rare")
	else
		ctx.noter(v, `⬆️ {fr} : niveau {b.n}`, `⬆️ {en}: level {b.n}`, "bien")
	end
	if b.n == M.NIVEAUX then
		ctx.signaler(v, "grand", 1)
	end
	if s ~= v then
		local gain = ctx.gagner(s, ctx.echelle(s) * 0.1, "entraide")
		ctx.signaler(s, "entraide", 1)
		ctx.noter(
			s,
			`🤝 Merci de la part de {v.joueur.DisplayName} +{gain}`,
			`🤝 Thanks from {v.joueur.DisplayName} +{gain}`,
			"bien"
		)
	end
end

-- Ce que vise un lancer : { point, faire(force) }, ou nil et la raison.
local function viser(ctx, s)
	local ici = ctx.racine(s).CFrame.Position
	local but, pres = nil, math.huge
	for _, v in ctx.sessions do
		if v.pret and v.enclos and (ici - v.enclos:GetPivot().Position).Magnitude < CHEZ then
			for k, b in v.donnees.betes do
				local p = v.enclos["Socle" .. k].CFrame.Position
				if b.n < M.NIVEAUX and (p - ici).Magnitude < pres then
					pres = (p - ici).Magnitude
					but = {
						point = p,
						faire = function(force)
							grandir(ctx, s, v, k, force)
						end,
					}
				end
			end
			if not but and v == s then
				return nil,
					if s.donnees.betes[1] then "Ils sont tous géants !" else "Va d'abord apprivoiser un animal 🐾",
					if s.donnees.betes[1] then "They're all giants!" else "Go tame an animal first 🐾"
			end
			return but, "Personne n'a faim ici", "Nobody is hungry here"
		end
	end
	local trouve = nil
	for _, pre in patures do
		for _, b in pre.betes do
			local d = if b.absent then math.huge else (b.p - ici).Magnitude
			if d < PORTEE and d < pres then
				trouve, pres = b, d
			end
		end
	end
	if not trouve then
		return nil, "Approche-toi d'un animal 🐾", "Get closer to an animal 🐾"
	elseif s.suit then
		return nil, "Ramène d'abord celui qui te suit 🏡", "Take the one following you home first 🏡"
	end
	return {
		point = trouve.p,
		faire = function(force)
			trouve.dons[s] = (trouve.dons[s] or 0) + math.min(force, trouve.faim - trouve.donne)
			trouve.donne += force
			trouve.ami, trouve.calme = s, 0
			rassasier(trouve)
			if trouve.donne >= trouve.faim then
				apprivoiser(ctx, trouve)
			end
		end,
	}
end

function M.nourrir(ctx, s)
	if not ctx.vivant(s) or os.clock() - (s.repas or -1) < CADENCE then
		return
	end
	local but, fr, en = viser(ctx, s)
	if not but then
		return ctx.noter(s, fr, en, "mal")
	elseif s.sac < 1 then
		return ctx.noter(
			s,
			"🎒 Sac vide ! Cueille au buisson du pré, ou rentre au refuge",
			"🎒 Backpack empty! Pick from the meadow's bush, or go home",
			"mal"
		)
	end
	s.repas = os.clock()
	s.sac -= 1
	s.change = true
	local ici = ctx.racine(s).CFrame.Position
	for _, v in ctx.sessions do -- chacun voit passer la nourriture, s'il est assez près
		if v.pret and ctx.distance(v, ici) < 160 then
			ctx.envoyer(v, { type = "lancer", de = ici, vers = but.point, couleur = ctx.def.jeu.nourriture.couleur })
		end
	end
	ctx.signaler(s, "repas", 1)
	but.faire(M.force(ctx.niveau(s, "recette")))
end

--------------------------------------------------------------------------------
-- Vie du mode
--------------------------------------------------------------------------------

function M.demarrer(ctx)
	libres = ctx.systemes.Terrains.libres(ctx.jeu.Enclos, "Enclos") -- d'abord : sans eux, personne n'entre
	local repas = ctx.def.jeu.nourriture
	M.bouton.fr, M.bouton.en = `{repas.icone} Nourrir`, `{repas.icone} Feed`
	for _, l in ctx.def.lieux do
		if l.genre == "pature" then
			local dossier = ctx.jeu["Pature" .. l.rang]
			local pre = { lieu = l, betes = {} }
			patures[l.rang] = pre
			for k = 1, 4 do
				dossier["Bete" .. k]:Destroy() -- celles du fichier : pour les images, et l'éditeur
				pre.betes[k] = { lieu = l, dossier = dossier, r = l.rang, faim = rangs(ctx)[l.rang].faim }
				venir(ctx, pre.betes[k])
			end
			ctx.invite(dossier.Buisson.PrimaryPart, {
				fr = "Remplir le sac",
				en = "Fill backpack",
				objetFr = repas.fr,
				objetEn = repas.en,
				duree = 1,
				distance = 12,
			}, function(s)
				s.sac = M.capacite(ctx, s)
				s.change = true
			end)
		end
	end
	M.prochainDore = M.DORE
end

function M.entrer(ctx, s)
	s.enclos = ctx.systemes.Terrains.attribuer(s, libres)
	if not s.enclos then
		return false
	end
	local d = s.donnees
	d.betes, d.index = d.betes or {}, d.index or {}
	for k = #d.betes, 1, -1 do -- une sauvegarde abîmée ne bloque pas le refuge
		local b = d.betes[k]
		if not (rangs(ctx)[b.r] and type(b.n) == "number") or k > PLACES then
			table.remove(d.betes, k)
		else
			b.n, b.x = math.clamp(math.floor(b.n), 1, M.NIVEAUX), tonumber(b.x) or 0
			b.m = if ROBE[b.m] then b.m else nil
		end
	end
	s.modeles, s.sac = {}, M.capacite(ctx, s)
	for k in d.betes do
		montrer(ctx, s, k)
	end
	ctx.systemes.Terrains.absence(ctx, s, M.revenu(ctx, s), "animaux", "animals")
	return true
end

function M.sortir(ctx, s)
	if not s.enclos then
		return
	end
	s.donnees.vu = os.time()
	quitter(ctx, s)
	for _, m in s.modeles do
		m:Destroy()
	end
	ctx.systemes.Terrains.rendre(s, libres, s.enclos)
end

function M.apparition(ctx, s)
	return ctx.systemes.Terrains.arrivee(s.enclos)
end

M.nouveauCorps = quitter -- l'animal qui suivait ne réapparaît pas tout seul au refuge
M.mort = quitter

function M.action(ctx, s, action)
	if action == "nourrir" then
		M.nourrir(ctx, s)
	end
end

-- Essai dans Studio (Systemes/Bilan) : les animaux prennent trois niveaux d'un coup.
function M.avancer(ctx, s)
	for k, b in s.donnees.betes do
		b.n = math.min(M.NIVEAUX, b.n + 3)
		montrer(ctx, s, k)
	end
end

function M.pas(ctx, dt)
	M.prochainDore -= dt
	for _, pre in patures do
		local visite = false
		for _, s in ctx.sessions do
			visite = visite or s.pret and ctx.distance(s, Vector3.new(pre.lieu.x, pre.lieu.y, pre.lieu.z)) < ACTIF
		end
		for _, b in pre.betes do
			if b.absent then
				b.absent -= dt
				if b.absent <= 0 then
					venir(ctx, b)
				end
			elseif visite then
				vivre(ctx, b, dt)
			end
		end
	end
	if M.prochainDore <= 0 then
		M.prochainDore = M.DORE
		local betes = patures[ctx.hasard:NextInteger(1, #patures)].betes
		local b = betes[ctx.hasard:NextInteger(1, #betes)]
		if b.absent or b.donne == 0 and not b.m then -- jamais à la place d'un animal que quelqu'un nourrit
			venir(ctx, b, "dore")
		end
	end
	M.temps = (M.temps or 0) + dt
	local seconde = M.temps >= 1
	M.temps -= if seconde then 1 else 0
	for _, s in ctx.sessions do
		if s.pret then
			if s.suit then
				suivre(ctx, s, dt)
			end
			local place = M.capacite(ctx, s)
			if s.sac < place and ctx.distance(s, s.enclos:GetPivot().Position) < CHEZ then
				s.sac = math.min(place, s.sac + math.ceil(place * dt / 2)) -- la réserve du refuge
				s.change = true
			end
			local r = if seconde then M.revenu(ctx, s) else 0
			if r >= 1 then
				ctx.gagner(s, r, "revenu")
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Écran
--------------------------------------------------------------------------------

function M.fiche(ctx, s)
	local lignes, n = {}, ctx.compter(s.donnees.index)
	local total = #rangs(ctx) * #FORMES
	table.insert(lignes, {
		cle = "Collection",
		fr = `📖 Collection {n}/{total}  ·  revenu +{n * 2} %`,
		en = `📖 Collection {n}/{total}  ·  income +{n * 2}%`,
		basFr = "Chaque nouvel animal, chaque nouvelle robe : +2 % pour toujours",
		basEn = "Each new animal, each new coat: +2% forever",
		part = n / total,
	})
	for k, b in s.donnees.betes do
		local fr, en = nommer(ctx, b)
		local v, grand = math.floor(M.valeur(ctx, b) * 10 + 0.5) / 10, b.n >= M.NIVEAUX
		table.insert(lignes, {
			cle = "Bete" .. k,
			fr = `{fr}  ·  niveau {b.n}`,
			en = `{en}  ·  level {b.n}`,
			basFr = `+{v} par seconde{if grand
				then "  ·  géant !"
				elseif b.n >= M.MONTABLE then "  ·  se monte"
				else ""}`,
			basEn = `+{v} per second{if grand then "  ·  giant!" elseif b.n >= M.MONTABLE then "  ·  rideable" else ""}`,
			part = if grand then 1 else b.x / M.repas(ctx, b),
			couleur = rangs(ctx)[b.r].couleur,
		})
	end
	for r, rang in rangs(ctx) do
		local vus = {}
		for k, f in FORMES do
			vus[k] = if not s.donnees.index[`{r}-{f}`] then "▫️" elseif ROBE[f] then ROBE[f].icone else "🐾"
		end
		local route = M.provisions(ctx.def, r, 18 + ctx.niveau(s, "vitesse") * M.pasVitesse)
		local lancers = math.ceil(rang.faim / M.force(ctx.niveau(s, "recette")))
		table.insert(lignes, {
			cle = "Rang" .. r,
			fr = `{rang.nom}  ·  {table.concat(vus, " ")}`,
			en = `{rang.nomEn}  ·  {table.concat(vus, " ")}`,
			basFr = `{lancers} lancers pour l'apprivoiser, puis {route} provisions pour la route`,
			basEn = `{lancers} throws to tame it, then {route} snacks for the way home`,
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
			"🎲 Robe de chaque animal qui arrive dans un pré",
			"🎲 Coat of each animal that enters a meadow",
			M.MUTATIONS,
			chances
		)
	)
	return { lignes = lignes }
end

-- Ce qui ouvre le prochain pré : une meilleure recette, ou un plus grand sac.
function M.conseil(ctx, s)
	local prochain = 1
	for _, b in s.donnees.betes do
		prochain = math.min(#rangs(ctx), math.max(prochain, b.r + 1))
	end
	if rangs(ctx)[prochain].faim / M.force(ctx.niveau(s, "recette")) > 10 then
		return "recette"
	end
	local route = M.provisions(ctx.def, prochain, 18 + ctx.niveau(s, "vitesse") * M.pasVitesse)
	return if M.capacite(ctx, s) < route + 2 then "sac" else nil
end

function M.objectif(ctx, s)
	if s.suit then
		return "Ramène-le au refuge 🏡 Il mange en route", "Take it to your shelter 🏡 It snacks on the way"
	end
	local icone, petits = ctx.def.jeu.nourriture.icone, 0
	for _, b in s.donnees.betes do
		petits += if b.n < M.MONTABLE then 1 else 0
	end
	if not s.donnees.betes[1] then
		return `Passe sous l'arche et nourris un animal {icone}`, `Go through the arch and feed an animal {icone}`
	end
	local r = math.floor(M.revenu(ctx, s))
	if petits > 0 then
		return `+{r} par seconde. Nourris tes animaux chez toi, ils grandissent {icone}`,
			`+{r} per second. Feed your animals at home, they grow {icone}`
	end
	return `+{r} par seconde. Cherche un animal plus rare, plus loin 🐾`,
		`+{r} per second. Look for a rarer animal, farther away 🐾`
end

function M.jauges(ctx, s)
	return {
		{ icone = ctx.def.jeu.nourriture.icone, valeur = math.floor(s.sac), max = M.capacite(ctx, s) },
		{ icone = "🐾", valeur = #s.donnees.betes, max = PLACES },
	}
end

return M
