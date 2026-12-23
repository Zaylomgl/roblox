--[[
	Mode « Mine et forge » : piocher, forger trois minerais en une pièce de qualité tirée au
	sort, vendre, améliorer, descendre. Plusieurs joueurs sur le même filon sont tous payés.
]]

local M = { gainLieu = 12, renaissance = 120000 }

-- Niveau de pioche demandé par chaque minerai. Sans lui, un débutant gagnait le plus en allant
-- droit au minerai le plus profond, et le jeu était fini en huit minutes (voir lib/rythme.luau).
M.PIOCHE = { 0, 3, 6, 9, 12 }

local REPOUSSE = 7
local OBJETS_MAX = 40
local COMMANDE_PAUSE = 45 -- secondes avant une nouvelle commande
local COMMANDE_FOIS = 2.5 -- payée mieux que le marchand

-- Ce qu'apporte chaque sorte de pièce quand on la porte (une de chaque au plus).
M.EFFETS = {
	{ cle = "vitesse", fr = "vitesse", en = "speed", icone = "🗡️" },
	{ cle = "gain", fr = "gains", en = "earnings", icone = "⚔️" },
	{ cle = "force", fr = "force", en = "power", icone = "🪓" },
	{ cle = "chance", fr = "chance de qualité", en = "quality luck", icone = "🔨" },
	{ cle = "place", fr = "place dans le sac", en = "backpack room", icone = "🛡️" },
}

M.ameliorations = {
	{
		cle = "pioche",
		icone = "⛏️",
		nom = "Pioche",
		nomEn = "Pickaxe",
		max = 18,
		base = 25,
		facteur = 1.92,
		effet = function(n)
			return `Force {math.floor(1.45 ^ n * 10) / 10}`, `Power {math.floor(1.45 ^ n * 10) / 10}`
		end,
	},
	{
		cle = "sac",
		icone = "🎒",
		nom = "Sac",
		nomEn = "Backpack",
		max = 12,
		base = 40,
		facteur = 2.1,
		effet = function(n, fois) -- `fois` : pass Sac géant
			local places = (12 + n * 5) * (fois or 1)
			return `{places} minerais`, `{places} ores`
		end,
	},
	{
		cle = "forge",
		icone = "🔨",
		nom = "Marteau",
		nomEn = "Forge Hammer",
		max = 10,
		base = 120,
		facteur = 2.3,
		effet = function(n)
			return `Chance de qualité +{n * 15} %`, `Quality luck +{n * 15}%`
		end,
	},
	{
		cle = "vitesse",
		icone = "👟",
		nom = "Vitesse",
		nomEn = "Speed",
		max = 10,
		base = 40,
		facteur = 2.1,
		effet = function(n)
			return `Vitesse {math.floor(18 + n * 1.5)}`, `Speed {math.floor(18 + n * 1.5)}`
		end,
	},
}

-- Bonus d'une pièce portée, en part (0,1 = +10 %).
function M.puissance(o)
	return if o then 0.03 * o.r + 0.05 * (o.q - 1) else 0
end
local function porte(s, sorte)
	return M.puissance(s.donnees.equipe[tostring(sorte)])
end

function M.force(ctx, s)
	return 1.45 ^ ctx.niveau(s, "pioche") * (1 + porte(s, 3))
end

function M.capacite(ctx, s)
	return math.floor((12 + 5 * ctx.niveau(s, "sac")) * (1 + porte(s, 5)) * ctx.achat(s, "sac"))
end

local function charge(s)
	local n = 0
	for _, v in s.donnees.sac do
		n += v
	end
	return n
end

-- Niveau de forge qui compte vraiment : l'amélioration, et le marteau porté.
function M.soin(ctx, s)
	return ctx.niveau(s, "forge") * (1 + porte(s, 4)) + porte(s, 4) * 5
end

-- Chance de chaque qualité pour une forge de ce niveau, entre 0 et 1 ; affichées dans la fiche.
function M.chances(ctx, niveau)
	local total, poids = 0, {}
	for k, q in ctx.def.jeu.qualites do
		poids[k] = q.chance * (if k == 1 then 1 else 1 + 0.15 * niveau)
		total += poids[k]
	end
	for k, p in poids do
		poids[k] = p / total
	end
	return poids
end

-- Tirage de la qualité. `v` entre 0 et 1 ; la chance rapproche des pièces rares.
function M.qualite(ctx, niveau, v)
	local seuil = v
	for k, p in M.chances(ctx, niveau) do
		seuil -= p
		if seuil < 0 then
			return k
		end
	end
	return 1
