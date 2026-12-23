--[[
	Carnet d'aventure (serveur) : premiers pas, missions du jour, succès, niveau, titres, cadeaux
	de présence et réglages. Tout repose sur des compteurs de « faits » signalés par le jeu.
]]

local M = {}
local Contenu, ctx

M.CADEAUX = { 5, 15, 30, 60 } -- minutes de présence dans la journée
local PALIERS = { "🥉", "🥈", "🥇" }

local function jour()
	return os.time() // 86400
end

local function possible(fait)
	local def = ctx.def
	if fait == "eclat" then
		return (def.reliques or 0) > 0
	elseif fait == "course" or fait == "or" then
		return ctx.systemes.Courses == nil or #ctx.systemes.Courses.liste > 0
	end
	return true
end

function M.preparer(c)
	ctx = c
	Contenu = c.Contenu
end

function M.demarrer()
	M.guide = Contenu.guide(ctx.def.mode)
	M.succes = Contenu.succes(ctx.def.mode, possible)
end

local function missions(s)
	local a = s.donnees.aventure
	if a.jour ~= jour() then
		a.jour, a.fait, a.pris, a.temps, a.cadeau = jour(), {}, {}, 0, 0
		s.missions = nil
	end
	if not s.missions then
		s.missions = Contenu.missions(ctx.def.mode, a.jour, possible)
	end
	return s.missions
end

