--[[ Mode Exploration : découvrir les lieux, trouver les éclats, galoper, planer. ]]

local M = { planeur = true, gainLieu = 40 }

M.ameliorations = {
	{
		cle = "vitesse",
		icone = "🥾",
		nom = "Bottes",
		nomEn = "Boots",
		max = 10,
		base = 40,
		facteur = 1.5,
		effet = function(n)
			return `Course +{n * 8} %`, `Run speed +{n * 8}%`
		end,
	},
	{
		cle = "monture",
		icone = "🐎",
		nom = "Dressage",
		nomEn = "Horse Training",
		max = 6,
		base = 90,
		facteur = 1.8,
		effet = function(n)
			return `Galop +{n * 17} %`, `Gallop +{n * 17}%`
		end,
	},
	{
		cle = "aimant",
		icone = "🧲",
		nom = "Aimant à éclats",
		nomEn = "Shard Magnet",
		max = 5,
		base = 60,
		facteur = 1.9,
		effet = function(n)
			return `Portée {7 + n * 5}`, `Range {7 + n * 5}`
		end,
	},
}

function M.demarrer() end

function M.entrer() end

-- Montre toujours le lieu inconnu le plus proche : on sait où aller, jamais perdu.
local function prochain(ctx, s)
	local racine, mieux, lieu = ctx.racine(s), math.huge, nil
	if racine then
		for _, l in ctx.def.lieux do
			local d = (racine.CFrame.Position - Vector3.new(l.x, l.y, l.z)).Magnitude
			if not s.donnees.lieux[l.cle] and d < mieux then
				mieux, lieu = d, l
			end
		end
	end
	return lieu
end

function M.objectif(ctx, s)
	local n, total = ctx.compter(s.donnees.lieux), #ctx.def.lieux
	if n < total then
		return `Suis le sentier : {n}/{total} lieux découverts`, `Follow the trail: {n}/{total} places found`
	end
	local e = ctx.compter(s.donnees.eclats)
	if e < #ctx.eclats then
		return `Trouve les éclats cachés : {e}/{#ctx.eclats} 💠`, `Find the hidden shards: {e}/{#ctx.eclats} 💠`
	end
	return "Monde terminé ! Profite de la vue 🌄", "World complete! Enjoy the view 🌄"
end

function M.pas(ctx, dt)
	M.temps = (M.temps or 0) + dt
	if M.temps < 1 then
		return
	end
	M.temps = 0
	for _, s in ctx.sessions do
		if s.pret then
			local l = prochain(ctx, s)
			if s.prochain ~= l then
				s.prochain = l
				ctx.repere(s, "lieu", l and Vector3.new(l.x, l.y + 24, l.z), l and l.nom, l and l.nomEn)
			end
		end
	end
end

return M
