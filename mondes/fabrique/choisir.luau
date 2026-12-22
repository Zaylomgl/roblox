--[[
	Choisit le prochain monde pour que la série reste variée : jamais deux fois le même mode dans le
	même paysage tant qu'il reste des mélanges neufs, et ni le mode ni le paysage des derniers mondes.
	C'est aussi ce que demande Roblox : des expériences trop semblables sont moins montrées aux joueurs.
	Ne dépend que des définitions présentes dans le dépôt.
]]

local monde = require("../lib/monde")

local C = {}

-- Les mondes du dépôt : { nom, mode, titre, paysage?, numero? }. `numero` : ordre de fabrication.
-- `sauf` : un monde que l'on refait, à ne pas compter. Rend aussi son numéro.
function C.connus(sauf: string?)
	local r, numero = {}, nil
	for _, nom in monde.noms() do
		local def = monde.definition(nom)
		local f = def.fabrique or {}
		if nom == sauf then
			numero = f.numero
		else
			table.insert(r, { nom = nom, mode = def.mode, titre = def.titre, paysage = f.paysage, numero = f.numero })
		end
	end
	return r, numero
end

function C.fait(connus, mode: string, paysage: string): boolean
	for _, c in connus do
		if c.mode == mode and c.paysage == paysage then
			return true
		end
	end
	return false
end

-- Numéro du prochain monde fabriqué.
function C.numero(connus): number
	local n = 0
	for _, c in connus do
		n = math.max(n, c.numero or 0)
	end
	return n + 1
end

--[[
	`possibles` : { mode, paysage } (composer.possibles). Le plus petit score gagne : un mélange déjà
	fait coûte cher, puis on évite ce qui est récent, puis ce qui revient souvent.
]]
function C.prochain(connus, possibles, mode: string?, paysage: string?)
	local dernier = C.numero(connus) - 1
	local mieux, score = nil, math.huge
	for k, p in possibles do
		if (not mode or p.mode == mode) and (not paysage or p.paysage == paysage) then
			local s = k * 0.001 -- à égalité, l'ordre de la liste
			for _, c in connus do
				local age = if c.numero then dernier - c.numero else 99
				if c.paysage and c.mode == p.mode and c.paysage == p.paysage then
					s += 100
				end
				if c.mode == p.mode then
					s += (if age < 1 then 20 elseif age < 2 then 8 else 0) + 1
				end
				if c.paysage == p.paysage then
					s += (if age < 1 then 20 elseif age < 3 then 8 else 0) + 2
				end
			end
			if s < score then
				mieux, score = p, s
			end
		end
	end
	return mieux
end

function C.nom(connus, mode: string, paysage: string): string
	local pris = {}
	for _, c in connus do
		pris[c.nom] = true
	end
	local base = `{paysage}-{mode}`
	local nom, n = base, 1
	while pris[nom] do
		n += 1
		nom = `{base}-{n}`
	end
	return nom
end

-- Un titre que le dépôt n'utilise pas encore ; quand ils sont tous pris, « … 2 », « … 3 »…
function C.titre(connus, titres: { string }, graine: number): string
	local pris, libres = {}, {}
	for _, c in connus do
		pris[c.titre] = true
	end
	for _, t in titres do
		if not pris[t] then
			table.insert(libres, t)
		end
	end
	if libres[1] then
		return libres[graine % #libres + 1]
	end
	local base, n = titres[graine % #titres + 1], 2
	while pris[`{base} {n}`] do
		n += 1
	end
	return `{base} {n}`
end

return C
