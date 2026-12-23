--[[
	Envie de revenir : accueil après une absence, gains doublés quand on est reposé, week-end doré,
	anniversaire de la première visite ; dans les paysages, éclats du jour et lanterne à rallumer.
	Rien ne punit une absence : tout ce qui est ici s'ajoute.
]]

local M = { pointsDuJour = {} }
local ctx = nil

local HEURE = 3600
M.ABSENCE = 4 * HEURE -- en dessous, on ne parle pas de retour
M.REPOS_MAX = 1800 -- secondes de gains doublés, au plus
M.WEEKEND = 1.25
M.PAR_JOUR = 5 -- éclats du jour
local AN = 365.25 * 86400

-- Gains doublés mérités par une absence : 75 secondes par heure, de cinq à trente minutes.
function M.repos(absence: number): number
	if absence < M.ABSENCE then
		return 0
	end
	return math.min(M.REPOS_MAX, math.floor(absence / HEURE * 75))
end

-- Du vendredi 17 h au dimanche 22 h, heure universelle. Le 1er janvier 1970 était un jeudi.
function M.estWeekend(t: number): boolean
	local jour, heure = (t // 86400 + 4) % 7, t % 86400 / HEURE -- 0 = dimanche
	return jour == 6 or (jour == 5 and heure >= 17) or (jour == 0 and heure < 22)
end

-- Années fêtées aujourd'hui (la semaine qui suit la date compte encore), ou nil.
function M.anniversaire(premier: number, t: number): number?
	local ans = math.floor((t - premier) / AN)
	return if ans >= 1 and (t - premier) - ans * AN < 7 * 86400 then ans else nil
end

function M.preparer(c)
	ctx = c
end

--------------------------------------------------------------------------------
-- Paysages : cinq éclats du jour, les mêmes pour tous, ailleurs chaque jour
--------------------------------------------------------------------------------

local jourDessine = nil

local function preparerJour()
	local jour = os.time() // 86400
	if jourDessine == jour or ctx.def.mode ~= "exploration" then
		return
	end
	jourDessine = jour
	local R, points, essai = ctx.R, {}, 0
	while #points < M.PAR_JOUR and essai < 3000 do
		essai += 1
		local x = (R.N.hasard(essai, jour % 9973, 81) - 0.5) * ctx.def.taille * 0.7
		local z = (R.N.hasard(essai, jour % 9973, 82) - 0.5) * ctx.def.taille * 0.7
		local loin = R.degagement(x, z)
		if loin > 3 and loin < 60 and R.pente(x, z) < 0.5 then
			local h, eau = R.hauteur(x, z), R.niveauEau(x, z)
			local libre = not eau or h > eau + 3
			for _, p in points do
				libre = libre and (p.X - x) ^ 2 + (p.Z - z) ^ 2 > 260 ^ 2
			end
			if libre then
				table.insert(points, Vector3.new(x, h + 3.4, z))
			end
		end
	end
	M.pointsDuJour = points
	for _, s in ctx.sessions do
		s.jourEnvoye = nil
	end
end

local function pris(s)
	local r = s.donnees.retour
	if r.jourEclats ~= jourDessine then
		r.jourEclats, r.eclats = jourDessine, {}
	end
	return r.eclats
end

local function ramasser(s)
	local racine = ctx.racine(s)
	if not racine then
		return
	end
	local mien, p = pris(s), racine.CFrame.Position
	for k, point in M.pointsDuJour do
		if not mien[tostring(k)] and (point - p).Magnitude < 9 then
			mien[tostring(k)] = true
			local n, total = ctx.compter(mien), #M.pointsDuJour
			local gain = ctx.gagner(s, ctx.echelle(s) * 0.3, "eclat_du_jour")
			ctx.envoyer(s, { type = "eclat_jour", k = k })
			ctx.noter(s, `🌟 Éclat du jour {n}/{total} +{gain}`, `🌟 Daily shard {n}/{total} +{gain}`, "bien")
			ctx.signaler(s, "eclatjour", 1)
			if n == total then
				local bonus = ctx.gagner(s, ctx.echelle(s) * 1.5, "eclats_du_jour")
				ctx.noter(
					s,
					`🌟 Les {total} éclats du jour ! +{bonus}. D'autres t'attendent demain`,
					`🌟 All {total} daily shards! +{bonus}. More tomorrow`,
					"rare"
				)
			end
			s.change = true
		end
	end
end

--------------------------------------------------------------------------------
-- Paysages : la nuit, une lanterne s'éteint près d'un lieu ; ceux qui le connaissent la rallument
--------------------------------------------------------------------------------

local lanterne = nil

local function eteindreLanterne()
	if lanterne then
		lanterne.piece:Destroy()
		lanterne = nil
		for _, s in ctx.sessions do
			ctx.repere(s, "lanterne", nil)
		end
	end
end

local function rallumer(s)
	local l = lanterne
	if l.allumee then
		return
	elseif not s.donnees.lieux[l.lieu.cle] then
		return ctx.noter(s, "Découvre d'abord ce lieu", "Discover this place first", "mal")
	end
	l.allumee = true
	l.invite.Enabled = false
	l.piece.Material, l.piece.Color = Enum.Material.Neon, Color3.fromRGB(255, 196, 110)
	l.lumiere.Enabled = true
	local gain = ctx.gagner(s, ctx.echelle(s) * 0.6, "lanterne")
	ctx.signaler(s, "lanterne", 1)
	ctx.noter(
		nil,
		`🏮 {s.joueur.DisplayName} a rallumé la lanterne : {l.lieu.nom}`,
		`🏮 {s.joueur.DisplayName} relit the lantern: {l.lieu.nomEn}`,
		"bien"
	)
	ctx.noter(s, `🏮 La nuit est plus douce, merci +{gain}`, `🏮 The night feels safer, thank you +{gain}`, "rare")
	for _, a in ctx.sessions do
		ctx.repere(a, "lanterne", nil)
	end
end

local function poserLanterne()
	local possibles = {}
	for _, l in ctx.def.lieux do
		if l.cle ~= "depart" then
			for _, s in ctx.sessions do
				if s.pret and s.donnees.lieux[l.cle] then
					table.insert(possibles, l)
					break
				end
			end
		end
	end
	if #possibles == 0 then
		return
	end
	local l = possibles[ctx.hasard:NextInteger(1, #possibles)]
	local arrivee = ctx.monde.Balises["Balise_" .. l.cle]:GetAttribute("Arrivee")
	local sol = ctx.R.hauteur(arrivee.X + 5, arrivee.Z)
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Size = "Lanterne", Enum.PartType.Ball, Vector3.new(2.4, 2.4, 2.4)
	p.CFrame = CFrame.new(arrivee.X + 5, math.max(sol, arrivee.Y - 3) + 4, arrivee.Z)
	p.Anchored, p.CanCollide, p.CanTouch = true, false, false
	p.Material, p.Color = Enum.Material.Glass, Color3.fromRGB(70, 66, 72)
	local lumiere = Instance.new("PointLight")
	lumiere.Range, lumiere.Brightness, lumiere.Color = 44, 2.2, Color3.fromRGB(255, 190, 110)
	lumiere.Enabled = false
	lumiere.Parent = p
	p.Parent = ctx.jeu
	lanterne = { piece = p, lieu = l, lumiere = lumiere }
	lanterne.invite = ctx.invite(p, {
		fr = "Rallumer",
		en = "Relight",
		objetFr = "Lanterne éteinte",
		objetEn = "Dark lantern",
		duree = 1,
		distance = 13,
	}, rallumer)
	M.lanterne = lanterne
	for _, s in ctx.sessions do
		if s.pret and s.donnees.lieux[l.cle] then
			ctx.noter(s, `🏮 Une lanterne s'est éteinte : {l.nom}`, `🏮 A lantern went out: {l.nomEn}`)
			ctx.repere(s, "lanterne", p.CFrame.Position + Vector3.new(0, 14, 0), "Lanterne éteinte", "Dark lantern")
		end
	end
end

local function veiller()
	if ctx.def.mode ~= "exploration" then
		return
	end
	local h = game:GetService("Lighting").ClockTime
	local nuit = h > 19 or h < 5
	if nuit and not M.nuitVue then
		M.nuitVue = true
		poserLanterne()
	elseif not nuit and M.nuitVue then
		M.nuitVue = false
		eteindreLanterne()
	end
end

--------------------------------------------------------------------------------
-- Accueil
--------------------------------------------------------------------------------

local function nombre(t, cle, defaut)
	local v = t[cle]
	if type(v) ~= "number" or v ~= v or v < 0 then
		t[cle] = defaut
	end
	return t[cle]
end

function M.entrer(_, s)
	local t = os.time()
	if type(s.donnees.retour) ~= "table" then
		s.donnees.retour = {}
	end
	local r = s.donnees.retour
	if type(r.eclats) ~= "table" then
		r.eclats = {}
	end
	-- une date dans le futur viendrait d'une sauvegarde abîmée
	local vu = math.min(t, nombre(r, "vu", t))
	nombre(r, "premier", t)
	nombre(r, "repos", 0)
	nombre(r, "fete", 0)
	local absence = t - vu
	local gagne = M.repos(absence)
	r.repos = math.min(M.REPOS_MAX, math.max(r.repos, gagne))
	r.vu = t
	s.absence = if absence >= M.ABSENCE then absence else nil
	s.bonus.forme = if r.repos > 0 then 2 else nil
	preparerJour()
end

-- Lignes de la fenêtre « Bon retour », de la plus utile à la moins utile.
local function accueil(s)
	local r = s.donnees.retour
	local lignes = {}
	local function ligne(fr, en)
		table.insert(lignes, { fr = fr, en = en })
	end
	if r.repos > 0 then
		local m = math.ceil(r.repos / 60)
		ligne(`😴 Bien reposé : gains doublés pendant {m} min`, `😴 Well rested: double earnings for {m} min`)
	end
	if ctx.bonus.weekend then
		ligne("✨ Week-end doré : gains +25 % pour tous", "✨ Golden weekend: +25% earnings for everyone")
	end
	if #M.pointsDuJour > 0 and ctx.compter(pris(s)) == 0 then
		ligne(
			`🌟 {#M.pointsDuJour} nouveaux éclats du jour sont apparus`,
			`🌟 {#M.pointsDuJour} new daily shards have appeared`
		)
	end
	if s.absence >= 20 * HEURE then
		ligne("📜 De nouvelles missions du jour t'attendent", "📜 New daily missions are waiting")
	end
	local fr, en = ctx.Mode.objectif(ctx, s)
	ligne(`👉 {fr}`, `👉 {en}`)
	ctx.envoyer(s, { type = "retour", nom = s.joueur.DisplayName, lignes = lignes })
end

local function feter(s)
	local r = s.donnees.retour
	local ans = M.anniversaire(r.premier, os.time())
	if not ans or r.fete >= ans then
		return
	end
	r.fete = ans
	local gain = ctx.gagner(s, ctx.echelle(s) * 6, "anniversaire")
	local mot, word = if ans > 1 then "ans" else "an", if ans > 1 then "years" else "year"
	ctx.noter(
		s,
		`🎂 {ans} {mot} que tu es venu ici pour la première fois ! +{gain}`,
		`🎂 {ans} {word} since your very first visit! +{gain}`,
		"rare"
	)
	local racine = ctx.racine(s)
	if racine then
		ctx.systemes.Ensemble.tirer(ctx, racine.CFrame.Position + racine.CFrame.LookVector * 12)
	end
end

function M.pas(_, dt)
	M.temps = (M.temps or 0) + dt
	for _, s in ctx.sessions do
		if s.pret and #M.pointsDuJour > 0 then
			ramasser(s)
		end
	end
	if M.temps < 1 then
		return
	end
	local passe = M.temps
	M.temps = 0
	preparerJour()
	veiller()
	local weekend = M.estWeekend(os.time())
	if weekend ~= (ctx.bonus.weekend ~= nil) then
		ctx.bonus.weekend = if weekend then M.WEEKEND else nil
		if weekend then
			ctx.noter(nil, "✨ Week-end doré : gains +25 %", "✨ Golden weekend: earnings +25%", "rare")
		end
		for _, s in ctx.sessions do
			s.change = true
		end
	end
	for _, s in ctx.sessions do
		if s.pret then
			local r = s.donnees.retour
			r.vu = os.time()
			if r.repos > 0 then
				local avant = math.ceil(r.repos / 60)
				r.repos = math.max(0, r.repos - passe)
				if r.repos <= 0 then
					s.bonus.forme = nil
					ctx.noter(s, "😴 Fin des gains doublés", "😴 Double earnings are over")
				end
				s.change = s.change or math.ceil(r.repos / 60) ~= avant
			end
			if s.ecranPret and ctx.racine(s) then
				if s.jourEnvoye ~= jourDessine and jourDessine then
					s.jourEnvoye = jourDessine
					ctx.envoyer(s, { type = "eclats_jour", points = M.pointsDuJour, pris = pris(s) })
				end
				if not s.accueilli then
					s.accueilli = true
					if s.absence then
						accueil(s)
					end
					feter(s)
				end
			end
		end
	end
end

-- Bonus en cours, montrés en tête des missions.
function M.etat(_, s, message)
	local liste = {}
	local repos = s.donnees.retour.repos
	if repos > 0 then
		local m = math.ceil(repos / 60)
		table.insert(liste, { fr = `😴 Reposé ×2 ({m} min)`, en = `😴 Rested ×2 ({m} min)` })
	end
	if ctx.bonus.weekend then
		table.insert(liste, { fr = "✨ Week-end +25 %", en = "✨ Weekend +25%" })
	end
	message.bonus = liste
	if #M.pointsDuJour > 0 then
		message.eclatsJour = { fait = ctx.compter(pris(s)), n = #M.pointsDuJour }
	end
end

return M
