--[[
	Monstres marins du mode Pêche, à moitié sortis de l'eau (y = 0), regard vers -Z. Une définition
	choisit le sien : jeu.monstre = { genre, couleur, ventre, nom, nomEn, emoji }. Sans rien, c'est
	la pieuvre du lagon. Chaque silhouette doit se reconnaître sur une miniature.
]]

local roblox = require("@lune/roblox")

local B = require("./batir")
local creatures = require("./creatures")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local IVOIRE, OR, NUIT = { 240, 232, 212 }, { 255, 214, 90 }, { 22, 18, 26 }
local LISSE = "SmoothPlastic"

local M = {}

function M.pieuvre(a, c, v)
	local tete = a.boule(6.4, 0, 3.4, 0, c)
	a.boule(5.6, 0, 8.4, 1.4, B.nuance(c, 1.08))
	a.boule(4.2, 0, 12, 2.6, B.nuance(c, 1.14))
	for _, x in { -1, 1 } do
		a.boule(1.35, x * 2.7, 5.4, -5, OR, "Neon")
		a.boule(0.6, x * 2.75, 5.4, -6.1, NUIT, LISSE)
		a.bloc({ 3.2, 0.8, 1.4 }, a.q(x * 2.7, 7, -4.9) * CFrame.Angles(0, 0, x * 0.35), B.nuance(c, 0.8))
	end
	for n = 0, 6 do -- tentacules : ils sortent, se courbent et montrent leurs ventouses
		local base = a.q(0, 0, 0) * CFrame.Angles(0, 1.9 - n * 0.63, 0)
		local avant = (base * CFrame.new(0, -1.5, -6)).Position
		local haut = 7 + (n % 3) * 3.4
		for k = 1, 6 do
			local t = k / 6
			local x = math.sin(t * 3 + n) * 1.6
			local suite = (base * CFrame.new(x, -1.5 + haut * math.sin(t * 2.3), -6 - t * (8 + n % 2 * 3))).Position
			B.tuyau(avant, suite, 1.35 - t * 0.95, c, "Leather")
			B.boule(0.42 - t * 0.2, CFrame.new((avant + suite) / 2 + Vector3.new(0, -0.9 * (1.2 - t), 0)), v, LISSE)
			avant = suite
		end
	end
	return tete
end

-- La dame du loch : long cou, petite tête, trois bosses qui s'éloignent sur le côté.
function M.loch(a, c, v)
	local crete = B.nuance(c, 0.72)
	local corps = a.boule(5.6, 0, 0.2, 3, c)
	a.boule(4.4, 0, 0.8, -1.6, c)
	local avant = { 0, 2, -3 }
	for k = 1, 7 do
		local t = k / 7
		local suite = { 0, 2 + 15 * t, -3 - math.sin(t * 3) * 2.6 - t * 1.4 }
		a.tube(avant, suite, 2.6 - t, c)
		a.boule(2.6 - t, suite[1], suite[2], suite[3], c)
		a.tube({ 0, avant[2], avant[3] - 0.9 }, { 0, suite[2], suite[3] - 0.9 }, 2 - t * 0.8, v)
		a.bloc({ 0.6, 1.6, 1.6 }, a.q(0, suite[2] - 1, suite[3] + 2.6 - t) * CFrame.Angles(0.785, 0, 0), crete)
		avant = suite
	end
	a.boule(2.6, 0, 17.8, -5, c)
	a.bloc({ 3.2, 2, 3.8 }, a.q(0, 17, -7.8), B.nuance(c, 1.08))
	a.bloc({ 2.9, 0.7, 3.4 }, a.q(0, 15.7, -7.5) * CFrame.Angles(-0.14, 0, 0), v)
	a.yeux(1.6, 18.9, -6.7, 0.95)
	for _, s in { -1, 1 } do
		a.boule(0.28, s * 0.8, 17.6, -9.75, crete, LISSE)
		a.tube({ s * 1.1, 19.6, -4.6 }, { s * 1.6, 21.6, -4 }, 0.36, c)
		a.boule(0.62, s * 1.65, 21.8, -3.95, v)
		a.bloc({ 7, 0.8, 3.4 }, a.q(s * 7, 0.8, -0.6) * CFrame.Angles(0, s * 0.5, -s * 0.28), B.nuance(c, 0.9))
	end
	for n = 1, 3 do
		local r, x, z = 5.2 - n * 0.7, 3.4 + n * 6.4, 5 + n * 3.6
		a.boule(r, x, -0.6, z, c)
		a.bloc({ 0.6, 1.9, 1.9 }, a.q(x, r - 0.7, z) * CFrame.Angles(0.785, 0, 0), crete)
	end
	return corps
