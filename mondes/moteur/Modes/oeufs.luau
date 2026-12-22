--[[
	Mode « Vole un œuf » : prendre un œuf dans un nid, rentrer avant la gardienne, faire
	éclore. Chaque dinosaure rapporte de l'argent chaque seconde, même un peu hors ligne.
	Les nids lointains valent plus, mais il faut courir plus vite : c'est la progression.
]]

local M = { pasVitesse = 2.4, gainLieu = 15, sansCourse = true }

local TERRITOIRE = 150 -- la gardienne abandonne au-delà de cette distance de son nid
local REVEIL = 1.3 -- secondes avant qu'elle ne parte
local PRISE = 9
local CHARGE = 0.92 -- un œuf ralentit un peu
local PLACES = 8
local REPOUSSE = 14
local DORE = 210 -- secondes entre deux œufs dorés
local ABSENCE_MAX = 2 * 3600

M.TERRITOIRE, M.REVEIL, M.CHARGE = TERRITOIRE, REVEIL, CHARGE

M.ameliorations = {
	{
		cle = "vitesse",
		icone = "👟",
		nom = "Vitesse",
		nomEn = "Speed",
		max = 18,
		base = 30,
		facteur = 2.3,
		effet = function(n)
			return `Vitesse {math.floor(18 + n * 2.4)}`, `Speed {math.floor(18 + n * 2.4)}`
		end,
	},
	{
		cle = "nourriture",
		icone = "🍖",
		nom = "Nourriture",
		nomEn = "Dino Food",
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

function M.revenu(ctx, s)
	local total, maintenant = 0, os.time()
	for _, d in s.donnees.dinos do
		if d.f <= maintenant then
			total += rangs(ctx)[d.r].revenu * (if d.d then 3 else 1)
		end
	end
	return total * (1 + 0.2 * ctx.niveau(s, "nourriture"))
end

function M.aPied(s)
	return s.porte ~= nil
end

-- Affiche les œufs et les dinosaures d'un joueur sur ses socles.
local function dessiner(ctx, s)
	for _, m in s.modeles do
		m:Destroy()
	end
	table.clear(s.modeles)
	local maintenant = os.time()
	for k, d in s.donnees.dinos do
		local socle = s.enclos["Socle" .. k]
		local eclos = d.f <= maintenant
		local copie = ctx.montures[(if eclos then "petit" else "oeuf") .. d.r]:Clone()
		copie.PrimaryPart.Anchored = true
		if d.d then
			for _, p in copie:GetDescendants() do
				if p:IsA("BasePart") then
					p.Color, p.Reflectance = Color3.fromRGB(255, 205, 70), 0.25
				end
			end
		end
		local base = CFrame.new(socle.CFrame.Position + Vector3.new(0, 0.4, 0)) * s.enclos:GetPivot().Rotation
		copie.PrimaryPart.CFrame = base * copie.PrimaryPart.CFrame
		copie.Parent = s.enclos
		table.insert(s.modeles, copie)
	end
end

function M.demarrer(ctx)
	for k = 1, 8 do
		libres[k] = ctx.jeu.Enclos["Enclos" .. k]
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
	s.modeles = {}
	s.donnees.dinos = s.donnees.dinos or {}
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
			`💤 Tes dinos ont gagné {gain} pendant ton absence`,
			`💤 Your dinos earned {gain} while you were away`,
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
	for _, t in s.enclos.Enseigne:GetDescendants() do
		if t.Name == "Nom" then
			t.Text = "…"
		end
	end
	libres[s.numero] = s.enclos
end

function M.apparition(_, s)
	local porte = s.enclos:GetAttribute("Porte")
	return CFrame.new(porte + Vector3.new(0, 4, 0)) * s.enclos:GetPivot().Rotation
end

local function lacher(ctx, s)
	if s.porte then
		if s.porte.modele then
			s.porte.modele:Destroy()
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
			oeuf.piece.Color = oeuf.couleur
		end
		oeuf.modele.Parent = oeuf.parent
	end)
	s.porte = {
		rang = nid.rang,
		dore = dore,
		nid = nid,
		reveil = REVEIL,
		modele = ctx.accrocher(s, "oeuf" .. nid.rang, CFrame.new(0, 2.6, 0)),
	}
	s.facteur = CHARGE
	ctx.ajusterVitesse(s)
	ctx.repere(s, "maison", s.enclos:GetAttribute("Porte") + Vector3.new(0, 14, 0), "Ton enclos", "Your pen")
	ctx.noter(s, "🥚 COURS ! La mère arrive !", "🥚 RUN! Mother is coming!", "mal")
	s.change = true
end

local function deposer(ctx, s)
	local r, dore = s.porte.rang, s.porte.dore
	local rang = rangs(ctx)[r]
	lacher(ctx, s)
	local dinos = s.donnees.dinos
	local duree = math.ceil(rang.eclosion * (1 - 0.1 * ctx.niveau(s, "couveuse")))
	local nouveau = { r = r, f = os.time() + duree, d = dore or nil }
	local function valeur(d)
		return rangs(ctx)[d.r].revenu * (if d.d then 3 else 1)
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
			return ctx.noter(
				s,
				`Enclos plein de meilleurs dinos : œuf vendu +{gain}`,
				`Pen full of better dinos: egg sold +{gain}`,
				"bien"
			)
		end
		ctx.gagner(s, valeur(dinos[faible]) * 25, "dino_vendu")
		dinos[faible] = nouveau
	end
	s.enEclosion = true
	dessiner(ctx, s)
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
	s.change = true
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
	if n < 3 then
		return `+{r} par seconde. Vole d'autres œufs !`, `+{r} per second. Steal more eggs!`
	end
	return `+{r} par seconde. Améliore ta vitesse et vise un nid plus loin`,
		`+{r} per second. Upgrade speed and try a farther nest`
end

function M.jauges(_, s)
	return { { icone = "🦖", valeur = #s.donnees.dinos, max = PLACES } }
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
	local pas = math.min(vers.Magnitude, rangs(ctx)[nid.rang].vitesse * (if cible then 1 else 0.7) * dt)
	local p = ici + vers.Unit * pas
	local y = ctx.R.hauteur(p.X, p.Z) + nid.haut
	nid.gardienne.CFrame = CFrame.lookAt(Vector3.new(p.X, y, p.Z), Vector3.new(but.X, y, but.Z))
	if cible and vers.Magnitude - pas < PRISE + nid.rang then
		lacher(ctx, cible)
		ctx.placer(cible, cible.enclos:GetAttribute("Porte") + Vector3.new(0, 4, 0))
		ctx.noter(
			cible,
			"Attrapé ! L'œuf est perdu. Améliore ta vitesse 👟",
			"Caught! You lost the egg. Upgrade your speed 👟",
			"mal"
		)
	end
end

function M.pas(ctx, dt)
	for _, nid in nids do
		garder(ctx, nid, dt)
	end
	M.prochainDore -= dt
	if M.prochainDore <= 0 then
		M.prochainDore = DORE
		local nid = nids[ctx.hasard:NextInteger(1, #nids)]
		local oeuf = nid.oeufs[ctx.hasard:NextInteger(1, 3)]
		if not nid.dore and not oeuf.pris then
			nid.dore = oeuf
			oeuf.couleur = oeuf.piece.Color
			oeuf.piece.Color = Color3.fromRGB(255, 205, 70)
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