-- Semaine du lundi au dimanche : le 1er janvier 1970 était un jeudi.
local function semaine(s)
	local a, n = s.donnees.aventure, (os.time() // 86400 + 3) // 7
	if type(a.semaine) ~= "table" or a.semaine.n ~= n then
		a.semaine = { n = n, fait = 0, pris = false }
		s.semaine = nil
	end
	s.semaine = s.semaine or Contenu.semaine(ctx.def.mode, n, possible)
	return s.semaine, a.semaine
end

local function defaut(t, cle, valeur)
	if type(t[cle]) ~= type(valeur) then
		t[cle] = valeur
	end
end

function M.entrer(_, s)
	local d = s.donnees
	defaut(d, "compte", {})
	defaut(d, "aventure", {})
	defaut(d, "reglages", {})
	local a = d.aventure
	defaut(a, "xp", 0)
	defaut(a, "guide", 1)
	defaut(a, "paliers", {})
	defaut(a, "fait", {})
	defaut(a, "pris", {})
	defaut(a, "temps", 0)
	defaut(a, "cadeau", 0)
	-- joueurs d'avant le carnet : leurs découvertes comptent
	d.compte.lieu = math.max(d.compte.lieu or 0, ctx.compter(d.lieux))
	d.compte.eclat = math.max(d.compte.eclat or 0, ctx.compter(d.eclats))
	s.niveau = Contenu.niveau(a.xp)
	missions(s)
	s.carnet = true
end

-- Titre au-dessus de la tête.
function M.apparu(_, s, perso)
	local ancien = perso:FindFirstChild("Titre")
	if ancien then
		ancien:Destroy()
	end
	local titre = Contenu.TITRES[s.donnees.aventure.titre or 0]
	if not titre or titre.niveau > s.niveau then
		titre = Contenu.TITRES[1]
		for _, t in Contenu.TITRES do
			titre = if t.niveau <= s.niveau then t else titre
		end
	end
	local g = Instance.new("BillboardGui")
	g.Name = "Titre"
	g.Size, g.StudsOffset, g.MaxDistance = UDim2.fromScale(6, 0.8), Vector3.new(0, 3.7, 0), 70
	g.PlayerToHideFrom = s.joueur -- les autres le voient ; chez lui, il se mêlait aux messages
	g.Adornee = perso:FindFirstChild("Head") or perso:FindFirstChild("HumanoidRootPart")
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
	t.Font, t.TextStrokeTransparency = Enum.Font.FredokaOne, 0.4
	t.Text = `{if s.achats.soutien then "💛 " else ""}⭐{s.niveau} {titre.en}`
	t.TextColor3 = Color3.fromRGB(titre.couleur[1], titre.couleur[2], titre.couleur[3])
	t.Parent = g
	g.Parent = perso
end

local function experience(s, montant)
	local a = s.donnees.aventure
	a.xp += montant
	local n = Contenu.niveau(a.xp)
	if n > s.niveau then
		s.niveau = n
		local gain = ctx.gagner(s, ctx.echelle(s) * 0.4, "niveau")
		ctx.noter(s, `⭐ Niveau {n} ! +{gain}`, `⭐ Level {n}! +{gain}`, "rare")
		for _, t in Contenu.TITRES do
			if t.niveau == n then
				ctx.noter(s, `🎖️ Nouveau titre : {t.fr}`, `🎖️ New title: {t.en}`, "rare")
			end
		end
		if s.joueur.Character then
			M.apparu(ctx, s, s.joueur.Character)
		end
		ctx.systemes.Ensemble.confettis(ctx, s)
	end
end

-- Une fois les premiers pas finis : le but le plus proche d'être atteint, missions puis succès.
local function prochainBut(s)
	local d, a = s.donnees, s.donnees.aventure
	local mieux, but = -1, nil
	local function proposer(icone, fr, en, fait, n, poids)
		local part = fait / n
		if part < 1 and part * poids > mieux then
			mieux = part * poids
			but = { fr = `{icone} {fr}`, en = `{icone} {en}`, fait = math.floor(fait), but = n, suite = true }
		end
	end
	for k, m in missions(s) do
		proposer("📜", m.fr, m.en, a.fait[tostring(k)] or 0, m.n, 1.6)
	end
	for _, su in M.succes do
		local n = su.paliers[(a.paliers[su.cle] or 0) + 1]
		if n then
			proposer("🏆", string.format(su.detailFr, n), string.format(su.detailEn, n), d.compte[su.fait] or 0, n, 1)
		end
	end
	return but
end

function M.evenement(_, s, fait, n)
	local d = s.donnees
	local a = d.aventure
	d.compte[fait] = (d.compte[fait] or 0) + n
	local total = d.compte[fait]
	s.carnet = true
	-- premiers pas
	local etape = M.guide[a.guide]
	while etape and (d.compte[etape.fait] or 0) >= etape.n do
		a.guide += 1
		local gain = ctx.gagner(s, ctx.echelle(s) * 0.5, "premiers_pas")
		ctx.noter(
			s,
			`✅ Étape {a.guide - 1}/{#M.guide} réussie +{gain}`,
			`✅ Step {a.guide - 1}/{#M.guide} done +{gain}`,
			"bien"
		)
		ctx.systemes.Mesures.guide(ctx, s, a.guide - 1, etape.en)
		etape = M.guide[a.guide]
		if not etape then
			ctx.noter(
				s,
				"🎓 Tu connais les bases. Le monde est à toi !",
				"🎓 You know the basics. The world is yours!",
				"rare"
			)
		end
	end
	-- missions du jour
	for k, m in missions(s) do
		local cle = tostring(k)
		if m.fait == fait then
			local avant = a.fait[cle] or 0
			a.fait[cle] = math.min(m.n, avant + n)
			if avant < m.n and a.fait[cle] >= m.n then
				ctx.noter(
					s,
					`📜 Mission finie : {m.fr}. Ouvre ton carnet !`,
					`📜 Mission done: {m.en}. Open your journal!`,
					"rare"
				)
			end
		end
	end
	local grande, suivi = semaine(s)
	if grande.fait == fait then
		local avant = tonumber(suivi.fait) or 0
		suivi.fait = math.min(grande.n, avant + n)
		if avant < grande.n and suivi.fait >= grande.n then
			ctx.noter(
				s,
				"🗓️ Mission de la semaine finie ! Ouvre ton carnet",
				"🗓️ Weekly mission done! Open your journal",
				"rare"
			)
		end
	end
	-- succès
	for _, su in M.succes do
		if su.fait == fait then
			local p = a.paliers[su.cle] or 0
			while su.paliers[p + 1] and total >= su.paliers[p + 1] do
				p += 1
				a.paliers[su.cle] = p
				local gain = ctx.gagner(s, ctx.echelle(s) * 0.4 * p, "succes")
				ctx.noter(
					s,
					`{PALIERS[p]} Succès : {su.fr} +{gain}`,
					`{PALIERS[p]} Achievement: {su.en} +{gain}`,
					"rare"
				)
				experience(s, 40 * p)
			end
		end
	end
	local xp = Contenu.XP[fait]
	if xp then
		experience(s, xp * n)
	end
end

local REGLAGES = {
	sons = "boolean",
	meteo = "boolean",
	finesse = "number",
	grand = "boolean",
	mouvement = "boolean",
	auto = "boolean",
	sentier = "boolean",
	vibrer = "boolean",
}

function M.action(_, s, action, argument)
	local a = s.donnees.aventure
	if action == "mission" then
		local k = tonumber(argument)
		local m = k and missions(s)[k]
		local cle = tostring(k)
		if m and not a.pris[cle] and (a.fait[cle] or 0) >= m.n then
			a.pris[cle] = true
			local gain = ctx.gagner(s, ctx.echelle(s) * 0.8, "mission_du_jour")
			ctx.noter(s, `🎁 Mission récompensée +{gain}`, `🎁 Mission reward +{gain}`, "rare")
			ctx.signaler(s, "missions", 1)
			experience(s, Contenu.XP.mission)
			if ctx.compter(a.pris) == 3 then
				local bonus = ctx.gagner(s, ctx.echelle(s) * 1.5, "trois_missions")
				ctx.noter(
					s,
					`🏅 Trois missions finies : bonus +{bonus}`,
					`🏅 All three missions: bonus +{bonus}`,
					"rare"
				)
			end
			s.carnet = true
		end
	elseif action == "semaine" then
		local grande, suivi = semaine(s)
		if suivi.pris ~= true and suivi.fait >= grande.n then
			suivi.pris = true
			local gain = ctx.gagner(s, ctx.echelle(s) * 5, "mission_de_la_semaine")
			ctx.noter(s, `🗓️ Mission de la semaine +{gain}`, `🗓️ Weekly mission +{gain}`, "rare")
			ctx.signaler(s, "missions", 1)
			experience(s, Contenu.XP.mission * 5)
			s.carnet = true
		end
	elseif action == "cadeau" then
		missions(s) -- remet le compteur à zéro si le jour a changé
		local minutes = M.CADEAUX[a.cadeau + 1]
		if minutes and a.temps >= minutes * 60 then
			a.cadeau += 1
			local gain = ctx.gagner(s, ctx.echelle(s) * (0.2 + 0.25 * a.cadeau), "presence")
			ctx.noter(s, `🎁 Cadeau de {minutes} min +{gain}`, `🎁 {minutes} min gift +{gain}`, "rare")
			s.carnet = true
		end
	elseif action == "titre" then
		local t = type(argument) == "number" and Contenu.TITRES[argument]
		if t and t.niveau <= s.niveau then
			a.titre = argument
			if s.joueur.Character then
				M.apparu(ctx, s, s.joueur.Character)
			end
			s.carnet = true
		end
	elseif action == "reglage" then
		if type(argument) == "table" and REGLAGES[argument.cle] == type(argument.valeur) then
			local v = argument.valeur
			if argument.cle == "finesse" then
				v = if v == v then math.clamp(math.floor(v), 1, 3) else 2
			end
			s.donnees.reglages[argument.cle] = v
		end
	else
		return false
	end
	return true
end

local function statistiques(s)
	local d = s.donnees
	local r = {
		{
			icone = "⏱️",
			fr = "Temps de jeu",
			en = "Play time",
			texte = `{math.floor((d.compte.seconde or 0) / 60)} min`,
		},
	}
	for _, x in Contenu.STATS do
		local n = d.compte[x[1]]
		if n and n >= 1 then
			table.insert(r, { icone = x[2], fr = x[3], en = x[4], texte = tostring(math.floor(n)) })
		end
	end
	return r
end

local function envoyer(s)
	local d = s.donnees
	local a = d.aventure
	local liste, succes, titres = {}, {}, {}
	for k, m in missions(s) do
		liste[k] =
			{ fr = m.fr, en = m.en, n = m.n, fait = a.fait[tostring(k)] or 0, pris = a.pris[tostring(k)] == true }
	end
	for k, su in M.succes do
		local p = a.paliers[su.cle] or 0
		local but = su.paliers[math.min(p + 1, #su.paliers)]
		succes[k] = {
			fr = su.fr,
			en = su.en,
			palier = p,
			max = #su.paliers,
			detailFr = string.format(su.detailFr, but),
			detailEn = string.format(su.detailEn, but),
			fait = math.min(but, math.floor(d.compte[su.fait] or 0)),
			n = but,
		}
	end
	for k, t in Contenu.TITRES do
		titres[k] = { fr = t.fr, en = t.en, niveau = t.niveau, porte = a.titre == k }
	end
	local etape = M.guide[a.guide]
	local grande, suivi = semaine(s)
	ctx.envoyer(s, {
		type = "carnet",
		niveau = s.niveau,
		xp = a.xp - Contenu.seuil(s.niveau),
		xpMax = Contenu.seuil(s.niveau + 1) - Contenu.seuil(s.niveau),
		guide = etape and {
			k = a.guide,
			n = #M.guide,
			fr = etape.fr,
			en = etape.en,
			fait = math.min(etape.n, math.floor(d.compte[etape.fait] or 0)),
			but = etape.n,
		} or prochainBut(s),
		missions = liste,
		semaine = { fr = grande.fr, en = grande.en, n = grande.n, fait = suivi.fait, pris = suivi.pris == true },
		succes = succes,
		titres = titres,
		cadeaux = M.CADEAUX,
		cadeau = a.cadeau,
		temps = math.floor(a.temps),
		reglages = d.reglages,
		stats = statistiques(s),
	})
end

function M.pas(_, dt)
	M.temps = (M.temps or 0) + dt
	if M.temps < 1 then
		return
	end
	local passe = M.temps
	M.temps = 0
	for _, s in ctx.sessions do
		if s.pret then
			local a = s.donnees.aventure
			missions(s)
			local avant = a.temps
			a.temps += passe
			s.donnees.compte.seconde = (s.donnees.compte.seconde or 0) + passe
			local prochain = M.CADEAUX[a.cadeau + 1]
			if prochain and avant < prochain * 60 and a.temps >= prochain * 60 then
				ctx.noter(
					s,
					"🎁 Un cadeau t'attend dans ton carnet",
					"🎁 A gift is waiting in your journal",
					"rare"
				)
				s.carnet = true
			end
			-- distance parcourue, à pied ou en selle ; un voyage instantané ne compte pas
			local racine = ctx.racine(s)
			if racine then
				local p = racine.CFrame.Position
				local d = if s.derniere then Vector3.new(p.X - s.derniere.X, 0, p.Z - s.derniere.Z).Magnitude else 0
				s.derniere = p
				if d > 2 and d < 130 * passe then
					ctx.signaler(s, "marche", math.floor(d))
					if s.monture then
						ctx.signaler(s, "galop", math.floor(d))
					end
				end
				if s.aile then
					ctx.signaler(s, "vol", 1)
				end
			end
			if s.carnet and s.ecranPret then
				s.carnet = false
				envoyer(s)
			end
		end
	end
end

return M
