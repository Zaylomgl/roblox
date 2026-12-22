--[[
	Défis à plusieurs, joués comme des événements : un gros rocher à briser ensemble (météorite,
	filon géant de la mine, monstre marin de la pêche) et la grande course de tout le serveur.
]]

local M = {}

local CADENCE = 0.3 -- secondes entre deux coups d'un même joueur
local RASSEMBLEMENT, PORTEE_DEPART = 35, 45
local PRIX = { 1.5, 1.1, 0.8 }
local MEDAILLES = { "🥇", "🥈", "🥉" }

--[[
	Quelque chose à briser ensemble. options :
	  modele, piece    objet posé et partie qui porte le bouton
	  pv, duree        solidité et temps donné
	  fr, en, objetFr, objetEn, distance    bouton
	  force(s)         points retirés par coup (1 sinon)
	  peut(s)          faux : le coup est refusé (la fonction prévient elle-même)
	  regain           points repris chaque seconde
	  payer(s, part)   récompense ; `part` = part du travail de ce joueur, de 0 à 1
	  brise(point)     effet final
]]
function M.briser(ctx, options)
	local evenements = ctx.systemes.Evenements
	local e =
		{ duree = options.duree, pv = options.pv, max = options.pv, coups = {}, dernier = {}, piece = options.piece }
	local point = options.piece.CFrame.Position
	ctx.invite(options.piece, {
		fr = options.fr,
		en = options.en,
		objetFr = options.objetFr,
		objetEn = options.objetEn,
		duree = 0,
		distance = options.distance or 18,
	}, function(s)
		if e.fini or os.clock() - (e.dernier[s] or -1) < CADENCE or (options.peut and not options.peut(s)) then
			return
		end
		e.dernier[s] = os.clock()
		local f = math.min(e.pv, if options.force then options.force(s) else 1)
		e.pv -= f
		e.coups[s] = (e.coups[s] or 0) + f
		evenements.participer(ctx, s)
		ctx.envoyer(s, { type = "coup", point = point })
		if e.pv <= 0 then
			e.fini = true
			e.duree = 0
		end
		-- la moitié, puis le dernier quart : tout le monde l'entend
		local palier = if e.pv <= e.max * 0.25 then 2 elseif e.pv <= e.max * 0.5 then 1 else 0
		if palier > (e.palier or 0) and not e.fini then
			e.palier = palier
			local reste = math.ceil(e.pv / e.max * 100)
			for j in e.coups do
				ctx.noter(j, `💥 Il en reste {reste} % !`, `💥 {reste}% left!`, "bien")
			end
		end
	end)
	function e.pas(dt)
		if options.regain and not e.fini then
			e.pv = math.min(e.max, e.pv + options.regain * dt)
		end
	end
	function e.finir()
		options.modele:Destroy()
		if e.fini then
			ctx.systemes.Ensemble.tirer(ctx, point)
		end
		local total = 0
		for _, f in e.coups do
			total += f
		end
		for s, f in e.coups do
			if ctx.sessions[s.joueur] == s then
				if e.fini then
					options.payer(s, f / total)
				else
					ctx.noter(
						s,
						"Trop tard cette fois : viens à plusieurs !",
						"Too late this time: bring friends!",
						"mal"
					)
				end
			end
		end
	end
	return e
end

local function rocher(ctx, point, taille, couleur, lueur)
	local m = Instance.new("Model")
	m.Name = "Evenement"
	local function bloc(t, cf, c, materiau)
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Color, p.Material = t, cf, c, materiau
		p.Anchored, p.CanTouch = true, false
		p.Parent = m
		return p
	end
	local o = CFrame.new(point)
	local coeur = bloc(
		Vector3.new(taille, taille * 0.86, taille * 0.94),
		o * CFrame.new(0, taille * 0.28, 0) * CFrame.Angles(0.3, 0.5, 0.2),
		couleur,
		Enum.Material.Basalt
	)
	coeur.Name = "Coeur"
	for k = 0, 5 do
		local a = k * math.pi / 3
		bloc(
			Vector3.new(taille * 0.5, taille * (0.4 + (k % 3) * 0.1), taille * 0.46),
			o * CFrame.Angles(0, a, 0) * CFrame.new(0, taille * 0.14, taille * 0.5) * CFrame.Angles(0.5, k, 0.3),
			couleur:Lerp(Color3.new(0, 0, 0), (k % 2) * 0.16),
			Enum.Material.Basalt
		)
		local veine = bloc(
			Vector3.new(taille * 0.12, taille * 0.62, taille * 0.12),
			o * CFrame.Angles(0, a + 0.4, 0) * CFrame.new(0, taille * 0.42, taille * 0.44) * CFrame.Angles(0.5, 0, 0.4),
			lueur,
			Enum.Material.Neon
		)
		veine.CanCollide = false
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = lueur, 40, 2.4
	l.Parent = coeur
	m.PrimaryPart = coeur
	m.Parent = ctx.jeu
	return m, coeur
end