end

-- Dragon du lac : cou en S, bois dorés, moustaches, et un vieux flotteur rouge en guise de chapeau.
function M.dragon(a, c, v)
	local crin, rouge = { 240, 120, 150 }, { 214, 58, 48 }
	local corps = a.boule(3.6, 0, 0.2, 1.4, c)
	local avant = { 0, 0, 1 }
	for k = 1, 9 do
		local t = k / 9
		local suite = { math.sin(t * math.pi * 2) * 2.8, 16.5 * t, 1 - t * 5.4 }
		a.tube(avant, suite, 2.8 - t * 0.7, c)
		a.boule(2.8 - t * 0.7, suite[1], suite[2], suite[3], c)
		a.tube({ avant[1], avant[2], avant[3] - 0.9 }, { suite[1], suite[2], suite[3] - 0.9 }, 2.2 - t * 0.6, v)
		a.bloc({ 0.7, 2.4, 1.9 }, a.q(suite[1], suite[2] - 0.4, suite[3] + 3 - t) * CFrame.Angles(0.6, 0, 0), crin)
		avant = suite
	end
	local y, z = 18, -5.4
	a.boule(2.8, 0, y, z, c)
	a.bloc({ 3, 1.7, 4.4 }, a.q(0, y - 0.6, z - 3.4), B.nuance(c, 1.04))
	a.bloc({ 2.6, 0.6, 4 }, a.q(0, y - 1.9, z - 3) * CFrame.Angles(-0.2, 0, 0), v)
	a.boule(1.1, 0, y + 0.2, z - 5.3, B.nuance(c, 1.04))
	a.yeux(1.7, y + 1.1, z - 1.9, 0.95)
	for _, s in { -1, 1 } do
		a.tube({ s * 1.3, y + 1.8, z + 0.6 }, { s * 2.9, y + 5.4, z + 1.8 }, 0.42, OR, LISSE)
		a.tube({ s * 2.2, y + 3.8, z + 1.2 }, { s * 4, y + 4.9, z + 0.4 }, 0.32, OR, LISSE)
		a.tube({ s * 1.4, y - 0.8, z - 4.8 }, { s * 4.6, y + 0.2, z - 5.8 }, 0.26, crin)
		a.tube({ s * 4.6, y + 0.2, z - 5.8 }, { s * 7, y - 2.6, z - 5 }, 0.2, crin)
		a.bloc({ 1.4, 3.2, 1 }, a.q(s * 2.7, y - 0.6, z + 1.2) * CFrame.Angles(0.3, 0, s * 0.5), crin)
		a.bloc({ 0.3, 0.8, 0.3 }, a.q(s * 1.1, y - 1.6, z - 5.1), IVOIRE, LISSE)
	end
	a.tube({ 0, y + 2.4, z - 0.3 }, { 0, y + 2.9, z - 0.3 }, 2, { 250, 246, 238 }, LISSE)
	a.tube({ 0, y + 2.9, z - 0.3 }, { 0, y + 4.6, z - 0.3 }, 1.35, rouge, LISSE)
	a.boule(1.35, 0, y + 4.6, z - 0.3, rouge, LISSE)
	for n = 1, 2 do -- le corps ressort de l'eau, sur le côté
		local r, cx = 5.4 - n * 0.7, 1.5 + n * 8.6
		local bout
		for k = 0, 6 do
			local t = k * math.pi / 6
			local p = { cx - math.cos(t) * r * 0.8, math.sin(t) * r * 1.1 - 0.8, 3 + n * 3 }
			if bout then
				a.tube(bout, p, 2.4 - n * 0.45, c)
				a.boule(2.4 - n * 0.45, p[1], p[2], p[3], c)
				a.bloc({ 1.9, 1.9, 0.6 }, a.q(p[1], p[2] + 2.2 - n * 0.4, p[3]) * CFrame.Angles(0, 0, 0.785), crin)
			end
			bout = p
		end
	end
	return corps
