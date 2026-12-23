--[[
	Simulateur d'équilibrage du format « +1 / évolution ».

	Joue une partie avec les vraies règles du jeu (gabarits/evolution.regles.lua) et
	renvoie l'heure de chaque récompense. Il répond, avant même d'ouvrir Studio, à :
	au bout de combien de temps la première évolution ? y a-t-il un long moment sans
	rien gagner ? combien de temps avant le trophée ?

	Ce n'est PAS un joueur : le rythme de ramassage est une hypothèse (ORBES_PAR_SECONDE),
	comparée à un robot qui marche vraiment d'orbe en orbe dans
	pipeline/tests/evolution.test.luau. Le plaisir de jeu ne se simule pas.
]]

local luau = require("@lune/luau")

local M = {}

M.ORBES_PAR_SECONDE = 1.2 -- prudent : le robot des tests, à vitesse de départ, en ramasse davantage
M.DUREE_MAX = 6 * 3600

-- Repères de qualité (choix du projet, PAS des chiffres Roblox), en secondes. Seule la
-- règle « s'amuser en moins de 5 minutes » vient de la documentation Roblox (onboarding).
M.CIBLES = {
	premiereForme = 20,
	premierPassage = 90,
	premiereRenaissance = 12 * 60,
	attenteMax = 5 * 60,
	tropheeMin = 20 * 60,
	tropheeMax = 90 * 60,
}

-- Charge les règles d'un jeu (texte produit par assemblage.reglesEvolution).
function M.charger(source: string)
	return luau.load(source, { debugName = "Parcours_Regles" })()
end

--[[
	Partie d'un joueur appliqué : il ramasse dans la meilleure zone ouverte, achète
	l'amélioration la moins chère dès qu'il peut, et renaît dès que c'est possible.
	Renvoie { evenements = { { t, genre, detail } }, premiereForme, premierPassage,
	premiereRenaissance, trophee, attenteMax, renaissances }.
]]
function M.simuler(R, orbesParSeconde: number?)
	local rythme = orbesParSeconde or M.ORBES_PAR_SECONDE
	local t, puissance, zone, forme, renaissances, monnaie = 0, 0, 1, 1, 0, 0
	local niveaux = { puissance = 0, vitesse = 0, aimant = 0 }
	local resultat = { evenements = {}, attenteMax = 0, renaissances = 0 }
	local dernier = 0
	local function noter(genre: string, detail: any)
		table.insert(resultat.evenements, { t = t, genre = genre, detail = detail })
		resultat.attenteMax = math.max(resultat.attenteMax, t - dernier)
		dernier = t
		local cle = ({ forme = "premiereForme", passage = "premierPassage", renaissance = "premiereRenaissance" })[genre]
		if cle and not resultat[cle] then
			resultat[cle] = t
		end
	end

	while t < M.DUREE_MAX do
		t += 1
		local mult = R.multiplicateur(renaissances, niveaux.puissance)
		-- Les améliorations de vitesse et d'aimant accélèrent le ramassage (estimation).
		local allure = rythme * (1 + 0.06 * niveaux.vitesse + 0.05 * niveaux.aimant)
		puissance += (allure + R.PART_PASSIVE) * R.valeurOrbe(zone) * mult

		while R.forme(puissance) > forme do
			forme += 1
			monnaie += R.gainForme(forme)
			noter("forme", forme)
		end
		if puissance >= R.coutPassage(zone) then
			if zone == R.NB_ZONES then
				noter("trophee", renaissances)
				resultat.trophee = t
				break
			end
			monnaie += R.gainPassage(zone)
			zone += 1
			noter("passage", zone)
		end
		if puissance >= R.coutRenaissance(renaissances) then
			renaissances += 1
			puissance, zone, forme = 0, 1, 1
			monnaie += R.GAIN_RENAISSANCE
			noter("renaissance", renaissances)
		end
		local choix, prixChoix = nil, math.huge
		for cle, niveau in niveaux do
			local prix = R.prixAmelioration(cle, niveau)
			if prix and (prix < prixChoix or (prix == prixChoix and cle < choix)) then
				choix, prixChoix = cle, prix
			end
		end
		if choix and monnaie >= prixChoix then
			monnaie -= prixChoix
			niveaux[choix] += 1
			noter("amelioration", choix)
		end
	end
	resultat.renaissances = renaissances
	return resultat
end

-- Compare une partie simulée aux CIBLES. Renvoie une liste { nom, valeur, attendu, ok }.
function M.juger(partie)
	local C = M.CIBLES
	local function duree(s: number?): string
		if not s then
			return "jamais"
		end
		return if s < 120 then `{math.floor(s)} s` else `{math.floor(s / 60 + 0.5)} min`
	end
	local infini = math.huge
	return {
		{
			nom = "Première évolution",
			valeur = duree(partie.premiereForme),
			attendu = `≤ {duree(C.premiereForme)}`,
			ok = (partie.premiereForme or infini) <= C.premiereForme,
		},
		{
			nom = "Première nouvelle zone",
			valeur = duree(partie.premierPassage),
			attendu = `≤ {duree(C.premierPassage)}`,
			ok = (partie.premierPassage or infini) <= C.premierPassage,
		},
		{
			nom = "Première renaissance",
			valeur = duree(partie.premiereRenaissance),
			attendu = `≤ {duree(C.premiereRenaissance)}`,
			ok = (partie.premiereRenaissance or infini) <= C.premiereRenaissance,
		},
		{
			nom = "Plus longue attente sans récompense",
			valeur = duree(partie.attenteMax),
			attendu = `≤ {duree(C.attenteMax)}`,
			ok = partie.attenteMax <= C.attenteMax,
		},
		{
			nom = "Trophée final",
			valeur = duree(partie.trophee),
			attendu = `{duree(C.tropheeMin)} à {duree(C.tropheeMax)}`,
			ok = partie.trophee ~= nil and partie.trophee >= C.tropheeMin and partie.trophee <= C.tropheeMax,
		},
	}
end

return M
