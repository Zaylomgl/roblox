--[[
	« Refuge » : nourrir des animaux sauvages, les ramener chez soi, les faire grandir. Même vallée que
	« Vole un œuf » (huit enclos, puis cinq prés de plus en plus loin) : relief, sols, arbres et lieux
	viennent de modes/oeufs.luau. Espèces et histoire : contenus/refuge.luau. Les chiffres sont ici.
]]

local oeufs = require("./oeufs")

local E = {
	taille = oeufs.taille,
	contenus = {},
	nom = "refuge d'animaux",
	mots = { "animal", "animals", "feed", "tame", "adopt", "zoo", "wild", "ranch", "shelter" },
	note = oeufs.note,
	vedettes = { pature = 0.8, refuge = 0.6 },
	titres = oeufs.titres,
	reliefs = oeufs.reliefs,
	relief = oeufs.relief,
}

-- `faim` : nourriture qu'il faut pour l'apprivoiser (un lancer vaut 1 au début) ; `route` : secondes entre
-- deux bouchées sur le chemin du refuge ; `revenu` : pièces par seconde au niveau 1.
E.RANGS = {
	{ faim = 4, route = 6, revenu = 1 },
	{ faim = 14, route = 5, revenu = 3 },
	{ faim = 45, route = 4, revenu = 8 },
	{ faim = 140, route = 3, revenu = 20 },
	{ faim = 420, route = 2.5, revenu = 50 },
}

for paysage, c in require("../contenus/refuge") do
	local vallee = table.clone(oeufs.contenus[paysage])
	for cle, v in c do
		vallee[cle] = v
	end
	vallee.zones = {}
	for k, z in oeufs.contenus[paysage].zones do -- le sol et les arbres d'un nid, sous le nom d'un pré
		vallee.zones[k] = { c.pres[k][1], c.pres[k][2], table.unpack(z, 3) }
	end
	E.contenus[paysage] = vallee
end

function E.composer(ctx)
	local c = ctx.contenu
	local def, mesures = oeufs.composer(ctx)
	for _, l in def.lieux do
		if l.genre == "nid" then
			l.genre, l.cle = "pature", "pre" .. l.rang
		else
			l.genre = "refuge"
		end
	end
	for _, chemin in def.chemins do
		for k, etape in chemin do
			chemin[k] = if type(etape) == "string" then (string.gsub(etape, "^nid", "pre")) else etape
		end
	end
	local rangs = {}
	for k, b in c.betes do
		rangs[k] = table.clone(E.RANGS[k])
		rangs[k].creature, rangs[k].nom, rangs[k].nomEn, rangs[k].couleur, rangs[k].tache = table.unpack(b)
	end
	local n = c.nourriture
	def.emoji = c.emoji
	def.jeu = {
		rangs = rangs,
		nourriture = { icone = n[1], fr = n[2], en = n[3], couleur = n[4] },
		bete = { icone = "🐾", fr = "animal", frs = "animaux", en = "animal", ens = "animals" },
	}
	def.page.pourquoi = "le monde a huit refuges : un par joueur"
	def.page.contenu =
		"On nourrit des animaux imaginaires pour les apprivoiser. Aucun combat, aucune poursuite, aucun vol entre joueurs."
	return def, mesures
end

function E.sujets()
	return {
		miniature = {
			{ "selle5", 21, 7, -38 },
			{ "heros", 12.5, -3, 20 },
			{ "petit1", 11, 0.4, 30 },
			{ "selle3", 33, -14, 40 },
		},
		icone = { { "selle5", 16, 3.4, -28 }, { "heros", 10.5, -2.8, 18 }, { "petit2", 9.5, 0.2, 24 } },
	}
end

return E
