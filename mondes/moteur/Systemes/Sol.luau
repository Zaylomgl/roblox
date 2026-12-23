--[[
	Hauteur réelle du sol. Relief.luau dit à quelle hauteur est le terrain ; Roblox le dessine à partir de
	cubes de 4 studs plus ou moins remplis, et la hauteur obtenue pour un cube à moitié plein n'est pas
	documentée. Sur les captures du premier essai dans Studio, le sol dépassait d'un stud environ : les dalles des
	enclos étaient enterrées. Plutôt que de deviner la formule, on la mesure au lancement : quelques carrés
	de sol, loin du monde, un rayon sur chacun, puis on les efface.
]]

local M = {}

local PAS = { 0, 1 / 64, 1 / 32, 1 / 16, 1 / 8, 1 / 4, 3 / 8, 1 / 2, 5 / 8, 3 / 4, 7 / 8, 1 }
local COTE, ECART = 5, 8 -- colonnes par carré, et d'un carré au suivant
local ATTENTE = 12 -- images laissées à Roblox pour rendre le sol solide

local rayons = RaycastParams.new()
rayons.FilterType = Enum.RaycastFilterType.Include
rayons.FilterDescendantsInstances = { workspace.Terrain }
rayons.IgnoreWater = true

local function hauteurReelle(x, z, haut)
	local r = workspace:Raycast(Vector3.new(x, haut, z), Vector3.new(0, -600, 0), rayons)
	return r and r.Position.Y
end

-- Remplissage voulu → remplissage à écrire (en cubes, depuis le bas du bloc) ; nil si la mesure échoue.
function M.calibrer(ctx)
	local nx = #PAS * ECART
	local bas = 400
	local ox, oz = math.ceil((ctx.R.demi + 600) / 4) * 4, 0
	local region = Region3.new(Vector3.new(ox, bas, oz), Vector3.new(ox + nx * 4, bas + 16, oz + COTE * 4))
	local PLEIN, AIR = Enum.Material.Ground, Enum.Material.Air
	local function ecrire(vide)
		local occupations, matieres = {}, {}
		for a = 1, nx do
			local pas = PAS[(a - 1) // ECART + 1]
			local carre = not vide and (a - 1) % ECART < COTE
			occupations[a], matieres[a] = {}, {}
			for k = 1, 4 do
				local v = if not carre or k == 4 then 0 elseif k < 3 then 1 else pas
				occupations[a][k] = table.create(COTE, v)
				matieres[a][k] = table.create(COTE, if v > 0 then PLEIN else AIR)
			end
		end
		workspace.Terrain:WriteVoxels(region, 4, matieres, occupations)
	end
	local vus
	local ok = pcall(function()
		ecrire(false)
		for _ = 1, ATTENTE do
			task.wait()
			vus = {}
			for n in PAS do
				local y = hauteurReelle(ox + ((n - 1) * ECART + COTE / 2) * 4, oz + COTE * 2, bas + 40)
				vus[n] = y and (y - bas) / 4 - 2
			end
			if vus[1] and vus[#PAS] then
				break
			end
		end
	end)
	pcall(ecrire, true)
	return if ok and vus then M.correction(vus) else nil
end

-- `vus[n]` : hauteur obtenue (en cubes) pour un remplissage PAS[n] posé sur un cube plein.
function M.correction(vus)
	local zero = vus[1]
	for n in PAS do -- une mesure absurde ne doit pas abîmer le monde
		local v = vus[n]
		if not v or math.abs(v - PAS[n]) > 0.8 or n > 1 and v < vus[n - 1] - 0.02 then
			return nil
		end
	end
	if math.abs(vus[#PAS] - 1 - zero) > 0.1 then
		return nil
	end
	return function(plein: number): number
		local entier = math.floor(plein - zero)
		local reste = plein - entier
		for n = 2, #PAS do
			if reste <= vus[n] or n == #PAS then
				local a, b = vus[n - 1], vus[n]
				if b - a > 0.15 and PAS[n] <= 1 / 8 then -- saut : aucun remplissage ne donne l'entre-deux
					return entier + PAS[if reste - a < b - reste then n - 1 else n]
				end
				local part = if b > a then math.clamp((reste - a) / (b - a), 0, 1) else 0
				return entier + PAS[n - 1] + (PAS[n] - PAS[n - 1]) * part
			end
		end
		return plein
	end
end

-- Plus grand écart entre le sol obtenu et le sol voulu, autour du point de départ (fiche 📋 d'essai).
function M.ecart(ctx)
	local d = ctx.R.lieux.depart
	local pire = nil
	for k = 0, 11 do
		local a = k * math.pi / 6
		local r = if k % 2 == 0 then 24 else 48
		local x, z = d.x + math.cos(a) * r, d.z + math.sin(a) * r
		local voulu = ctx.R.hauteur(x, z)
		local y = hauteurReelle(x, z, voulu + 60)
		if y and (not pire or math.abs(y - voulu) > math.abs(pire)) then
			pire = y - voulu
		end
	end
	return pire
end

return M