end

-- « Un pilier a bougé » : un rocher coiffé de verdure, avec des yeux, des lianes et deux pattes.
function M.pilier(a, c, v)
	local roche, mousse = "Limestone", { 96, 150, 78 }
	local corps = a.tube({ 0, -5, 0 }, { 0, 6, 0 }, 5.8, c, roche)
	a.tube({ 0.3, 5.6, 0.2 }, { 0.2, 13, 0 }, 5.3, B.nuance(c, 1.05), roche)
	a.tube({ 0.2, 12.6, 0 }, { 0, 18.6, 0.2 }, 5.7, B.nuance(c, 0.95), roche)
	a.tube({ 0, 18.4, 0.2 }, { 0, 19.7, 0.2 }, 6.1, mousse, "Grass")
	for n = 0, 6 do
		local t = n * 0.9
		a.boule(
			1.7 + n % 3 * 0.5,
			math.cos(t) * 4,
			20 + n % 2 * 0.5,
			math.sin(t) * 4,
			B.nuance(mousse, 0.86 + n % 3 * 0.12),
			"Grass"
		)
		local x, z = math.cos(t) * 5.9, math.sin(t) * 5.9
		a.tube({ x, 19, z }, { x * 1.02, 15.5 - n % 3 * 1.6, z * 1.02 }, 0.3, B.nuance(mousse, 0.8), "Grass")
	end
	a.tube({ 1, 19.5, 0.6 }, { 2.6, 25.4, 1.6 }, 0.6, { 120, 90, 62 }, "Wood")
	a.boule(2.7, 2.7, 26.4, 1.6, B.nuance(mousse, 1.1), "Grass")
	a.boule(2, 4.6, 25.4, 0.6, mousse, "Grass")
	a.boule(1.9, 1, 25.6, 2.4, B.nuance(mousse, 0.92), "Grass")
	a.bloc({ 2, 2.6, 2 }, a.q(0, 9, -5.2) * CFrame.Angles(0.2, 0, 0), B.nuance(c, 1.1), roche)
	a.bloc({ 5.6, 1, 1.2 }, a.q(0, 6.2, -5.2), { 66, 58, 58 }, "Slate")
	for _, s in { -1, 1 } do
		a.boule(1.5, s * 2.5, 11, -4.5, OR, "Neon")
		a.boule(0.7, s * 2.4, 10.8, -5.75, NUIT, LISSE)
		a.bloc({ 3.8, 1.4, 1.9 }, a.q(s * 2.6, 12.8, -4.9) * CFrame.Angles(0, 0, s * 0.24), B.nuance(c, 0.84), roche)
		a.bloc({ 0.7, 1, 0.5 }, a.q(s * 1.5, 6.1, -5.7), IVOIRE, LISSE)
		a.tube({ s * 1.6, 8, -5.8 }, { s * 6.6, 9.4, -6.6 }, 0.46, mousse, "Grass")
		a.tube({ s * 6.6, 9.4, -6.6 }, { s * 8.8, 5.6, -5.8 }, 0.34, mousse, "Grass")
		a.tube({ s * 6, -3, -1.6 }, { s * 9.4, 4.4, -3.8 }, 2.1, B.nuance(c, 0.92), roche)
		a.boule(2.6, s * 9.5, 5, -4.2, v, roche)
		for n = -1, 1 do
			a.bloc({ 0.6, 1.7, 0.6 }, a.q(s * 9.5 + n * 1.3, 4, -6.4) * CFrame.Angles(0.5, 0, 0), IVOIRE, LISSE)
		end
	end
	return corps
