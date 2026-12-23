--[[
	Ce qui se visite et ce qui bouge : grottes au trésor, tyroliennes, courants d'air chaud,
	moulins, montgolfières et voiliers au loin, décors de saison. Le relief (salles des grottes,
	arches) est dans moteur/Relief ; ici, on place les objets et on note les points utiles.
]]

local roblox = require("@lune/roblox")
local B = require("./batir")
local CFrame, Vector3, Instance = roblox.CFrame, roblox.Vector3, roblox.Instance

local V = {}

local function dossier(nom, parent)
	local f = Instance.new("Folder")
	f.Name = nom
	f.Parent = parent
	return f
end

--------------------------------------------------------------------------------
-- Grottes : cristaux qui éclairent, coffre au fond, lanterne à l'entrée
--------------------------------------------------------------------------------

function V.grottes(R, s, monde)
	local d = dossier("Grottes", monde)
	for k, c in R.grottes do
		B.dans(d)
		local sol = c.y - 3.6 -- fond de la salle
		local cap = math.atan2(c.gx, c.gz) -- le coffre regarde l'entrée
		local salle = CFrame.new(c.cx, sol, c.cz) * CFrame.Angles(0, cap, 0)
		local m = B.modele("Grotte" .. k, function()
			return B.objet("Coffre", salle * CFrame.new(0, 0, 12), { g = "coffre" }, function()
				local caisse = B.piece({ 4.6, 2, 3 }, salle * CFrame.new(0, 1, 12), { 116, 78, 46 }, "WoodPlanks")
				B.colonne(
					1.5,
					4.6,
					salle * CFrame.new(2.3, 2, 12) * CFrame.Angles(0, 0, math.pi / 2),
					{ 134, 92, 54 },
					"WoodPlanks"
				)
				for _, x in { -1.7, 0, 1.7 } do
					B.piece({ 0.4, 3.3, 3.2 }, salle * CFrame.new(x, 1.5, 12), { 196, 156, 74 }, "Metal")
				end
				return caisse
			end)
		end)
		B.dans(m)
		for n = 0, 5 do
			local a = 0.7 + n * 0.94
			local q = salle * CFrame.Angles(0, a, 0) * CFrame.new(0, 1.4, 16)
			B.cristaux(q, 2 + (n % 3) * 0.8, s.lumiere, 4)
			if n % 2 == 0 then
				local o = B.boule(0.3, q * CFrame.new(0, 3, 0), s.lumiere, "Neon", { solide = false })
				B.lumiere(o, s.lumiere, 34, 1.6)
			end
		end
		-- deux lanternes devant l'entrée : on la voit de loin
		for _, x in { -1, 1 } do
			local px, pz = c.x - c.gx * 10 - c.gz * x * 10, c.z - c.gz * 10 + c.gx * x * 10
			B.lanterne(CFrame.new(px, R.hauteur(px, pz) - 0.3, pz) * CFrame.Angles(0, cap, 0), s)
		end
		m:SetAttribute("Entree", Vector3.new(c.x, c.y, c.z))
	end
end

--------------------------------------------------------------------------------
-- Tyroliennes : d'un lieu perché vers un point plus bas, câble bien dégagé
--------------------------------------------------------------------------------

local function cable(a, b)
	local points = {}
	local creux = (b - a).Magnitude * 0.022
	for i = 0, 14 do
		local t = i / 14
		points[i + 1] = a:Lerp(b, t) - Vector3.new(0, creux * 4 * t * (1 - t), 0)
	end
	return points
end