local function meteorite(ctx, s)
	local evenements = ctx.systemes.Evenements
	local point, lieu = evenements.place(ctx, s, 0.55, 1.1)
	if not point then
		return nil
	end
	local modele, coeur = rocher(ctx, point, 11, Color3.fromRGB(78, 70, 72), Color3.fromRGB(255, 140, 60))
	modele.Parent = nil -- il apparaît quand la boule de feu touche le sol
	for _, j in evenements.presents(ctx) do
		ctx.envoyer(j, { type = "meteore", point = point, duree = 2.2 })
	end
	local e = M.briser(ctx, {
		modele = modele,
		piece = coeur,
		pv = 14 + 10 * #evenements.presents(ctx),
		duree = 100,
		fr = "Frapper",
		en = "Hit",
		objetFr = "Météorite",
		objetEn = "Meteorite",
		payer = function(j, part)
			local gain = ctx.gagner(j, ctx.echelle(j) * (0.9 + 0.6 * part), "meteorite")
			ctx.noter(j, `☄️ Météorite brisée ! +{gain}`, `☄️ Meteorite broken! +{gain}`, "rare")
		end,
	})
	task.delay(2.2, function()
		if e.duree > 0 then
			modele.Parent = ctx.jeu
		end
	end)
	evenements.annoncer(
		ctx,
		`☄️ Météorite : {lieu.nom} ! Cassez-la ensemble`,
		`☄️ Meteorite: {lieu.nomEn}! Break it together`,
		e.duree,
		point + Vector3.new(0, 16, 0)
	)
	return e
end

-- Tout le monde se retrouve sous l'arche, puis part en même temps.
local function grandeCourse(ctx, s)
	local evenements, courses = ctx.systemes.Evenements, ctx.systemes.Courses
	local arches = ctx.monde:FindFirstChild("Courses")
	local course, arche, mieux = nil, nil, math.huge
	for _, c in courses.liste do
		local a = arches and arches:FindFirstChild("Course" .. c.k)
		local d = a and ctx.distance(s, a.PrimaryPart.CFrame.Position)
		if d and d < mieux then
			course, arche, mieux = c, a, d
		end
	end
	if not course then
		return nil
	end
	local depart = arche.PrimaryPart.CFrame.Position
	local e = { duree = RASSEMBLEMENT, arrives = {}, partants = {}, course = course }
	evenements.annoncer(
		ctx,
		`🏁 Grande course ! Rejoins l'arche : {course.de.nom}`,
		`🏁 Big race! Meet at the arch: {course.de.nomEn}`,
		RASSEMBLEMENT,
		depart + Vector3.new(0, 14, 0)
	)
	local function arrivee(j, temps)
		table.insert(e.arrives, j)
		local k = #e.arrives
		local gain = ctx.gagner(j, ctx.echelle(j) * (PRIX[k] or 0.5), "grande_course")
		local texte = string.format("%.1f s", temps)
		ctx.signaler(j, "course", 1)
		ctx.noter(
			nil,
			`{MEDAILLES[k] or "🏁"} {j.joueur.DisplayName} : place {k} en {texte}`,
			`{MEDAILLES[k] or "🏁"} {j.joueur.DisplayName}: rank {k} in {texte}`,
			"rare"
		)
		ctx.noter(j, `🏁 Grande course +{gain}`, `🏁 Big race +{gain}`, "rare")
	end
	local function partir()
		for _, j in evenements.presents(ctx) do
			local occupe = ctx.Mode.aPied and ctx.Mode.aPied(j)
			if ctx.distance(j, depart) < PORTEE_DEPART and not occupe then
				e.partants[j] = true
				evenements.participer(ctx, j)
				courses.partir(ctx, j, course, arrivee)
			end
		end
		if next(e.partants) == nil then
			e.duree = 0
			return
		end
		e.duree = course.tempsBronze * 1.8 + 4
		evenements.annoncer(
			ctx,
			`🏁 C'est parti ! Vers : {course.vers.nom}`,
			`🏁 Go! To: {course.vers.nomEn}`,
			e.duree,
			nil
		)
	end
	function e.pas()
		if not e.parti then
			if e.duree <= 0 then
				e.parti = true
				partir()
			end
			return
		end
		for j in e.partants do -- fini, abandonné ou déconnecté
			if ctx.sessions[j.joueur] ~= j or not j.course or j.course.grande ~= arrivee then
				e.partants[j] = nil
			end
		end
		if next(e.partants) == nil then
			e.duree = 0
		end
	end
	function e.finir() end
	return e
end

function M.preparer(ctx)
	local evenements = ctx.systemes.Evenements
	evenements.ajouter("meteorite", meteorite)
	if #ctx.Parcours.courses(ctx.R) > 0 then
		evenements.ajouter("course", grandeCourse)
	end
	for genre, f in ctx.Mode.evenements or {} do -- propres à un jeu : filon géant, monstre marin…
		evenements.ajouter(genre, f)
	end
end

M.rocher = rocher

return M