end

-- La baleine qui chante : ronde, des étoiles sur le dos, un jet d'étoiles.
function M.baleine(a, c, v)
	local etoile = { 255, 236, 150 }
	local corps = a.boule(8.6, 0, 1.8, 4, c)
	a.boule(7.6, 0, 3.4, -1.6, c)
	a.boule(7.3, 0, 1.5, -2.4, v)
	a.yeux(4.9, 4.9, -6.6, 1.35)
	for k = -2, 2 do -- sourire
		a.boule(0.34, k * 0.85, 2.5 + k * k * 0.16, -9.7 + k * k * 0.12, B.nuance(c, 0.5), LISSE)
	end
	for _, s in { -1, 1 } do
		a.boule(1, s * 5.4, 2.4, -7, { 255, 150, 190 }, LISSE)
		a.bloc({ 8, 1, 4 }, a.q(s * 10, 2.4, -0.4) * CFrame.Angles(0, s * 0.35, s * 0.4), B.nuance(c, 0.94))
		a.bloc({ 6.8, 0.9, 3.4 }, a.q(9 + s * 3.4, 9.6, 14.5) * CFrame.Angles(0.5, 0, s * 0.42), B.nuance(c, 1.05))
	end
	a.tube({ 2, -1, 9 }, { 7, 2.6, 13 }, 2.8, c)
	a.tube({ 7, 2.4, 13 }, { 9, 9.2, 14.4 }, 1.7, c)
	for n = 0, 11 do -- étoiles posées sur le dos, puis le jet
		local t, h = n * 2.4, 0.35 + n % 4 * 0.17
		local r = math.sqrt(1 - h * h) * 7.7
		a.boule(0.3 + n % 3 * 0.14, math.cos(t) * r, 3.4 + h * 7.7, -1.6 + math.sin(t) * r, etoile, "Neon")
	end
	for n = 0, 9 do
		local t, s = n / 9, if n % 2 == 0 then 1 else -1
		a.boule(
			0.75 - t * 0.35,
			s * t * t * 4.6,
			11.4 + math.sin(t * 2.4) * 8,
			-1.2,
			if n % 3 == 0 then v else etoile,
			"Neon"
		)
	end
	return corps
end

local COULEURS = {
	pieuvre = { { 122, 58, 116 }, { 226, 150, 172 } },
	loch = { { 72, 110, 104 }, { 178, 198, 168 } },
	dragon = { { 240, 232, 236 }, { 250, 212, 220 } },
	pilier = { { 196, 186, 168 }, { 172, 164, 150 } },
	baleine = { { 150, 134, 224 }, { 252, 224, 242 } },
}

M.GENRES = {}
for nom in COULEURS do
	table.insert(M.GENRES, nom)
end
table.sort(M.GENRES)

-- À appeler dans B.modele : rend la pièce principale.
function M.batir(o, choix)
	local d = choix or {}
	local genre = d.genre or "pieuvre"
	local couleurs = assert(COULEURS[genre], `monstre inconnu : {genre}`)
	return M[genre](creatures.atelier(o, 1, "Leather"), d.couleur or couleurs[1], d.ventre or couleurs[2])
end

-- Le modèle complet : pièces simples, et leur peau lisse (Chair pour la pieuvre, Bestiaire ensuite).
local PEAUX = { dragon = "serpent" } -- le dragon du lac n'est pas celui des œufs
function M.poser(nom: string, o, choix)
	local d = choix or {}
	local genre = d.genre or "pieuvre"
	local m = B.modele(nom, function()
		return M.batir(o, choix)
	end)
	return B.chair(m, o, {
		g = PEAUX[genre] or genre,
		couleur = d.couleur or COULEURS[genre][1],
		ventre = d.ventre or COULEURS[genre][2],
		battement = 0.7,
	}, true)
end

return M
