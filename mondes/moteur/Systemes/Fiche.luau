--[[
	Onglet « Mon jeu » du carnet : chaque mode décrit ses lignes (Mode.fiche), l'écran les affiche.
	S'y ajoute la renaissance : repartir de zéro contre un bonus de gains définitif.
	Ligne : { cle, fr, en, basFr, basEn, part, boutonFr, boutonEn, action, argument, confirmer }.
]]

local M = { BONUS = 0.5, HAUSSE = 3, MAX = 20 }

function M.solde(s)
	local stats = s.joueur:FindFirstChild("leaderstats")
	local v = stats and stats:GetChildren()[1]
	return if v and type(v.Value) == "number" then v.Value else 0
end

function M.prix(ctx, s)
	return math.floor((ctx.Mode.renaissance or 0) * M.HAUSSE ^ (s.donnees.renaissances or 0))
end

local function appliquer(s)
	local n = s.donnees.renaissances or 0
	s.bonus.renaissance = if n > 0 then 1 + M.BONUS * n else nil
end

function M.entrer(_, s)
	local n = s.donnees.renaissances
	s.donnees.renaissances = if type(n) == "number" and n >= 0 then math.min(M.MAX, math.floor(n)) else 0
	appliquer(s)
end

function M.action(ctx, s, action)
	if action ~= "renaissance" then
		return false
	end
	local d = s.donnees
	if not ctx.Mode.renaissance or d.renaissances >= M.MAX then
		return true
	elseif ctx.Mode.aPied and ctx.Mode.aPied(s) then
		ctx.noter(s, "Finis d'abord ce que tu fais", "Finish what you're doing first", "mal")
		return true
	end
	local prix = M.prix(ctx, s)
	local solde = M.solde(s)
	if solde < prix or not ctx.API.depenserMonnaie(s.joueur, solde, "renaissance") then
		ctx.noter(s, `Il te faut {prix} pour renaître`, `You need {prix} to be reborn`, "mal")
		return true
	end
	ctx.descendre(s)
	d.renaissances += 1
	d.niveaux = {}
	appliquer(s)
	if ctx.Mode.renaitre then
		ctx.Mode.renaitre(ctx, s)
	end
	ctx.ajusterVitesse(s)
	ctx.systemes.Ensemble.confettis(ctx, s)
	ctx.signaler(s, "renaissance", 1)
	local pc = d.renaissances * M.BONUS * 100
	ctx.noter(s, `🌅 Renaissance ! Tous tes gains : +{pc} %`, `🌅 Reborn! All your earnings: +{pc}%`, "rare")
	ctx.noter(
		nil,
		`🌅 {s.joueur.Name} vient de renaître ({d.renaissances})`,
		`🌅 {s.joueur.Name} was just reborn ({d.renaissances})`
	)
	s.change = true
	return true
end

function M.etat(ctx, s, message)
	if not ctx.Mode.fiche then
		return
	end
	local fiche = ctx.Mode.fiche(ctx, s)
	if ctx.Mode.renaissance then
		local n, prix = s.donnees.renaissances, M.prix(ctx, s)
		local perte = ctx.Mode.perte
		local pret = n < M.MAX and M.solde(s) >= prix
		table.insert(fiche.lignes, {
			cle = "Renaissance",
			fr = `🌅 Renaissance {n}  ·  gains +{n * M.BONUS * 100} %`,
			en = `🌅 Rebirth {n}  ·  earnings +{n * M.BONUS * 100}%`,
			basFr = `Remet {if perte then `argent, améliorations, {perte[1]}` else "argent et améliorations"} à zéro, garde les collections. +{M.BONUS * 100} % à vie`,
			basEn = `Resets {if perte then `money, upgrades, {perte[2]}` else "money and upgrades"}, keeps collections. +{M.BONUS * 100}% forever`,
			part = math.min(1, M.solde(s) / math.max(1, prix)),
			boutonFr = if pret then "Renaître" else tostring(prix),
			boutonEn = if pret then "Rebirth" else tostring(prix),
			action = if pret then "renaissance" else nil,
			confirmer = true,
		})
	end
	message.jeu = fiche
end

return M