end

M.RYTHME = 4 -- secondes au plus entre deux coups pour garder la cadence

local function piocher(ctx, s, filon)
	if filon.vide then
		return
	end
	local voulue = M.PIOCHE[filon.rang] or 0
	if ctx.niveau(s, "pioche") < voulue then
		return ctx.noter(
			s,
			`⛏️ Trop dur ! Il faut une pioche de niveau {voulue}`,
			`⛏️ Too hard! You need a level {voulue} pickaxe`,
			"mal"
		)
	end
	if charge(s) >= M.capacite(ctx, s) then
		return ctx.noter(s, "🎒 Sac plein ! Va à la forge", "🎒 Backpack full! Go to the forge", "mal")
	end
	-- coup critique tous les cinq coups donnés sans s'arrêter : garder le rythme paie, pas le hasard
	local quand = os.clock()
	s.cadence = if quand - (s.dernierCoup or -9) < M.RYTHME then (s.cadence or 0) + 1 else 1
	s.dernierCoup = quand
	local critique = s.cadence % 5 == 0
	filon.pv -= M.force(ctx, s) * (if critique then 3 else 1)
	filon.mineurs[s] = quand
	ctx.envoyer(s, {
		type = "coup",
		point = filon.piece.CFrame.Position,
		part = math.max(0, filon.pv / filon.max),
		critique = critique or nil,
	})
	if critique then
		ctx.signaler(s, "critique", 1)
	end
	if filon.pv > 0 then
		return
	end
	local minerai = ctx.def.jeu.minerais[filon.rang]
	for t, dernier in filon.mineurs do
		if ctx.sessions[t.joueur] == t and os.clock() - dernier < 12 and charge(t) < M.capacite(ctx, t) then
			local n = if ctx.hasard:NextNumber() < 0.15 and charge(t) + 2 <= M.capacite(ctx, t) then 2 else 1
			local cle = tostring(filon.rang)
			t.donnees.sac[cle] = (t.donnees.sac[cle] or 0) + n
			t.donnees.fond = math.max(t.donnees.fond, filon.rang)
			ctx.signaler(t, "minerai", n)
			ctx.noter(t, `{minerai.icone} {minerai.nom} +{n}`, `{minerai.icone} {minerai.nomEn} +{n}`, "bien")
			t.change = true
		end
	end
	filon.vide = true
	filon.modele.Parent = nil
	task.delay(REPOUSSE, function()
		filon.vide, filon.pv = false, filon.max
		table.clear(filon.mineurs)
		filon.modele.Parent = filon.parent
	end)
end

