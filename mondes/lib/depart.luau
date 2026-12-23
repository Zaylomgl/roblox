--[[
	Où le joueur apparaît. L'endroit voulu par la définition peut être pris par une tente, un étal ou un
	banc : on garde alors la place libre la plus proche, avec du recul derrière lui pour la caméra.
]]

local roblox = require("@lune/roblox")

local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3

local D = {}

local HAUTEURS = { 1.5, 3.5, 6 } -- des genoux au-dessus de la tête
local PLACES_AU_FEU = 12

-- Tout ce qui se voit ou se touche à moins de `loin` : { pièce, x, z, rayon, sommet }
function D.pieces(monde, x: number, z: number, loin: number)
	local liste = {}
	for _, p in monde:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Depart" and (p.Transparency < 0.9 or p.CanCollide) then
			local c, t = p.CFrame, p.Size
			local o, r = c.Position, t.Magnitude / 2
			if (o.X - x) ^ 2 + (o.Z - z) ^ 2 < (r + loin) ^ 2 then
				local h = math.abs(c.RightVector.Y) * t.X
					+ math.abs(c.UpVector.Y) * t.Y
					+ math.abs(c.LookVector.Y) * t.Z
				table.insert(liste, { p, o.X, o.Z, r, o.Y + h / 2 })
			end
		end
	end
	return liste
end

-- Distance entre un joueur debout en (x, y, z) et la pièce la plus proche, jusqu'à `loin`. Ce qui reste
-- sous ses genoux (dalle, seuil) est un sol.
function D.vide(pieces, x: number, y: number, z: number, loin: number): number
	for _, q in pieces do
		if q[5] > y + 1 and (q[2] - x) ^ 2 + (q[3] - z) ^ 2 < (q[4] + loin) ^ 2 then
			local s = q[1].Size / 2
			for _, h in HAUTEURS do
				local l = q[1].CFrame:PointToObjectSpace(Vector3.new(x, y + h, z))
				local dx, dy, dz = math.abs(l.X) - s.X, math.abs(l.Y) - s.Y, math.abs(l.Z) - s.Z
				loin = math.min(loin, math.sqrt(math.max(0, dx) ^ 2 + math.max(0, dy) ^ 2 + math.max(0, dz) ^ 2))
			end
		end
	end
	return loin
end

-- Dans combien de directions sur 24 la caméra, derrière un joueur debout en (x, y, z), serait-elle arrêtée
-- à moins de 8 studs ? Elle viendrait alors se coller à sa tête (vu dans Studio, volcan, 23/12/2026).
function D.cameraBloquee(R, pieces, x: number, y: number, z: number, enVille: boolean): number
	local bloquees = 0
	for k = 0, 23 do
		local a = k * math.pi / 12
		for t = 1, 8, 0.5 do
			local px, py, pz = x + math.cos(a) * t, y + 5 + 0.32 * t, z + math.sin(a) * t
			local touche = not enVille and R.hauteur(px, pz) > py
			for _, q in if touche then {} else pieces do
				if q[5] > py and (q[2] - px) ^ 2 + (q[3] - pz) ^ 2 < q[4] ^ 2 then
					local p = q[1]
					local l, s = p.CFrame:PointToObjectSpace(Vector3.new(px, py, pz)), p.Size / 2
					if math.abs(l.X) < s.X and math.abs(l.Y) < s.Y and math.abs(l.Z) < s.Z then
						touche = p.CanCollide and p.Transparency < 0.25
						if touche then
							break
						end
					end
				end
			end
			if touche then
				bloquees += 1
				break
			end
		end
	end
	return bloquees
end

