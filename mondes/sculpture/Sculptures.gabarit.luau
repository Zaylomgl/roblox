--[[
	Animaux sculptés dans Blender. Fichier FABRIQUÉ par mondes/sculpture/sculpter.py : ne pas le
	modifier à la main ; changer la forme dans mondes/sculpture/cheval.py, puis relancer le script.

	Module PUR : `require(Sculptures)(Chair)` ajoute `Chair.sculpture(plan)`, dont se sert le genre
	« quadrupede » quand son plan porte `sculpture`. Le jeu, les aperçus et la visite dessinent la même.

	Un membre : `s` = ses sommets, 10 signes chacun (x, y, z sur deux signes ; normale ; matière ;
	ombre), `t` = ses triangles, deux signes par indice. `miroir` : le même existe à gauche.
]]

local FORMES = {
	--@FORMES@
}

-- Ce que chaque matière prend dans le plan, sinon sa couleur ordinaire.
local MATIERES = {
	{ "couleur" },
	{ "criniere", { 60, 46, 40 } },
	{ "corne", { 62, 52, 46 } },
	{ "cuir", { 122, 76, 48 } },
	{ "accent", { 170, 60, 60 } },
	{ "metal", { 196, 198, 206 } },
}
local BAS, ETENDUE = -6, 15 -- mêmes valeurs que dans sculpter.py
local OEIL = { 0.385, 6.62, -3.66 }

local function valeur(code: number): number -- espace, « ! », puis de « # » à « ~ » sans - : ni \
	return code
		- (if code > 92 then 36 elseif code > 58 then 35 elseif code > 45 then 34 elseif code > 34 then 33 else 32)
end
local BASE = 91

return function(Chair)
	local U = Chair.outils
	local meler, nuance, lisse, bruit = U.meler, U.nuance, U.lisse, U.bruit
	local abs, sqrt, byte = math.abs, math.sqrt, string.byte

	local function lire(f, plan, gauche: boolean)
		local signe = if gauche then -1 else 1
		local function cote(nom: string?)
			return if nom and gauche then (string.gsub(nom, "D$", "G")) else nom
		end
		local phase = f.phase
		if phase and gauche then
			phase = if phase == 0 then math.pi else 0
		end
		local m = U.membre(cote(f.nom), { f.pivot[1] * signe, f.pivot[2], f.pivot[3] }, phase, cote(f.parent))
		local base = plan.couleur
		local nez = plan.nez or meler(nuance(base, 0.52), { 96, 72, 74 }, 0.4)
		local ventre = meler(base, { 255, 250, 244 }, 0.3)
		local bas = plan.balzanes or { 248, 244, 238 }
		local pas = ETENDUE / (BASE * BASE - 1)
		local s, n = f.s, m.n
		for k = 1, #s, 10 do
			local a, b, c, d, e, g, h, i, j, l = byte(s, k, k + 9)
			local x = BAS + (valeur(a) * BASE + valeur(b)) * pas
			local y = BAS + (valeur(c) * BASE + valeur(d)) * pas
			local z = BAS + (valeur(e) * BASE + valeur(g)) * pas
			local nx, ny = valeur(h) / (BASE - 1) * 2 - 1, valeur(i) / (BASE - 1) * 2 - 1
			local nz = 1 - abs(nx) - abs(ny)
			if nz < 0 then
				nx, ny = (1 - abs(ny)) * (if nx < 0 then -1 else 1), (1 - abs(nx)) * (if ny < 0 then -1 else 1)
			end
			local long = sqrt(nx * nx + ny * ny + nz * nz)
			local matiere, clair = MATIERES[valeur(j) + 1], valeur(l) / (BASE - 1)
			local teinte = plan[matiere[1]] or matiere[2]
			if matiere[1] == "couleur" then
				teinte = meler(teinte, ventre, lisse(-0.2, -0.9, ny / long) * 0.6)
				-- pommelures discrètes sur la croupe et les flancs
				teinte =
					nuance(teinte, 1 - 0.09 * lisse(0.55, 0.75, bruit(x * 2.6 + 9, y * 2.6, z * 2.6)) * lisse(3, 4, y))
				teinte = meler(teinte, bas, lisse(1.25, 1.1, y)) -- balzanes
				teinte = meler(teinte, nez, lisse(-4.35, -4.8, z) * 0.85) -- bout du nez
				local narine = sqrt((abs(x) - 0.2) ^ 2 + (y - 5.82) ^ 2 + (z + 4.93) ^ 2)
				teinte = nuance(teinte, 1 - 0.65 * lisse(0.15, 0.06, narine))
				local oeil = sqrt((abs(x) - 0.42) ^ 2 + (y - OEIL[2]) ^ 2 + (z - OEIL[3]) ^ 2)
				teinte = nuance(teinte, 1 - 0.45 * lisse(0.27, 0.17, oeil))
			elseif matiere[1] == "criniere" then -- reflets le long des mèches
				teinte = nuance(teinte, 0.86 + 0.34 * bruit(x * 7, y * 1.6, z * 5))
			end
			U.sommet(m, x * signe, y, z, nuance(teinte, 0.52 + 0.52 * clair))
			local q = m.nb * 3
			n[q - 2], n[q - 1], n[q] = nx / long * signe, ny / long, nz / long
		end
		local t, sortie = f.t, m.t
		for k = 1, #t, 6 do
			local a, b, c, d, e, g = byte(t, k, k + 5)
			local i, j, l =
				valeur(a) * BASE + valeur(b) + 1, valeur(c) * BASE + valeur(d) + 1, valeur(e) * BASE + valeur(g) + 1
			if gauche then -- dans un miroir, les faces tournent à l'envers
				j, l = l, j
			end
			local q = #sortie
			sortie[q + 1], sortie[q + 2], sortie[q + 3] = i, j, l
		end
		return m
	end

	function Chair.sculpture(plan)
		local loin = U.loin()
		local membres = {}
		for _, f in FORMES[plan.sculpture][if loin then "loin" else "pres"] do
			table.insert(membres, lire(f, plan, false))
			if f.miroir then
				table.insert(membres, lire(f, plan, true))
			end
		end
		if loin then
			return membres
		end
		local tete
		for _, m in membres do
			tete = if m.nom == "tete" then m else tete
		end
		local paup = U.membre("paupieres", { 0, OEIL[2], OEIL[3] }, nil, "tete")
		for _, x in { -1, 1 } do
			local ex, r = x * OEIL[1], 0.15
			U.boule(tete, ex, OEIL[2], OEIL[3], r, r, r, plan.iris or { 52, 32, 22 }, 12)
			U.boule(tete, ex + x * r * 0.5, OEIL[2], OEIL[3] - r * 0.34, r * 0.5, r * 0.6, r * 0.62, U.NOIR, 9)
			U.boule(
				tete,
				ex + x * r * 0.85,
				OEIL[2] + r * 0.42,
				OEIL[3] - r * 0.4,
				0.034,
				0.034,
				0.034,
				{ 255, 255, 255 },
				7
			)
			U.paupiere(
				paup,
				ex,
				OEIL[2],
				OEIL[3],
				r * 1.12,
				0.78,
				2.4,
				nuance(plan.couleur, 0.7),
				nuance(plan.couleur, 0.3)
			)
		end
		table.insert(membres, paup)
		return membres
	end
end