local function forger(ctx, s)
	local rang = nil
	for r = #ctx.def.jeu.minerais, 1, -1 do
		if (s.donnees.sac[tostring(r)] or 0) >= 3 then
			rang = r
			break
		end
	end
	if not rang then
		return ctx.noter(s, "Il faut 3 minerais identiques", "You need 3 matching ores", "mal")
	elseif #s.donnees.objets >= OBJETS_MAX then
		return ctx.noter(s, "Vends d'abord tes pièces au marchand", "Sell your items to the merchant first", "mal")
	end
	local cle = tostring(rang)
	s.donnees.sac[cle] -= 3
	if s.donnees.sac[cle] == 0 then
		s.donnees.sac[cle] = nil
	end
	local q = M.qualite(ctx, M.soin(ctx, s), ctx.hasard:NextNumber())
	local o = ctx.hasard:NextInteger(1, #ctx.def.jeu.objets)
	table.insert(s.donnees.objets, { r = rang, q = q, o = o })
	ctx.signaler(s, "forge", 1)
	if q >= 4 then
		ctx.signaler(s, "chef", 1)
	end
	local qualite, objet, minerai = ctx.def.jeu.qualites[q], ctx.def.jeu.objets[o], ctx.def.jeu.minerais[rang]
	ctx.noter(
		s,
		`🔨 {objet[1]} ({minerai.nom}) — qualité {qualite.nom} ×{qualite.fois}`,
		`🔨 {qualite.nomEn} {minerai.nomEn} {objet[2]} ×{qualite.fois}`,
		if q >= 4 then "rare" else "bien"
	)
	if q == 5 then
		ctx.noter(
			nil,
			`🌟 {s.joueur.Name} a forgé une pièce LÉGENDAIRE !`,
			`🌟 {s.joueur.Name} forged a LEGENDARY item!`,
			"rare"
		)
	end
	s.change = true
end

function M.valeur(ctx, objet)
	return math.floor(ctx.def.jeu.minerais[objet.r].valeur * 3 * ctx.def.jeu.qualites[objet.q].fois)
end

-- Commande d'un habitant : quelques pièces d'un minerai, d'une qualité minimale.
function M.commander(ctx, s)
	local rang = math.max(1, s.donnees.fond - (if ctx.hasard:NextNumber() < 0.4 then 1 else 0))
	local v = ctx.hasard:NextNumber()
	s.donnees.commande = {
		r = rang,
		q = if v < 0.6 then 1 elseif v < 0.92 then 2 else 3,
		n = ctx.hasard:NextInteger(2, 4),
		fait = 0,
		qui = ctx.hasard:NextInteger(1, 6),
	}
	s.change = true
end
local CLIENTS = {
	{ "La boulangère", "The baker" },
	{ "Le garde", "The guard" },
	{ "La fermière", "The farmer" },
	{ "Le charpentier", "The carpenter" },
	{ "La capitaine", "The captain" },
	{ "L'aubergiste", "The innkeeper" },
}

-- Les pièces demandées partent d'abord ; le reste est vendu au prix normal.
local function livrer(ctx, s)
	local c = s.donnees.commande
	local reste = {}
	local donnes = 0
	for _, o in s.donnees.objets do
		if c and c.fait < c.n and o.r == c.r and o.q >= c.q then
			c.fait += 1
			donnes += 1
			c.valeur = (c.valeur or 0) + M.valeur(ctx, o)
		else
			table.insert(reste, o)
		end
	end
	s.donnees.objets = reste
	if donnes > 0 and c.fait >= c.n then
		local gain = ctx.gagner(s, c.valeur * COMMANDE_FOIS, "commande")
		local qui = CLIENTS[c.qui] or CLIENTS[1]
		ctx.noter(
			s,
			`📋 {qui[1]} te remercie ! Commande livrée +{gain}`,
			`📋 {qui[2]} thanks you! Order delivered +{gain}`,
			"rare"
		)
		ctx.signaler(s, "commande", 1)
		s.donnees.commande, s.attente = nil, COMMANDE_PAUSE
	elseif donnes > 0 then
		ctx.noter(s, `📋 Commande : {c.fait}/{c.n}`, `📋 Order: {c.fait}/{c.n}`, "bien")
	end
	s.change = true
	return donnes
end

local function habiller(ctx, s)
	local perso = s.joueur.Character
	if not perso then
		return
	end
	for _, m in perso:GetChildren() do
		if string.sub(m.Name, 1, 15) == "Accroche_piece_" then
			m:Destroy()
		end
	end
	local racine = ctx.racine(s)
	for sorte, place in
		{
			CFrame.new(1.1, -0.6, -0.1) * CFrame.Angles(math.pi, 0, 0.1),
			CFrame.new(0.3, 0.6, 0.75) * CFrame.Angles(0, math.pi / 2, 2.5),
			CFrame.new(-0.3, 0.6, 0.85) * CFrame.Angles(0, math.pi / 2, -2.5),
			CFrame.new(-1.1, -0.5, 0.1) * CFrame.Angles(math.pi, 0, -0.1),
			CFrame.new(0, 0.3, 1.05) * CFrame.Angles(0, math.pi, 0),
		}
	do
		local o = racine and s.donnees.equipe[tostring(sorte)]
		local copie = o and ctx.accrocher(s, "piece_" .. sorte, place)
		if copie then
			local c = ctx.def.jeu.minerais[o.r].couleur
			for _, p in copie:GetDescendants() do
				if p:IsA("BasePart") and p.Name == "Metal" then
					p.Color = Color3.fromRGB(c[1], c[2], c[3])
					p.Material = if o.q >= 4 then Enum.Material.Neon else Enum.Material.Metal
				end
			end
		end
	end
end

local function appliquer(ctx, s)
	local v, g = porte(s, 1), porte(s, 2)
	s.allures.piece = if v > 0 then 1 + v * 0.5 else nil
	s.bonus.piece = if g > 0 then 1 + g else nil
	ctx.ajusterVitesse(s)
end

-- Meilleure pièce d'une sorte dans le sac, si elle vaut mieux que celle portée.
local function meilleure(s, sorte)
	local rang, mieux = nil, porte(s, sorte)
	for k, o in s.donnees.objets do
		if o.o == sorte and M.puissance(o) > mieux then
			rang, mieux = k, M.puissance(o)
		end
	end
	return rang
end

-- Apprentis : ils piochent seuls, même en l'absence du joueur, jusqu'à remplir leur réserve.
M.APPRENTIS = { 250, 2500, 20000 } -- prix du premier, du deuxième, du troisième
local RYTHME, RESERVE = 40, 40 -- secondes par minerai et par apprenti, minerais gardés au plus

function M.recolte(s)
	local a = s.donnees.apprentis
	return if a.n > 0 then math.clamp(math.floor((os.time() - a.t) * a.n / RYTHME), 0, RESERVE) else 0
end

local function montrerApprenti(ctx, s)
	if s.apprenti then
		s.apprenti:Destroy()
		s.apprenti = nil
	end
	local n = s.donnees.apprentis.n
	local modele = n > 0 and ctx.montures:FindFirstChild("apprenti")
	if not modele then
		return
	end
	local pris = {}
	for _, t in ctx.sessions do
		pris[t.placeApprenti or 0] = true
	end
	local k = s.placeApprenti
	if not k then
		k = 1
		while pris[k] do
			k += 1
		end
		s.placeApprenti = k
	end
	local centre = ctx.jeu.Enclume.CFrame.Position
	local angle = k * 0.7
	local x, z = centre.X + math.cos(angle) * 13, centre.Z + math.sin(angle) * 13
	local copie = modele:Clone()
	copie.PrimaryPart.Anchored = true
	copie.PrimaryPart.CFrame = CFrame.lookAt(
		Vector3.new(x, ctx.R.hauteur(x, z), z),
		Vector3.new(centre.X, ctx.R.hauteur(x, z), centre.Z)
	) * copie.PrimaryPart.CFrame
	local g = Instance.new("BillboardGui")
	g.Size, g.StudsOffset, g.MaxDistance = UDim2.fromScale(6, 1), Vector3.new(0, 4, 0), 60
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
	t.Font, t.TextColor3, t.TextStrokeTransparency = Enum.Font.FredokaOne, Color3.new(1, 1, 1), 0.4
	t.Text = `⛏️ {s.joueur.DisplayName} ×{n}`
	t.Parent = g
	g.Parent = copie.PrimaryPart
	copie.Parent = ctx.jeu
	s.apprenti = copie
end

local function embaucher(ctx, s)
	local a = s.donnees.apprentis
	local prix = M.APPRENTIS[a.n + 1]
	if not prix then
		return
	elseif not ctx.API.depenserMonnaie(s.joueur, prix, "apprenti") then
		return ctx.noter(s, `Il te faut {prix} pour ça`, `You need {prix} for that`, "mal")
	end
	local gardes = M.recolte(s) -- ce qui est déjà extrait reste acquis
	a.n += 1
	a.t = os.time() - math.ceil(gardes * RYTHME / a.n)
	montrerApprenti(ctx, s)
	ctx.noter(
		s,
		"⛏️ Un apprenti travaille pour toi, même en ton absence",
		"⛏️ An apprentice now works for you, even while you're away",
		"rare"
	)
	s.change = true
end

local function recolter(ctx, s)
	local n = M.recolte(s)
	local pris = math.min(n, M.capacite(ctx, s) - charge(s))
	if pris <= 0 then
		local plein = n > 0
		return ctx.noter(
			s,
			if plein then "🎒 Sac plein ! Va à la forge" else "Rien pour l'instant : reviens plus tard",
			if plein then "🎒 Backpack full! Go to the forge" else "Nothing yet: come back later",
			"mal"
		)
	end
	local a = s.donnees.apprentis
	a.t = os.time() - math.ceil((n - pris) * RYTHME / a.n)
	local rang = math.max(1, s.donnees.fond - 1)
	local cle, minerai = tostring(rang), ctx.def.jeu.minerais[rang]
	s.donnees.sac[cle] = (s.donnees.sac[cle] or 0) + pris
	ctx.signaler(s, "apprenti", pris)
	ctx.noter(
		s,
		`⛏️ Tes apprentis : {minerai.icone} +{pris}`,
		`⛏️ Your apprentices: {minerai.icone} +{pris}`,
		"bien"
	)
	s.change = true
end

function M.action(ctx, s, action, argument)
	if action == "apprenti" then
		embaucher(ctx, s)
	elseif action == "recolter" then
		recolter(ctx, s)
	elseif action == "porter" and M.EFFETS[argument] then
		local k = meilleure(s, argument)
		if k then
			local cle = tostring(argument)
			local ancienne = s.donnees.equipe[cle]
			s.donnees.equipe[cle] = table.remove(s.donnees.objets, k)
			if ancienne then
				table.insert(s.donnees.objets, ancienne)
			end
			appliquer(ctx, s)
			habiller(ctx, s)
			local e = M.EFFETS[argument]
			local pc = math.floor(porte(s, argument) * 100 + 0.5)
			ctx.noter(s, `{e.icone} Pièce portée : {e.fr} +{pc} %`, `{e.icone} Equipped: {e.en} +{pc}%`, "bien")
			s.change = true
		end
	elseif action == "autre_commande" and s.donnees.commande and s.donnees.commande.fait == 0 then
		s.donnees.commande, s.attente = nil, COMMANDE_PAUSE
		s.change = true
	end
end

function M.apparu(ctx, s)
	appliquer(ctx, s)
	habiller(ctx, s)
	montrerApprenti(ctx, s)
end

function M.sortir(_, s)
	if s.apprenti then
		s.apprenti:Destroy()
	end
end

-- Filon géant : tout le monde pioche, chacun repart avec un minerai plus rare que les siens.
M.evenements = {
	filon = function(ctx, s)
		local evenements, defis = ctx.systemes.Evenements, ctx.systemes.Defis
		local point, lieu = evenements.place(ctx, s, 0.5, 1.05)
		if not point then
			return nil
		end
		local force, haut = 0, 1
		for _, j in evenements.presents(ctx) do
			force += M.force(ctx, j)
			haut = math.max(haut, j.donnees.fond)
		end
		local minerais = ctx.def.jeu.minerais
		local c = minerais[math.min(#minerais, haut + 1)].couleur
		local modele, coeur = defis.rocher(ctx, point, 15, Color3.fromRGB(96, 90, 88), Color3.fromRGB(c[1], c[2], c[3]))
		local e = defis.briser(ctx, {
			modele = modele,
			piece = coeur,
			pv = 26 * force,
			duree = 110,
			fr = "Piocher",
			en = "Mine",
			objetFr = "Filon géant",
			objetEn = "Giant vein",
			distance = 20,
			force = function(j)
				return M.force(ctx, j)
			end,
			payer = function(j, part)
				local r = math.min(#minerais, j.donnees.fond + 1)
				local n = 3 + math.floor(part * 3)
				local place = math.min(n, math.max(0, M.capacite(ctx, j) - charge(j)))
				local cle, m = tostring(r), minerais[r]
				if place > 0 then
					j.donnees.sac[cle] = (j.donnees.sac[cle] or 0) + place
				end
				ctx.noter(
					j,
					`💎 Filon géant : {m.icone} {m.nom} +{place}`,
					`💎 Giant vein: {m.icone} {m.nomEn} +{place}`,
					"rare"
				)
				if place < n then -- sac plein : le reste est vendu sur place
					local gain = ctx.gagner(j, m.valeur * (n - place), "filon")
					ctx.noter(
						j,
						`🎒 Sac plein : le reste est vendu +{gain}`,
						`🎒 Backpack full: the rest is sold +{gain}`,
						"bien"
					)
				end
				j.change = true
			end,
		})
		evenements.annoncer(
			ctx,
			`💎 Filon géant : {lieu.nom} ! Piochez ensemble`,
			`💎 Giant vein: {lieu.nomEn}! Mine it together`,
			e.duree,
			point + Vector3.new(0, 18, 0)
		)
		return e
	end,
}

function M.renaitre(ctx, s) -- les pièces portées restent : ce sont des trophées
	s.donnees.sac, s.donnees.objets, s.donnees.fond, s.donnees.commande = {}, {}, 1, nil
	appliquer(ctx, s)
end

function M.fiche(ctx, s)
	local jeu, lignes = ctx.def.jeu, {}
	local c = s.donnees.commande
	if c then
		local qui, m, q = CLIENTS[c.qui] or CLIENTS[1], jeu.minerais[c.r], jeu.qualites[c.q]
		table.insert(lignes, {
			cle = "Commande",
			fr = `📋 {qui[1]} : {c.n} pièces, {m.nom} {m.icone}`,
			en = `📋 {qui[2]}: {c.n} {m.nomEn} {m.icone} items`,
			basFr = `Qualité {q.nom} ou mieux, payé ×{COMMANDE_FOIS} chez le marchand`,
			basEn = `{q.nomEn} quality or better, ×{COMMANDE_FOIS} pay at the merchant`,
			part = c.fait / c.n,
			boutonFr = if c.fait == 0 then "Autre" else nil,
			boutonEn = if c.fait == 0 then "Skip" else nil,
			action = if c.fait == 0 then "autre_commande" else nil,
		})
	else
		table.insert(lignes, {
			cle = "Commande",
			fr = "📋 Une commande arrive bientôt…",
			en = "📋 A new order is on its way…",
		})
	end
	local a = s.donnees.apprentis
	if a.n > 0 then
		local n = M.recolte(s)
		table.insert(lignes, {
			cle = "Recolte",
			fr = `⛏️ {a.n} apprenti(s)  ·  {n}/{RESERVE} minerais`,
			en = `⛏️ {a.n} apprentice(s)  ·  {n}/{RESERVE} ores`,
			basFr = "Ils travaillent aussi quand tu n'es pas là",
			basEn = "They keep working while you're away",
			part = n / RESERVE,
			boutonFr = if n > 0 then "Prendre" else nil,
			boutonEn = if n > 0 then "Collect" else nil,
			action = if n > 0 then "recolter" else nil,
		})
	end
	if M.APPRENTIS[a.n + 1] then
		table.insert(lignes, {
			cle = "Embaucher",
			fr = "⛏️ Embaucher un apprenti",
			en = "⛏️ Hire an apprentice",
			basFr = "Il pioche tout seul, même en ton absence",
			basEn = "Mines on their own, even while you're away",
			boutonFr = tostring(M.APPRENTIS[a.n + 1]),
			boutonEn = tostring(M.APPRENTIS[a.n + 1]),
			action = "apprenti",
		})
	end
	for k, e in M.EFFETS do
		local o = s.donnees.equipe[tostring(k)]
		local pc = math.floor(porte(s, k) * 100 + 0.5)
		local mieux = meilleure(s, k)
		table.insert(lignes, {
			cle = "Piece" .. k,
			fr = `{e.icone} {jeu.objets[k][1]}  ·  {e.fr} +{pc} %`,
			en = `{e.icone} {jeu.objets[k][2]}  ·  {e.en} +{pc}%`,
			basFr = if o
				then `{jeu.minerais[o.r].nom}, qualité {jeu.qualites[o.q].nom}`
				else "Rien : forge puis porte",
			basEn = if o then `{jeu.minerais[o.r].nomEn}, {jeu.qualites[o.q].nomEn}` else "Empty: forge, then equip",
			boutonFr = if mieux then "Porter" else nil,
			boutonEn = if mieux then "Equip" else nil,
			action = if mieux then "porter" else nil,
			argument = k,
		})
	end
	table.insert(
		lignes,
		ctx.Contenu.ligneChances(
			"🎲 Tes chances à la forge",
			"🎲 Your odds at the forge",
			jeu.qualites,
			M.chances(ctx, M.soin(ctx, s))
		)
	)
	return { lignes = lignes }
end

local function vendre(ctx, s)
	local livres = livrer(ctx, s)
	local total = 0
	for _, o in s.donnees.objets do
		total += M.valeur(ctx, o)
	end
	if total == 0 and livres > 0 then
		return
	elseif total == 0 then -- minerais bruts : moins intéressant que de forger, mais jamais bloqué
		for r, n in s.donnees.sac do
			total += ctx.def.jeu.minerais[tonumber(r)].valeur * n
		end
		if total == 0 then
			return ctx.noter(s, "Rien à vendre : va piocher !", "Nothing to sell: go mining!", "mal")
		end
		s.donnees.sac = {}
	end
	s.donnees.objets = {}
	local gain = ctx.gagner(s, total, "vente")
	ctx.signaler(s, "vente", 1)
	ctx.noter(s, `💰 Vendu pour {gain}`, `💰 Sold for {gain}`, "bien")
	s.change = true
end

function M.demarrer(ctx)
	M.filons = {}
	for r, minerai in ctx.def.jeu.minerais do
		local dossier = ctx.jeu["Filons" .. r]
		for _, modele in dossier:GetChildren() do
			local filon = {
				modele = modele,
				parent = dossier,
				piece = modele.PrimaryPart,
				rang = r,
				max = minerai.durete,
				pv = minerai.durete,
				mineurs = {},
			}
			table.insert(M.filons, filon)
			ctx.invite(modele.PrimaryPart, {
				fr = "Piocher",
				en = "Mine",
				objetFr = minerai.nom,
				objetEn = minerai.nomEn,
				duree = 0.35,
				distance = 11,
				outil = if M.PIOCHE[r] > 0 then "pioche" else nil,
				niveau = M.PIOCHE[r],
			}, function(s)
				piocher(ctx, s, filon)
			end)
		end
	end
	ctx.invite(
		ctx.jeu.Enclume,
		{ fr = "Forger (3 minerais)", en = "Forge (3 ores)", objetFr = "Enclume", objetEn = "Anvil", duree = 0.6 },
		function(s)
			forger(ctx, s)
		end
	)
	ctx.invite(
		ctx.jeu.Marchand,
		{ fr = "Tout vendre", en = "Sell all", objetFr = "Marchand", objetEn = "Merchant", duree = 0.4, distance = 14 },
		function(s)
			vendre(ctx, s)
		end
	)
end

function M.entrer(_, s)
	s.donnees.sac = s.donnees.sac or {}
	s.donnees.objets = s.donnees.objets or {}
	s.donnees.equipe = s.donnees.equipe or {}
	s.donnees.fond = s.donnees.fond or 1
	local a = s.donnees.apprentis or {}
	s.donnees.apprentis = {
		n = math.clamp(math.floor(tonumber(a.n) or 0), 0, #M.APPRENTIS),
		t = math.min(tonumber(a.t) or os.time(), os.time()),
	}
	s.attente = 20
end

local function trois(s)
	for _, n in s.donnees.sac do
		if n >= 3 then
			return true
		end
	end
	return false
end

-- La pioche tant qu'un minerai reste trop dur ; ensuite, le moins cher.
function M.conseil(ctx, s)
	local n = ctx.niveau(s, "pioche")
	return if n < M.PIOCHE[#M.PIOCHE] and n <= ctx.niveau(s, "sac") * 2 + 2 then "pioche" else nil
end

function M.objectif(ctx, s)
	if #s.donnees.objets > 0 and not trois(s) then
		return `Vends tes {#s.donnees.objets} pièce(s) au marchand 💰`,
			`Sell your {#s.donnees.objets} item(s) to the merchant 💰`
	elseif charge(s) >= M.capacite(ctx, s) or (trois(s) and #s.donnees.objets > 0) then
		return "Forge tes minerais à l'enclume 🔨", "Forge your ores at the anvil 🔨"
	end
	local meilleur = 1
	for r, m in ctx.def.jeu.minerais do -- filon conseillé : six coups de pioche au plus
		if m.durete / M.force(ctx, s) <= 6 and ctx.niveau(s, "pioche") >= M.PIOCHE[r] then
			meilleur = r
		end
	end
	local m = ctx.def.jeu.minerais[meilleur]
	return `Pioche : {m.nom} {m.icone}, à ta portée`, `Mine {m.nomEn} {m.icone}: you're strong enough`
end

function M.jauges(ctx, s)
	return { { icone = "🎒", valeur = charge(s), max = M.capacite(ctx, s) } }
end

function M.pas(ctx, dt)
	M.temps = (M.temps or 0) + dt
	if M.temps < 1 then
		return
	end
	M.temps = 0
	for _, s in ctx.sessions do -- repère vers l'étape suivante
		if s.pret then
			if not s.donnees.commande then
				s.attente -= 1
				if s.attente <= 0 then
					M.commander(ctx, s)
					ctx.noter(
						s,
						"📋 Nouvelle commande : regarde ton carnet 📖",
						"📋 New order: check your journal 📖"
					)
				end
			end
			if #s.donnees.objets > 0 and not trois(s) then
				ctx.repere(s, "but", ctx.jeu.Marchand.CFrame.Position + Vector3.new(0, 12, 0), "Marchand", "Merchant")
			elseif trois(s) and (#s.donnees.objets > 0 or charge(s) >= M.capacite(ctx, s)) then
				ctx.repere(s, "but", ctx.jeu.Enclume.CFrame.Position + Vector3.new(0, 18, 0), "Forge", "Forge")
			else
				ctx.repere(s, "but", nil)
			end
		end
	end
end

return M