-- Où l'on arrive en voyageant par la carte : près de la balise, mais jamais le dos contre un mur.
function D.arrivees(R, monde)
	for _, balise in monde.Balises:GetChildren() do
		local l = R.lieux[string.sub(balise.Name, #"Balise_" + 1)]
		local a, b = balise:GetAttribute("Arrivee"), balise.PrimaryPart.CFrame.Position
		local enVille = l.genre == "ville"
		local pieces = D.pieces(monde, b.X, b.Z, 40)
		local bas = a.Y - 3.4 -- le pied de la balise
		local mieux = D.cameraBloquee(R, pieces, a.X, a.Y - 3, a.Z, enVille)
		local face = math.atan2(a.Z - b.Z, a.X - b.X)
		for k = 0, if mieux > 0 then 119 else -1 do -- en s'éloignant peu à peu, d'abord devant la balise
			local loin, tour = 6 + k // 12 * 2, k % 12
			local angle = face + (if tour % 2 == 0 then 1 else -1) * (tour + 1) // 2 * math.pi / 6
			local x, z = b.X + math.cos(angle) * loin, b.Z + math.sin(angle) * loin
			local y, eau = if enVille then bas else R.hauteur(x, z), R.niveauEau(x, z)
			if
				(enVille or math.abs(y - bas) < 4 and R.pente(x, z) < 0.35 and not (eau and y < eau + 1))
				and D.vide(pieces, x, y, z, 2) >= 2
			then
				local n = D.cameraBloquee(R, pieces, x, y, z, enVille)
				if n < mieux then
					mieux = n
					balise:SetAttribute("Arrivee", Vector3.new(x, y + 3.4, z))
				end
			end
			if mieux == 0 then
				break
			end
		end
	end
end

function D.poser(R, monde)
	local def, d = R.def, R.lieux.depart
	local enVille = d.genre == "ville" -- une dalle recouvre le relief
	local voulu = def.apparition or { 0, d.r * 0.5 }
	local pieces = D.pieces(monde, d.x, d.z, d.r + 40)
	local function sol(x, z)
		return if enVille then 14 else R.hauteur(x, z)
	end
	-- `large` : vide voulu autour du joueur ; `recul` : et derrière lui, où se tient la caméra. `regard` :
	-- direction où il regarde (vers -Z s'il n'y en a pas)
	local NORD = Vector3.new(0, 0, -1)
	local function libre(x, z, large, recul, regard)
		local f = regard or NORD
		local y, eau = sol(x, z), R.niveauEau(x, z)
		if not enVille and (math.abs(y - d.y) > 2.5 or R.pente(x, z) > 0.2 or eau and y < eau + 1) then
			return false
		elseif D.vide(pieces, x, y, z, large) < large then
			return false
		end
		for k = 4, if recul then 12 else 0, 4 do
			local px, pz = x - f.X * k, z - f.Z * k
			if sol(px, pz) > y + 1 + k * 0.2 or D.vide(pieces, px, y + 1.5, pz, 2) < 2 then
				return false
			end
		end
		return true
	end
	-- rien de grand devant le joueur : c'est la première image qu'il voit du monde
	local function vue(x, z, jusqua)
		local y = sol(x, z)
		for loin = 9, jusqua, 7 do
			for a = -0.75, 0.75, 0.25 do
				if D.vide(pieces, x + math.sin(a) * loin, y + 4, z - math.cos(a) * loin, 2) < 2 then
					return false
				end
			end
		end
		return true
	end
	-- pareil, mais vu de la caméra, 12 studs derrière lui : rien de haut (enseigne, poteau) dans l'image
	local function image(x, z, regard, jusqua)
		local y = sol(x, z)
		local cx, cz = x - regard.X * 12, z - regard.Z * 12
		for loin = 14, jusqua, 3 do
			for a = -0.85, 0.86, 0.17 do
				local dx = regard.X * math.cos(a) - regard.Z * math.sin(a)
				local dz = regard.Z * math.cos(a) + regard.X * math.sin(a)
				if D.vide(pieces, cx + dx * loin, y + 4, cz + dz * loin, 2) < 2 then
					return false
				end
			end
		end
		return true
	end
	local function chercher(x, z, large, recul, rayon, degage, regard)
		for k = 0, 240 do -- spirale : la place libre la plus proche
			local e, a = math.sqrt(k / 240) * rayon, k * 2.39996
			local px, pz = x + math.cos(a) * e, z + math.sin(a) * e
			if libre(px, pz, large, recul, regard) then
				if not degage or regard and image(px, pz, regard, degage) or not regard and vue(px, pz, degage) then
					return px, pz
				end
			end
		end
		return nil
	end

	local x, z = d.x + voulu[1], d.z + voulu[2]
	for _, essai in { { 6, true, 23 }, { 6, true, 16 }, { 6, true, 9 }, { 6, true }, { 6, false }, { 4, false } } do
		local a, b = chercher(x, z, essai[1], essai[2], math.min(d.r, 40), essai[3])
		if a then
			x, z = a, b
			monde:SetAttribute("PremiereVue", essai[3] or 0) -- studs sans rien de grand devant : lu par les tests
			break
		end
	end
	local depart = Instance.new("SpawnLocation")
	depart.Name = "Depart"
	depart.Anchored, depart.Neutral, depart.CanCollide = true, true, false
	depart.Size, depart.Transparency = Vector3.new(10, 1, 10), 1
	depart.CFrame = CFrame.new(x, sol(x, z) + 1, z)
	if def.mode == "nuits" then -- on revient à la vie autour du feu, dans sa lumière
		local places = {}
		for k = 0, PLACES_AU_FEU - 1 do
			local a = k * 2 * math.pi / PLACES_AU_FEU
			local px, pz = d.x + math.cos(a) * 22, d.z + math.sin(a) * 22
			local fx, fz = chercher(px, pz, 4, false, 7)
			if fx then
				table.insert(places, string.format("%.1f,%.1f", fx, fz))
			end
		end
		depart:SetAttribute("Places", table.concat(places, ";"))
	end
	depart.Parent = monde
	-- Enclos et potagers : chacun apparaît dans l'allée, devant chez lui. Sous son enseigne, elle boucherait
	-- la première image. Il regarde l'arche des nids, ou son potager : l'endroit où le jeu commence.
	local jeu = monde:FindFirstChild("Jeu")
	local bases = jeu and (jeu:FindFirstChild("Enclos") or jeu:FindFirstChild("Potagers"))
	for _, base in if bases then bases:GetChildren() else {} do
		local c = base.PrimaryPart.CFrame
		local devant = Vector3.new(c.LookVector.X, 0, c.LookVector.Z).Unit
		local regard = if bases.Name == "Enclos" then NORD else -devant
		local voulue = c.Position + devant * 50
		for _, vide in { 41, 32, 23, 14, 0 } do
			local ax, az = chercher(voulue.X, voulue.Z, 4, true, 16, if vide > 0 then vide else nil, regard)
			if ax then
				local ici = Vector3.new(ax, sol(ax, az) + 4, az)
				base:SetAttribute("Arrivee", CFrame.lookAt(ici, ici + regard))
				base:SetAttribute("PremiereVue", vide)
				break
			end
		end
	end
	return depart
end

return D
