--[[
	Décor du mode Jardin : plantes en pièces simples (ce que le serveur connaît, et le secours si
	l'appareil refuse les modèles 3D), potager d'un joueur, marché et serres oubliées.
	Les belles plantes sont dans moteur/Cultures.luau : mêmes formes, mêmes tailles.
]]

local roblox = require("@lune/roblox")
local B = require("./batir")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local piece = B.piece

local P = {}

local TERRE = { 104, 74, 54 }

-- Formes simples ; `fruit` pose une boule nommée « Fruit », que le mode cache tant que rien n'est mûr.
local FORMES = {}
function FORMES.fleur(o, c, fruit)
	B.colonne(0.16, 4.2, o, c.feuille, "Grass")
	piece({ 2.6, 0.2, 0.8 }, o * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, 0.6, 0), c.feuille, "Grass")
	fruit(1.35, 0, 4.4, 0)
	B.boule(0.7, o * CFrame.new(0, 4.4, -0.8), c.seconde or { 104, 66, 40 }, "SmoothPlastic").Name = "Fruit"
end
function FORMES.racine(o, c, fruit)
	for k = 0, 2 do
		local q = o * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, 1.4, 0.4) * CFrame.Angles(0.4, 0, 0)
		piece({ 0.5, 2, 0.15 }, q, c.feuille, "Grass")
	end
	fruit(0.8, 0, 0.3, 0)
end
function FORMES.buisson(o, c, fruit)
	B.boule(1.5, o * CFrame.new(0, 1.2, 0), c.feuille, "Grass")
	for k = 0, 3 do
		fruit(0.36, math.cos(k * 1.6) * 1.35, 1 + (k % 2) * 0.7, math.sin(k * 1.6) * 1.35)
	end
end
function FORMES.courge(o, c, fruit)
	for k = 0, 2 do
		piece({ 4.6, 0.25, 0.7 }, o * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, k * 1.05, 0), c.feuille, "Grass")
	end
	fruit(1.45, 0, 1.2, 0)
end
function FORMES.epi(o, c, fruit)
	for k = 0, 3 do
		local x, z = math.cos(k * 1.57) * 0.8, math.sin(k * 1.57) * 0.8
		B.colonne(0.12, 3.8, o * CFrame.new(x, 0, z), c.feuille, "Grass")
		fruit(0.42, x, 3.7, z)
	end
	for k = 0, 1 do -- longues feuilles
		piece({ 4.6, 0.2, 0.5 }, o * CFrame.new(0, 2, 0) * CFrame.Angles(0, k * 1.57 + 0.6, 0), c.feuille, "Grass")
	end
end
function FORMES.arbuste(o, c, fruit)
	B.colonne(0.3, 2.8, o, { 112, 82, 58 }, "Wood")
	B.boule(1.8, o * CFrame.new(0, 3.6, 0), c.feuille, "Grass")
	for k = 0, 4 do
		fruit(0.36, math.cos(k * 1.26) * 1.6, 3 + (k % 2) * 0.9, math.sin(k * 1.26) * 1.6)
	end
end
function FORMES.cristal(o, c, fruit)
	B.boule(0.9, o * CFrame.new(0, 0.4, 0), c.feuille, "Grass")
	for k = 0, 3 do
		fruit(0.5, math.cos(k * 1.57) * 0.9, 1.5 + (k % 2) * 0.8, math.sin(k * 1.57) * 0.9)
	end
end
P.FORMES = FORMES

-- Une plante mûre, repère au sol. `echelle` : seulement pour le décor (serres, affiches).
function P.plante(nom: string, o, c, echelle: number?)
	local m = B.modele(nom, function()
		-- pièce principale droite (une colonne est un cylindre couché) : la plante se pose sans calcul
		local pied = piece({ 1.2, 0.3, 1.2 }, o * CFrame.new(0, 0.05, 0), TERRE, "Ground")
		FORMES[c.forme](o, c, function(r, x, y, z)
			B.boule(r, o * CFrame.new(x, y, z), c.couleur, "SmoothPlastic", { nom = "Fruit" })
		end)
		return pied
	end)
	local plan = { g = "culture", forme = c.forme, couleur = c.couleur, feuille = c.feuille, seconde = c.seconde }
	B.habiller(m, o, plan)
	if echelle then
		P.agrandir(m, o, echelle)
	end
	return m
end

function P.agrandir(m, o, k: number)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local q = o:ToObjectSpace(p.CFrame)
			p.Size *= k
			p.CFrame = o * CFrame.new(q.Position * k) * q.Rotation
		end
	end
	m:SetAttribute("Echelle", k)
end

