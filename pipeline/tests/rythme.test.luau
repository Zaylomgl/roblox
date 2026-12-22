--[[ Rythme des mondes à progression, fabriqués compris : un robot raisonnable joue avec les vrais prix. ]]

local Rythme = require("../../mondes/lib/rythme")

local M = {}

-- Bornes en minutes de jeu parfait ; un vrai joueur flâne et met plus longtemps.
local PREMIER_ACHAT, TROU, TOT, TARD = 3, 15, 15, 90

for _, nom in Rythme.MONDES do
	M[`{nom} : ni mur, ni partie pliée en dix minutes`] = function(t)
		local r = Rythme.jouer(nom, 6)
		local avant, trou = 0, 0
		for _, a in r.achats do
			if a.tour == 0 then
				trou = math.max(trou, a.t - avant)
				avant = a.t
			end
		end
		t.vrai(r.achats[1].t <= PREMIER_ACHAT * 60)
		t.vrai(trou <= TROU * 60)
		local premiere = r.renaissances[1]
		t.vrai(premiere ~= nil and premiere >= TOT * 60 and premiere <= TARD * 60)
		-- la suivante demande plus de temps que la première moitié de la précédente : jamais donnée
		t.vrai(r.renaissances[2] == nil or r.renaissances[2] - premiere >= premiere * 0.5)
	end
end

return M
