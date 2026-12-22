--[[
	Défis photo : le serveur vérifie où et quand la photo est prise (pas ce qu'on voit dessus :
	l'image ne quitte jamais l'appareil du joueur).
]]

local Lighting = game:GetService("Lighting")

local Histoires = require(script.Parent.Parent:WaitForChild("Histoires"))

local M = { liste = {} }
local RYTHME = 2

local function pres(ctx, s, liste, d)
	for _, o in liste do
		if ctx.distance(s, Vector3.new(o.x, o.y, o.z)) < d then
			return true
		end
	end
	return false
end

local TESTS = {
	coucher = function()
		return Lighting.ClockTime > 16.6 and Lighting.ClockTime < 18.9
	end,
	etoiles = function(ctx)
		return ctx.systemes.Merveilles.nuit()
	end,
	pluie = function(ctx)
		return ctx.meteo ~= "clair" and ctx.meteo ~= "nuageux"
	end,
	sommet = function(ctx, s)
		return pres(ctx, s, ctx.systemes.Merveilles.places.sommets, 45)
	end,
	ami = function(ctx, s)
		for _, a in ctx.sessions do
			if a ~= s and ctx.racine(a) and ctx.distance(s, ctx.racine(a).CFrame.Position) < 28 then
				return true
			end
		end
		return false
	end,
	grotte = function(ctx, s)
		for _, g in ctx.R.grottes do
			if ctx.distance(s, Vector3.new(g.cx, g.y, g.cz)) < 32 then
				return true
			end
		end
		return false
	end,
	cascade = function(ctx, s)
		for _, c in ctx.monde.Cascades:GetDescendants() do
			if c:IsA("BasePart") and ctx.distance(s, c.CFrame.Position) < 90 then
				return true
			end
		end
		return false
	end,
	animal = function(_, s)
		return os.clock() - (s.observe or -100) < 12
	end,
	eau = function(_, s)
		return s.immerge == true
	end,
	vol = function(_, s)
		return s.aile ~= nil
	end,
}

function M.demarrer(ctx)
	local cascades = ctx.monde:FindFirstChild("Cascades")
	local sans = {
		sommet = #ctx.systemes.Merveilles.places.sommets == 0,
		grotte = #ctx.R.grottes == 0,
		cascade = not cascades or #cascades:GetChildren() == 0,
		animal = ctx.def.mode ~= "exploration",
		eau = #ctx.systemes.Merveilles.places.perles == 0,
		vol = not ctx.Mode.planeur,
	}
	for _, p in Histoires.PHOTOS do
		if not sans[p[1]] then
			table.insert(M.liste, p)
		end
	end
end

function M.entrer(_, s)
	s.donnees.photos = if type(s.donnees.photos) == "table" then s.donnees.photos else {}
end

function M.action(ctx, s, action)
	if action ~= "photo" then
		return false
	end
	if os.clock() - (s.photoPrise or -100) < RYTHME or not ctx.vivant(s) then
		return true
	end
	s.photoPrise = os.clock()
	local d = s.donnees.photos
	for _, p in M.liste do
		if not d[p[1]] and TESTS[p[1]](ctx, s) then
			d[p[1]] = true
			local n = ctx.compter(d)
			local gain = ctx.gagner(s, ctx.echelle(s) * (if n == #M.liste then 3 else 0.6), "photo")
			ctx.noter(
				s,
				`{p[2]} Défi photo {n}/{#M.liste} : {p[3]} +{gain}`,
				`{p[2]} Photo challenge {n}/{#M.liste}: {p[4]} +{gain}`,
				"rare"
			)
			ctx.signaler(s, "photo", 1)
			s.change = true
		end
	end
	return true
end

function M.etat(_, s, message)
	local liste = {}
	for k, p in M.liste do
		liste[k] = { cle = p[1], icone = p[2], fr = p[3], en = p[4], fait = s.donnees.photos[p[1]] == true }
	end
	message.photos = liste
end

return M