function V.chercherTyros(R, voulu)
	local arrivees = {}
	for _, points in R.chemins do
		for i = 4, #points - 4, 5 do
			local p = points[i]
			if not p.pont then
				table.insert(arrivees, p)
			end
		end
	end
	-- départs : au bord des lieux, ou à côté d'un sentier en hauteur
	local departs = {}
	for _, l in R.def.lieux do
		if l.genre ~= "ville" then
			for k = 0, 15 do
				local a = k * math.pi / 8
				table.insert(
					departs,
					{ x = l.x + math.cos(a) * l.r * 0.95, z = l.z + math.sin(a) * l.r * 0.95, lieu = 90 }
				)
			end
		end
	end
	for _, points in R.chemins do
		for i = 4, #points - 4, 4 do
			local p, q = points[i], points[i + 1]
			local l = math.sqrt((q.x - p.x) ^ 2 + (q.z - p.z) ^ 2)
			for _, e in if p.pont or l < 0.1 then {} else { -14, 14 } do
				table.insert(departs, { x = p.x - (q.z - p.z) / l * e, z = p.z + (q.x - p.x) / l * e, lieu = 0 })
			end
		end
	end
	local trouvees = {}
	for _, depart0 in departs do
		local x, z = depart0.x, depart0.z
		local depart = Vector3.new(x, R.hauteur(x, z) + 11, z)
		local eau0 = R.niveauEau(x, z)
		if R.pente(x, z) > 0.7 or (eau0 and depart.Y < eau0 + 14) then
			continue
		end
		for _, p in arrivees do
			local d = math.sqrt((p.x - x) ^ 2 + (p.z - z) ^ 2)
			local chute = depart.Y - (p.y + 9)
			if d > 170 and d < 640 and chute > d * 0.06 and chute < d * 0.45 then
				-- à côté du sentier, pas au milieu
				local nx, nz = -(p.z - z) / d, (p.x - x) / d
				local fx, fz = p.x + nx * 13, p.z + nz * 13
				local arrivee = Vector3.new(fx, R.hauteur(fx, fz) + 9, fz)
				local libre, marge = math.abs(arrivee.Y - 9 - p.y) < 6 and R.pente(fx, fz) < 0.6, math.huge
				local eau = R.niveauEau(fx, fz)
				libre = libre and (not eau or arrivee.Y > eau + 11)
				for i, q in libre and cable(depart, arrivee) or {} do
					local m = q.Y - R.hauteur(q.X, q.Z)
					if i > 1 and i < 15 then
						marge = math.min(marge, m)
					end
					if i > 1 and i < 15 and m < (if i == 2 or i == 14 then 8.5 else 11) then
						libre = false
						break
					end
				end
				if libre then
					table.insert(
						trouvees,
						{ a = depart, b = arrivee, note = d + math.min(60, marge) * 6 + depart0.lieu }
					)
				end
			end
		end
	end
	table.sort(trouvees, function(a, b)
		return if a.note == b.note then a.a.X < b.a.X else a.note > b.note
	end)
	local gardees = {}
	-- une bosse peut se cacher entre deux points : contrôle fin, seulement pour les câbles retenus
	local function degagee(t)
		local points = cable(t.a, t.b)
		for i = 1, 14 do
			for k = 1, 5 do
				local q = points[i]:Lerp(points[i + 1], k / 6)
				if q.Y - R.hauteur(q.X, q.Z) < 8.2 then
					return false
				end
			end
		end
		return true
	end
	for _, t in trouvees do
		if #gardees >= voulu then
			break
		end
		local libre = true
		for _, g in gardees do
			libre = libre and (g.b - t.b).Magnitude > 160 and (g.a - t.a).Magnitude > 320
		end
		if libre and degagee(t) then
			table.insert(gardees, t)
		end
	end
	return gardees
end

function V.tyroliennes(R, s, monde)
	local d = dossier("Tyroliennes", monde)
	for k, t in V.chercherTyros(R, R.def.tyroliennes or 0) do
		B.dans(d)
		local points = cable(t.a, t.b)
		local m = B.modele("Tyrolienne" .. k, function()
			local prise
			for n, bout in { { t.a, t.b, 11 }, { t.b, t.a, 9 } } do
				local ici, vers, haut = bout[1], bout[2], bout[3]
				local o =
					CFrame.lookAt(Vector3.new(ici.X, ici.Y - haut, ici.Z), Vector3.new(vers.X, ici.Y - haut, vers.Z))
				for _, x in { -1, 1 } do
					B.piece(
						{ 0.9, haut + 5, 0.9 },
						o * CFrame.new(x * 3.4, haut / 2 - 1.6, 2) * CFrame.Angles(0, 0, x * 0.12),
						s.bois,
						"Wood"
					)
				end
				B.piece({ 7.6, 0.9, 0.9 }, o * CFrame.new(0, haut + 0.2, 2), s.bois, "Wood")
				local plancher = B.piece({ 9, 0.8, 9 }, o * CFrame.new(0, 0.2, 5), B.nuance(s.bois, 1.15), "WoodPlanks")
				B.piece({ 2.6, 2, 0.14 }, o * CFrame.new(3.6, 6, 1.3), s.accent, "Carpet", { solide = false })
				if n == 1 then
					prise = B.piece({ 1.4, 1.4, 1.4 }, o * CFrame.new(3.2, 3.6, 3), s.accent, "SmoothPlastic")
				end
				plancher.Name = "Plancher"
			end
			for i = 1, #points - 1 do
				B.barre(points[i], points[i + 1], 0.24, { 60, 60, 64 }, "Metal", { solide = false })
			end
			return prise
		end)
		for i, p in points do
			m:SetAttribute("P" .. i, p)
		end
	end
end

--------------------------------------------------------------------------------
-- Pierres chantantes et amarres des barques (places : Parcours.merveilles)
--------------------------------------------------------------------------------

local NOTES = { { 255, 120, 110 }, { 255, 204, 100 }, { 130, 226, 140 }, { 110, 190, 255 }, { 206, 140, 255 } }