-- Potager d'un joueur : douze carrés de terre bordés de bois, clôture, enseigne à son nom. L'entrée
-- est du côté -Z, vers l'allée.
function P.potager(o, s, couleur)
	return B.modele("Potager", function(m)
		local dalle = piece({ 46, 1, 42 }, o * CFrame.new(0, 0.05, 0), { 128, 146, 92 }, "Grass", { nom = "Dalle" })
		piece({ 47.5, 0.7, 43.5 }, o * CFrame.new(0, -0.1, 0), couleur, "WoodPlanks")
		for _, x in { -23, 23 } do
			B.cloture((o * CFrame.new(x, 0.5, -21)).Position, (o * CFrame.new(x, 0.5, 21)).Position, s)
		end
		B.cloture((o * CFrame.new(-23, 0.5, 21)).Position, (o * CFrame.new(23, 0.5, 21)).Position, s)
		for k = 0, 11 do -- le premier rang est le plus près de l'entrée
			local q = o * CFrame.new(-16.5 + (k % 4) * 11, 0.5, -7 + math.floor(k / 4) * 10.5)
			piece({ 8, 1, 8 }, q * CFrame.new(0, 0.2, 0), B.nuance(s.bois, 1.1), "WoodPlanks")
			piece({ 7.2, 1, 7.2 }, q * CFrame.new(0, 0.5, 0), TERRE, "Ground", { nom = "Carre" .. (k + 1) })
		end
		for _, x in { -9, 9 } do
			B.colonne(0.7, 12, o * CFrame.new(x, 0.5, -21), s.bois, "Wood")
		end
		B.enseigne(o * CFrame.new(0, 11, -21), s)
		m:SetAttribute("Porte", (o * CFrame.new(0, 0.6, -16)).Position)
		m:SetAttribute("Terre", roblox.Color3.fromRGB(table.unpack(TERRE)))
		return dalle
	end)
end

-- Serre oubliée : charpente de fer, vitres cassées, et la plante géante dont on prend les graines.
function P.serre(o, s, c)
	local fer, verre = { 74, 96, 90 }, { 190, 226, 220 }
	piece({ 30, 1, 22 }, o * CFrame.new(0, 0.1, 0), s.pierre, s.pierreM or "Cobblestone")
	B.objet("Serre", o * CFrame.new(0, 0.6, 0), {
		g = "serre",
		demi = 14,
		prof = 20,
		mur = 8.4,
		haut = 16.4,
		fer = { 84, 122, 108 },
	}, function()
		for _, d in { -1, 1 } do -- murets : l'allée reste libre au milieu
			piece({ 1, 1.7, 21 }, o * CFrame.new(d * 14, 1.4, 0), { 150, 88, 70 }, "Brick")
			for _, z in { -10, 10 } do
				piece({ 9.4, 1.7, 1 }, o * CFrame.new(d * 9.3, 1.4, z), { 150, 88, 70 }, "Brick")
			end
		end
		for k = 0, 4 do -- cinq fermes en ogive
			local z = -10 + k * 5
			for _, d in { -1, 1 } do
				B.barre(
					(o * CFrame.new(d * 14, 0.5, z)).Position,
					(o * CFrame.new(d * 14, 9, z)).Position,
					0.5,
					fer,
					"Metal"
				)
				B.barre((o * CFrame.new(d * 14, 9, z)).Position, (o * CFrame.new(0, 17, z)).Position, 0.5, fer, "Metal")
			end
		end
		for _, q in { { -14, 9 }, { 14, 9 }, { 0, 17 } } do -- pannes
			B.barre(
				(o * CFrame.new(q[1], q[2], -10)).Position,
				(o * CFrame.new(q[1], q[2], 10)).Position,
				0.5,
				fer,
				"Metal"
			)
		end
		local pente = math.atan2(8, 14)
		for k = 0, 3 do
			local z = -7.5 + k * 5
			for _, d in { -1, 1 } do
				local vitre = { transparence = 0.55, solide = false }
				if (k * 3 + d) % 4 ~= 0 then -- les autres sont tombées
					piece({ 0.2, 7.6, 4.4 }, o * CFrame.new(d * 14, 4.8, z), verre, "Glass", vitre)
				end
				if (k * 5 + d) % 3 ~= 0 then
					local q = o * CFrame.new(d * 7, 13, z) * CFrame.Angles(0, 0, -d * pente)
					piece({ 15.6, 0.2, 4.4 }, q, verre, "Glass", vitre)
				end
			end
		end
	end)
	for _, q in { { -10, -7 }, { 10, -7 }, { -10, 7 }, { 10, 7 } } do -- bacs où tout a repoussé
		piece({ 6, 1.6, 4.4 }, o * CFrame.new(q[1], 1.2, q[2]), B.nuance(s.bois, 0.9), "WoodPlanks")
		P.plante("Repousse", o * CFrame.new(q[1], 2, q[2]), c, 0.9)
	end
	B.colonne(3.4, 1.4, o * CFrame.new(0, 0.5, 0), s.pierre, s.pierreM or "Cobblestone")
	local geante = P.plante("Graine", o * CFrame.new(0, 1.9, 0), c, 2)
	B.lumiere(geante.PrimaryPart, c.couleur, 22, 1.4)
	return geante
end

return P
