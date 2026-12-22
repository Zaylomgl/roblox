--[[ Peaux des créatures pour les aperçus : mêmes maillages que dans le jeu (moteur/Chair.luau). ]]

local monde = require("./monde")

local roblox = require("@lune/roblox")

local M = {}

-- Peaux de toutes les créatures sous `racine`, placées : { { f = "Peau", p, n, k, t, m, a } }.
-- m : matériau (« Neon » : yeux, flammes, runes, dessinés sans ombre) ; a : transparence.
function M.liste(racine, place)
	local liste = {}
	local function ajouter(m)
		local texte = m:IsA("Model") and m:GetAttribute("Chair")
		if not texte then
			return
		end
		local plan = monde.Chair.lire(texte)
		plan.robe = m:GetAttribute("Robe")
		local ech, rep = m:GetAttribute("Echelle") or 1, m:GetAttribute("Repere")
		local cf = m.PrimaryPart.CFrame * roblox.CFrame.new(rep.Position * ech) * rep.Rotation
		cf = if place then place * cf else cf
		-- instant figé : chacun à un moment différent de sa respiration, membres à leur place
		local instant = (cf.X * 0.37 + cf.Z * 0.53) % 3 + 0.6
		local places = {}
		for _, q in monde.Chair.creature(plan, 1) do
			local rx, ry, rz, h = monde.Chair.pose(q.nom, q.phase, instant, 0, 0, 0, plan, M.gestes)
			local pivot = roblox.Vector3.new(q.pivot[1], q.pivot[2], q.pivot[3])
			local ou = roblox.CFrame.new(pivot * ech + roblox.Vector3.new(0, h * ech, 0))
				* roblox.CFrame.Angles(rx, ry, rz)
				* roblox.CFrame.new(pivot * -ech)
			if q.parent then
				ou = places[q.parent] * ou
			end
			places[q.nom] = ou
			local x, y, z, a, b, c, d, e, f, g, hh, i = (cf * ou):GetComponents()
			local p, n = table.create(#q.p), table.create(#q.p)
			for k = 1, #q.p, 3 do
				local u, v, w = q.p[k] * ech, q.p[k + 1] * ech, q.p[k + 2] * ech
				p[k], p[k + 1], p[k + 2] =
					x + a * u + b * v + c * w, y + d * u + e * v + f * w, z + g * u + hh * v + i * w
				u, v, w = q.n[k], q.n[k + 1], q.n[k + 2]
				n[k], n[k + 1], n[k + 2] = a * u + b * v + c * w, d * u + e * v + f * w, g * u + hh * v + i * w
			end
			local couleurs = q.c
			if q.lueur then
				couleurs = table.create(#q.c)
				for k, v in q.c do
					couleurs[k] = v * q.lueur[(k - 1) % 3 + 1] / 255
				end
			end
			table.insert(liste, {
				f = "Peau",
				p = p,
				n = n,
				k = couleurs,
				t = q.t,
				m = if q.lueur then "Neon" else q.matiere or (monde.Chair.CHOSES[plan.g] and "lisse" or nil),
				a = q.transparence,
			})
		end
	end
	ajouter(racine)
	for _, m in racine:GetDescendants() do
		ajouter(m)
	end
	return liste
end

return M
