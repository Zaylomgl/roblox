--[[ Courses chronométrées : une arche de départ près d'un lieu, des portes le long du sentier, trois médailles. ]]

local M = { liste = {} }
local MEDAILLES = { { "tempsOr", "🥇", 1 }, { "tempsArgent", "🥈", 0.6 }, { "tempsBronze", "🥉", 0.35 } }
local PORTEE = 20

function M.preparer(ctx)
	M.liste = ctx.Parcours.courses(ctx.R)
end

local function arreter(ctx, s, fr, en)
	if s.course then
		s.course = nil
		ctx.envoyer(s, { type = "course" })
		if fr then
			ctx.noter(s, fr, en, "mal")
		end
	end
end

-- `grande` : course de tout le serveur (voir Defis) ; elle reçoit l'arrivée à la place du record.
local function partir(ctx, s, course, grande)
	if s.course then
		arreter(ctx, s, "Course abandonnée", "Race abandoned")
		if not grande then
			return
		end
	end
	s.course = { course = course, porte = 1, debut = os.clock() + 3, grande = grande }
	local record = s.donnees.records[tostring(course.k)]
	ctx.envoyer(s, {
		type = "course",
		portes = course.portes,
		attente = 3,
		nomFr = `{course.de.nom} → {course.vers.nom}`,
		nomEn = `{course.de.nomEn} → {course.vers.nomEn}`,
		record = record,
		tempsOr = course.tempsOr,
		tempsArgent = course.tempsArgent,
		tempsBronze = course.tempsBronze,
	})
end

M.partir = partir

function M.demarrer(ctx)
	local arches = ctx.monde:FindFirstChild("Courses")
	for _, course in M.liste do
		local arche = arches and arches:FindFirstChild("Course" .. course.k)
		if arche then
			ctx.invite(arche.PrimaryPart, {
				fr = "Lancer la course",
				en = "Start the race",
				objetFr = `Vers : {course.vers.nom}`,
				objetEn = `To: {course.vers.nomEn}`,
				duree = 0.3,
				distance = 14,
			}, function(s)
				partir(ctx, s, course)
			end)
		end
	end
end

function M.entrer(_, s)
	s.donnees.records = s.donnees.records or {}
end

function M.finir(ctx, s, temps)
	local course, grande = s.course.course, s.course.grande
	arreter(ctx, s)
	if grande then
		return grande(s, temps)
	end
	local cle = tostring(course.k)
	local avant = s.donnees.records[cle]
	local medaille = nil
	for _, m in MEDAILLES do
		if temps <= course[m[1]] then
			medaille = m
			break
		end
	end
	ctx.signaler(s, "course", 1)
	if not avant or temps < avant then
		s.donnees.records[cle] = math.floor(temps * 100) / 100
		if medaille and medaille[1] == "tempsOr" and not (avant and avant <= course.tempsOr) then
			ctx.signaler(s, "or", 1)
		end
	end
	-- la même course refaite dans les cinq minutes rapporte moins : varier vaut mieux que répéter
	s.payees = s.payees or {}
	local recente = s.payees[cle] and os.clock() - s.payees[cle] < 300
	s.payees[cle] = os.clock()
	local gain = ctx.gagner(
		s,
		ctx.echelle(s) * (if medaille then medaille[3] else 0.15) * (if recente then 0.25 else 1),
		"course"
	)
	local texte = string.format("%.1f s", temps)
	local symbole = if medaille then medaille[2] else "🏁"
	ctx.noter(s, `{symbole} Arrivée en {texte} +{gain}`, `{symbole} Finished in {texte} +{gain}`, "rare")
	if avant and temps < avant then
		ctx.noter(s, "⚡ Nouveau record personnel !", "⚡ New personal best!", "rare")
	end
end

function M.pas(ctx)
	for _, s in ctx.sessions do
		local c = s.course
		if c then
			local temps = os.clock() - c.debut
			local porte = c.course.portes[c.porte]
			local racine = ctx.racine(s)
			if not ctx.vivant(s) or not racine then
				arreter(ctx, s, "Course abandonnée", "Race abandoned")
			elseif temps > c.course.tempsBronze * 1.8 then
				arreter(ctx, s, "Temps écoulé : retente ta chance !", "Time's up: try again!")
			elseif temps >= 0 then
				local p = racine.CFrame.Position
				if (p.X - porte.x) ^ 2 + (p.Z - porte.z) ^ 2 < PORTEE ^ 2 and math.abs(p.Y - porte.y) < 40 then
					c.porte += 1
					if c.porte > #c.course.portes then
						M.finir(ctx, s, temps)
					else
						ctx.envoyer(s, { type = "porte", k = c.porte })
					end
				end
			end
		end
	end
end

return M
