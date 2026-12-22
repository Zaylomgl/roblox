--[[
	Choisit le prochain monde pour que la série reste variée : jamais deux fois le même mode dans le
	même paysage tant qu'il reste des mélanges neufs, et ni le mode ni le paysage du dernier monde.
	C'est aussi ce que demande Roblox : des expériences trop semblables sont moins montrées aux joueurs.
	À variété égale, un mode que les joueurs réclament revient plus souvent (demande.luau).
	Ne dépend que des fichiers du dépôt : définitions et classements enregistrés.
]]

local monde = require("../lib/monde")

local C = {}

--[[
	Les mondes du dépôt : { nom, mode, titre, paysage?, numero? }. `numero` : ordre de fabrication.
	`sauf` : un monde que l'on refait, à ne pas compter ; rend aussi son numéro. `ailleurs` : noms de
	mondes fabriqués qui ne sont pas dans le dépôt (en attente d'un avis, ou refusés), du plus ancien
	au plus récent : la fabrique ne les refait pas.
]]
function C.connus(sauf: string?, ailleurs: { string }?)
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
	for _, nom in ailleurs or {} do
		local paysage, mode = string.match(nom, "^(%l+)%-(%l+)")
		if paysage and nom ~= sauf and not C.nomme(r, nom) then
			table.insert(r, { nom = nom, mode = mode, titre = "", paysage = paysage, numero = C.numero(r) })
		end
	end
	return r, numero
end

function C.nomme(connus, nom: string): boolean
	for _, c in connus do
		if c.nom == nom then
			return true
		end
	end
	return false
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
	`possibles` : { mode, paysage } (composer.possibles). `parts` : { [mode] = part voulue de la série }
	(demande.parts) ; sans elles, tous les modes se valent. Le plus petit score gagne : un mélange
	déjà fait coûte cher, puis on évite ce qui est récent, puis on rattrape le mode le plus en retard.
]]
function C.prochain(connus, possibles, mode: string?, paysage: string?, parts: { [string]: number }?)
	local dernier = C.numero(connus) - 1
	local voulues, fait, total = parts, {}, 1
	if not voulues then
		voulues = {}
		for _, p in possibles do
			voulues[p.mode] = 0
		end
		local n = 0
		for _ in voulues do
			n += 1
		end
		for m in voulues do
			voulues[m] = 1 / n
		end
	end
	for _, c in connus do
		if voulues[c.mode] then
			fait[c.mode] = (fait[c.mode] or 0) + 1
			total += 1
		end
	end
	local mieux, score = nil, math.huge
	for k, p in possibles do
		if (not mode or p.mode == mode) and (not paysage or p.paysage == paysage) then
			local s = k * 0.001 -- à égalité, l'ordre de la liste
			s -= 2 * (voulues[p.mode] * total - (fait[p.mode] or 0)) -- mondes de retard sur sa part
			for _, c in connus do
				local age = if c.numero then dernier - c.numero else 99
				if c.paysage and c.mode == p.mode and c.paysage == p.paysage then
					s += 100
				end
				if c.mode == p.mode and age < 1 then
					s += 40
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
