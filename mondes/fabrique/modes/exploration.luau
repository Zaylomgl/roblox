--[[
	Monde à explorer : dix lieux sur une carte de 4096 studs, reliés par une boucle de sentiers.
	Un village au départ, les monuments du paysage, deux points de vue, puis des lieux plus simples.
]]

-- Du plus rare au plus courant : les premiers donnent son caractère au monde.
local MONUMENTS = { "temple", "pagode", "sanctuaire", "eglise", "station", "avion", "epave" }
local SIMPLES = { "camp", "phare", "pierres", "ruines", "cabane", "source" }
local RAYONS = { village = 74, belvedere = 30 }

local E = { taille = 4096 }

function E.titres(ctx)
	return ctx.B.titres
end

function E.reliefs(ctx)
	return ctx.B.reliefs
end

function E.relief(ctx)
	return ctx.reliefs.recettes[ctx.relief](ctx.T, E.taille / 2)
end

function E.composer(ctx)
	local B, T = ctx.B, ctx.T
	local c = ctx.carte.nouvelle(ctx.brut())

	-- 1. Quels lieux ? Une épave demande une côte, le reste se pose partout.
	local cote = ctx.relief == "ile" or ctx.relief == "cote"
	local demandes = { { cle = "depart", genre = "village" }, { cle = "vue1", genre = "belvedere" } }
	local places = 0
	for _, g in T.melange(MONUMENTS) do
		if B.noms[g] and places < 3 and (g ~= "epave" or cote) then
			places += 1
			table.insert(demandes, { cle = g, genre = g })
		end
	end
	table.insert(demandes, { cle = "vue2", genre = "belvedere" })
	for _, g in T.melange(SIMPLES) do
		if B.noms[g] and #demandes < 10 then
			table.insert(demandes, { cle = g, genre = g })
		end
	end
	local poses, raison = ctx.carte.lieux(c, demandes, { portee = 1080, ecart = 270 }, T)
	if not poses then
		return nil, raison
	end

	-- 2. Sentiers
	local chemins, ordre, peine, longueur = ctx.carte.sentiers(c, poses)
	if not chemins then
		return nil, ordre
	elseif peine > 2.3 then
		return nil, `sentiers trop rudes ({string.format("%.2f", peine)})`
	end

	local pris, lieux = {}, {}
	for _, p in poses do
		local noms = B.noms[p.genre]
		pris[p.genre] = (pris[p.genre] or 0) + 1
		local n = noms[(ctx.graine + pris[p.genre] - 1) % #noms + 1]
		table.insert(lieux, {
			cle = p.cle,
			nom = n[1],
			nomEn = n[2],
			x = p.x,
			z = p.z,
			r = RAYONS[p.genre] or p.r,
			genre = p.genre,
			fixe = true,
			sol = if p.cle == "depart" then B.solLieu else nil,
		})
	end
	return {
		mer = 0,
		tyroliennes = 3,
		thermiques = 8,
		moulin = B.moulin,
		grottes = 4,
		arches = 2,
		cascades = 4,
		matiere = ctx.sol.matiere(B),
		foret = ctx.sol.foret(B),
		lieux = lieux,
		chemins = chemins,
		reliques = 30,
		monture = "cheval",
		robe = B.robe,
		monnaie = { nom = "Éclats", nomEn = "Shards", icone = "💠" },
		recit = B.recit,
		page = { fr = B.accroche[1], en = B.accroche[2], paysage = true },
	}, { longueur = longueur, peine = peine, eau = c.partEau }
end

-- Personnages de l'affiche : un explorateur sur son cheval, tourné vers le paysage.
function E.sujets()
	return {
		miniature = { { "cheval", 17, 6, -46 }, { "heros", 17, 6, -46, 3.6 } },
		icone = { { "cheval", 15, 1.2, -44 }, { "heros", 15, 1.2, -44, 3.6 } },
	}
end

return E
