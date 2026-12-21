--[[
	Mode « Mine et forge » : piocher, forger trois minerais en une pièce de qualité tirée au
	sort, vendre, améliorer, descendre. Plusieurs joueurs sur le même filon sont tous payés.
]]

local M = { gainLieu = 12 }

local REPOUSSE = 7
local OBJETS_MAX = 40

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
		effet = function(n)
			return `{12 + n * 5} minerais`, `{12 + n * 5} ores`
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

function M.force(ctx, s)
	return 1.45 ^ ctx.niveau(s, "pioche")
end

function M.capacite(ctx, s)
	return 12 + 5 * ctx.niveau(s, "sac")
end

local function charge(s)
	local n = 0
	for _, v in s.donnees.sac do
		n += v
	end
	return n
end

-- Tirage de la qualité. `v` entre 0 et 1 ; la chance rapproche des pièces rares.
function M.qualite(ctx, niveau, v)
	local total, poids = 0, {}
	for k, q in ctx.def.jeu.qualites do
		poids[k] = q.chance * (if k == 1 then 1 else 1 + 0.15 * niveau)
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

local function piocher(ctx, s, filon)
	if filon.vide then
		return
	end
	if charge(s) >= M.capacite(ctx, s) then
		return ctx.noter(s, "🎒 Sac plein ! Va à la forge", "🎒 Backpack full! Go to the forge", "mal")
	end
	filon.pv -= M.force(ctx, s)
	filon.mineurs[s] = os.clock()
	ctx.envoyer(s, { type = "coup", point = filon.piece.CFrame.Position, part = math.max(0, filon.pv / filon.max) })
	if filon.pv > 0 then
		return
	end
	local minerai = ctx.def.jeu.minerais[filon.rang]
	for t, quand in filon.mineurs do
		if ctx.sessions[t.joueur] == t and os.clock() - quand < 12 and charge(t) < M.capacite(ctx, t) then
			local n = if ctx.hasard:NextNumber() < 0.15 and charge(t) + 2 <= M.capacite(ctx, t) then 2 else 1
			local cle = tostring(filon.rang)
			t.donnees.sac[cle] = (t.donnees.sac[cle] or 0) + n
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
	local q = M.qualite(ctx, ctx.niveau(s, "forge"), ctx.hasard:NextNumber())
	local o = ctx.hasard:NextInteger(1, #ctx.def.jeu.objets)
	table.insert(s.donnees.objets, { r = rang, q = q, o = o })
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

local function vendre(ctx, s)
	local total = 0
	for _, o in s.donnees.objets do
		total += M.valeur(ctx, o)
	end
	if total == 0 then -- minerais bruts : moins intéressant que de forger, mais jamais bloqué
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
	ctx.noter(s, `🪙 Vendu pour {gain}`, `🪙 Sold for {gain}`, "bien")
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
end

local function trois(s)
	for _, n in s.donnees.sac do
		if n >= 3 then
			return true
		end
	end
	return false
end

function M.objectif(ctx, s)
	if #s.donnees.objets > 0 and not trois(s) then
		return `Vends tes {#s.donnees.objets} pièce(s) au marchand 🪙`,
			`Sell your {#s.donnees.objets} item(s) to the merchant 🪙`
	elseif charge(s) >= M.capacite(ctx, s) or (trois(s) and #s.donnees.objets > 0) then
		return "Forge tes minerais à l'enclume 🔨", "Forge your ores at the anvil 🔨"
	end
	local meilleur = 1
	for r, m in ctx.def.jeu.minerais do -- filon conseillé : six coups de pioche au plus
		if m.durete / M.force(ctx, s) <= 6 then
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