function V.pierres(R, s, monde)
	local c = R.merveilles.cercle
	if not c then
		return
	end
	local d = dossier("Pierres", monde)
	B.dans(d)
	local pierre = B.nuance(s.pierre, 0.86)
	B.modele("Autel", function()
		local o = CFrame.new(c.x, c.y, c.z)
		return B.objet("Table", o, { g = "autel", couleur = B.nuance(s.pierre, 1.05) }, function()
			B.colonne(7, 1.4, o * CFrame.new(0, -0.9, 0), pierre, "Cobblestone")
			local table_ = B.colonne(3.6, 2.6, o * CFrame.new(0, 0.4, 0), B.nuance(s.pierre, 1.05), "Slate")
			B.colonne(2.4, 0.16, o * CFrame.new(0, 3, 0), s.lumiere, "Neon", { solide = false, transparence = 0.3 })
			return table_
		end, nil, true)
	end)
	for k = 1, 5 do
		local a = k * math.pi * 2 / 5
		local x, z = c.x + math.sin(a) * 15, c.z - math.cos(a) * 15
		local o = CFrame.new(x, R.hauteur(x, z), z) * CFrame.Angles(0, -a, 0)
		local haut = 9 + k * 1.1
		local plan =
			{ g = "menhir", haut = haut * 1.2 - 1.2, large = 2.3, epais = 1.25, couleur = s.pierre, graine = k }
		local m = B.modele("Pierre" .. k, function()
			local socle = B.piece({ 4.4, haut * 0.62, 2.8 }, o * CFrame.new(0, haut * 0.31 - 1.2, 0), pierre, "Slate")
			B.piece(
				{ 3.7, haut * 0.5, 2.3 },
				o * CFrame.new(0.15, haut * 0.8 - 1.2, 0) * CFrame.Angles(0.03, 0.06, 0.05),
				B.nuance(s.pierre, 0.93),
				"Slate"
			)
			B.piece(
				{ 2.4, haut * 0.22, 1.7 },
				o * CFrame.new(0.4, haut * 1.1 - 1.2, 0) * CFrame.Angles(0, 0.1, 0.14),
				B.nuance(s.pierre, 0.98),
				"Slate"
			)
			for n = 0, k - 1 do -- la note se compte aussi en traits, pas seulement en couleur
				local rune = B.piece(
					{ 1.6 - (n % 2) * 0.5, 0.28, 0.2 },
					o * CFrame.new(0, 2 + n * 0.8, 1.42),
					NOTES[k],
					"Neon",
					{ solide = false, transparence = 0.75 }
				)
				rune.Name = "Rune"
			end
			return socle
		end)
		B.habiller(m, o, plan, nil, true)
	end
end

function V.amarres(R, s, monde)
	local d = dossier("Amarres", monde)
	for k, a in R.merveilles.amarres do
		B.dans(d)
		local o = CFrame.lookAt(Vector3.new(a.x, a.eau + 1.6, a.z), Vector3.new(a.x + a.dx, a.eau + 1.6, a.z + a.dz))
		local m = B.modele("Amarre" .. k, function()
			for n = 0, 7 do
				B.piece(
					{ 6, 0.5, 2.8 },
					o * CFrame.new(0, 0, 3 - n * 3),
					B.nuance(s.bois, 1 + n % 3 * 0.07),
					"WoodPlanks"
				)
			end
			for _, x in { -2.8, 2.8 } do
				for _, z in { 0, -9, -18 } do
					B.colonne(0.7, 14, o * CFrame.new(x, -11.6, z), B.nuance(s.bois, 0.8), "Wood")
				end
			end
			-- la terre est parfois plus haute que l'eau : quelques marches
			local marches = math.max(0, math.ceil((a.y - a.eau - 1.6) / 1.1))
			for n = 1, marches do
				B.piece({ 6, 1.2, 2 }, o * CFrame.new(0, n * 1.05 - 0.4, 4.4 + n * 1.7), s.bois, "WoodPlanks")
			end
			B.lanterne(o * CFrame.new(-2.2, 0.2, -17), s)
			local bitte = B.colonne(1, 2.4, o * CFrame.new(2.2, 0.2, -16), B.nuance(s.bois, 0.7), "Wood")
			B.barque(o * CFrame.new(6.4, -2.05, -14), s)
			return bitte
		end)
		m:SetAttribute("Depart", Vector3.new(a.x + a.dx * 32, a.eau, a.z + a.dz * 32))
		m:SetAttribute("Vers", Vector3.new(a.dx, 0, a.dz))
	end
end

--------------------------------------------------------------------------------
-- Bateaux de pêche au mouillage, dans l'eau franche près des lieux du bord de mer
--------------------------------------------------------------------------------

V.BATEAUX = 6 -- dans un monde de pêche ; ailleurs, `bateaux` dans la définition (0 par défaut)
local COQUES = {
	{ { 58, 116, 164 }, { 240, 196, 84 } },
	{ { 196, 74, 60 }, { 246, 240, 226 } },
	{ { 70, 142, 118 }, { 236, 128, 70 } },
	{ { 238, 232, 214 }, { 52, 104, 156 } },
	{ { 232, 172, 72 }, { 60, 92, 120 } },
}

