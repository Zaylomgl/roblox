--[[
	Voyage : grottes au trésor, tyroliennes, sommets d'air chaud (décor), décor de saison.
	Les objets sont posés à la construction (mondes/lib/voyage) ; ici, ils prennent vie.
]]

local ServerStorage = game:GetService("ServerStorage")

local M = {}

local ALLURE_CABLE = 58 -- studs par seconde sur une tyrolienne

-- Décor de fête selon la date (mois × 100 + jour), ou nil.
function M.saison(quand)
	local d = os.date("!*t", quand)
	local n = d.month * 100 + d.day
	if n >= 1201 or n <= 106 then
		return "noel"
	elseif n >= 1015 and n <= 1102 then
		return "halloween"
	elseif n >= 320 and n <= 430 then
		return "printemps"
	elseif n >= 621 and n <= 831 then
		return "ete"
	end
	return nil
end

local function glisser(ctx, s, m)
	if s.tyro or (ctx.Mode.aPied and ctx.Mode.aPied(s)) then
		return ctx.noter(s, "Impossible maintenant", "You can't do that now", "mal")
	end
	local points, long = {}, 0
	for i = 1, 40 do
		local p = m:GetAttribute("P" .. i)
		if not p then
			break
		end
		points[i] = p
		long += if i > 1 then (p - points[i - 1]).Magnitude else 0
	end
	ctx.descendre(s)
	ctx.replier(s)
	local duree = long / ALLURE_CABLE + 0.6 -- l'élan du départ
	s.tyro = { fin = os.clock() + duree, arrivee = points[#points] }
	ctx.systemes.Garde.elan(s, ALLURE_CABLE * 1.8, duree + 2)
	ctx.placer(s, points[1] - Vector3.new(0, 5, 0), points[2] - Vector3.new(0, 5, 0))
	ctx.envoyer(s, { type = "tyrolienne", points = points, duree = duree })
end

function M.demarrer(ctx)
	for _, m in ctx.monde.Tyroliennes:GetChildren() do
		ctx.invite(m.PrimaryPart, {
			fr = "S'élancer",
			en = "Ride",
			objetFr = "Tyrolienne",
			objetEn = "Zip Line",
			distance = 12,
		}, function(s)
			glisser(ctx, s, m)
		end)
	end
	for _, m in ctx.monde.Grottes:GetChildren() do
		ctx.invite(m.PrimaryPart, {
			fr = "Ouvrir",
			en = "Open",
			objetFr = "Coffre de la grotte",
			objetEn = "Cave Chest",
			duree = 0.8,
			distance = 11,
		}, function(s)
			local d = s.donnees.grottes
			if d[m.Name] then
				return ctx.noter(s, "Tu as déjà vidé ce coffre", "You already emptied this chest", "mal")
			end
			d[m.Name] = true
			local n, total = ctx.compter(d), #ctx.monde.Grottes:GetChildren()
			local gain = ctx.gagner(s, ctx.echelle(s) * (0.8 + 0.4 * n), "grotte")
			ctx.noter(
				s,
				`🕯️ Grotte {n}/{total} explorée +{gain}`,
				`🕯️ Cave {n}/{total} explored +{gain}`,
				"rare"
			)
			ctx.signaler(s, "grotte", 1)
			s.change = true
		end)
	end
	local saison = M.saison(os.time())
	local reserve = ServerStorage:FindFirstChild("Saisons")
	local decor = saison and reserve and reserve:FindFirstChild(saison)
	if decor then
		local copie = decor:Clone()
		copie.Name = "Saison"
		copie.Parent = ctx.monde
		ctx.monde:SetAttribute("Saison", saison)
	end
end

function M.entrer(_, s)
	s.donnees.grottes = if type(s.donnees.grottes) == "table" then s.donnees.grottes else {}
end

function M.apparu(_, s)
	s.tyro = nil
end

function M.pas(ctx)
	for _, s in ctx.sessions do
		local t = s.tyro
		if t and os.clock() > t.fin then
			s.tyro = nil
			if ctx.distance(s, t.arrivee) < 45 then
				ctx.signaler(s, "tyrolienne", 1)
			end
		end
	end
end

return M
