--[[
	Le corps du joueur : course rapide avec endurance, repos près d'un feu, et secours quand il
	est coincé ou tombé sous le sol.
]]

local M = { feux = {} }

local ENDURANCE, DEPENSE, REPRISE = 100, 14, 11
local ALLURE = 1.45
local REPOS, BIENFAIT = 6, 180
local SECOURS = 20

function M.demarrer(ctx)
	for _, zone in { ctx.monde.Lieux, ctx.jeu } do
		for _, o in zone:GetDescendants() do
			if o:IsA("BasePart") and (o.Name == "Flamme" or o.Name == "Feu") then
				table.insert(M.feux, o.CFrame.Position)
			end
		end
	end
end

function M.entrer(_, s)
	s.endurance = ENDURANCE
end

function M.apparu(_, s)
	s.endurance, s.court = ENDURANCE, false
end

local function courir(ctx, s, oui)
	if s.court ~= oui then
		s.court = oui
		s.allures.courir = if oui then ALLURE else nil
		ctx.ajusterVitesse(s)
	end
end

-- Ramène le joueur au dernier endroit sûr : son point d'apparition ou la balise connue la plus proche.
function M.secourir(ctx, s)
	local ou = ctx.Mode.apparition and ctx.Mode.apparition(ctx, s)
	if not ou then
		local racine = ctx.racine(s)
		local p = racine and racine.CFrame.Position or Vector3.new()
		local mieux, cle = math.huge, "depart"
		for _, l in ctx.def.lieux do
			local d = (l.x - p.X) ^ 2 + (l.z - p.Z) ^ 2
			if s.donnees.lieux[l.cle] and d < mieux then
				mieux, cle = d, l.cle
			end
		end
		ou = CFrame.new(ctx.monde.Balises["Balise_" .. cle]:GetAttribute("Arrivee") + Vector3.new(0, 2, 0))
	end
	ctx.descendre(s)
	ctx.placer(s, ou.Position)
end

function M.action(ctx, s, action, argument)
	if action == "courir" then
		if not ctx.Mode.sansCourse then
			courir(ctx, s, argument == true and s.endurance > 8 and not s.monture and not s.barque and ctx.vivant(s))
		end
		return true
	elseif action == "secours" then
		if ctx.Mode.aPied and ctx.Mode.aPied(s) then
			ctx.noter(s, "Impossible maintenant", "You can't do that now", "mal")
		elseif os.clock() - (s.secours or -100) < SECOURS then
			ctx.noter(s, "Patiente quelques secondes", "Wait a few seconds", "mal")
		elseif ctx.vivant(s) then
			s.secours = os.clock()
			M.secourir(ctx, s)
			ctx.noter(s, "🛟 Te voilà en lieu sûr", "🛟 You're safe now", "bien")
		end
		return true
	end
	return false
end

function M.pas(ctx, dt)
	for _, s in ctx.sessions do
		local racine = s.pret and ctx.vivant(s) and ctx.racine(s)
		if racine then
			local p = racine.CFrame.Position
			-- endurance
			if s.court then
				s.endurance -= if s.infatigable then 0 else DEPENSE * dt
				if s.endurance <= 0 or s.monture or s.barque then
					courir(ctx, s, false)
					ctx.envoyer(s, { type = "essouffle" })
				end
			else
				s.endurance = math.min(ENDURANCE, s.endurance + REPRISE * dt)
			end
			-- tombé sous le sol : on chute encore, donc ce n'est pas une grotte
			if racine.AssemblyLinearVelocity.Y < -60 and p.Y < ctx.R.hauteur(p.X, p.Z) - 25 then
				M.secourir(ctx, s)
			end
			-- repos
			local pres = false
			for _, f in M.feux do
				pres = pres or (f - p).Magnitude < 15
			end
			s.assis = if pres and s.lieuRepos and (p - s.lieuRepos).Magnitude < 1.5 then (s.assis or 0) + dt else 0
			s.lieuRepos = p
			if s.assis >= REPOS and (s.repose or 0) < BIENFAIT - 30 then
				if not s.bonus.repos then
					ctx.signaler(s, "repos", 1)
				end
				s.repose, s.bonus.repos = BIENFAIT, 1.15
				ctx.noter(
					s,
					"🔥 Bien reposé : gains +15 % pendant 3 min",
					"🔥 Well rested: +15% earnings for 3 min",
					"bien"
				)
			end
			if s.repose then
				s.repose -= dt
				if s.repose <= 0 then
					s.repose, s.bonus.repos = nil, nil
				end
			end
		end
	end
end

return M
