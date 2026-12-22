--[[ Cuisine : près d'un feu, des plantes cueillies deviennent un plat, qui aide pendant cinq minutes. ]]

local Histoires = require(script.Parent.Parent:WaitForChild("Histoires"))

local M = {}
local PORTEE = 20
local plats = {}
for _, p in Histoires.PLATS do
	plats[p.cle] = p
end

function M.entrer(_, s)
	s.donnees.plats = if type(s.donnees.plats) == "table" then s.donnees.plats else {}
end

local function presDuFeu(ctx, s)
	for _, f in ctx.systemes.Corps.feux do
		if ctx.distance(s, f) < PORTEE then
			return true
		end
	end
	return false
end

local function finir(ctx, s)
	s.plat = nil
	s.bonus.plat, s.allures.plat, s.infatigable = nil, nil, nil
	ctx.ajusterVitesse(s)
	s.change = true
end

function M.action(ctx, s, action, cle)
	if action ~= "cuisiner" then
		return false
	end
	local p = type(cle) == "string" and plats[cle]
	if not p or not ctx.vivant(s) then
		return true
	elseif not presDuFeu(ctx, s) then
		ctx.noter(s, "🔥 Approche-toi d'un feu pour cuisiner", "🔥 Get close to a fire to cook", "mal")
		return true
	end
	local stock = s.donnees.plantes
	for k, n in p.besoin do
		if (stock[tostring(k)] or 0) < n then
			ctx.noter(s, "🌿 Il te manque des plantes", "🌿 You need more plants", "mal")
			return true
		end
	end
	for k, n in p.besoin do
		if n > 0 then
			stock[tostring(k)] -= n
		end
	end
	if s.plat then
		finir(ctx, s)
	end
	s.plat = { cle = p.cle, reste = Histoires.DUREE_PLAT }
	s.bonus.plat, s.allures.plat, s.infatigable = p.bonus, p.allure, p.souffle
	ctx.ajusterVitesse(s)
	if not s.donnees.plats[p.cle] then
		s.donnees.plats[p.cle] = true
		local gain = ctx.gagner(s, ctx.echelle(s) * 0.8, "recette")
		ctx.noter(s, `📒 Nouvelle recette +{gain}`, `📒 New recipe +{gain}`, "rare")
	end
	ctx.noter(s, `{p.icone} {p.fr} : {p.effetFr} pendant 5 min`, `{p.icone} {p.en}: {p.effetEn} for 5 min`, "bien")
	ctx.signaler(s, "plat", 1)
	s.change = true
	return true
end

function M.pas(ctx, dt)
	for _, s in ctx.sessions do
		if s.plat then
			s.plat.reste -= dt
			if s.plat.reste <= 0 then
				finir(ctx, s)
				ctx.noter(s, "🍽️ L'effet du plat est passé", "🍽️ The dish has worn off")
			end
		end
	end
end

function M.etat(ctx, s, message)
	local plantes, liste = {}, {}
	for k, e in Histoires.PLANTES[ctx.def.nom] do
		plantes[k] = { fr = e[1], en = e[2], n = s.donnees.plantes[tostring(k)] or 0 }
	end
	for k, p in Histoires.PLATS do
		liste[k] = {
			cle = p.cle,
			icone = p.icone,
			fr = p.fr,
			en = p.en,
			effetFr = p.effetFr,
			effetEn = p.effetEn,
			besoin = p.besoin,
			actif = s.plat ~= nil and s.plat.cle == p.cle,
		}
	end
	message.cuisine = { plantes = plantes, plats = liste }
end

return M