-- Où mouillent-ils ? Assez d'eau sous la coque, loin des ponts, des pontons et des trajets des voiliers.
function V.mouillages(R, large, jetees)
	local def, N, liste = R.def, R.N, {}
	local nombre = def.bateaux or (if def.mode == "peche" then V.BATEAUX else 0)
	if not def.mer or nombre == 0 then
		return liste
	end
	local function libre(x, z)
		for k = 0, 7 do -- le bateau tourne sur son ancre : tout le cercle doit être en eau
			local a = k * math.pi / 4
			local px, pz = x + math.cos(a) * 13, z + math.sin(a) * 13
			if R.hauteur(px, pz) > def.mer - 4 or R.niveauEau(px, pz) ~= def.mer then
				return false
			end
		end
		for _, points in R.chemins do -- ponts et sentiers
			for k = 1, #points do
				if (points[k].x - x) ^ 2 + (points[k].z - z) ^ 2 < 32 ^ 2 then
					return false
				end
			end
		end
		for _, a in R.merveilles.amarres do
			if (a.x + a.dx * 20 - x) ^ 2 + (a.z + a.dz * 20 - z) ^ 2 < 45 ^ 2 then
				return false
			end
		end
		for _, p in R.merveilles.perles do
			if (p.x - x) ^ 2 + (p.z - z) ^ 2 < 24 ^ 2 then
				return false
			end
		end
		for _, j in jetees do
			for d = 0, j.long, 10 do
				local q = j.cf * CFrame.new(0, 0, -d)
				if (q.X - x) ^ 2 + (q.Z - z) ^ 2 < 24 ^ 2 then
					return false
				end
			end
		end
		for k = 1, 3 do
			local v = large:GetAttribute("L" .. k)
			if v and math.abs(math.sqrt((v.X - x) ^ 2 + (v.Z - z) ^ 2) - v.Y) < 34 then
				return false
			end
		end
		for _, b in liste do
			if (b.x - x) ^ 2 + (b.z - z) ^ 2 < 46 ^ 2 then
				return false
			end
		end
		return true
	end
	for tour = 1, 3 do -- d'abord un par lieu, puis un deuxième, puis un troisième
		for rang, l in def.lieux do
			for essai = 1, 60 do
				if #liste >= nombre then
					return liste
				end
				local a = N.hasard(essai, rang * 7 + tour, 141) * 2 * math.pi
				local d = l.r + 24 + N.hasard(essai, rang * 7 + tour, 142) * 90
				local x, z = l.x + math.cos(a) * d, l.z + math.sin(a) * d
				if libre(x, z) then
					local cap = N.hasard(essai, rang * 7 + tour, 143) * 0.9 -- tous à peu près face au même vent
					table.insert(liste, { x = x, z = z, cap = cap })
					break
				end
			end
		end
	end
	return liste
end

