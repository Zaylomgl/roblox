--[[ L'histoire du monde, en cinq chapitres (textes dans Histoires). Un chapitre se lit quand le précédent est fini. ]]

local Histoires = require(script.Parent.Parent:WaitForChild("Histoires"))

local M = {}

function M.preparer(ctx)
	M.chapitres = Histoires.chapitres(ctx.def.nom)
end

local function verifier(ctx, s)
	local h = s.donnees.histoire
	local c = M.chapitres[h.chapitre]
	if not c or (s.donnees.compte[c.fait] or 0) < c.n or s.raconte then
		return
	end
	h.chapitre += 1
	s.change = true
	s.raconte = true -- la récompense signale elle-même des faits : un chapitre à la fois
	local fin = h.chapitre > #M.chapitres
	local gain = ctx.gagner(s, ctx.echelle(s) * (if fin then 4 else 1 + 0.3 * h.chapitre), "histoire")
	ctx.noter(s, `📖 Chapitre fini : {c.fr} +{gain}`, `📖 Chapter done: {c.en} +{gain}`, "rare")
	ctx.signaler(s, "chapitre", 1)
	s.raconte = nil
	if fin then
		ctx.noter(
			nil,
			`📖 {s.joueur.Name} a vécu toute l'histoire !`,
			`📖 {s.joueur.Name} finished the whole story!`,
			"rare"
		)
	else
		local suite = M.chapitres[h.chapitre]
		ctx.envoyer(s, {
			type = "chapitre",
			k = h.chapitre,
			fr = suite.fr,
			en = suite.en,
			recitFr = suite.recitFr,
			recitEn = suite.recitEn,
		})
	end
end

function M.entrer(_, s)
	local h = s.donnees.histoire
	if type(h) ~= "table" or type(h.chapitre) ~= "number" then
		h = { chapitre = 1 }
	end
	h.chapitre = math.clamp(math.floor(h.chapitre), 1, #M.chapitres + 1)
	s.donnees.histoire = h
end

function M.pas(ctx)
	for _, s in ctx.sessions do
		if s.pret then
			local h = s.donnees.histoire
			if not h.lu and s.ecranPret and s.donnees.aventure.guide > 2 then
				h.lu = true
				local c = M.chapitres[h.chapitre]
				if c then
					ctx.envoyer(s, {
						type = "chapitre",
						k = h.chapitre,
						fr = c.fr,
						en = c.en,
						recitFr = c.recitFr,
						recitEn = c.recitEn,
					})
				end
			end
			verifier(ctx, s) -- ici plutôt qu'à chaque fait : les compteurs sont alors à jour
		end
	end
end

function M.etat(_, s, message)
	local n = s.donnees.histoire.chapitre
	local liste = {}
	for k, c in M.chapitres do
		liste[k] = if k > n
			then { ferme = true }
			else {
				fr = c.fr,
				en = c.en,
				recitFr = c.recitFr,
				recitEn = c.recitEn,
				butFr = c.butFr,
				butEn = c.butEn,
				n = c.n,
				fait = if k < n then c.n else math.min(c.n, math.floor(s.donnees.compte[c.fait] or 0)),
				fini = k < n,
			}
	end
	message.histoire = liste
end

return M