function V.bateaux(R, s, monde, jetees)
	local d = dossier("Bateaux", monde)
	for k, b in V.mouillages(R, monde.Large, jetees) do
		B.dans(d)
		local t = COQUES[(k - 1) % #COQUES + 1]
		local o = CFrame.new(b.x, R.def.mer - 0.9, b.z) * CFrame.Angles(0, b.cap, 0)
		B.objet("Pointu", o, { g = "pointu", couleur = t[1], accent = t[2], graine = k }, function()
			B.piece({ 5, 2.6, 13 }, o * CFrame.new(0, 1.5, 1.5), t[1], "WoodPlanks")
			B.piece({ 2.6, 2.4, 4 }, o * CFrame.new(0, 1.8, -6.6), t[1], "WoodPlanks")
			B.piece({ 3, 3.2, 3.8 }, o * CFrame.new(0, 4.2, 0.6), { 244, 240, 228 }, "WoodPlanks")
			B.piece({ 3.8, 0.3, 5 }, o * CFrame.new(0, 5.9, 0.4), t[2], "WoodPlanks")
			B.colonne(0.2, 10.4, o * CFrame.new(0, 2, 3.4), s.bois, "Wood")
		end)
	end
end

--------------------------------------------------------------------------------
-- Points notés pour les écrans : courants d'air chaud, trajets des voiliers
--------------------------------------------------------------------------------

function V.reperes(R, monde)
	local def, N = R.def, R.N
	local chauds, large = dossier("Thermiques", monde), dossier("Large", monde)
	local n, essai = 0, 0
	local places = {}
	while n < (def.thermiques or 0) and essai < 4000 do
		essai += 1
		local x, z =
			(N.hasard(essai, 21, 95) - 0.5) * def.taille * 0.78, (N.hasard(essai, 22, 96) - 0.5) * def.taille * 0.78
		local loin = R.degagement(x, z)
		local libre = loin > 20 and loin < 260
		for _, p in places do
			libre = libre and (p - Vector3.new(x, 0, z)).Magnitude > 520
		end
		if libre then
			n += 1
			table.insert(places, Vector3.new(x, 0, z))
			local eau = R.niveauEau(x, z)
			chauds:SetAttribute("T" .. n, Vector3.new(x, math.max(R.hauteur(x, z), eau or -math.huge), z))
		end
	end
	n, essai = 0, 0
	while def.mer and n < 3 and essai < 3000 do
		essai += 1
		local r = 70 + N.hasard(essai, 31, 97) * 110
		local x, z =
			(N.hasard(essai, 32, 98) - 0.5) * (def.taille - 2 * r - 80),
			(N.hasard(essai, 33, 99) - 0.5) * (def.taille - 2 * r - 80)
		local libre = true
		for k = 0, 23 do
			local a = k * math.pi / 12
			for _, e in { -16, 0, 16 } do
				local px, pz = x + math.cos(a) * (r + e), z + math.sin(a) * (r + e)
				libre = libre and R.hauteur(px, pz) < def.mer - 7 and R.niveauEau(px, pz) == def.mer
			end
		end
		for k = 1, n do
			local v = large:GetAttribute("L" .. k)
			libre = libre and (v.X - x) ^ 2 + (v.Z - z) ^ 2 > 500 ^ 2
		end
		if libre then
			n += 1
			large:SetAttribute("L" .. n, Vector3.new(x, r, z)) -- Y = rayon du trajet
		end
	end
end

--------------------------------------------------------------------------------
-- Moulin : la tour est fixe, les ailes tournent chez chaque joueur
--------------------------------------------------------------------------------

function V.moulin(o, s, tournants)
	B.emprise(o, 8.5, 13, 8.5)
	local plan = { g = "moulin", mur = s.mur, bois = s.bois, pierre = s.pierre, toit = s.toit }
	B.objet("Moulin", o, plan, function()
		B.colonne(8, 2, o * CFrame.new(0, -0.6, 0), s.pierre, s.pierreM)
		for k = 0, 8 do
			B.colonne(7.2 - k * 0.36, 3.1, o * CFrame.new(0, 1.2 + k * 3, 0), s.mur, s.murM)
		end
		B.colonne(4.9, 0.6, o * CFrame.new(0, 28.6, 0), s.bois, "Wood")
		B.cone(o * CFrame.new(0, 29.1, 0), 5.3, 7.4, s.toit, s.toitM or "Slate")
		for n = 0, 11 do -- galerie de bois à mi-hauteur
			local q = o * CFrame.Angles(0, n * math.pi / 6, 0)
			B.piece({ 4.7, 0.3, 2.4 }, q * CFrame.new(0, 11, -7.3), B.nuance(s.bois, 1.1), "WoodPlanks")
			B.piece({ 0.25, 2.4, 0.25 }, q * CFrame.new(0, 12.3, -8.3), s.bois, "Wood", { solide = false })
			B.piece({ 4.5, 0.2, 0.2 }, q * CFrame.new(0, 13.4, -8.3), s.bois, "Wood", { solide = false })
		end
		B.piece({ 3.4, 6, 0.8 }, o * CFrame.new(0, 4.2, -6.9), s.bois, "WoodPlanks")
		B.piece({ 1.2, 1.2, 5 }, o * CFrame.new(0, 26, -5.6), B.nuance(s.bois, 0.8), "Wood")
	end)
	for k = 0, 2 do
		local r = 7.2 - (2 + k * 2.4) * 0.36
		B.piece(
			{ 1.8, 2.4, 0.5 },
			o * CFrame.Angles(0, k * 2.2 + 0.5, 0) * CFrame.new(0, 9 + k * 7, -r),
			s.verre or { 255, 220, 160 },
			"Glass",
			{ solide = false, nom = "Vitre" }
		)
	end
	B.dans(tournants)
	local axe = o * CFrame.new(0, 26, -8.4)
	local m = B.modele("Ailes", function()
		local moyeu = B.piece({ 2, 2, 1.4 }, axe, B.nuance(s.bois, 0.7), "Wood", { solide = false })
		for k = 0, 3 do
			local q = axe * CFrame.Angles(0, 0, k * math.pi / 2)
			B.piece({ 0.6, 19, 0.5 }, q * CFrame.new(0, 9.6, 0), s.bois, "Wood", { solide = false })
			B.piece({ 2.6, 13, 0.1 }, q * CFrame.new(1.5, 12, 0.12), { 226, 216, 192 }, "Carpet", { solide = false })
			B.piece({ 0.2, 15.6, 0.24 }, q * CFrame.new(4, 11, 0), s.bois, "Wood", { solide = false })
			for n = 0, 8 do -- treillis
				B.piece({ 4.4, 0.2, 0.24 }, q * CFrame.new(2, 3.4 + n * 1.9, 0), s.bois, "Wood", { solide = false })
			end
		end
		return moyeu
	end)
	m:SetAttribute("Base", axe)
	m:SetAttribute("Axe", Vector3.new(0, 0, 0.5)) -- radians par seconde autour de chaque axe
end

-- Chevalement au-dessus d'une veine : la tour est fixe, sa roue tourne. Rien ne barre le passage entre ses pieds.
function V.chevalement(o, s, couleur, tournants)
	B.emprise(o, 6.5, 6.5, 6.5)
	local plan = { g = "chevalement", bois = s.bois, pierre = s.pierre, couleur = couleur }
	B.objet("Chevalement", o, plan, function()
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local bas, haut = o * CFrame.new(x * 5, -0.6, z * 5), o * CFrame.new(x * 2.4, 33, z * 2.4)
				B.barre(bas.Position, haut.Position, 1, s.bois, "Wood")
			end
			local bas, haut = o * CFrame.new(x * 4.4, -0.6, 13.5), o * CFrame.new(x * 2.3, 34, 2.4)
			B.barre(bas.Position, haut.Position, 1, s.bois, "Wood")
		end
		B.colonne(3.6, 1.6, o * CFrame.new(0, -0.3, 0), s.pierre, s.pierreM)
		B.piece({ 7, 0.4, 7.4 }, o * CFrame.new(0, 33.7, 0), s.bois, "WoodPlanks")
		B.piece({ 4.4, 3.6, 2.6 }, o * CFrame.new(0, 1.8, 11.8), B.nuance(s.bois, 0.9), "WoodPlanks")
	end)
	B.dans(tournants)
	local axe = o * CFrame.new(0, 36.2, 0)
	local m = B.modele("Molette", function()
		return B.piece({ 0.8, 6.4, 6.4 }, axe, { 86, 84, 90 }, "Metal", { solide = false, forme = "Cylinder" })
	end)
	B.souder(B.habiller(m, axe, { g = "molette", couleur = couleur }))
	m:SetAttribute("Base", m.PrimaryPart.CFrame)
	m:SetAttribute("Axe", Vector3.new(0.8, 0, 0))
end

--------------------------------------------------------------------------------
-- Silhouettes au loin, animées chez chaque joueur
--------------------------------------------------------------------------------

-- Marchand ambulant : charrette bâchée, trois caisses d'offres devant, et lui à côté. Avant = -Z.
function V.marchand(o, s)
	return B.modele("marchand", function()
		local bois = B.nuance(s.bois, 0.95)
		local plateau = B.objet("Charrette", o, { g = "charrette", bois = s.bois, couleur = s.accent }, function()
			local fond = B.piece({ 11, 0.6, 5 }, o * CFrame.new(0, 2.6, 1.6), bois, "WoodPlanks")
			for _, z in { -0.8, 4 } do
				B.piece({ 11, 1.2, 0.3 }, o * CFrame.new(0, 3.3, z), B.nuance(s.bois, 1.15), "WoodPlanks")
			end
			for _, x in { -5.9, 5.9 } do -- roues : jante, moyeu, rayons
				local c = o * CFrame.new(x, 1.9, 1.6)
				for n = 0, 11 do
					B.piece(
						{ 0.4, 1.06, 0.36 },
						c * CFrame.Angles(n * math.pi / 6, 0, 0) * CFrame.new(0, 0, 1.75),
						B.nuance(s.bois, 0.7),
						"Wood"
					)
				end
				for n = 0, 3 do
					B.piece({ 0.24, 3.4, 0.24 }, c * CFrame.Angles(n * math.pi / 4, 0, 0), bois, "Wood")
				end
				B.boule(0.42, c, B.nuance(s.bois, 0.6), "Wood")
			end
			for _, x in { -5, 5 } do
				for _, z in { -0.8, 4 } do
					B.barre(
						(o * CFrame.new(x, 2.8, z)).Position,
						(o * CFrame.new(x, 8.6, z)).Position,
						0.3,
						bois,
						"Wood"
					)
				end
			end
			for n = 0, 5 do -- bâche rayée, légèrement bombée
				local x = -5 + n * 2
				local c = if n % 2 == 0 then s.accent else { 246, 238, 220 }
				B.piece({ 2.02, 0.2, 3.4 }, o * CFrame.new(x, 8.9, 0) * CFrame.Angles(0.28, 0, 0), c, "Carpet")
				B.piece({ 2.02, 0.2, 3.4 }, o * CFrame.new(x, 8.9, 3.2) * CFrame.Angles(-0.28, 0, 0), c, "Carpet")
				B.piece({ 2.02, 1, 0.16 }, o * CFrame.new(x, 7.9, -1.66), c, "Carpet")
			end
			return fond
		end)
		for k, t in { { -3.6, { 226, 92, 150 } }, { 0, { 96, 190, 104 } }, { 3.6, { 250, 190, 80 } } } do
			local c = o * CFrame.new(t[1], 0, -2.6)
			B.piece(
				{ 2.8, 2, 2.2 },
				c * CFrame.new(0, 1, 0),
				B.nuance(s.bois, 1.1),
				"WoodPlanks",
				{ nom = "Offre" .. k }
			)
			for n = 0, 2 do -- fioles colorées
				local f = c * CFrame.new(-0.8 + n * 0.8, 2.1, (n % 2) * 0.4 - 0.2)
				B.colonne(0.3, 0.7, f, t[2], "Glass")
				B.colonne(0.13, 0.35, f * CFrame.new(0, 0.7, 0), { 120, 86, 56 }, "Wood")
			end
		end
		for n = 0, 3 do -- ballots
			local t = B.nuance({ 196, 150, 104 }, 0.85 + n * 0.1)
			B.piece(
				{ 1.9, 1.5, 2 },
				o * CFrame.new(-3.6 + n * 2.4, 3.7, 2.2) * CFrame.Angles(0, n * 0.4, 0),
				t,
				"Carpet"
			)
		end
		local lampe = B.boule(0.42, o * CFrame.new(0, 7.3, -1), s.lumiere, "Neon")
		B.lumiere(lampe, s.lumiere, 22, 1.4)
		-- le marchand : manteau long, chapeau à large bord
		local p = o * CFrame.new(6.6, 0, -3) * CFrame.Angles(0, 0.35, 0)
		B.personnage("Bonhomme", p, {
			peau = { 198, 150, 116 },
			haut = { 96, 62, 108 },
			bas = { 60, 46, 66 },
			cheveux = { 206, 202, 196 },
			manteau = { 82, 52, 94 },
			chemise = { 226, 206, 150 },
			chapeau = { 78, 52, 44 },
			coiffure = 4,
			age = 1,
			sac = 1,
			carrure = 1.08,
		})
		return plateau
	end)
end

function V.lointain(game, def)
	local d = dossier("Lointain", game:GetService("ReplicatedStorage"))
	local o = CFrame.new(0, 0, 0)
	local s = def.style
	for k, c in
		{
			{ { 214, 74, 62 }, { 246, 226, 180 } },
			{ { 62, 122, 188 }, { 250, 206, 96 } },
			{ { 96, 150, 92 }, { 244, 240, 228 } },
		}
	do
		B.dans(d)
		local ballon = B.modele("ballon" .. k, function()
			local centre = B.boule(12, o * CFrame.new(0, 26, 0), c[1], "Carpet")
			for n = 0, 7 do -- fuseaux de couleur, puis le col resserré
				B.boule(9.4, o * CFrame.Angles(0, n * math.pi / 4, 0) * CFrame.new(0, 26, 3.3), c[n % 2 + 1], "Carpet")
			end
			for n = 0, 5 do
				B.colonne(9 - n * 1.25, 1.7, o * CFrame.new(0, 17.4 - n * 1.6, 0), c[n % 2 + 1], "Carpet")
			end
			B.piece({ 3.6, 2.8, 3.6 }, o * CFrame.new(0, 1.4, 0), { 150, 108, 66 }, "WoodPlanks")
			for _, x in { -1.6, 1.6 } do
				for _, z in { -1.6, 1.6 } do
					B.barre(Vector3.new(x, 2.6, z), Vector3.new(x * 1.3, 9.6, z * 1.3), 0.16, { 90, 74, 60 }, "Carpet")
				end
			end
			local flamme = B.boule(0.7, o * CFrame.new(0, 7.4, 0), { 255, 170, 80 }, "Neon")
			B.lumiere(flamme, { 255, 180, 100 }, 30, 1.4)
			return centre
		end)
		B.souder(B.habiller(ballon, o, { g = "ballon", couleur = c[1], autre = c[2] }, nil, true))
	end
	local montures = game:GetService("ServerStorage").Montures
	B.dans(montures)
	local barque = B.modele("barque", function(m)
		B.barqueSimple(o, s)
		for _, x in { -1, 1 } do -- rames
			B.barre(Vector3.new(x * 1.6, 2.2, 0.2), Vector3.new(x * 5.4, 0.2, 1.4), 0.2, s.bois, "Wood")
			B.piece({ 0.16, 0.8, 1.9 }, o * CFrame.new(x * 5.7, 0.1, 1.5), B.nuance(s.bois, 1.2), "Wood")
		end
		return m:GetChildren()[1]
	end)
	B.souder(B.habiller(barque, o, { g = "barque", couleur = B.nuance(s.bois, 1.1), rames = 1 }), false)
	B.dans(montures)
	B.souder(V.marchand(o, s))
	B.dans(d)
	local voilier = B.modele("voilier", function()
		local coque = B.piece({ 6, 2.6, 18 }, o * CFrame.new(0, 0.6, 0), B.nuance(s.bois, 0.9), "WoodPlanks")
		for _, x in { -1, 1 } do
			B.piece(
				{ 0.8, 2.6, 7.6 },
				o * CFrame.new(x * 1.6, 0.8, -12) * CFrame.Angles(0, -x * 0.42, 0),
				B.nuance(s.bois, 0.85),
				"WoodPlanks"
			)
		end
		B.piece({ 5.2, 0.3, 17 }, o * CFrame.new(0, 2, 0), B.nuance(s.bois, 1.3), "WoodPlanks")
		B.colonne(0.32, 26, o * CFrame.new(0, 1.8, -2), s.bois, "Wood")
		for n = 0, 6 do -- voile triangulaire en bandes
			B.piece(
				{ 0.16, 3.2, 11 - n * 1.5 },
				o * CFrame.new(0.5 + math.sin(n * 0.5) * 0.5, 6 + n * 3.05, 3.8 - n * 0.75),
				if n == 2 then s.accent else { 246, 242, 230 },
				"Carpet"
			)
		end
		for n = 0, 4 do
			B.piece(
				{ 0.14, 3, 6.4 - n * 1.2 },
				o * CFrame.new(0.4, 5.6 + n * 2.9, -6.2 + n * 0.65),
				{ 238, 234, 222 },
				"Carpet"
			)
		end
		return coque
	end)
	B.souder(B.habiller(voilier, o, { g = "voilier", couleur = B.nuance(s.bois, 1.1), accent = s.accent }))
	if def.mode == "ville" then
		for k, c in
			{ { 224, 226, 230 }, { 58, 92, 140 }, { 196, 60, 54 }, { 60, 64, 70 }, { 240, 196, 72 }, { 90, 140, 110 } }
		do
			local v = B.voiture(o, c, k ~= 3)
			v.Name = "auto" .. k
			B.souder(v)
		end
	end
end

--------------------------------------------------------------------------------
-- Saisons : quatre décors prêts, un seul sorti par le serveur selon la date
--------------------------------------------------------------------------------

local SAISONS = {}

function SAISONS.noel(o, s)
	for k = 0, 6 do
		B.colonne(7 - k * 0.95, 2.6, o * CFrame.new(0, 3 + k * 2.5, 0), { 38, 92 + k * 4, 58 }, "Grass", {
			solide = k == 0,
		})
		for n = 0, 6 - math.floor(k / 2) do
			local a = n * 0.95 + k * 0.6
			local c = ({ { 236, 62, 62 }, { 255, 206, 96 }, { 90, 160, 255 }, { 250, 250, 250 } })[(n + k) % 4 + 1]
			B.boule(
				0.42,
				o * CFrame.Angles(0, a, 0) * CFrame.new(0, 3.1 + k * 2.5, -(6.9 - k * 0.95)),
				c,
				"Neon",
				{ solide = false }
			)
		end
	end
	B.colonne(0.9, 3.4, o, s.bois, "Wood")
	local etoile = B.boule(0.9, o * CFrame.new(0, 21.4, 0), { 255, 224, 120 }, "Neon", { solide = false })
	B.lumiere(etoile, { 255, 220, 150 }, 46, 2)
	for k, c in { { 214, 58, 62 }, { 70, 130, 210 }, { 96, 170, 100 }, { 232, 186, 80 } } do
		local q = o * CFrame.Angles(0, k * 1.4, 0) * CFrame.new(0, 0, -5.6) * CFrame.Angles(0, k, 0)
		local t = 1.4 + (k % 3) * 0.5
		B.piece({ t, t, t }, q * CFrame.new(0, t / 2, 0), c, "Carpet")
		B.piece({ t + 0.06, t + 0.06, 0.3 }, q * CFrame.new(0, t / 2, 0), { 250, 246, 236 }, "Carpet")
	end
end

function SAISONS.halloween(o)
	local function citrouille(q, r)
		for k = 0, 5 do
			B.boule(
				r * 0.72,
				q * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(0, r * 0.7, -r * 0.42),
				if k % 2 == 0 then { 232, 122, 38 } else { 218, 106, 32 },
				"SmoothPlastic"
			)
		end
		B.colonne(r * 0.14, r * 0.5, q * CFrame.new(0, r * 1.36, 0), { 84, 112, 56 }, "Wood")
		for _, x in { -0.34, 0.34 } do
			B.piece(
				{ r * 0.26, r * 0.26, 0.2 },
				q * CFrame.new(x * r, r * 0.92, -r * 1.12) * CFrame.Angles(0, 0, 0.78),
				{ 255, 214, 90 },
				"Neon",
				{ solide = false }
			)
		end
		local bouche = B.piece(
			{ r * 0.8, r * 0.18, 0.2 },
			q * CFrame.new(0, r * 0.5, -r * 1.12),
			{ 255, 214, 90 },
			"Neon",
			{
				solide = false,
			}
		)
		B.lumiere(bouche, { 255, 160, 60 }, 10 + r * 5, 1.6)
	end
	citrouille(o, 4)
	for k = 0, 4 do
		citrouille(o * CFrame.Angles(0, 0.7 + k * 1.26, 0) * CFrame.new(0, 0, -6.6) * CFrame.Angles(0, math.pi, 0), 1.2)
	end
end

function SAISONS.printemps(o)
	local COULEURS = { { 246, 150, 180 }, { 255, 224, 120 }, { 180, 150, 240 }, { 250, 250, 252 }, { 250, 170, 120 } }
	for k = 0, 10 do -- arceau fleuri
		local a = k * math.pi / 10
		local q = o * CFrame.new(math.cos(a) * 6, math.sin(a) * 9, 0)
		B.boule(1.05, q, { 92, 146, 78 }, "Grass", { solide = false })
		B.boule(0.6, q * CFrame.new(0, 0.3, -0.7), COULEURS[k % 5 + 1], "Carpet", { solide = false })
		B.boule(0.6, q * CFrame.new(0.3, -0.3, 0.7), COULEURS[(k + 2) % 5 + 1], "Carpet", { solide = false })
	end
	for k = 0, 13 do
		local q = o * CFrame.Angles(0, k * 0.449, 0) * CFrame.new(0, 0, -6 - (k % 3))
		B.colonne(0.1, 1.5, q, { 90, 150, 80 }, "Grass", { solide = false })
		B.boule(0.46, q * CFrame.new(0, 1.7, 0), COULEURS[k % 5 + 1], "Carpet", { solide = false })
	end
end

function SAISONS.ete(o, s)
	for k, c in { { 236, 92, 84 }, { 84, 162, 220 }, { 250, 196, 84 } } do
		local q = o * CFrame.Angles(0, k * 2.09, 0) * CFrame.new(0, 0, -5)
		B.colonne(0.18, 8, q, { 240, 236, 226 }, "Wood")
		for n = 0, 7 do
			B.piece(
				{ 2.7, 0.14, 3.6 },
				q
					* CFrame.new(0, 7.8, 0)
					* CFrame.Angles(0, n * math.pi / 4, 0)
					* CFrame.Angles(-0.24, 0, 0)
					* CFrame.new(0, 0, -1.8),
				if n % 2 == 0 then c else { 250, 246, 236 },
				"Carpet",
				{ solide = false }
			)
		end
		B.piece({ 2.6, 0.4, 5 }, q * CFrame.new(3, 0.9, 0), s.bois, "WoodPlanks")
		B.piece({ 2.6, 0.4, 2.6 }, q * CFrame.new(3, 1.9, 3.2) * CFrame.Angles(-0.8, 0, 0), s.bois, "WoodPlanks")
	end
end

-- `place` : repère libre au sol près du départ.
function V.saisons(game, place, s)
	local d = dossier("Saisons", game:GetService("ServerStorage"))
	for nom, f in SAISONS do
		local m = dossier(nom, d)
		B.dans(m)
		f(place, s)
	end
end

return V
